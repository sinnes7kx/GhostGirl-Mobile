shader_type canvas_item;
render_mode unshaded;
// Painted confetti in one draw call: it bursts out, the air stops it, it hangs for a breath and then
// flutters down, turning over, swaying and catching the light. Every piece knows its whole path from
// four random numbers, so nothing is rebuilt or moved by script.
uniform float age = 0.0;
uniform vec2 screen = vec2(1280.0, 720.0);
uniform vec2 source = vec2(640.0, 340.0);   // where it bursts from, on the screen
uniform vec2 aim = vec2(0.0, -0.45);        // which way the whole burst leans
uniform float cone = 1.0;                   // 1 all around, less when it is fired like a cannon
uniform float force = 1.0;
uniform float large = 1.0;
uniform float near_from = 0.0;              // which depths this layer has: 0 far, 1 close to her eyes
uniform float near_to = 1.0;
uniform float first = 0.0;                  // first painting of the strip of six that is used
uniform float gone = 0.0;                   // 0 to 1 while it gathers again and carries her off
varying vec2 look;                          // light on the piece, and how visible it is

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec2 corner = UV - 0.5;
	float depth = mix(near_from, near_to, dice.z);
	float tall = screen.y;
	float phase = dice.w * 6.2831853;
	float way = dice.x * 6.2831853;
	// Thrown hard, and stopped by the air within a second; the light ones stop first.
	float drag = mix(3.8, 2.4, depth);
	vec2 throw_way = vec2(cos(way) * 1.35, sin(way) * 0.85) * cone + aim;
	float pace = mix(0.45, 2.9, pow(dice.y, 0.7)) * force * mix(0.75, 1.25, depth);
	vec2 at = source + throw_way * pace * tall * (1.0 - exp(-drag * age)) / drag;
	// It only slowly remembers that it has to fall.
	float sink = max(0.0, age - (1.0 - exp(-1.1 * age)) / 1.1);
	float flutter = sin(age * mix(1.1, 2.0, dice.y) + phase);
	at.y += sink * tall * mix(0.060, 0.150, depth) * mix(0.8, 1.2, dice.w) + abs(flutter) * tall * 0.010;
	at.x += flutter * tall * mix(0.018, 0.050, depth) * (1.0 - exp(-age));
	// Whatever has left at the bottom comes again from above, so the air stays alive.
	float margin = tall * 0.12;
	if (at.y > tall + margin) {
		at.y = mod(at.y + margin, tall + 2.0 * margin) - margin;
	}
	float whirl = phase * 3.0 + gone * 7.0;
	vec2 gather = vec2(screen.x * 0.5, tall * (0.47 - 0.5 * gone * gone)) + vec2(cos(whirl) * 0.7, sin(whirl)) * tall * 0.24;
	at = mix(at, gather, smoothstep(0.0, 0.55, gone));

	float wild = age + 2.6 * (1.0 - exp(-2.2 * age));   // spins fast at first, then lazily
	float side = dice.x > 0.5 ? 1.0 : -1.0;
	float turn = phase + side * wild * mix(0.5, 1.5, dice.y) + 0.35 * flutter;
	float over = phase * 2.0 + wild * mix(1.1, 2.6, dice.w);
	float face = cos(over);
	float extent = tall * mix(0.045, 0.150, depth * depth) * large * smoothstep(0.0, 0.18, age + 0.04) * step(0.0, age);
	vec2 body = corner * extent * vec2(1.0, mix(0.22, 1.0, abs(face)));
	VERTEX = at + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * body;
	float glint = pow(abs(face), 24.0);
	look = vec2(mix(0.55, 1.0, abs(face)) * mix(0.62, 1.0, depth) + glint * 0.55, mix(0.60, 1.0, depth));
	float cell = first + min(floor(fract(dice.w * 7.31 + dice.y) * (6.0 - first)), 5.0 - first);
	UV = vec2((cell + clamp(UV.x, 0.01, 0.99)) / 6.0, UV.y);
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	COLOR = vec4(paint.rgb * look.x, paint.a * look.y * COLOR.a);
}
