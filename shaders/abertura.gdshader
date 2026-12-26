shader_type canvas_item;
render_mode unshaded;
// A paisagem viva da abertura. Três folhas: a cor recortada do céu, o fundo que corre atrás, e o mapa
// (R distância, G quanto o vento pega, B água). Tudo que se mexe é conta daqui: nada depende do jogo que carrega.
#include "res://shaders/gota.gdshaderinc"
uniform sampler2D cor : filter_linear, repeat_disable;
uniform sampler2D fundo : filter_linear, repeat_disable;
uniform sampler2D pano : filter_linear, repeat_disable;       // a capa, solta do corpo
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float agora = 0.0;
uniform vec4 vista = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec2 cam = vec2(0.0);
uniform float opaco = 1.0;
uniform float corte = 1.0;            // parte da altura que o fundo cobre
uniform vec2 ceu = vec2(0.05, 0.0);   // para onde as nuvens correm
uniform vec3 voo = vec3(0.0);         // ponto de fuga e força: as nuvens vêm na direção de quem olha
uniform float vento = 0.010;
uniform float tremor = 1.0;
uniform float capa = 0.0;             // pano: a onda desce pelo tecido
uniform vec3 agua = vec3(0.0);        // altura do olho sobre a água, inclinação, liga
uniform vec4 raios = vec4(0.0);       // luz entre as folhas: cor e força
uniform vec4 bruma = vec4(0.0);
uniform vec2 bruma_v = vec2(0.02, 0.0);
uniform float bruma_y = 0.6;
uniform vec3 sol = vec3(0.0);
uniform float chama = 0.0;            // lanterna acesa treme
const float T = 0.60086;              // tangente de meio campo de visão
const float ASP = 2.2222;

void fragment() {
	vec2 q = (UV - 0.5) * vista.xy + 0.5 + vista.zw;
	float p = texture(mapa, q).r;
	p = mix(p, texture(mapa, q - cam * p).r, 0.7);
	vec2 uv = q - cam * p;
	vec3 m = texture(mapa, uv).rgb;
	vec2 d = vec2(0.0);
	// rajada que atravessa a cena, e o tremor de cada folha por cima
	float raj = texture(ruido, vec2(uv.x * 0.55 - agora * 0.085, uv.y * 0.22 + agora * 0.013)).r;
	vec4 tecido = vec4(0.0);
	if (capa > 0.0) {
		// só o tecido e a ponta do cabelo mexem; braço, perna e pé ficam inteiros
		uv.y += 0.0030 * sin(agora * 1.15);
		m = texture(mapa, uv).rgb;
		float o = agora * 4.4 - uv.y * 24.0;
		vec2 ab = vec2(sin(o + uv.x * 9.0) * 0.8 + 0.35 * sin(o * 1.7 + 1.0) + (raj - 0.30) * 2.2, 0.35 * sin(o * 0.8)) * m.g * capa;
		tecido = texture(pano, uv + ab);
		tecido.rgb *= 1.0 + 0.16 * cos(o + uv.x * 60.0) * m.g;      // a dobra pega e perde a luz
		d = vec2(sin(agora * 3.1) + 0.5 * sin(agora * 5.3 + 1.0), 0.0) * m.b * 0.0028;
	} else {
		float fino = sin(agora * 2.7 + uv.x * 41.0 + uv.y * 13.0) * 0.30 + sin(agora * 4.3 + uv.x * 87.0 - uv.y * 29.0) * 0.14;
		d = vec2((raj - 0.42) * 3.2 + fino * tremor, 0.16 * sin(agora * 3.1 + uv.x * 63.0)) * m.g * vento;
	}
	float fio = 0.0, brilho = 0.0;
	if (agua.z > 0.0 && m.b > 0.01) {
		float vd = max((uv.y - 0.5) * 2.0 * T + agua.y, 0.004);
		float Z = agua.x / vd, X = (uv.x - 0.5) * 2.0 * T * ASP * Z;
		vec2 c = vec2(X, Z);
		float perto = clamp(5.0 / Z, 0.10, 1.0);
		vec2 a = texture(ruido, c * vec2(0.050, 0.034) + agora * vec2(0.011, 0.008)).rg - 0.45;
		vec2 b = texture(ruido, c.yx * vec2(0.10, 0.16) - agora * vec2(0.017, 0.013)).gr - 0.45;
		vec2 inc = a * 0.55 + b * 0.75;
		if (Z < 21.0) {
			vec2 e = c / CELA_P, base = floor(e), passo = sign(fract(e) - 0.5);
			for (int i = 0; i < 4; i++) {
				vec4 g = gota(base + vec2(float(i & 1), float(i >> 1)) * passo, agora);
				float t = (g.z - NO_AR) * g.w;
				if (t <= 0.0 || t > 4.5) continue;
				vec2 v = c - g.xy;
				float l = length(v) + 0.0001, R = 0.06 + t * 0.34;
				float some = exp(-t * 0.75) * smoothstep(1.62, 1.1, l);
				float x = (l - R) * 9.0, y = (l - R + 0.17) * 11.0, z = (l - R + 0.32) * 13.0;
				inc += v / l * (exp(-x * x) * x * 1.4 + exp(-y * y) * y * 0.7) * some * 1.5;
				fio += (exp(-x * x) + 0.55 * exp(-y * y) * step(0.4, t) + 0.30 * exp(-z * z) * step(0.8, t)) * some;
			}
		}
		d += vec2(inc.x * 0.012, inc.y * 0.022) * perto * m.b;
		brilho = pow(clamp(a.x + b.y + 0.55, 0.0, 1.0), 9.0) * 0.9 * m.b * smoothstep(60.0, 12.0, Z);
	}
	vec4 c = texture(cor, uv + d);
	if (capa > 0.0) c = vec4(mix(c.rgb, tecido.rgb, tecido.a), max(c.a, tecido.a));
	// o fundo corre sem emendar: duas cópias que se revezam
	vec2 s = vec2(q.x, q.y / corte), ande = ceu + (q - voo.xy) * voo.z;
	float f = fract(agora * 0.055), g = fract(f + 0.5);
	vec3 atras = mix(texture(fundo, s - ande * (f - 0.5)).rgb, texture(fundo, s - ande * (g - 0.5)).rgb, abs(f * 2.0 - 1.0));
	vec3 r = mix(atras, c.rgb, c.a);
	r += vec3(0.80, 0.90, 1.0) * (fio * 0.34 * m.b + brilho * 0.30);
	if (chama > 0.0) {
		float quente = smoothstep(0.62, 0.90, c.r) * smoothstep(0.08, 0.30, c.r - c.b) * step(0.5, c.a) * smoothstep(0.02, 0.0, m.g);
		r *= 1.0 + quente * chama * (texture(ruido, vec2(agora * 0.31, 0.37)).g - 0.35) * 2.0;
	}
	if (raios.a > 0.0) {
		float fa = texture(ruido, vec2((uv.x + uv.y * 0.42) * 0.85, 0.2 + agora * 0.012)).r * texture(ruido, vec2((uv.x + uv.y * 0.42) * 2.1 + agora * 0.008, 0.7)).g;
		r += raios.rgb * smoothstep(0.17, 0.42, fa) * raios.a * smoothstep(1.05, 0.1, uv.y);
	}
	if (sol.z > 0.0) {
		vec2 v = (q - sol.xy) * vec2(ASP, 1.0);
		float an = atan(v.y, v.x) * 0.318, l = length(v);
		float ra = texture(ruido, vec2(an * 1.0, agora * 0.018)).g * texture(ruido, vec2(an * 2.0 + 0.3, 0.5 - agora * 0.026)).r;
		r += vec3(1.0, 0.72, 0.42) * smoothstep(0.10, 0.42, ra) * exp(-l * 2.6) * sol.z * mix(1.0, 0.25, c.a);
		r += vec3(1.0, 0.60, 0.30) * exp(-l * 2.2) * 0.10 * sol.z;
	}
	if (bruma.a > 0.0) {
		float n = texture(ruido, q * vec2(0.8, 1.3) - agora * bruma_v).r * 0.65 + texture(ruido, q * vec2(1.7, 2.4) - agora * bruma_v * 1.7).b * 0.35;
		r = mix(r, bruma.rgb, smoothstep(0.38, 0.78, n) * bruma.a * smoothstep(bruma_y - 0.22, bruma_y + 0.25, q.y));
	}
	vec2 z = UV - 0.5;
	r *= 1.0 - dot(z, z) * 0.55;
	COLOR = vec4(r, clamp((opaco * 1.7 - texture(ruido, UV * vec2(0.9, 0.42)).r) / 0.7, 0.0, 1.0) * step(0.001, opaco));
}
