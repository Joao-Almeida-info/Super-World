shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/mecha.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.05, 0.03, 0.07);
void vertex() {
	bend(VERTEX, NORMAL, CUSTOM0, UV.x, COLOR.r);
	over_coat(VERTEX);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// nunca mais fino que um ponto da tela: abaixo disso o contorno vira tracejado
	float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * mix(1.0, 0.45, smoothstep(9.0, 30.0, d)) * (1.0 - step(0.5, PROJECTION_MATRIX[3][3]));      // na sombra (luz sem perspectiva) não engorda
	VERTEX += NORMAL * max(0.0026, px / clamp(d * 0.22, 0.5, 2.5)) * (1.0 - 0.8 * smoothstep(0.5, 1.0, UV.x)) * (1.0 - 0.6 * COLOR.b) * clamp(d * 0.22, 0.5, 2.5);
}
void fragment() { ALBEDO = ink; }
