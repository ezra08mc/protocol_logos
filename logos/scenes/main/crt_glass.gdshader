shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float curvature : hint_range(0.0, 0.25) = 0.085;
uniform float scanline_alpha : hint_range(0.0, 0.35) = 0.135;
uniform float grille_strength : hint_range(0.0, 0.25) = 0.085;
uniform float chroma_offset : hint_range(0.0, 3.0) = 1.15;
uniform float bloom_strength : hint_range(0.0, 0.5) = 0.22;
uniform float noise_strength : hint_range(0.0, 0.08) = 0.014;
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.32;
uniform float glass_sheen : hint_range(0.0, 0.2) = 0.055;
uniform float bezel_radius : hint_range(0.0, 0.1) = 0.032;

vec2 curve_uv(vec2 uv) {
	vec2 centered = uv * 2.0 - 1.0;
	vec2 offset = abs(centered.yx) * curvature;
	centered = centered + centered * offset * offset * 3.4;
	return centered * 0.5 + 0.5;
}

float rounded_bezel_sdf(vec2 uv, float r) {
	vec2 p = abs(uv - 0.5) - (vec2(0.5) - vec2(r));
	return length(max(p, 0.0)) + min(max(p.x, p.y), 0.0) - r;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 cuv = curve_uv(SCREEN_UV);

	if (cuv.x < 0.0 || cuv.x > 1.0 || cuv.y < 0.0 || cuv.y > 1.0) {
		COLOR = vec4(0.012, 0.013, 0.014, 1.0);
	} else {
		float sdf = rounded_bezel_sdf(cuv, bezel_radius);
		float mask = 1.0 - smoothstep(-0.004, 0.003, sdf);
		float inner_bevel = smoothstep(-0.012, -0.003, sdf) * (1.0 - smoothstep(-0.003, 0.002, sdf));

		// Edge-weighted RGB beam convergence offset (center stays razor-sharp)
		vec2 from_center = cuv - vec2(0.5);
		float edge_r2 = dot(from_center, from_center) * 4.0;
		vec2 chroma_shift = from_center * SCREEN_PIXEL_SIZE * chroma_offset * edge_r2 * 1.8;

		float r = texture(screen_texture, clamp(cuv + chroma_shift, 0.0, 1.0)).r;
		float g = texture(screen_texture, cuv).g;
		float b = texture(screen_texture, clamp(cuv - chroma_shift, 0.0, 1.0)).b;
		vec3 col = vec3(r, g, b);

		// Dual-radius phosphor halation (bloom on bright pixels)
		vec2 px1 = SCREEN_PIXEL_SIZE * 1.8;
		vec2 px2 = SCREEN_PIXEL_SIZE * 4.2;
		vec3 halo = (
			texture(screen_texture, clamp(cuv + vec2(px1.x, 0.0), 0.0, 1.0)).rgb +
			texture(screen_texture, clamp(cuv - vec2(px1.x, 0.0), 0.0, 1.0)).rgb +
			texture(screen_texture, clamp(cuv + vec2(0.0, px1.y), 0.0, 1.0)).rgb +
			texture(screen_texture, clamp(cuv - vec2(0.0, px1.y), 0.0, 1.0)).rgb +
			texture(screen_texture, clamp(cuv + vec2(px2.x, px2.y), 0.0, 1.0)).rgb * 0.7 +
			texture(screen_texture, clamp(cuv + vec2(-px2.x, px2.y), 0.0, 1.0)).rgb * 0.7 +
			texture(screen_texture, clamp(cuv + vec2(px2.x, -px2.y), 0.0, 1.0)).rgb * 0.7 +
			texture(screen_texture, clamp(cuv - vec2(px2.x, px2.y), 0.0, 1.0)).rgb * 0.7
		) / 6.8;
		float halo_luma = dot(halo, vec3(0.299, 0.587, 0.114));
		col += halo * smoothstep(0.18, 0.9, halo_luma) * bloom_strength;

		// Curved horizontal scanlines
		float scan = sin(cuv.y * 440.0 * 6.28318) * 0.5 + 0.5;
		col *= 1.0 - scanline_alpha * scan;

		// Subtle RGB aperture grille / shadow mask
		float sub = mod(floor(FRAGCOORD.x), 3.0);
		vec3 mask_rgb = vec3(
			sub < 0.5 ? 1.0 + grille_strength : 1.0 - grille_strength * 0.5,
			(sub >= 0.5 && sub < 1.5) ? 1.0 + grille_strength : 1.0 - grille_strength * 0.5,
			sub >= 1.5 ? 1.0 + grille_strength : 1.0 - grille_strength * 0.5
		);
		col *= mask_rgb;

		// Subtle rolling power-supply refresh wave + micro-flicker
		float roll = sin(cuv.y * 6.28318 - TIME * 1.15) * 0.012;
		float flicker = sin(TIME * 48.0) * 0.004;
		col *= 1.0 + roll + flicker;

		// Ultra-fine analog phosphor grain
		float grain = (hash12(FRAGCOORD.xy + fract(TIME) * 237.1) - 0.5) * noise_strength;
		col += vec3(grain);

		// Convex glass sheen + corner reflection
		float sheen_band = exp(-pow((cuv.y - 0.31) * 5.0, 2.0)) * (1.0 - abs(cuv.x - 0.5) * 0.85);
		float corner_gloss = pow(max(0.0, 1.0 - length(cuv - vec2(0.21, 0.13)) * 1.55), 2.2);
		col += vec3(0.76, 0.88, 0.82) * glass_sheen * (sheen_band * 0.55 + corner_gloss * 0.5);

		// Deep tube edge vignette
		vec2 v = cuv * (1.0 - cuv.yx);
		float vig = clamp(pow(v.x * v.y * 16.0, vignette_strength), 0.0, 1.0);
		col *= mix(0.54, 1.0, vig);

		// Warm-emerald CRT phosphor tint + recessed bezel rim highlight
		col *= vec3(0.975, 1.025, 0.985);
		col += vec3(0.06, 0.075, 0.07) * inner_bevel;
		col = mix(vec3(0.012, 0.013, 0.014), col, mask);
		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	}
}
