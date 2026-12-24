shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/anime.gdshaderinc"
#include "res://shaders/mecha.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.10, 0.05, 0.08);
uniform float cabelo = 0.0;
uniform float folga = 0.0;
uniform float rosto = 0.0;
uniform float gola = 0.0;
uniform float barra = 9.0;
uniform float xmin = -1.0;
uniform vec4 corte = vec4(-9.0, 9.0, 9.0, 0.0);
void vertex() {
	rp = CUSTOM0.xyz;
	if (cabelo > 0.5) {
		bend(VERTEX, NORMAL, vec4(rp.x * 0.72, min(1.70, rp.y + 0.35), rp.z * 0.72 - 0.006, 1.0), UV2.x, fract(rp.x * 37.0) * 0.4);
		VERTEX.z -= coat * 0.07 * smoothstep(1.56, 1.42, rp.y) * smoothstep(0.03, -0.06, rp.z);
	} else if (rosto > 0.5) VERTEX += molda(rp);
	else VERTEX += NORMAL * (engorda(rp) + folga + estufa(rp));
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * 0.0021 * clamp(d * 0.24, 0.45, 2.6) * (1.0 - 0.7 * cabelo * UV2.x);
}
void fragment() {
	if (rp.y < corte.x || rp.y > corte.y || abs(rp.x) > corte.z || abs(rp.x) < xmin) discard;
	if (corte.w > 0.0 && rp.z > -0.02 && rp.y > 1.0 && abs(rp.x) < (rp.y - (1.52 - corte.w)) * 0.30) discard;
	if (rp.y > barra && rp.y < 0.99 && abs(rp.x) < 0.30) discard;
	if (gola > 0.5 && rp.y < 1.462 && rp.y > 1.0 && abs(rp.x) < 0.145) discard;
	ALBEDO = ink;
}
