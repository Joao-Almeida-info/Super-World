shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_back;
#include "res://shaders/anime.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 skin : source_color = vec3(0.95, 0.80, 0.70);
uniform vec3 mark_color : source_color = vec3(0.6, 0.2, 0.2);
uniform vec3 pelo : source_color = vec3(0.1);
uniform vec3 batom : source_color = vec3(0.8, 0.35, 0.35);
uniform float batom_k = 0.0;
uniform float marks = 0.0;
uniform float beard = 0.0;
uniform float blush = 0.0;
uniform float tears = 0.0;
uniform float blood = 0.0;
uniform float cortes = 0.0;      // riscos de lâmina e de soco no rosto: 1 a maçã, 2 a testa também, 3 o queixo
uniform float age = 0.0;
uniform float pattern = 0.0;
uniform float sombra_olho = 0.0;
uniform vec3 sombra_cor : source_color = vec3(0.4, 0.2, 0.5);
uniform float rosto = 0.0;
uniform float pavor = 0.0;
uniform float corado = 0.0;
uniform float esforco = 0.0;
uniform vec4 couro : source_color = vec4(0.0);     // raiz do cabelo pintada na cabeça
uniform float gola = 0.0;
uniform vec3 gola_cor : source_color = vec3(1.0);
uniform float capuz = 0.0;       // sombra do capuz no rosto
uniform float descalco = 0.0;
uniform float manga_x = 0.0;     // braço coberto até aqui: a pele não fura a manga
uniform float sola = -1.0;      // daí para baixo é calçado
uniform float decote = 0.0;      // tamanho do V: fora dele a pele fica embaixo do pano
uniform float musc = 0.0;        // desenho dos músculos no peito nu
uniform float barra_t = 0.99;     // até onde a roupa de baixo cobre
uniform float pano_y = 1.0;      // onde acaba a blusa: daí para baixo a cintura aparece
uniform float barra = 9.0;       // perna coberta daqui para cima
// malha colada por cima (y de baixo, y de cima, até onde vai a manga): a pele ali embaixo nem é desenhada, senão pontilha
uniform vec4 malha_a = vec4(9.0, -9.0, 0.0, 0.0);
uniform vec4 malha_b = vec4(9.0, -9.0, 0.0, 0.0);
bool coberta(vec4 m, vec3 r) { return r.y > m.x + 0.012 && r.y < m.y - 0.012 && (abs(r.x) < m.z - 0.012 || r.y < 1.19); }
void vertex() {
	rp = CUSTOM0.xyz;
	if (rosto > 0.5) { expressa(VERTEX, NORMAL, VERTEX_ID); VERTEX += molda(rp); } else { VERTEX += NORMAL * engorda(rp) + barriga(rp) + cranio(rp); cede(VERTEX, rp, 0.0); if (manga_f > 0.0) VERTEX -= NORMAL * encolhe(rp); }
}
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float seg(vec2 p, vec2 a, vec2 b, float w) { vec2 q = p - a, d = b - a; float t = clamp(dot(q, d) / dot(d, d), 0.0, 1.0); return smoothstep(w, w * 0.45, length(q - d * t) / (0.35 + 0.65 * sin(3.14 * clamp(t, 0.05, 0.95)))); }
void fragment() {
	if (rosto < 0.5 && (coberta(malha_a, rp) || coberta(malha_b, rp))) discard;
	vec3 t = texture(tex, UV).rgb / 0.75;
	if (descalco > 0.5 && rosto < 0.5 && rp.y < 0.30) t = mix(vec3(1.0), t, smoothstep(0.24, 0.30, rp.y));
	vec3 c = skin * mix(vec3(1.0), t, 0.92);
	// a dobra puxa para o quente, não para o cinza
	float dk = clamp(1.0 - dot(t, vec3(0.3, 0.5, 0.2)), 0.0, 1.0);
	c = mix(c, c * vec3(1.05, 0.86, 0.82), dk * 0.8);
	if (rosto > 0.5 && beard > 0.5 && rp.z > -0.036) {
			vec2 p = rp.xy; float ax = abs(p.x);
			float zona = smoothstep(1.603, 1.588, p.y + ax * 0.05) * smoothstep(0.0, 0.02, rp.z);
			float bigode = smoothstep(0.030, 0.026, ax) * smoothstep(0.0060, 0.0044, abs(p.y - 1.6035 + 0.0045 * smoothstep(0.004, 0.028, ax)) * (1.0 + 0.9 * smoothstep(0.014, 0.030, ax)));
			float lado = smoothstep(0.052, 0.062, ax) * smoothstep(1.660, 1.640, p.y);
			float cav = smoothstep(0.022, 0.014, ax) * smoothstep(1.588, 1.582, p.y);
			float boca = 1.0 - smoothstep(0.022, 0.016, ax) * sino(p.y, 1.5905, 0.0055);
			if (beard > 1.5) {
				// por baixo das mechas: a mesma área delas, sem borda dura
				float topo = mix(1.594, 1.654, smoothstep(0.044, 0.012, rp.z));
				zona = smoothstep(topo + 0.001, topo - 0.007, p.y) * smoothstep(0.022, 0.030, ax) * (1.0 - smoothstep(0.079, 0.081, ax) * step(1.598, p.y));
				zona = max(zona, smoothstep(1.5795, 1.5745, p.y) * smoothstep(0.032, 0.026, ax) * smoothstep(0.012, 0.022, rp.z));
				lado = 0.0;
				bigode = smoothstep(0.027, 0.023, ax) * smoothstep(0.0046, 0.0030, abs(p.y - 1.5975 + 0.10 * max(ax - 0.010, 0.0)));
				cav = smoothstep(0.022, 0.018, ax) * smoothstep(1.5795, 1.5745, p.y) * smoothstep(0.012, 0.022, rp.z);
				boca = 1.0;
			}
			float b = beard < 1.5 ? 0.30 * max(zona, max(bigode, lado)) * boca : (beard < 2.5 ? 0.92 * cav : (beard < 3.5 ? 0.94 * max(zona * boca, max(bigode, lado)) : 0.94 * bigode));
			float fio = 0.86 + 0.28 * h2(vec2(floor(p.x * 900.0), floor(p.y * 180.0)));
			c = mix(c, pelo * fio, b);
		}
	if (rosto > 0.5 && rp.z > -0.01) {
		vec2 p = rp.xy; float ax = abs(p.x);
		float cor_k = max(blush, corado);
		c = mix(c, vec3(1.0, 0.42, 0.40), cor_k * 0.55 * sino(ax, 0.046, 0.019) * sino(p.y, 1.619, 0.012));
		// risquinhos do rosto corado, como no desenho
		c = mix(c, vec3(0.86, 0.22, 0.24), step(0.35, cor_k) * 0.7 * smoothstep(0.14, 0.08, abs(fract((ax + (p.y - 1.619) * 0.45) * 150.0) - 0.5)) * step(abs(ax - 0.046), 0.011) * step(abs(p.y - 1.619), 0.0045));
		// força e dor: vinco entre as sobrancelhas e ao lado do nariz
		if (esforco > 0.05) c *= 1.0 - 0.55 * esforco * min(seg(vec2(ax, p.y), vec2(0.0055, 1.692), vec2(0.0080, 1.676), 0.0013) + seg(vec2(ax, p.y), vec2(0.018, 1.626), vec2(0.029, 1.606), 0.0013) + 0.7 * seg(vec2(ax, p.y), vec2(0.0060, 1.6650), vec2(0.0115, 1.6590), 0.0011), 1.0);
		c = mix(c, sombra_cor * 0.8, sombra_olho * 0.7 * sino(ax, 0.034, 0.020) * smoothstep(1.652, 1.664, p.y) * smoothstep(1.686, 1.670, p.y));
		c = mix(c, batom, batom_k * smoothstep(0.019, 0.012, ax) * sino(p.y, 1.5905, 0.0042));
		if (age > 0.01) {
			float r = seg(vec2(ax, p.y), vec2(0.021, 1.618), vec2(0.031, 1.594), 0.0013) + 0.8 * seg(vec2(ax, p.y), vec2(0.022, 1.632), vec2(0.044, 1.626), 0.0011) + 0.7 * seg(vec2(ax, p.y), vec2(0.062, 1.652), vec2(0.071, 1.660), 0.0010) + 0.7 * seg(vec2(ax, p.y), vec2(0.062, 1.648), vec2(0.072, 1.645), 0.0010);
			r += 0.5 * smoothstep(0.0010, 0.0004, abs(p.y - 1.722 - 0.12 * ax * ax * 20.0)) * smoothstep(0.042, 0.030, ax) + 0.5 * smoothstep(0.0010, 0.0004, abs(p.y - 1.733 - 0.10 * ax * ax * 20.0)) * smoothstep(0.036, 0.024, ax);
			c *= 1.0 - 0.42 * age * min(r, 1.0);
		}
		int m = int(marks + 0.5);
		float k = 0.0;
		if (m == 1) k = seg(p, vec2(0.040, 1.700), vec2(0.028, 1.604), 0.0022);
		else if (m == 2) { float s = abs(fract((p.y - 1.600) * 62.0 + ax * 6.0) - 0.5); k = smoothstep(0.24, 0.18, s) * smoothstep(0.046, 0.056, ax) * smoothstep(1.597, 1.602, p.y) * smoothstep(1.652, 1.647, p.y); }
		else if (m == 3) k = max(smoothstep(0.0045, 0.0038, abs(p.y - 1.622)) * smoothstep(0.018, 0.022, ax) * smoothstep(0.066, 0.060, ax), smoothstep(0.0040, 0.0032, ax) * step(1.695, p.y) * step(p.y, 1.735));
		else if (m == 4) { vec2 g = vec2(ax * 0.98 + p.y * 0.2, p.y - ax * 0.2) * 210.0; vec2 ic = floor(g); vec2 of = vec2(h2(ic + step(0.0, p.x) * 31.0), h2(ic + 7.0)); float d = length(fract(g) - 0.25 - 0.5 * of); k = smoothstep(0.24, 0.14, d) * step(0.45, h2(ic + 3.0)) * (sino(ax, 0.034, 0.018) * sino(p.y, 1.624, 0.010) + 0.7 * sino(ax, 0.0, 0.012) * sino(p.y, 1.632, 0.008)) * 0.55; }
		else if (m == 5) { vec2 q = vec2(ax, p.y - 1.724); k = smoothstep(0.0072, 0.0064, q.x * 1.5 + abs(q.y) * 0.8); }
		else if (m == 6) k = seg(p, vec2(-0.016, 1.632), vec2(0.018, 1.626), 0.0022);
		else if (m == 7) k = seg(p, vec2(0.030, 1.632), vec2(0.056, 1.606), 0.0020) + seg(p, vec2(0.037, 1.638), vec2(0.063, 1.612), 0.0020) + seg(p, vec2(0.024, 1.624), vec2(0.049, 1.600), 0.0020);
		else if (m == 8) k = seg(p, vec2(0.046, 1.698), vec2(0.038, 1.670), 0.0022);
		else if (m == 9) k = smoothstep(0.0020, 0.0014, length(p - vec2(-0.026, 1.600)));
		else if (m == 10) k = smoothstep(0.0036, 0.0028, abs(ax - 0.038)) * step(1.560, p.y) * step(p.y, 1.632);
		else if (m == 11) k = smoothstep(0.012, 0.010, abs(length(vec2(ax - 0.036, (p.y - 1.654) * 1.15)) - 0.032)) * 0.9;
		else if (m == 12) k = step(p.y, 1.622) * smoothstep(1.560, 1.570, p.y) * 0.85;
		else if (m == 13) k = smoothstep(0.0022, 0.0014, abs(p.y - 1.712 - 0.010 * sin(p.x * 130.0))) * smoothstep(0.070, 0.060, ax);
		else if (m == 14) { vec2 q = vec2(p.x - 0.040, p.y - 1.616); float a = atan(q.y, q.x); k = smoothstep(0.0095, 0.0080, length(q) * (1.0 + 0.45 * cos(a * 5.0))); }
		c = mix(c, mark_color, clamp(k, 0.0, 1.0) * 0.9);
		// lágrima: fio brilhante que desce do canto do olho
		if (tears > 0.0) {
			float des = 1.628 - 0.050 * tears;
			float l = smoothstep(0.0022, 0.0010, abs(ax - 0.037 - 0.0012 * sin(p.y * 300.0))) * step(des, p.y) * step(p.y, 1.630) + smoothstep(0.0030, 0.0018, length(vec2(ax - 0.037, p.y - des))) + smoothstep(0.0010, 0.0, abs(p.y - 1.6305 - 0.0)) * sino(ax, 0.036, 0.012);
			c = mix(c, vec3(0.86, 0.95, 1.0), clamp(l, 0.0, 1.0) * 0.85);
		}
		if (cortes > 0.02) {
			// fino nas pontas, aberto no meio, e uma gota que desce do primeiro
			vec2 q1 = p - vec2(-0.041, 1.611); q1 = vec2(q1.x * 0.94 + q1.y * 0.34, q1.y * 0.94 - q1.x * 0.34);
			float r1 = smoothstep(0.0, 0.0005, 0.00135 * (1.0 - pow(abs(q1.x) / 0.0165, 2.0)) - abs(q1.y)) * clamp(cortes, 0.0, 1.0);
			r1 = max(r1, smoothstep(0.0011, 0.0005, abs(p.x + 0.0445 + 0.0006 * sin(p.y * 500.0))) * step(1.6085 - 0.011 * clamp(cortes * 1.4 - 0.4, 0.0, 1.0), p.y) * step(p.y, 1.6095) * step(0.4, cortes));
			vec2 q2 = p - vec2(0.030, 1.706); q2 = vec2(q2.x * 0.80 - q2.y * 0.60, q2.y * 0.80 + q2.x * 0.60);
			float r2 = smoothstep(0.0, 0.0005, 0.0013 * (1.0 - pow(abs(q2.x) / 0.0125, 2.0)) - abs(q2.y)) * clamp(cortes - 1.0, 0.0, 1.0);
			vec2 q3 = p - vec2(0.026, 1.583); q3 = vec2(q3.x * 0.97 + q3.y * 0.22, q3.y * 0.97 - q3.x * 0.22);
			float r3 = smoothstep(0.0, 0.0005, 0.0012 * (1.0 - pow(abs(q3.x) / 0.0105, 2.0)) - abs(q3.y)) * clamp(cortes - 2.0, 0.0, 1.0);
			c = mix(c, vec3(0.50, 0.03, 0.04), max(r1, max(r2, r3)) * 0.95);
			// a pele em volta fica quente
			c = mix(c, vec3(0.95, 0.42, 0.36), 0.22 * clamp(cortes, 0.0, 1.0) * sino(p.x, -0.041, 0.015) * sino(p.y, 1.611, 0.009));
		}
		if (blood > 0.0) c = mix(c, vec3(0.55, 0.02, 0.04), smoothstep(0.0020, 0.0010, abs(p.x - 0.017 - 0.001 * sin(p.y * 400.0))) * step(1.590 - 0.030 * blood, p.y) * step(p.y, 1.591));
		if (pavor > 0.0) {
			c = mix(c, c * vec3(0.40, 0.50, 0.86), pavor * smoothstep(1.625 + 0.05 * (1.0 - pavor), 1.735, p.y) * 0.85);
			float id = floor(p.x * 105.0);
			float fim = 1.695 + 0.030 * fract(sin(id * 12.9) * 43758.5) + 0.05 * (1.0 - pavor);
			c = mix(c, vec3(0.06, 0.08, 0.28), step(abs(fract(p.x * 105.0) - 0.5), 0.13) * step(fim, p.y) * step(0.25, pavor) * 0.85);
		}
	}
	if (musc > 0.0 && rosto < 0.5 && rp.y > 0.95) {
		float ax = abs(rp.x), y = rp.y, fr = smoothstep(-0.02, 0.04, rp.z) * (1.0 - smoothstep(0.17, 0.20, ax));
		vec2 q = vec2(ax, y);
		float l = seg(q, vec2(0.012, 1.292), vec2(0.085, 1.284), 0.0060) + seg(q, vec2(0.075, 1.283), vec2(0.150, 1.330), 0.0060);
		l += 0.8 * smoothstep(0.0042, 0.0016, ax) * smoothstep(1.04, 1.07, y) * smoothstep(1.42, 1.38, y);
		l += 0.7 * (seg(q, vec2(0.004, 1.232), vec2(0.062, 1.240), 0.0046) + seg(q, vec2(0.004, 1.176), vec2(0.062, 1.180), 0.0046) + seg(q, vec2(0.004, 1.120), vec2(0.058, 1.118), 0.0042));
		l += 0.8 * seg(q, vec2(0.070, 1.262), vec2(0.078, 1.080), 0.0052) + 0.7 * seg(q, vec2(0.108, 1.090), vec2(0.056, 1.000), 0.0060);
		l += 0.6 * seg(q, vec2(0.020, 1.452), vec2(0.130, 1.466), 0.0048);
		// costas: escápula e coluna
		float co = smoothstep(-0.06, -0.10, rp.z) * (1.0 - smoothstep(0.17, 0.20, ax));
		float lc = 0.9 * smoothstep(0.0050, 0.0018, ax) * step(1.02, y) * smoothstep(1.50, 1.45, y) + 0.8 * seg(q, vec2(0.050, 1.400), vec2(0.105, 1.290), 0.0060);
		c = mix(c, c * vec3(0.72, 0.52, 0.50), clamp(l * fr + lc * co, 0.0, 1.0) * 0.55 * musc);
	}
	if (tinta_n > 0) c = tinta(c, rp, 1.0);
	if (pattern > 0.5 && pattern < 1.5) {
		// pele de pedra: placas com fenda
		vec2 q = rp.xy * 24.0 + rp.z * 13.0; vec2 ic = floor(q), fc = fract(q); float d1 = 9.0, d2 = 9.0, id = 0.0;
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); vec2 r = vec2(h2(ic + g), h2(ic + g + 17.0)); float dd = length(g + r - fc); if (dd < d1) { d2 = d1; d1 = dd; id = r.x; } else if (dd < d2) d2 = dd; }
		float face = rosto * smoothstep(0.02, 0.05, rp.z) * smoothstep(0.075, 0.055, abs(rp.x));
		c *= mix((0.86 + 0.20 * id) * mix(0.55, 1.0, smoothstep(0.02, 0.10, d2 - d1)), 1.0, face * 0.85);
	} else if (pattern > 1.5 && pattern < 2.5) {
		vec2 e = abs(fract(rp.xy * 7.0 + 0.2) - 0.5); float face = rosto * smoothstep(0.03, 0.06, rp.z);
		if (max(e.x, e.y) > 0.487 && face < 0.5) c *= 0.45;
		if (rosto > 0.5) c *= 1.0 - 0.45 * smoothstep(0.0012, 0.0006, abs(abs(rp.x) - 0.050 - 0.2 * max(1.62 - rp.y, 0.0)));
	} else if (pattern > 2.5 && pattern < 3.5) {
		vec2 k = vec2(rp.x + rp.z, rp.y) * vec2(38.0, 44.0); k.x += 0.5 * mod(floor(k.y), 2.0);
		float s = smoothstep(0.42, 0.62, length((fract(k) - vec2(0.5, 0.95)) * vec2(1.1, 1.0)));
		float on = rosto > 0.5 ? smoothstep(0.055, 0.075, abs(rp.x)) : 1.0;
		c *= 1.0 - 0.16 * s * on;
	}
	if (rosto < 0.5 && rp.y > barra && rp.y < barra_t && abs(rp.x) < 0.30) discard;
	if (gola > 0.5 && rosto < 0.5 && rp.y < 1.462 && rp.y > pano_y && abs(rp.x) < 0.145) { if (gola < 1.5 || rp.y < (rp.z > -0.03 ? 1.452 : 1.395)) discard; }
	if (rosto < 0.5 && rp.y < sola) discard;
	if (decote > 0.0 && rosto < 0.5 && rp.y > pano_y && rp.y < 1.47 && abs(rp.x) < 0.150 && (rp.z < -0.03 || abs(rp.x) > (rp.y - (1.52 - decote)) * 0.30 + 0.014)) discard;
	if (rosto < 0.5 && rp.y > 1.20 && abs(rp.x) > 0.145 && abs(rp.x) < manga_x) discard;
	if (gola > 1.5 && rosto < 0.5 && rp.y < 1.492 + 0.02 * smoothstep(0.0, -0.08, rp.z) && rp.y > 1.0 && abs(rp.x) < 0.2) c = gola_cor;
	if (couro.a > 0.0 && rp.y > 1.57) {
		float ax = abs(rp.x), z = rp.z;
		float hl = z > 0.0 ? mix(1.705, 1.748, smoothstep(0.0, 0.055, z)) + 0.10 * max(ax - 0.045, 0.0) : mix(1.592, 1.705, smoothstep(-0.050, 0.0, z));
		float k = smoothstep(hl - 0.002, hl + 0.004, rp.y) * (1.0 - step(0.079, ax) * step(rp.y, 1.695) * step(-0.078, z));
		c = mix(c, couro.rgb * (0.85 + 0.2 * h2(vec2(floor(rp.x * 700.0), floor(z * 700.0)))), k * couro.a);
	}
	if (capuz > 0.5 && rp.y > 1.50) c *= mix(vec3(1.0), vec3(0.40, 0.38, 0.48), smoothstep(-0.0015, 0.0015, rp.y - 1.674 + rp.x * 0.62) * smoothstep(1.52, 1.56, rp.y));
	vec3 em; acaba(c, NORMAL, VIEW, em);
	ALBEDO = c; EMISSION = em; ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? 0.92 : 0.50), DIFFUSE_LIGHT); }
