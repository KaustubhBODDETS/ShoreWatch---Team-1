shader_type spatial;
render_mode unshaded, skip_vertex_transform;

global uniform vec2 resolution;
global uniform float color_depth;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float dither_amount : hint_range(0.0, 1.0, 0.01) = 0.5;

const float curvature = 7.0;
const float vignette_multiplier = 2.0;

const mat4 bayer_matrix = (1.0 / 16.0) * mat4(
	vec4(0.0, 8.0, 2.0, 10.0),
	vec4(12.0, 4.0, 14.0, 6.0),
	vec4(3.0, 11.0, 1.0, 9.0),
	vec4(15.0, 7.0, 13.0, 9.0)
) - 0.5;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
//	CRT warp + scanlines + vignette
	vec2 centered_uv = SCREEN_UV * 2.0 - 1.0;
	vec2 uv_offset = centered_uv.yx / curvature;
	vec2 warped_uv = centered_uv + centered_uv * uv_offset * uv_offset;
	vec3 cutoff = vec3(step(abs(warped_uv.x), 1.0) * step(abs(warped_uv.y), 1.0));
	vec3 scanlines = vec3(sin(2.0 * warped_uv.y * 180.0) * 0.1 + 0.9);
	vec3 vignette = vec3(length(pow(abs(centered_uv), vec2(4.0)) / 3.0));

	vec3 screen_color = textureLod(SCREEN_TEXTURE, (warped_uv + 1.0) / 2.0, 0.2).rgb * cutoff * scanlines;
	screen_color -= vignette * vignette_multiplier;

//	Dithering / color quantization on top of the CRT result
	vec2 pixel_uv = floor(SCREEN_UV * resolution) / resolution;
	ivec2 int_uv = ivec2(pixel_uv * resolution);
	vec3 dithered_color = screen_color + bayer_matrix[int_uv.x % 4][int_uv.y % 4] / color_depth * dither_amount;
	vec3 quantized_color = round(dithered_color * color_depth) / color_depth;

	ALBEDO = quantized_color;
}