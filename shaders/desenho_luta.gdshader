shader_type spatial;
// DESENHO EM JOGO (dentro.gd): a mesma mão de desenho.gdshader, com o ruído já pronto numa textura para caber na luta.
// mundo 0: a tinta corre pelo mundo de verdade; mundo 1: tudo já é papel.
// DESENHO A TINTA: a cena 3D vira nanquim em papel velho. Contorno que treme como feito à mão, três tons de aguada,
// e só o que brilha (fogo, ki) ganha cor. Cada quadro novo entra pintado por uma pincelada.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float mundo = 0.0;
uniform vec3 centro = vec3(0.0);
uniform float raio = 0.0;         // até onde a tinta já correu
uniform vec4 quem1 = vec4(0.0);   // quem não se afoga: xyz pé, w raio
uniform vec4 quem2 = vec4(0.0);
uniform float pinta = 1.0;        // 0 papel vazio, 1 desenho inteiro
uniform float apaga = 0.0;        // 1 tinta preta tomou tudo
uniform float passo = 0.0;        // o traço é redesenhado algumas vezes por segundo
uniform float claro = 1.0;
uniform float noite = 0.0;        // 0 papel claro, 1 papel tingido de escuro
uniform vec3 papel : source_color = vec3(0.86, 0.78, 0.62);
uniform vec3 tinta : source_color = vec3(0.075, 0.062, 0.070);
uniform vec2 rumo = vec2(1.0, 0.25);
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n(vec2 p) { return texture(ruido, p / 16.0).g; }
float fb(vec2 p) { return texture(ruido, p / 8.0).r; }
float lum(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2(uv.x * asp, uv.y);
	float t = apaga * 1.5 - fb(p * 3.4 + 20.0) - 0.12;
	if (mundo < 0.5) {
		vec3 real = texture(tela, uv).rgb;
		float z0 = texture(fundo, uv).r;
		vec4 v1 = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, z0 * 2.0 - 1.0, 1.0);
		vec3 wp = (INV_VIEW_MATRIX * vec4(v1.xyz / v1.w, 1.0)).xyz;
		vec3 r3 = wp - centro;
		vec2 np = wp.xz + wp.y * vec2(0.7, 0.4);
		float solta = min(1.0, raio / 5.0);
		// dedos compridos correndo na frente, e sobe em tudo o que está em pé
		float ang = atan(r3.z, r3.x);
		float dd = length(r3.xz) + max(r3.y, 0.0) * 0.6 + (texture(ruido, np * 0.045).r - 0.5) * 7.0 * solta
			+ (texture(ruido, vec2(ang * 1.9, length(r3.xz) * 0.012)).b - 0.5) * 0.8 * raio;
		float k = smoothstep(raio, raio - 0.10 - raio * 0.012, dd);
		float beira1 = exp(-pow((raio - dd) / (0.10 + raio * 0.02), 2.0)) * step(0.01, raio);
		for (int i = 0; i < 2; i++) {
			vec4 q4 = i == 0 ? quem1 : quem2;
			vec3 e1 = wp - q4.xyz;
			k *= 1.0 - step(length(e1.xz), q4.w) * step(0.05, e1.y) * step(e1.y, 2.6);
		}
		vec3 mol = tinta * (0.22 + 0.5 * smoothstep(0.56, 0.72, texture(ruido, np * 0.11).b));
		vec3 cc = mix(real, mol, k);
		cc = mix(cc, tinta * 0.10, beira1 * (1.0 - k) * 0.8);
		ALBEDO = mix(cc, tinta * 0.35, smoothstep(0.0, 0.10, t));
	} else {
	// mão: a linha não é reta nem fica parada
	vec2 mao = vec2(n(p * 9.0 + passo * 3.1) - 0.5, n(p * 9.0 - passo * 2.3 + 40.0) - 0.5) * 0.0055;
	vec2 q = uv + mao;
	float px = 1.0 / VIEWPORT_SIZE.y;
	float grossa = px * mix(0.8, 2.6, fb(p * 5.0 + passo)) * VIEWPORT_SIZE.y / 620.0;
	// conta no centro do ponto da tela: meio ponto para um lado só vira mancha no chão
	vec2 tp = 1.0 / VIEWPORT_SIZE; float gp = max(1.0, floor(grossa / px + 0.5));
	q = (floor(q / tp) + 0.5) * tp;
	vec2 ex = vec2(gp * tp.x, 0.0); vec2 ey = vec2(0.0, gp * tp.y);
	float dc = 0.0; float d[4]; float l[4];
	vec2 o[4] = {ex, -ex, ey, -ey};
	vec4 v0 = INV_PROJECTION_MATRIX * vec4(q * 2.0 - 1.0, texture(fundo, q).r * 2.0 - 1.0, 1.0);
	dc = min(-v0.z / v0.w, 400.0);
	for (int i = 0; i < 4; i++) {
		vec2 u = q + o[i];
		vec4 v = INV_PROJECTION_MATRIX * vec4(u * 2.0 - 1.0, texture(fundo, u).r * 2.0 - 1.0, 1.0);
		d[i] = min(-v.z / v.w, 400.0);
		l[i] = lum(texture(tela, u).rgb);
	}
	// 1/z é reto num plano: chão visto de raspão não vira risco, só a quina de verdade
	float prof = (abs(1.0 / d[0] + 1.0 / d[1] - 2.0 / dc) + abs(1.0 / d[2] + 1.0 / d[3] - 2.0 / dc)) * dc;
	float linha = smoothstep(0.012, 0.055, prof);
	linha = max(linha, smoothstep(0.10, 0.30, abs(l[0] - l[1]) + abs(l[2] - l[3])) * 0.85);
	// pincel seco: falha no meio do traço
	linha *= smoothstep(0.16, 0.42, fb(p * vec2(38.0, 60.0) + passo * 0.7) + 0.16);
	vec3 cor = texture(tela, q).rgb;
	float L = pow(lum(cor), 0.80) * claro;
	// papel
	float fib = n(p * 210.0) * 0.55 + n(p * 95.0 + 4.0) * 0.45;
	vec2 dob = vec2(fb(p * 2.6 + 13.0), fb(p * 2.6 + 31.0)) - 0.5;      // a água empurra a tinta: mancha com voltas
	float man = fb(p * 2.0 + dob * 2.0 + 3.0);
	vec3 pap = papel * (0.93 + 0.09 * fib) * (0.84 + 0.28 * man);
	pap = mix(pap, pap * vec3(0.50, 0.50, 0.62), noite);
	// aguada: três tons, com a beira molhada mais escura
	float gr = (fb(p * 4.0 + dob * 5.0) - 0.5) * 0.22 + (fib - 0.5) * 0.05;
	float s = L + gr;
	float w1 = smoothstep(0.62, 0.50, s); float w2 = smoothstep(0.36, 0.27, s); float w3 = smoothstep(0.16, 0.09, s);
	float beira = exp(-pow((s - 0.49) / 0.028, 2.0)) * 0.16 + exp(-pow((s - 0.265) / 0.022, 2.0)) * 0.20;
	float ink = w1 * 0.26 + w2 * 0.32 + w3 * 0.34 + beira;
	// pincel de cerda na sombra funda
	ink *= 0.72 + 0.50 * fb(p * 3.0 + dob * 7.0 + 9.0);
	vec3 c = mix(pap, tinta, clamp(ink, 0.0, 0.95));
	// pigmento: só o que tem cor viva
	float mx = max(cor.r, max(cor.g, cor.b)); float mn = min(cor.r, min(cor.g, cor.b));
	float viva = smoothstep(0.42, 0.75, (mx - mn) / max(mx, 0.05)) * smoothstep(0.34, 0.70, mx);
	vec3 pig = cor / max(mx, 0.05); pig = mix(pig, pig * pig, 0.5) * vec3(0.94, 0.86, 0.84);
	// pano é pigmento lavado no papel; céu em fogo, lanterna e ki ficam vivos
	float luz = max(step(300.0, dc), smoothstep(0.93, 0.99, cor.r) * step(cor.g, cor.r * 0.80));
	pig = mix(mix(vec3(lum(pig)), pig, 0.68) * papel * 1.16, pig, luz);
	c = mix(c, pig * (0.72 + 0.30 * L) * (0.88 + 0.2 * fib), viva * 0.88);
	// os dois que brigam ganham lápis de cor
	vec3 wq = (INV_VIEW_MATRIX * vec4(v0.xyz / v0.w, 1.0)).xyz;
	float gente = max(step(length(wq.xz - quem1.xz), quem1.w) * step(quem1.y + 0.03, wq.y) * step(wq.y, quem1.y + 2.4), step(length(wq.xz - quem2.xz), quem2.w) * step(quem2.y + 0.03, wq.y) * step(wq.y, quem2.y + 2.4));
	vec3 lapis = mix(vec3(lum(cor)), cor, 1.35);
	lapis = clamp(lapis * 1.15 + 0.10, 0.0, 1.0) * (0.80 + 0.35 * fb(p * vec2(9.0, 40.0)));
	c = mix(c, lapis, gente * 0.80);
	c = mix(c, tinta, linha * (0.90 - 0.45 * viva));
	// a pintura não chega na borda do papel: acaba em pincelada
	vec2 e = min(uv, 1.0 - uv); e.x *= asp;
	float borda = min(e.x, e.y) + (fb(p * 6.0 + 11.0) - 0.5) * 0.10 + (fb(vec2(p.x * 3.0, p.y * 46.0)) - 0.5) * 0.05;
	float dentro = smoothstep(-0.020, 0.012, borda);
	// pincelada que entra
	float frente = dot(vec2(uv.x, uv.y) - 0.5, normalize(rumo)) + 0.5 + (fb(p * 3.0 + 5.0) - 0.5) * 0.42 + (fb(vec2(p.x * 2.0, p.y * 38.0)) - 0.5) * 0.18;
	float ok = smoothstep(0.0, 0.10, pinta * 1.65 - 0.32 - frente);
	c = mix(pap, c, dentro * ok);
	// a beira molhada da pincelada
	c = mix(c, tinta, exp(-pow((pinta * 1.65 - 0.30 - frente) / 0.030, 2.0)) * 0.55 * step(pinta, 0.995) * dentro);
	// respingos
	vec2 g = p * 26.0; vec2 gi = floor(g); float r = h(gi + 3.0);
	c = mix(c, tinta, step(0.985, r) * smoothstep(0.30 * h(gi), 0.0, length(fract(g) - 0.5)) * 0.5 * (1.0 - dentro * 0.7));
	c *= 0.80 + 0.20 * smoothstep(0.95, 0.35, length((uv - 0.5) * vec2(1.05, 1.0)));
	// tinta que toma a folha
	c = mix(c, tinta * 0.35, smoothstep(0.0, 0.10, t));
	ALBEDO = c;
	}
}
