shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// ============================================================================
// Último Refúgio 3D — Shader Painterly / WoW-like para assets KayKit (v5)
// Foco: modelos low-poly orgânicos e ricos, sem aparência "quadrada/chapada".
//  - variação de cor por objeto e posição no mundo (hue/value jitter sutil)
//  - gradiente vertical + AO falso (altura + cavidade + contato com o chão)
//  - wrap lighting suave + sombra azul-violeta de crepúsculo + luz dourada
//  - rim light dourado natural (fresnel x contraluz, sem halo artificial)
//  - brilho metálico suave (heurística por albedos metálicos/dourados)
//  - caneluras arquitetônicas opcionais (fluting_strength para colunas)
//  - hooks visuais opcionais para gameplay: hit_flash e dissolve_amount
// ============================================================================

group_uniforms Albedo;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_texture = false;
uniform bool use_vertex_color = false;
uniform bool preserve_skin_tones = false;
uniform vec4 armor_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform bool autumn_shift = false;
uniform vec3 autumn_foliage_color : source_color = vec3(0.95, 0.56, 0.16);
uniform float saturation_boost : hint_range(0.0, 1.6) = 1.02;
uniform float socket_ao_boost : hint_range(0.0, 1.0) = 0.0;
uniform bool bark_override = false;
uniform vec3 bark_override_color : source_color = vec3(0.24, 0.17, 0.12);
uniform float wind_sway_strength : hint_range(0.0, 0.3) = 0.0;
uniform float wind_sway_speed : hint_range(0.1, 4.0) = 1.45;

group_uniforms Painterly_Brush;
uniform float brush_strength : hint_range(0.0, 0.35) = 0.04;
uniform float brush_scale : hint_range(0.5, 12.0) = 1.8;
uniform vec2 brush_anisotropy = vec2(2.2, 0.85);
uniform float canvas_grain_strength : hint_range(0.0, 0.2) = 0.012;
uniform float world_variation_strength : hint_range(0.0, 0.3) = 0.075;
uniform float world_variation_scale : hint_range(0.02, 2.0) = 0.22;
uniform float color_jitter_strength : hint_range(0.0, 0.2) = 0.045;
uniform float fluting_strength : hint_range(0.0, 0.35) = 0.0;
uniform float fluting_count : hint_range(4.0, 32.0) = 14.0;

group_uniforms Soft_Shading;
uniform float wrap_amount : hint_range(0.0, 1.0) = 0.48;
uniform float softness : hint_range(0.05, 1.0) = 0.58;
uniform vec3 warm_light_tint : source_color = vec3(1.02, 0.96, 0.85);
uniform vec3 cool_shadow_tint : source_color = vec3(0.38, 0.42, 0.64);
uniform float shadow_min_brightness : hint_range(0.1, 0.8) = 0.42;

// Mantidos por compatibilidade com v1/v2/v3/v4
group_uniforms Legacy_Toon;
uniform sampler2D toon_ramp : source_color, filter_linear, repeat_disable;
uniform bool use_ramp_texture = false;
uniform int shadow_steps : hint_range(2, 5) = 3;
uniform float shadow_threshold : hint_range(-0.3, 0.6) = 0.05;
uniform float shadow_smoothness : hint_range(0.02, 0.45) = 0.16;

group_uniforms Hemisphere_And_AO;
uniform vec3 sky_tint : source_color = vec3(0.95, 0.97, 1.06);
uniform vec3 ground_tint : source_color = vec3(0.74, 0.70, 0.80);
uniform float hemisphere_strength : hint_range(0.0, 1.0) = 0.58;
uniform float height_ao_strength : hint_range(0.0, 0.6) = 0.22;
uniform float height_ao_range : hint_range(0.1, 4.0) = 1.3;
uniform float cavity_ao_strength : hint_range(0.0, 0.5) = 0.12;
uniform float ground_contact_ao : hint_range(0.0, 0.6) = 0.18;
uniform float edge_soften_strength : hint_range(0.0, 0.5) = 0.11;

group_uniforms Rim_Light;
uniform vec3 rim_color : source_color = vec3(1.0, 0.83, 0.48);
uniform vec3 rim_shadow_color : source_color = vec3(0.78, 0.60, 0.44);
uniform float rim_strength : hint_range(0.0, 3.0) = 0.68;
uniform float rim_power : hint_range(1.0, 8.0) = 3.1;
uniform float rim_back_bias : hint_range(0.0, 1.0) = 0.72;
uniform float rim_albedo_mix : hint_range(0.0, 1.0) = 0.42;

group_uniforms Specular;
uniform float specular_strength : hint_range(0.0, 0.6) = 0.11;
uniform float specular_threshold : hint_range(0.3, 0.98) = 0.76;
uniform float metallic_sheen : hint_range(0.0, 1.0) = 0.35;

group_uniforms Emission;
uniform vec3 emission_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;

group_uniforms Optional_Wind;
uniform bool enable_wind = false;
uniform float wind_strength : hint_range(0.0, 0.5) = 0.06;
uniform float wind_speed : hint_range(0.1, 6.0) = 1.8;

group_uniforms Gameplay_VFX_Hooks;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 hit_flash_color : source_color = vec3(1.0, 0.94, 0.78);
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 dissolve_edge_color : source_color = vec3(1.0, 0.76, 0.28);

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_local_pos;
varying vec3 v_obj_origin;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

vec3 adjust_saturation(vec3 col, float sat) {
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	return mix(vec3(luma), col, sat);
}

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (enable_wind) {
		float h = max(0.0, VERTEX.y);
		float phase = TIME * wind_speed + world_pos.x * 0.7 + world_pos.z * 0.5;
		VERTEX.x += sin(phase) * wind_strength * h;
		VERTEX.z += cos(phase * 0.8) * wind_strength * 0.6 * h;
		world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	v_world_pos = world_pos;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
	v_obj_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	// Hook opcional de dissolve (spawn/morte)
	vec3 dissolve_em = vec3(0.0);
	if (dissolve_amount > 0.001) {
		float dn = value_noise(v_world_pos * 4.2 + vec3(0.0, v_local_pos.y * 2.0, 0.0));
		if (dn < dissolve_amount) {
			discard;
		}
		float edge = 1.0 - smoothstep(0.0, 0.10, dn - dissolve_amount);
		dissolve_em = dissolve_edge_color * edge * 2.6;
	}

	vec4 base = albedo_color;
	if (use_albedo_texture) {
		base *= texture(albedo_texture, UV);
	}
	if (use_vertex_color) {
		base *= COLOR;
	}
	vec3 col = base.rgb;
	if (socket_ao_boost > 0.01) {
		// Aprofunda cavidades escuras (órbitas oculares, mandíbula, fendas ósseas) e preserva detalhe do atlas em mortos-vivos
		float ulum = dot(col, vec3(0.299, 0.587, 0.114));
		float cavity = smoothstep(0.05, 0.42, ulum);
		col *= mix(1.0, 0.28 + 0.72 * cavity, socket_ao_boost);
	}
	if (preserve_skin_tones) {
		// Protege pele pêssego e cabelo loiro no atlas KayKit; aplica armor_tint somente em armadura/roupas/capas!
		float skin_mask = smoothstep(0.58, 0.74, col.r) * smoothstep(0.44, 0.60, col.g) * smoothstep(0.06, 0.18, col.r - col.b);
		col = mix(col * armor_tint.rgb, col, skin_mask);
	}
	if (autumn_shift) {
		float g_mask = smoothstep(0.03, 0.14, col.g - max(col.r, col.b));
		float lum = dot(col, vec3(0.299, 0.587, 0.114));
		// v19: Quebra painterly de folhagem em 3 escalas (tufo amplo + folhas médias + detalhe fino) + AO sob a copa + translucidez dourada nas bordas
		float dapple = value_noise(v_world_pos * 1.85 + vec3(3.1, 1.7, 5.2));
		float fine_leaf = value_noise(v_world_pos * 5.6 + vec3(0.7, 2.3, 1.1));
		float micro_leaf = value_noise(v_world_pos * 12.5);
		float leaf_tuft = smoothstep(0.24, 0.78, fine_leaf * 0.65 + micro_leaf * 0.35);
		float crown_grad = smoothstep(-0.42, 0.72, v_world_normal.y);
		float under_ao = mix(0.54, 1.0, smoothstep(-0.68, 0.22, v_world_normal.y));
		vec3 deep_canopy = autumn_foliage_color * vec3(0.44, 0.38, 0.48);
		vec3 lit_canopy = mix(autumn_foliage_color, vec3(1.0, 0.84, 0.44), 0.34);
		vec3 leaf_col = mix(deep_canopy, lit_canopy, clamp(crown_grad * 0.58 + dapple * 0.26 + leaf_tuft * 0.26, 0.0, 1.0));
		leaf_col *= (0.76 + leaf_tuft * 0.38) * under_ao;
		// Subsurface/rim dourado suave nas bordas iluminadas da copa (leitura de folhas translúcidas ao crepúsculo)
		float leaf_rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.35) * smoothstep(-0.12, 0.58, v_world_normal.y);
		leaf_col += vec3(0.96, 0.74, 0.32) * leaf_rim * (0.24 + 0.20 * leaf_tuft);
		// Preserva um toque sutil de verde-oliva nas partes sombreadas da copa para riqueza cromática
		vec3 olive_mix = mix(col * vec3(0.76, 0.78, 0.50), leaf_col, 0.80 + crown_grad * 0.16);
		col = mix(col, olive_mix * (0.64 + lum * 0.66), g_mask);
		// v13/v19: Casca marrom-nogueira natural com veios e musgo sutil na parte superior dos galhos
		float bark_mask = (1.0 - g_mask) * smoothstep(0.02, 0.14, col.r - col.g);
		float bark_grain = value_noise(v_world_pos * 7.0);
		vec3 natural_bark = vec3(0.25, 0.18, 0.13) * (0.50 + lum * 0.88) * (0.86 + bark_grain * 0.28);
		col = mix(col, natural_bark, bark_mask * 0.94);
	}
	if (bark_override) {
		float blum = dot(col, vec3(0.299, 0.587, 0.114));
		float bark_grain = value_noise(v_world_pos * 5.2);
		vec3 wood = bark_override_color * (0.55 + blum * 0.75) * (0.86 + bark_grain * 0.28);
		float moss_n = value_noise(v_world_pos * 2.4 + vec3(4.1, 0.0, 2.7));
		float top_moss = smoothstep(0.35, 0.82, v_world_normal.y) * smoothstep(0.38, 0.72, moss_n);
		col = mix(wood, vec3(0.24, 0.34, 0.16), top_moss * 0.65);
	}

	// Variação suave por objeto (hue/value jitter) + variação por posição no mundo
	float obj_h1 = hash31(floor(v_obj_origin * 2.0) + vec3(1.7, 3.1, 5.3)) - 0.5;
	float obj_h2 = hash31(floor(v_obj_origin * 2.0) + vec3(9.2, 4.7, 2.1)) - 0.5;
	col *= 1.0 + vec3(obj_h1, obj_h2 * 0.5, -obj_h1) * color_jitter_strength * 2.0;

	float macro = value_noise(v_world_pos * world_variation_scale) - 0.5;
	col *= 1.0 + macro * world_variation_strength * 2.0;

	// Pincelada painterly discreta + granulação de tela
	vec3 bp = vec3(v_world_pos.x * brush_anisotropy.x, v_world_pos.y * brush_anisotropy.y, v_world_pos.z * brush_anisotropy.x) * brush_scale;
	float stroke = value_noise(bp) - 0.5;
	float grain = value_noise(v_world_pos * 13.0) - 0.5;
	col *= 1.0 + stroke * brush_strength * 2.0 + grain * canvas_grain_strength * 2.0;

	// Caneluras arquitetônicas opcionais (colunas élficas)
	if (fluting_strength > 0.001) {
		float ang = atan(v_local_pos.z, v_local_pos.x);
		float flute = sin(ang * fluting_count);
		float side_mask = 1.0 - abs(v_world_normal.y);
		col *= 1.0 + flute * fluting_strength * side_mask;
	}

	// Gradiente hemisférico céu/chão
	float hemi = clamp(v_world_normal.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 hemi_tint = mix(ground_tint, sky_tint, smoothstep(0.0, 1.0, hemi));
	col *= mix(vec3(1.0), hemi_tint, hemisphere_strength);

	// AO falso: altura local + cavidade suave + contato próximo ao chão (y=0)
	float hao = smoothstep(-0.15, height_ao_range, v_local_pos.y);
	col *= mix(1.0 - height_ao_strength, 1.0, hao);
	float cavity = 1.0 - clamp(abs(v_world_normal.y) * 0.35 + (1.0 - hemi) * 0.65, 0.0, 1.0);
	col *= mix(1.0 - cavity_ao_strength, 1.0, cavity);
	float contact = smoothstep(0.0, 0.55, max(v_world_pos.y, 0.0));
	col *= mix(1.0 - ground_contact_ao, 1.0, contact);

	col = adjust_saturation(col, saturation_boost);

	// Suaviza quinas duras por Fresnel leve
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.1);
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, mix(col, vec3(luma), 0.25) + vec3(0.05, 0.045, 0.04), fres * edge_soften_strength * 1.8);

	// Hit flash opcional
	col = mix(col, hit_flash_color, hit_flash * 0.75);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.84;
	METALLIC = 0.0;
	EMISSION = emission_color * emission_energy + hit_flash_color * hit_flash * 1.1 + dissolve_em;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float atten = ATTENUATION;

	// Wrap lighting suave: elimina o aspecto facetado de low-poly
	float wrapped = clamp((ndotl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);
	float lit = wrapped * mix(0.36, 1.0, atten);
	float band = smoothstep(0.5 - softness * 0.5, 0.5 + softness * 0.5, lit);
	band = mix(lit, band, 0.58);

	vec3 light_tint = mix(cool_shadow_tint, warm_light_tint, band);
	float intensity = mix(shadow_min_brightness, 1.0, band);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * light_tint * intensity * 0.92;

	// v14: Especular painterly em 2 lóbulos (sheen suave amplo + pincelada nítida em metais/armaduras/pedra)
	float cmax = max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b));
	float cmin = min(ALBEDO.r, min(ALBEDO.g, ALBEDO.b));
	float gold_or_steel = smoothstep(0.38, 0.82, cmax) * (1.0 - smoothstep(0.35, 0.75, cmax - cmin) * 0.45);
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndoth = max(dot(NORMAL, half_vec), 0.0);
	float broad_sheen = pow(ndoth, 6.5) * 0.24 * band * mix(0.45, 1.0, atten);
	float crisp_band = smoothstep(0.75, 0.90, ndoth) * 0.52 * band * atten;
	float spec_total = broad_sheen + crisp_band * (0.45 + 0.55 * gold_or_steel);
	vec3 spec_tint = mix(warm_light_tint, ALBEDO + vec3(0.28, 0.24, 0.18), metallic_sheen * gold_or_steel);
	DIFFUSE_LIGHT += LIGHT_COLOR * spec_tint * spec_total * max(specular_strength, 0.22) * (1.0 + metallic_sheen * gold_or_steel * 1.35);

	// Rim light dourado natural (fresnel x contraluz, sem halo duro)
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float back = clamp(dot(VIEW, -LIGHT), 0.0, 1.0);
	float back_mask = mix(1.0, smoothstep(0.0, 0.85, back), rim_back_bias);
	float lit_side = smoothstep(-0.30, 0.45, ndotl);
	vec3 rim_tint = mix(rim_shadow_color, rim_color, lit_side);
	float rim_visibility = mix(0.55, 1.0, atten);
	vec3 rim_base = mix(vec3(1.0), ALBEDO, rim_albedo_mix);
	DIFFUSE_LIGHT += rim_base * rim_tint * LIGHT_COLOR * fresnel * back_mask * rim_visibility * rim_strength;
}
