shader_type canvas_item;
render_mode blend_add, unshaded;
// A crescent of moonlight. UV.x runs along it from where the sweep began to where it ends,
// UV.y from the inner edge to the outer one.
uniform vec4 tint : source_color = vec4(0.72, 0.56, 1.0, 1.0);
uniform float drawn = 0.0;   // how far the sweep has come
uniform float gone = 0.0;    // how far it has dissolved behind itself
uniform float light = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.55); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float along = UV.x;
	float across = UV.y;
	float strands = noise(vec2(along * 5.0 - gone * 2.0, across * 11.0)) * 0.6 + noise(vec2(along * 11.0 - gone * 4.0, across * 23.0)) * 0.4;
	float front = smoothstep(drawn, drawn - 0.05, along);
	float wake = smoothstep(gone * 1.35 - 0.35, gone * 1.35, along + (strands - 0.5) * 0.35);
	float body = smoothstep(0.0, 0.45, across) * smoothstep(1.0, 0.86, across);
	float core = smoothstep(0.55, 0.80, across) * smoothstep(0.97, 0.86, across) * smoothstep(0.25, 0.70, along);
	float veil = body * mix(0.35, 1.0, strands) * mix(0.35, 1.0, along);
	vec3 violet = tint.rgb * tint.rgb;
	vec3 glow = violet * veil * 1.5 + mix(tint.rgb, vec3(1.0), 0.6) * core * (0.45 + 0.75 * strands);
	COLOR = vec4(glow * front * wake * light, 1.0);
}
