shader_type canvas_item;
render_mode unshaded;
// A painting laid over a relief. Each vertex knows how far behind the playing
// plane it stands (red + green), and how freely it hangs in the draught (blue).
uniform vec2 eye = vec2(0.0);
uniform float draught : hint_range(0.0, 12.0) = 5.0;

void vertex() {
	float behind = COLOR.r + COLOR.g / 255.0 - 0.25;
	float gust = sin(TIME * 1.1 + VERTEX.x * 0.021) + 0.45 * sin(TIME * 2.3 + VERTEX.y * 0.018 + VERTEX.x * 0.05);
	VERTEX += eye * behind;
	VERTEX.x += gust * COLOR.b * draught;
	VERTEX.y -= abs(gust) * COLOR.b * draught * 0.12;
}

void fragment() {
	// The colour grade is already in the paint: one plain texture read per pixel.
	COLOR = texture(TEXTURE, UV);
}
