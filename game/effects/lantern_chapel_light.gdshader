shader_type canvas_item;
render_mode unshaded;
uniform vec2 room_size = vec2(1600.0,1000.0);
uniform vec2 lamp = vec2(365.0,590.0);
uniform vec2 shrine = vec2(1240.0,600.0);
uniform float lamp_energy : hint_range(0.0,1.0) = 1.0;
uniform float shrine_energy : hint_range(0.0,1.0) = 0.0;
uniform float darkness : hint_range(0.0,0.8) = 0.57;
uniform float lamp_radius : hint_range(80.0,600.0) = 310.0;
void fragment() {
	vec2 p = UV*room_size;
	float shadow = smoothstep(980.0,1190.0,p.x)*darkness;
	float lamp_clear = (1.0-smoothstep(42.0,lamp_radius,distance(p,lamp)))*lamp_energy;
	float shrine_clear = (1.0-smoothstep(50.0,385.0,distance(p,shrine)))*shrine_energy;
	COLOR = vec4(0.037,0.025,0.065,shadow*(1.0-max(lamp_clear,shrine_clear)));
}
