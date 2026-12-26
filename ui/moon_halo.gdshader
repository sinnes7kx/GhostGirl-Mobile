shader_type canvas_item;
render_mode unshaded, blend_add;
// Cool moonlight gathering round the button she is on: a soft halo outside it, a clear thin
// rim, a breath of mist inside. Everything fades out well before the edge of this rectangle.
uniform vec2 extent = vec2(400.0, 120.0);
uniform float spread = 26.0;
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cool : source_color = vec3(0.62, 0.77, 1.0);
varying vec2 at;
void vertex() { at = VERTEX - extent * 0.5; }
void fragment() {
	vec2 half_button = extent * 0.5 - vec2(spread);
	float corner = min(half_button.y, 0.5 * half_button.x) * 0.82;
	vec2 q = abs(at) - half_button + vec2(corner);
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner + 2.0;
	float breath = 0.90 + 0.10 * sin(TIME * 2.1);
	float outside = exp(-max(d, 0.0) / (spread * 0.38)) * (1.0 - smoothstep(spread * 0.55, spread * 0.96, d));
	float rim = exp(-d * d / 14.0);
	float inside = d < 0.0 ? exp(d / (spread * 0.62)) : 1.0;
	float along = at.x / max(half_button.x, 1.0) * 0.5 + 0.5;
	float sheen = exp(-pow((along - fract(TIME * 0.22) * 1.8 + 0.4) * 5.0, 2.0));
	float light = d < 0.0 ? 0.34 * inside + 0.07 + 0.10 * sheen : 0.44 * outside;
	light += rim * (0.17 + 0.30 * sheen);
	COLOR = vec4(mix(cool, vec3(0.94, 0.97, 1.0), rim * 0.55), clamp(light * breath * highlight, 0.0, 1.0));
}
