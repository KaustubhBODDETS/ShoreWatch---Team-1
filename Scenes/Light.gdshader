shader_type spatial;

render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform sampler2D noise_tex;

uniform vec4 beam_color : source_color = vec4(1.0,0.95,0.75,1.0);

uniform float intensity = 3.0;
uniform float noise_strength = 0.4;
uniform float speed = 0.03;

void fragment()
{
    vec2 uv = UV;

    vec2 noise_uv = uv * 3.0;
    noise_uv.y += TIME * speed;

    float noise = texture(noise_tex, noise_uv).r;

    float center = 1.0 - abs(uv.x - 0.5) * 2.0;
    center = pow(center, 3.0);

    float endFade = smoothstep(1.0, 0.4, uv.y);

    float alpha = center * endFade;

    alpha *= mix(1.0 - noise_strength, 1.0, noise);

    ALBEDO = beam_color.rgb * intensity;
    ALPHA = alpha * 0.35;
}