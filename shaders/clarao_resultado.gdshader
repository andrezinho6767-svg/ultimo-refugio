shader_type canvas_item;
// Clarão de sucesso ou falha da forja e do refino.

uniform vec4 cor : source_color = vec4(1.0, 0.86, 0.38, 1.0);
uniform float progresso = 0.0;
uniform float sucesso = 1.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float anel = abs(r - progresso * 0.72);
	float onda = 1.0 - smoothstep(0.0, 0.08, anel);
	float nucleo = (1.0 - smoothstep(0.0, 0.28, r)) * (1.0 - progresso);
	float falha = sucesso < 0.5 ? (0.35 + 0.25 * sin(TIME * 28.0)) : 1.0;
	float a = (onda * 0.85 + nucleo * 0.55) * (1.0 - progresso) * falha;
	COLOR = vec4(cor.rgb, a);
}
