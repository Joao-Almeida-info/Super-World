shader_type spatial;
// o mesmo manto, em quem talvez não esteja ali
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always, blend_mix;
#include "res://shaders/manto.gdshaderinc"
uniform float forca = 0.0;
uniform float noite = 0.0;
varying float alto;
void vertex() {
	float h;
	manto(VERTEX, NORMAL, UV2, CUSTOM0.xyz, UV.y, h);
	alto = VERTEX.y;
	float treme = mix(0.10, 0.018, forca) * mix(1.6, 0.7, clamp(alto / 1.7, 0.0, 1.0));
	float d = sin(alto * 8.0 - TIME * 5.0) * 0.6 + sin(alto * 19.0 + TIME * 7.3) * 0.4;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)) * d * treme;
}
void fragment() {
	float pe = smoothstep(0.05, 0.85, alto);
	float b = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	vec3 cor = mix(vec3(0.020, 0.022, 0.040), vec3(0.075, 0.095, 0.150), noite);
	vec3 ar = mix(vec3(0.25, 0.30, 0.38), vec3(0.30, 0.40, 0.58), noite);
	ALBEDO = mix(cor, ar, b * 0.45);
	ALPHA = forca * mix(0.06, 1.0, pe) * mix(1.0, 0.75, b);
}
