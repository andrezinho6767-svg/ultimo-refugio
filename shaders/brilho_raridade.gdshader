shader_type canvas_item;
// Brilho de raridade na borda do slot. Só visual.

uniform vec4 cor : source_color = vec4(0.72, 0.78, 0.86, 1.0);
uniform float intensidade = 0.72;

void fragment() {
	vec2 p = UV;
	float borda = min(min(p.x, p.y), min(1.0 - p.x, 1.0 - p.y));
	float aro = 1.0 - smoothstep(0.0, 0.10, borda);
	float pulso = 0.62 + 0.38 * sin(TIME * 2.6);
	float canto = smoothstep(0.18, 0.0, length(p - vec2(0.5)));
	COLOR = vec4(cor.rgb, aro * intensidade * pulso + canto * 0.08 * cor.a);
}
