shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, specular_disabled, fog_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

group_uniforms Color;
uniform sampler2D albedo_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 albedo_color : source_color = vec3(1.0);

group_uniforms Rim;
uniform float rim_amount : hint_range(0.0, 4.0, 0.05) = 1.2;
uniform float rim_width : hint_range(0.0, 10.0, 0.1) = 3.0;
uniform float rim_meters : hint_range(0.001, 0.1, 0.001) = 0.012;
uniform float sun_side_only : hint_range(0.0, 1.0, 0.05) = 0.0;
uniform float rim_white : hint_range(0.0, 1.0, 0.05) = 0.25;
uniform float depth_gap : hint_range(0.0, 1.0, 0.01) = 0.06;
uniform bool show_outline = false;
uniform float shade_rim_amount : hint_range(0.0, 4.0, 0.05) = 0.5;

group_uniforms Through;
uniform sampler2D thickness_mask : hint_default_white, filter_linear_mipmap;
uniform vec3 through_color : source_color = vec3(1.0, 0.6, 0.3);
uniform float through_amount : hint_range(0.0, 4.0, 0.05) = 0.0;
uniform float through_everywhere : hint_range(0.0, 1.0, 0.05) = 0.0;

varying vec3 rim_normal;
varying float rim;
varying float thin;

float get_distance(float depth, mat4 inv_projection) {
	vec4 point = inv_projection * vec4(0.0, 0.0, max(depth, 0.00001), 1.0);
	return -point.z / point.w;
}

// a rim has a size in meters too, or it eats the whole character from far away
float get_rim_width(float pixels, float meters, float view_distance, mat4 projection) {
	float far_width = meters * abs(projection[1][1]) * 0.5 / view_distance;
	return min(pixels / 1080.0, far_width);
}

float sample_edge(vec2 uv, vec2 side, float depth, mat4 inv_projection) {
	float b = texture(depth_texture, uv - side).r;
	float z = texture(depth_texture, uv + side).r;
	
	// raw depth is a straight line on a flat face, so this is where it should be
	float expected = min(max(depth * 2.0 - b, 0.00001), depth);
	float value = get_distance(z, inv_projection) - get_distance(expected, inv_projection);
	value = smoothstep(depth_gap * 0.3, depth_gap, value);
	//return value;
	
	// corners keep going down, edges drop only once
	float next = texture(depth_texture, uv + side * 2.0).r;
	return value * step((z - next) * 2.0, depth - z);
}

vec2 sample_outside(vec2 uv, vec2 size, float depth, mat4 inv_projection) {
	vec2 value = vec2(0.0);
	for (int i = 0; i < 8; i++) {
		float angle = float(i) * TAU / 8.0;
		vec2 side = vec2(cos(angle), sin(angle));
		value += side * sample_edge(uv, side * size, depth, inv_projection);
	}
	return value;
}

void fragment() {
	float pixel = 1.0 / VIEWPORT_SIZE.y;
	float width = get_rim_width(rim_width, rim_meters, -VERTEX.z, PROJECTION_MATRIX);
	vec2 size = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * max(width, pixel);
	vec2 outside = sample_outside(SCREEN_UV, size, FRAGCOORD.z, INV_PROJECTION_MATRIX);
	
	rim = smoothstep(0.4, 1.1, length(outside));
	rim *= min(width / pixel, 1.0);
	//float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	//rim = smoothstep(0.6, 0.65, edge);
	
	// the neck is a bit thin too, only ears and hair should pass
	float mask = texture(thickness_mask, UV).r;
	thin = max(1.0 - smoothstep(0.6, 0.85, mask), through_everywhere);
	thin *= 1.0 - rim;
	
	vec4 color = texture(albedo_texture, UV);
	if (color.a < 0.5 || max(rim, thin * through_amount) < 0.01) discard;
	
	vec3 n = normalize(vec3(outside.x, -outside.y, 0.0001));
	rim_normal = normalize(n - VIEW * 0.5);
	
	// behind the whole head, or the hair leaves blotches on the ear
	LIGHT_VERTEX = VERTEX - (VIEW * 0.3);
	if (rim > 0.01) LIGHT_VERTEX = VERTEX + (rim_normal * 0.06);
	
	color.rgb = mix(color.rgb * albedo_color, vec3(1.0), rim_white * rim);
	//color.rgb = rim_normal * 0.5 + 0.5;
	
	ALBEDO = color.rgb;
	AO = rim * shade_rim_amount;
	ROUGHNESS = 1.0;
}

void light() {
	float value = dot(rim_normal, LIGHT) - (sun_side_only * 0.6);
	value = smoothstep(-0.3, 0.5, value);
	if (show_outline) value = 1.0;
	
	float mask = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) mask = smoothstep(0.4, 0.6, ATTENUATION);
	//mask = 1.0;
	
	float behind = smoothstep(0.7, 1.0, dot(-LIGHT, VIEW));
	vec3 color = vec3(value * rim * rim_amount);
	color += through_color * (thin * behind * through_amount);
	DIFFUSE_LIGHT += color * mask * LIGHT_COLOR / PI;
}