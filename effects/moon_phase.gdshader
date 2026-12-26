shader_type canvas_item;
render_mode unshaded;
// The lit part of a painted moon. 0 new, 1 full; it waxes from the right.
uniform float phase : hint_range(0.0, 1.0) = 0.5;
void fragment() {
	vec4 moon = texture(TEXTURE, UV);
	vec2 p = (UV * 2.0 - 1.0) * 1.02;
	float rim = sqrt(max(0.0, 1.0 - p.y * p.y));
	float edge = rim * (1.0 - 2.0 * phase);
	float lit = smoothstep(edge - 0.05, edge + 0.11, p.x);
	COLOR = vec4(moon.rgb * vec3(1.06, 1.03, 1.10), moon.a * lit);
}
