shader_type canvas_item;
// Orbe de vida/mana: líquido com ondas, brilho interno e sombra de vidro.
// Use num ColorRect quadrado. preenchimento: 0..1.

uniform float preenchimento : hint_range(0.0, 1.0) = 1.0;
uniform vec4 cor_liquido : source_color = vec4(0.62, 0.07, 0.06, 1.0);
uniform vec4 cor_liquido_clara : source_color = vec4(0.95, 0.28, 0.16, 1.0);
uniform vec4 cor_vazio : source_color = vec4(0.06, 0.035, 0.03, 1.0);
uniform float velocidade = 1.4;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p) * 2.0;
	if (d > 1.0) {
		COLOR = vec4(0.0);
	} else {
		float onda = sin(UV.x * 14.0 + TIME * velocidade) * 0.018 + sin(UV.x * 23.0 - TIME * velocidade * 0.7) * 0.01;
		float nivel = 1.0 - preenchimento + onda * step(0.01, preenchimento) * step(preenchimento, 0.99);
		float liquido = smoothstep(nivel - 0.006, nivel + 0.006, UV.y);
		// profundidade: mais escuro embaixo, claro perto da superfície
		float prof = clamp((UV.y - nivel) / max(preenchimento, 0.05), 0.0, 1.0);
		vec3 liq = mix(cor_liquido_clara.rgb, cor_liquido.rgb, smoothstep(0.0, 0.55, prof));
		// linha clara na superfície
		float sup = 1.0 - smoothstep(0.0, 0.025, abs(UV.y - nivel));
		liq = mix(liq, cor_liquido_clara.rgb * 1.25, sup * 0.7 * step(0.01, preenchimento));
		vec3 c = mix(cor_vazio.rgb, liq, liquido);
		// sombreamento esférico
		float esfera = sqrt(max(0.0, 1.0 - d * d));
		c *= 0.55 + 0.45 * esfera;
		// reflexo de vidro no alto à esquerda
		vec2 g = UV - vec2(0.34, 0.28);
		float refl = pow(clamp(1.0 - length(g * vec2(1.0, 1.6)) * 3.2, 0.0, 1.0), 1.5);
		c += vec3(1.0, 0.92, 0.8) * refl * 0.35;
		// borda escura interna
		c *= 1.0 - smoothstep(0.86, 1.0, d) * 0.6;
		float alpha = 1.0 - smoothstep(0.97, 1.0, d);
		COLOR = vec4(c, alpha);
	}
}
