shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// O RASTRO DE CADA LÂMINA, pintado com pincel de nanquim: miolo escuro, a cor da espada por cima. O desenho muda de uma para outra.
// uv.x idade (0 no fio, 1 na cauda), uv.y da base da lâmina (1) até a ponta (0 na borda de fora)
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.15);
uniform int tipo = 0;      // 0 vento 1 geada 2 folha 3 maré 4 sino 5 bigorna 6 brasa 7 nanquim
const vec3 TINTA = vec3(0.012, 0.010, 0.020);
const vec3 PAPEL = vec3(0.95, 0.90, 0.78);
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	float k = UV.x, v = 1.0 - UV.y;      // v: 1 na borda de fora
	v = UV.y;
	float pelo = n(vec2(k * 3.0 + 4.0, v * 36.0)) * 0.6 + n(vec2(k * 8.0, v * 90.0)) * 0.4;
	float gr = n(vec2(k * 11.0, v * 9.0 + 3.0));
	float fora = smoothstep(0.90, 0.97, v);
	vec3 c; float a;
	if (tipo == 0) {
		// vento: cinco fitas soltas, vazias entre uma e outra, que se afastam envelhecendo
		float w = v + sin(k * 9.0 + v * 6.0) * 0.05 * k;
		float f = fract(w * 5.0), id = floor(w * 5.0);
		float larg = mix(0.42, 0.10, k) * (0.6 + 0.6 * h(vec2(id, 3.0)));
		float fita = smoothstep(larg, larg - 0.10, abs(f - 0.5));
		a = fita * step(k, 0.55 + 0.45 * h(vec2(id, 7.0))) * smoothstep(0.02, 0.20, v);
		c = mix(cor, PAPEL, smoothstep(larg * 0.6, 0.0, abs(f - 0.5)) * 0.8);
		c = mix(c, TINTA, smoothstep(larg - 0.16, larg - 0.06, abs(f - 0.5)) * 0.85);
	} else if (tipo == 1) {
		// geada: a pincelada congela e quebra em cacos retos
		vec2 q = vec2(k * 9.0, v * 5.0); q.x += q.y * 0.6;
		vec2 id = floor(q), f = fract(q);
		float tri = step(f.x, f.y);
		float s = h(id + tri * 17.0);
		float quebra = smoothstep(s * 0.7 + 0.25, s * 0.7 + 0.20, k);
		float quina = min(min(f.x, f.y), min(min(1.0 - f.x, 1.0 - f.y), abs(f.x - f.y) * 0.7));
		c = mix(cor * 0.55, vec3(0.94, 0.99, 1.0), s * s);
		c = mix(c, TINTA + cor * 0.12, smoothstep(0.07, 0.03, quina) * smoothstep(0.05, 0.4, k));
		a = quebra * smoothstep(0.05, 0.12, v);
	} else if (tipo == 2) {
		// folha: um risco fino e certo, com nervuras saindo dele
		float fio = smoothstep(0.66 + k * 0.28, 0.98, v);
		float ner = smoothstep(0.12, 0.04, abs(fract(k * 12.0 + (1.0 - v) * 3.2) - 0.5) - 0.02) * smoothstep(0.45 + k * 0.4, 0.80, v);
		a = max(fio, ner * (1.0 - k));
		c = mix(cor * 0.8, PAPEL, fio * (1.0 - k));
		c = mix(c, TINTA + cor * 0.10, ner * (1.0 - fio) * 0.6);
	} else if (tipo == 3) {
		// maré: água cheia, faixas de tinta que correm, e a espuma que se desfaz em bolhas na beirada
		float on = sin(v * 13.0 + sin(k * 7.0) * 2.0 + gr * 3.0);
		c = mix(TINTA + cor * 0.16, cor * 0.72, smoothstep(-0.3, 0.5, on));
		c = mix(c, cor, smoothstep(0.78, 0.92, on));
		float esp = v + (n(vec2(k * 16.0, v * 6.0)) - 0.5) * 0.16;
		c = mix(c, PAPEL, smoothstep(0.80 - k * 0.12, 0.86 - k * 0.12, esp));
		float bol = n(vec2(k * 26.0, v * 20.0));
		a = smoothstep(0.02, 0.10, v) * smoothstep(k * 1.25 - 0.45, k * 1.25 - 0.38, bol * 0.6 + (1.0 - v) * 0.4 + 0.1);
	} else if (tipo == 4) {
		// sino: o ar treme em riscos iguais, um para cada nota
		float on = abs(fract(v * 7.0 - k * 2.2) - 0.5) * 2.0;
		float r = smoothstep(0.30 + k * 0.5, 0.42 + k * 0.5, on);
		c = mix(cor * 0.45, mix(cor, PAPEL, 0.45), r);
		a = max(r, 0.0) * smoothstep(0.06, 0.24, v) + fora;
		c = mix(c, PAPEL, fora);
	} else if (tipo == 5) {
		// bigorna: pincel grosso e seco; o fio solta fagulha
		float seco = smoothstep(k * 0.9 - 0.06, k * 0.9 + 0.10, pelo);
		c = mix(vec3(0.10, 0.095, 0.11), vec3(0.34, 0.32, 0.34), smoothstep(0.45, 0.60, gr));
		c = mix(c, TINTA, smoothstep(0.52, 0.46, pelo));
		float fag = step(0.80, h(floor(vec2(k * 46.0, v * 26.0)))) * smoothstep(0.55, 0.9, v) * (1.0 - k);
		c = mix(c, cor, max(fora * (1.0 - smoothstep(0.1, 0.5, k)), fag));
		a = seco * smoothstep(0.0, 0.08, v);
	} else if (tipo == 6) {
		// brasa: labaredas que lambem para trás e deixam fuligem
		float la = n(vec2(k * 6.0 - TIME * 3.0, v * 7.0)) * 0.6 + n(vec2(k * 15.0 - TIME * 6.0, v * 17.0)) * 0.4;
		float al = v * 0.9 + 0.25 - k * 0.95 + (la - 0.5) * 0.9;
		c = mix(vec3(0.06, 0.02, 0.02), cor * vec3(0.9, 0.55, 0.5), smoothstep(0.18, 0.30, al));
		c = mix(c, cor, smoothstep(0.34, 0.42, al));
		c = mix(c, vec3(1.0, 0.80, 0.30), smoothstep(0.55, 0.62, al));
		c = mix(c, vec3(1.0, 0.97, 0.82), smoothstep(0.78, 0.84, al));
		a = smoothstep(0.10, 0.16, al);
	} else {
		// nanquim: uma pincelada só, cheia, que seca no papel do ar
		float gasta = smoothstep(0.25, 1.0, k) * 0.9 + (1.0 - v) * 0.25;
		float viva = mix(pelo, gr, 0.35) + 0.30;
		a = smoothstep(gasta - 0.05, gasta + 0.03, viva) * smoothstep(0.0, 0.05, v);
		c = mix(TINTA, vec3(0.17, 0.155, 0.17), smoothstep(0.50, 0.75, pelo) * k * 1.4);
		c = mix(c, PAPEL, smoothstep(gasta + 0.07, gasta + 0.02, viva) * 0.75);
		c = mix(c, cor, smoothstep(0.955, 0.985, v) * (1.0 - smoothstep(0.3, 0.8, k)));
	}
	if (tipo != 7) c = mix(c, vec3(1.0), smoothstep(0.965, 0.985, v) * (1.0 - smoothstep(0.15, 0.45, k)) * 0.9);
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, k)) * (1.0 - smoothstep(0.992, 1.0, v));
}
