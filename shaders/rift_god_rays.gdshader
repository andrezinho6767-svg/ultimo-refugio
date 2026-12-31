shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// ============================================================================
// Último Refúgio 3D — Raios de luz suaves da Fenda Dourada (v5)
// Custo mínimo (planos translúcidos aditivos ao fundo), desligados no LOW.
// ============================================================================

uniform vec3 ray_color : source_color = vec3(1.0, 0.78, 0.40);
uniform float ray_intensity : hint_range(0.0, 1.0) = 0.14;
uniform float shimmer_speed : hint_range(0.0, 4.0) = 0.55;

void fragment() {
	// Feixe suave: mais forte no centro horizontal, some nas bordas e nas pontas
	float x_fade = 1.0 - smoothstep(0.0, 0.5, abs(UV.x - 0.5));
	x_fade = pow(x_fade, 2.2);
	float y_fade = smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.45, 1.0, UV.y));
	float bands = 0.75 + 0.25 * sin(UV.x * 18.0 + TIME * shimmer_speed);
	float alpha = x_fade * y_fade * bands * ray_intensity;
	ALBEDO = ray_color * alpha;
	ALPHA = alpha;
}
