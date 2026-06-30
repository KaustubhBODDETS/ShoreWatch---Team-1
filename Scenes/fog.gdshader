shader_type spatial;

render_mode unshaded, blend_mix, depth_draw_always, cull_disabled;

uniform vec3 light_pos;
uniform vec3 light_dir;

uniform float beam_angle = 18.0;
uniform float beam_length = 200.0;

uniform vec4 fog_color : source_color = vec4(0.85,0.85,0.9,0.65);

void fragment()
{
    vec3 world = WORLD_POSITION;

    vec3 to_pixel = world - light_pos;

    float dist = length(to_pixel);

    vec3 dir = normalize(to_pixel);

    float angle = degrees(acos(dot(dir, normalize(light_dir))));

    float beam = smoothstep(beam_angle, beam_angle - 5.0, angle);
    beam *= smoothstep(beam_length, beam_length - 20.0, dist);

    ALBEDO = fog_color.rgb;
    ALPHA = fog_color.a * (1.0 - beam);
}