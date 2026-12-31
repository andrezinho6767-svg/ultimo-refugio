shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// ============================================================================
// Último Refúgio 3D — Arquitetura Élfica Distante (v5)
// Pedra painterly com fade atmosférico para a cor exata do horizonte do céu,
// gradiente de altura e opção de janelas/lanternas douradas quentes.
// Evita o aspecto de "blocos escuros" no fundo do Lobby e do Combate.
// ============================================================================

uniform vec3 base_color : source_color = vec3(0.56, 0.52, 0.58);
uniform vec3 spire_top_color : source_color = vec3(0.76, 0.68, 0.66);
uniform vec3 haze_color : source_color = vec3(0.66, 0.48, 0.46);
uniform float haze_amount : hint_range(0.0, 1.0) = 0.48;
uniform float height_gradient_range : hint_range(1.0, 40.0) = 12.0;
uniform bool enable_windows = true;
uniform vec3 window_color : source_color = vec3(1.0, 0.78, 0.36);
uniform float window_intensity : hint_range(0.0, 4.0) = 1.35;

varying vec3 v_world_pos;
varying float v_local_y;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_local_y = VERTEX.y;
}

void fragment() {
	float ht = clamp(v_world_pos.y / height_gradient_range, 0.0, 1.0);
	vec3 stone = mix(base_color, spire_top_color, smoothstep(0.0, 1.0, ht));

	// Brilho sutil de janelas estreitas élficas nas torres distantes
	vec3 win_em = vec3(0.0);
	if (enable_windows && v_world_pos.y > 1.8) {
		vec2 cell = floor(vec2((v_world_pos.x + v_world_pos.z) * 0.9, v_world_pos.y * 0.55));
		vec2 uv = fract(vec2((v_world_pos.x + v_world_pos.z) * 0.9, v_world_pos.y * 0.55));
		float rnd = hash21(cell);
		if (rnd > 0.74 && abs(uv.x - 0.5) < 0.14 && abs(uv.y - 0.5) < 0.28) {
			win_em = window_color * window_intensity * (1.0 - haze_amount * 0.55);
		}
	}

	// Fade atmosférico: mistura para haze_color sem sombra (mesma técnica do horizonte)
	ALBEDO = stone * (1.0 - haze_amount);
	EMISSION = haze_color * haze_amount + win_em;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float wrapped = clamp((ndotl + 0.5) / 1.5, 0.0, 1.0);
	vec3 tint = mix(vec3(0.45, 0.44, 0.64), vec3(1.0, 0.92, 0.80), wrapped);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tint * mix(0.55, 1.0, wrapped) * 0.85 * (1.0 - haze_amount);
}
