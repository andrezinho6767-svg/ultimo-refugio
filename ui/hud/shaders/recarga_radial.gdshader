shader_type canvas_item;
// Varredura radial de recarga (cooldown) para slots de habilidade.
// progresso: 1 = acabou de usar (slot todo coberto), 0 = pronto.
// Aplique num ColorRect do tamanho do slot, acima do ícone.

uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor_sombra : source_color = vec4(0.02, 0.012, 0.01, 0.74);
uniform vec4 cor_borda : source_color = vec4(1.0, 0.72, 0.32, 0.95);
uniform float largura_borda = 0.018;
uniform float brilho_pronto : hint_range(0.0, 1.0) = 0.0;
uniform bool circular = false;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float ang = atan(p.x, -p.y);            // 0 no topo, cresce no sentido horário
	float a = ang / TAU;                    // 0..1, começa no topo
	if (a < 0.0) {
		a += 1.0;
	}
	// fração já recuperada: a parte coberta fica onde ainda falta
	float recuperado = 1.0 - progresso;
	float dentro = 1.0;
	if (circular) {
		dentro = 1.0 - smoothstep(0.49, 0.5, length(p));
	}
	vec4 c = vec4(0.0);
	if (progresso > 0.001) {
		if (a >= recuperado) {
			c = cor_sombra;
		}
		float d = abs(a - recuperado);
		d = min(d, 1.0 - d);
		float linha = 1.0 - smoothstep(largura_borda * 0.5, largura_borda, d);
		// só desenha a linha enquanto há recarga
		c = mix(c, cor_borda, linha * step(0.001, progresso) * step(progresso, 0.999));
	}
	// clarão quando fica pronto
	if (brilho_pronto > 0.001) {
		float anel = smoothstep(0.30, 0.5, length(p));
		c = mix(c, vec4(cor_borda.rgb, 0.55 * anel), brilho_pronto);
	}
	c.a *= dentro;
	COLOR = c;
}
