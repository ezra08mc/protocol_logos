shader_type canvas_item;

uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.08;
uniform float shake_speed : hint_range(0.0, 20.0) = 6.5;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * shake_speed);
	float pulse = step(0.84, hash12(vec2(t, 17.0)));

	float band = floor(uv.y * 28.0);
	float band_noise = hash12(vec2(band, t)) - 0.5;
	float band_mask = step(0.80, hash12(vec2(band + 9.0, t * 0.7))) * pulse;

	vec2 shifted_uv = uv;
	shifted_uv.x += band_noise * 0.035 * glitch_intensity * 6.0 * band_mask;
	shifted_uv = clamp(shifted_uv, vec2(0.0), vec2(1.0));

	vec4 tex = texture(TEXTURE, shifted_uv);
	float lum = max(tex.r, max(tex.g, tex.b));
	float key_alpha = smoothstep(0.06, 0.24, lum);

	float flicker = 1.0 - (0.08 * pulse * hash12(vec2(t, 4.0)));
	vec3 col = tex.rgb * flicker;

	COLOR = vec4(col, tex.a * key_alpha) * COLOR;
}
