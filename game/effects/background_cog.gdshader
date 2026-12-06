shader_type canvas_item;
render_mode unshaded;
uniform sampler2D occlusion_mask : filter_linear, repeat_disable;
uniform float angle = 0.0;
void fragment() {
    vec2 p = UV - vec2(0.5);
    float c = cos(angle);
    float s = sin(angle);
    vec2 q = vec2(c*p.x+s*p.y,-s*p.x+c*p.y)+vec2(0.5);
    vec4 gear = texture(TEXTURE, q);
    COLOR = vec4(gear.rgb, gear.a * texture(occlusion_mask,UV).r);
}
