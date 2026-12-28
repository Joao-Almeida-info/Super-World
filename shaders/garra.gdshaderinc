// MÃO QUE AGARRA A CAMISA: o pano sobe em tenda até dentro do punho, com dobras que saem da mão
uniform vec4 garra = vec4(0.0);          // lugar no corpo parado, e força (0 = ninguém segura)
uniform vec3 garra_v = vec3(0.0);        // do peito até a palma, no espaço do esqueleto
uniform mat3 garra_b = mat3(1.0);        // para onde olham os eixos do peito agora
uniform float amassado = 0.0;            // o que fica no pano depois que a mão solta
const float GR = 0.185;
// altura da tenda: ponta larga (a mão cheia de pano), encosta esticada, e pregas
float garra_h(vec2 q) {
	q.y *= q.y > 0.0 ? 1.25 : 0.82;      // a gola prende perto; para baixo o pano vem de longe
	float r = length(q);
	float k = 1.0 - smoothstep(0.012, GR, r);
	k = k * k * (0.55 + 0.45 * k);
	float a = atan(q.y, q.x);
	float prega = cos(a * 7.0 + 0.8 * sin(a * 2.0 + 1.0) + r * 9.0);
	return k + 0.115 * prega * smoothstep(0.010, 0.040, r) * smoothstep(GR * 0.95, 0.050, r);
}
float garra_onde(vec3 r) { return smoothstep(0.0, 0.05, r.z - garra.z + 0.16) * (1.0 - smoothstep(0.16, 0.21, abs(r.x))) * step(0.98, r.y); }
void agarra(inout vec3 v, inout vec3 n, vec3 r) {
	if (abs(garra.w) < 0.003) return;
	float on = garra_onde(r);
	if (on <= 0.0) return;
	vec2 q = r.xy - garra.xy;
	float h = garra_h(q);
	float e = 0.004;
	vec2 g = vec2(garra_h(q + vec2(e, 0.0)) - h, garra_h(q + vec2(0.0, e)) - h) / e;
	vec3 V = garra_v * garra.w * on;
	v += V * h;
	// o pano franze: chega para perto da mão
	v -= garra_b * vec3(q, 0.0) * 0.28 * garra.w * on * smoothstep(GR, 0.02, length(q));
	n = normalize(n - (garra_b[0] * g.x + garra_b[1] * g.y) * max(dot(V, n), 0.0));
}
// sombra e vinco das pregas, pintados no mesmo desenho da malha
float garra_prega(vec3 r) {
	float f = max(clamp(garra.w, 0.0, 1.0), amassado);
	if (f < 0.01) return 0.0;
	vec2 q = r.xy - garra.xy;
	q.y *= q.y > 0.0 ? 1.25 : 0.82;
	float d = length(q);
	float a = atan(q.y, q.x);
	float prega = cos(a * 7.0 + 0.8 * sin(a * 2.0 + 1.0) + d * 9.0);
	return smoothstep(-0.25, -0.95, prega) * smoothstep(0.012, 0.035, d) * smoothstep(GR * 0.95, 0.045, d) * f * garra_onde(r);
}
