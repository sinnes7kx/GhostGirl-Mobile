shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 light_pos_1 = vec2(0.28, 0.16);
uniform vec2 light_pos_2 = vec2(-10.0, -10.0);
uniform vec2 light_pos_3 = vec2(-10.0, -10.0);
uniform vec4 ray_tint : source_color = vec4(0.78, 0.72, 0.94, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.32;
uniform float spread : hint_range(0.02, 0.4) = 0.15;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec2 world_origin = vec2(0.0);
uniform vec2 world_extent = vec2(1280.0,720.0);

float beam_from(vec2 uv, vec2 lp, float phase) {
    vec2 d = (uv - lp) * world_extent / vec2(1280.0,720.0);
    if (lp.x < -5.0 || d.y <= 0.0 || d.y > 1.8) {
        return 0.0;
    }
    float width = spread * (0.4 + d.y * 1.3);
    float axis = d.x + d.y * 0.16;
    float envelope = 1.0 - smoothstep(width * 0.15, width, abs(axis));
    float angle = axis / max(d.y + 0.15, 0.15);
    float streak = texture(noise_tex, vec2(angle * 2.8 + phase, 0.31 + TIME * 0.008)).r;
    vec2 world = (world_origin+uv*world_extent)/vec2(1280.0,720.0);
    float haze = texture(noise_tex, world * 1.6 + vec2(TIME * 0.012, phase)).r;
    return envelope * smoothstep(0.0, 0.08, d.y) * exp(-d.y * 2.1) * mix(0.25, 1.0, streak) * mix(0.7, 1.0, haze);
}

void fragment() {
    float ray = beam_from(UV, light_pos_1, 0.11) + beam_from(UV, light_pos_2, 0.39) + beam_from(UV, light_pos_3, 0.73);
    COLOR = vec4(ray_tint.rgb, clamp(ray * intensity, 0.0, 0.4));
}
