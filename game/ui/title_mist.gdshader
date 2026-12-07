shader_type canvas_item;
render_mode unshaded;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
	vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 p=UV;
	float t=TIME;
	float n=noise(p*vec2(5.5,17.0)+vec2(t*0.024,0.0))*0.62+noise(p*vec2(13.0,31.0)-vec2(t*0.035,t*0.008))*0.38;
	float n2=noise(p*vec2(8.0,23.0)-vec2(t*0.019,0.0));
	float edge=smoothstep(0.04,0.14,p.x)*(1.0-smoothstep(0.93,0.99,p.x))*(1.0-smoothstep(0.94,1.0,p.y));
	float bottom=smoothstep(0.59,0.88,p.y);
	float bank=exp(-pow((p.y-0.73+0.07*sin(p.x*7.0+t*0.04))*8.0,2.0))*smoothstep(0.35,0.75,p.x);
	float opacity=edge*(bottom*smoothstep(0.34,0.83,n)*0.16+bank*smoothstep(0.42,0.82,n2)*0.075);
	COLOR=vec4(vec3(0.67,0.60,0.80),opacity);
}
