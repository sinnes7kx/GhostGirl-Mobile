shader_type canvas_item;

uniform float chain_width = 10.0;
uniform float chain_span = 100.0;
uniform float phase = 0.0;
varying float chain_progress;
varying vec4 tint;

void vertex() {
	chain_progress = VERTEX.y / chain_span;
	tint = COLOR;
	// Add horizontal sampling room without stretching the actual link artwork.
	VERTEX.x = (VERTEX.x - chain_width * 0.5) * 1.5 + chain_width * 0.5;
}

void fragment() {
	float t = clamp(chain_progress, 0.0, 1.0);
	float sway = sin(t * PI) * (0.096 * sin(TIME * 2.2 + phase) + 0.023 * sin(TIME * 3.1 - t * 5.0 + phase));
	float x = (UV.x - 0.5) * 1.5 + 0.5 - sway;
	float edge = smoothstep(0.0, 0.018, x) * (1.0 - smoothstep(0.982, 1.0, x));
	COLOR = texture(TEXTURE, vec2(clamp(x, 0.0, 1.0), UV.y)) * tint * vec4(1.0, 1.0, 1.0, edge);
}
