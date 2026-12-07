shader_type canvas_item;
// Root-pinned deformation of the original painting on a subdivided mesh.
// No cut through the central rose or clasp; no replacement illustration.
uniform float spread : hint_range(0.45,1.2) = 0.86;
uniform float drag : hint_range(-0.4,0.4) = 0.0;
uniform float lift : hint_range(-0.25,0.25) = 0.0;
uniform float flutter : hint_range(-0.1,0.1) = 0.0;
void vertex() {
	vec2 p = VERTEX;
	float edge = smoothstep(0.045,0.5,abs(p.x));
	float side = sign(p.x);
	p.x *= mix(1.0,spread,edge);
	p.x += drag*edge*0.22;
	p.y += lift*edge + side*flutter*edge;
	p.y += abs(drag)*edge*0.065;
	VERTEX = p;
}
