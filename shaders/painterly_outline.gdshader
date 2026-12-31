shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

// ============================================================================
// Último Refúgio 3D — Outline suave estilizado (next_pass, inverted hull) (v2)
// Contorno marrom-ameixa quente (nunca preto chapado), levemente mais quente
// do lado iluminado, com espessura estável e atenuação por distância.
// ============================================================================

uniform vec4 outline_color : source_color = vec4(0.20, 0.13, 0.11, 1.0);
uniform vec4 outline_warm_color : source_color = vec4(0.30, 0.18, 0.10, 1.0);
uniform float outline_width : hint_range(0.001, 0.06) = 0.016;
uniform float distance_fade_start : hint_range(4.0, 40.0) = 18.0;
uniform float distance_fade_end : hint_range(10.0, 80.0) = 40.0;

varying float v_dist_fade;
varying float v_warm;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float cam_dist = length(CAMERA_POSITION_WORLD - world_pos);
	v_dist_fade = 1.0 - smoothstep(distance_fade_start, distance_fade_end, cam_dist);
	// Espessura cresce com a distância para manter leitura parecida na tela
	float scaled_width = outline_width * mix(1.0, 0.48, smoothstep(8.0, 26.0, cam_dist)) * v_dist_fade;
	VERTEX += NORMAL * scaled_width;
	// Topo/lados altos recebem contorno um pouco mais quente
	v_warm = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
}

void fragment() {
	if (v_dist_fade <= 0.01) {
		discard;
	}
	ALBEDO = mix(outline_color.rgb, outline_warm_color.rgb, v_warm * 0.6);
}
