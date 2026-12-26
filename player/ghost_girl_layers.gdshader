shader_type canvas_item;
// Body, dress and hair share the same cells, so one UV finds all three.
uniform sampler2D dress : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform sampler2D hair : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
// Ribbons and tails tied into her hair; visible parts only, so they fit any dress.
uniform sampler2D tie : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
// A dress of another shape shows other parts of her: it brings its own body layer.
uniform sampler2D other_body : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform bool use_other_body = false;
uniform vec4 dress_color : source_color = vec4(1.0);
uniform vec4 hair_color : source_color = vec4(1.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// Straight-alpha "a over b".
vec4 over(vec4 a, vec4 b) {
	float alpha = a.a + b.a * (1.0 - a.a);
	return vec4((a.rgb * a.a + b.rgb * b.a * (1.0 - a.a)) / max(alpha, 0.0001), alpha);
}

void fragment() {
	vec4 body = use_other_body ? texture(other_body, UV) : texture(TEXTURE, UV);
	vec4 cloth = texture(dress, UV) * dress_color;
	vec4 locks = texture(hair, UV) * hair_color;
	vec4 tails = texture(tie, UV) * hair_color;
	// Tie and hair meet edge to edge, so their coverage adds up instead of overlapping.
	float rest = min(locks.a, 1.0 - tails.a);
	locks = vec4((tails.rgb * tails.a + locks.rgb * rest) / max(tails.a + rest, 0.0001), tails.a + rest);
	COLOR = over(locks, over(cloth, body)) * tint;
}
