shader_type spatial;
// lago congelado: vidro escuro, rachadura funda, bolha presa, neve varrida pelo vento em cima
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://shaders/espelho.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 alto : source_color = vec3(0.2, 0.45, 0.9);
uniform vec3 beira : source_color = vec3(0.7, 0.82, 0.95);
uniform vec3 luz_sol : source_color = vec3(1.0);
uniform vec3 sol = vec3(0.3, 0.8, 0.4);
uniform float dia = 1.0;
uniform float raio = 95.0;
uniform float fino = 1.0;
uniform vec4 rachas[6];          // onde levou pancada: x, z, idade, tamanho
uniform int rachas_n = 0;
varying vec3 lp;
varying vec3 wp;
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
// distância até a emenda mais perto entre as placas: é por ali que o gelo racha
float emenda(vec2 p) {
	vec2 n = floor(p), f = fract(p), mr = vec2(0.0);
	float md = 9.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)), r = g + h2(n + g) - f;
		float d = dot(r, r);
		if (d < md) { md = d; mr = r; }
	}
	md = 9.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)), r = g + h2(n + g) - f;
		if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr)));
	}
	return md;
}
void fragment() {
	vec3 I = wp - CAMERA_POSITION_WORLD;
	float longe = length(I);
	I /= longe;
	vec2 q = lp.xz;
	float g1 = texture(grain, q * 0.021).r, g2 = texture(grain, q.yx * 0.13).r, g3 = texture(grain, q * 0.61).r;
	// o olhar entra no gelo e anda um pouco lá dentro antes de achar a rachadura
	vec2 dentro = I.xz / max(-I.y, 0.18);
	vec2 torto = (vec2(g1, g2) - 0.5) * 2.2;
	float e1 = emenda((q + torto + dentro * 0.10) * 0.085);
	float e2 = longe < 45.0 && fino > 0.5 ? emenda((q + torto * 0.6 + dentro * 0.34) * 0.37) : 1.0;
	float larga = 0.0022 + 0.0007 * longe * 0.085;
	float ra = smoothstep(larga * 3.5, larga, e1) * 0.95 + smoothstep(0.022, 0.004, e2) * 0.34 * smoothstep(45.0, 20.0, longe);
	float nuvem_r = smoothstep(0.10, 0.0, e1) * 0.22;      // o gelo em volta da rachadura fica leitoso
	// pancada: raios que correm a partir do ponto
	for (int i = 0; i < rachas_n; i++) {
		vec2 d = wp.xz - rachas[i].xy;
		float l = length(d), T = rachas[i].w * smoothstep(0.0, 0.22, rachas[i].z);
		if (l > T) continue;
		float a = atan(d.y, d.x) * 1.7507 + g2 * 1.3 + rachas[i].x;       // 11 raios em volta
		float f = abs(fract(a) - 0.5) * l / 1.75;
		float an = abs(fract(l * 1.15 + sin(a * 3.0) * 0.18) - 0.5) / 1.15;
		float s = (1.0 - smoothstep(26.0, 34.0, rachas[i].z)) * smoothstep(T, T * 0.55, l);
		ra += (smoothstep(0.030, 0.006, f) + smoothstep(0.026, 0.004, an) * step(l, T * 0.55) * 0.6) * s;
		nuvem_r += 0.45 * s * smoothstep(T * 0.4, 0.0, l);
	}
	vec3 N = normalize(vec3((g3 - 0.5) * 0.010 + (g2 - 0.5) * 0.012, 1.0, (g2 - 0.5) * 0.010));
	vec3 R = reflect(I, N);
	R.y = abs(R.y) + 0.02;
	R = normalize(R);
	vec3 ceu = mix(beira, alto, pow(R.y, 0.55));
	float nu = texture(grain, R.xz / (R.y + 0.25) * 0.10 + 0.3).r * 0.65 + texture(grain, R.xz / (R.y + 0.25) * 0.27).r * 0.35;
	ceu = mix(ceu, beira * 1.10 + 0.05, smoothstep(0.46, 0.64, nu) * 0.55);
	// a serra em volta também se deita no espelho
	float az = atan(R.z, R.x);
	float serra = 0.10 + 0.07 * sin(az * 5.0 + 0.7) + 0.05 * sin(az * 11.0) + 0.05 * texture(grain, vec2(az * 0.9, 0.2)).r;
	ceu = mix(ceu, mix(vec3(0.30, 0.36, 0.46), vec3(0.72, 0.78, 0.86), smoothstep(0.35, 0.6, texture(grain, vec2(az * 2.3, R.y * 3.0)).r)) * dia, smoothstep(serra + 0.012, serra - 0.012, R.y) * 0.85);
	if (gente_n > 0 && longe < 60.0) {
		vec4 e = espelho(wp, R);
		ceu = mix(ceu, e.rgb * e.rgb * dia, e.a * 0.86);
	}
	ceu += luz_sol * pow(max(dot(R, sol), 0.0), 260.0) * 1.5;
	float F = 0.10 + 0.90 * pow(1.0 - max(-dot(I, N), 0.0), 3.2);
	vec3 fundo = mix(vec3(0.020, 0.085, 0.125), vec3(0.070, 0.23, 0.30), smoothstep(0.35, 0.7, g1)) * dia;
	// bolha presa: moeda branca parada no meio da água
	if (longe < 30.0) {
		vec2 b = (q + dentro * 0.55) * 1.3, id = floor(b), r = h2(id);
		if (r.x > 0.62 && g1 > 0.48) fundo = mix(fundo, vec3(0.55, 0.75, 0.82) * dia, smoothstep(0.02, -0.02, length(fract(b) - 0.5 - (r - 0.5) * 0.5) - 0.05 - 0.10 * r.y) * 0.6 * smoothstep(30.0, 12.0, longe));
	}
	vec3 c = mix(fundo, ceu, clamp(F * 0.95 + 0.20, 0.0, 1.0));
	c = mix(c, vec3(0.62, 0.76, 0.84) * dia, clamp(ra * 0.75 + nuvem_r, 0.0, 0.9));
	// neve que o vento varreu em línguas e que junta na beira
	vec2 v = vec2(q.x * 0.9 + q.y * 0.43, q.y * 0.9 - q.x * 0.43);
	float ne = texture(grain, v * vec2(0.010, 0.034)).r * 0.6 + texture(grain, v * vec2(0.035, 0.12) + 0.4).r * 0.4;
	float borda = smoothstep(raio - 26.0, raio - 3.0, length(q) + (g1 - 0.5) * 22.0);
	ne = max(smoothstep(0.545, 0.60, ne + borda * 0.30), smoothstep(0.55, 0.95, borda + (g3 - 0.5) * 0.3));
	c = mix(c, vec3(0.74, 0.79, 0.86) * dia * (0.90 + 0.2 * g3) + luz_sol * 0.06 * dia, ne * 0.94);
	ALBEDO = c;
}
