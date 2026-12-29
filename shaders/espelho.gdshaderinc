// GENTE REFLETIDA: o raio que sai da água (ou do gelo) encontra um corpo em pé. Cabeça, tronco e pernas, na cor da roupa de cada um.
uniform vec4 gente[3];         // pé (na cena) e altura
uniform vec3 gente_c[9];       // cabelo, camisa e calça de cada um
uniform int gente_n = 0;
vec4 espelho(vec3 de, vec3 R) {
	vec4 fim = vec4(0.0);
	float h2 = max(dot(R.xz, R.xz), 0.0004);
	for (int i = 0; i < gente_n; i++) {
		vec3 q = gente[i].xyz - de;
		float t = dot(q.xz, R.xz) / h2;
		if (t < 0.0) continue;
		float k = (de.y + R.y * t - gente[i].y) / gente[i].w;       // 0 no pé, 1 no alto da cabeça
		if (k < -0.02 || k > 1.05) continue;
		float l = abs(q.x * R.z - q.z * R.x) / sqrt(h2) / gente[i].w;
		float larg = mix(0.045, 0.085, clamp(k / 0.46, 0.0, 1.0));
		if (k > 0.84) larg = 0.066 * sqrt(max(1.0 - pow((k - 0.925) / 0.10, 2.0), 0.0));
		else if (k > 0.80) larg = 0.034;
		else if (k > 0.46) larg = mix(0.085, 0.135, smoothstep(0.46, 0.78, k));
		float vao = k < 0.44 ? smoothstep(0.004, 0.014, l - mix(0.012, 0.0, k / 0.44)) : 1.0;     // as duas pernas
		float a = smoothstep(larg + 0.012, larg - 0.010, l) * vao * smoothstep(1.05, 1.0, k);
		vec3 c = gente_c[i * 3 + 2];
		if (k > 0.95) c = gente_c[i * 3];
		else if (k > 0.82) c = mix(vec3(0.62, 0.42, 0.32), gente_c[i * 3], smoothstep(0.035, 0.06, l));
		else if (k > 0.46) c = gente_c[i * 3 + 1];
		fim = mix(fim, vec4(c, 1.0), a);
	}
	return fim;
}
