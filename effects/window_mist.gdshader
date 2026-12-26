shader_type canvas_item;
render_mode unshaded;
// Night mist rolling in from outside. It swells towards us from `source`, so it comes into
// the room instead of sliding past, and sinks once it is over the edge at `sill`.
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec4 tint : source_color = vec4(0.72, 0.70, 0.93, 1.0);
uniform vec4 area = vec4(420.0, 360.0, 1000.0, 330.0);   // the rectangle it is drawn in, room pixels
uniform vec2 source = vec2(880.0, 470.0);
uniform vec2 sides = vec2(560.0, 1240.0);                 // where it thins out left and right
uniform float side_soft = 150.0;
uniform vec4 rise = vec4(380.0, 540.0, 600.0, 680.0);     // clear, full, full, clear, from top to bottom
uniform float sill = 540.0;
uniform float density : hint_range(0.0, 1.0) = 0.5;
uniform float pace = 0.09;

float cloud(vec2 p, float age, float shift) {
	vec2 q = (p - source) * mix(1.25, 0.62, age);          // the same puff, nearer and larger
	q.y -= max(p.y - sill, 0.0) * age * 0.9;
	q = q / vec2(520.0, 300.0) + shift;
	return texture(noise_tex, q).r * 0.62 + texture(noise_tex, q * 2.3 + 0.37).r * 0.38;
}

void fragment() {
	vec2 p = area.xy + UV * area.zw;
	float t = TIME * pace;
	float a = fract(t);
	float b = fract(t + 0.5);
	// Two generations of puffs; each fades out before it starts again.
	float n = mix(cloud(p, a, floor(t) * 0.317), cloud(p, b, floor(t + 0.5) * 0.317 + 0.53), abs(a * 2.0 - 1.0));
	float edge = (n - 0.5) * 150.0;                         // ragged borders, no straight bank
	float shape = smoothstep(sides.x, sides.x + side_soft, p.x + edge) * (1.0 - smoothstep(sides.y - side_soft, sides.y, p.x + edge));
	shape *= smoothstep(rise.x, rise.y, p.y + edge * 0.6) * (1.0 - smoothstep(rise.z, rise.w, p.y + edge * 0.3));
	vec2 rim = min(UV, 1.0 - UV) * area.zw;
	shape *= smoothstep(0.0, 24.0, min(rim.x, rim.y));
	COLOR = vec4(tint.rgb + (n - 0.5) * 0.22, shape * smoothstep(0.34, 0.66, n) * density);
}
