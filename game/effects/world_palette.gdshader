shader_type canvas_item;
render_mode unshaded;
// Applied to painted backgrounds only. Controls and puzzle objects retain readability.
uniform float saturation : hint_range(0.0, 2.0) = 1.30;
uniform float gamma_darkening : hint_range(0.7, 1.4) = 1.08;
uniform float vignette : hint_range(0.0, 0.3) = 0.08;
void fragment() {
	vec4 paint = COLOR;
	float luma = dot(paint.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 rgb = clamp(mix(vec3(luma), paint.rgb, saturation), vec3(0.0), vec3(1.0));
	rgb = pow(rgb, vec3(gamma_darkening));
	float edge = smoothstep(0.30, 0.72, length(UV - vec2(0.5)));
	COLOR = vec4(rgb * (1.0 - edge * vignette), paint.a);
}
