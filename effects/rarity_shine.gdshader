shader_type canvas_item;
#include "res://effects/colour_drift.gdshaderinc"
// The shine on the picture of a rare item. Rose gets a soft gleam that passes over it, Moonlit also a
// breathing rim of light, Eternal a flowing, faintly prismatic gold and sparks that wink on it.
uniform vec4 tint : source_color = vec4(1.0);
uniform float level : hint_range(0.0, 1.0) = 0.0;   // 0 Rose, 0.5 Moonlit, 1 Eternal
varying flat float clock;

void vertex() {
	clock = mod(TIME, 628.3185);
}

void fragment() {
	vec4 paint = COLOR;
	paint.rgb = drifted(paint.rgb, TIME);
	float light = dot(paint.rgb, vec3(0.299, 0.587, 0.114));
	float across = UV.x + UV.y * 0.55;
	// The gleam crosses in the first part of each round and then rests.
	float at = fract(clock / mix(4.2, 2.6, level)) * 3.2 - 0.3;
	float gleam = exp(-pow((across - at) * mix(9.0, 6.0, level), 2.0)) + 0.5 * level * exp(-pow((across - at + 0.22) * 20.0, 2.0));
	vec3 sheen = mix(tint.rgb, vec3(1.0), 0.45);
	paint.rgb += sheen * gleam * (0.18 + 0.55 * light) * mix(0.55, 1.0, level);
	if (level > 0.75) {
		vec3 prism = 0.5 + 0.5 * cos(across * 7.0 - clock * 0.9 + vec3(0.0, 1.0, 2.4));
		paint.rgb += prism * (0.06 + 0.20 * light);
		vec2 cell = UV * 9.0;
		vec2 id = floor(cell);
		float seed = fract(sin(dot(id, vec2(12.99, 78.23))) * 4375.5);
		vec2 off = abs(fract(cell) - 0.5);
		float wink = pow(max(0.0, sin(clock * (1.2 + seed) + seed * 40.0)), 14.0);
		paint.rgb += vec3(1.0, 0.94, 0.78) * wink * max(0.0, 1.0 - (off.x + off.y) * 3.0 - 30.0 * off.x * off.y) * 1.4;
	}
	if (level > 0.25) {
		// Light on the silhouette: how much emptier it is a little further out.
		vec2 d = TEXTURE_PIXEL_SIZE * 7.0;
		float around = 0.25 * (texture(TEXTURE, UV + vec2(d.x, 0.0)).a + texture(TEXTURE, UV - vec2(d.x, 0.0)).a + texture(TEXTURE, UV + vec2(0.0, d.y)).a + texture(TEXTURE, UV - vec2(0.0, d.y)).a);
		float breath = 0.7 + 0.3 * sin(clock * 2.1);
		paint.rgb += tint.rgb * (1.0 - around) * breath * mix(0.5, 0.9, level);
		float outside = around * (1.0 - paint.a) * breath * mix(0.5, 0.85, level);
		paint.rgb = mix(tint.rgb, paint.rgb, paint.a / max(paint.a + outside, 0.001));
		paint.a += outside;
	}
	COLOR = paint;
}
