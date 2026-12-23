shader_type spatial;
// parede d'água que sobe atrás de quem passa rasante: grossa embaixo, rasgada em gotas em cima
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D gota : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
void fragment() {
	float y = UV.y;                  // 0 na água, 1 na ponta
	float age = COLOR.g;
	float m = UV.x;                  // metros ao longo do rastro
	// jatos: colunas de altura diferente
	float jet = texture(grain, vec2(m * 0.075, 0.1)).r * 0.65 + texture(grain, vec2(m * 0.27, 0.6)).r * 0.35;
	float top = smoothstep(0.10, 0.62, jet);
	float n = texture(grain, vec2(m * 0.13, y * 0.16 - age * 0.30)).r * 0.55 + texture(grain, vec2(m * 0.36, y * 0.42 - age * 0.8)).r * 0.45;
	float body = 1.0 - smoothstep(top * 0.55, top * 1.05 + 0.04, y + (n - 0.5) * 0.55);
	float thin = smoothstep(0.18 + age * 0.40, 0.50 + age * 0.40, n + (1.0 - y) * 0.30);
	float drops = texture(gota, vec2(m * 0.16, y * 1.6 - age * 0.8)).a * smoothstep(0.35, 0.7, y) * (1.0 - age);
	float a = max(body * thin, drops * 0.55 * top);
	ALBEDO = tint * (0.80 + 0.30 * n + 0.10 * y);
	a *= (1.0 - smoothstep(0.62, 1.0, y)) * smoothstep(0.0, 0.07, y);
	ALPHA = clamp(a * COLOR.a * 1.25, 0.0, 0.95);
}
