shader_type canvas_item;
// Varredura dourada quando o ranking sobe de faixa.

uniform float progresso = 0.0;

void fragment() {
	float faixa = abs(UV.x - progresso);
	float luz = 1.0 - smoothstep(0.0, 0.12, faixa);
	float borda = 1.0 - smoothstep(0.0, 0.08, min(UV.y, 1.0 - UV.y));
	vec3 ouro = vec3(1.0, 0.88, 0.42);
	COLOR = vec4(ouro, luz * 0.55 + borda * 0.18 * (1.0 - abs(progresso - 0.5)));
}
