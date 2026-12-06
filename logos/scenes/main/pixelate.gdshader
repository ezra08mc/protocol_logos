shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float pixel_size : hint_range(1.0, 8.0, 0.25) = 2.0;
 	
void fragment() {
	if (pixel_size <= 1.0) {
		COLOR = vec4(textureLod(screen_texture, SCREEN_UV, 0.0).rgb, 1.0);
	} else {
		vec2 viewport_size = 1.0 / SCREEN_PIXEL_SIZE;
		vec2 block_origin = floor(SCREEN_UV * viewport_size / pixel_size) * pixel_size;
		vec2 sample_texel = floor(block_origin + pixel_size * 0.5) + 0.5;
		vec2 snapped_uv = clamp(
			sample_texel * SCREEN_PIXEL_SIZE,
			SCREEN_PIXEL_SIZE * 0.5,
			1.0 - SCREEN_PIXEL_SIZE * 0.5
		);
		COLOR = vec4(textureLod(screen_texture, snapped_uv, 0.0).rgb, 1.0);
	}
}
