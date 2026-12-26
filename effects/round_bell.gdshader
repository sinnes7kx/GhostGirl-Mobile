shader_type canvas_item;
render_mode unshaded;
// A bell of revolution: the painted skin is laid round its true profile, turned, lit, and hollow below.
// All lengths in pixels of the painting it came from (180 x 166, axle at x 90).
uniform float twist = 0.0;                                  // which side is towards us
uniform float below : hint_range(0.0, 0.6) = 0.27;          // how far from beneath we look
uniform bool hollow_part = false;                           // draw the inside instead of the metal
uniform float clapper = 0.0;                                // sideways, in pixels
uniform bool has_clapper = false;
uniform vec3 lamp = vec3(-0.55, -0.45, 0.62);
varying float shown;                                        // the skin's alpha is its engraving, not its cover
const float TOP = 6.0;
const float RIM = 134.0;
const float SKIN[10] = float[](18.0, 35.0, 47.0, 50.5, 52.0, 56.0, 60.0, 66.0, 77.0, 83.0);
const float HIGH[10] = float[](6.0, 16.0, 25.0, 37.0, 59.0, 79.0, 93.0, 104.0, 118.0, 134.0);

float radius(float h) {
	h = clamp(h, TOP, RIM);
	for (int i = 0; i < 9; i++) {
		if (h <= HIGH[i + 1]) {
			float u = (h - HIGH[i]) / (HIGH[i + 1] - HIGH[i]);
			float a = i > 0 ? (SKIN[i + 1] - SKIN[i - 1]) / (HIGH[i + 1] - HIGH[i - 1]) : 2.2;
			float b = i < 8 ? (SKIN[i + 2] - SKIN[i]) / (HIGH[i + 2] - HIGH[i]) : 0.25;
			float d = HIGH[i + 1] - HIGH[i], v = 1.0 - u;    // a smooth curve through the profile
			return SKIN[i] * v * v * (1.0 + 2.0 * u) + a * d * u * v * v + SKIN[i + 1] * u * u * (3.0 - 2.0 * u) - b * d * u * u * v;
		}
	}
	return SKIN[9];
}

void vertex() { shown = COLOR.a; }

void fragment() {
	vec2 p = UV * vec2(180.0, 166.0);
	float x = p.x - 90.0;
	if (!hollow_part) {
		// The lowest point of the skin that lies in front of this pixel.
		float h = p.y, back = 1.0;
		for (int i = 0; i < 12; i++) {
			float r = radius(h);
			back = 1.0 - (x * x) / (r * r);
			h = mix(h, p.y + below * r * sqrt(max(back, 0.0)), 0.8);
		}
		float r = radius(h);
		float s = x / r;
		float cover = clamp((r - abs(x)) * 0.9 + 0.5, 0.0, 1.0) * clamp((RIM - h) * 0.9 + 0.6, 0.0, 1.0) * clamp((h - TOP) * 0.6 + 0.5, 0.0, 1.0);
		float z = sqrt(max(1.0 - s * s, 0.0));
		float around = atan(s, z) + twist;
		vec2 uv = vec2(fract(around / (TAU / 3.0) + 0.5), clamp((h - TOP) / (RIM - TOP), 0.004, 0.996));
		vec4 skin = textureLod(TEXTURE, uv, 0.0);
		vec2 px = vec2(1.0 / 320.0, 1.0 / 288.0);
		float gx = textureLod(TEXTURE, vec2(fract(uv.x + px.x * 1.5), uv.y), 0.0).a - textureLod(TEXTURE, vec2(fract(uv.x - px.x * 1.5), uv.y), 0.0).a;
		float gy = textureLod(TEXTURE, uv + vec2(0.0, px.y * 1.5), 0.0).a - textureLod(TEXTURE, uv - vec2(0.0, px.y * 1.5), 0.0).a;
		float flare = (radius(h + 2.0) - radius(h - 2.0)) / 4.0;
		vec3 n = normalize(vec3(s, -flare, z));
		n = normalize(n - vec3(z, 0.0, -s) * gx * 1.15 - vec3(0.0, 1.0, 0.0) * gy * 1.15);
		vec3 l = normalize(lamp);
		float lit = max(dot(n, l), 0.0);
		float gleam = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), 34.0);
		float broad = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), 7.0);
		float bounce = max(dot(n, normalize(vec3(0.75, 0.55, 0.15))), 0.0);
		float moon = pow(1.0 - z, 2.6);
		vec3 c = skin.rgb * (vec3(0.17, 0.14, 0.24) + vec3(1.42, 1.18, 1.06) * lit + vec3(0.34, 0.20, 0.13) * bounce);
		c += skin.rgb * vec3(1.35, 1.05, 0.85) * broad * 0.30 + vec3(1.0, 0.80, 0.62) * gleam * 0.34;
		c += vec3(0.50, 0.42, 0.92) * moon * (s < 0.0 ? 0.55 : 0.34);
		c *= mix(0.55, 1.0, smoothstep(TOP, TOP + 12.0, h));                      // under the yoke
		c += vec3(0.55, 0.36, 0.26) * smoothstep(3.5, 0.5, RIM - h) * (0.25 + lit); // the lip catches light
		COLOR = vec4(c, cover * shown);
	} else {
		// Looking up into it: an ellipse, and behind it the far inner wall.
		vec2 e = vec2(x / 81.5, (p.y - RIM) / (81.5 * below));
		float d = length(e);
		float cover = clamp((1.0 - d) * 24.0 + 0.5, 0.0, 1.0);
		float up = clamp((1.0 - e.y) * 0.5, 0.0, 1.0);                             // deeper into the bell
		vec2 wall = vec2(e.x, sqrt(max(1.0 - e.x * e.x, 0.0)));
		float side = clamp(dot(normalize(vec2(-wall.x, 0.55)), normalize(vec2(-0.7, 0.6))), 0.0, 1.0);
		vec3 c = mix(vec3(0.27, 0.17, 0.17), vec3(0.035, 0.022, 0.05), pow(up, 0.55)) * (0.45 + 0.95 * side);
		c *= 0.94 + 0.06 * sin((e.y * 0.5 + e.x * e.x * 0.35) * 60.0);              // turned on a lathe
		c += vec3(0.42, 0.27, 0.22) * smoothstep(0.90, 0.985, d) * (0.35 + 0.65 * side) * smoothstep(-0.04, 0.22, e.y);
		if (has_clapper) {
			vec2 q = (p - vec2(90.0 + clapper, RIM + 7.0)) / 12.0;
			float rod = smoothstep(3.4, 2.2, abs(x - clapper * (p.y - 60.0) / 80.0)) * step(p.y, RIM);
			c = mix(c, vec3(0.13, 0.08, 0.09), rod * (1.0 - up * 0.4));
			float m = dot(q, q);
			if (m < 1.0) {
				vec3 n = vec3(q, sqrt(1.0 - m));
				float lit = max(dot(n, normalize(lamp)), 0.0);
				c = mix(c, vec3(0.50, 0.33, 0.27) * (0.15 + lit) + vec3(1.0, 0.8, 0.6) * pow(lit, 22.0) * 0.6, smoothstep(1.0, 0.86, m));
				cover = 1.0;
			}
		}
		COLOR = vec4(c, cover * shown);
	}
}
