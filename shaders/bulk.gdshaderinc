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
// pescoço e trapézio: a mesma conta no corpo e na cabeça, para não nascer um degrau na nuca
float neck_off(vec3 q, float hd) {
	float lo = smoothstep(1.40, 1.49, q.y);
	float hi = mix(1.640, 1.592, smoothstep(-0.03, 0.045, q.z));
	float k = lo * (1.0 - smoothstep(hi - 0.040, hi, q.y));
	k *= 1.0 - smoothstep(0.13, 0.19, abs(q.x));
	return -k * (fem * 0.021 + corpo.x * 0.010 + corpo.w * 0.002);
}
// silhueta: gente magra, com barriga, cheinha, de idade
float corpo_arm(vec3 q, float ax) {
	float f = corpo.x, g = corpo.z, v = corpo.w;
	float m = smoothstep(0.22, 0.32, ax) * smoothstep(0.70, 0.60, ax);
	return -f * (1.0 - 0.75 * v) * (0.015 * bell(ax, 0.24, 0.07) + 0.008 * m) + g * 0.012 * m - v * 0.004 * m;
}
float corpo_off(vec3 q, float ax) {
	float o = 0.0;
	float f = corpo.x, b = corpo.y, g = corpo.z, v = corpo.w;
	float fr = smoothstep(-0.01, 0.07, q.z);
	float bk = smoothstep(-0.02, -0.09, q.z);
	float sd = smoothstep(0.06, 0.15, ax);
	float tor = smoothstep(0.84, 0.95, q.y) * smoothstep(1.50, 1.38, q.y);
	o -= f * tor * (0.012 + 0.024 * smoothstep(1.14, 1.28, q.y) * smoothstep(0.08, 0.17, ax));
	o -= f * (0.016 * smoothstep(0.90, 0.78, q.y) * smoothstep(0.12, 0.30, q.y));
	// barriga: cresce para a frente, cai um pouco para baixo do umbigo
	o += b * (0.088 * fr * bell(q.y, 1.055, 0.135) * bell(ax, 0.0, 0.23) + 0.032 * sd * bell(q.y, 1.03, 0.10));
	o += g * (0.030 * tor * (0.5 + 0.5 * bell(q.y, 1.02, 0.17)) + 0.018 * smoothstep(0.92, 0.80, q.y) * smoothstep(0.30, 0.62, q.y) + 0.007 * smoothstep(0.62, 0.40, q.y) * smoothstep(0.12, 0.28, q.y));
	// idade: peito murcha, costas arredondam, barriguinha mole
	o += v * (0.016 * bk * bell(q.y, 1.36, 0.10) - 0.012 * fr * bell(q.y, 1.33, 0.07) + 0.022 * fr * bell(q.y, 1.03, 0.09) * bell(ax, 0.0, 0.14));
	return o;
}
// quanto a pele anda ao longo da normal, na pose de repouso
float shape_off(vec3 q, float hd) {
	float ax = abs(q.x);
	float nk = neck_off(q, hd);
	if (hd > 0.5) {
		float side = smoothstep(0.02, 0.055, ax);
		float front = smoothstep(-0.02, 0.05, q.z);
		float o = mold.x * bell(ax, 0.055, 0.026) * bell(q.y, 1.646, 0.027) * front;
		o += mold.y * side * bell(q.y, 1.607, 0.024) * front;
		o += mold.z * bell(ax, 0.0, 0.030) * bell(q.y, 1.592, 0.018) * smoothstep(0.03, 0.07, q.z);
		o += mold.w * smoothstep(0.05, 0.08, ax) * bell(q.y, 1.70, 0.04);
		// rosto de mulher: maxilar e queixo menores, maçã do rosto um pouco mais alta
		o -= fem * 0.0095 * side * smoothstep(1.665, 1.605, q.y) * front;
		o -= fem * 0.0055 * bell(ax, 0.0, 0.03) * bell(q.y, 1.590, 0.016) * front;
		o += fem * 0.0025 * bell(ax, 0.050, 0.020) * bell(q.y, 1.662, 0.016) * front;
		return o + nk;
	}
	// o braço e o tronco se encontram aos poucos: sem rasgo na cava
	float arm = smoothstep(0.165, 0.215, ax) * smoothstep(1.17, 1.24, q.y);
	float ot = 0.0, oa = 0.0;
	if (arm < 1.0) {
		ot = corpo_off(q, ax);
		if (fem > 0.01) {
			float o = 0.0;
			float side = 0.45 + 0.55 * smoothstep(0.03, 0.12, ax);
			o -= 0.043 * (1.0 - 0.75 * max(corpo.w, max(corpo.y, corpo.z * 0.6))) * bell(q.y, 1.115, 0.090) * side;   // cintura
			o -= 0.033 * smoothstep(1.16, 1.26, q.y) * smoothstep(1.50, 1.38, q.y) * smoothstep(0.09, 0.17, ax);  // costas largas somem
			float fr = smoothstep(0.01, 0.075, q.z);
			o -= 0.010 * fr * smoothstep(1.18, 1.26, q.y) * smoothstep(1.46, 1.38, q.y);
			o += (0.054 - 0.022 * corpo.w - 0.012 * corpo.x) * fr * bell(ax, 0.080, 0.056) * bell(q.y, 1.285 - 0.045 * corpo.w, 0.060);
			o += 0.026 * bell(q.y, 0.935, 0.085) * smoothstep(0.05, 0.15, ax);                  // quadril
			o += 0.022 * bell(q.y, 0.925, 0.075) * smoothstep(-0.04, -0.11, q.z);
			o += 0.007 * bell(q.y, 0.74, 0.10);
			o -= 0.008 * bell(q.y, 0.46, 0.06) + 0.006 * smoothstep(0.24, 0.12, q.y);
			ot = max(o * fem + ot, -0.060);
		}
	}
	if (arm > 0.0) {
		oa = corpo_arm(q, ax);
		if (fem > 0.01) {
			// ombro e braço finos
			oa -= fem * (0.019 * bell(ax, 0.24, 0.07) + 0.0095 * smoothstep(0.24, 0.32, ax) * smoothstep(0.70, 0.60, ax) + 0.002 * smoothstep(0.60, 0.68, ax));
			oa = max(oa, -0.026);
		}
	}
	return mix(ot, oa, arm) + nk;
}

// ---- o rosto mexe de verdade: queixo desce, lábio estica, bochecha sobe, testa franze
uniform vec4 boca = vec4(0.0);     // abertura 0..1, largura -1 bico .. 1 esticada, sorriso -1..1, lábios apertados 0..1
uniform vec4 testa = vec4(0.0);    // sobrancelha -1..1, raiva 0..1, bochecha 0..1, lábio de baixo mordido (f, v) 0..1
uniform mat3 hb = mat3(1.0);        // giro da cabeça: a malha do corpo já chega dobrada
const float FENDA = 0.0042;        // faixa da malha que vira o vão da boca
float meia_boca() { return 0.0172 * (1.0 + 0.24 * max(boca.y, 0.0) - 0.40 * max(-boca.y, 0.0)); }
vec3 face_move(vec3 q, float hd) {
	if (hd < 0.5 || q.z < -0.03 || q.y < 1.545 || q.y > 1.775) return vec3(0.0);
	float ax = abs(q.x), sx = q.x < 0.0 ? -1.0 : 1.0;
	float ly = q.y - 1.6185;
	vec3 d = vec3(0.0);
	float fr = smoothstep(-0.03, 0.035, q.z);
	float mu = min(ax / 0.0178, 1.0);
	float cap = pow(max(1.0 - mu * mu, 0.0), 0.62);
	float op = boca.x * (1.0 - boca.w);
	// queixo: gira para baixo e um tico para trás; o canto da boca fica preso
	float jaw = smoothstep(0.001, -0.022, ly) * smoothstep(1.548, 1.575, q.y) * fr;
	float lip = smoothstep(0.0, -FENDA, ly) * smoothstep(-0.030, -0.010, ly) * smoothstep(0.0185, 0.0165, ax);
	float down = (0.0150 - 0.0025 * fem) * op;
	float gap = 0.0185 * op * cap;
	d.y -= max(down * jaw * mix(0.74, 1.0, smoothstep(0.056, 0.020, ax)), gap * smoothstep(0.0, -FENDA, ly) * smoothstep(-0.034, -0.012, ly));
	d.z -= 0.0045 * op * jaw;
	// a pele da bochecha estica até o osso: sem isto fica um degrau entre a maçã do rosto e o queixo
	d.x += sx * 0.0105 * op * bell(ly, -0.021, 0.021) * smoothstep(0.014, 0.036, ax) * smoothstep(-0.03, 0.01, q.z);
	// lábio de cima levanta um pouco, mais no meio
	d.y += (0.0028 * op + 0.0012 * max(boca.z, 0.0)) * cap * smoothstep(-0.0004, 0.0006, ly) * smoothstep(0.016, 0.003, ly);
	// miolo da boca afunda
	d.z -= 0.0075 * smoothstep(0.05, 0.35, op) * smoothstep(0.0002, -0.0008, ly) * smoothstep(-FENDA - 0.0003, -FENDA + 0.0008, ly) * cap;
	// volume dos lábios
	float up_l = bell(ly, 0.0024, 0.0021) * smoothstep(0.0175, 0.008, ax);
	float lo_l = bell(ly, -FENDA - 0.0030, 0.0026) * smoothstep(0.0155, 0.006, ax);
	d.z += (0.0015 + 0.0010 * fem) * up_l + (0.0019 + 0.0010 * fem) * lo_l;
	// boca larga, bico, canto que sobe ou desce
	float near = smoothstep(0.026, 0.004, abs(ly + 0.002)) * smoothstep(0.034, 0.012, ax) * fr;
	d.x += sx * near * (mu * (boca.y > 0.0 ? 0.0044 * boca.y : 0.0066 * boca.y) + 0.0030 * max(boca.z, 0.0) * mu);
	d.z += near * (max(-boca.y, 0.0) * 0.0062 - max(boca.y, 0.0) * 0.0012);
	float corner = bell(ax, 0.0175, 0.0105) * smoothstep(0.018, 0.003, abs(ly));
	d.y += corner * (boca.z > 0.0 ? 0.0052 : 0.0040) * boca.z;
	// lábio apertado (m, b, p) e lábio mordido (f, v)
	d.z -= boca.w * 0.0016 * (up_l + lo_l);
	d.y += boca.w * (0.0012 * lo_l - 0.0010 * up_l);
	d.y += testa.w * 0.0036 * lo_l;
	d.z -= testa.w * 0.0030 * lo_l;
	// bochecha empurrada pelo sorriso
	float ck = bell(ax, 0.041, 0.017) * bell(q.y, 1.650, 0.015) * fr;
	float cv = testa.z + 0.55 * max(boca.z, 0.0);
	d += ck * cv * vec3(sx * 0.0020, 0.0044, 0.0030);
	// sulco do lado do nariz quando a bochecha sobe
	d.z -= 0.0016 * cv * bell(ax - 0.021 - (1.650 - q.y) * 0.45, 0.0, 0.0035) * smoothstep(1.618, 1.630, q.y) * smoothstep(1.660, 1.648, q.y) * fr;
	// testa
	float br = bell(q.y, 1.724, 0.014) * smoothstep(0.012, 0.030, q.z);
	br *= smoothstep(0.007, 0.018, ax);       // o meio da testa não vai junto: a marca fica inteira
	d.y += br * (0.0042 * testa.x - 0.0026 * testa.y * smoothstep(0.045, 0.018, ax));
	d.z += br * 0.0010 * testa.y;
	d.x -= sx * br * 0.0024 * testa.y * smoothstep(0.045, 0.015, ax);
	return d;
}
