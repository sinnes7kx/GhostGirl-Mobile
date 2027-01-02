shader_type canvas_item;
#include "res://effects/colour_drift.gdshaderinc"
// `nearer` marks everything in the cell that is closer to us than her palm.
uniform sampler2D nearer : filter_linear, repeat_disable, hint_default_black;
uniform vec2 cell;
uniform vec2 sheet = vec2(1600.0, 2048.0);
uniform float mirror = 1.0;
uniform vec2 views = vec2(1.0);
// A weapon seen from all round its shaft: how many pictures it has rolled, and where its shaft lies in one.
uniform float rolled = 0.0;
uniform float shaft = 0.5;
varying vec2 at;
varying vec4 tint;

void vertex() {
	at = vec2(VERTEX.x * mirror, VERTEX.y);
	tint = COLOR;
}

// One picture, drawn as it would look a little further round: what stands out from the shaft by r is seen
// r * cos(angle) high, so the two pictures beside an angle agree before they are mixed.
vec4 view(sampler2D sheet_of_views, vec2 uv, float index, float angle) {
	float count = views.x * views.y;
	float own = cos(index / count * 6.2831853);
	float now = cos(angle);
	float fits = abs(now) > 0.2 ? clamp(own / now, 0.5, 2.0) : 1.0;
	vec2 spot = clamp(vec2(uv.x, shaft + (uv.y - shaft) * fits), vec2(0.004), vec2(0.996));
	float i = mod(index, count);
	vec4 seen = texture(sheet_of_views, (vec2(mod(i, views.x), floor(i / views.x)) + spot) / views);
	return vec4(seen.rgb * seen.a, seen.a);
}

void fragment() {
	vec2 here = fract(UV * views);
	if (views.x > 1.0) {
		here = UV * views;
		float angle = rolled / (views.x * views.y) * 6.2831853;
		vec4 seen = mix(view(TEXTURE, here, floor(rolled), angle), view(TEXTURE, here, floor(rolled) + 1.0, angle), fract(rolled));
		COLOR = vec4(seen.rgb / max(seen.a, 0.001), seen.a) * tint;
	}
	COLOR.rgb = alive(COLOR, here, TIME);
	COLOR.a *= 1.0 - texture(nearer, (cell + at) / sheet).r;
}
