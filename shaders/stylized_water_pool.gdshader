shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec3 deep_color : source_color = vec3(0.06, 0.11, 0.26);
uniform vec3 mid_color : source_color = vec3(0.18, 0.30, 0.56);
uniform vec3 sky_reflect_color : source_color = vec3(0.96, 0.74, 0.62);
uniform vec3 shore_tint : source_color = vec3(0.18, 0.26, 0.18);
uniform float opacity : hint_range(0.0, 1.0) = 0.84;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float ang = atan(uv.y, uv.x);
	float edge_warp = (noise2d(vec2(cos(ang) * 2.2 + 3.0, sin(ang) * 2.2 + 5.0)) - 0.5) * 0.34;
	float dist = length(uv) + edge_warp;
	float mask = 1.0 - smoothstep(0.56, 0.94, dist);
	if (mask < 0.01) {
		discard;
	}
	float center_t = clamp(1.0 - dist, 0.0, 1.0);
	float warp = noise2d(vec2(uv.x * 2.6, uv.y * 5.2) + vec2(TIME * 0.22, -TIME * 0.14));
	float ripple_ring = sin(dist * 18.0 - TIME * 1.8 + warp * 2.4) * 0.5 + 0.5;
	float streak = sin(uv.y * 16.0 + warp * 4.5 + TIME * 1.35) * 0.5 + 0.5;
	float sparkle = noise2d(uv * 11.5 + vec2(TIME * 0.45, -TIME * 0.32));
	float glint = (smoothstep(0.72, 0.96, streak) * 0.65 + smoothstep(0.78, 0.95, sparkle) * 0.55) * smoothstep(0.30, 0.82, warp);
	// Gradiente azul profundo -> reflexo crepuscular dourado + margem úmida escura orgânica
	float wet_rim = smoothstep(0.42, 0.72, dist) * (1.0 - smoothstep(0.76, 0.95, dist));
	vec3 col = mix(shore_tint, deep_color, smoothstep(0.0, 0.32, center_t));
	col = mix(col, vec3(0.06, 0.09, 0.08), wet_rim * 0.82);
	col = mix(col, mid_color, smoothstep(0.18, 0.76, center_t) * 0.68);
	col += vec3(0.08, 0.12, 0.18) * ripple_ring * center_t * 0.32;
	float rift_band = smoothstep(-0.3, 0.6, uv.x * 0.5 - uv.y * 0.5) * smoothstep(0.15, 0.72, center_t);
	col = mix(col, sky_reflect_color, rift_band * 0.46 + glint * 0.48 * center_t);
	ALBEDO = col;
	ALPHA = mask * opacity;
}
