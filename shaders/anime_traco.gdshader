shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/anime.gdshaderinc"
#include "res://shaders/mecha.gdshaderinc"
#include "res://shaders/garra.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.10, 0.05, 0.08);
uniform float cabelo = 0.0;
uniform float folga = 0.0;
uniform float rosto = 0.0;
uniform float gola = 0.0;
uniform float barra_t = 0.99;     // até onde a roupa de baixo cobre
uniform float pano_y = 1.0;      // onde acaba a blusa: daí para baixo a cintura aparece
uniform float sola = -1.0;      // daí para baixo é calçado
uniform float decote = 0.0;
uniform float manga_x = 0.0;
uniform float barra = 9.0;
uniform float xmin = -1.0;
uniform vec4 corte = vec4(-9.0, 9.0, 9.0, 0.0);
void vertex() {
	rp = CUSTOM0.xyz;
	if (cabelo > 0.5) {
		VERTEX.y += franja(rp);
		bend(VERTEX, NORMAL, vec4(rp.x * 0.72, min(1.70, rp.y + 0.35), rp.z * 0.72 - 0.006, 1.0), UV2.x, fract(rp.x * 37.0) * 0.4);
		VERTEX.z -= coat * 0.07 * smoothstep(1.56, 1.42, rp.y) * smoothstep(0.03, -0.06, rp.z);
	} else if (rosto > 0.5) { expressa(VERTEX, NORMAL, VERTEX_ID); VERTEX += molda(rp); }
	else VERTEX += NORMAL * (engorda(rp) + estufa(rp)) + barriga(rp) + cranio(rp);
	if (cabelo < 0.5 && rosto < 0.5) { cede(VERTEX, rp, folga > 0.0005 ? 1.0 : 0.0); if (manga_f > 0.0) VERTEX -= NORMAL * encolhe(rp); VERTEX += NORMAL * folga * (bainha > 0.1 ? smoothstep(0.94, 0.82, rp.y) : 1.0); agarra(VERTEX, NORMAL, rp); }
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	// nunca mais fino que um ponto da tela: abaixo disso o contorno vira tracejado
	float px = 2.0 * d / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * mix(1.0, 0.45, smoothstep(9.0, 30.0, d)) * (1.0 - step(0.5, PROJECTION_MATRIX[3][3]));      // na sombra (luz sem perspectiva) não engorda
	VERTEX += NORMAL * max(0.0021 * clamp(d * 0.24, 0.45, 2.6), px) * (1.0 - 0.7 * cabelo * UV2.x);
}
void fragment() {
	if (rp.y < corte.x || rp.y > corte.y || (abs(rp.x) > corte.z && rp.y > 1.20) || abs(rp.x) < xmin) discard;
	if (corte.w > 0.0 && rp.z > -0.02 && rp.y > 1.0 && abs(rp.x) < (rp.y - (1.52 - corte.w)) * 0.30) discard;
	if (rp.y > barra && rp.y < barra_t && abs(rp.x) < 0.30) discard;
	if (gola > 0.5 && rp.y < 1.462 && rp.y > pano_y && abs(rp.x) < 0.145) discard;
	if (rosto < 0.5 && rp.y < sola) discard;
	if (decote > 0.0 && rosto < 0.5 && rp.y > pano_y && rp.y < 1.47 && abs(rp.x) < 0.150 && (rp.z < -0.03 || abs(rp.x) > (rp.y - (1.52 - decote)) * 0.30 + 0.014)) discard;
	if (rosto < 0.5 && rp.y > 1.20 && abs(rp.x) > 0.145 && abs(rp.x) < manga_x) discard;
	ALBEDO = ink;
}
