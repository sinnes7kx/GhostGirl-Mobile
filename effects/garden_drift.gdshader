shader_type canvas_item;
// One shader for the living layers of the moon garden.
// drift moves the whole strip (clouds); sway bends it from its upper edge (wisteria).
uniform float drift = 0.0;
uniform float sway = 0.0;
uniform float bays = 4.0;

void fragment() {
	vec2 uv = UV;
	uv.x += TIME * drift;
	if (sway > 0.0) {
		float hang = UV.y * UV.y;
		uv.x += hang * sway * (sin(TIME * 0.9 + UV.x * 9.0) + 0.5 * sin(TIME * 1.7 + UV.x * 23.0));
	}
	COLOR *= texture(TEXTURE, uv);
}
