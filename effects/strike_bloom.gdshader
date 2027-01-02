shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Rose Scythe: a rose opens where the blade bites, ring by ring, and then its petals come loose and drift down.
uniform float age = 0.0;
uniform float turn = 0.0;
uniform vec3 light : source_color = vec3(0.94, 0.21, 0.48);
uniform vec3 polish : source_color = vec3(1.0, 0.86, 0.90);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// One petal pointing up from `p` = 0: x is its body, y its bright rim.
vec2 petal(vec2 p, float len, float wide) {
	float t = clamp(p.y / len, 0.0, 1.0);
	float half_width = wide * sqrt(max(t, 0.0)) * (1.0 - 0.55 * t * t * t);
	float off = abs(p.x) - half_width;
	float tip = p.y - len * (1.0 - 0.10 * exp(-p.x * p.x / (wide * wide * 0.06)));
	float d = max(max(off, tip), -p.y);
	return vec2(smoothstep(0.010, -0.010, d), smoothstep(0.035, 0.0, abs(d + 0.008)) * step(d, 0.01));
}

vec2 rotated(vec2 p, float a) {
	return vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float leave = smoothstep(0.46, 1.0, age);
	// A short soft flash as it bites; after that only a breath of the rose is left.
	float fade = (1.0 - leave) * mix(0.14, 0.50, exp(-age * 11.0));
	vec3 glow = vec3(0.0);
	float solid = 0.0;
	// Three rings, the outer one first, so that the inner petals lie on top.
	for (int ring = 0; ring < 3; ring++) {
		float n = 7.0 - float(ring);
		float open = 1.0 - pow(1.0 - clamp((age - 0.03 * float(2 - ring)) / 0.34, 0.0, 1.0), 3.0);
		float len = mix(0.08, 0.38 - 0.10 * float(ring), open);
		float round_at = atan(p.x, p.y) - turn * 0.25 - (1.0 - open) * 1.3 + float(ring) * 0.55;
		float slice = 6.2831853 / n;
		float own = mod(round_at + slice * 0.5, slice) - slice * 0.5;
		// Neighbours overlap: each petal is looked up together with the one beside it.
		for (int side = 0; side < 2; side++) {
			float a = own - (side == 0 ? 0.0 : sign(own) * slice);
			vec2 leaf = petal(vec2(sin(a), cos(a)) * r, len, len * 0.52);
			vec3 paint = mix(light * (0.10 + 0.10 * float(ring)), light * (0.55 + 0.12 * float(ring)), smoothstep(0.15, 1.0, r / max(len, 0.01)));
			paint = mix(paint, mix(light, polish, 0.45), leaf.y * 0.50);
			float cover = leaf.x * fade * smoothstep(0.0, 0.05, age);
			glow = mix(glow, paint, cover);
			solid = max(solid, cover);
		}
	}
	float heart = smoothstep(0.10, 0.03, r) * fade * smoothstep(0.1, 0.25, age);
	glow = mix(glow, polish, heart * 0.8);
	// Six petals that come loose, sway and sink.
	float away = clamp((age - 0.34) / 0.66, 0.0, 1.0);
	float seen = smoothstep(0.0, 0.15, away) * (1.0 - smoothstep(0.60, 1.0, away));
	for (int i = 0; i < 6; i++) {
		float n = float(i);
		float own = fract(sin(n * 78.23 + 1.0) * 43758.55);
		float way = n * 1.0471976 + own * 0.7;
		vec2 at = vec2(sin(way), -cos(way)) * (0.34 + 0.42 * away * (0.7 + 0.3 * own));
		at += vec2(0.06 * sin(away * 7.0 + n * 2.1), 0.26 * away * away);
		vec2 q = rotated(p - at, way + away * (2.5 + 2.0 * own));
		q.x /= 0.45 + 0.55 * abs(cos(away * 6.0 + n));   // it turns over as it falls
		vec2 leaf = petal(q + vec2(0.0, 0.08), 0.17, 0.085);
		glow = mix(glow, mix(light * 0.6, polish, leaf.y * 0.4), leaf.x * seen * 0.40);
		solid = max(solid, leaf.x * seen * 0.40);
	}
	glow += light * 0.30 * exp(-r * r * 5.0) * fade;
	glow += mix(light, vec3(1.0), 0.6) * exp(-age * 24.0) * exp(-r * r * 14.0) * 0.7;
	glow *= smoothstep(1.0, 0.86, r);
	solid *= smoothstep(1.0, 0.86, r);
	COLOR = vec4(min(glow, vec3(1.0)), clamp(solid, 0.0, 1.0)) * vec4(tint.rgb, 1.0) * tint.a;
}
