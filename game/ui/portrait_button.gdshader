shader_type canvas_item;
render_mode unshaded;
uniform vec2 button_size = vec2(400.0,120.0);
uniform float highlight : hint_range(-0.2,0.3) = 0.0;
varying vec2 local_pixel;
void vertex() { local_pixel = VERTEX; }
void fragment() {
	vec2 edge = min(local_pixel,button_size-local_pixel);
	float feather = smoothstep(0.0,16.0,min(edge.x,edge.y));
	float lum=dot(COLOR.rgb,vec3(0.299,0.587,0.114));
	float metal=smoothstep(0.26,0.65,lum);
	COLOR.rgb=clamp(COLOR.rgb*(1.0+highlight*feather*metal),0.0,1.0);
}
