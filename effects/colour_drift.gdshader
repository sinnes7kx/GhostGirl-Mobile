shader_type canvas_item;
#include "res://effects/colour_drift.gdshaderinc"
uniform vec2 views = vec2(1.0);   // a turning piece keeps many pictures of itself in one file

void fragment() {
	COLOR.rgb = alive(COLOR, fract(UV * views), TIME);
}
