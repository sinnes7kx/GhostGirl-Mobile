shader_type canvas_item;
render_mode unshaded;
// A flat drawing with a height map, seen as the solid thing it stands for: turned about its axle,
// seen from the side, as thick as it is, and lit by a lamp that stays where it is.
uniform sampler2D shape : filter_linear, repeat_disable, hint_default_black;
uniform float angle = 0.0;                                  // about its own axle
uniform vec2 view = vec2(0.0);                              // from how far to the side and from below
uniform vec2 aspect = vec2(1.0);                            // extent of the picture, longer side 1
uniform float thick = 0.17;                                 // front to back, of the longer side
uniform float room = 1.25;                                  // the quad is this much larger than the picture
uniform vec3 lamp = vec3(-0.50, -0.62, 0.60);
uniform vec3 moon = vec3(0.72, -0.20, -0.10);

vec2 spun(vec2 p, float a) { float s = sin(a), c = cos(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
vec3 form(vec2 p) { vec2 uv = p / aspect + 0.5; return (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) ? vec3(0.5, 0.5, 0.0) : texture(shape, uv).rgb; }

void fragment() {
	vec2 at = (UV - 0.5) * room * aspect;
	vec2 lean = sin(view), flat_ = cos(view);
	float half_ = thick * 0.5;
	float hit = -9.0;
	float before = half_;
	vec2 where_ = vec2(0.0);
	for (int i = 0; i <= 26; i++) {                         // walk through it, front to back
		float z = half_ - thick * float(i) / 26.0;
		vec2 p = spun((at - lean * z) / flat_, -angle);
		float body = half_ * form(p).b;
		if (body > 0.012 && abs(z) <= body) {
			float near = before, far = z;                    // and find the skin exactly
			for (int k = 0; k < 4; k++) {
				float m = 0.5 * (near + far);
				float b = half_ * form(spun((at - lean * m) / flat_, -angle)).b;
				if (b > 0.012 && abs(m) <= b) { far = m; } else { near = m; }
			}
			hit = far;
			where_ = spun((at - lean * far) / flat_, -angle);
			break;
		}
		before = z;
	}
	if (hit < -8.0) {
		// Only its soft outline is left here.
		COLOR = vec4(0.07, 0.04, 0.09, 0.0);
	} else {
		vec3 f = form(where_);
		vec2 slope = (f.rg - 0.5) * 0.5;
		vec3 n = normalize(vec3(-spun(slope, angle) * 9.0, hit >= 0.0 ? 1.0 : 0.15));
		n = normalize(vec3(n.xy + lean * n.z * 0.9, n.z));
		vec3 paint = texture(TEXTURE, where_ / aspect + 0.5).rgb;
		vec3 l = normalize(lamp);
		float lit = max(dot(n, l), 0.0);
		float gleam = pow(max(dot(n, normalize(l + vec3(0.0, 0.0, 1.0))), 0.0), 26.0);
		float edge = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0) * max(dot(normalize(n.xy + 0.0001), normalize(moon.xy)), 0.0);
		float hollow = mix(0.42, 1.0, smoothstep(0.0, 0.8, f.b)) * mix(0.55, 1.0, smoothstep(-half_, half_ * 0.5, hit));
		vec3 c = paint * (vec3(0.20, 0.17, 0.27) + vec3(1.22, 1.04, 1.02) * lit) * hollow;
		c += vec3(1.0, 0.78, 0.60) * gleam * 0.55 * hollow + vec3(0.62, 0.50, 1.0) * edge * 0.55;
		COLOR = vec4(c, smoothstep(0.02, 0.10, f.b) * COLOR.a);
	}
}
