shader_type canvas_item;
#include "res://effects/colour_drift.gdshaderinc"
// Moonlight on the pieces she wears on her head: a slow gleam runs over the metal, pearls and gems
// spark one after another, and a halo gives off a soft breath of light.
uniform float halo : hint_range(0.0, 1.0) = 0.0;
uniform float sweep : hint_range(0.0, 1.0) = 0.5;
uniform float twinkle : hint_range(0.0, 1.0) = 0.5;
varying vec4 tint;
uniform vec4 light : source_color = vec4(0.80, 0.84, 1.0, 1.0);

void vertex() {
	tint = COLOR;
}

float luma(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void fragment() {
	vec4 piece = texture(TEXTURE, UV);
	piece.rgb = drifted(piece.rgb, TIME);
	vec3 lit = piece.rgb;
	float l = luma(piece.rgb);
	// The gleam passes in a second and then lets the piece rest.
	float along = UV.x + UV.y * 0.45;
	float run = fract(TIME * 0.19) * 3.4 - 0.4;
	float gleam = smoothstep(0.13, 0.0, abs(along - run));
	lit += light.rgb * gleam * sweep * (0.18 + 0.75 * smoothstep(0.35, 0.85, l));
	// Each small patch keeps its own time, so the sparks never come together.
	vec2 patch_at = floor(UV * 26.0);
	float own = hash(patch_at);
	float beat = pow(max(sin(TIME * (1.1 + own * 1.3) + own * 6.283), 0.0), 18.0);
	lit += vec3(1.0, 0.97, 1.0) * beat * twinkle * smoothstep(0.66, 0.92, l) * 0.8;
	// Light around the piece, read from its own softened outline.
	float breath = 0.78 + 0.22 * sin(TIME * 1.35);
	float near = textureLod(TEXTURE, UV, 3.6).a * 0.55 + textureLod(TEXTURE, UV, 5.0).a * 0.75;
	float aura = near * halo * breath * 0.62 * (1.0 - piece.a);
	lit += light.rgb * halo * breath * 0.10;
	float a = piece.a + aura;
	COLOR = vec4((min(lit, vec3(1.0)) * piece.a + light.rgb * aura) / max(a, 0.0001), a) * tint;
}
