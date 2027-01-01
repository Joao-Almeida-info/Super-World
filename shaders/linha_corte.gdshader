shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// O fio do corte, só em cima da pedra: corre de um lado ao outro, segura, e sobra um risco fino até a bainha fechar.
uniform float golpe = -1.0;
uniform float clique = -1.0;
varying float viu;
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = distance(CAMERA_POSITION_WORLD, m);
	vec3 cima = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float forte = golpe < 0.0 ? 0.0 : 0.16 + 0.84 * exp(-max(golpe - 0.25, 0.0) * 2.2);
	if (clique > 0.0) forte = 1.3 * exp(-clique * 1.6);
	viu = forte;
	m += cima * UV.y * z * 0.0075 * (0.35 + 0.65 * forte);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
void fragment() {
	float y = abs(UV.y);
	float corre = clique > 0.0 ? 1.0 : smoothstep(UV.x - 0.06, UV.x, golpe * 6.5);
	float g = smoothstep(0.22, 0.0, y) * 1.8 + exp(-y * 4.5) * 0.55;
	vec3 cor = clique > 0.0 ? vec3(1.0, 0.62, 0.24) : vec3(0.72, 0.86, 1.0);
	ALBEDO = mix(cor, vec3(1.0), smoothstep(0.3, 0.0, y)) * g * viu * corre * smoothstep(1.0, 0.85, y);
}
