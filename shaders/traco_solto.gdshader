shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, world_vertex_coords;
void vertex() {
	float d = distance(CAMERA_POSITION_WORLD, VERTEX);
	// nunca mais fino que um ponto da tela: abaixo disso o contorno vira tracejado
	float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * mix(1.0, 0.45, smoothstep(9.0, 30.0, d)) * (1.0 - step(0.5, PROJECTION_MATRIX[3][3]));      // na sombra (luz sem perspectiva) não engorda
	VERTEX += normalize(NORMAL) * max(0.0052 * clamp(d * 0.22, 0.6, 2.6), px);
}
void fragment() { ALBEDO = vec3(0.05, 0.03, 0.07); }
