shader_type canvas_item;
render_mode blend_add, unshaded;
// Streaming light behind a find, on one quad: shafts and drifting silk out of art/effects/veil_noise.png.
// The rarer, the fuller, with more colours in it.
uniform sampler2D veil : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 deep : source_color = vec4(0.5, 0.3, 0.8, 1.0);
uniform float level : hint_range(0.0, 1.0) = 0.0;   // 0 Faded ... 1 Eternal
uniform float upward = 0.0;
uniform float shown = 1.0;                          // 0 closed, 1 steady, more while it bursts
varying flat float clock;

void vertex() {
	clock = mod(TIME, 2000.0);
}

float cloud(vec2 at) {
	return textureLod(veil, at, 1.0).r;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.x, -p.y) / 6.2831853;
	float far = log(r + 0.07);
	float edge = 1.0 - smoothstep(0.30, 1.0, r);
	float shafts = smoothstep(0.16, 0.72, cloud(vec2(a * 3.0, clock * 0.012)) * cloud(vec2(a * 5.0 + 0.4, 0.5 - clock * 0.017))) * smoothstep(0.0, mix(0.20, 0.12, level), r);
	float one = cloud(vec2((a + 0.14 * far) * 2.0, far * 0.30 - clock * 0.035));
	float two = cloud(vec2((a - 0.09 * far) * 3.0 + one * 0.2, far * 0.5 - clock * 0.05));
	float silk = smoothstep(0.50, 1.15, (one + two) * 0.62) * smoothstep(0.2, 0.8, level);
	float core = exp(-r * r * mix(14.0, 20.0, level));
	float up = mix(1.0, smoothstep(-0.25, 0.75, cos(a * 6.2831853)), upward);
	vec3 paint = mix(tint.rgb, deep.rgb, smoothstep(0.25, 0.85, two));
	vec3 prism = 0.55 + 0.45 * cos(one * 6.0 + a * 6.2831853 + clock * 0.2 + vec3(0.0, 1.0, 2.4));
	paint = mix(paint, mix(paint, prism, 0.45), smoothstep(0.8, 1.0, level));
	float power = (shafts * mix(0.55, 1.0, level) + silk * 0.75) * edge * up + core * mix(0.35, 0.65, level) * mix(1.0, up, 0.4);
	COLOR = vec4(paint * power * shown, COLOR.a);
}
