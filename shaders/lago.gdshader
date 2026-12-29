shader_type spatial;
// água parada: espelha o céu e a árvore da ilha, deixa ver o fundo na beira, e abre um anel onde cada pétala encosta
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_opaque;
#include "res://shaders/gota.gdshaderinc"
#include "res://shaders/espelho.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D vultos : filter_linear_mipmap, repeat_disable;
uniform vec3 alto : source_color = vec3(0.2, 0.45, 0.9);
uniform vec3 beira : source_color = vec3(0.7, 0.82, 0.95);
uniform vec3 luz_sol : source_color = vec3(1.0);
uniform vec3 sol = vec3(0.3, 0.8, 0.4);
uniform float dia = 1.0;
uniform float tipo = 0.0;            // 0 lago, 1 arrozal
uniform float raso = 0.0;
uniform float mudas = 0.0;           // quanto o arroz cobre visto de longe; negativo: vem no vértice
uniform vec2 tamanho = vec2(1.0);
uniform float petalas = 0.0;
uniform vec4 arvore = vec4(0.0);     // pé da árvore na conta deste lago, e o tamanho do retrato dela
uniform vec4 toques[8];              // onde alguém mexeu na água: x, z, há quanto tempo, força
uniform int toques_n = 0;
uniform float chuva = 0.0;
varying vec3 lp;
varying vec3 wp;
varying vec3 pe;
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pe = (MODEL_MATRIX * vec4(arvore.xyz, 1.0)).xyz;
}
void fragment() {
	vec3 I = wp - CAMERA_POSITION_WORLD;
	float longe = length(I);
	I /= longe;
	vec2 a = texture(grain, wp.xz * 0.045 + TIME * vec2(0.010, 0.006)).rg;
	vec2 b = texture(grain, wp.zx * 0.16 - TIME * vec2(0.014, 0.011)).rg;
	vec2 inc = (a - 0.5) * 0.045 + (b - 0.5) * 0.030;
	inc *= mix(1.0, 0.45, raso) * smoothstep(120.0, 10.0, longe);
	float fio = 0.0;
	if (petalas > 0.0 && longe < 55.0 && dot(lp.xz, lp.xz) < (petalas + 2.0) * (petalas + 2.0)) {
		vec2 c = lp.xz / CELA_P;
		vec2 base = floor(c);
		vec2 passo = sign(fract(c) - 0.5);
		for (int i = 0; i < 4; i++) {
			vec2 id = base + vec2(float(i & 1), float(i >> 1)) * passo;
			if (length(id + 0.5) * CELA_P > 16.6) continue;
			vec4 g = gota(id, TIME);
			float t = (g.z - NO_AR) * g.w;           // segundos desde o toque
			if (t <= 0.0 || t > 4.5) continue;
			vec2 d = lp.xz - g.xy;
			float l = length(d) + 0.0001;
			float R = 0.06 + t * 0.34;
			float some = exp(-t * 0.80) * smoothstep(1.62, 1.1, l);      // o anel se abre e vai sumindo
			float x = (l - R) * 9.0, y = (l - R + 0.17) * 11.0, z = (l - R + 0.32) * 13.0;
			float onda = exp(-x * x) + 0.55 * exp(-y * y) * step(0.4, t) + 0.30 * exp(-z * z) * step(0.8, t);
			inc -= d / l * (exp(-x * x) * x * 1.4 + exp(-y * y) * y * 0.7) * some * 0.16;
			fio += onda * some;
		}
	}
	// quem anda, cai ou atira na água abre anéis que se cruzam
	for (int i = 0; i < toques_n; i++) {
		vec2 d = wp.xz - toques[i].xy;
		float l = length(d) + 0.0001, t = toques[i].z, R = 0.10 + t * 1.15;
		if (l > R + 1.2) continue;
		float some = exp(-t * 0.80) * toques[i].w * 1.7 / (0.7 + l * 0.45);
		float x = (l - R) * 5.5, y = (l - R + 0.34) * 6.5, z = (l - R + 0.66) * 7.5;
		inc -= d / l * (exp(-x * x) * x * 1.5 + exp(-y * y) * y * 1.0 * step(0.3, t) + exp(-z * z) * z * 0.7 * step(0.6, t)) * some * 0.30;
		fio += (exp(-x * x) + 0.5 * exp(-y * y) * step(0.3, t)) * some * 0.75;
	}
	// chuva: cada quadradinho recebe o seu pingo, na sua hora
	if (chuva > 0.02 && longe < 26.0) {
		for (int k = 0; k < 2; k++) {
			vec2 g = wp.xz * (1.9 + float(k) * 0.9) + float(k) * 7.3; vec2 id = floor(g); float h = fract(sin(dot(id, vec2(127.1, 311.7))) * 43758.5453);
			float ph = TIME * 1.5 + h * 9.0; float t = fract(ph); if (fract(h * 17.0 + floor(ph) * 0.37) > chuva) continue;
			vec2 d = fract(g) - 0.5 - (vec2(fract(h * 31.0), fract(h * 57.0)) - 0.5) * 0.4; float l = length(d) + 0.0001; float x = (l - t * 0.42) * 26.0;
			float so = (1.0 - t) * smoothstep(0.5, 0.35, l) * smoothstep(26.0, 14.0, longe);
			inc -= d / l * exp(-x * x) * x * so * 0.14; fio += exp(-x * x) * so * 0.55;
		}
	}
	vec3 N = normalize(vec3(inc.x, 1.0, inc.y));
	vec3 R = reflect(I, N);
	R.y = abs(R.y) + 0.02;
	R = normalize(R);
	vec3 ceu = mix(beira, alto, pow(R.y, 0.55));
	float nu = texture(grain, R.xz / (R.y + 0.25) * 0.10 + 0.3).r * 0.65 + texture(grain, R.xz / (R.y + 0.25) * 0.27).r * 0.35;
	ceu = mix(ceu, beira * 1.10 + 0.05, smoothstep(0.46, 0.64, nu) * 0.55);
	if (arvore.w > 0.0) {
		// a árvore refletida: o raio que sai da água encontra o retrato dela em pé na ilha
		vec3 n = normalize(vec3(pe.x - CAMERA_POSITION_WORLD.x, 0.0, pe.z - CAMERA_POSITION_WORLD.z));
		float dn = dot(R, n);
		float s = dot(pe - wp, n) / (abs(dn) < 0.02 ? 0.02 : dn);
		if (s > 0.0) {
			vec3 q = wp + R * s - pe;
			vec2 u = vec2(dot(q, vec3(-n.z, 0.0, n.x)), q.y) / (arvore.w * 0.98);
			if (abs(u.x) < 0.49 && u.y > 0.0 && u.y < 0.98) {
				vec4 t = textureLod(vultos, vec2((2.5 + u.x) / 16.0, (0.96 - u.y) / 3.0), 1.0);
				vec3 cor = mix(vec3(0.86, 0.47, 0.59) * t.r * 1.9, vec3(0.10, 0.07, 0.055), smoothstep(0.4, 0.6, t.g));
				ceu = mix(ceu, cor * dia, smoothstep(0.30, 0.60, t.a) * 0.88);
			}
		}
	}
	if (gente_n > 0 && longe < 60.0) {
		vec4 e = espelho(wp, normalize(reflect(I, normalize(vec3(inc.x * 0.6, 1.0, inc.y * 0.6))) + vec3(0.0, 0.0001, 0.0)));
		ceu = mix(ceu, e.rgb * e.rgb * dia, e.a * 0.80);
	}
	ceu += luz_sol * pow(max(dot(R, sol), 0.0), 420.0) * 1.4;
	float ct = max(-dot(I, N), 0.0);
	float F = 0.05 + 0.95 * pow(1.0 - ct, 4.0);
	float fundo = tipo < 0.5 ? UV.x : 0.16;
	vec3 agua = tipo < 0.5 ? mix(vec3(0.10, 0.13, 0.07), vec3(0.018, 0.062, 0.060), smoothstep(0.2, 2.0, fundo)) : vec3(0.085, 0.068, 0.042);
	vec3 c = mix(agua * dia, ceu, clamp(F * 0.95 + mix(0.16, 0.42, raso), 0.0, 1.0));
	c += (beira * 0.55 + 0.10) * dia * fio * 0.30;
	float ar = mudas < 0.0 ? UV.x : mudas;
	if (ar > 0.0) {
		// de longe, pé por pé não se vê: a água fica verde
		float cob = clamp(ar * (0.70 + 0.6 * pow(1.0 - ct, 2.0)), 0.0, 0.95) * smoothstep(42.0, 60.0, longe);
		vec3 verde = vec3(0.20, 0.34, 0.055) * (0.75 + 0.6 * texture(grain, wp.xz * 0.11).r);
		c = mix(c, verde * dia * 1.15, cob);
	}
	ALBEDO = c;
	ALPHA = tipo < 0.5 ? mix(0.45, 0.97, smoothstep(0.0, 0.9, fundo)) * smoothstep(-0.01, 0.10, fundo) : 0.93;
	ALPHA = max(ALPHA, F * 0.9 * smoothstep(0.0, 0.10, fundo));
}
