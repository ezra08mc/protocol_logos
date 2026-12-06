shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_lod : hint_range(0.0, 5.0, 0.25) = 2.5;
uniform float dim_alpha : hint_range(0.0, 0.9, 0.05) = 0.55;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 2.5;
	vec3 col = textureLod(screen_texture, SCREEN_UV, blur_lod).rgb * 0.4;
	col += textureLod(screen_texture, clamp(SCREEN_UV + vec2(px.x, 0.0), 0.0, 1.0), blur_lod).rgb * 0.15;
	col += textureLod(screen_texture, clamp(SCREEN_UV - vec2(px.x, 0.0), 0.0, 1.0), blur_lod).rgb * 0.15;
	col += textureLod(screen_texture, clamp(SCREEN_UV + vec2(0.0, px.y), 0.0, 1.0), blur_lod).rgb * 0.15;
	col += textureLod(screen_texture, clamp(SCREEN_UV - vec2(0.0, px.y), 0.0, 1.0), blur_lod).rgb * 0.15;
	col = mix(col, vec3(0.043, 0.043, 0.043), dim_alpha);
	COLOR = vec4(col, 1.0);
}
