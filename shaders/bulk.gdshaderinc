// onde o porte engrossa: braços, tronco e pernas; não mexe em cabeça, mãos e pés
float bulk_mask(vec3 bp, float bhead) {
	float ax = abs(bp.x);
	float arm = smoothstep(0.15, 0.25, ax) * step(1.2, bp.y);
	float m_arm = smoothstep(0.7, 0.6, ax);
	float m_body = smoothstep(0.1, 0.3, bp.y) * smoothstep(1.52, 1.44, bp.y);
	return mix(m_body, m_arm, arm) * (1.0 - step(0.5, bhead));
}
uniform float fem = 0.0;             // corpo de mulher
uniform vec4 corpo = vec4(0.0);      // fino, barriga, cheio, idoso
uniform vec4 mold = vec4(0.0);       // rosto: bochecha, maxilar, queixo, têmpora (metros)
float bell(float v, float c, float w) { v = (v - c) / w; return exp(-v * v); }
// silhueta: gente magra, com barriga, cheinha, de idade
float corpo_off(vec3 q, float ax) {
	float o = 0.0;
	float f = corpo.x, b = corpo.y, g = corpo.z, v = corpo.w;
	if (q.y > 1.2 && ax > 0.19) {
		float m = smoothstep(0.22, 0.32, ax) * smoothstep(0.70, 0.60, ax);
		o -= f * (1.0 - 0.75 * v) * (0.024 * bell(ax, 0.24, 0.07) + 0.017 * m);
		o += g * 0.012 * m;
		o -= v * 0.004 * m;
		return o;
	}
	float fr = smoothstep(-0.01, 0.07, q.z);
	float bk = smoothstep(-0.02, -0.09, q.z);
	float sd = smoothstep(0.06, 0.15, ax);
	float tor = smoothstep(0.84, 0.95, q.y) * smoothstep(1.50, 1.38, q.y);
	o -= f * tor * (0.012 + 0.024 * smoothstep(1.14, 1.28, q.y) * smoothstep(0.08, 0.17, ax));
	o -= f * 0.018 * smoothstep(1.40, 1.48, q.y);
	o -= f * (0.016 * smoothstep(0.90, 0.78, q.y) * smoothstep(0.12, 0.30, q.y));
	// barriga: cresce para a frente, cai um pouco para baixo do umbigo
	o += b * (0.088 * fr * bell(q.y, 1.055, 0.135) * bell(ax, 0.0, 0.23) + 0.032 * sd * bell(q.y, 1.03, 0.10));
	o += g * (0.030 * tor * (0.5 + 0.5 * bell(q.y, 1.02, 0.17)) + 0.018 * smoothstep(0.92, 0.80, q.y) * smoothstep(0.30, 0.62, q.y) + 0.007 * smoothstep(0.62, 0.40, q.y) * smoothstep(0.12, 0.28, q.y));
	// idade: peito murcha, costas arredondam, barriguinha mole
	o += v * (0.022 * bk * bell(q.y, 1.36, 0.10) - 0.012 * fr * bell(q.y, 1.33, 0.07) + 0.022 * fr * bell(q.y, 1.03, 0.09) * bell(ax, 0.0, 0.14));
	return o;
}
// quanto a pele anda ao longo da normal, na pose de repouso
float shape_off(vec3 q, float hd) {
	float ax = abs(q.x);
	if (hd > 0.5) {
		float side = smoothstep(0.02, 0.055, ax);
		float front = smoothstep(-0.02, 0.05, q.z);
		float o = mold.x * bell(ax, 0.055, 0.026) * bell(q.y, 1.646, 0.027) * front;
		o += mold.y * side * bell(q.y, 1.607, 0.024) * front;
		o += mold.z * bell(ax, 0.0, 0.030) * bell(q.y, 1.592, 0.018) * smoothstep(0.03, 0.07, q.z);
		o += mold.w * smoothstep(0.05, 0.08, ax) * bell(q.y, 1.70, 0.04);
		o -= fem * 0.0065 * side * smoothstep(1.665, 1.605, q.y) * front;
		o -= fem * 0.004 * bell(ax, 0.0, 0.03) * bell(q.y, 1.590, 0.014) * front;
		return o;
	}
	float co = corpo_off(q, ax);
	if (fem < 0.01) return co;
	float o = 0.0;
	if (q.y > 1.2 && ax > 0.19) {
		// ombro e braço finos
		o -= 0.030 * bell(ax, 0.24, 0.07);
		o -= 0.0215 * smoothstep(0.24, 0.32, ax) * smoothstep(0.70, 0.60, ax);
		o -= 0.004 * smoothstep(0.60, 0.68, ax);
		return max(o * fem + co, -0.036);
	}
	float side = 0.45 + 0.55 * smoothstep(0.03, 0.12, ax);
	o -= 0.043 * (1.0 - 0.75 * max(corpo.w, max(corpo.y, corpo.z * 0.6))) * bell(q.y, 1.115, 0.090) * side;                                       // cintura
	o -= 0.033 * smoothstep(1.16, 1.26, q.y) * smoothstep(1.50, 1.38, q.y) * smoothstep(0.09, 0.17, ax);  // costas largas somem
	o -= 0.024 * smoothstep(1.40, 1.48, q.y) + 0.008 * bell(q.y, 1.545, 0.03);                                          // trapézio e pescoço
	float fr = smoothstep(0.01, 0.075, q.z);
	o -= 0.010 * fr * smoothstep(1.18, 1.26, q.y) * smoothstep(1.46, 1.38, q.y);
	o += (0.054 - 0.022 * corpo.w - 0.012 * corpo.x) * fr * bell(ax, 0.080, 0.056) * bell(q.y, 1.285 - 0.045 * corpo.w, 0.060);
	o += 0.026 * bell(q.y, 0.935, 0.085) * smoothstep(0.05, 0.15, ax);                  // quadril
	o += 0.022 * bell(q.y, 0.925, 0.075) * smoothstep(-0.04, -0.11, q.z);
	o += 0.007 * bell(q.y, 0.74, 0.10);
	o -= 0.008 * bell(q.y, 0.46, 0.06) + 0.006 * smoothstep(0.24, 0.12, q.y);
	return max(o * fem + co, -0.060);
}
