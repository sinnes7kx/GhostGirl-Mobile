shader_type canvas_item;
// Body, dress and hair share the same cells, so one UV finds all three.
uniform sampler2D dress : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D hair : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
// Ribbons and tails tied into her hair; visible parts only, so they fit any dress.
uniform sampler2D tie : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
// A dress of another shape shows other parts of her: it brings its own body layer.
uniform sampler2D other_body : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform bool use_other_body = false;
// Her legs in stockings and shoes, under any dress; `legs` marks the bare ones they take the place of.
uniform sampler2D shoes : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D legs : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float lift = 0.0; // the heel raises all of her, in texels
uniform vec4 dress_color : source_color = vec4(1.0);
uniform vec4 hair_color : source_color = vec4(1.0);
// How far the painted light goes: 0 shows the sheets as they were rendered, 1 is the full look.
uniform float shading : hint_range(0.0, 1.5) = 1.0;
// One picture on a sheet, in texels. Neighbours are never read from the next picture.
uniform vec2 cell = vec2(200.0, 256.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
	VERTEX.y -= lift;
}

// Straight-alpha "a over b".
vec4 over(vec4 a, vec4 b) {
	float alpha = a.a + b.a * (1.0 - a.a);
	return vec4((a.rgb * a.a + b.rgb * b.a * (1.0 - a.a)) / max(alpha, 0.0001), alpha);
}

float luma(vec3 c) {
	return dot(c, vec3(0.30, 0.59, 0.11));
}

// How bright the same material is a little further on; where it ends, it stays as it is here.
float next_to(vec4 there, float here) {
	return mix(here, luma(there.rgb), smoothstep(0.5, 0.95, there.a));
}

// x: how much this spot turns to the light, y: how much it stands out from what is around it.
vec2 relief(vec4 lit_side, vec4 dark_side, vec4 left, vec4 right, float here) {
	float a = next_to(lit_side, here);
	float b = next_to(dark_side, here);
	return vec2(b - a, here - (a + b + next_to(left, here) + next_to(right, here)) * 0.25) / (here + 0.30);
}
// Evenly lit material keeps its own colour; only what turns away goes violet.
vec3 tone(vec3 shadow, vec3 light, float s) {
	return s < 0.5 ? mix(shadow, vec3(1.0), s * 2.0) : mix(vec3(1.0), light, s * 2.0 - 1.0);
}
// A macro, because a function cannot take both TEXTURE and a uniform sampler.
#define LOOK(layer, off, more) textureLod(layer, clamp(UV + (off), box.xy, box.zw), lod + more)
#define RELIEF(layer, here) relief(LOOK(layer, to_light * 1.6, 0.0), LOOK(layer, -to_light * 1.6, 0.0), LOOK(layer, wide, 1.0), LOOK(layer, -wide, 1.0), here)

void fragment() {
	vec4 body = use_other_body ? texture(other_body, UV) : texture(TEXTURE, UV);
	vec4 shod = texture(shoes, UV);
	body.a *= 1.0 - texture(legs, UV).r;
	body = over(shod, body);
	vec4 cloth = texture(dress, UV) * dress_color;
	vec4 locks = texture(hair, UV) * hair_color;
	vec4 tails = texture(tie, UV) * hair_color;
	// Tie and hair meet edge to edge, so their coverage adds up instead of overlapping.
	float rest = min(locks.a, 1.0 - tails.a);
	locks = vec4((tails.rgb * tails.a + locks.rgb * rest) / max(tails.a + rest, 0.0001), tails.a + rest);
	vec4 girl = over(locks, over(cloth, body));
	if (shading > 0.0 && girl.a > 0.004) {
		vec2 texel = TEXTURE_PIXEL_SIZE;
		vec2 size = cell * texel;
		vec4 box = vec4(floor(UV / size) * size + texel, (floor(UV / size) + 1.0) * size - texel);
		// The moon hangs up and to the left of the picture, whichever way she faces or tilts.
		vec2 across = dFdx(UV) / texel;
		float dot_size = max(length(across), 0.0001);
		float side = clamp(across.x / dot_size * 3.0, -1.0, 1.0);
		vec2 to_light = vec2(-0.62 * side, -0.78) * texel;
		vec2 wide = vec2(-5.0 * side, 2.0) * texel;
		float lod = max(log2(dot_size), 0.0);
		float is_hair = locks.a;
		float is_cloth = cloth.a * (1.0 - is_hair);
		float l = luma(girl.rgb);
		vec3 lit = girl.rgb;
		if (is_hair > 0.5) {
			bool tied = tails.a > 0.5;
			vec2 r = tied ? RELIEF(tie, l) : RELIEF(hair, l);
			r *= smoothstep(0.6, 0.98, is_hair); // where two materials share a pixel it has no slope of its own
			float s = clamp(0.5 + r.x * 1.6 + r.y * 3.1, 0.0, 1.0);
			lit *= tone(vec3(0.66, 0.66, 0.90), vec3(1.12, 1.12, 1.13), s);
			lit *= mix(vec3(0.74, 0.72, 0.98), vec3(1.04, 1.03, 1.05), smoothstep(0.25, 0.68, l));
			// The gloss runs round her head at one depth below its outline, broken up by the strands.
			vec2 up = vec2(0.0, -texel.y);
			vec2 lean = vec2(to_light.x * 6.0, 0.0);
			float inside = textureLod(hair, clamp(UV + up * 15.0 + lean, box.xy, box.zw), 3.0).a;
			float beyond = textureLod(hair, clamp(UV + up * 29.0 + lean, box.xy, box.zw), 3.0).a;
			float band = smoothstep(0.35, 0.95, inside) * (1.0 - smoothstep(0.05, 0.75, beyond));
			lit += vec3(0.26, 0.27, 0.30) * band * smoothstep(0.30, 0.85, s) * smoothstep(0.35, 0.75, l);
			lit += vec3(0.12, 0.13, 0.16) * smoothstep(0.62, 1.0, s) * smoothstep(0.4, 0.8, l);
		} else if (is_cloth > 0.5) {
			float plain = luma(texture(dress, UV).rgb);
			vec2 r = RELIEF(dress, plain);
			r *= smoothstep(0.6, 0.98, is_cloth);
			float s = clamp(0.5 + r.x * 3.0 + r.y * 5.0, 0.0, 1.0);
			lit *= tone(vec3(0.70, 0.62, 0.88), vec3(1.08, 1.06, 1.06), s);
			lit *= mix(vec3(0.84, 0.76, 0.96), vec3(1.08, 1.06, 1.07), smoothstep(0.62, 0.86, plain + (1.0 - smoothstep(0.25, 0.6, plain))));
			lit += vec3(0.17, 0.155, 0.19) * smoothstep(0.62, 1.0, s) * (0.35 + 0.65 * plain);
		} else if (shod.a > 0.5) {
			// Stockings and shoes: soft folds, and a gleam on what already shines.
			vec2 r = RELIEF(shoes, l);
			r *= smoothstep(0.6, 0.98, shod.a);
			float s = clamp(0.52 + r.x * 1.8 + r.y * 2.4, 0.0, 1.0);
			lit *= tone(vec3(0.74, 0.68, 0.90), vec3(1.10, 1.08, 1.09), s);
			lit += vec3(0.20, 0.19, 0.22) * smoothstep(0.66, 1.0, s) * smoothstep(0.55, 0.9, l);
		} else {
			vec2 r = use_other_body ? RELIEF(other_body, l) : RELIEF(TEXTURE, l);
			r *= smoothstep(0.6, 0.98, girl.a - is_hair - is_cloth);
			float s = clamp(0.55 + r.x * 1.5 + r.y * 1.7, 0.0, 1.0);
			lit *= tone(vec3(0.84, 0.74, 0.90), vec3(1.07, 1.05, 1.05), s);
			lit *= mix(vec3(0.94, 0.82, 0.98), vec3(1.12, 1.06, 1.05), smoothstep(0.45, 0.80, l));
			// Her eyes are hollow: no light comes back out of them.
			lit = mix(girl.rgb, lit, smoothstep(0.18, 0.5, l));
		}
		// Moonlight from behind catches the outline on its side.
		vec2 out_there = clamp(UV + to_light * 3.4, box.xy, box.zw);
		float covered = textureLod(hair, out_there, lod).a + textureLod(dress, out_there, lod).a + textureLod(tie, out_there, lod).a + textureLod(shoes, out_there, lod).a
				+ (use_other_body ? textureLod(other_body, out_there, lod).a : textureLod(TEXTURE, out_there, lod).a);
		lit += vec3(0.30, 0.36, 0.52) * (1.0 - min(covered, 1.0)) * (0.25 + 0.75 * smoothstep(0.1, 0.5, l));
		girl.rgb = clamp(mix(girl.rgb, lit, shading), 0.0, 1.0);
	}
	COLOR = girl * tint;
}
