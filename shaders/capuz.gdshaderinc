// o capuz e a gola são pano: o que está longe da costura vai com o vento, e nunca entra na cabeça
uniform float solto = 0.0;
uniform vec3 sopro = vec3(0.0);
uniform float brisa_k = 0.0;
uniform float brisa_t = 0.0;
vec3 capuz_vento(vec3 v, vec3 n, float peso) {
	if (solto <= 0.0) return v;
	float k = peso * solto;
	vec3 d = sopro * 0.075;
	d -= n * min(dot(d, n), 0.0);
	float onda = sin(brisa_t * 1.7 - v.y * 26.0 + v.x * 17.0) + 0.6 * sin(brisa_t * 2.6 + v.x * 31.0 - v.z * 19.0);
	return v + d * k + n * (onda * 0.5 + 0.5) * 0.013 * min(brisa_k, 1.6) * k;
}
