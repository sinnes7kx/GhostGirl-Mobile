shader_type canvas_item;
render_mode unshaded;
uniform sampler2D occlusion_mask : filter_linear, repeat_disable;
// Decorative gears are independent of the stopped, rideable clock hand.
uniform float angular_speed : hint_range(-1.0, 1.0, 0.01) = .33;
uniform float phase_offset = 0.0;
void fragment() {
    float angle = TIME * angular_speed + phase_offset;
    vec2 p = UV - vec2(0.5);
    float c = cos(angle);
    float s = sin(angle);
    vec2 q = vec2(c*p.x+s*p.y,-s*p.x+c*p.y)+vec2(0.5);
    vec4 gear = texture(TEXTURE, q);
    // Past the edge of the picture there is no gear; a repeating texture would show teeth again.
    gear.a *= step(0.0, min(min(q.x, q.y), min(1.0-q.x, 1.0-q.y)));
    COLOR = vec4(gear.rgb, gear.a * texture(occlusion_mask,UV).r);
}
