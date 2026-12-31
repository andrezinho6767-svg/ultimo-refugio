shader_type canvas_item;
// Festa visual do jackpot: anéis dourados e faíscas.

uniform float progresso = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float anel1 = 1.0 - smoothstep(0.0, 0.04, abs(r - progresso * 0.55));
	float anel2 = 1.0 - smoothstep(0.0, 0.03, abs(r - progresso * 0.32));
	float faisca = step(0.92, fract(sin(dot(floor(UV * 28.0), vec2(12.9, 78.2))) * 43758.5));
	faisca *= 1.0 - progresso;
	vec3 ouro = vec3(1.0, 0.86, 0.38);
	vec3 branco = vec3(1.0, 0.96, 0.82);
	COLOR = vec4(mix(ouro, branco, anel2), (anel1 + anel2 * 0.7 + faisca * 0.8) * (1.0 - progresso * 0.65));
}
