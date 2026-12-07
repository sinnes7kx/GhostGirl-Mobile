shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec4 art = COLOR;
	float lum = dot(art.rgb,vec3(0.299,0.587,0.114));
	float selected = 1.0-smoothstep(0.235,0.255,UV.x);
	float metal = smoothstep(0.42,0.83,lum);
	float pulse = 0.014+0.014*sin(TIME*1.35);
	art.rgb += vec3(1.0,0.58,0.84)*metal*selected*pulse;
	COLOR = art;
}
