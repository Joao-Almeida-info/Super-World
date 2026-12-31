shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha, skip_vertex_transform;
// O RASGO: uma janela aberta no ar. A malha é uma tira chata, mas cada ponto olha PARA DENTRO: a vista passa pela beirada de cristal,
// por um segundo dente mais fundo e só depois chega no redemoinho. Quem anda em volta vê o fundo andar diferente da beira.
// malha: x de -1 a 1, y de -1 a 1. Tudo o que é tamanho vem em metros.
uniform float meio = 1.5;          // metade do comprimento
uniform float alto = 0.36;         // metade da abertura
uniform float abre = 0.0;          // 0 é um fio de luz, 1 é aberto
uniform float corre = 1.0;         // o fio riscando de uma ponta à outra
uniform float ponta = 2.0;         // 2 folha, 12 faixa comprida
uniform float idade = 0.0;
uniform float semente = 0.0;
uniform float forca = 1.0;         // brilho da beira; estoura ao abrir e ao fechar
uniform float some = 0.0;
uniform float fundo = 1.0;         // tamanho do que há lá dentro
uniform float camadas = 1.0;       // 0 no gráfico Baixo
uniform vec3 cor : source_color = vec3(1.0, 0.13, 0.16);
uniform vec3 cor2 : source_color = vec3(0.32, 0.10, 0.75);
varying vec3 pl;
varying vec3 cl;
varying float larg;
float h1(float x) { return fract(sin(x * 91.345 + semente) * 4375.5453); }
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
float boca(float x) {              // meia abertura neste ponto do comprimento
	float u = clamp(abs(x) / meio, 0.0, 1.0);
	float p = 1.0 - pow(u, ponta);
	return alto * abre * p * (1.0 + 0.10 * sin(x * 3.1 / meio + semente));
}
void vertex() {
	larg = 0.055 + 0.030 * alto + 0.0022 * length(CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	float x = VERTEX.x * (meio + larg * 0.4);
	pl = vec3(x, VERTEX.y * (boca(x) + larg * 2.6), 0.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	mat3 b = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	cl = transpose(b) * (CAMERA_POSITION_WORLD - o);
	VERTEX = (VIEW_MATRIX * vec4(o + b * pl, 1.0)).xyz;
}
// cristais que crescem da beira para dentro, vistos numa profundidade: x cobertura, y claro ou escuro, z ponta
vec3 cristal(vec2 q, float grao, float tam, float s) {
	float e = boca(q.x) - abs(q.y);
	float lado = q.y > 0.0 ? 1.0 : -1.0;
	float c = q.x * grao + abs(q.y) * grao * 0.55 * (h1(s) - 0.5) + lado * 7.3 + s;
	float i = floor(c), f = fract(c);
	float alt = tam * (0.25 + 0.95 * h1(i * 1.7 + s)) * smoothstep(0.0, 0.5, boca(q.x) / max(alto, 0.01) + 0.15);
	float torto = 0.25 + 0.5 * h1(i + s * 3.0);
	float t = f < torto ? f / torto : (1.0 - f) / (1.0 - torto);
	float dentro = alt * t - max(e, 0.0);
	return vec3(e < 0.0 ? 1.0 : step(0.0, dentro), f < torto ? 1.0 : 0.35 + 0.3 * h1(i), smoothstep(0.06 * tam, 0.0, dentro) * step(0.0, dentro));
}
void fragment() {
	vec3 r = pl - cl;
	vec2 inc = r.xy / max(abs(r.z), 0.16 * length(r));
	float e = boca(pl.x) - abs(pl.y);
	float ponto = smoothstep(meio + larg * 0.4, meio - larg * 0.6, abs(pl.x));
	ponto *= smoothstep(corre * 2.2 - 1.1, corre * 2.2 - 1.25, pl.x / meio * -1.0 * -1.0);
	float forma = abre * alto;
	vec3 c = vec3(0.0);
	float a = 0.0;
	if (e > 0.0 && forma > 0.004) {
		a = 1.0;
		float D = fundo * alto;
		// lá no fundo: o redemoinho
		vec2 q3 = pl.xy + inc * D * 3.2;
		vec2 g = q3 / (D * 2.1);
		float rr = length(g) + 0.02;
		float an = atan(g.y, g.x) + 1.5 / (rr + 0.35) + idade * 0.35 + semente;
		float faixa = n(vec2(an * 2.55 + n(g * 1.6 + semente) * 2.6, log(rr) * 2.4 - idade * 0.55));
		float fina = n(vec2(an * 7.0 + faixa * 3.0, log(rr) * 9.0 - idade * 0.9 + 5.0));
		c = mix(vec3(0.004, 0.002, 0.012), cor2 * 0.20, smoothstep(0.38, 0.72, faixa));
		c = mix(c, cor2 * 0.95, smoothstep(0.66, 0.70, faixa) * smoothstep(0.35, 0.6, fina));
		c = mix(c, cor * 0.85, smoothstep(0.60, 0.66, fina) * smoothstep(0.62, 0.50, abs(faixa - 0.42) * 6.0) * smoothstep(3.0, 0.4, rr));
		// braços da espiral: véus acesos com a borda viva
		float veu = n(vec2(an * 1.27 + 4.0, log(rr) * 1.3 - idade * 0.4 + 11.0));
		c += cor * (smoothstep(0.50, 0.66, veu) * smoothstep(0.70, 0.665, veu)) * exp(-rr * 0.9) * 1.1;
		c += cor * exp(-rr * 3.2) * 0.9 + mix(cor, vec3(1.0), 0.7) * exp(-rr * 8.0);
		// riscos de luz perdidos
		float rs = n(vec2(q3.x * 3.0 / D + q3.y * 1.2 / D, q3.y * 22.0 / D + semente * 3.0));
		c += mix(cor, vec3(1.0, 0.8, 0.6), 0.7) * smoothstep(0.93, 0.97, rs);
		if (camadas > 0.5) {
			// paredes de cristal: a mais funda primeiro
			vec3 k2 = cristal(pl.xy + inc * D * 1.5, 3.4 / alto * 0.42, alto * 0.72, 2.0 + semente);
			c = mix(c, mix(vec3(0.010, 0.004, 0.030), cor2 * 0.30, k2.y), k2.x);
			c += cor2 * 0.55 * k2.z;
		}
		vec3 k1 = cristal(pl.xy + inc * D * 0.45, 5.0 / alto * 0.42, alto * 0.42, 9.0 + semente);
		c = mix(c, mix(cor * 0.07, cor * 0.52, k1.y * k1.y), k1.x);
		c += cor * 0.8 * k1.z;
		// perto da beira a luz dela pinta para dentro
		c += cor * 0.85 * exp(-e / (larg * 0.75)) * forca;
	}
	// a beira: branca no fio, cor em volta, e o clarão que vaza para o ar
	float d = abs(e);
	float fio = exp(-pow(d / (larg * 0.17), 2.0));
	float brilho = exp(-d / (larg * 0.42)) * smoothstep(larg * 2.6, larg * 0.6, d);
	c += (mix(cor, vec3(1.0, 0.93, 0.88), 0.85) * fio * 1.25 + cor * brilho * 0.75) * forca;
	a = max(a, clamp(fio, 0.0, 1.0));
	float vis = ponto * (1.0 - some);
	ALBEDO = c * vis;
	ALPHA = a * vis;
}
