shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;

// ============================================================================
// Último Refúgio 3D — Folhagem de Outono Rica e Orgânica (v6)
// - Padrão de manchas de folhas (leaf dapple) em 3D que quebra o aspecto liso
//   de esfera/bloco mesmo em malhas simples, + suporte a cartas de folhas alpha
// - Vento multi-frequência (tronco + galho + tremulação de folhas)
// - AO interno de copa + translucidez quente voltada para a Fenda Dourada
// ============================================================================

group_uniforms Albedo_And_Alpha;
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_albedo_texture = false;
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor_threshold : hint_range(0.05, 0.95) = 0.42;

group_uniforms Autumn_Palette;
uniform float autumn_mix : hint_range(0.0, 1.0) = 0.96;
uniform bool convert_green_only = true;
uniform vec3 color_autumn_gold : source_color = vec3(0.94, 0.72, 0.24);
uniform vec3 color_autumn_amber : source_color = vec3(0.85, 0.48, 0.16);
uniform vec3 color_autumn_crimson : source_color = vec3(0.64, 0.19, 0.16);
uniform vec3 color_autumn_rust : source_color = vec3(0.46, 0.24, 0.14);
uniform float world_variation_scale : hint_range(0.05, 2.0) = 0.28;
uniform float cluster_variation : hint_range(0.0, 0.5) = 0.24;
uniform float painterly_stroke_strength : hint_range(0.0, 0.35) = 0.13;
uniform float canopy_ao_strength : hint_range(0.0, 0.7) = 0.36;

group_uniforms Wind;
uniform float wind_strength : hint_range(0.0, 0.6) = 0.13;
uniform float wind_speed : hint_range(0.2, 6.0) = 1.55;
uniform float leaf_flutter_strength : hint_range(0.0, 0.2) = 0.048;
uniform vec2 wind_direction = vec2(0.82, 0.57);

group_uniforms Lighting_And_Translucency;
uniform vec3 warm_light_tint : source_color = vec3(1.02, 0.94, 0.80);
uniform vec3 cool_shadow_tint : source_color = vec3(0.35, 0.38, 0.58);
uniform vec3 translucency_color : source_color = vec3(1.0, 0.70, 0.26);
uniform float translucency_strength : hint_range(0.0, 1.5) = 0.58;
uniform vec3 rim_color : source_color = vec3(1.0, 0.82, 0.46);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.45;
uniform float rim_power : hint_range(1.0, 8.0) = 2.8;

varying vec3 v_world_pos;
varying vec3 v_obj_origin;
varying float v_height_factor;
varying float v_radial_ao;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3d(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

void vertex() {
	vec3 obj_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 wdir = normalize(wind_direction);
	float inst_phase = hash31(floor(obj_origin * 0.8)) * 6.28318;

	float h = clamp((VERTEX.y + 0.6) * 0.45, 0.0, 1.6);
	v_height_factor = clamp((VERTEX.y + 0.6) * 0.45, 0.0, 1.0);
	v_radial_ao = clamp(length(VERTEX) * 0.85, 0.0, 1.0);

	float trunk_phase = TIME * (wind_speed * 0.65) + dot(obj_origin.xz, wdir) * 0.25 + inst_phase;
	float trunk_sway = sin(trunk_phase) * wind_strength * 0.75 * h;
	float branch_phase = TIME * (wind_speed * 1.45) + wp.x * 0.9 + wp.z * 0.7 + inst_phase * 1.3;
	float branch_sway = sin(branch_phase) * wind_strength * 0.35 * h;
	float flutter_phase = TIME * (wind_speed * 3.1) + wp.x * 2.5 + wp.y * 2.1 + wp.z * 2.3;
	float flutter = cos(flutter_phase) * leaf_flutter_strength * min(h, 1.0);

	VERTEX.x += wdir.x * (trunk_sway + branch_sway) + flutter;
	VERTEX.z += wdir.y * (trunk_sway + branch_sway) + flutter * 0.7;
	VERTEX.y += sin(flutter_phase * 0.75) * leaf_flutter_strength * 0.35 * min(h, 1.0);

	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_obj_origin = obj_origin;
}

void fragment() {
	vec4 tex = albedo_color;
	if (use_albedo_texture) {
		tex *= texture(albedo_texture, UV);
	}
	if (use_alpha_scissor) {
		ALPHA = tex.a;
		ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
	}

	vec3 col = tex.rgb;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));

	// Variação por árvore + cacho + dapple de folhas individuais
	float tree_seed = hash31(floor(v_obj_origin * 0.5));
	float patch_n = noise3d(v_world_pos * world_variation_scale);
	float cluster_n = noise3d(v_world_pos * 1.7 + vec3(tree_seed * 11.0));
	float leaf_dapple = noise3d(v_world_pos * 5.6) * 0.65 + noise3d(v_world_pos * 11.5) * 0.35;

	float autumn_t = clamp(
		patch_n * 0.48 +
		cluster_n * cluster_variation +
		(tree_seed - 0.5) * 0.28 +
		v_height_factor * 0.18 +
		(leaf_dapple - 0.5) * 0.16,
		0.0, 1.0
	);

	vec3 autumn_col = mix(color_autumn_rust, color_autumn_crimson, smoothstep(0.08, 0.34, autumn_t));
	autumn_col = mix(autumn_col, color_autumn_amber, smoothstep(0.34, 0.62, autumn_t));
	autumn_col = mix(autumn_col, color_autumn_gold, smoothstep(0.62, 0.90, autumn_t));

	autumn_col *= mix(0.72, 1.18, clamp(luma * 1.35, 0.0, 1.0));
	autumn_col *= 1.0 + (leaf_dapple - 0.5) * painterly_stroke_strength * 2.6;

	float mask = autumn_mix;
	if (convert_green_only) {
		float greenness = clamp((col.g - max(col.r, col.b)) * 3.8 + 0.15, 0.0, 1.0);
		float is_neutral = 1.0 - smoothstep(0.05, 0.18, abs(col.r - col.g) + abs(col.g - col.b));
		mask *= max(greenness, is_neutral);
	}
	col = mix(col, autumn_col, mask);

	// AO interno de copa (base/interior mais escuros, folhas externas mais vivas)
	float inner_ao = mix(0.52, 1.0, v_radial_ao) * mix(0.62, 1.0, v_height_factor);
	col *= mix(1.0 - canopy_ao_strength, 1.0, inner_ao);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.88;
	METALLIC = 0.0;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float wrapped = clamp((ndotl + 0.52) / 1.52, 0.0, 1.0) * mix(0.42, 1.0, ATTENUATION);
	float band = smoothstep(0.18, 0.84, wrapped);

	vec3 tint = mix(cool_shadow_tint, warm_light_tint, band);
	float intensity = mix(0.46, 1.0, band);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tint * intensity * 0.90;

	float back_light = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 2.4);
	float thin = mix(0.35, 1.0, v_height_factor);
	DIFFUSE_LIGHT += ALBEDO * translucency_color * LIGHT_COLOR * back_light * translucency_strength * thin * 0.85;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	DIFFUSE_LIGHT += rim_color * LIGHT_COLOR * fresnel * rim_strength * (0.35 + 0.65 * band);
}
