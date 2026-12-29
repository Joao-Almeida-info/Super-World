#include "res://shaders/luz.gdshaderinc"
#include "res://shaders/tranco.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform mediump sampler2DArray casca : filter_linear_mipmap, repeat_enable;     // rgb a casca fotografada, a o relevo
uniform vec3 cores[8];
uniform vec3 quem = vec3(0.0, -9999.0, 0.0);       // o herói: o bambu abre para ele passar
#ifdef FOTO
uniform vec3 vazio = vec3(0.0, 0.0, -1.0);     // quadrado onde o mapa de perto já tem as árvores dele
uniform sampler2D vultos : filter_linear_mipmap, repeat_disable;
#endif
#ifdef CONTA
uniform vec3 sol_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sol_cor = vec3(1.0);
#include "res://shaders/nevoa_v.gdshaderinc"
// o motor lê a cor como "de tela" e soma a luz em conta linear: aqui a soma é a mesma, e a volta também
vec3 reta(vec3 x) { return x * (x * (x * 0.305306 + 0.682171) + 0.0125229); }
vec3 junta(vec3 sombra, vec3 cc, vec3 sol) {
	return max(1.055 * pow(max(mix(reta(sombra) + reta(cc) * sol, nevoa.rgb, nevoa.a), vec3(0.0)), vec3(0.416667)) - 0.055, vec3(0.0));
}
#endif
uniform float sway = 1.0;
uniform vec3 olho;             // onde está a câmera (na conta da sombra a câmera é o sol)
uniform vec3 centro;           // em volta de onde foi feita a lista das árvores inteiras
uniform vec2 lod = vec2(-1.0, 1e9);     // até onde vai a árvore de perto, e até onde a do meio
uniform float fancy = 0.0;
uniform float calm = 0.0;
uniform float rajada = 0.8;                 // o mesmo vento do capim
uniform vec2 sopro = vec2(0.89, 0.45);
uniform vec2 offset;
#include "res://shaders/nublado.gdshaderinc"
#include "res://shaders/frio.gdshaderinc"
varying mediump float nev_v;      // quanta neve parou aqui em cima
varying float foto;
varying float leaf;
varying float sol_n;
varying float var_k;
varying float inner;
varying vec3 p;
varying vec3 vn;
varying vec3 amb;
varying float inner_y;
varying flat float esp;
varying vec3 tinta;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 ab = o.xz + offset;
	var_k = fract(sin(dot(floor(ab * 3.0), vec2(12.9, 78.2))) * 43758.5);
	leaf = COLOR.a;
	esp = floor(COLOR.b * 8.0);
	{
		// cada folha e cada galho no seu tom; a do sol é mais amarela, a velha seca
		vec3 c = cores[int(esp)];
		c *= c;
		float t = COLOR.r;
		if (c.g > c.r) {
			c = relva(c) * ((esp > 2.5 && esp < 3.5) || (esp > 5.5 && esp < 6.5) ? 1.70 : 1.32) * mix(vec3(0.84, 0.95, 0.92), vec3(1.20, 1.05, 0.78), var_k);
			c *= mix(vec3(0.62, 0.74, 0.80), vec3(1.46, 1.30, 0.94), t);
			c = mix(c, vec3(0.26, 0.17, 0.05), COLOR.g * 0.8);
		} else if (esp > 4.5) {
			// bordo: a mesma árvore vai do vinho ao laranja, e umas poucas ainda amarelas
			c *= mix(vec3(0.50, 0.30, 0.40), vec3(0.98, 1.70, 0.90), t) * mix(vec3(0.72, 0.60, 0.80), vec3(1.05, 2.10, 1.0), var_k * var_k);
		} else {
			c *= mix(vec3(0.95, 0.90, 0.97), vec3(1.05, 1.04, 1.0), var_k) * mix(vec3(0.70, 0.52, 0.60), vec3(1.04, 1.05, 1.04), smoothstep(0.0, 0.8, t));
			if (t < 0.17 && COLOR.a > 0.5) c = vec3(0.17, 0.12, 0.045);       // folhinha nova, cor de bronze, no meio da flor
		}
		tinta = c;
	}
	sol_n = nublado(o);
	nev_v = gelo(o.xz);
	inner = UV2.x;
	p = VERTEX;
	inner_y = clamp(-NORMAL.z * 0.6 + 0.25 + 0.5 * exp(-max(VERTEX.y, 0.0) * 1.1), 0.0, 1.0);
	vn = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	amb = ambient(normalize(MODEL_NORMAL_MATRIX * NORMAL).y) * 1.05;
	foto = 0.0;
#ifndef FOTO
	// deita no que olha para cima, no lado de fora da copa; no tronco, só do lado do vento
	if (nev_v > 0.0) {
		vec3 nw = normalize(MODEL_NORMAL_MATRIX * NORMAL);
		if (leaf > 0.5) nev_v *= smoothstep(0.30, 0.85, UV2.x + 0.35 * nw.y + (var_k - 0.5) * 0.25) * (0.55 + 0.45 * step(0.3, fract(COLOR.r * 7.3)));
		else nev_v *= smoothstep(0.25, 0.9, dot(nw, vec3(-0.75, 0.45, -0.4)));
	}
#endif
	float dist = distance(o, olho);
#ifdef FOTO
	{
		foto = 1.0;
		vec3 to = normalize(olho - o);
		to = normalize(vec3(to.x, to.y * 0.6, to.z));
		vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), to));
		vec3 u = cross(to, r);
		float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
		vec3 w = o + vec3(0.0, (UV2.x * 0.5 - 0.4) * sy, 0.0) + r * VERTEX.x * sx * (var_k > 0.5 ? 1.0 : -1.0) + u * VERTEX.y * sy;
		vec3 nn = normalize(r * VERTEX.x * (var_k > 0.5 ? 1.0 : -1.0) + u * VERTEX.y + to * UV2.x * 0.30 + vec3(0.0, UV2.x * 0.16, 0.0));
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
		vn = mat3(VIEW_MATRIX) * nn;
#ifdef CONTA
		nevoa = nevoa_em(w, CAMERA_POSITION_WORLD, sol_dir);
#endif
		amb = ambient(nn.y) * 1.05;
		if (lod.x >= 0.0 && distance(o, centro) < (esp > 6.5 ? min(lod.y, 22.0) : lod.y)) VERTEX = vec3(0.0);
		if (max(abs(o.x - vazio.x), abs(o.z - vazio.y)) < vazio.z) VERTEX = vec3(0.0);
		UV.y += floor(fract(var_k * 7.31) * 2.999) / 3.0;
		inner = var_k > 0.5 ? 1.0 : -1.0;
	}
#else
	float k = max(VERTEX.y - 1.0, 0.0) * sway;
	// VENTO em três tempos: a rajada que atravessa o campo (a mesma que deita o capim) verga a copa; o galho responde balançando;
	// e a folha treme depressa, cada cacho no seu ritmo, mais forte quando a rajada passa e mais na beira da copa que no miolo
	float onda = smoothstep(0.34, 0.66, textureLod(grain, ab * 0.011 - sopro * TIME * 0.055, 0.0).r);
	float forca = (0.22 + 0.95 * onda) * rajada;
	mat3 mm = mat3(MODEL_MATRIX);
	vec3 so = normalize(vec3(sopro.x, 0.0, sopro.y) * mm);      // para onde sopra, na conta desta árvore (cada uma está virada para um lado)
	float fase = ab.x * 0.13 + ab.y * 0.11;
	float curva = k * k / (k + 2.5);
	VERTEX += so * curva * 0.058 * (forca * 0.75 + forca * 0.55 * sin(TIME * 1.45 + fase));
	VERTEX += vec3(-so.z, 0.0, so.x) * curva * 0.022 * forca * sin(TIME * 1.05 + fase * 1.7);
	{
		vec3 sc = sacode(o);
		float sf = length(sc);
		if (sf > 0.001) {
			VERTEX += normalize(sc * mm) * sf * min(curva * 0.075, 0.75);
			if (leaf > 0.5) VERTEX += vec3(sin(TIME * 31.0 + VERTEX.y * 6.0), cos(TIME * 27.0 + VERTEX.x * 7.0), sin(TIME * 29.0 + VERTEX.z * 5.0)) * 0.07 * min(sf, 1.5);
		}
	}
	if (esp > 6.5) {
		// passou no meio do bambuzal: os colmos cedem para os lados e voltam
		vec2 v = o.xz - quem.xz;
		float perto = smoothstep(2.6, 0.4, length(v)) * step(abs(o.y - quem.y), 9.0);
		vec3 l = normalize(vec3(v.x, 0.0, v.y) + 0.001) * mm;
		VERTEX += normalize(vec3(l.x, 0.0, l.z) + 0.0001) * perto * min(VERTEX.y * 0.30, 1.1);
	}
	if (leaf > 0.5) {
		// galho: cachos inteiros sobem e descem
		vec3 ca = floor(VERTEX * 0.55 + 0.5);
		float f2 = dot(ca, vec3(2.1, 3.7, 1.3)) + fase;
		float beira = 0.35 + 0.65 * UV2.x;
		VERTEX += (vec3(0.0, 1.0, 0.0) * sin(TIME * 2.3 + f2) + so * 0.8 * sin(TIME * 1.9 + f2 * 1.3)) * 0.085 * forca * beira * sway;
		// folha
		VERTEX += vec3(sin(TIME * 8.5 + VERTEX.x * 5.0 + VERTEX.y * 4.0), cos(TIME * 9.7 + VERTEX.z * 5.0), sin(TIME * 7.9 + VERTEX.y * 6.0)) * (0.016 + 0.040 * forca) * beira * sway;
	}
#endif
}
void fragment() {
	mediump vec3 c;
	vec3 n = normalize(vn);
#ifdef FOTO
	{
		vec4 t = texture(vultos, UV);
		if (t.a < 0.34) discard;
		c = tinta * t.r * 2.0;
		if (esp > 1.5 && esp < 2.5) c *= vec3(0.92, 0.64, 0.75);      // de longe a flor junta a cor; branca, parecia neve
		// de que lado cada pedaço da copa olha também saiu no retrato
		vec2 q = texture(vultos, UV + vec2(0.5, 0.0)).rg * 2.0 - 1.0;
		q.x *= inner;
		n = normalize(vn * 0.45 + vec3(q, sqrt(max(1.0 - dot(q, q), 0.0))));
		c = mix(c, ((esp > 3.5 && esp < 4.5) || esp > 6.5 ? vec3(0.13, 0.17, 0.05) : vec3(0.115, 0.088, 0.062)) * (0.35 + t.r * 1.4), smoothstep(0.4, 0.6, t.g));
	}
#else
	if (leaf > 0.5) {
		// ponta mais clara, nervura funda; lá dentro da copa a luz quase não chega
		float ax = abs(UV.x);
		c = tinta * mix(0.84, 1.16, UV.y) * (1.0 - 0.20 * smoothstep(0.18, 0.0, ax)) * mix(0.24, 1.12, inner);
	} else if ((esp > 3.5 && esp < 4.5) || esp > 6.5) {
		// colmo de bambu: verde liso, com o nó a cada palmo e meio
		float no = fract(UV.y * 1.9);
		c = vec3(0.155, 0.20, 0.055) * (0.82 + 0.3 * texture(grain, UV * vec2(0.4, 0.05)).r) * mix(0.55, 1.0, smoothstep(0.0, 0.05, no)) * (1.0 + 0.35 * smoothstep(0.90, 1.0, no)) * mix(0.35, 1.0, inner);
	} else {
		float cam = esp < 0.5 ? 0.0 : ((esp > 2.5 && esp < 3.5) || esp > 5.5 ? 2.0 : 1.0);
		vec4 t = texture(casca, vec3(UV, cam));
		vec3 tc = vec3(1.35);
		if (esp < 0.5) tc = vec3(2.2);
		else if (esp > 5.5) tc = vec3(1.9, 1.35, 1.1);
		else if (esp > 2.5 && esp < 3.5) tc = vec3(2.1);
		else if (esp > 1.5 && esp < 2.5) tc = vec3(1.05, 0.78, 0.72);
		c = t.rgb * t.rgb * tc;
		c = mix(c, vec3(0.075, 0.105, 0.03), smoothstep(0.55, 1.0, inner_y * 0.8 + t.a * 0.35) * 0.55);      // limo no pé e do lado da sombra
		if (fancy > 0.5) n = bump(n, -VIEW * length(VERTEX), t.a, 0.035);
		c *= mix(0.45, 1.0, inner);
	}
#endif
#ifdef FOTO
	if (nev_v > 0.0) c = mix(c, vec3(0.66, 0.70, 0.76), nev_v * smoothstep(0.28, 0.50, texture(vultos, UV).r + n.y * 0.10));
#else
	if (nev_v > 0.0) c = mix(c, vec3(0.66, 0.70, 0.76), nev_v);
#endif
	c *= mix(vec3(0.50, 0.56, 0.66), vec3(1.0), sol_n);
#ifdef CONTA
	// longe não há sombra nem lâmpada: a conta do sol é feita aqui mesmo, sem passar pela luz inteira do motor
	vec3 ls = mat3(VIEW_MATRIX) * sol_dir;
	float kk = leaf > 0.5 ? clamp(dot(n, ls) * 0.80 + 0.20, 0.0, 1.0) : clamp(dot(n, ls), 0.0, 1.0);
	float th = leaf > 0.5 ? pow(max(dot(-VIEW, ls), 0.0), 3.0) * 0.60 : 0.0;
	ALBEDO = junta(c * amb, c, sol_cor * (kk * 1.05 + th));
#else
	NORMAL = n;
	ALBEDO = c;
	EMISSION = c * amb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#endif
}
#ifndef CONTA
void light() {
	float d = dot(NORMAL, LIGHT);
	// a copa já traz a própria sombra calculada; a do sol só completa
	float a = mix(leaf > 0.5 ? 0.45 : 0.25, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
	float k = leaf > 0.5 ? clamp(d * 0.80 + 0.20, 0.0, 1.0) : clamp(d, 0.0, 1.0);
	// contra o sol a folha acende por dentro
	float thru = leaf > 0.5 ? pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * 0.60 : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR * (k * 1.05 + thru) * a;
}
#endif
