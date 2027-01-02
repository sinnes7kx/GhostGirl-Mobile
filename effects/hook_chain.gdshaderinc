// A chain of its own for an Eternal hook. Its greys are read as reflections, so it is metal and not a tint.
uniform int motion = 0;   // 0 reflections glide along it, 1 a light ticks from link to link, 2 it beats like a heart, 3 buds of light open along it
uniform float loose = 0.0;   // where it ends, if it hangs free: its light fades out there
uniform vec3 deep : source_color = vec3(0.05, 0.02, 0.10);
uniform vec3 metal : source_color = vec3(0.45, 0.20, 0.85);
uniform vec3 polish : source_color = vec3(0.90, 0.80, 1.0);
uniform vec3 light : source_color = vec3(0.60, 0.25, 1.0);

// `along` counts stretches of chain from her hand, `off` is how far from the middle, 1 at the edge of a link.
vec4 linked(vec4 link, float along, float off, float now) {
	float clock = mod(now, 628.3185307);
	float grey = dot(link.rgb, vec3(0.299, 0.587, 0.114));
	float pulse;
	float glide = 0.0;
	if (motion == 1) {
		float step_at = floor(clock * 3.0);
		float away = mod(along - step_at * 0.5 + 1.75, 3.5) - 1.75;
		pulse = exp(-away * away * 26.0) * exp(-fract(clock * 3.0) * 1.4);
	} else if (motion == 2) {
		float beat = fract(clock * 0.85 - along * 0.055);
		pulse = exp(-beat * 9.0) + exp(-(1.0 - beat) * 45.0) + 0.7 * exp(-abs(beat - 0.24) * 16.0);
	} else if (motion == 3) {
		// Every third link a bud opens and closes, each in its own time.
		float bud = floor(along / 1.5);
		float near = (along - (bud + 0.5) * 1.5) / 1.5;
		float open = pow(0.5 + 0.5 * sin(clock * 2.1 - bud * 1.9), 2.0);
		pulse = open * exp(-near * near * mix(70.0, 14.0, open));
		glide = 0.10 * sin(along * 2.6 - clock * 1.6);
	} else {
		pulse = pow(0.5 + 0.5 * sin(along * 1.15 - clock * 5.0), 7.0);
		glide = 0.20 * sin(along * 4.2 - clock * 3.2);
	}
	// Polished metal: a dark underside, its full colour, and a hard white highlight. A few wide reflections run
	// along it; finer ones would only flicker at the size it has on a phone.
	float seen = clamp((grey - 0.40) * 1.55 + glide, 0.0, 1.0);
	vec3 paint = mix(deep, metal, smoothstep(0.0, 0.30, seen));
	paint = mix(paint, polish, smoothstep(0.42, 0.80, seen));
	paint = mix(paint, vec3(1.0), smoothstep(0.84, 0.98, seen) * 0.85);
	paint += light * pulse * (0.25 + 0.75 * seen);
	float aura = exp(-off * off * 1.6) * smoothstep(2.0, 1.2, off) * (0.10 + 0.55 * pulse);
	aura *= loose > 0.0 ? smoothstep(loose, loose - 0.45, along) : 1.0;
	float a = link.a + aura * (1.0 - link.a);
	return vec4((clamp(paint, 0.0, 1.0) * link.a + light * aura * (1.0 - link.a)) / max(a, 0.001), a);
}
