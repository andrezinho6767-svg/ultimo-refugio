shader_type canvas_item;
// Raios da abertura da caixa da loteria.

uniform vec4 cor : source_color = vec4(1.0, 0.84, 0.42, 1.0);
uniform float progresso = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float ang = atan(p.y, p.x);
	float raios = pow(abs(sin(ang * 8.0 + TIME * 2.0)), 8.0);
	float r = length(p);
	float alcance = smoothstep(0.55, 0.05, r) * smoothstep(0.0, 0.18, progresso);
	float a = raios * alcance * (1.0 - progresso) * 0.9;
	COLOR = vec4(cor.rgb, a);
}
