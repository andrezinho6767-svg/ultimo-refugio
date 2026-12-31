shader_type canvas_item;
// Vinheta vermelha pulsante quando a vida está baixa.

uniform float intensidade : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor : source_color = vec4(0.55, 0.04, 0.03, 1.0);
uniform float velocidade_pulso = 3.2;
uniform float inicio = 0.45;
uniform float aspecto = 1.777;

void fragment() {
	vec2 p = UV - vec2(0.5);
	p.x *= aspecto;
	float d = length(p) / length(vec2(0.5 * aspecto, 0.5));
	float v = smoothstep(inicio, 1.05, d);
	float pulso = 0.72 + 0.28 * sin(TIME * velocidade_pulso);
	float a = v * intensidade * pulso;
	COLOR = vec4(cor.rgb, a * cor.a);
}
