shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// O corte que só aparece depois: uma linha de luz que corre, segura e afina.
uniform vec3 cor : source_color = vec3(1.0);
uniform float t = 0.0;           // 0 a 1
uniform float grosso = 0.05;
uniform float compr = 1.6;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 x = normalize(MODEL_MATRIX[0].xyz);
	vec3 y = normalize(cross(x, CAMERA_POSITION_WORLD - o));
	vec3 m = o + x * VERTEX.x * compr + y * VERTEX.y * grosso;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
void fragment() {
	float x = UV.x; float y = abs(UV.y * 2.0 - 1.0);
	float corre = smoothstep(x - 0.10, x, t * 7.0);
	float ponta = smoothstep(0.0, 0.30, x) * smoothstep(1.0, 0.70, x);
	float fino = mix(1.0, 0.0, smoothstep(0.30, 1.0, t));
	float l = ponta * max(fino, 0.0);
	float g = smoothstep(l * 0.22, 0.0, y) * 2.2 + exp(-y * 5.0 / max(l, 0.02)) * 0.8 * l;
	ALBEDO = mix(cor, vec3(1.0), clamp(g - 0.6, 0.0, 1.0)) * g * corre * step(0.001, l);
}
