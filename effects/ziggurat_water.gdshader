shader_type canvas_item;
// Distort only the painted water and cascades; the tread and reliefs stay fixed.
float region(vec2 p, vec2 lo, vec2 hi, vec2 feather) {
	vec2 a = smoothstep(lo, lo + feather, p);
	vec2 b = 1.0 - smoothstep(hi - feather, hi, p);
	return a.x * a.y * b.x * b.y;
}
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 p = UV;
	float pool = region(p, vec2(0.25, 0.675), vec2(0.95, 0.735), vec2(0.025, 0.010));
	float cascade = max(region(p, vec2(0.328, 0.482), vec2(0.385, 0.68), vec2(0.009, 0.015)), region(p, vec2(0.865, 0.48), vec2(0.925, 0.68), vec2(0.009, 0.015)));
	vec2 motion = vec2(sin(p.y * 650.0 - TIME * 1.8) * 0.0007 * pool, sin(p.x * 450.0 - TIME * 2.4) * 0.0015 * cascade);
	COLOR = texture(TEXTURE, p + motion) * tint;
}
