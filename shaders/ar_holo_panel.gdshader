shader_type canvas_item;

// ============================================================================
// Último Refúgio 3D — Shader AR-Glasses / Painel Holográfico Translúcido (v21)
// - Corpo de vidro óptico altamente translúcido (vê-se o cenário 3D atrás!)
// - Bordas finas e nítidas com luz de contorno + cantoneiras holográficas AR
// - Scanlines finas em movimento + varredura diagonal (shimmer)
// - Halo externo suave + leve inclinação em perspectiva (tilt_x)
// ============================================================================

uniform vec4 tint_color : source_color = vec4(0.04, 0.09, 0.17, 0.24);
uniform vec4 edge_color : source_color = vec4(0.42, 0.94, 1.00, 0.95);
uniform vec4 gold_accent : source_color = vec4(1.00, 0.86, 0.44, 0.95);
uniform float corner_radius = 0.032;
uniform float border_width = 0.0045;
uniform float scanline_density = 135.0;
uniform float scanline_strength = 0.055;
uniform float shimmer_strength = 0.14;
uniform float glow_strength = 0.34;
uniform float tilt_x = 0.0; // -0.025 (painel esquerdo) ou +0.025 (painel direito)

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	// Leve distorção em perspectiva 3D (efeito painel flutuando angulado para a câmera)
	vec2 uv = UV;
	vec2 p = uv - vec2(0.5);
	float persp = 1.0 + p.x * tilt_x * 2.2;
	p.y *= persp;

	vec2 box_half = vec2(0.478, 0.478);
	float d = sd_round_box(p, box_half, corner_radius);

	// Halo luminoso externo suave
	if (d > 0.0) {
		float halo = exp(-d * 68.0) * glow_strength;
		vec3 hcol = mix(edge_color.rgb, gold_accent.rgb, 0.38);
		COLOR = vec4(hcol, halo);
	} else {
		// Vidro óptico AR muito translúcido com leve gradiente Fresnel interno
		float fresnel = smoothstep(-0.18, 0.0, d);
		vec3 base = tint_color.rgb + edge_color.rgb * (0.04 + 0.08 * fresnel) * (1.0 - uv.y * 0.4);

		// Scanlines holográficas sutis em movimento
		float scan = 0.5 + 0.5 * sin(uv.y * scanline_density * 6.28318 - TIME * 1.8);
		float micro_grid = 0.5 + 0.5 * sin(uv.x * 90.0 * 6.28318) * sin(uv.y * 90.0 * 6.28318);
		base += edge_color.rgb * (scan * scanline_strength + micro_grid * 0.012);

		// Varredura diagonal luminosa (optical glass shimmer)
		float sweep = fract(TIME * 0.19) * 2.6 - 0.8;
		float diag = (uv.x * 0.72 + uv.y * 0.58) - sweep;
		float shimmer = exp(-diag * diag * 42.0) * shimmer_strength;
		base += mix(edge_color.rgb, gold_accent.rgb, 0.55) * shimmer;

		// Linha de brilho interno junto à borda
		float inner_rim = smoothstep(-0.042, 0.0, d) * 0.28;
		vec3 rim_col = mix(edge_color.rgb, gold_accent.rgb, clamp(uv.x * 0.55 + (1.0 - uv.y) * 0.45, 0.0, 1.0));
		base += rim_col * inner_rim;

		// Borda fina nítida + cantoneiras holográficas reforçadas nos 4 cantos
		float border_mask = smoothstep(-border_width * 1.7, -border_width * 0.15, d);
		float near_x = smoothstep(0.35, 0.46, abs(p.x));
		float near_y = smoothstep(0.35, 0.46, abs(p.y));
		float corner_bracket = border_mask * max(near_x * step(0.41, abs(p.y)), near_y * step(0.41, abs(p.x)));
		vec3 bcol = mix(edge_color.rgb, gold_accent.rgb, 0.35 + 0.65 * corner_bracket);

		vec3 col = mix(base, bcol, clamp(border_mask * 0.90 + corner_bracket * 0.45, 0.0, 1.0));
		float alpha = clamp(
			tint_color.a
			+ inner_rim * 0.38
			+ border_mask * 0.68
			+ corner_bracket * 0.26
			+ shimmer * 0.40
			+ scan * 0.025,
			0.0,
			0.96
		);
		COLOR = vec4(col, alpha);
	}
}
