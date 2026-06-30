shader_type spatial;

render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform sampler2D noise_tex;

uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float uv_offset = 0.0;

void fragment()
{
    // Animated UVs
    vec2 uv = UV * 3.0;
    uv += vec2(uv_offset, TIME * 0.015);

    // Noise
    float n = texture(noise_tex, uv).r;

    // Softer fog
    float density = smoothstep(0.45, 0.95, n);

    // Slightly grey-white fog
    ALBEDO = vec3(0.88, 0.89, 0.90);

    // Semi-transparent
    ALPHA = density * opacity * 0.22;
}