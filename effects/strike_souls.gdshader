shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Soul Reaper: two crescent cuts cross where the blade bites, and five small souls rise out of them.
uniform float age = 0.0;
uniform float turn = 0.0;
uniform vec3 light : source_color = vec3(0.50, 0.20, 1.0);
uniform vec3 polish : source_color = vec3(0.90, 0.80, 1.0);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

// A crescent is one circle without another. It is swept from end to end and then thins away.
vec2 cut(vec2 p, float angle, float t) {
	if (t <= 0.0 || t >= 1.0) {
		return vec2(0.0);
	}
	float c = cos(angle);
	float s = sin(angle);
	p = vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
	p.x += 0.42;
	float sweep = 1.0 - pow(1.0 - clamp(t / 0.35, 0.0, 1.0), 3.0);
	float shown = smoothstep(0.0, 0.10, sweep * 2.1 - (p.y + 0.95));
	float thin = mix(0.15, 0.03, smoothstep(0.25, 1.0, t));
	float outer = length(p) - 0.80;
	float inner = length(p + vec2(thin * 1.5, 0.0)) - 0.80 - thin * 0.35;
	float body = smoothstep(0.012, -0.012, outer) * smoothstep(-0.02, 0.02, inner) * step(0.0, p.x);
	float edge = smoothstep(0.035, 0.0, abs(outer)) * body;
	float life = 1.0 - smoothstep(0.45, 1.0, t);
	return vec2(body, edge) * shown * life;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 cuts = cut(p, turn - 0.45, age / 0.62) + cut(p, turn + 3.1415927 + 0.75, (age - 0.11) / 0.62);
	vec3 glow = light * cuts.x * 1.15 + polish * cuts.y;
	float solid = cuts.x * 0.55;
	float rise = clamp((age - 0.12) / 0.88, 0.0, 1.0);
	float fade = smoothstep(0.0, 0.12, rise) * (1.0 - smoothstep(0.55, 1.0, rise));
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		float own = fract(sin(n * 12.99 + 2.0) * 43758.55);
		float high = (1.0 - pow(1.0 - rise, 2.0)) * (0.50 + 0.34 * own);
		vec2 at = vec2((n - 2.0) * 0.23 * (0.5 + 0.5 * rise), 0.22 - high - 0.10 * own);
		vec2 q = p - at;
		// Each leaves a tail that winds where it has been.
		float down = max(q.y, 0.0);
		q.x -= 0.055 * sin(down * 15.0 - rise * 13.0 + n * 2.0) * smoothstep(0.0, 0.2, down);
		float wide = mix(0.062, 0.012, clamp(down / 0.36, 0.0, 1.0));
		float body = smoothstep(wide, wide * 0.3, length(vec2(q.x, min(q.y, 0.0)))) * smoothstep(0.38, 0.0, down);
		// Two dark eyes make it a soul and not a spark.
		float eyes = smoothstep(0.016, 0.009, length(vec2(abs(q.x) - 0.021, (q.y - 0.004) * 0.7)));
		glow = mix(glow, mix(light, polish, smoothstep(0.30, 0.0, down)) * (1.0 - eyes), body * fade);
		glow += light * exp(-dot(q, q) * 60.0) * 0.5 * fade;
		solid = max(solid, body * fade * 0.85);
	}
	glow += mix(light, vec3(1.0), 0.6) * exp(-age * 24.0) * exp(-r * r * 8.0) * 1.5;
	COLOR = vec4(min(glow, vec3(1.0)), clamp(solid, 0.0, 1.0)) * vec4(tint.rgb, 1.0) * tint.a;
}
