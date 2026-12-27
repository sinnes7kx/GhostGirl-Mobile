shader_type spatial;
render_mode cull_disabled;
// A painted dress laid on her modelled one. Her sheets show her from PAINTED_FROM, so the picture is
// projected from there, and once more mirrored for her other side.
// UV: x and height, UV2.x: depth of each spot in the pose the sheet was painted in, in model units.
uniform sampler2D gown : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 dress_color : source_color = vec4(1.0);
uniform vec2 sheet = vec2(1600.0, 2048.0);
uniform vec2 cell = vec2(200.0, 256.0);
uniform vec2 feet = vec2(76.0, 250.0);
uniform float texels = 144.0;
uniform vec2 aim = vec2(-0.819, 0.574); // towards the painter, in her x and z
uniform float hem = 0.52;
varying vec2 near_side;
varying vec2 far_side;
varying float side;

void vertex() {
	near_side = feet + vec2(UV.x * aim.y - UV2.x * aim.x, -UV.y) * texels;
	far_side = feet + vec2(-UV.x * aim.y - UV2.x * aim.x, -UV.y) * texels;
	vec2 n = normalize(NORMAL.xz + vec2(0.0001));
	side = dot(n, aim) - dot(n, vec2(-aim.x, aim.y));
}

// Where her arm or hair hid the cloth, the colour around it goes on.
vec4 cloth(vec2 at) {
	vec4 found = vec4(0.0);
	for (int i = 0; i < 6; i++) {
		float lod = float(i);
		vec2 margin = vec2(exp2(lod) * 0.5);
		vec4 here = textureLod(gown, clamp(at, margin, cell - margin) / sheet, lod);
		float take = (1.0 - found.a) * smoothstep(0.25, 0.75, here.a);
		found += vec4(here.rgb * take, take);
	}
	return found;
}

void fragment() {
	float mine = smoothstep(-0.25, 0.25, side);
	vec4 a = cloth(near_side);
	vec4 b = cloth(far_side);
	float wa = mine * a.a + 0.0001;
	float wb = (1.0 - mine) * b.a + 0.0001;
	ALBEDO = (a.rgb / max(a.a, 0.01) * wa + b.rgb / max(b.a, 0.01) * wb) / (wa + wb) * dress_color.rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	// Tatters are cut out along the hem only.
	vec2 spot = mine > 0.5 ? near_side : far_side;
	if (feet.y - spot.y < hem * texels && texture(gown, clamp(spot, vec2(0.5), cell - 0.5) / sheet).a < 0.4) {
		discard;
	}
}
