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
uniform float grand = 0.0;       // the extra weight of the rarest: 1 Eternal, about half for Moonlit
uniform float gather = 0.0;      // 0 to 1 in the dark breath before it bursts (since is below 0 then)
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
	float on = step(0.0, since);
	float t = max(since, 0.0);
	float front = t * mix(1.5, 2.2, level);
	float wave = exp(-pow((r - front) * mix(10.0, 5.0, level), 2.0)) * exp(-t * 1.5) * level * on;
	// The rarest strike twice: a second, wider wave follows the first.
	float later = max(t - 0.30, 0.0);
	float echo = exp(-pow((r - later * 2.5) * 4.0, 2.0)) * exp(-later * 1.5) * step(0.30, t) * grand;

	// The picture itself: pushed by the wave, punched towards her, split into colours by the rarest.
	vec2 away = p / max(r, 0.001) / vec2(aspect, 1.0);
	vec2 bend = away * (wave * (0.060 + 0.045 * grand) + echo * 0.050 - gather * gather * grand * 0.075 * smoothstep(0.0, 0.5, r)) * power;
	vec2 at = middle + (SCREEN_UV - middle) * (1.0 - punch) - bend + shake;
	vec3 scene = texture(picture, at).rgb;
	if (level > 0.7) {
		scene.r = texture(picture, at - bend * 0.35).r;
		scene.b = texture(picture, at + bend * 0.35).b;
	}
	float calm = exp(-t * mix(3.0, 0.9, level) * (1.0 - 0.35 * grand));
	float dusk = mix(0.12, 0.72, level) * smoothstep(0.04, 0.70, r) * calm;
	scene *= 1.0 - max(dusk * on, gather * 0.94 * smoothstep(0.0, 0.42, r)) * power;

	// Silk: two veils that wind around the chest and through one another.
	float one = cloud(vec2((a + 0.16 * far) * 2.0, far * 0.30 - flow));
	float two = cloud(vec2((a - 0.10 * far) * 3.0 + one * 0.22, far * 0.55 - flow * 1.6));
	float silk = smoothstep(0.50, 1.15, one * 0.62 + two * 0.62);
	float thread = smoothstep(0.10, 0.0, abs(two - 0.55)) * one;
	float rays = cloud(vec2(a * 4.0 + 0.3, flow * 0.10)) * cloud(vec2(a * 7.0, 0.5 - flow * 0.07));
	rays = smoothstep(0.22, 0.75, rays) * smoothstep(0.0, 0.22, r);   // no pinch in the very middle

	float lit = smoothstep(front + 0.10, front - 0.45, r) * calm * on;
	float drawn = gather * gather * (1.0 - on) * smoothstep(1.15, 0.05, r) * grand;
	vec3 paint = mix(tint.rgb, deep.rgb, smoothstep(0.25, 0.80, two));
	vec3 prism = 0.55 + 0.45 * cos(one * 7.0 + a * 6.2831853 + vec3(0.0, 1.0, 2.4) - flow * 2.0);
	paint = mix(paint, mix(paint, prism, 0.45), smoothstep(0.85, 1.0, level));
	vec3 light = paint * (silk * 1.25 + thread * 0.55) * (lit * (1.0 + 0.45 * grand) + drawn * 0.9);
	light += mix(tint.rgb, vec3(1.0), 0.3) * rays * lit * 1.3 / (0.55 + r * 1.5);
	light += mix(tint.rgb, vec3(1.0), 0.5 - 0.45 * grand) * wave * 0.75;
	light += mix(tint.rgb, vec3(1.0), 0.25) * exp(-r * r * 11.0) * 1.5 * lit * 0.8;
	light += mix(tint.rgb, deep.rgb, 0.45) * echo * 0.85;
	light += (rays * 1.1 + exp(-r * r * mix(300.0, 45.0, gather)) * 2.2) * mix(tint.rgb, vec3(1.0), 0.4) * drawn;
	// The edges of the screen glow on in the deep colour.
	light += deep.rgb * smoothstep(0.45, 1.05, r) * (0.55 + 0.45 * one) * exp(-t * 0.8) * on * grand * 0.85;
	light *= mix(0.30, 1.0, level);
	light += mix(mix(tint.rgb, vec3(1.0), 0.15), deep.rgb * 1.15, smoothstep(0.10, 0.75, r) * min(1.0, grand * 1.3)) * mix(1.0, 1.0 - 0.45 * smoothstep(0.2, 1.0, r), grand) * exp(-t * mix(8.0, 5.5, grand)) * level * on * (0.60 + 0.55 * grand);
	COLOR = vec4(1.0 - (1.0 - clamp(scene, 0.0, 1.0)) * exp(-light * 1.5 * power), 1.0);
}
