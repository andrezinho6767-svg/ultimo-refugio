shader_type canvas_item;

uniform vec4 cor_fundo : source_color = vec4(0.055, 0.047, 0.052, 0.98);
uniform vec4 cor_brasa : source_color = vec4(0.32, 0.115, 0.045, 1.0);
uniform vec4 cor_magia : source_color = vec4(0.12, 0.075, 0.19, 1.0);
uniform bool usar_textura = false;
uniform sampler2D textura_arte : source_color, filter_linear_mipmap;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV - vec2(0.5, 0.5);
	float n = ruido(UV * vec2(38.0, 22.0)) * 0.55
		+ ruido(UV * vec2(150.0, 85.0)) * 0.25
		+ ruido(UV * vec2(7.0, 4.0)) * 0.20;
	float quente = exp(-dot(p * vec2(2.5, 2.0), p * vec2(2.5, 2.0)) * 1.6);
	float magia = exp(-length((UV - vec2(0.82, 0.18)) * vec2(2.0, 1.5)) * 2.0);
	vec3 c = cor_fundo.rgb;
	c += cor_brasa.rgb * quente * (0.72 + 0.08 * sin(TIME * 1.3));
	c += cor_magia.rgb * magia * 0.55;
	c *= 0.76 + 0.38 * n;
	if (usar_textura) {
		vec4 arte = texture(textura_arte, UV);
		c = mix(c, arte.rgb, arte.a);
	}
	float vinheta = 1.0 - smoothstep(0.25, 0.75, length(p * vec2(1.05, 1.15)));
	COLOR = vec4(c * mix(0.45, 1.0, vinheta), cor_fundo.a);
}
