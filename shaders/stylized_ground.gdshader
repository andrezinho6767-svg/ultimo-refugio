shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// ============================================================================
// Último Refúgio 3D — Terreno Estilizado da Cidadela Élfica (v6)
// - Detalhe nítido perto da câmera: pinceladas de grama, folhas e pedrinhas
//   que entram suavemente em < 24 m (elimina aspecto borrado em primeiro plano)
// - Lajotas élficas com juntas mais finas, claras e suaves + desgaste + musgo
// - Grama oliva/sálvia com variação macro e acentos de folhas de outono
// - Fusão perfeita com o horizonte do céu (sem linha dura)
// ============================================================================

group_uniforms Grass_Layer;
uniform vec3 grass_color_a : source_color = vec3(0.21, 0.29, 0.20);
uniform vec3 grass_color_b : source_color = vec3(0.36, 0.45, 0.24);
uniform vec3 grass_blade_tip : source_color = vec3(0.50, 0.54, 0.28);
uniform float grass_scale : hint_range(0.05, 2.0) = 0.36;
uniform float near_detail_strength : hint_range(0.0, 0.5) = 0.26;

group_uniforms Autumn_Litter_Layer;
uniform vec3 litter_color_gold : source_color = vec3(0.74, 0.58, 0.25);
uniform vec3 litter_color_amber : source_color = vec3(0.62, 0.41, 0.18);
uniform vec3 litter_color_crimson : source_color = vec3(0.48, 0.24, 0.17);
uniform vec3 litter_color_rust : source_color = vec3(0.40, 0.28, 0.18);
uniform float litter_coverage : hint_range(0.0, 1.0) = 0.25;
uniform float litter_scale : hint_range(0.05, 2.0) = 0.30;

group_uniforms Elven_Stone_Path;
uniform vec3 stone_color_a : source_color = vec3(0.66, 0.63, 0.58);
uniform vec3 stone_color_b : source_color = vec3(0.76, 0.73, 0.67);
uniform vec3 mortar_color : source_color = vec3(0.52, 0.55, 0.51);
uniform vec3 moss_color : source_color = vec3(0.26, 0.36, 0.23);
uniform float moss_in_cracks : hint_range(0.0, 1.0) = 0.42;
uniform float mortar_strength : hint_range(0.0, 1.0) = 0.22;
uniform vec3 gold_trim_color : source_color = vec3(0.86, 0.71, 0.36);
uniform float gold_trim_strength : hint_range(0.0, 1.0) = 0.34;
uniform float arena_plaza_radius : hint_range(0.0, 20.0) = 4.3;
uniform float path_width : hint_range(0.0, 8.0) = 2.6;
uniform float stone_everywhere : hint_range(0.0, 1.0) = 0.0;
uniform float stone_tile_scale : hint_range(0.2, 4.0) = 1.75;

group_uniforms Macro_Variation;
uniform float macro_scale : hint_range(0.005, 0.2) = 0.04;
uniform float macro_strength : hint_range(0.0, 0.5) = 0.18;
uniform float warp_strength : hint_range(0.0, 6.0) = 1.9;
uniform float map_half_size : hint_range(5.0, 200.0) = 25.0;
uniform float edge_darkening : hint_range(0.0, 0.6) = 0.0;
uniform float edge_fade_width : hint_range(1.0, 20.0) = 7.0;

group_uniforms Cloud_Shadows;
uniform float cloud_shadow_strength : hint_range(0.0, 0.5) = 0.11;
uniform float cloud_shadow_scale : hint_range(0.01, 0.2) = 0.038;
uniform vec2 cloud_shadow_speed = vec2(0.016, 0.010);

group_uniforms Distance_Haze;
uniform vec3 horizon_haze_color : source_color = vec3(0.66, 0.48, 0.48);
uniform float horizon_haze_start : hint_range(5.0, 200.0) = 24.0;
uniform float horizon_haze_end : hint_range(10.0, 400.0) = 92.0;
uniform float horizon_haze_strength : hint_range(0.0, 1.0) = 1.0;

group_uniforms Toon_Lighting;
uniform vec3 warm_light_tint : source_color = vec3(1.0, 0.96, 0.88);
uniform vec3 cool_shadow_tint : source_color = vec3(0.40, 0.44, 0.64);

varying vec3 v_world_pos;
varying float v_haze;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += noise2d(p) * amp;
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03;
		amp *= 0.5;
	}
	return v;
}

vec2 stone_voronoi(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float min_d1 = 8.0;
	float min_d2 = 8.0;
	float cell_id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float h = hash21(i + g);
			vec2 o = vec2(h, hash21(i + g + vec2(17.1, 31.7)));
			vec2 r = g + o * 0.78 - f;
			float d = dot(r, r);
			if (d < min_d1) {
				min_d2 = min_d1;
				min_d1 = d;
				cell_id = h;
			} else if (d < min_d2) {
				min_d2 = d;
			}
		}
	}
	float edge = sqrt(min_d2) - sqrt(min_d1);
	return vec2(edge, cell_id);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float cam_dist = length(v_world_pos - CAMERA_POSITION_WORLD);
	float near_fade = 1.0 - smoothstep(10.0, 28.0, cam_dist);
	float grass_dist_falloff = 1.0 - smoothstep(14.0, 42.0, cam_dist);

	// Domain warp suave
	vec2 warp = vec2(fbm(wp * 0.12 + vec2(3.1, 7.7)), fbm(wp * 0.12 + vec2(9.2, 1.3))) - 0.5;
	vec2 wq = wp + warp * warp_strength;

	// 1. Grama oliva/sálvia + detalhe nítido de pinceladas de folhas de grama perto da câmera
	float brush = fbm(wq * vec2(1.3, 0.9) * grass_scale);
	vec3 grass = mix(grass_color_a, grass_color_b, smoothstep(0.18, 0.82, brush));
	// Pinceladas finas anisotrópicas (tufos de grama pintada) visíveis perto da câmera
	float close_fade = 1.0 - smoothstep(3.0, 14.5, cam_dist);
	float blades_a = noise2d(vec2(wp.x * 7.5 + warp.y * 2.2, wp.y * 14.5));
	float blades_micro = noise2d(vec2(wp.x * 19.0 + sin(wp.y * 6.0) * 0.4, wp.y * 34.0));
	float blades_b = noise2d(vec2(wp.x * 11.0, wp.y * 4.5 + warp.x * 2.0));
	float tuft_hi = smoothstep(0.58, 0.86, blades_a * 0.6 + blades_b * 0.4);
	float tuft_lo = smoothstep(0.42, 0.16, blades_a * 0.5 + blades_b * 0.5);
	grass = mix(grass, grass_blade_tip, tuft_hi * near_detail_strength * near_fade);
	grass *= 1.0 - tuft_lo * near_detail_strength * 0.65 * near_fade;

	// 2. Folhas de outono caídas + micro-folhas nítidas perto da câmera
	float litter_n = fbm(wq * litter_scale + vec2(5.2, 1.7));
	float leaf_speck = noise2d(wp * 5.2);
	float leaf_crisp = smoothstep(0.58, 0.82, noise2d(wp * 9.5 + vec2(1.3, 4.7)));
	float leaf_hue = fbm(wq * 0.85 + vec2(11.0, 3.0));
	float litter_mask = smoothstep(1.0 - litter_coverage - 0.18, 1.0 - litter_coverage + 0.20, litter_n + (leaf_speck - 0.5) * 0.18);
	vec3 litter = mix(litter_color_rust, litter_color_crimson, smoothstep(0.15, 0.40, leaf_hue));
	litter = mix(litter, litter_color_amber, smoothstep(0.40, 0.65, leaf_hue));
	litter = mix(litter, litter_color_gold, smoothstep(0.65, 0.88, leaf_hue));
	litter *= mix(0.88, 1.16, leaf_speck * 0.6 + leaf_crisp * 0.4 * near_fade);

	vec3 terrain_col = mix(grass, litter, litter_mask * 0.85);
	// Pequenas flores/folhas douradas pontuais perto da câmera
	float gold_dot = smoothstep(0.84, 0.94, noise2d(wp * 7.8 + vec2(13.2, 6.4))) * near_fade * (1.0 - stone_everywhere);
	terrain_col = mix(terrain_col, litter_color_gold * 1.15, gold_dot * 0.45);

	// 3. Praça e caminho de pedra élfica (juntas finas e suaves, desgaste, musgo e pedrinhas)
	float warp_edge = (fbm(wq * 0.22) - 0.5) * 1.9;
	float dist_center = length(wp) + warp_edge * (1.0 - stone_everywhere * 0.75);
	float plaza_mask = 1.0 - smoothstep(arena_plaza_radius - 1.3, arena_plaza_radius + 1.5, dist_center);
	// v14: mantém a estrada contínua até mergulhar no haze dourado da cidadela (elimina mancha escura no topo do caminho)
	float path_far_fade = 1.0 - smoothstep(56.0, 96.0, length(wp));
	float path_x = abs(wp.x + sin(wp.y * 0.10) * 1.9) + warp_edge * 0.55;
	float path_mask = (1.0 - smoothstep(path_width * 0.5 - 0.85, path_width * 0.5 + 1.05, path_x)) * path_far_fade;
	float stone_mask = clamp(max(max(plaza_mask, path_mask), stone_everywhere), 0.0, 1.0);

	if (stone_mask > 0.005) {
		vec2 sv = wp + warp * 0.30 + vec2(wp.y, -wp.x) * 0.05;
		vec2 vor = stone_voronoi(sv * stone_tile_scale);
		// Junta mais fina e delicada (0.012..0.095)
		float mortar = 1.0 - smoothstep(0.012, 0.095, vor.x);
		float stone_grain = noise2d(wp * 6.5) - 0.5;
		vec3 stone = mix(stone_color_a, stone_color_b, vor.y);
		stone *= 1.0 + (brush - 0.5) * 0.08 + stone_grain * 0.08 * near_fade;

		// Musgo suave nas frestas
		float moss_n = fbm(wp * 0.55 + vec2(4.3, 8.1));
		float moss_m = mortar * smoothstep(0.38, 0.76, moss_n) * moss_in_cracks * (1.0 - stone_everywhere * 0.65);
		vec3 crack_col = mix(mortar_color, moss_color, moss_m);
		stone = mix(stone, crack_col, mortar * mortar_strength);

		// Filete dourado sutil nas juntas + anel ornamental da praça
		float trim = smoothstep(0.09, 0.125, vor.x) * (1.0 - smoothstep(0.13, 0.18, vor.x));
		stone = mix(stone, gold_trim_color, trim * gold_trim_strength * 0.22);
		float ring_r = mix(arena_plaza_radius * 0.64, 3.6, stone_everywhere);
		float ring = 1.0 - smoothstep(0.04, 0.20, abs(length(wp) - ring_r));
		float ring_mask = max(plaza_mask, stone_everywhere);
		stone = mix(stone, gold_trim_color, ring * ring_mask * gold_trim_strength * 0.65);

		// v19: Sulcos de carroça desgastados + poças de chuva crepusculares refletindo o céu violeta-dourado
		float road_center = -sin(wp.y * 0.10) * 1.9;
		float rut_d = abs(abs(wp.x - road_center) - 0.74);
		float rut_mask = (1.0 - smoothstep(0.06, 0.32, rut_d)) * path_mask * (1.0 - plaza_mask) * (1.0 - stone_everywhere);
		stone = mix(stone, stone * vec3(0.76, 0.72, 0.66), rut_mask * 0.50);
		// Poças de chuva esparsas nas depressões da estrada (visíveis perto/médio alcance, sem poluir a praça)
		float puddle_n = fbm(wp * 0.34 + vec2(4.7, 9.1));
		float puddle_zone = smoothstep(0.56, 0.74, puddle_n) * path_mask * (1.0 - plaza_mask * 0.85) * (1.0 - stone_everywhere) * (1.0 - smoothstep(16.0, 34.0, cam_dist));
		float puddle_core = smoothstep(0.28, 0.66, puddle_zone);
		float wet_rim = smoothstep(0.06, 0.32, puddle_zone) * (1.0 - puddle_core);
		stone = mix(stone, stone * vec3(0.62, 0.60, 0.64), wet_rim * 0.55);
		float sky_grad = clamp(0.45 + 0.35 * sin(wp.x * 0.6 + wp.y * 0.25 + TIME * 0.35), 0.0, 1.0);
		vec3 puddle_refl = mix(vec3(0.32, 0.28, 0.50), vec3(0.84, 0.62, 0.44), sky_grad);
		stone = mix(stone, puddle_refl, puddle_core * 0.62);

		// Borda orgânica desgastada caminho -> terra/musgo -> grama (transição natural sem recorte duro)
		float edge_noise = fbm(wp * 0.72 + vec2(11.3, 5.7));
		float dirt_band = smoothstep(0.02, 0.45, stone_mask) * (1.0 - smoothstep(0.45, 0.88, stone_mask)) * (1.0 - stone_everywhere);
		vec3 worn_earth = mix(vec3(0.30, 0.25, 0.19), moss_color, smoothstep(0.35, 0.75, edge_noise) * 0.55);
		float feathered_mask = smoothstep(0.14, 0.86, stone_mask + (edge_noise - 0.5) * 0.28 * (1.0 - stone_everywhere));
		terrain_col = mix(terrain_col, worn_earth, dirt_band * 0.52);
		terrain_col = mix(terrain_col, stone, feathered_mask);
	}

	// 4. Variação macro em grande escala
	float macro = fbm(wp * macro_scale + vec2(21.0, 4.0)) - 0.5;
	terrain_col *= 1.0 + macro * macro_strength * 2.0;

	// 5. Sombras suaves de nuvens (v14: atenua no caminho distante para não gerar mancha escura no horizonte)
	if (cloud_shadow_strength > 0.001) {
		float cloud_n = fbm(wp * cloud_shadow_scale + TIME * cloud_shadow_speed);
		float cloud_mask = smoothstep(0.45, 0.78, cloud_n) * (1.0 - smoothstep(18.0, 38.0, cam_dist));
		terrain_col *= mix(1.0, 1.0 - cloud_shadow_strength, cloud_mask);
	}

	// 6. Escurecimento opcional de borda
	if (edge_darkening > 0.001) {
		float edge_d = map_half_size - max(abs(wp.x), abs(wp.y));
		float edge_f = 1.0 - smoothstep(0.0, edge_fade_width, edge_d);
		terrain_col *= 1.0 - edge_darkening * edge_f;
	}

	// 7. Fusão perfeita com o horizonte do céu
	float haze = smoothstep(horizon_haze_start, horizon_haze_end, cam_dist) * horizon_haze_strength;
	v_haze = haze;

	ALBEDO = clamp(terrain_col, vec3(0.0), vec3(1.0)) * (1.0 - haze);
	EMISSION = horizon_haze_color * haze;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float wrapped = clamp((ndotl + 0.42) / 1.42, 0.0, 1.0) * mix(0.48, 1.0, ATTENUATION);
	float band = smoothstep(0.16, 0.84, wrapped);
	vec3 tint = mix(cool_shadow_tint, warm_light_tint, band);
	float intensity = mix(0.46, 1.0, band);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tint * intensity * 0.90 * (1.0 - v_haze);
}
