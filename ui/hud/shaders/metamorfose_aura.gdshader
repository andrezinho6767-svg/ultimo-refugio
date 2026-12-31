shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 aura_color : source_color = vec4(1.0, 0.62, 0.22, 0.85);
uniform float pulse = 1.0;
uniform float intensity = 1.0;

void fragment() {
	float fresnel = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float wave = 0.55 + 0.45 * sin(TIME * 4.2 * pulse + UV.y * 12.0);
	float rim = smoothstep(0.05, 0.95, fresnel) * wave;
	ALBEDO = aura_color.rgb * intensity;
	ALPHA = aura_color.a * rim * intensity;
	EMISSION = aura_color.rgb * rim * 2.4 * intensity;
}
