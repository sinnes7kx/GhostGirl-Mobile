shader_type canvas_item;
render_mode unshaded;
// The moment a find out of a Memory Chest appears, over the whole screen: a wave bends the picture, and
// silk, rays and colour flood out of the middle. It is gone again after two or three seconds. The texture is art/effects/veil_noise.png.
uniform sampler2D picture : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D veil : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 deep : source_color = vec4(0.5, 0.3, 0.8, 1.0);
uniform vec2 middle = vec2(0.5);
uniform float aspect = 1.78;
uniform float level : hint_range(0.0, 1.0) = 0.0;
uniform float since = 0.0;       // seconds after it burst
uniform float flow = 0.0;        // how far the veils have travelled
uniform float punch = 0.0;       // the picture jumps towards her
uniform vec2 shake = vec2(0.0);
uniform float power = 1.0;

float cloud(vec2 at) {
	return textureLod(veil, at, 1.0).r;
}

void fragment() {
	vec2 p = (SCREEN_UV - middle) * vec2(aspect, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853;
	float far = log(r + 0.07);
	float t = since;
	float front = t * mix(1.5, 2.2, level);
	float wave = exp(-pow((r - front) * mix(10.0, 5.0, level), 2.0)) * exp(-t * 1.5) * level;

	// The picture itself: pushed by the wave, punched towards her, split into colours by the rarest.
	vec2 away = p / max(r, 0.001) / vec2(aspect, 1.0);
	vec2 bend = away * (wave * 0.060) * power;
	vec2 at = middle + (SCREEN_UV - middle) * (1.0 - punch) - bend + shake;
	vec3 scene = texture(picture, at).rgb;
	if (level > 0.7) {
		scene.r = texture(picture, at - bend * 0.35).r;
		scene.b = texture(picture, at + bend * 0.35).b;
	}
	float calm = exp(-t * mix(3.0, 0.9, level));
	float dusk = mix(0.12, 0.72, level) * smoothstep(0.04, 0.70, r) * calm;
	scene *= 1.0 - dusk * power;

	// Silk: two veils that wind around the chest and through one another.
	float one = cloud(vec2((a + 0.16 * far) * 2.0, far * 0.30 - flow));
	float two = cloud(vec2((a - 0.10 * far) * 3.0 + one * 0.22, far * 0.55 - flow * 1.6));
	float silk = smoothstep(0.50, 1.15, one * 0.62 + two * 0.62);
	float thread = smoothstep(0.10, 0.0, abs(two - 0.55)) * one;
	float rays = cloud(vec2(a * 4.0 + 0.3, flow * 0.10)) * cloud(vec2(a * 7.0, 0.5 - flow * 0.07));
	rays = smoothstep(0.22, 0.75, rays) * smoothstep(0.0, 0.22, r);   // no pinch in the very middle

	float lit = smoothstep(front + 0.10, front - 0.45, r) * calm;
	vec3 paint = mix(tint.rgb, deep.rgb, smoothstep(0.25, 0.80, two));
	vec3 prism = 0.55 + 0.45 * cos(one * 7.0 + a * 6.2831853 + vec3(0.0, 1.0, 2.4) - flow * 2.0);
	paint = mix(paint, mix(paint, prism, 0.45), smoothstep(0.85, 1.0, level));
	vec3 light = paint * (silk * 1.25 + thread * 0.55) * lit;
	light += mix(tint.rgb, vec3(1.0), 0.3) * rays * lit * 1.3 / (0.55 + r * 1.5);
	light += mix(tint.rgb, vec3(1.0), 0.5) * wave * 0.75;
	light += mix(tint.rgb, vec3(1.0), 0.25) * exp(-r * r * 11.0) * 1.5 * lit * 0.8;
	light *= mix(0.30, 1.0, level);
	light += mix(tint.rgb, vec3(1.0), 0.15) * exp(-t * 8.0) * level * 0.60;
	COLOR = vec4(1.0 - (1.0 - clamp(scene, 0.0, 1.0)) * exp(-light * 1.5 * power), 1.0);
}
