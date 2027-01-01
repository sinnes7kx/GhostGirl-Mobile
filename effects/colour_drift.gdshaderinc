// The light that lives on rare cosmetics, shared by the game and the Wardrobe. Only arithmetic, no texture
// reads. A catalogue entry asks for it with `drift` or `living`; Cosmetics.shine() hands over these values.
// Light and dark stay close to what was painted, so the drawing can always be read.
uniform float drift = 0.0;        // seconds in which the colours pass over the piece; 0 stands still
uniform int living = 0;           // 1 clockwork, 2 void, 3 flame, 4 wing dust, 5 gleam
uniform float liveliness = 0.0;   // how strongly: Moonlit is gentle, Eternal the richest
uniform vec3 living_light : source_color = vec3(1.0);

// Every colour turned round the colour wheel by the same angle.
vec3 turned(vec3 paint, float turn) {
	float light = dot(paint, vec3(0.299, 0.587, 0.114));
	vec2 hue = vec2(dot(paint, vec3(0.596, -0.274, -0.322)), dot(paint, vec3(0.211, -0.523, 0.312)));
	hue = vec2(hue.x * cos(turn) - hue.y * sin(turn), hue.x * sin(turn) + hue.y * cos(turn));
	return clamp(vec3(light + 0.956 * hue.x + 0.621 * hue.y, light - 0.272 * hue.x - 0.647 * hue.y, light - 1.106 * hue.x + 1.703 * hue.y), 0.0, 1.0);
}

// Without a place on the picture the whole of it drifts at once.
vec3 drifted(vec3 paint, float now) {
	return drift > 0.0 ? turned(paint, fract(now / drift) * 6.2831853) : paint;
}

// Light broken by a prism: bent bands of colour run over the piece, and a thin bright edge goes with them.
vec3 prismatic(vec3 paint, vec2 uv, float now) {
	if (drift <= 0.0) {
		return paint;
	}
	float pass = fract(now / drift);
	float bend = uv.x * 0.95 + uv.y * 0.60 + 0.07 * sin(uv.y * 9.0 + pass * 6.2831853) + 0.05 * sin(uv.x * 13.0 - pass * 12.5663706);
	float band = bend - pass;
	float light = dot(paint, vec3(0.299, 0.587, 0.114));
	vec3 spectrum = 0.5 + 0.5 * cos(6.2831853 * (band + vec3(0.0, 0.33, 0.67)));
	spectrum *= light / max(dot(spectrum, vec3(0.299, 0.587, 0.114)), 0.18);
	spectrum = mix(spectrum, vec3(light), 0.16);   // as soft as light through glass
	vec3 shown = mix(turned(paint, sin(6.2831853 * band) * 0.9), spectrum, 0.46);
	float edge = smoothstep(0.075, 0.0, abs(fract(band * 2.0) - 0.5) * 0.5);
	return clamp(shown + vec3(0.95, 0.98, 1.0) * edge * (0.04 + 0.34 * light), 0.0, 1.0);
}

float living_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.55);
}

float living_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(living_hash(i), living_hash(i + vec2(1.0, 0.0)), f.x), mix(living_hash(i + vec2(0.0, 1.0)), living_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// `uv` is 0 to 1 over the one picture that is shown.
vec3 light_on(vec3 paint, vec2 uv, float now) {
	paint = prismatic(paint, uv, now);
	if (living == 0) {
		return paint;
	}
	float clock = mod(now, 628.3185307);
	float light = dot(paint, vec3(0.299, 0.587, 0.114));
	float strong = max(max(paint.r, paint.g), paint.b) - min(min(paint.r, paint.g), paint.b);
	vec2 from = uv - 0.5;
	if (living == 1) {
		// A hand of light goes round like the hand of a watch: it jumps, and stands until the next tick.
		float tick = floor(clock) + smoothstep(0.0, 0.16, fract(clock));
		float angle = atan(from.x, -from.y) / 6.2831853;
		float behind = fract(tick / 12.0 - angle);
		float hand = smoothstep(0.30, 0.0, behind) + smoothstep(0.02, 0.0, 1.0 - behind);
		float other = smoothstep(0.16, 0.0, abs(fract(angle + clock / 23.0) - 0.5)) * step(0.8, liveliness);
		float struck = exp(-fract(clock) * 5.0);
		paint += living_light * (0.10 + 1.0 * light) * (hand * (0.42 + 0.22 * struck) + other * 0.34) * liveliness;
	} else if (living == 2) {
		// Darkness turning inward, with a few stars in it; the coloured veins beat like a heart.
		float far = length(from);
		float turn = atan(from.y, from.x) + 2.2 * far * 3.0 + clock * 0.35;
		float cloud = living_noise(vec2(cos(turn), sin(turn)) * (1.6 + far * 4.0) + vec2(0.0, clock * 0.12));
		float beat = pow(0.5 + 0.5 * sin(clock * 2.6 - far * 9.0), 4.0);
		vec2 patch_at = floor(uv * 34.0);
		float own = living_hash(patch_at);
		float star = step(0.955, own) * pow(0.5 + 0.5 * sin(clock * (1.0 + own * 1.7) + own * 90.0), 6.0) * smoothstep(0.42, 0.08, length(fract(uv * 34.0) - 0.5));
		float dark = smoothstep(0.34, 0.06, light);
		paint += living_light * (dark * smoothstep(0.42, 0.85, cloud) * 0.42 + smoothstep(0.12, 0.5, strong) * beat * 0.62) * liveliness;
		paint += mix(living_light, vec3(1.0), 0.65) * star * liveliness * 0.85;
	} else if (living == 3) {
		// Cold fire climbs through whatever already glows.
		float lick = living_noise(vec2(uv.x * 9.0 + sin(clock * 0.8 + uv.y * 7.0) * 0.5, uv.y * 7.0 + clock * 2.3)) * 0.62 + living_noise(vec2(uv.x * 21.0, uv.y * 15.0 + clock * 4.1)) * 0.38;
		float fire = smoothstep(0.06, 0.40, strong);
		paint *= 1.0 - fire * 0.22 * liveliness * (1.0 - lick);
		paint += living_light * fire * smoothstep(0.38, 0.80, lick) * (0.35 + 0.75 * light) * 1.15 * liveliness;
		paint += vec3(1.0, 0.95, 1.0) * fire * smoothstep(0.74, 0.92, lick) * 0.55 * liveliness;
	} else if (living == 4) {
		// Powder on a wing: its colour depends on where the light comes from, so it slides over both wings alike.
		float side = abs(from.x);
		float film = side * 1.7 + uv.y * 0.8 + light * 0.7 - clock * 0.11;
		vec3 powder = 0.5 + 0.5 * cos(6.2831853 * (film + vec3(0.0, 0.18, 0.42)));
		paint = mix(paint, powder * light * 1.9 * mix(vec3(1.0), living_light, 0.5), 0.55 * liveliness * smoothstep(0.04, 0.25, side));
		float own = living_hash(floor(uv * 40.0));
		paint += living_light * step(0.90, own) * pow(0.5 + 0.5 * sin(clock * (0.9 + own) + own * 70.0), 10.0) * (0.25 + light) * 0.9 * liveliness;
	} else {
		// A slow shine on polished metal, then a rest.
		float run = fract(clock * 0.21) * 2.8 - 0.4;
		float gleam = smoothstep(0.17, 0.0, abs(uv.x + uv.y * 0.45 - run));
		paint += living_light * gleam * (0.12 + 0.9 * light) * liveliness;
	}
	return clamp(paint, 0.0, 1.0);
}

// The soft haze painted round a piece keeps still; only the piece itself is alive.
vec3 alive(vec4 paint, vec2 uv, float now) {
	return mix(paint.rgb, light_on(paint.rgb, uv, now), living == 0 ? 1.0 : smoothstep(0.35, 0.85, paint.a));
}
