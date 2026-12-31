shader_type canvas_item;

uniform vec4 cor_raridade : source_color = vec4(0.64, 0.32, 0.90, 1.0);
uniform vec4 cor_bronze : source_color = vec4(0.65, 0.45, 0.23, 1.0);
uniform float brilho = 0.0;
uniform bool usar_textura = false;
uniform sampler2D textura_arte : source_color, filter_linear_mipmap;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);

	if (usar_textura) {
		COLOR = texture(textura_arte, UV);
	} else {
		float pulso = 0.5 + 0.5 * sin(TIME * 1.8);
		float dentro = 1.0 - smoothstep(0.755, 0.768, r);
		float luz = exp(-dot(p - vec2(0.0, 0.1), p - vec2(0.0, 0.1)) * 3.4);
		vec3 interior = vec3(0.035, 0.030, 0.043) + cor_raridade.rgb * luz * (0.32 + 0.18 * brilho);
		interior += vec3(0.12, 0.045, 0.015) * smoothstep(0.2, 0.75, r) * (0.5 + 0.5 * p.y);

		float metal = 0.55 + 0.45 * cos(a * 2.0 + 1.1);
		float aro = smoothstep(0.755, 0.768, r) * (1.0 - smoothstep(0.835, 0.848, r));
		vec3 bronze = cor_bronze.rgb * (0.45 + 0.85 * metal);
		bronze += vec3(0.22, 0.16, 0.08) * exp(-(((r - 0.775) * 110.0) * ((r - 0.775) * 110.0)));

		float gema = exp(-(((r - 0.745) * 95.0) * ((r - 0.745) * 95.0)));
		float grosso = exp(-abs(r - 0.77) * 18.0);
		float externo = exp(-(((r - 0.855) * 150.0) * ((r - 0.855) * 150.0)));

		// Quatro rebites nas diagonais.
		float setor = abs(fract((a / 6.2831853) * 4.0 + 0.125) - 0.5);
		float rebite = exp(-(((setor * 22.0) * (setor * 22.0)) + (((r - 0.802) * 48.0) * ((r - 0.802) * 48.0))));

		vec3 c = interior * dentro;
		c = mix(c, bronze, aro);
		c += cor_raridade.rgb * (gema * (0.85 + 0.25 * pulso) + rebite * 0.9);
		c += cor_bronze.rgb * externo * 0.7;

		float glow = exp(-max(r - 0.84, 0.0) * 13.0) * (1.0 - smoothstep(0.84, 1.0, r));
		float alpha = max(dentro, aro);
		alpha = max(alpha, clamp(glow * (0.30 + 0.12 * pulso + 0.35 * brilho), 0.0, 1.0));
		alpha = max(alpha, externo * 0.8);
		if (r > 0.848) {
			c = mix(cor_raridade.rgb, cor_bronze.rgb, 0.35);
		}
		COLOR = vec4(c, clamp(alpha, 0.0, 1.0));
	}
}
