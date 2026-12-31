shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;
// BOLA DE KI: uma gota de tinta acesa que voa. A frente é redonda, a cauda se desfia em pelos de pincel. O relógio é o mesmo para todas.
// a gota olha para -Z; VERTEX.z vai de -1 (frente) a 2.6 (cauda)
uniform vec3 cor : source_color = vec3(1.0, 0.6, 0.15);
const vec3 TINTA = vec3(0.012, 0.010, 0.020);
const vec3 PAPEL = vec3(1.0, 0.97, 0.88);
varying vec3 op;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	op = VERTEX;
	float q = max(VERTEX.z, 0.0);
	float fase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.9;
	VERTEX.x += sin(q * 3.2 - TIME * 24.0 + fase) * 0.10 * q;
	VERTEX.y += cos(q * 2.7 - TIME * 21.0 + fase) * 0.10 * q;
}
void fragment() {
	float a = atan(op.y, op.x) / 6.2831 + 0.5;
	float gira = a + op.z * 0.16 - TIME * 1.6;
	float pelo = vn(vec2(fract(gira) * 9.0, op.z * 1.3 - TIME * 9.0));
	float cauda = smoothstep(0.1, 2.5, op.z);
	if (pelo < cauda * 1.05 - 0.05) discard;
	float perfil = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 c = mix(PAPEL, cor, smoothstep(0.20, 0.46, perfil + (pelo - 0.5) * 0.30 + cauda * 0.5));
	c = mix(c, cor * 0.55, smoothstep(0.40, 0.30, pelo) * smoothstep(0.0, 0.8, op.z));
	c = mix(c, TINTA, smoothstep(0.70, 0.80, perfil + (pelo - 0.5) * 0.24 + cauda * 0.10));
	c = mix(c, TINTA, smoothstep(cauda * 1.05 + 0.05, cauda * 1.05 - 0.02, pelo) * step(0.1, cauda));
	ALBEDO = c;
}
