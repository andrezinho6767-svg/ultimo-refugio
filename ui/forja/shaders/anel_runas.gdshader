shader_type canvas_item;

uniform vec4 cor_runas : source_color = vec4(0.85, 0.48, 0.20, 1.0);
uniform vec4 cor_magia : source_color = vec4(0.51, 0.32, 0.78, 1.0);
uniform float velocidade = 0.09;
uniform float intensidade = 1.0;
uniform bool usar_textura = false;
uniform sampler2D textura_arte : source_color, filter_linear_mipmap;



float segmento(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float linha(float d, float r, float w) {
	return 1.0 - smoothstep(w, w + 0.006, abs(d - r));
}

float hash(float n) {
	return fract(sin(n * 91.345 + 17.13) * 47453.21);
}

vec2 girar(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 q = girar(p, TIME * velocidade);

	if (usar_textura) {
		vec4 arte = texture(textura_arte, q * 0.5 + 0.5);
		COLOR = vec4(arte.rgb, arte.a * min(intensidade, 1.0));
	} else {
		float ang = atan(q.y, q.x);
		if (ang < 0.0) { ang += TAU; }
		float setores = 24.0;
		float t = ang / TAU * setores;
		float idx = floor(t);
		vec2 g = vec2((fract(t) - 0.5) * 2.0, (r - 0.845) / 0.065);

		float h1 = hash(idx);
		float h2 = hash(idx + 31.0);
		float d = segmento(g, vec2(0.0, -0.75), vec2(0.0, 0.75));
		if (h1 < 0.5) {
			d = min(d, segmento(g, vec2(0.0, 0.65), vec2(0.48, 0.05)));
		} else {
			d = min(d, segmento(g, vec2(-0.45, 0.55), vec2(0.45, -0.15)));
		}
		if (h2 < 0.5) {
			d = min(d, segmento(g, vec2(0.0, -0.1), vec2(-0.48, -0.65)));
		} else {
			d = min(d, segmento(g, vec2(0.0, 0.1), vec2(0.45, -0.65)));
		}
		float runa = (1.0 - smoothstep(0.075, 0.15, d)) * step(0.775, r) * (1.0 - step(0.915, r));

		float circulos = linha(r, 0.945, 0.004) * 0.85
			+ linha(r, 0.927, 0.002) * 0.35
			+ linha(r, 0.755, 0.0035) * 0.8;

		vec2 inv = girar(p, -TIME * velocidade * 0.7);
		float ai = atan(inv.y, inv.x);
		float arcos = smoothstep(-0.15, 0.05, sin(ai * 4.0));
		float interno = linha(r, 0.985, 0.003) * arcos * 0.65;

		float marcas = 0.0;
		float tick = abs(fract(ai / TAU * 72.0) - 0.5);
		marcas = (1.0 - smoothstep(0.08, 0.16, tick)) * step(0.955, r) * (1.0 - step(0.968, r));

		float halo = exp(-abs(r - 0.85) * 16.0) * 0.18;
		float pulso = 0.88 + 0.12 * sin(TIME * 1.7 + ang * 2.0);
		float a = clamp((circulos + runa + marcas * 0.5 + halo) * pulso, 0.0, 1.0);
		vec3 c = mix(cor_runas.rgb, cor_magia.rgb, clamp(interno, 0.0, 1.0) * 0.8 + 0.15 * (0.5 + 0.5 * sin(ang)));
		a = max(a, interno);
		COLOR = vec4(c * (1.0 + 0.25 * runa), a * intensidade * (1.0 - smoothstep(0.99, 1.0, r)));
	}
}
