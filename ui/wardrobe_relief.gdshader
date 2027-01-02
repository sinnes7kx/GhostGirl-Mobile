shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;
#include "res://effects/colour_drift.gdshaderinc"
// A painting raised into a rounded body. How far a spot stands out follows from how deep it lies
// inside the outline, so every sheet, dress and hairstyle works without a model of its own.
uniform sampler2D body : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D shoes : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D dress : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D hair : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D tie : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform bool use_shoes = false;
uniform vec4 dress_color : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(1.0);
// Position and size of the picture on its sheet, in UV.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 plane = vec2(2.0, 2.56);
uniform float thickness = 0.2;
// Mip level of the finest blur the roundness is read from; higher for larger pictures.
uniform float softness = 2.0;
uniform float glow = 0.0;
// Laid round a head of this radius whose crown is the middle of the picture; 0 stays flat.
uniform float wrap = 0.0;
uniform float knee = 0.62;
varying vec3 slope;

vec2 spot(vec2 uv, float lod) {
	vec2 margin = min(exp2(lod) * 0.5 / vec2(textureSize(body, 0)), region.zw * 0.25);
	return clamp(region.xy + uv * region.zw, region.xy + margin, region.xy + region.zw - margin);
}

float cover(vec2 uv, float lod) {
	vec2 at = spot(uv, lod);
	float legs = use_shoes && uv.y > knee ? textureLod(shoes, at, lod).a : textureLod(body, at, lod).a;
	return min(1.0, legs + textureLod(dress, at, lod).a + textureLod(hair, at, lod).a + textureLod(tie, at, lod).a);
}

float height(vec2 uv) {
	// Wide blurs only: a steep edge would smear the painting along her side as she turns.
	float inside = cover(uv, softness + 1.0) * 0.25 + cover(uv, softness + 2.0) * 0.35 + cover(uv, softness + 3.0) * 0.40;
	return smoothstep(0.15, 1.0, inside) * thickness;
}

void vertex() {
	vec2 pace = vec2(0.02, 0.02 * plane.x / plane.y);
	float here = height(UV);
	slope = vec3((height(UV - vec2(pace.x, 0.0)) - height(UV + vec2(pace.x, 0.0))) / (2.0 * pace.x * plane.x),
			(height(UV + vec2(0.0, pace.y)) - height(UV - vec2(0.0, pace.y))) / (2.0 * pace.y * plane.y), 1.0);
	vec2 from_head = VERTEX.xy + vec2(0.0, wrap);
	VERTEX.z += here + sqrt(max(0.0, wrap * wrap - dot(from_head, from_head)));
	slope = MODEL_NORMAL_MATRIX * slope;
}

vec4 over(vec4 a, vec4 b) {
	float alpha = a.a + b.a * (1.0 - a.a);
	return vec4((a.rgb * a.a + b.rgb * b.a * (1.0 - a.a)) / max(alpha, 0.0001), alpha);
}

void fragment() {
	vec2 at = spot(UV, 0.0);
	vec4 skin = use_shoes && UV.y > knee ? texture(shoes, at) : texture(body, at);
	vec4 locks = texture(hair, at);
	vec4 tails = texture(tie, at);
	float rest = min(locks.a, 1.0 - tails.a);
	locks = vec4((tails.rgb * tails.a + locks.rgb * rest) / max(tails.a + rest, 0.0001), tails.a + rest);
	vec4 paint = over(locks, over(texture(dress, at) * dress_color, skin)) * tint;
	paint.rgb = drifted(paint.rgb, TIME);
	// The moon stays where it is while she turns: cool light from the upper left, violet shade.
	vec3 n = normalize(slope);
	float lit = clamp(dot(n, normalize(vec3(-0.45, 0.55, 0.75))), 0.0, 1.0);
	vec3 shade = mix(vec3(0.60, 0.54, 0.76), vec3(1.10, 1.08, 1.12), smoothstep(0.05, 0.85, lit));
	float rim = pow(1.0 - abs(n.z), 3.0) * step(0.0, -n.x);
	ALBEDO = paint.rgb * mix(shade, vec3(1.15), glow) + vec3(0.16, 0.20, 0.34) * rim * (1.0 - glow);
	ALPHA = paint.a;
}
