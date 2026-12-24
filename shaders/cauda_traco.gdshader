shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/cauda.gdshaderinc"
void vertex() {
	tube(VERTEX, NORMAL, UV.x, 0.0);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// nunca mais fino que um ponto da tela: abaixo disso o contorno vira tracejado
	float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * mix(1.0, 0.45, smoothstep(9.0, 30.0, d)) * (1.0 - step(0.5, PROJECTION_MATRIX[3][3]));      // na sombra (luz sem perspectiva) não engorda
	VERTEX += NORMAL * max(0.0034 * clamp(d * 0.22, 0.55, 2.5), px);
}
void fragment() { ALBEDO = vec3(0.05, 0.03, 0.07); }
