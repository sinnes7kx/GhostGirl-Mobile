shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://effects/hook_chain.gdshaderinc"
// The same chain in the Wardrobe's 3D view: it hangs from her hand and swings a little.
uniform sampler2D links : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float stretches = 6.0;

void vertex() {
	VERTEX.x += 0.035 * UV.y * UV.y * sin(TIME * 1.7 - UV.y * 2.2);
}

void fragment() {
	float off = abs(UV.x - 0.5) * 4.0;
	float along = UV.y * stretches;
	vec4 link = texture(links, vec2(along, clamp((UV.x - 0.5) * 2.0 + 0.5, 0.02, 0.98)));
	link.a *= step(off, 1.0);
	vec4 seen = linked(link, along, off, TIME);
	ALBEDO = seen.rgb * tint;
	ALPHA = seen.a;
}
