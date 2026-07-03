shader_type spatial;
render_mode unshaded, skip_vertex_transform;


uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform float vignette_strength : hint_range(0.0, 2.0, 0.05) = 0.9;
uniform float saturation : hint_range(0.0, 1.5, 0.01) = 0.8;
uniform vec3 color_tint : source_color = vec3(0.92, 1.0, 0.94);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 centered = SCREEN_UV * 2.0 - 1.0;
	float dist = length(centered);

	vec3 color = texture(screen_texture, SCREEN_UV).rgb;

	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(vec3(luma), color, saturation);
	color *= color_tint;

	float vig = 1.0 - vignette_strength * smoothstep(0.3, 1.5, dist);
	color *= clamp(vig, 0.0, 1.0);

	ALBEDO = clamp(color, 0.0, 1.0);
}
