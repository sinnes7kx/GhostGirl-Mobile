shader_type canvas_item;
// Root-pinned deformation of the original painting on a subdivided mesh.
// No cut through the central rose or clasp; no replacement illustration.
uniform float spread : hint_range(0.45,1.2) = 0.86;
uniform float drag : hint_range(-0.4,0.4) = 0.0;
uniform float lift : hint_range(-0.25,0.25) = 0.0;
uniform float flutter : hint_range(-0.1,0.1) = 0.0;
uniform float profile_facing = 1.0;
void vertex() {
	vec2 p = VERTEX;
	float edge = smoothstep(0.045,0.5,abs(p.x));
	float side = sign(p.x);
	p.x *= mix(1.0,spread,edge);
	p.x += drag*edge*0.22;
	p.y += lift*edge + side*flutter*edge;
	p.y += abs(drag)*edge*0.065;
	// Project both wings behind a side-facing body. Retain the root at x=0.
	// The far wing is narrower, raised slightly and drawn first by the mesh.
	float depth = side > 0.0 ? 0.57 : 1.0;
	p.x = -abs(p.x)*depth*profile_facing;
	p.y -= (side > 0.0 ? 0.12 : 0.0)*edge;
	VERTEX = p;
}

void fragment() {
	// Preserve the painted colors, with subtle far-wing depth separation.
	COLOR.a *= mix(1.0,0.55,smoothstep(0.50,0.56,UV.x));
}
