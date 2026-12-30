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
#include "res://shaders/frio.gdshaderinc"
#ifdef LONGE
#define MOLHA_SO
#endif
#include "res://shaders/molhado.gdshaderinc"
varying mediump vec2 frio_v;       // quanto é neve, quanto é mato
#define snow frio_v.x
#define green frio_v.y
#define soil mix(soil_p, vec3(0.70, 0.78, 0.88), frio_v.x)
varying vec2 wp;
varying vec3 nw;
varying vec2 sp;
varying float wy;
varying float slope;
#include "res://shaders/nublado.gdshaderinc"
varying float sombra_n;          // sombra das nuvens: muda devagar, a conta fica no vértice
varying float mac_g;
varying float via_d;             // distância até a estrada mais perto
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = w.xz + offset;
	frio_v.x = max(snow_p, gelo(w.xz));
	frio_v.y = green_p * (1.0 - frio_v.x);
	sp = w.xz;
	wy = w.y;
	nw = normalize(NORMAL);
	slope = nw.y;
	sombra_n = nublado(w);
	mac_g = textureLod(chao, vec2(wp.x * 0.81 - wp.y * 0.59, wp.x * 0.59 + wp.y * 0.81) * 0.0017, 0.0).a * 0.32;
	via_d = 99.0;
#ifndef LONGE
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
}
void fragment() {
#ifdef LONGE
	if (max(abs(sp.x - hole.x), abs(sp.y - hole.y)) < hole.z) discard;
#endif
	float cam = length(VERTEX);
	float near = 1.0 - smoothstep(8.0, 60.0, cam);
	// cada tamanho girado num ângulo, e de longe o miúdo dá lugar ao graúdo: some a trama de azulejo
#ifdef LONGE
	mediump vec4 t3 = texture(chao_l, vec2(wp.x * 0.92 + wp.y * 0.39, wp.y * 0.92 - wp.x * 0.39) * 0.0044, -1.2);
#else
	mediump vec4 t3 = texture(chao_l, vec2(wp.x * 0.92 + wp.y * 0.39, wp.y * 0.92 - wp.x * 0.39) * 0.0067);
#endif
	vec2 u2 = vec2(wp.x * 0.60 - wp.y * 0.80, wp.x * 0.80 + wp.y * 0.60) * 0.0571 + (t3.rg - 0.35) * 0.20;
#ifdef LONGE
	mediump vec4 t2 = texture(chao_l, u2);
#else
	mediump vec4 t2;
	if (fino > 0.5) t2 = texture(chao, u2);
	else t2 = texture(chao_l, u2);
#endif
	mediump vec4 t1 = t2;
#ifndef LONGE
	// o miúdo só existe de perto: longe ele já tinha dado lugar ao graúdo
	if (cam < 120.0) t1 = mix(texture(chao, vec2(wp.x * 0.96 - wp.y * 0.28, wp.x * 0.28 + wp.y * 0.96) * 0.3125), t2, smoothstep(25.0, 120.0, cam));
#endif
	t2 = mix(t2, t3, smoothstep(110.0, 520.0, cam) * 0.85);
	mediump float mac = t3.a * 0.40 + t2.a * 0.28 + mac_g;
	// alta montanha: acima da linha das árvores a encosta perde o mato e mostra o osso
	mediump float alta = smoothstep(105.0, 185.0, wy + (mac - 0.5) * 90.0 + (t3.b - 0.5) * 40.0) * smoothstep(1.02, 0.90, slope);
	mediump float rock = max(1.0 - smoothstep(0.74, 0.88, slope + (t2.b - 0.5) * 0.16), alta);
	mediump float sand = 1.0 - smoothstep(2.0, 5.2, wy + (mac - 0.5) * 2.5);
	// clareira de terra batida no meio do mato
	mediump float bare = smoothstep(0.72, 0.90, mac + (t2.g - 0.5) * 0.35) * green * (1.0 - sand) * (1.0 - alta);
	mediump vec3 c = COLOR.rgb * COLOR.rgb;
	c = mix(c, relva(c), green * (1.0 - rock) * (1.0 - sand) * smoothstep(-0.06, 0.02, c.g - c.r));
	// areia: clara e fosca, não amarela; escura e lisa onde a onda acabou de molhar
	c = mix(c, mix(vec3(dot(c, vec3(0.36, 0.5, 0.14))) * vec3(1.20, 1.0, 0.74), c, 0.15) * 0.78 * mix(0.50, 1.0, smoothstep(0.1, 1.5, wy + (mac - 0.5) * 0.8)), sand * step(0.5, green));
	c = mix(c, soil * soil * 1.15, bare * 0.72 * (1.0 - rock));
	// estrada: dois sulcos de roda, capim que insiste no meio e a beirada comida
	mediump float via = 0.0, sulco = 0.0;
#ifndef LONGE
	if (via_d < 12.0)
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
#endif
	via *= (1.0 - rock) * (1.0 - sand) * (1.0 - 0.45 * snow);
	bare = max(bare, via);
	c = mix(c, soil * soil * mix(1.35, 0.85, sulco), via * mix(0.80, 0.55, snow));
	// chão de bosque: folha caída e sombra; de longe, o bosque inteiro vira copa pintada no relevo
	mediump float mata = smoothstep(0.24, 0.80, COLOR.a + (mix(t2.a, t3.g, smoothstep(200.0, 600.0, cam)) - 0.5) * 0.9) * (1.0 - rock) * (1.0 - sand) * green;
	mediump float longe = smoothstep(260.0, 460.0, cam) * mata;
	c = mix(c, c * vec3(0.72, 0.66, 0.60), mata * (1.0 - longe) * 0.55);
	c = mix(c, relva(copa * copa) * (0.35 + 1.0 * t2.g), longe * 0.50);
	mediump float dd = mix(t2.g, t1.g, 0.35 + 0.35 * near);
	mediump float dg = mix(dd, mix(t2.r, t1.r, 0.30 + 0.45 * near), smoothstep(0.2, 0.9, green));
	mediump float dr = mix(t2.b, t1.b, 0.30 + 0.30 * near);
	// pedra: o tecido corre pela face, em pé, e não escorrido de cima; paredão, fenda e lasca em três tamanhos
	float r_big = 0.5, r_mid = dr, r_fin = 0.5;
	mediump vec3 rc = rocha * rocha;
	if (rock > 0.05) {
		// um lado só por ponto: a emenda segue o desenho da pedra e não aparece, e custa um terço
		float gr = (t2.b - 0.5) * 0.24;
		vec2 a = slope + gr * 0.5 > 0.76 ? wp : (abs(nw.x) - abs(nw.z) + gr > 0.0 ? vec2(wy * 0.72 + wp.x * 0.22, wp.y) : vec2(wy * 0.72 + wp.y * 0.22, wp.x));
		r_big = texture(chao_l, a.yx * 0.0040).b;
		r_mid = cam < 1800.0 ? texture(chao, a * 0.0230).b : 0.5;      // além disso o médio já virou cinza no mipmap
#ifndef LONGE
		if (cam < 150.0) r_fin = mix(texture(chao, a * 0.145).b, 0.5, smoothstep(50.0, 150.0, cam));
#endif
		dr = r_big * 0.34 + r_mid * 0.42 + r_fin * 0.24;
		float bed = texture(grain, vec2(wy * 0.013 + r_big * 0.10, 0.37)).r;
		rc = mix(vec3(dot(rc, vec3(0.36, 0.5, 0.14))), rc, 0.42);
		rc *= mix(vec3(0.82, 0.88, 0.96), vec3(1.12, 1.00, 0.88), smoothstep(0.36, 0.62, bed)) * 0.95;
		c = mix(c, rc, rock);
	}
	mediump float h = mix(mix(dg, dd, max(sand, bare)), dr, rock);
	// deserto e cinza: cor de terra, não de tinta
	c = mix(c, mix(vec3(dot(c, vec3(0.36, 0.5, 0.14))), c, 0.66) * vec3(1.0, 1.06, 1.10), (1.0 - green) * (1.0 - snow));
	c = mix(c, mix(c, vec3(0.80, 0.85, 0.92), 0.55) * 0.50, snow * (1.0 - rock));
	// neve pisada: mais escura e azulada no sulco
	c *= mix(vec3(1.0), mix(vec3(0.80, 0.84, 0.90), vec3(0.50, 0.55, 0.64), sulco), via * snow);
	mediump float soft = (1.0 - 0.72 * snow * (1.0 - rock)) * mix(1.0, 0.45, smoothstep(120.0, 900.0, cam)) * (1.0 - 0.5 * calm);
	mediump float k = mix(mix(0.60 + 0.92 * dg, 0.74 + 0.52 * dd, max(sand, bare)), 0.30 + 1.45 * dr, rock);
	c *= mix(1.0, k, max(soft, rock * 0.85));
	// manchas grandes: mais seco aqui, mais úmido ali
	c *= mix(vec3(0.80, 0.90, 0.86), vec3(1.20, 1.10, 0.92), smoothstep(0.25, 0.75, mac));
	// na malha larga do horizonte a beira da nuvem saía reta e quadrada: lá a sombra se espalha
	c *= mix(vec3(0.42, 0.48, 0.60), vec3(1.0), mix(sombra_n, 0.80, smoothstep(350.0, 1000.0, cam) * 0.75));
	vec3 n = normalize(NORMAL);
#ifndef LONGE
	if (fancy > 0.5 && near > 0.0) { n = bump(n, VERTEX, h, 0.16 * near * (1.0 - 0.88 * snow) * (1.0 - rock) * (1.0 - 0.6 * sand)); }
#endif
	// relevo da pedra em metros: de longe quem manda é o paredão, de perto a lasca
	if (rock > 0.02) {
		float metros = r_big * 22.0 * smoothstep(180.0, 1100.0, cam) + r_mid * (0.9 * smoothstep(12.0, 70.0, cam) + 3.2 * smoothstep(70.0, 700.0, cam)) + r_fin * 0.12;      // de perto o grande não entra: ampliado, ele vira degrau
		n = bump(n, VERTEX, metros, rock * (0.55 + 0.45 * fancy));
		n = normalize(mix(n, normalize(NORMAL), 0.22));
	}
	// campo aberto visto de longe: lombadas e moitas. Liso e listrado, ele passava por água
	mediump float campo = smoothstep(260.0, 800.0, cam) * (1.0 - rock) * (1.0 - longe) * (1.0 - 0.6 * snow);
	if (campo > 0.02) {
		n = bump(n, VERTEX, t3.g * 16.0 + t3.a * 14.0, campo * 0.55);
		c *= mix(1.0, mix(0.66, 1.06, smoothstep(0.24, 0.62, t3.g)), campo * (1.0 - 0.5 * sand) * (0.35 + 0.65 * green));
	}
	if (longe > 0.02) n = bump(n, VERTEX, t2.g * 7.0, longe);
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
	vec3 brilha = vec3(0.0);
	if (molha > 0.01) {
		mediump float seco = max(snow, 0.0);
		c = encharca(c, 1.0 - seco);
#ifndef LONGE
		vec3 I = (INV_VIEW_MATRIX * vec4(normalize(VERTEX), 0.0)).xyz;
		// tudo molhado brilha quando o olhar passa rasante; mato menos, terra batida e pedra mais
		brilha = m_beira * pow(1.0 - max(-dot(I, wn), 0.0), 4.0) * molha * (1.0 - seco) * mix(0.10, 0.34, max(max(rock, sand), bare));
		if (m_poca > 0.5 && cam < 90.0 && slope > 0.975) {
			// no sulco da roda e na terra nua a água para primeiro
			mediump float capim = green * (1.0 - bare);      // o mato bebe: ali a poça é pouca, e de longe some na folha
			mediump float m = poca(wp, 1.0 - h + sulco * 0.9 + bare * 0.35 - capim * 0.34, smoothstep(0.975, 0.992, slope) * (1.0 - rock) * (1.0 - sand) * (1.0 - seco) * smoothstep(mix(90.0, 46.0, capim), mix(60.0, 24.0, capim), cam));
			if (m > 0.01) {
				float f;
				vec3 e = poca_cor(vec3(sp.x, wy, sp.y), CAMERA_POSITION_WORLD, f);
				c = mix(c, c * 0.42 * (1.0 - f), m);
				brilha = mix(brilha, e * f, m);
				NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(nw, 0.0)).xyz, m));
			}
		}
#endif
	}
	ALBEDO = c;
	EMISSION = c * ambient(wn.y) * (0.85 + 0.45 * h) + brilha;
	ROUGHNESS = 1.0;
}
void light() {
	float k = clamp(dot(NORMAL, LIGHT) * 0.9 + 0.1, 0.0, 1.0) * mix(0.12, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.92;
}
