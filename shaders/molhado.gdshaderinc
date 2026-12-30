// CHÃO MOLHADO: a chuva escurece tudo; no que é plano ela junta poça, e a poça devolve o céu, a gente e os anéis dos pingos.
// Quem manda é scripts/molhado.gd. Seco (molha 0), nada disto é calculado.
uniform float molha = 0.0;         // 0 seco, 1 encharcado
uniform float pinga = 0.0;         // quanto está chovendo agora
uniform vec3 m_alto : source_color = vec3(0.2, 0.45, 0.9);
uniform vec3 m_beira : source_color = vec3(0.7, 0.82, 0.95);
uniform vec3 m_luz : source_color = vec3(1.0);
uniform vec3 m_sol = vec3(0.3, 0.8, 0.4);
uniform float m_dia = 1.0;
uniform float m_poca = 1.0;        // 0: só escurece (Baixo e Médio)
#ifndef MOLHA_SO
#include "res://shaders/espelho.gdshaderinc"
uniform vec4 pisadas[8];           // onde um pé bateu: x, z, há quanto tempo, força
uniform int pisadas_n = 0;
// quanto deste ponto é poça. q: lugar no mapa; baixo: 0 a 1, quanto o desenho do chão afunda aqui
float poca(vec2 q, float baixo, float plano) {
	float n = texture(grain, q * 0.017).r * 0.62 + texture(grain, q.yx * 0.071 + 0.37).r * 0.38;
	float lim = mix(0.78, 0.545, molha);
	return smoothstep(lim, lim + 0.035, n + (baixo - 0.5) * 0.16) * plano;
}
// o espelho: w é o ponto na cena
vec3 poca_cor(vec3 w, vec3 olho, out float forca) {
	vec3 I = w - olho;
	float longe = length(I);
	I /= longe;
	vec2 inc = (texture(grain, w.xz * 0.21 + TIME * vec2(0.013, -0.010)).rg - 0.5) * 0.020;
	float fio = 0.0;
	if (longe < 24.0) {
		if (pinga > 0.02) for (int k = 0; k < 2; k++) {
			vec2 g = w.xz * (2.6 + float(k) * 1.3) + float(k) * 7.3; vec2 id = floor(g);
			float h = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
			float ph = TIME * 1.7 + h * 9.0, t = fract(ph);
			if (fract(h * 17.0 + floor(ph) * 0.37) > pinga) continue;
			vec2 d = fract(g) - 0.5 - (vec2(fract(h * 31.0), fract(h * 57.0)) - 0.5) * 0.4;
			float l = length(d) + 0.0001, x = (l - t * 0.42) * 24.0, so = (1.0 - t) * smoothstep(0.5, 0.35, l) * smoothstep(24.0, 12.0, longe);
			inc -= d / l * exp(-x * x) * x * so * 0.16;
			fio += exp(-x * x) * so * 0.50;
		}
		for (int i = 0; i < pisadas_n; i++) {
			vec2 d = w.xz - pisadas[i].xy;
			float l = length(d) + 0.0001, t = pisadas[i].z, R = 0.08 + t * 1.05;
			if (l > R + 0.8) continue;
			float some = exp(-t * 1.7) * pisadas[i].w * 1.5 / (0.7 + l * 0.8);
			float x = (l - R) * 7.0, y = (l - R + 0.26) * 8.0;
			inc -= d / l * (exp(-x * x) * x * 1.5 + exp(-y * y) * y * step(0.25, t)) * some * 0.28;
			fio += (exp(-x * x) + 0.5 * exp(-y * y) * step(0.25, t)) * some * 0.7;
		}
	}
	vec3 N = normalize(vec3(inc.x, 1.0, inc.y));
	vec3 R = reflect(I, N);
	R.y = abs(R.y) + 0.02;
	R = normalize(R);
	vec3 ceu = mix(m_beira, m_alto, pow(R.y, 0.55));
	vec2 cu = R.xz / (R.y + 0.25);
	float nu = texture(grain, cu * 0.10 + 0.3).r * 0.65 + texture(grain, cu * 0.27).r * 0.35;
	ceu *= mix(0.72, 1.18, smoothstep(0.38, 0.62, nu));
	if (gente_n > 0 && longe < 30.0) {
		vec4 e = espelho(w, normalize(R + vec3(inc.x, 0.0, inc.y) * 0.4));
		ceu = mix(ceu, e.rgb * e.rgb * m_dia * 0.85, e.a * 0.82);
	}
	ceu += m_luz * pow(max(dot(R, m_sol), 0.0), 260.0) * 1.1 + (m_beira * 0.5 + 0.06) * m_dia * fio * 1.15;
	float ct = max(-dot(I, N), 0.0);
	forca = clamp(0.24 + 0.76 * pow(1.0 - ct, 3.0), 0.0, 0.94);
	return ceu;
}
#endif
// terra e pedra molhadas ficam mais escuras e com mais cor
vec3 encharca(vec3 c, float k) {
	float g = dot(c, vec3(0.3, 0.6, 0.1));
	return mix(c, max(mix(vec3(g), c, 1.22), vec3(0.0)) * 0.56, k * molha);
}
