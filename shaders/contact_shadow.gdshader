shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// ============================================================================
// Último Refúgio 3D — Sombra de contato suave sob personagens (v5)
// Ancora visualmente herói e inimigos no chão mesmo no modo Compatibility/LOW.
// ============================================================================

uniform vec4 shadow_color : source_color = vec4(0.10, 0.09, 0.18, 0.46);

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float a = (1.0 - smoothstep(0.15, 1.0, d));
	a = a * a * shadow_color.a;
	if (a < 0.01) {
		discard;
	}
	ALBEDO = shadow_color.rgb;
	ALPHA = a;
}
