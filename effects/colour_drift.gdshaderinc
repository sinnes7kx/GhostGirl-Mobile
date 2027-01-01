// Colours that wander slowly once round the colour wheel. Light, dark and white stay as they were painted.
uniform float drift = 0.0;   // seconds for one whole round; 0 stands still

vec3 drifted(vec3 paint, float now) {
	if (drift <= 0.0) {
		return paint;
	}
	float turn = fract(now / drift) * 6.2831853;
	float light = dot(paint, vec3(0.299, 0.587, 0.114));
	vec2 hue = vec2(dot(paint, vec3(0.596, -0.274, -0.322)), dot(paint, vec3(0.211, -0.523, 0.312)));
	hue = vec2(hue.x * cos(turn) - hue.y * sin(turn), hue.x * sin(turn) + hue.y * cos(turn));
	return clamp(vec3(light + 0.956 * hue.x + 0.621 * hue.y, light - 0.272 * hue.x - 0.647 * hue.y, light - 1.106 * hue.x + 1.703 * hue.y), 0.0, 1.0);
}
