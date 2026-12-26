shader_type canvas_item;
render_mode unshaded;
uniform vec2 button_size = vec2(400.0,120.0);
uniform float highlight : hint_range(0.0,1.0) = 0.0;
// A baked painting already includes the button underneath this hitbox.
// Transparent highlight only: do not paint an opaque rectangle over mist.
uniform bool painted_overlay = false;
varying vec2 local_pixel;
void vertex() { local_pixel = VERTEX; }
void fragment() {
	vec4 art = COLOR;
	vec2 extent = max(button_size,vec2(1.0));
	vec2 uv_local = local_pixel/extent;
	// One soft breath of light in the middle of the button when it is pressed. It fades out
	// before the bounds, so no edge, frame or outline ever lights up, and nothing is lit at rest.
	float radius = length((uv_local-vec2(0.5))*vec2(1.7,2.3));
	float pool = exp(-radius*radius*2.6);
	vec2 edge = min(uv_local,vec2(1.0)-uv_local);
	float light = art.a*pool*smoothstep(0.0,0.22,min(edge.x,edge.y))*highlight;
	if (painted_overlay) {
		COLOR = vec4(1.0,0.84,0.94,light*0.42);
	} else {
		COLOR = vec4(clamp(art.rgb+light*0.42*vec3(1.0,0.84,0.94)*(1.0-art.rgb*0.35),0.0,1.0),art.a);
	}
}
