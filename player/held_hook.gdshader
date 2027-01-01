shader_type canvas_item;
#include "res://effects/colour_drift.gdshaderinc"
// `nearer` marks everything in the cell that is closer to us than her palm.
uniform sampler2D nearer : filter_linear, repeat_disable, hint_default_black;
uniform vec2 cell;
uniform vec2 sheet = vec2(1600.0, 2048.0);
uniform float mirror = 1.0;
uniform vec2 views = vec2(1.0);
varying vec2 at;

void vertex() {
	at = vec2(VERTEX.x * mirror, VERTEX.y);
}

void fragment() {
	COLOR.rgb = alive(COLOR, fract(UV * views), TIME);
	COLOR.a *= 1.0 - texture(nearer, (cell + at) / sheet).r;
}
