#include "res://shaders/luz.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chao_l : filter_linear_mipmap, repeat_enable;      // o mesmo desenho, com a leitura simples: a caprichada (várias amostras no chão rasante) fica para onde o olho vê o miúdo
uniform float fino = 1.0;
uniform float calm = 0.0;
uniform float fancy = 0.0;
uniform vec2 offset;
uniform vec3 soil_p : source_color = vec3(0.46, 0.35, 0.24);
uniform float green_p = 1.0;       // quanto o planeta tem mato
uniform float snow_p = 0.0;        // neve: relevo macio, quase sem contraste
uniform vec3 hole = vec3(0.0, 0.0, -1.0);
uniform vec4 trilha[6];           // estradas perto: começo e fim
uniform int trilhas = 0;
uniform vec3 rocha : source_color = vec3(0.56, 0.46, 0.38);
uniform vec3 pico : source_color = vec3(0.96, 0.97, 1.0);
uniform vec3 copa : source_color = vec3(0.20, 0.45, 0.20);
#ifdef SEMLUZ
// O motor refaz a luz e a névoa em cada ponto da tela. No chão as duas mudam devagar: aqui o vértice resolve,
// com a mesma conta, e no ponto só entra a lâmpada de quem estiver perto (aura, lanterna)
uniform vec3 sol_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sol_cor = vec3(1.0);           // já com a força, em luz linear
uniform vec3 nev_cor = vec3(0.7);
uniform vec4 nev = vec4(0.0003, 0.0, 0.0, 0.0);    // densidade, altura, densidade da altura, clarão do sol
uniform vec3 nev_sol = vec3(0.0);
uniform int luz_n = 0;
uniform vec4 luz_p[2];
uniform vec4 luz_c[2];                      // cor, e a queda com a distância
varying mediump vec4 nevoa;
varying mediump vec3 sol_v;
varying vec3 pos_w;
// o motor lê a cor como "de tela" e soma a luz em conta linear: aqui a soma é a mesma, e a volta também
vec3 reta(vec3 x) { return x * (x * (x * 0.305306 + 0.682171) + 0.0125229); }
vec3 junta(vec3 sombra, vec3 c, vec3 sol) {
	// a névoa entra aqui, na conta linear: é onde o motor a somaria
	return max(1.055 * pow(max(mix(reta(sombra) + reta(c) * sol, nevoa.rgb, nevoa.a), vec3(0.0)), vec3(0.416667)) - 0.055, vec3(0.0));
}
vec3 lampadas(vec3 n) {
	vec3 r = vec3(0.0);
	for (int i = 0; i < luz_n; i++) {
		vec3 d = luz_p[i].xyz - pos_w;
		float l = length(d), a = l / luz_p[i].w;
		a *= a; a *= a;
		a = max(1.0 - a, 0.0);
		a = a * a * pow(max(l, 0.0001), -luz_c[i].w);
		r += luz_c[i].rgb * clamp(dot(n, d / max(l, 0.001)) * 0.9 + 0.1, 0.0, 1.0) * smoothstep(0.02, 0.9, a);
	}
	return r;
}
#endif
#include "res://shaders/frio.gdshaderinc"
#define MOLHA_SO
#include "res://shaders/molhado.gdshaderinc"
varying mediump vec2 frio_v;       // quanto é neve, quanto é mato
#define snow frio_v.x
#ifdef SEMLUZ
#define NEVE_K 0.66      // sem o passe de sombra o motor soma a luz do sol mais fraca: a neve ficava cinza
#else
#define NEVE_K 0.50
#endif
#define green frio_v.y
#define soil mix(soil_p, vec3(0.70, 0.78, 0.88), frio_v.x)
varying vec2 wp;
varying vec3 nw;
varying vec2 sp;
varying float wy;
varying float slope;
#include "res://shaders/nublado.gdshaderinc"
varying mediump float sombra_n;
varying mediump float mac_g;
varying float via_d;
varying mediump vec4 t3;          // o desenho graúdo muda em dezenas de metros: um valor por vértice basta
varying vec2 uv2;
varying vec2 uv1;
varying mediump vec3 base;       // a cor do lugar
varying mediump vec3 mato;       // e a mesma cor já de mato
varying mediump vec3 sombra_c;   // sombra da nuvem, já em cor
varying mediump vec3 pedra_v;
varying mediump float alto_v;    // na serra, quanto a inclinação deixa a pedra aparecer
varying mediump vec3 amb_v;      // luz do céu e do chão
varying mediump vec4 longe_v;    // perto, miúdo que some, graúdo que entra, contraste
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = w.xz + offset;
	frio_v.x = max(snow_p, gelo(w.xz));
	frio_v.y = green_p * (1.0 - frio_v.x);
	sp = w.xz;
	wy = w.y;
	nw = normalize(NORMAL);
	slope = nw.y;
#ifdef T_NUB
	sombra_n = 0.8;
#else
	sombra_n = nublado(w);
#endif
#ifdef T_VTX
	mac_g = 0.14;
#else
	mac_g = textureLod(chao_l, vec2(wp.x * 0.81 - wp.y * 0.59, wp.x * 0.59 + wp.y * 0.81) * 0.0017, 0.0).a * 0.32;
#endif
	via_d = 99.0;
#ifndef SIMPLES
	for (int i = 0; i < trilhas; i++) {
		vec2 ab = trilha[i].zw - trilha[i].xy;
		float l = length(ab);
		vec2 u = ab / max(l, 1.0);
		vec2 r = sp - trilha[i].xy;
		float s = clamp(dot(r, u), 0.0, l);
		float fim = smoothstep(0.0, 60.0, s) * smoothstep(0.0, 60.0, l - s);
		vec2 q = r - u * s;
		via_d = min(via_d, length(q - vec2(-u.y, u.x) * (sin(s * 0.021 + l * 0.37) * 7.0 + sin(s * 0.057 + l) * 3.0) * fim));
	}
#endif
#ifdef T_VTX
	t3 = vec4(0.4);
#else
	t3 = textureLod(chao_l, vec2(wp.x * 0.92 + wp.y * 0.39, wp.y * 0.92 - wp.x * 0.39) * 0.0067, 3.0);
#endif
	uv2 = vec2(wp.x * 0.60 - wp.y * 0.80, wp.x * 0.80 + wp.y * 0.60) * 0.0571 + (t3.rg - 0.35) * 0.20;
	uv1 = vec2(wp.x * 0.96 - wp.y * 0.28, wp.x * 0.28 + wp.y * 0.96) * 0.3125;
	base = COLOR.rgb * COLOR.rgb;
	mato = mix(base, relva(base), green * smoothstep(-0.06, 0.02, base.g - base.r));
	base = mix(base, mix(vec3(dot(base, vec3(0.36, 0.5, 0.14))), base, 0.66) * vec3(1.0, 1.06, 1.10), (1.0 - green) * (1.0 - snow));
	mato = mix(mato, mix(vec3(dot(mato, vec3(0.36, 0.5, 0.14))), mato, 0.66) * vec3(1.0, 1.06, 1.10), (1.0 - green) * (1.0 - snow));
	float cam = distance(w, CAMERA_POSITION_WORLD);
	longe_v = vec4(1.0 - smoothstep(8.0, 60.0, cam), smoothstep(25.0, 120.0, cam), smoothstep(110.0, 520.0, cam) * 0.85, mix(1.0, 0.45, smoothstep(120.0, 900.0, cam)) * (1.0 - 0.5 * calm));
	sombra_c = mix(vec3(0.42, 0.48, 0.60), vec3(1.0), mix(sombra_n, 0.80, smoothstep(350.0, 1000.0, cam) * 0.75));
	amb_v = ambient(nw.y);
	alto_v = smoothstep(1.02, 0.90, slope);
	pedra_v = rocha * rocha;
	pedra_v = mix(vec3(dot(pedra_v, vec3(0.36, 0.5, 0.14))), pedra_v, 0.42) * vec3(0.94, 0.90, 0.88);
#ifdef SIMPLES
	if (snow > 0.0) mato = mix(mato, mix(mato, vec3(0.80, 0.85, 0.92), 0.55) * NEVE_K, snow);
#endif
#ifdef SEMLUZ
	pos_w = w;
	sol_v = sol_cor * clamp(dot(nw, sol_dir) * 0.9 + 0.1, 0.0, 1.0);
	vec3 vv = (w - CAMERA_POSITION_WORLD) / max(cam, 0.01);
	float fa = 1.0 - exp(min(0.0, -cam * nev.x));
	if (abs(nev.z) >= 0.0001) fa = max(fa, 1.0 - exp(min(0.0, (w.y - nev.y) * nev.z)));
	nevoa = vec4(nev_cor + nev_sol * pow(max(dot(vv, sol_dir), 0.0), 8.0), fa);
#endif
}
#ifdef SIMPLES
// campo comum: longe de estrada, praia, serra e barranco. Aqui a conta é a de cima com esses trechos valendo zero
void fragment() {
#ifdef T_TEX
	mediump vec4 t2 = vec4(0.42, 0.38, 0.30, 0.45);
	mediump vec4 t1 = t2;
#elif defined(T_BIAS)
	mediump vec4 t2 = texture(chao_l, uv2);
	mediump vec4 t1 = t2;
	if (longe_v.y < 0.98) t1 = mix(texture(chao_l, uv1), t2, longe_v.y);
#else
	mediump vec4 t2 = texture(chao_l, uv2, -0.5);
	mediump vec4 t1 = t2;
	if (longe_v.y < 0.98) t1 = mix(texture(chao_l, uv1, -0.5), t2, longe_v.y);
#endif
	t2 = mix(t2, t3, longe_v.z);
	mediump float mac = t3.a * 0.40 + t2.a * 0.28 + mac_g;
	mediump float bare = smoothstep(0.72, 0.90, mac + (t2.g - 0.5) * 0.35) * green;
	mediump vec3 c = mix(mato, soil * soil * 1.15, bare * 0.72);
	mediump float mata = smoothstep(0.24, 0.80, COLOR.a + (t2.a - 0.5) * 0.9) * green;
	c *= 1.0 - mata * vec3(0.154, 0.187, 0.22);
	mediump float dd = mix(t2.g, t1.g, 0.35 + 0.35 * longe_v.x);
	mediump float dg = mix(dd, mix(t2.r, t1.r, 0.30 + 0.45 * longe_v.x), smoothstep(0.2, 0.9, green));
	mediump float h = mix(dg, dd, bare);
	c *= mix(1.0, mix(0.60 + 0.92 * dg, 0.74 + 0.52 * dd, bare), (1.0 - 0.72 * snow) * longe_v.w);
	// ladeira: a pedra começa a aparecer pelo desenho, sem as leituras do paredão
	mediump float rock = 1.0 - smoothstep(0.74, 0.88, slope + (t2.b - 0.5) * 0.16);
	if (wy > 55.0) rock = max(rock, smoothstep(105.0, 185.0, wy + (mac - 0.5) * 90.0 + (t3.b - 0.5) * 40.0) * alto_v);
	c = mix(c, pedra_v * (0.30 + 1.45 * mix(t2.b, t1.b, 0.30 + 0.30 * longe_v.x)), rock);
	c *= mix(vec3(0.80, 0.90, 0.86), vec3(1.20, 1.10, 0.92), smoothstep(0.25, 0.75, mac));
	c *= sombra_c;
	if (molha > 0.01) c = encharca(c, 0.72 * (1.0 - snow));
#ifdef SEMLUZ
	mediump vec3 sol = sol_v;
	if (luz_n > 0) sol += lampadas(nw);
#ifdef T_COR
	ALBEDO = c * (amb_v + sol);
#else
	ALBEDO = junta(c * amb_v * (0.85 + 0.45 * h), c, sol);
#endif
#ifdef T_PLANO
	ALBEDO = mato;
#endif
#else
	ALBEDO = c;
	EMISSION = c * amb_v * (0.85 + 0.45 * h);
	ROUGHNESS = 1.0;
#endif
}
#else
void fragment() {
	float cam = length(VERTEX);
	mediump float near = longe_v.x;
	mediump vec4 t2 = texture(chao_l, uv2, -0.5);
	mediump vec4 t1 = t2;
	if (longe_v.y < 0.98) t1 = mix(texture(chao_l, uv1, -0.5), t2, longe_v.y);
	t2 = mix(t2, t3, longe_v.z);
	mediump float mac = t3.a * 0.40 + t2.a * 0.28 + mac_g;
	mediump float alta = 0.0;
	if (wy > 55.0) alta = smoothstep(105.0, 185.0, wy + (mac - 0.5) * 90.0 + (t3.b - 0.5) * 40.0) * smoothstep(1.02, 0.90, slope);
	mediump float rock = max(1.0 - smoothstep(0.74, 0.88, slope + (t2.b - 0.5) * 0.16), alta);
	mediump float sand = 0.0;
	if (wy < 7.0) sand = 1.0 - smoothstep(2.0, 5.2, wy + (mac - 0.5) * 2.5);
	mediump float limpo = (1.0 - rock) * (1.0 - sand);
	mediump float bare = smoothstep(0.72, 0.90, mac + (t2.g - 0.5) * 0.35) * green * (1.0 - sand) * (1.0 - alta);
	mediump vec3 c = mix(base, mato, limpo);
	if (sand > 0.0) c = mix(c, mix(vec3(dot(c, vec3(0.36, 0.5, 0.14))) * vec3(1.20, 1.0, 0.74), c, 0.15) * 0.78 * mix(0.50, 1.0, smoothstep(0.1, 1.5, wy + (mac - 0.5) * 0.8)), sand * step(0.5, green));
	c = mix(c, soil * soil * 1.15, bare * 0.72 * (1.0 - rock));
	mediump float via = 0.0, sulco = 0.0;
	if (via_d < 12.0) {
		for (int i = 0; i < trilhas; i++) {
			vec2 ab = trilha[i].zw - trilha[i].xy;
			float l = length(ab);
			vec2 u = ab / max(l, 1.0);
			vec2 r = sp - trilha[i].xy;
			float s = dot(r, u);
			if (s < 0.0 || s > l) continue;
			float fim = smoothstep(0.0, 60.0, s) * smoothstep(0.0, 60.0, l - s);
			float d = abs(dot(r, vec2(-u.y, u.x)) - (sin(s * 0.021 + l * 0.37) * 7.0 + sin(s * 0.057 + l) * 3.0) * fim);
			float b = 1.0 - smoothstep(1.35, 2.15, d + (t2.a - 0.5) * 1.6 + (t1.g - 0.5) * 0.5);
			via = max(via, b);
			sulco = max(sulco, (1.0 - smoothstep(0.10, 0.42, abs(d - 0.72))) * b);
		}
		via *= limpo * (1.0 - 0.45 * snow);
		bare = max(bare, via);
		c = mix(c, soil * soil * mix(1.35, 0.85, sulco), via * mix(0.80, 0.55, snow));
	}
	mediump float longe = 0.0;
	if (COLOR.a > 0.01) {
		mediump float mata = smoothstep(0.24, 0.80, COLOR.a + (mix(t2.a, t3.g, smoothstep(200.0, 600.0, cam)) - 0.5) * 0.9) * limpo * green;
		longe = smoothstep(260.0, 460.0, cam) * mata;
		c *= mix(vec3(1.0), vec3(0.72, 0.66, 0.60), mata * (1.0 - longe) * 0.55);
		c = mix(c, relva(copa * copa) * (0.35 + t2.g), longe * 0.50);
	}
	mediump float dd = mix(t2.g, t1.g, 0.35 + 0.35 * near);
	mediump float dg = mix(dd, mix(t2.r, t1.r, 0.30 + 0.45 * near), smoothstep(0.2, 0.9, green));
	mediump float dr = mix(t2.b, t1.b, 0.30 + 0.30 * near);
	float r_big = 0.5, r_mid = dr, r_fin = 0.5;
	mediump vec3 rc = rocha * rocha;
	if (rock > 0.05) {
		// um lado só por ponto: a emenda segue o desenho da pedra e não aparece, e custa um terço
		float gr = (t2.b - 0.5) * 0.24;
		vec2 a = slope + gr * 0.5 > 0.76 ? wp : (abs(nw.x) - abs(nw.z) + gr > 0.0 ? vec2(wy * 0.72 + wp.x * 0.22, wp.y) : vec2(wy * 0.72 + wp.y * 0.22, wp.x));
		r_big = texture(chao_l, a.yx * 0.0040).b;
		r_mid = cam < 1800.0 ? texture(chao_l, a * 0.0230).b : 0.5;      // além disso o médio já virou cinza no mipmap
		if (cam < 150.0) r_fin = mix(texture(chao_l, a * 0.145).b, 0.5, smoothstep(50.0, 150.0, cam));
		dr = r_big * 0.34 + r_mid * 0.42 + r_fin * 0.24;
		float bed = texture(grain, vec2(wy * 0.013 + r_big * 0.10, 0.37)).r;
		rc = mix(vec3(dot(rc, vec3(0.36, 0.5, 0.14))), rc, 0.42);
		rc *= mix(vec3(0.82, 0.88, 0.96), vec3(1.12, 1.00, 0.88), smoothstep(0.36, 0.62, bed)) * 0.95;
		c = mix(c, rc, rock);
	}
	mediump float h = mix(mix(dg, dd, max(sand, bare)), dr, rock);
	if (snow > 0.0) {
		c = mix(c, mix(c, vec3(0.80, 0.85, 0.92), 0.55) * NEVE_K, snow * (1.0 - rock));
		c *= mix(vec3(1.0), mix(vec3(0.80, 0.84, 0.90), vec3(0.50, 0.55, 0.64), sulco), via * snow);
	}
	mediump float soft = (1.0 - 0.72 * snow * (1.0 - rock)) * longe_v.w;
	mediump float k = mix(mix(0.60 + 0.92 * dg, 0.74 + 0.52 * dd, max(sand, bare)), 0.30 + 1.45 * dr, rock);
	c *= mix(1.0, k, max(soft, rock * 0.85));
	c *= mix(vec3(0.80, 0.90, 0.86), vec3(1.20, 1.10, 0.92), smoothstep(0.25, 0.75, mac));
	c *= mix(vec3(0.42, 0.48, 0.60), vec3(1.0), mix(sombra_n, 0.80, smoothstep(350.0, 1000.0, cam) * 0.75));
	vec3 n = normalize(NORMAL);
	if (rock > 0.02) {
		float metros = r_big * 22.0 * smoothstep(180.0, 1100.0, cam) + r_mid * (0.9 * smoothstep(12.0, 70.0, cam) + 3.2 * smoothstep(70.0, 700.0, cam)) + r_fin * 0.12;      // de perto o grande não entra: ampliado, ele vira degrau
		n = bump(n, VERTEX, metros, rock * (0.55 + 0.45 * fancy));
		n = normalize(mix(n, normalize(NORMAL), 0.22));
	}
	if (cam > 270.0) {
		mediump float campo = smoothstep(260.0, 800.0, cam) * (1.0 - rock) * (1.0 - longe) * (1.0 - 0.6 * snow);
		n = bump(n, VERTEX, t3.g * 16.0 + t3.a * 14.0, campo * 0.55);
		c *= mix(1.0, mix(0.66, 1.06, smoothstep(0.24, 0.62, t3.g)), campo * (1.0 - 0.5 * sand) * (0.35 + 0.65 * green));
		if (longe > 0.02) n = bump(n, VERTEX, t2.g * 7.0, longe);
	}
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// neve de cume: deita onde a pedra deixa, escorre pelas fendas e não segura em parede
	if (wy > 130.0) {
		vec3 n0 = n;
		mediump float ne = smoothstep(0.0, 46.0, wy - 232.0 + (r_big - 0.5) * 120.0 + (mac - 0.5) * 70.0) * smoothstep(0.52, 0.80, mix(slope, wn.y, 0.60 * smoothstep(90.0, 600.0, cam)) + (r_mid - 0.5) * 0.30 + (r_fin - 0.5) * 0.12);
		c = mix(c, pico * pico * (0.53 + 0.14 * dr) * vec3(0.96, 0.98, 1.02), ne);
		n = normalize(mix(n0, normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz), ne * 0.62));      // a neve arredonda o que cobre
		NORMAL = n;
		wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	}
	if (molha > 0.01) c = encharca(c, 0.72 * (1.0 - snow));
#ifdef SEMLUZ
	vec3 sol = sol_cor * clamp(dot(wn, sol_dir) * 0.9 + 0.1, 0.0, 1.0);
	if (luz_n > 0) sol += lampadas(wn);
	ALBEDO = junta(c * ambient(wn.y) * (0.85 + 0.45 * h), c, sol);
#else
	ALBEDO = c;
	EMISSION = c * ambient(wn.y) * (0.85 + 0.45 * h);
	ROUGHNESS = 1.0;
#endif
}
#endif
#ifndef SEMLUZ
void light() {
	float k = clamp(dot(NORMAL, LIGHT) * 0.9 + 0.1, 0.0, 1.0) * mix(0.12, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.92;
}
#endif
