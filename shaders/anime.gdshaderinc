// Base dos personagens novos: luz de desenho, corpo que muda de porte, aura e clarão
#include "res://shaders/toon.gdshaderinc"
uniform vec4 glow : source_color = vec4(0.0);
uniform vec4 ki : source_color = vec4(0.0);
uniform vec4 porte = vec4(0.0);      // braço, peito, barriga, perna (metros para fora)
varying vec3 rp;                       // lugar no corpo parado, para pintura que não escorrega
float sino(float x, float c, float w) { float d = (x - c) / w; return exp(-d * d); }
float engorda(vec3 r) {
	float ax = abs(r.x);
	float bra = smoothstep(0.13, 0.22, ax) * smoothstep(1.2, 1.3, r.y);
	float mus = sino(ax, 0.32, 0.10) + 0.75 * sino(ax, 0.52, 0.09) + 0.55 * sino(ax, 0.19, 0.05);
	float ton = (1.0 - bra) * step(ax, 0.40);
	float k = porte.x * bra * mus * smoothstep(0.74, 0.62, ax);
	k += porte.y * ton * sino(r.y, 1.36, 0.10) * smoothstep(1.52, 1.44, r.y);
	k += porte.w * ton * smoothstep(1.02, 0.86, r.y) * smoothstep(0.08, 0.30, r.y) * (0.6 + 0.4 * sino(r.y, 0.75, 0.16));
	return k;
}
// debaixo do cabelo o crânio recolhe: em alguns cortes ele furava as mechas atrás
uniform float recolhe = 0.0;
vec3 cranio(vec3 r) {
	if (recolhe == 0.0) return vec3(0.0);
	return -normalize(r - vec3(0.0, 1.69, -0.03) + vec3(0.0, 0.0001, 0.0)) * recolhe * smoothstep(1.665, 1.71, r.y) * smoothstep(-0.02, -0.055, r.z);
}
// a barriga cresce do meio para fora, todas as camadas juntas: cada pano seguindo a própria dobra rasgava a boca do bolso
uniform mat3 giro_t = mat3(1.0);      // para onde o tronco está virado
vec3 barriga(vec3 r) {
	float ax = abs(r.x);
	if (porte.z == 0.0 || ax > 0.40) return vec3(0.0);
	float ton = 1.0 - smoothstep(0.13, 0.22, ax) * smoothstep(1.2, 1.3, r.y);
	float k = porte.z * 0.88 * ton * sino(r.y, 1.095, 0.17) * (0.45 + 0.75 * smoothstep(-0.10, 0.04, r.z)) * smoothstep(0.0, 0.05, 0.40 - ax);
	return giro_t * (normalize(vec3(r.x * 0.9, 0.0, r.z + 0.03) + vec3(0.0, 0.0, 0.0001)) * k);
}
// PANO QUE CEDE: o antebraço encostado empurra a roupa (e a pele) para dentro, e a beirada em volta estufa um tico
uniform int toca_n = 0;
uniform vec4 toca_a[2];      // uma ponta do antebraço, e a grossura
uniform vec3 toca_b[2];
uniform vec3 toca_f[2];      // o lado de fora do corpo, em cada braço
uniform vec4 soco = vec4(0.0);       // onde o punho entrou (no corpo parado) e quanto afundou
uniform vec3 soco_d = vec3(0.0);     // para onde ele empurra
// apertos a mais (braço cruzado): a mão no peito, a mão na manga, uma manga em cima da outra
uniform float pano = 0.0;      // 1: pano solto, que afunda e sobra em volta. 0: pele e malha colada nela (faixa, luva), que cedem juntas
uniform int aperta_n = 0;
uniform vec4 aperta_a[5];
uniform vec3 aperta_b[5];
uniform vec3 aperta_f[5];     // para que lado está quem aperta
uniform float aperta_l[5];    // quem cede: 0 o tronco, 1 o braço esquerdo, -1 o direito
varying vec3 vd;              // onde o ponto foi parar depois de ceder: as dobras saem daí
void amassa(inout vec3 v, float sobra, vec3 r, vec3 a, vec3 b, float raio, vec3 f, float maximo) {
	vec3 e = b - a;
	float k = clamp(dot(v - a, e) / dot(e, e), 0.0, 1.0);
	vec3 d = v - (a + e * k);
	float fr = dot(d, f);
	float la = length(d - f * fr);
	if (la > raio * 2.4) return;
	// a frente do pano nunca passa das costas de quem aperta
	float fundo = -sqrt(max(raio * raio - la * la, 0.0)) - 0.004;
	float beira = smoothstep(raio * 1.9, raio * 0.9, la);
	if (fr > fundo - 0.012 && fr < raio * 2.2) v += f * max(fundo - fr, -maximo) * beira * smoothstep(-0.012, 0.0, fr - fundo) * smoothstep(raio + 0.085, raio + 0.040, fr);      // cede só um tanto; barriga funda não some: quem sai é o braço
	// o pano empurrado sobra em volta: uma beirada em gomos, mais funda perto do contato
	float perto = step(abs(fr), raio * 2.0);
	float gomo = 0.55 + 0.45 * sin(k * 17.0 + dot(r, vec3(46.0, 31.0, 23.0)));
	v += f * sobra * (0.004 + 0.008 * gomo) * smoothstep(raio * 0.9, raio * 1.3, la) * smoothstep(raio * 2.2, raio * 1.3, la) * perto;
}
uniform float manga_f = 0.0;   // onde a manga acaba: por dentro dela o braço é um fio mais fino, e o músculo dobrado não fura o pano
float encolhe(vec3 r) { return r.y > 1.20 ? 0.009 * smoothstep(0.15, 0.18, abs(r.x)) * smoothstep(manga_f - 0.004, manga_f - 0.022, abs(r.x)) : 0.0; }
void cede(inout vec3 v, vec3 r, float sobra) {      // sobra: 1 no pano solto, 0 na pele (que só afunda, senão aparece por cima da manga)
	if (soco.w > 0.0) {
		vec3 q = r - soco.xyz;
		q.z *= 0.75;
		float d2 = dot(q, q);
		// o fundo acompanha o punho, a beira sobe e o resto da barriga treme atrás
		v += soco_d * soco.w * (exp(-d2 / 0.0062) - 0.22 * exp(-(sqrt(d2) - 0.135) * (sqrt(d2) - 0.135) / 0.0016));
	}
	bool manga = r.y > 1.2 && abs(r.x) > 0.17;
	if (r.y < 0.98) return;
	// pele é carne: cede menos de um dedo. E a mão nunca amassa, quem amassa é o que ela aperta
	float cede_ate = mix(0.007, 0.030, step(0.01, sobra)) * (manga ? smoothstep(0.70, 0.63, abs(r.x)) : 1.0);
	if (cede_ate <= 0.0) return;
	if (!manga) for (int i = 0; i < toca_n; i++) amassa(v, sobra, r, toca_a[i].xyz, toca_b[i], toca_a[i].w, toca_f[i], sobra > 0.01 ? 0.034 : 0.012);
	for (int i = 0; i < aperta_n; i++) {
		if (manga ? aperta_l[i] * r.x > 0.0 : aperta_l[i] == 0.0) amassa(v, sobra, r, aperta_a[i].xyz, aperta_b[i], aperta_a[i].w, aperta_f[i], cede_ate);
	}
}
// a sombra do contato e as pregas que saem dele, desenhadas ponto a ponto (a malha é larga demais para isso)
void prega_de(inout vec2 o, vec3 r, vec3 a, vec3 b, float raio, vec3 f) {      // o: distância do contato mais perto, sombra
	vec3 e = b - a;
	float l = length(e);
	float k = dot(vd - a, e) / (l * l);
	float fora = max(abs(k - 0.5) - 0.5, 0.0) * l;
	vec3 d = vd - (a + e * k);
	float fr = dot(d, f);
	float la = length(vec2(length(d - f * fr), fora));
	if (la > raio * 3.6 || abs(fr) > raio * 2.6 || la / raio > o.x) return;      // só o contato mais perto risca: dois juntos fariam um xadrez
	float perto = smoothstep(raio * 2.6, raio * 1.2, abs(fr));
	float x = k * l + la * 0.35;
	float comp = raio * (2.1 + 1.3 * sin(k * l * 41.0 + 0.6));      // cada prega tem o seu comprimento
	float risco = smoothstep(0.35, 1.0, sin(x * 118.0 + sin(x * 33.0) * 1.6)) * pow(smoothstep(comp, raio * 1.05, la), 1.5);
	o = vec2(la / raio, perto * max(smoothstep(raio * 1.45, raio * 1.0, la), risco * 0.60));
}
float pregas(vec3 r) {
	if (r.y < 0.98) return 0.0;
	bool manga = r.y > 1.2 && abs(r.x) > 0.17;
	vec2 o = vec2(99.0, 0.0);
	if (!manga) for (int i = 0; i < toca_n; i++) prega_de(o, r, toca_a[i].xyz, toca_b[i], toca_a[i].w, toca_f[i]);
	for (int i = 0; i < aperta_n; i++) if (manga ? aperta_l[i] * r.x > 0.0 : aperta_l[i] == 0.0) prega_de(o, r, aperta_a[i].xyz, aperta_b[i], aperta_a[i].w, aperta_f[i]);
	return o.y * smoothstep(0.98, 1.09, r.y);
}
uniform float bufa = 0.0;             // calça larga: estufa e fecha no tornozelo
uniform float bainha = 0.2;
float estufa(vec3 r) { return bufa * smoothstep(bainha - 0.01, bainha + 0.13, r.y) * smoothstep(0.90, 0.66, r.y) * (0.80 + 0.35 * sino(r.y, bainha + 0.20, 0.14)); }
// molde: cada rosto com o seu olho, nariz, boca, queixo e orelha
uniform vec4 m_olho = vec4(1.0, 1.0, 0.0, 0.0);   // largura, altura, inclinação, distância
uniform vec4 m_face = vec4(0.0);                   // bochecha, maxilar, queixo (desce), largura do queixo
uniform vec4 m_nariz = vec4(1.0, 1.0, 0.0, 0.0);  // largura, comprimento, ponta para fora, altura
uniform vec4 m_boca = vec4(1.0, 0.0, 0.0, 0.0);   // largura, altura, lábio
uniform float m_orelha = 0.0;                      // ponta
uniform float m_olho_y = 0.0;
// boca torta: x puxa para o lado, y levanta o canto daquele lado (e abaixa um pouco o outro), z leva o queixo junto
uniform vec3 m_torta = vec3(0.0);
vec3 molda(vec3 r) {
	vec3 d = vec3(0.0); float ax = abs(r.x), sg = sign(r.x);
	float fr = smoothstep(-0.015, 0.03, r.z);
	vec2 o = vec2(ax - 0.0345, r.y - 1.650);
	float mo = exp(-dot(o * vec2(24.0, 36.0), o * vec2(24.0, 36.0))) * fr;
	vec2 oo = o * m_olho.xy; float ct = cos(m_olho.z), st = sin(m_olho.z);
	oo = vec2(oo.x * ct - oo.y * st, oo.x * st + oo.y * ct) + vec2(m_olho.w, m_olho_y);
	d.xy += vec2(sg * (oo.x - o.x), oo.y - o.y) * mo;
	d.x += sg * (m_face.x * sino(r.y, 1.615, 0.020) * smoothstep(0.02, 0.05, ax) + m_face.y * sino(r.y, 1.588, 0.020) * smoothstep(0.012, 0.045, ax)) * smoothstep(-0.06, 0.0, r.z);
	float q = smoothstep(1.596, 1.560, r.y) * smoothstep(-0.02, 0.03, r.z);
	d.y -= m_face.z * q; d.x += sg * m_face.w * q * smoothstep(0.0, 0.012, ax);
	float mn = exp(-dot(vec2(r.x, r.y - 1.621) * vec2(70.0, 45.0), vec2(r.x, r.y - 1.621) * vec2(70.0, 45.0))) * fr;
	d.x += r.x * (m_nariz.x - 1.0) * mn; d.y += (r.y - 1.632) * (m_nariz.y - 1.0) * mn + m_nariz.w * mn; d.z += m_nariz.z * mn;
	float mb = exp(-dot(vec2(r.x, r.y - 1.591) * vec2(38.0, 70.0), vec2(r.x, r.y - 1.591) * vec2(38.0, 70.0))) * fr;
	d.x += r.x * (m_boca.x - 1.0) * mb; d.y += m_boca.y * mb; d.z += m_boca.z * mb;
	if (m_torta != vec3(0.0)) {
		float bt = exp(-dot(vec2(r.x * 30.0, (r.y - 1.590) * 46.0), vec2(r.x * 30.0, (r.y - 1.590) * 46.0))) * fr;
		float la = r.x * sign(m_torta.x + 0.000001);
		d.x += m_torta.x * bt;
		d.y += m_torta.y * bt * (smoothstep(-0.002, 0.018, la) - 0.45 * smoothstep(0.002, -0.018, la));
		d.z -= 0.35 * abs(m_torta.x) * bt * smoothstep(0.0, 0.02, la);      // o canto puxado encosta no dente
		d.x += m_torta.z * smoothstep(1.592, 1.562, r.y) * smoothstep(-0.03, 0.03, r.z);
	}
	if (m_orelha > 0.0) {
		float e = smoothstep(0.076, 0.094, ax) * step(r.y, 1.70) * step(r.z, 0.02) * smoothstep(1.625, 1.672, r.y);
		d += vec3(sg * 0.055, 0.040, -0.030) * m_orelha * e * e;
	}
	return d;
}
// expressão do rosto: cada linha da imagem é uma expressão, cada coluna um ponto. Só as que estão ligadas entram na conta.
// (o caminho do motor passa por um recurso que algumas placas erram, e o rosto escorria)
uniform sampler2D formas : filter_nearest, repeat_disable;
uniform int forma_n = 0;
uniform int forma_b = 0;
uniform vec2 forma_w[10];
void expressa(inout vec3 v, inout vec3 n, int id) {
	if (forma_n < 1) return;
	for (int i = 0; i < forma_n; i++) {
		ivec2 c = ivec2(forma_b + id, int(forma_w[i].x + 0.5) * 2);
		v += texelFetch(formas, c, 0).xyz * forma_w[i].y;
		n += texelFetch(formas, c + ivec2(0, 1), 0).xyz * forma_w[i].y;
	}
	n = normalize(n);
}
// TINTA NA PELE E EMBLEMA NO PANO: até 6 desenhos, cada um no seu lugar do corpo parado
uniform sampler2D tinta_tex : filter_linear, repeat_disable;
uniform int tinta_n = 0;
uniform vec4 tinta_a[6];     // desenho, lugar, tamanho, giro
uniform vec4 tinta_c[6];     // cor e força
vec3 tinta(vec3 c, vec3 r, float pele) {
	float ax = abs(r.x);
	for (int i = 0; i < tinta_n; i++) {
		int o = int(tinta_a[i].y + 0.5); int id = int(tinta_a[i].x + 0.5);
		vec2 q = vec2(9.0); float raio = 0.05; float volta = 0.0;
		float ve = 1.0;
		if (o <= 4) {
			q = r.xy - (o == 1 ? vec2(0.078, 1.345) : (o == 2 ? vec2(-0.078, 1.345) : (o == 3 ? vec2(0.0, 1.335) : vec2(0.0, 1.13))));
			raio = o <= 2 ? 0.052 : 0.085; ve = smoothstep(-0.035, -0.015, r.z) * step(ax, 0.185) * step(1.0, r.y);
		} else if (o <= 6) {
			q = vec2(-r.x, r.y - (o == 5 ? 1.305 : 1.09)); raio = o == 5 ? 0.125 : 0.07; ve = smoothstep(-0.025, -0.05, r.z) * step(ax, 0.185) * step(0.99, r.y);
		} else if (o <= 12) {
			bool esq = o == 7 || o == 9 || o == 11; float cx = o <= 8 ? 0.225 : (o <= 10 ? 0.335 : 0.535);
			ve = step(1.2, r.y) * step(0.165, ax) * (esq == (r.x > 0.0) ? 1.0 : 0.0);
			float g = atan(r.z + 0.035, r.y - 1.42); volta = g;
			q = vec2((esq ? -g : g) * 0.045, cx - ax); raio = o <= 8 ? 0.050 : 0.042;
		} else if (o == 13) { q = vec2(-r.x, r.y - 1.478); raio = 0.026; ve = smoothstep(-0.03, -0.045, r.z) * step(1.44, r.y) * step(r.y, 1.53); }
		else { float lx = r.x * (o == 14 ? 1.0 : -1.0) - 0.105; q = vec2(lx * (o == 14 ? 1.0 : -1.0), r.y - 0.33); raio = 0.045; ve = step(0.1, r.y) * step(r.y, 0.6) * step(-0.09, lx) * smoothstep(-0.05, -0.03, r.z); }
		if (ve < 0.01) continue;
		raio *= tinta_a[i].z;
		float s = sin(tinta_a[i].w), k = cos(tinta_a[i].w);
		q = vec2(q.x * k - q.y * s, q.x * s + q.y * k) / raio;
		if (id >= 48 && id < 56) {     // faixa: dá a volta inteira, sem emenda
			if (o >= 7 && o <= 12 && abs(s) < 0.1) q.x = volta / 6.2831853 * max(floor(0.2827 / (2.0 * raio) + 0.5), 1.0) * 2.0;
			q.x = fract(q.x * 0.5 + 0.5) * 1.96 - 0.98;
		}
		if (max(abs(q.x), abs(q.y)) > 0.99) continue;
		vec2 uv = (vec2(float(id % 8), float(id / 8)) + vec2(q.x, -q.y) * 0.496 + 0.5) / 8.0;
		float m = smoothstep(0.44, 0.54, textureLod(tinta_tex, uv, 0.0).r) * ve * tinta_c[i].a;
		c = mix(c, pele > 0.5 ? tinta_c[i].rgb * (0.70 + 0.30 * c) : tinta_c[i].rgb, m);
	}
	return c;
}
void acaba(inout vec3 c, vec3 n, vec3 v, out vec3 em) {
	// cor clara demais estoura no sol e perde o volume
	c *= 1.0 - 0.15 * smoothstep(0.62, 1.0, dot(c, vec3(0.30, 0.55, 0.15)));
	c = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(n, v), 0.0), 2.0);
	// um resto de luz sempre na pessoa: no entardecer o rosto não some
	em = c * 0.085 + glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
}
