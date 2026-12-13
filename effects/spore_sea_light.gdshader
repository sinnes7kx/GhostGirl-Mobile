shader_type canvas_item;
render_mode unshaded;

uniform float dream_depth : hint_range(0.0, 1.0) = 0.0;
uniform vec4 spore_colour : source_color = vec4(0.77,0.42,0.90,1.0);
varying vec4 painting_tint;
uniform float drift_amount : hint_range(0.0, 0.30) = 0.18;

void vertex() {
	painting_tint = COLOR;
}

float gill_eye(vec2 p, vec2 origin, float time, float gate) {
	vec2 at = (p - origin) * vec2(1.0,2.0);
	float wake = smoothstep(0.13,0.82,sin(time));
	vec2 shape = at / vec2(1.0,max(0.15,wake));
	float lid = 1.0 - smoothstep(0.014,0.026,length(shape));
	float pupil = smoothstep(0.003,0.006,abs(shape.x + sin(time * 0.81) * 0.004));
	return lid * pupil * wake * gate;
}

void fragment() {
	vec2 p = UV;
	float t = TIME * 0.40;
		vec2 waves = vec2(sin(p.y * 13.0 + t + sin(p.x * 9.0 - t)), sin(p.x * 15.0 - t));
	vec2 edge = smoothstep(vec2(0.0), vec2(0.12), p) * (1.0 - smoothstep(vec2(0.88), vec2(1.0), p));
	vec4 painting = texture(TEXTURE, p + waves * edge * dream_depth * 0.014) * painting_tint;
	float luma = dot(painting.rgb, vec3(0.24, 0.68, 0.08));
	float scallop = sin(p.x * 17.0 + p.y * 6.0 + sin(p.y * 8.0 - t) * 1.6 + t);
	float cross_current = sin(p.x * 8.0 - p.y * 19.0 - t * 1.28);
	float ribbons = smoothstep(0.25, 1.0, scallop * 0.64 + cross_current * 0.36);
	vec3 violet = vec3(0.44, 0.13, 0.58);
	vec3 aqua = vec3(0.10, 0.48, 0.44);
	vec3 colour = mix(violet, aqua, 0.5 + 0.5 * sin(p.x * 7.0 - p.y * 5.0 + t));
	float gills = 1.0 - smoothstep(0.08, 0.35, length((p - vec2(0.13, 0.23)) * vec2(1.0, 1.15)));
	float far_caps = 1.0 - smoothstep(0.06, 0.23, distance(p, vec2(0.80, 0.19)));
	float breathing = 0.70 + 0.30 * sin(t * 2.4 + p.x * 5.0);
	float cap_light = (gills * 0.95 + far_caps * 0.85) * smoothstep(0.26, 0.66, luma) * breathing;
	float water = smoothstep(0.53, 0.83, p.y) * (1.0 - smoothstep(0.84, 0.96, p.y));
	painting.rgb += drift_amount * (colour * ribbons * (0.32 + water * 0.38) + mix(violet * 1.7, aqua * 1.3, p.x) * cap_light);
	float arc = sin(length((p - vec2(0.57,0.42)) * vec2(1.0,1.5)) * (19.0 + 5.0 * dream_depth) - t * 1.8 + scallop * 0.95);
	painting.rgb += spore_colour.rgb * smoothstep(0.68,1.0,arc) * dream_depth * drift_amount * 0.30;
	float wake = smoothstep(0.54,0.90,dream_depth);
	float eyes = gill_eye(p,vec2(0.15,0.26),t * 1.22,wake) + gill_eye(p,vec2(0.82,0.22),t * 0.91 + 1.2,wake);
	// A deeper room briefly exposes eyes between the gills as light pulses.
	painting.rgb += vec3(0.44,0.74,0.39) * eyes * (0.22 + 0.19 * dream_depth);
	COLOR = painting;
}
