shader_type canvas_item;
// Preserve the painted engraving while replacing its warm metal color.
uniform vec4 plaque_shadow : source_color = vec4(0.13,0.10,0.19,1.0);
uniform vec4 plaque_metal : source_color = vec4(0.91,0.94,1.0,1.0);
uniform float gleam : hint_range(0.0,1.0) = 0.0;
uniform float sweep : hint_range(-1.0,2.0) = -0.5;
varying vec4 vertex_tint;
void vertex() {
	vertex_tint = COLOR;
}
void fragment() {
	vec4 art = texture(TEXTURE,UV);
	float lum = dot(art.rgb,vec3(0.299,0.587,0.114));
	vec3 silver = mix(plaque_shadow.rgb,plaque_metal.rgb,pow(lum,0.91));
	float beam = exp(-pow((UV.x-sweep+UV.y*0.19)/0.105,2.0));
	silver += vec3(0.15,0.16,0.21)*beam*gleam*(0.25+lum);
	COLOR = vec4(clamp(silver,0.0,1.0),art.a)*vertex_tint;
}
