shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec4 smoke_tint : source_color = vec4(0.62, 0.62, 0.72, 1.0);
uniform float opacity : hint_range(0.0, 0.4) = 0.16;
uniform vec2 world_origin = vec2(0.0);
uniform vec2 world_extent = vec2(1280.0, 720.0);
uniform float fog_floor = 620.0;
uniform vec4 seep_1 = vec4(0.0,0.0,1.0,0.0);
uniform vec4 seep_2 = vec4(0.0,0.0,-1.0,0.0);
uniform vec4 seep_3 = vec4(0.0,0.0,1.0,0.0);
uniform float seep_opacity : hint_range(0.0,0.3) = 0.12;
uniform sampler2D noise_tex : filter_linear, repeat_enable;

// Source.xy = world origin, z = horizontal direction, w = enabled.
float plume(vec2 world, vec4 source) {
    vec2 d = world - source.xy;
    float along = d.x * source.z;
    float envelope = smoothstep(-30.0, 100.0, along) *
        (1.0 - smoothstep(350.0, 720.0, along));
    float spread = 38.0 + max(along,0.0) * 0.14;
    float center = -along * 0.12 + sin(along*0.009-TIME*0.32)*18.0;
    float height = exp(-pow((d.y-center)/spread,2.0));
    vec2 q = vec2(along/480.0-TIME*0.055,d.y/160.0+TIME*0.012);
    float n = texture(noise_tex,q).r*0.65+texture(noise_tex,q*2.7).r*0.35;
    return envelope*height*smoothstep(0.27,0.72,n)*source.w;
}
void fragment() {
    vec2 world = world_origin + UV * world_extent;
    vec2 p = world / vec2(850.0, 310.0);
    vec2 drift = vec2(TIME * 0.018, -TIME * 0.007);
    float a = texture(noise_tex, p + drift).r;
    float b = texture(noise_tex, p * 2.1 - drift * 0.6).r;
    float c = texture(noise_tex, p * 4.0 + drift * 1.4).r;
    float wisps = smoothstep(0.38, 0.76, a * 0.55 + b * 0.30 + c * 0.15);
    float bank = smoothstep(fog_floor - 240.0, fog_floor + 80.0, world.y);
    float seep = max(plume(world,seep_1),max(plume(world,seep_2),plume(world,seep_3)));
    // A second near-floor current moves against the higher wisps, with
    // broad gaps instead of a uniform fog curtain. Reuse existing samples.
    float low = smoothstep(fog_floor-38.0,fog_floor+105.0,world.y);
    float current = smoothstep(0.42,0.83,b*0.72+c*0.28)*low;
    float fog = (wisps*bank*0.86+current*0.28)*opacity;
    COLOR = vec4(smoke_tint.rgb, min(0.30,fog + seep*seep_opacity));
}
