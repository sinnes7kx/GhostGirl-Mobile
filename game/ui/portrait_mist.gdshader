shader_type canvas_item;
render_mode unshaded;
uniform sampler2D mist_texture : repeat_enable, filter_linear;
uniform float opacity : hint_range(0.0,0.35) = 0.13;
uniform float speed : hint_range(0.0,0.06) = 0.009;
uniform vec4 tint : source_color = vec4(0.77,0.71,0.90,1.0);
float outside_box(vec2 p, vec2 lo, vec2 hi) {
	vec2 d = max(max(lo-p,p-hi),vec2(0.0));
	return smoothstep(0.0,0.028,length(d));
}
void fragment() {
	vec2 uv=UV;
	float a=texture(mist_texture,vec2(uv.x*1.2-TIME*speed,uv.y*2.7+TIME*speed*0.17)).r;
	float b=texture(mist_texture,vec2(uv.x*2.0+TIME*speed*0.65,uv.y*4.8-TIME*speed*0.12)).r;
	float density=smoothstep(0.28,0.78,a*0.73+b*0.27);
	float banks=exp(-pow((uv.y-0.77)/0.12,2.0))*0.85+exp(-pow((uv.y-0.265)/0.055,2.0))*0.45;
	float sides=smoothstep(0.018,0.12,uv.x)*(1.0-smoothstep(0.90,0.985,uv.x));
	float edges=smoothstep(0.025,0.09,uv.y)*(1.0-smoothstep(0.91,0.98,uv.y));
	// Keep the character's face and every native button clear; feather the
	// mask outside the exact crop bounds so no rectangular seams appear.
	float clear=outside_box(uv,vec2(0.04,0.21),vec2(0.35,0.40));
	clear*=outside_box(uv,vec2(0.425,0.323),vec2(0.902,0.404));
	clear*=outside_box(uv,vec2(0.372,0.410),vec2(0.990,0.483));
	clear*=outside_box(uv,vec2(0.393,0.491),vec2(0.990,0.567));
	clear*=outside_box(uv,vec2(0.469,0.594),vec2(0.878,0.670));
	COLOR=vec4(tint.rgb,clamp(density*banks*sides*edges*clear*opacity,0.0,0.35));
}
