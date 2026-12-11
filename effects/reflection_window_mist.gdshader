shader_type canvas_item;
render_mode unshaded;
uniform float half_width = 144.0;
uniform float height = 300.0;
uniform float phase = 0.0;
varying vec2 local_pos;
void vertex(){ local_pos=VERTEX; }
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void fragment(){
 vec2 p=local_pos; float x=p.x/half_width; float y=-p.y/height;
 vec2 q=vec2(x*2.7+TIME*0.16+phase,y*5.2+sin(TIME*0.24+phase)*0.32);
 float cloud=noise(q)*0.62+noise(q*2.2+3.0)*0.26+noise(q*4.4)*0.12;
 float mask=smoothstep(0.035,0.09,abs(x))*smoothstep(0.035,0.09,abs(abs(x)-0.48));
 mask*=smoothstep(0.017,0.045,abs(y-0.26))*smoothstep(0.017,0.045,abs(y-0.53));
 mask*=1.0-smoothstep(0.87,1.0,abs(x)); mask*=smoothstep(0.015,0.08,y)*(1.0-smoothstep(0.93,1.0,y));
 // Leave the upper rose window and its ribs legible.
 mask*=1.0-smoothstep(0.50,0.62,y);
 COLOR=vec4(0.63,0.66,0.88,mask*smoothstep(0.32,0.74,cloud)*0.43);
}
