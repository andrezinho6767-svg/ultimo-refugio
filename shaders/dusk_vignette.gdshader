shader_type canvas_item;

// ============================================================================
// Último Refúgio 3D — Vinheta sutil de crepúsculo (v5)
// Enquadra a cena sem escurecer o HUD. Desligada na qualidade LOW.
// ============================================================================

uniform vec4 vignette_color : source_color = vec4(0.09, 0.07, 0.16, 1.0);
uniform float vignette_strength : hint_range(0.0, 0.6) = 0.18;
uniform float vignette_softness : hint_range(0.2, 1.5) = 0.75;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * vec2(1.15, 1.0);
	float dist = length(centered);
	float vig = smoothstep(0.42, 0.42 + vignette_softness, dist) * vignette_strength;
	COLOR = vec4(vignette_color.rgb, vig);
}
