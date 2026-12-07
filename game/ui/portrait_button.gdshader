shader_type canvas_item;
render_mode unshaded;
uniform vec2 button_size = vec2(400.0,120.0);
uniform float highlight : hint_range(0.0,1.0) = 0.0;
varying vec2 local_pixel;
void vertex() { local_pixel = VERTEX; }
void fragment() {
	vec2 edge = min(local_pixel,button_size-local_pixel);
	float feather = smoothstep(0.0,16.0,min(edge.x,edge.y));
	float lum = dot(COLOR.rgb,vec3(0.299,0.587,0.114));
	float metal = smoothstep(0.30,0.78,lum);
	float phase = fract(TIME*0.17);
	float travel = mix(-0.4,1.4,phase);
	float sweep = exp(-pow((local_pixel.x/max(button_size.x,1.0)+local_pixel.y/max(button_size.y,1.0)*0.13-travel)*8.0,2.0));
	float breathing = 0.035+0.025*sin(TIME*1.65);
	float light = feather*metal*(breathing+highlight*0.42+sweep*(0.045+highlight*0.20));
	COLOR.rgb = clamp(COLOR.rgb+light*vec3(1.0,0.66,0.87),0.0,1.0);
}
