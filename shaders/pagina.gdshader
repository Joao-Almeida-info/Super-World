shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A PÁGINA. O mundo é desenhado em papel, e a Nanquim é a única que corta o papel. Duas partes na mesma malha:
// uv2.x 0 = o que existe atrás (um desenho a tinta, com fundo que anda); 1 e -1 = as duas abas de papel que se enrolam para fora do corte.
uniform float meio = 2.0;       // metade do comprimento do corte
uniform float alto = 0.5;       // metade da abertura quando está escancarado
uniform float abre = 0.0;
uniform float corre = 1.0;      // o corte andando de uma ponta à outra
uniform float semente = 0.0;
uniform float tempo = 0.0;
uniform vec3 cor : source_color = vec3(0.8, 0.1, 0.1);
const vec3 TINTA = vec3(0.030, 0.026, 0.036);
const vec3 PAPEL = vec3(0.93, 0.87, 0.73);
varying vec3 pl;
varying vec3 cl;
varying float beira;
varying float vira;
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
float boca(float x) {
	float u = clamp(abs(x) / meio, 0.0, 1.0);
	float ja = smoothstep(corre * 2.3 - 1.0, corre * 2.3 - 1.45, x / meio);
	return alto * abre * pow(1.0 - u * u, 0.8) * (0.80 + 0.40 * n(vec2(x * 1.3 + semente, 2.0))) * ja;
}
float dente(float x, float l) { return (n(vec2(x * 7.0 + l * 9.0, semente)) - 0.5) * 0.10 + (n(vec2(x * 23.0, semente + l * 5.0)) - 0.5) * 0.045; }
void vertex() {
	float x = VERTEX.x * meio;
	float b = boca(x);
	float l = UV2.x;
	vec3 p;
	if (abs(l) < 0.5) {
		p = vec3(x, VERTEX.y * (b + 0.03 * step(0.004, b)), -0.02);
		beira = 0.0; vira = 0.0;
	} else {
		// a aba tem o tamanho do que foi aberto; enrola num rolo que aperta para a ponta
		float s = VERTEX.y;                        // 0 na dobra, 1 na ponta rasgada
		float comp = b * 1.25 + dente(x, l) * smoothstep(0.0, 0.15, b);
		float ang = (2.4 + 1.3 * n(vec2(x * 0.9, semente + l * 3.0))) * smoothstep(0.0, 0.25, abre);
		float a = ang * s;
		float r = comp / max(ang, 0.05);
		p = vec3(x + sin(x * 3.0 + l) * 0.03 * s, l * (b - sin(a) * r * 0.55 + (1.0 - cos(a)) * r * 0.25), (1.0 - cos(a)) * r + 0.02);
		beira = s; vira = a;
	}
	pl = p;
	cl = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX = p;
}
float serra(float x, float a, float s) { return a * (n(vec2(x * 1.1 + s, s)) * 0.65 + n(vec2(x * 3.7 + s, s * 2.0)) * 0.27 + n(vec2(x * 13.0, s)) * 0.08); }
void fragment() {
	vec3 c;
	if (abs(UV2.x) < 0.5) {
		if (boca(pl.x) < 0.004) discard;
		// três planos lá dentro, cada um mais longe: quem anda em volta vê um passar na frente do outro
		vec3 r = pl - cl;
		vec2 inc = r.xy / max(abs(r.z), 0.2 * length(r));
		float fib = n(pl.xy * 60.0) * 0.04;
		c = PAPEL * (0.95 + fib);
		vec2 q = pl.xy + inc * 5.0;
		float lua = length(q - vec2(0.9, 1.5));
		c = mix(c, cor, smoothstep(0.84, 0.80, lua) * (0.85 + 0.3 * n(q * 9.0)));
		for (int i = 0; i < 4; i++) {
			float f = float(i);
			vec2 g = pl.xy + inc * (3.8 - f * 1.05);
			float alt = serra(g.x, 2.5 - f * 0.40, 3.0 + f * 7.0 + semente) - 1.15 - f * 0.16;
			float d = alt - g.y;
			float nev = smoothstep(0.0, 1.2, d);       // embaixo de cada serra a tinta vira névoa
			float tom = mix(0.60, 0.05, f / 3.0);
			vec3 m = mix(mix(TINTA, PAPEL, tom), PAPEL * 0.96, nev * 0.80 * (1.0 - f * 0.22));
			m = mix(m, TINTA, smoothstep(0.62, 0.70, n(g * vec2(8.0, 2.6) + f * 9.0)) * 0.55 * (1.0 - nev));
			c = mix(c, m, smoothstep(0.0, 0.03, d));
			c = mix(c, TINTA, smoothstep(0.045, 0.0, abs(d - 0.02)) * (0.5 + 0.16 * f));
		}
		// pingos que caem lá dentro
		vec2 ch = (pl.xy + inc * 0.8) * vec2(9.0, 1.4) + vec2(0.0, tempo * 3.6);
		c = mix(c, TINTA, step(0.93, h(floor(ch))) * smoothstep(0.24, 0.10, abs(fract(ch.x) - 0.5)) * 0.7);
		float e = boca(pl.x) - abs(pl.y);
		c *= 0.45 + 0.55 * smoothstep(0.0, 0.16, e);      // sombra da aba
	} else {
		// o verso do papel: fibra, sombra onde enrola, borda branca onde rasgou
		float luz = 0.62 + 0.38 * cos(vira - 0.9);
		c = PAPEL * (luz > 0.80 ? 1.0 : (luz > 0.52 ? 0.82 : 0.60)) * (0.94 + 0.10 * n(vec2(pl.x * 40.0, beira * 14.0)));
		c = mix(c, vec3(1.0, 0.98, 0.92), smoothstep(0.90, 0.95, beira + dente(pl.x * 2.0, 3.0)));
		c = mix(c, TINTA, smoothstep(0.985, 0.995, beira));
		float man = n(vec2(pl.x * 2.0 + semente, beira * 2.2));
		c = mix(c, TINTA, smoothstep(0.64, 0.70, man) * 0.88);      // tinta que atravessou a folha
		c = mix(c, TINTA, smoothstep(0.05, 0.0, beira) * 0.7);
		if (boca(pl.x) < 0.012) discard;
	}
	ALBEDO = c;
}
