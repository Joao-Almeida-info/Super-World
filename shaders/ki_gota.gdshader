shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// BOLA DE KI: miolo branco cheio, a cor na beirada, e a cauda que se gasta em chama. Olha para -Z; VERTEX.z vai de -1 a 2.6
#include "luz_ki.gdshaderinc"
uniform vec3 cor : source_color = vec3(1.0, 0.6, 0.15);
varying vec3 op;
void vertex() {
	op = VERTEX;
	float q = max(VERTEX.z, 0.0), fase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.9;
	VERTEX.xy += vec2(sin(q * 3.0 - TIME * 26.0 + fase), cos(q * 2.6 - TIME * 22.0 + fase)) * 0.09 * q;
	VERTEX.xy *= 1.0 + 0.10 * kn(vec2(atan(op.y, op.x) * 2.0, op.z * 2.0 - TIME * 14.0));
}
void fragment() {
	float cauda = smoothstep(0.0, 2.6, op.z), a = atan(op.y, op.x) / 6.2831 + 0.5;
	float n = kv(vec2(a * 9.0, op.z * 1.5 - TIME * 8.0), 9.0) * 0.6 + kv(vec2(a * 18.0, op.z * 3.0 - TIME * 13.0), 18.0) * 0.4;
	float cen = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float v = cen * 1.25 - cauda * 1.05 + (n - 0.5) * (0.35 + cauda * 1.1);
	float on = smoothstep(0.02, 0.20, v);
	ALBEDO = rampa(v * 1.05, cor) * on + cor * 0.35 * cen * (1.0 - cauda);
	ALPHA = on * mix(1.0, 0.55, cauda);
}
