// O MANTO: capuz, ombros e pano numa malha só. Em cima segue a cabeça e o peito; embaixo passa pelos pontos simulados.
uniform vec3 pts[88];
const int GW = 11;
const int GH = 8;
uniform mat4 m_head;
uniform mat4 m_peito;
uniform float abre = 0.0;        // 0 fechado em volta do corpo, 1 jogado para trás dos ombros
uniform float larga = 1.0;
uniform float vento = 0.0;
uniform float fase = 0.0;
vec3 pt(int i, int j) { return pts[clamp(j, 0, GH - 1) * GW + clamp(i, 0, GW - 1)]; }
vec4 cr(float t) { return vec4(-t + 2.0 * t * t - t * t * t, 2.0 - 5.0 * t * t + 3.0 * t * t * t, t + 4.0 * t * t - 3.0 * t * t * t, t * t * t - t * t) * 0.5; }
vec4 crd(float t) { return vec4(-1.0 + 4.0 * t - 3.0 * t * t, -10.0 * t + 9.0 * t * t, 1.0 + 8.0 * t - 9.0 * t * t, 3.0 * t * t - 2.0 * t) * 0.5; }
// aberto: a outra forma, guardada na malha
void manto(inout vec3 v, inout vec3 n, vec2 g, vec3 aberto, float cabeca, out float prega) {
	vec3 r = mix(v, aberto, abre);
	r.xz *= mix(1.0, larga, smoothstep(1.54, 1.44, v.y));
	vec3 a = (m_peito * vec4(r, 1.0)).xyz;
	vec3 na = mat3(m_peito) * n;
	if (cabeca > 0.0) {
		a = mix(a, (m_head * vec4(r, 1.0)).xyz, cabeca);
		na = mix(na, mat3(m_head) * n, cabeca);
	}
	na = normalize(na);
	// pano solto na nuca e nos ombros: respira com o vento
	float solto = smoothstep(1.86, 1.70, v.y) * smoothstep(0.03, -0.12, v.z);
	a += na * solto * min(vento, 1.6) * 0.007 * (1.0 + sin(fase * 1.1 - v.y * 11.0 + v.x * 7.0) + 0.5 * sin(fase * 0.7 + v.x * 13.0));
	prega = 0.0;
	float k = smoothstep(0.0, 1.0, g.y);
	if (g.y > 0.0) {
		int i = min(int(g.x), GW - 2);
		int j = min(int(g.y), GH - 2);
		vec4 wx = cr(g.x - float(i)); vec4 dx = crd(g.x - float(i));
		vec4 wy = cr(g.y - float(j)); vec4 dy = crd(g.y - float(j));
		vec3 p = vec3(0.0); vec3 du = vec3(0.0); vec3 dv = vec3(0.0);
		for (int b = 0; b < 4; b++) {
			vec3 q0 = vec3(0.0); vec3 qd = vec3(0.0);
			for (int c = 0; c < 4; c++) {
				vec3 q = pt(i + c - 1, j + b - 1);
				q0 += q * wx[c];
				qd += q * dx[c];
			}
			p += q0 * wy[b];
			du += qd * wy[b];
			dv += q0 * dy[b];
		}
		vec3 m = normalize(cross(dv, du) + vec3(0.0, 0.0, 0.00001));
		// pregas que nascem no ombro e crescem até a barra
		float t = g.x / float(GW - 1) * 6.1;
		float cresce = mix(0.35, 1.0, smoothstep(0.0, 5.0, g.y)) * smoothstep(0.0, 1.2, g.y);
		// as dobras correm de lado devagar, do ombro à barra
		t += 0.05 * sin(fase * 0.55 - g.y * 0.5) * (0.4 + min(vento, 1.2));
		float h = 0.55 * sin(t * 9.0 + 0.7) + 0.38 * sin(t * 14.0 + 2.9) + 0.28 * sin(t * 5.0 + 4.4);
		float dh = 0.55 * 9.0 * cos(t * 9.0 + 0.7) + 0.38 * 14.0 * cos(t * 14.0 + 2.9) + 0.28 * 5.0 * cos(t * 5.0 + 4.4);
		float amp = 0.022 * cresce;
		p += m * h * amp;
		float lu = max(length(du), 0.02);
		m = normalize(m - du / lu * clamp(dh * amp * 0.61 / lu, -0.9, 0.9));
		prega = h * cresce;
		a = mix(a, p, k);
		na = normalize(mix(na, m, k));
	}
	v = a;
	n = na;
}
float hs(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float ns(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hs(i), hs(i + vec2(1.0, 0.0)), f.x), mix(hs(i + vec2(0.0, 1.0)), hs(i + vec2(1.0, 1.0)), f.x), f.y);
}
