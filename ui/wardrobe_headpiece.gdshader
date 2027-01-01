shader_type spatial;
#include "res://effects/colour_drift.gdshaderinc"
// A headpiece from a 3D model. Its colours are in its points and their alpha says how much it shines:
// metal the most, then pearls and gems, horn, satin and petals.
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	vec3 paint = drifted(COLOR.rgb, TIME);
	paint = pow(paint, vec3(2.2)) * tint;
	float shine = COLOR.a;
	float metal = smoothstep(0.85, 1.0, shine);
	ALBEDO = paint * mix(1.25, 1.0, metal);
	METALLIC = metal * 0.45;
	ROUGHNESS = mix(0.85, 0.25, shine);
	// Moonlight from the upper left, as on her paintings, so that gold never goes black in the dark room.
	float side = clamp(dot(NORMAL, normalize(vec3(-0.45, 0.65, 0.6))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = paint * (0.48 + 0.50 * side) + (paint + 0.15) * pow(side, 14.0) * shine * 0.9 + vec3(0.10, 0.10, 0.20) * rim;
}
