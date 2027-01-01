shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Dark Matter: everything falls inward in bent streaks until a black heart has swallowed it; then it breaks,
// and long thorns shoot out through a thin ring.
uniform float age = 0.0;
uniform float turn = 0.0;
uniform vec3 light : source_color = vec3(1.0, 0.12, 0.28);
uniform vec3 polish : source_color = vec3(1.0, 0.72, 0.76);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) + 3.1415927;
	float fall = clamp(age / 0.42, 0.0, 1.0);
	float burst = clamp((age - 0.42) / 0.58, 0.0, 1.0);
	// Streaks that wind in, faster and faster.
	float wound = a + 1.5 * log(r + 0.08) + turn;
	float lane = wound / 6.2831853 * 31.0;
	float own = hash(mod(floor(lane), 31.0));
	float head = mix(0.80 + own * 0.45, 0.0, fall * fall * (0.8 + own * 0.5));
	float streak = smoothstep(0.5, 0.05, abs(fract(lane) - 0.5)) * smoothstep(head + 0.34, head, r) * smoothstep(head - 0.03, head + 0.02, r) * step(burst, 0.0) * smoothstep(1.0, 0.75, r);
	float heart = mix(0.05, 0.25, fall) * (1.0 - smoothstep(0.0, 0.10, burst));
	float black = smoothstep(heart + 0.015, heart - 0.015, r) * step(0.01, heart);
	float lens = smoothstep(0.05, 0.0, abs(r - heart - 0.02)) * step(burst, 0.1);
	// Seven thorns, none as long as the next.
	float fan = (a + turn) / 6.2831853 * 7.0;
	float thorn_own = hash(mod(floor(fan), 7.0) + 3.0);
	float away = 1.0 - pow(1.0 - burst, 4.0);
	float tip = away * (0.55 + 0.42 * thorn_own);
	float base = burst * 0.55;
	float width = 0.060 * clamp((tip - r) / max(tip - base, 0.05), 0.0, 1.0) * (1.0 - burst);
	float across = abs(fract(fan) - 0.5) / 7.0 * 6.2831853 * r;
	float thorn = smoothstep(width, width * 0.5, across) * step(base * 0.9, r) * step(r, tip) * step(0.001, burst);
	float ring = smoothstep(0.05 * (1.0 - burst) + 0.004, 0.0, abs(r - away * 0.66)) * step(0.001, burst) * pow(1.0 - burst, 1.6);
	float flash = (exp(-age * 30.0) + step(0.001, burst) * exp(-burst * 11.0)) * exp(-r * r * 12.0);
	vec3 glow = light * streak * (0.55 + 0.7 * fall) + mix(light, polish, 0.5) * lens * (0.5 + 0.5 * fall) + light * ring * 1.3;
	glow += mix(light, polish, smoothstep(width * 0.7, 0.0, across)) * thorn + polish * flash * 1.3;
	glow += light * exp(-r * 4.5) * 0.45 * (1.0 - burst) * smoothstep(1.0, 0.8, r);
	float shade = exp(-r * r * 5.0) * 0.55 * fall * step(burst, 0.0);
	COLOR = vec4(min(glow * (1.0 - black), vec3(1.0)), clamp(max(black, max(shade, thorn * 0.9)), 0.0, 1.0)) * vec4(tint.rgb, 1.0) * tint.a;
}
