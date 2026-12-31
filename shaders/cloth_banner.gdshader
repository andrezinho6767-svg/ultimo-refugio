shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;

// ============================================================================
// Último Refúgio 3D — Estandartes da Cidadela Élfica com Vento (v6)
// Tecido painterly com borda dourada, emblema sutil e ondulação suave pelo vento.
// ============================================================================

uniform vec3 banner_color : source_color = vec3(0.18, 0.28, 0.54);
uniform vec3 trim_color : source_color = vec3(0.88, 0.72, 0.34);
uniform float wind_strength : hint_range(0.0, 0.3) = 0.07;
uniform float wind_speed : hint_range(0.2, 6.0) = 2.4;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	// Topo do estandarte (UV.y = 0) fica preso; ponta inferior (UV.y = 1) balança
	float hang = smoothstep(0.05, 1.0, UV.y);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave = sin(TIME * wind_speed + UV.y * 5.0 + wp.x * 0.8 + wp.z * 0.6);
	VERTEX.z += wave * wind_strength * hang;
	VERTEX.x += cos(TIME * wind_speed * 0.7 + UV.y * 3.0) * wind_strength * 0.35 * hang;
}

void fragment() {
	// Ponta em V na parte inferior do estandarte
	float v_cut = 0.84 + 0.16 * (1.0 - abs(v_uv.x - 0.5) * 2.0);
	if (v_uv.y > v_cut) {
		discard;
	}
	vec3 col = banner_color;
	// Bordas laterais e faixa inferior douradas
	float side_trim = step(0.41, abs(v_uv.x - 0.5)) * (1.0 - step(0.47, abs(v_uv.x - 0.5)));
	float bot_trim = step(v_cut - 0.06, v_uv.y);
	// Losango dourado central (emblema élfico simples)
	float diamond = abs(v_uv.x - 0.5) * 2.6 + abs(v_uv.y - 0.36) * 2.1;
	float emblem = (1.0 - smoothstep(0.22, 0.25, diamond)) * smoothstep(0.11, 0.14, diamond);
	float gold = clamp(side_trim + bot_trim + emblem, 0.0, 1.0);
	col = mix(col, trim_color, gold);
	// Leve escurecimento para baixo
	col *= mix(1.06, 0.86, v_uv.y);
	ALBEDO = col;
	ROUGHNESS = 0.82;
	METALLIC = 0.0;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float wrapped = clamp((ndotl + 0.5) / 1.5, 0.0, 1.0);
	vec3 tint = mix(vec3(0.40, 0.44, 0.66), vec3(1.02, 0.96, 0.86), wrapped);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tint * mix(0.48, 1.0, wrapped) * 0.92;
}
