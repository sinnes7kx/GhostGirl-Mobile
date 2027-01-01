shader_type canvas_item;
#include "res://effects/colour_drift.gdshaderinc"

void fragment() {
	COLOR.rgb = drifted(COLOR.rgb, TIME);
}
