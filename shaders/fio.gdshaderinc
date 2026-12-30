// GRAMA FIO POR FIO: cada fio é uma tira de verdade, sem imagem nem recorte. A malha só diz onde o fio nasce, para onde olha
// e em que altura dele está este ponto; a forma, a curva e o vento são contas daqui
#include "res://shaders/luz.gdshaderinc"
uniform float molha = 0.0;        // capim molhado escurece
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 who;               // o herói: afasta o capim com o corpo
uniform vec3 anda;              // para onde e quão depressa ele vai: deita o capim atrás
uniform vec3 raio = vec3(0.0, 9.0, 17.0);      // esta camada vai de x a z; y é onde ela já está inteira
uniform float gust = 1.0;       // força do vento: sobe com o tempo fechando
uniform vec2 sopro = vec2(0.89, 0.45);          // para onde sopra
uniform float green = 1.0;
uniform vec2 offset;
uniform vec4 trilha[2];
uniform int trilhas = 0;
#ifdef SOLTA
#include "res://shaders/nublado.gdshaderinc"
#else
uniform float n_aqui = 1.0;     // sombra da nuvem onde ele está: em vinte metros ela não muda
#endif
varying mediump vec3 cor;
varying mediump vec3 vn;
varying mediump float up;
varying mediump float amb_k;
void vertex() {
	vec3 raiz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = UV.y;              // 0 no pé, 1 na ponta
	float r = UV2.x;             // sorteio deste fio
	float d = distance(raiz, CAMERA_POSITION_WORLD);
	float dh = length(raiz.xz - who.xz);
	vec2 p = raiz.xz + offset;
	// altura: cada fio a sua; na beira da camada ele encolhe até sumir, sem aparecer de repente
	float alto = length(MODEL_MATRIX[1].xyz) * UV2.y;
	alto *= smoothstep(raio.z, raio.z * 0.72, dh) * smoothstep(raio.x - 0.01, raio.y, dh);
	alto *= smoothstep(0.5, 1.7, d);
	if (alto < 0.004) {      // fio que não aparece (longe demais, ou quem cuida dele é a outra camada): nem faz o resto da conta
		VERTEX = vec3(0.0, 0.0, 10.0);
		cor = vec3(0.0); vn = vec3(0.0, 1.0, 0.0); up = 0.0; amb_k = 0.0;
	} else {
#ifndef SOLTA
	for (int i = 0; i < trilhas; i++) {
		vec2 ab = trilha[i].zw - trilha[i].xy;
		float l = length(ab);
		vec2 u = ab / max(l, 1.0);
		vec2 q = raiz.xz - trilha[i].xy;
		float s = dot(q, u);
		if (s < 0.0 || s > l) continue;
		float fim = smoothstep(0.0, 60.0, s) * smoothstep(0.0, 60.0, l - s);
		alto *= smoothstep(1.5, 2.9, abs(dot(q, vec2(-u.y, u.x)) - (sin(s * 0.021 + l * 0.37) * 7.0 + sin(s * 0.057 + l) * 3.0) * fim));
	}
#endif
	// VENTO: a rajada é uma onda que atravessa o campo; dentro dela cada fio treme no seu tempo
	float onda = textureLod(grain, p * 0.011 - sopro * TIME * 0.055, 0.0).r;
	float miudo = textureLod(grain, p * 0.047 - sopro * TIME * 0.12, 0.0).r;
	float forca = (0.10 + smoothstep(0.34, 0.66, onda) * 0.95 + (miudo - 0.5) * 0.55) * gust;
	float treme = sin(TIME * (3.1 + 2.6 * r) + r * 40.0 + p.x * 1.3) * (0.05 + 0.13 * abs(forca));
	vec2 frente = NORMAL.xz;     // para onde o fio já cai sozinho
	vec2 cai = frente * (0.22 + 0.75 * fract(r * 7.31)) + sopro * forca + vec2(-sopro.y, sopro.x) * treme;
	// o corpo abre caminho e o capim deita para o lado em que ele passou
	float perto = smoothstep(1.15, 0.20, dh) * smoothstep(1.5, 0.3, abs(who.y - raiz.y));
	cai += ((raiz.xz - who.xz) / max(dh, 0.05) * 1.5 + anda.xz * 0.12) * perto;
	float a = length(cai);
	float ang = min(a, 2.2) / (1.0 + 0.42 * a);      // deita, mas nunca vira do avesso
	vec2 dir = cai / max(a, 0.001);
	// arco: a curva cresce para a ponta e o comprimento do fio não muda
	float w1 = ang * t * 0.75;
	vec3 eixo = vec3(dir.x * sin(w1), cos(w1), dir.y * sin(w1));
	vec3 w = raiz + eixo * alto * t;
	// largura: afina para a ponta. De longe engorda até um ponto da tela, senão pisca
	vec3 olha = normalize(CAMERA_POSITION_WORLD - raiz);
	vec2 lado = normalize(mix(vec2(-frente.y, frente.x), vec2(-olha.z, olha.x) * sign(dot(vec2(-frente.y, frente.x), vec2(-olha.z, olha.x)) + 0.0001), 0.55));
	float larg = max(0.0135 + 0.0085 * fract(r * 3.7), d * 0.0026) * (1.0 - 0.80 * t * t) * step(0.01, alto);
	w.xz += lado * UV.x * larg;
	up = t;
	// cor: pé escuro, ponta clara; um fio puxa para o amarelo, outro para o azul; o seco aparece aqui e ali
	vec3 c = COLOR.rgb * COLOR.rgb;
	c = mix(c, relva(c), green);
	c *= mix(vec3(0.78, 0.92, 0.88), vec3(1.26, 1.10, 0.80), fract(r * 5.13));
	float seco = step(0.965, fract(r * 11.7)) * green;
	c = mix(c, vec3(dot(c, vec3(0.4, 0.5, 0.1))) * vec3(1.55, 1.25, 0.66), seco);
	c *= mix(0.40, 1.30, t);
	c *= 1.0 + 0.50 * smoothstep(0.45, 0.85, forca) * t * t;      // a rajada vira o fio e mostra o lado claro: é a onda prateada que corre no campo
#ifdef SOLTA
	c *= mix(vec3(0.46, 0.52, 0.62), vec3(1.0), nublado(raiz)) * vec3(0.72, 0.74, 0.62);
#else
	c *= mix(vec3(0.46, 0.52, 0.62), vec3(1.0), n_aqui);
#endif
	// flor: na ponta de um fio ou outro das moitas que dão flor
	float flor = step(0.5, COLOR.a) * step(0.90, fract(r * 17.3)) * smoothstep(0.80, 0.92, t);
	c = mix(c, fract(r * 23.0) > 0.5 ? vec3(0.85, 0.80, 0.74) : vec3(0.95, 0.62, 0.12), flor * 0.45);
	cor = c;
	amb_k = mix(0.60, 1.20, t);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	vec3 n = normalize(vec3(frente.x * 0.35 + dir.x * ang * 0.4, 1.0, frente.y * 0.35 + dir.y * ang * 0.4));
	vn = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	}
}
void fragment() {
	NORMAL = vn;
	vec3 cr = cor * mix(vec3(1.0), vec3(0.66, 0.72, 0.62), molha);
	ALBEDO = cr;
	EMISSION = cr * ambient(1.0) * amb_k;
	ROUGHNESS = 1.0;
}
void light() {
	mediump float a = mix(0.15, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
	mediump float k = max(dot(-VIEW, LIGHT), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * (clamp(dot(normalize(NORMAL), LIGHT) * 0.8 + 0.2, 0.0, 1.0) * 0.80 + k * k * k * 0.7 * up) * a;      // contra o sol a ponta acende
}
