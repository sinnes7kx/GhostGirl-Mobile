shader_type canvas_item;
render_mode unshaded;
// Dusk over the far half of the chapel; the lantern and the candles cut their circles out of it.
uniform vec2 room_size = vec2(1600.0,1000.0);
uniform vec2 lamp = vec2(365.0,590.0);
uniform vec2 candle_a = vec2(1090.0,330.0);
uniform vec2 candle_b = vec2(1395.0,430.0);
uniform vec2 candle_energy = vec2(0.0);
uniform float lamp_energy : hint_range(0.0,1.0) = 1.0;
uniform float darkness : hint_range(0.0,0.8) = 0.62;
uniform float lamp_radius : hint_range(60.0,600.0) = 250.0;
uniform float dusk_from = 800.0;
uniform float dusk_full = 1310.0;
void fragment() {
	vec2 p = UV*room_size;
	float shadow = mix(0.30,1.0,smoothstep(dusk_from,dusk_full,p.x))*darkness;
	float lamp_clear = (1.0-smoothstep(lamp_radius*0.42,lamp_radius*1.06,distance(p,lamp)))*lamp_energy;
	float a = (1.0-smoothstep(30.0,230.0,distance(p,candle_a)))*candle_energy.x;
	float b = (1.0-smoothstep(30.0,230.0,distance(p,candle_b)))*candle_energy.y;
	COLOR = vec4(0.037,0.025,0.075,shadow*(1.0-lamp_clear)*(1.0-0.85*a)*(1.0-0.85*b));
}
