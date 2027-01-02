shader_type canvas_item;
#include "res://effects/hook_chain.gdshaderinc"
// Drawn by effects/hook_chain.gd: twice as high as the links, to leave room for their light. UV.x counts on
// from her hand, one picture of the chain to a stretch.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float off = abs(UV.y - 0.5) * 4.0;
	vec4 link = texture(TEXTURE, vec2(UV.x, clamp((UV.y - 0.5) * 2.0 + 0.5, 0.02, 0.98)));
	link.a *= step(off, 1.0);
	COLOR = linked(link, UV.x, off, TIME) * tint;
}
