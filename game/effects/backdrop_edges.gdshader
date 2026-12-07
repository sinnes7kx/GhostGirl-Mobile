shader_type canvas_item;
render_mode unshaded;
uniform sampler2D painting_tex : source_color, filter_linear, repeat_disable;
uniform vec2 fit_origin = vec2(0.0);
uniform vec2 fit_extent = vec2(1.0);
void fragment() {
	vec2 raw = (UV-fit_origin)/max(fit_extent,vec2(0.001));
	vec2 edge = clamp(raw,vec2(0.005),vec2(0.995));
	vec2 outside = max(max(-raw,raw-vec2(1.0)),vec2(0.0));
	float distance_out = length(outside);
	// A muted, very soft continuation of edge colors; no enlarged architecture.
	vec2 radius = vec2(0.018,0.026)*(1.0+min(distance_out*3.0,2.0));
	vec3 col = texture(painting_tex,edge).rgb*0.40;
	col += texture(painting_tex,clamp(edge+vec2(radius.x,0.0),vec2(0.005),vec2(0.995))).rgb*0.15;
	col += texture(painting_tex,clamp(edge-vec2(radius.x,0.0),vec2(0.005),vec2(0.995))).rgb*0.15;
	col += texture(painting_tex,clamp(edge+vec2(0.0,radius.y),vec2(0.005),vec2(0.995))).rgb*0.15;
	col += texture(painting_tex,clamp(edge-vec2(0.0,radius.y),vec2(0.005),vec2(0.995))).rgb*0.15;
	col = mix(col,vec3(0.075,0.060,0.095),smoothstep(0.0,0.45,distance_out)*0.84);
	COLOR = vec4(col,1.0);
}
