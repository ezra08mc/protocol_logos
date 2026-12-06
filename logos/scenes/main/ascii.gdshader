shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform bool protect_text = true;
uniform float cell_size : hint_range(4.0, 16.0, 1.0) = 6.0;
uniform float brightness : hint_range(0.5, 3.0, 0.1) = 1.5;
uniform vec4 bg_color : source_color = vec4(0.043, 0.043, 0.043, 1.0);
uniform vec4 tint_color : source_color = vec4(0.52, 0.68, 0.58, 1.0);

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

int glyph_mask(int idx) {
	if (idx <= 0) return 0;        // ' '
	if (idx == 1) return 2;        // '.'
	if (idx == 2) return 131074;   // ':'
	if (idx == 3) return 3840;     // '-'
	if (idx == 4) return 61680;    // '='
	if (idx == 5) return 14148;    // '+'
	if (idx == 6) return 682725;   // '*'
	if (idx == 7) return 390485;   // '#'
	if (idx == 8) return 628393;   // '%'
	return 433542;                 // '@'
}

float sample_glyph(int idx, vec2 local_uv) {
	int gx = int(floor(local_uv.x * 5.0));
	int gy = int(floor(local_uv.y * 6.0));
	if (gx < 0 || gx >= 4 || gy < 0 || gy >= 5) {
		return 0.0;
	}
	int bit_pos = (4 - gy) * 4 + (3 - gx);
	return float((glyph_mask(idx) >> bit_pos) & 1);
}

void fragment() {
	vec4 orig = textureLod(screen_texture, SCREEN_UV, 0.0);
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;

	vec2 cells = max(vec2(1.0), floor(res / cell_size));
	vec2 cell_id = floor(SCREEN_UV * cells);
	vec2 cell_uv = (cell_id + 0.5) / cells;
	vec2 local_uv = fract(SCREEN_UV * cells);

	vec3 cell_rgb = textureLod(screen_texture, clamp(cell_uv, 0.001, 0.999), 0.0).rgb;
	float raw_lum = luma(cell_rgb);
	float lum = clamp(pow(raw_lum, 0.78) * brightness + 0.11, 0.0, 1.0);
	int glyph_idx = int(clamp(floor(lum * 9.99), 0.0, 9.0));
	float bit_on = sample_glyph(glyph_idx, local_uv);

	vec3 fg = mix(tint_color.rgb * (0.28 + raw_lum * 1.4), cell_rgb * brightness, 0.55);
	vec3 ascii_col = mix(bg_color.rgb, fg, bit_on);

	if (protect_text) {
		// Ultra-fast 5-tap mipmap + cross detector (vs 243 taps): 0 stutter on integrated GPU
		float p0 = sqrt(max(0.0, luma(orig.rgb)));
		float pm = sqrt(max(0.0, luma(textureLod(screen_texture, SCREEN_UV, 2.5).rgb)));
		vec2 px = SCREEN_PIXEL_SIZE * 2.0;
		float pl = sqrt(max(0.0, luma(textureLod(screen_texture, clamp(SCREEN_UV - vec2(px.x, 0.0), 0.001, 0.999), 0.0).rgb)));
		float pr = sqrt(max(0.0, luma(textureLod(screen_texture, clamp(SCREEN_UV + vec2(px.x, 0.0), 0.001, 0.999), 0.0).rgb)));
		float pu = sqrt(max(0.0, luma(textureLod(screen_texture, clamp(SCREEN_UV - vec2(0.0, px.y), 0.001, 0.999), 0.0).rgb)));
		float pd = sqrt(max(0.0, luma(textureLod(screen_texture, clamp(SCREEN_UV + vec2(0.0, px.y), 0.001, 0.999), 0.0).rgb)));
		float cross_e = min(abs(pr - pl), abs(pu - pd));
		float halo_e = abs(pm - p0);
		float halo = smoothstep(0.09, 0.22, max(cross_e, halo_e * 1.35));
		COLOR = vec4(mix(ascii_col, orig.rgb, halo), 1.0);
	} else {
		COLOR = vec4(ascii_col, 1.0);
	}
}
