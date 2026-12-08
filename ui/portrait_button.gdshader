shader_type canvas_item;
render_mode unshaded;
uniform vec2 button_size = vec2(400.0,120.0);
uniform float highlight : hint_range(0.0,1.0) = 0.0;
uniform float phase_offset = 0.0;
// A baked painting already includes the button underneath this hitbox.
// Transparent highlight only: do not paint an opaque rectangle over mist.
uniform bool painted_overlay = false;
varying vec2 local_pixel;
void vertex() { local_pixel = VERTEX; }
void fragment() {
	vec4 art = COLOR;
	vec2 extent = max(button_size,vec2(1.0));
	vec2 uv_local = local_pixel/extent;
	// Never add an unmasked rectangle of color. For opaque atlas crops,
	// brighten the actual rose-metal ornament only, not the dark painting.
	float lum = dot(art.rgb,vec3(0.299,0.587,0.114));
	float metal = smoothstep(0.29,0.66,lum);
	float phase = fract(TIME*0.065+phase_offset);
	float travel = mix(-0.45,1.45,phase);
	float position = uv_local.x+uv_local.y*0.19;
	float broad = exp(-pow((position-travel)*8.0,2.0));
	float glint = exp(-pow((position-travel)*28.0,2.0));
	// Soft inner pool, entirely away from the bounds of the crop.
	float radius = length((uv_local-vec2(0.5))*vec2(1.15,2.35));
	float inner = 1.0-smoothstep(0.28,0.89,radius);
	vec2 edge = min(uv_local,vec2(1.0)-uv_local);
	float feather = smoothstep(0.0,0.12,min(edge.x,edge.y));
	float light = art.a*(metal*feather*(0.012+highlight*0.38+broad*highlight*0.12+glint*highlight*0.10)+inner*feather*highlight*0.055);
	if (painted_overlay) {
		// No underlying crop at rest, including the Leave button. A softly
		// feathered ornament-only highlight remains during actual interaction.
		float sheen = art.a * metal * feather * highlight * (0.32 + broad*0.10 + glint*0.12);
		COLOR = vec4(1.0,0.83,0.94,sheen);
	} else {
		COLOR = vec4(clamp(art.rgb+light*vec3(1.0,0.72,0.88)*(1.0-art.rgb*0.35),0.0,1.0),art.a);
	}
}
