shader_type canvas_item;
// Cintilação do grau da gema. Grau maior brilha mais.

uniform vec4 cor : source_color = vec4(0.45, 0.82, 1.0, 1.0);
uniform float grau = 1.0;

void fragment() {
	vec2 p = UV;
	float faixa = abs(p.x + p.y - 1.0 - 0.25 * sin(TIME * 2.2 + grau));
	float risco = 1.0 - smoothstep(0.0, 0.08 + grau * 0.02, faixa);
	float borda = min(min(p.x, p.y), min(1.0 - p.x, 1.0 - p.y));
	float aro = 1.0 - smoothstep(0.0, 0.12, borda);
	float forca = 0.28 + grau * 0.18;
	COLOR = vec4(cor.rgb, (risco * 0.55 + aro) * forca);
}
