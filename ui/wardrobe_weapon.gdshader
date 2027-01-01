shader_type spatial;
// A weapon from a 3D model; its colours are in its points. Violet parts glow by themselves, and a faint
// rim keeps black metal visible in the dark room.
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 flame = vec3(0.30, 0.075, 0.80);   // the light of the parts that glow

void fragment() {
	vec3 paint = COLOR.rgb * tint;
	float lit = smoothstep(0.02, 0.22, min(max(COLOR.r, COLOR.b), COLOR.b * 1.6) - COLOR.g);
	// The room is lit in cold blue, so the blade brings its own light.
	vec3 violet = flame * tint * (0.25 + 1.5 * COLOR.b);
	ALBEDO = mix(paint * 1.5, vec3(0.02), lit);
	METALLIC = 0.25;
	ROUGHNESS = 0.42;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = violet * lit + flame * vec3(0.45, 0.65, 0.33) * tint * rim;
}
