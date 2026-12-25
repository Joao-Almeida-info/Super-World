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
	float frente = smoothstep(-0.10, 0.04, r.z);
	float k = porte.x * bra * mus * smoothstep(0.74, 0.62, ax);
	k += porte.y * ton * sino(r.y, 1.36, 0.10) * smoothstep(1.52, 1.44, r.y);
	k += porte.z * ton * sino(r.y, 1.08, 0.15) * (0.45 + 0.75 * frente) * smoothstep(0.0, 0.05, 0.40 - ax);
	k += porte.w * ton * smoothstep(1.02, 0.86, r.y) * smoothstep(0.08, 0.30, r.y) * (0.6 + 0.4 * sino(r.y, 0.75, 0.16));
	return k;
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
void acaba(inout vec3 c, vec3 n, vec3 v, out vec3 em) {
	// cor clara demais estoura no sol e perde o volume
	c *= 1.0 - 0.15 * smoothstep(0.62, 1.0, dot(c, vec3(0.30, 0.55, 0.15)));
	c = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(n, v), 0.0), 2.0);
	// um resto de luz sempre na pessoa: no entardecer o rosto não some
	em = c * 0.085 + glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
}
