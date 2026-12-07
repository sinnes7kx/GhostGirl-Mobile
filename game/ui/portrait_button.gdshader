shader_type canvas_item;
render_mode unshaded;
uniform vec2 button_size = vec2(400.0,120.0);
uniform float highlight : hint_range(0.0,1.0) = 0.0;
uniform float phase_offset = 0.0;
varying vec2 local_pixel;
void vertex() { local_pixel = VERTEX; }
void fragment() {
	vec2 extent = max(button_size,vec2(1.0));
	vec2 edge = min(local_pixel,extent-local_pixel);
	float feather = smoothstep(0.0,8.0,min(edge.x,edge.y));
	float lum = dot(COLOR.rgb,vec3(0.299,0.587,0.114));
	float metal = smoothstep(0.32,0.82,lum);
	float phase = fract(TIME*0.065+phase_offset);
	float travel = mix(-0.45,1.45,phase);
	float position = local_pixel.x/extent.x+local_pixel.y/extent.y*0.19;
	float broad = exp(-pow((position-travel)*8.0,2.0));
	float glint = exp(-pow((position-travel)*28.0,2.0));
	float breathing = 0.016+0.010*sin(TIME*0.85+phase_offset*6.283);
	float light = feather*(metal*(breathing+highlight*0.28+broad*(0.032+highlight*0.10)+glint*(0.010+highlight*0.055))+highlight*0.035);
	COLOR.rgb = clamp(COLOR.rgb+light*vec3(1.0,0.68,0.86)*(1.0-COLOR.rgb*0.35),0.0,1.0);
}
