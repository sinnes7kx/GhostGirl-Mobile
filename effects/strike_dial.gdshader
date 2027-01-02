shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Keeper of Hours: the face of a watch opens where the hook bites. Its marks light one after another, two
// hands jump round it, and at the end the marks fly outward.
uniform float age = 0.0;
uniform float turn = 0.0;
uniform vec3 light : source_color = vec3(0.95, 0.74, 0.38);
uniform vec3 polish : source_color = vec3(0.90, 0.86, 1.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float hand(vec2 p, float angle, float len, float wide) {
	vec2 way = vec2(sin(angle), -cos(angle));
	float along = dot(p, way);
	float across = abs(dot(p, vec2(-way.y, way.x)));
	return smoothstep(wide, wide * 0.35, across + max(0.0, along) * wide * 0.5) * step(-0.05, along) * smoothstep(len, len - 0.03, along);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float open = 1.0 - pow(1.0 - clamp(age / 0.22, 0.0, 1.0), 3.0);
	float leave = smoothstep(0.58, 1.0, age);
	float fade = 1.0 - leave;
	float size = mix(0.12, 0.70, open);
	// The rim, and a thinner one inside it.
	float rims = smoothstep(0.017, 0.003, abs(r - size)) + 0.6 * smoothstep(0.012, 0.002, abs(r - size * 0.72));
	float round_at = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
	float mark = floor(round_at * 12.0 + 0.5);
	float off = abs(round_at * 12.0 - mark) / 12.0 * 6.2831853 * r;
	mark = mod(mark, 12.0);
	float quarter = step(mod(mark, 3.0), 0.5);
	float middle = size * 0.86 + leave * 0.26;
	float lit = smoothstep(0.0, 0.05, age - 0.05 - mark * 0.026);
	float marks = smoothstep(mix(0.014, 0.026, quarter), 0.006, off) * smoothstep(mix(0.045, 0.085, quarter), mix(0.035, 0.07, quarter), abs(r - middle)) * lit;
	// Six jumps, each with a small overshoot.
	float t = min(age, 0.6) * 10.0;
	float jump = floor(t) + 1.0 - exp(-fract(t) * 7.0) * cos(fract(t) * 9.0);
	float hands = hand(p, jump * 1.0471976, size * 0.66, 0.030) + hand(p, 2.6 + jump * 0.5235988, size * 0.42, 0.044);
	float flash = exp(-age * 22.0) * exp(-r * r * 7.0);
	float face = smoothstep(size, size - 0.03, r) * 0.30 * fade * open;
	vec3 glow = light * (rims * fade + marks * (1.0 - leave * leave)) * 1.1 + polish * hands * fade + mix(light, vec3(1.0), 0.6) * flash * 1.5;
	glow += light * 0.32 * exp(-abs(r - size) * 11.0) * fade * open * smoothstep(1.0, 0.85, r);
	float solid = clamp(max(face, max(hands, max(marks, rims)) * fade), 0.0, 1.0);
	COLOR = vec4(min(glow, vec3(1.0)), solid) * vec4(tint.rgb, 1.0) * tint.a;
}
