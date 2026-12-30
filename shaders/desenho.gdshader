shader_type spatial;
// DESENHO A TINTA: a cena 3D vira nanquim em papel velho. Contorno que treme como feito à mão, três tons de aguada,
// e só o que brilha (fogo, ki) ganha cor. Cada quadro novo entra pintado por uma pincelada.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest, repeat_disable;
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
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
float fb(vec2 p) { return n(p) * 0.53 + n(p * 2.1 + 7.3) * 0.27 + n(p * 4.3 + 1.7) * 0.13 + n(p * 8.9) * 0.07; }
float lum(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = vec2(uv.x * asp, uv.y);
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
	c = mix(c, tinta, linha * (0.90 - 0.45 * viva));
	// a pintura não chega na borda do papel: acaba em pincelada
	vec2 e = min(uv, 1.0 - uv); e.x *= asp;
	float borda = min(e.x, e.y) + (fb(p * 6.0 + 11.0) - 0.5) * 0.10 + (fb(vec2(p.x * 3.0, p.y * 46.0)) - 0.5) * 0.05;
	float dentro = smoothstep(0.022, 0.050, borda);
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
	float t = apaga * 1.5 - fb(p * 3.4 + 20.0) - 0.12;
	c = mix(c, tinta * 0.35, smoothstep(0.0, 0.10, t));
	ALBEDO = c;
}
