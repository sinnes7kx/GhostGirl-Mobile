shader_type canvas_item;
render_mode unshaded;

uniform float drift_amount : hint_range(0.0, 0.30) = 0.18;

void fragment() {
	vec2 p = UV;
	float t = TIME * 0.40;
	vec4 painting = COLOR;
	float luma = dot(painting.rgb, vec3(0.24, 0.68, 0.08));
	float scallop = sin(p.x * 17.0 + p.y * 6.0 + sin(p.y * 8.0 - t) * 1.6 + t);
	float cross_current = sin(p.x * 8.0 - p.y * 19.0 - t * 1.28);
	float ribbons = smoothstep(0.25, 1.0, scallop * 0.64 + cross_current * 0.36);
	vec3 violet = vec3(0.44, 0.13, 0.58);
	vec3 aqua = vec3(0.10, 0.48, 0.44);
	vec3 colour = mix(violet, aqua, 0.5 + 0.5 * sin(p.x * 7.0 - p.y * 5.0 + t));
	float gills = 1.0 - smoothstep(0.08, 0.35, length((p - vec2(0.13, 0.23)) * vec2(1.0, 1.15)));
	float far_caps = 1.0 - smoothstep(0.06, 0.23, distance(p, vec2(0.80, 0.19)));
	float breathing = 0.70 + 0.30 * sin(t * 2.4 + p.x * 5.0);
	float cap_light = (gills * 0.95 + far_caps * 0.85) * smoothstep(0.26, 0.66, luma) * breathing;
	float water = smoothstep(0.53, 0.83, p.y) * (1.0 - smoothstep(0.84, 0.96, p.y));
	painting.rgb += drift_amount * (colour * ribbons * (0.32 + water * 0.38) + mix(violet * 1.7, aqua * 1.3, p.x) * cap_light);
	COLOR = painting;
}
