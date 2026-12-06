shader_type canvas_item;

uniform float cell_size : hint_range(4.0, 16.0, 1.0) = 7.0;
uniform vec4 bg_color : source_color = vec4(0.068, 0.068, 0.068, 1.0);
uniform vec4 glyph_color : source_color = vec4(0.14, 0.16, 0.15, 1.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

int glyph_mask(int idx) {
	if (idx <= 0) return 0;      // ' '
	if (idx == 1) return 2;      // '.'
	if (idx == 2) return 131074; // ':'
	if (idx == 3) return 3840;   // '-'
	if (idx == 4) return 14148;  // '+'
	return 61680;                // '='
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
	vec2 cell_id = floor(FRAGCOORD.xy / cell_size);
	vec2 local_uv = fract(FRAGCOORD.xy / cell_size);
	float n = hash21(cell_id + floor(TIME * 0.5) * 0.01);
	int idx = int(floor(n * 5.2));
	float bit_on = sample_glyph(idx, local_uv);
	COLOR = vec4(mix(bg_color.rgb, glyph_color.rgb, bit_on), 1.0);
}
