shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// ============================================================================
// Último Refúgio 3D — Feixes Volumétricos Suaves (v19)
// Falloff gaussiano nas 4 bordas + atenuação por ângulo de visão (zero retângulo duro!)
// ============================================================================

uniform vec3 shaft_color : source_color = vec3(1.0, 0.80, 0.44);
uniform float shaft_opacity : hint_range(0.0, 0.6) = 0.14;
uniform float shimmer_speed : hint_range(0.0, 2.0) = 0.35;

void fragment() {
	// Queda gaussiana suave nas laterais (UV.x) e no topo/base (UV.y)
	float side = pow(clamp(sin(UV.x * 3.14159265), 0.0, 1.0), 3.2);
	float vert = smoothstep(0.0, 0.30, UV.y) * smoothstep(1.0, 0.18, UV.y);
	// Brilho sutil de poeira crepuscular descendo no feixe
	float dust = 0.82 + 0.18 * sin(UV.y * 12.0 - TIME * shimmer_speed + UV.x * 5.0);
	// Atenua em ângulos rasantes para nunca parecer um plano 2D
	float facing = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.85);
	float alpha = side * vert * dust * facing * shaft_opacity;
	ALBEDO = shaft_color * alpha;
	ALPHA = alpha;
}
