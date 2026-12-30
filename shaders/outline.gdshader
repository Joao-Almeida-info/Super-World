shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 ink : source_color = vec3(0.05, 0.03, 0.07);
uniform float width = 0.006;
uniform float sway = 0.0;
uniform float taper = 0.0; // afina o traço na ponta das mechas
uniform float bulk = 0.0;
uniform float cut = -1.0; // só o corpo: roupa que está por cima
#include "res://shaders/bulk.gdshaderinc"
#include "res://shaders/coberto.gdshaderinc"
#include "res://shaders/capuz.gdshaderinc"
void vertex() {
	if (solto > 0.0) VERTEX = capuz_vento(VERTEX, NORMAL, UV2.x);
	if (bulk != 0.0) VERTEX += NORMAL * bulk * bulk_mask(vec3(UV, UV2.x), UV2.y);
	if (cut > -0.5) VERTEX += NORMAL * shape_off(vec3(UV, UV2.x), UV2.y) + hb * face_move(vec3(UV, UV2.x), UV2.y);
	// no sulco do pescoço fino o traço furava a pele
	if (cut > -0.5 && fem > 0.5) VERTEX -= NORMAL * 0.010 * smoothstep(1.44, 1.49, UV.y) * smoothstep(1.60, 1.575, UV.y) * smoothstep(0.16, 0.10, abs(UV.x));
	if (cut > -0.5) VERTEX -= NORMAL * 0.05 * covered(vec3(UV, UV2.x), UV2.y, int(cut + 0.5));
	float k = UV.x * UV.x * sway;
	VERTEX.x += sin(TIME * 3.2 - UV.x * 4.0) * k;
	VERTEX.y += cos(TIME * 2.5 - UV.x * 5.0) * k * 0.4;
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// nunca mais fino que um ponto da tela: abaixo disso o contorno vira tracejado
	float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * mix(1.0, 0.45, smoothstep(9.0, 30.0, d)) * (1.0 - step(0.5, PROJECTION_MATRIX[3][3]));      // na sombra (luz sem perspectiva) não engorda
	VERTEX += NORMAL * max(width * 0.55 * clamp(d * 0.22, 0.55, 2.5), px) * (1.0 - 0.72 * step(0.5, UV2.y)) * (1.0 - taper * smoothstep(0.55, 1.0, UV.x));
}
void fragment() { ALBEDO = ink + vec3(0.03, 0.015, 0.01); }
