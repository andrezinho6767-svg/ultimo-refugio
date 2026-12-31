shader_type sky;
render_mode use_half_res_pass;

// ============================================================================
// Último Refúgio 3D — Céu Crepuscular com Fenda Dourada (v5)
// - Gradiente contínuo: azul profundo -> violeta -> rosa -> âmbar-malva suave
// - Linha do horizonte sem emenda: cor exata em y = 0 casa com horizon_haze_color
//   do chão e do backdrop da cidadela.
// - Fenda Dourada bem definida: núcleo branco-quente, halos dourado/âmbar em
//   camadas, energia animada e leve acento violeta na borda externa.
// ============================================================================

group_uniforms Dusk_Gradient;
uniform vec3 zenith_color : source_color = vec3(0.05, 0.06, 0.25);
uniform vec3 mid_sky_color : source_color = vec3(0.24, 0.20, 0.45);
uniform vec3 horizon_rose_color : source_color = vec3(0.68, 0.42, 0.56);
uniform vec3 horizon_color : source_color = vec3(0.68, 0.50, 0.48);
uniform vec3 ground_color : source_color = vec3(0.24, 0.22, 0.34);
uniform float horizon_band_sharpness : hint_range(1.0, 8.0) = 2.6;

group_uniforms Dusk_Sun;
uniform vec3 sun_color : source_color = vec3(1.0, 0.78, 0.46);
uniform float sun_disc_size : hint_range(0.005, 0.08) = 0.026;
uniform float sun_halo_intensity : hint_range(0.0, 2.0) = 0.34;

group_uniforms Golden_Rift;
uniform bool enable_rift = true;
uniform vec3 rift_direction = vec3(0.30, 0.34, -0.89);
uniform float rift_tilt : hint_range(-1.57, 1.57) = 0.42;
uniform float rift_length : hint_range(0.15, 0.95) = 0.46;
uniform float rift_width : hint_range(0.008, 0.08) = 0.020;
uniform vec3 rift_core_color : source_color = vec3(1.0, 0.80, 0.34);
uniform vec3 rift_inner_color : source_color = vec3(1.0, 0.78, 0.32);
uniform vec3 rift_outer_color : source_color = vec3(0.95, 0.54, 0.20);
uniform vec3 rift_edge_accent_color : source_color = vec3(0.72, 0.60, 0.94);
uniform float rift_edge_accent_strength : hint_range(0.0, 1.0) = 0.44;
uniform float rift_intensity : hint_range(0.0, 8.0) = 2.45;
uniform float rift_pulse_speed : hint_range(0.1, 4.0) = 0.9;

group_uniforms Painted_Clouds;
uniform vec3 cloud_color_lit : source_color = vec3(0.98, 0.72, 0.54);
uniform vec3 cloud_color_shadow : source_color = vec3(0.24, 0.20, 0.38);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.54;
uniform float cloud_speed : hint_range(0.0, 0.1) = 0.007;

group_uniforms Stars;
uniform float star_density : hint_range(0.0, 1.0) = 0.45;
uniform float star_brightness : hint_range(0.0, 2.0) = 1.08;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += noise2d(p) * a;
		p = p * 2.07 + vec2(3.1, 1.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;
	float up = clamp(y, 0.0, 1.0);
	float horizon_t = pow(1.0 - up, horizon_band_sharpness);

	// 1. Gradiente suave: azul profundo -> violeta -> rosa -> cor exata de horizonte em y=0
	vec3 sky_col = mix(mid_sky_color, zenith_color, smoothstep(0.12, 0.85, up));
	sky_col = mix(sky_col, horizon_rose_color, smoothstep(0.06, 0.65, 1.0 - up) * 0.62);
	float horiz_blend = 1.0 - smoothstep(0.0, 0.14, up);
	sky_col = mix(sky_col, horizon_color, horiz_blend);

	// Hemisfério inferior: parte exatamente de horizon_color em y=0 para ground_color
	if (y < 0.0) {
		float below_t = smoothstep(0.0, 0.28, -y);
		sky_col = mix(horizon_color, ground_color, below_t);
	}

	// 2. Brilho difuso do horizonte crepuscular (v14: sem disco solar competindo com a Fenda Dourada)
	if (LIGHT0_ENABLED) {
		float sun_dot = clamp(dot(dir, LIGHT0_DIRECTION), 0.0, 1.0);
		float halo = pow(sun_dot, 4.0) * sun_halo_intensity * 0.42;
		sky_col += sun_color * halo * smoothstep(-0.04, 0.12, y);
	}

	// 3. Estrelas no alto
	if (y > 0.14 && star_density > 0.01) {
		vec2 star_uv = dir.xz / (y + 0.35) * 95.0;
		vec2 cell = floor(star_uv);
		float rnd = hash21(cell);
		if (rnd > 1.0 - star_density * 0.06) {
			vec2 f = fract(star_uv) - 0.5;
			float d = length(f);
			float twinkle = 0.65 + 0.35 * sin(TIME * (1.8 + rnd * 4.0) + rnd * 40.0);
			float star = smoothstep(0.22, 0.02, d) * twinkle * smoothstep(0.14, 0.45, y);
			sky_col += vec3(0.92, 0.94, 1.0) * star * star_brightness;
		}
	}

	// 3b. v19: Lua Crescente Crepuscular + Lua-Companheira pintadas no quadrante superior esquerdo (equilibram a Fenda à direita!)
	if (y > 0.06) {
		vec3 moon_dir = normalize(vec3(-0.34, 0.30, -0.89));
		float md = acos(clamp(dot(dir, moon_dir), -1.0, 1.0));
		float moon_r = 0.036;
		if (md < moon_r * 4.5) {
			// Halo lunar suave prateado-âmbar
			float m_halo = exp(-md / (moon_r * 1.35)) * smoothstep(moon_r * 4.4, moon_r * 1.05, md) * 0.22 * smoothstep(0.06, 0.18, y);
			sky_col += vec3(0.92, 0.84, 0.72) * m_halo;
			// Disco lunar em crescente (subtrai disco deslocado para criar o crescente élfico!)
			vec3 cut_dir = normalize(moon_dir + vec3(0.017, 0.011, 0.0));
			float cd = acos(clamp(dot(dir, cut_dir), -1.0, 1.0));
			float disc = smoothstep(moon_r, moon_r * 0.86, md);
			float cut = smoothstep(moon_r * 0.94, moon_r * 0.78, cd);
			float crescent = clamp(disc - cut * 0.92, 0.0, 1.0);
			float maria = 0.86 + 0.14 * noise2d(dir.xy * 65.0);
			vec3 moon_col = vec3(0.98, 0.92, 0.78) * maria;
			sky_col = mix(sky_col, moon_col, crescent * 0.88 * smoothstep(0.08, 0.20, y));
		}
		// Pequena lua-companheira violeta-pérola próxima ao crescente
		vec3 m2_dir = normalize(vec3(-0.25, 0.36, -0.90));
		float m2d = acos(clamp(dot(dir, m2_dir), -1.0, 1.0));
		float m2_disc = smoothstep(0.011, 0.0085, m2d);
		float m2_halo = exp(-m2d / 0.022) * 0.14;
		sky_col += vec3(0.76, 0.72, 0.96) * m2_halo * smoothstep(0.08, 0.20, y);
		sky_col = mix(sky_col, vec3(0.88, 0.86, 0.98), m2_disc * 0.78 * smoothstep(0.08, 0.20, y));
	}

	// 4. Nuvens pintadas em 2 camadas (v14: cirros altos violeta-rosa + bancos crepusculares dourados)
	if (y > 0.03 && cloud_coverage > 0.01) {
		// Camada alta (cirros suaves)
		vec2 high_uv = dir.xz / (y + 0.42) * vec2(1.4, 0.85) + vec2(TIME * cloud_speed * 0.55, TIME * cloud_speed * 0.2);
		float hc = fbm(high_uv);
		float high_mask = smoothstep(0.46, 0.78, hc) * smoothstep(0.08, 0.35, y);
		vec3 high_col = mix(cloud_color_shadow * 1.15, horizon_rose_color * 1.12, smoothstep(0.45, 0.75, hc));
		sky_col = mix(sky_col, high_col, high_mask * 0.38);

		// Camada baixa principal (bancos de nuvens pintadas iluminadas por baixo)
		vec2 cloud_uv = dir.xz / (y + 0.26) * 1.12 + vec2(TIME * cloud_speed, TIME * cloud_speed * 0.35);
		float c = fbm(cloud_uv);
		float c_detail = fbm(cloud_uv * 2.3 - vec2(TIME * cloud_speed * 0.6, 0.0));
		float cloud_shape = smoothstep(1.0 - cloud_coverage, 1.0 - cloud_coverage + 0.30, c * 0.76 + c_detail * 0.24);
		float horizon_fade = smoothstep(0.03, 0.20, y);
		float lit_band = smoothstep(0.30, 0.76, c_detail) * (0.38 + 0.62 * horizon_t);
		vec3 cloud_col = mix(cloud_color_shadow, cloud_color_lit, lit_band);
		sky_col = mix(sky_col, cloud_col, cloud_shape * horizon_fade * 0.76);

		// v15: Faixa baixa de nuvens crepusculares pintadas logo atrás das torres élficas (visível na câmera de Combate!)
		vec2 band_uv = vec2(atan(dir.x, -dir.z) * 2.4 + TIME * cloud_speed * 0.45, y * 14.0);
		float b1 = fbm(band_uv * vec2(1.15, 0.85));
		float b2 = fbm(band_uv * vec2(2.3, 1.6) + vec2(4.2, -1.3));
		float band_mask = smoothstep(0.44, 0.72, b1 * 0.70 + b2 * 0.30);
		float band_elev = smoothstep(0.012, 0.055, y) * (1.0 - smoothstep(0.14, 0.28, y));
		vec3 band_col = mix(cloud_color_shadow * 1.18, cloud_color_lit * 1.08, smoothstep(0.32, 0.72, b2));
		sky_col = mix(sky_col, band_col, band_mask * band_elev * 0.52);
	}

	// 5. Fenda Dimensional Crepuscular (v19: rachadura diagonal/horizontal ramificada com núcleo violeta-escuro e borda ouro líquido, sem estouro branco)
	if (enable_rift && rift_intensity > 0.01) {
		vec3 r_dir = normalize(rift_direction);
		vec3 up_ref = abs(r_dir.y) > 0.98 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
		vec3 r_right = normalize(cross(up_ref, r_dir));
		vec3 r_up = cross(r_dir, r_right);

		float facing = dot(dir, r_dir);
		if (facing > 0.12) {
			vec2 local_p = vec2(dot(dir, r_right), dot(dir, r_up)) / max(facing, 0.25);
			float cs = cos(rift_tilt);
			float sn = sin(rift_tilt);
			// rp.x = ao longo da fenda (diagonal/horizontal), rp.y = perpendicular à fenda
			vec2 rp = vec2(local_p.x * cs - local_p.y * sn, local_p.x * sn + local_p.y * cs);

			float len_half = max(rift_length, 0.16);
			float x_norm = clamp(abs(rp.x) / len_half, 0.0, 1.0);
			float main_taper = pow(max(1.0 - x_norm * x_norm, 0.0), 1.35);

			// Traço serrilhado em múltiplos segmentos quebrados (rachadura dimensional, não chama lisa)
			float jag1 = (noise2d(vec2(rp.x * 16.0 + 2.3, 1.7)) - 0.5) * 0.042;
			float jag2 = (noise2d(vec2(rp.x * 38.0 - 4.1, 6.2)) - 0.5) * 0.016;
			float jag3 = (noise2d(vec2(rp.x * 78.0 + TIME * 0.12, 9.4)) - 0.5) * 0.006;
			float main_curve = (rp.x * rp.x) * 0.32 + jag1 + jag2 + jag3;
			float dist_main = abs(rp.y - main_curve);

			// Ramificação secundária 1 (sai da metade direita para cima-diagonal)
			float b1_start = 0.035;
			float b1_len = len_half * 0.56;
			float b1_t = clamp((rp.x - b1_start) / b1_len, 0.0, 1.0);
			float b1_mask = step(b1_start, rp.x) * (1.0 - smoothstep(0.85, 1.0, b1_t)) * pow(1.0 - b1_t, 0.75);
			float b1_y = main_curve + b1_t * 0.095 + (noise2d(vec2(b1_t * 14.0, 3.3)) - 0.5) * 0.018;
			float dist_b1 = abs(rp.y - b1_y);

			// Ramificação secundária 2 (sai da metade esquerda para baixo-diagonal)
			float b2_start = -0.025;
			float b2_len = len_half * 0.52;
			float b2_t = clamp((b2_start - rp.x) / b2_len, 0.0, 1.0);
			float b2_mask = step(rp.x, b2_start) * (1.0 - smoothstep(0.85, 1.0, b2_t)) * pow(1.0 - b2_t, 0.75);
			float b2_y = main_curve - b2_t * 0.082 + (noise2d(vec2(b2_t * 16.0, 8.1)) - 0.5) * 0.015;
			float dist_b2 = abs(rp.y - b2_y);

			// Ramificação fina 3 (pequena fissura superior esquerda)
			float b3_start = -0.085;
			float b3_len = len_half * 0.34;
			float b3_t = clamp((b3_start - rp.x) / b3_len, 0.0, 1.0);
			float b3_mask = step(rp.x, b3_start) * (1.0 - smoothstep(0.82, 1.0, b3_t)) * pow(1.0 - b3_t, 0.85);
			float b3_y = main_curve + b3_t * 0.058 + (noise2d(vec2(b3_t * 18.0, 12.7)) - 0.5) * 0.011;
			float dist_b3 = abs(rp.y - b3_y);

			float w_main = max(rift_width * (0.45 + 1.15 * main_taper), 0.0022);
			float w_branch = max(rift_width * 0.52, 0.0018);

			// v21: Fenda luminosa em ouro líquido com linha interior violeta fina e halo quente
			float void_core = smoothstep(w_main * 0.30, w_main * 0.06, dist_main) * pow(main_taper, 0.90);
			float void_b1 = smoothstep(w_branch * 0.26, w_branch * 0.05, dist_b1) * b1_mask * 0.45;
			float void_b2 = smoothstep(w_branch * 0.26, w_branch * 0.05, dist_b2) * b2_mask * 0.40;
			float void_total = clamp(max(void_core, max(void_b1, void_b2)), 0.0, 1.0);

			// Borda dourada incandescente + núcleo quente abraçando a fissura e ramificações
			float rim_main = exp(-pow(dist_main / (w_main * 1.45), 2.0)) * main_taper;
			float hot_core = exp(-pow(dist_main / (w_main * 0.55), 2.0)) * main_taper;
			float rim_b1 = exp(-pow(dist_b1 / (w_branch * 1.45), 2.0)) * b1_mask * 0.88;
			float rim_b2 = exp(-pow(dist_b2 / (w_branch * 1.45), 2.0)) * b2_mask * 0.82;
			float rim_b3 = exp(-pow(dist_b3 / (w_branch * 1.25), 2.0)) * b3_mask * 0.68;
			float gold_rim = clamp(rim_main + rim_b1 + rim_b2 + rim_b3, 0.0, 1.25);

			// Halo atmosférico dourado-âmbar amplo e suave
			float radial_d = length(vec2(rp.x / (len_half * 1.25), rp.y / 0.16));
			float soft_halo = exp(-radial_d * 1.85) * 0.58;
			float wisps = fbm(vec2(rp.x * 7.5 - TIME * 0.15, rp.y * 10.0));
			float pulse = 0.94 + 0.06 * sin(TIME * rift_pulse_speed + rp.x * 6.0);
			float horiz_mask = smoothstep(-0.02, 0.09, y);

			// 1) Halo dourado-âmbar com toque violeta suave
			vec3 halo_col = mix(rift_outer_color, rift_inner_color, 0.62) * (0.78 + 0.36 * wisps);
			sky_col += halo_col * soft_halo * rift_intensity * 0.88 * pulse * horiz_mask;

			// 2) Rasgo luminoso em ouro líquido + núcleo quente (zero estouro branco)
			vec3 rim_col = mix(rift_outer_color, vec3(1.0, 0.90, 0.52), clamp(gold_rim * 0.82 + hot_core * 0.35, 0.0, 1.0));
			sky_col = mix(sky_col, rim_col, clamp(gold_rim * 0.92 * horiz_mask, 0.0, 0.94));
			sky_col += vec3(1.0, 0.88, 0.46) * hot_core * 0.68 * pulse * horiz_mask;

			// 3) Linha central violeta profunda sutil (dá leitura de rasgo dimensional sem escurecer o brilho!)
			vec3 void_col = vec3(0.24, 0.10, 0.42) + vec3(0.22, 0.12, 0.34) * wisps * 0.4;
			sky_col = mix(sky_col, void_col, void_total * 0.34 * horiz_mask);
		}
	}

	// Limita HDR para preservar cores douradas vivas sem overflow em OpenGL3/software glow
	COLOR = clamp(sky_col, vec3(0.0), vec3(1.06, 0.88, 0.64));
}
