shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// tudo por vértice: quase de graça no celular
varying vec3 col;
float w(vec3 p, float s) { return sin(p.x * 2.1 + s) * sin(p.y * 2.7 - s * 1.3 + p.z) + 0.5 * sin(p.z * 5.3 + p.x * 3.1 + s) * sin(p.y * 4.7 + s); }
void vertex() {
	vec3 d = normalize(VERTEX);
	float band = exp(-pow(d.y * 2.6 + 0.35 * sin(d.x * 3.0 + d.z * 2.0), 2.0));
	float a = max(w(d * 1.6, 1.0), 0.0) * band;
	float b = max(w(d * 1.9, 4.2), 0.0) * band;
	float c = max(w(d * 1.4, 7.7), 0.0) * band * 0.7;
	col = vec3(0.010, 0.013, 0.040) + vec3(0.30, 0.07, 0.42) * a + vec3(0.05, 0.22, 0.45) * b + vec3(0.42, 0.16, 0.12) * c;
}
void fragment() { ALBEDO = col; }
