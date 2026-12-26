shader_type canvas_item;
render_mode unshaded;
// Moonlit water in a stone basin: a bright skin that ripples, light nets drifting below, dark depth.
uniform vec2 extent = vec2(400.0, 350.0);
uniform float surface = 100.0;
uniform float foam : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float net(vec2 p, float t) {
	float a = soft(p + vec2(t * 0.6, t * 0.3)), b = soft(p * 1.7 - vec2(t * 0.4, -t * 0.5));
	return pow(1.0 - abs(a + b - 1.0), 22.0);
}
void fragment() {
	vec2 at = UV * extent;
	float wave = sin(at.x * 0.035 + TIME * 1.3) * 1.6 + sin(at.x * 0.081 - TIME * 1.9) * 1.0 + (soft(vec2(at.x * 0.05, TIME * 2.4)) - 0.5) * 5.0 * foam;
	float below = at.y - surface - wave;
	float body = smoothstep(-0.8, 0.8, below);
	float deep = clamp(below / 330.0, 0.0, 1.0);
	vec3 tone = mix(vec3(0.44, 0.40, 0.80), vec3(0.09, 0.08, 0.26), pow(deep, 0.65));
	float alpha = mix(0.40, 0.74, pow(deep, 0.6));
	float light = net(at * vec2(0.013, 0.034), TIME * 0.7) * (1.0 - deep) * smoothstep(4.0, 40.0, below);
	tone += vec3(0.60, 0.56, 0.92) * light * 0.30;
	// The skin: a narrow band seen from above, brighter where the moon lies on it.
	float skin = exp(-max(below, 0.0) / 5.0);
	float glint = pow(soft(vec2(at.x * 0.07 - TIME * 0.7, TIME * 0.8)), 3.0);
	tone += vec3(0.72, 0.66, 0.98) * skin * (0.55 + 0.9 * glint);
	alpha = clamp(alpha + skin * 0.5 + light * 0.10 + foam * exp(-max(below, 0.0) / 14.0) * 0.25, 0.0, 0.95);
	float side = smoothstep(0.0, 5.0, at.x) * smoothstep(0.0, 5.0, extent.x - at.x);
	COLOR = vec4(tone, alpha * body * mix(0.85, 1.0, side));
}
