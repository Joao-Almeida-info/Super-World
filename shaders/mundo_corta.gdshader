shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// O CORTE QUE PARTE A PAISAGEM. Uma folha na frente da câmera: tudo que está atrás de quem cortou, e acima da linha, escorrega por cima do resto,
// e pela fresta entra o sol. Quem está perto (`perto` metros) não é cortado.
uniform sampler2D tela : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
uniform vec2 a = vec2(0.0, 0.5);       // onde a linha cruza a esquerda e a direita da tela (y)
uniform float fio = 0.0;               // o traço fino, na hora do golpe
uniform float corre = 0.0;             // até onde ele já correu
uniform float abre = 0.0;              // 0 fechado, 1 aberto
uniform float clarao = 0.0;
uniform float perto = 15.0;
uniform vec3 sol : source_color = vec3(1.0, 0.86, 0.58);
uniform float tempo = 0.0;
uniform float sombra = 0.0;            // céu de tempestade antes do golpe: escurece o que está longe
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0)), f.x), f.y); }
float longe(vec2 q, float z, mat4 inv) {
	vec4 v = inv * vec4(q * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}
void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }
void fragment() {
	vec2 q = SCREEN_UV;
	float larg = 0.0;
	vec3 c = textureLod(tela, q, 0.0).rgb;
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float linha = mix(a.x, a.y, q.x);
	vec2 dir = normalize(vec2(asp, a.y - a.x));
	float d = (q.y - linha) * dir.x;                     // distância até a linha, em alturas de tela
	float ponta = smoothstep(corre, corre - 0.02, q.x);
	if (longe(q, textureLod(fundo, q, 0.0).r, INV_PROJECTION_MATRIX) > perto) {
		// borda rasgada: o que se abriu não é uma régua
		float u = clamp(q.x, 0.0, 1.0);
		larg = abre * 0.052 * pow(sin(3.1416 * clamp(0.04 + u * 0.92, 0.0, 1.0)), 0.45) * (0.85 + 0.30 * n(vec2(q.x * 5.0, 2.0)));
		float e = d + (n(vec2(q.x * 26.0, 7.0)) - 0.5) * 0.006 * abre;
		if (e > 0.0 && abre > 0.0) {
			vec2 s = q - vec2(0.055 * abre, larg / dir.x * 0.9);
			s.x = abs(s.x);
			if (longe(s, textureLod(fundo, s, 0.0).r, INV_PROJECTION_MATRIX) > perto) c = textureLod(tela, s, 0.0).rgb;
			c *= 1.0 - 0.60 * abre * smoothstep(larg + 0.07, larg, e) * step(larg, e);      // a beirada de cima faz sombra
		}
		if (e > 0.0 && e < larg) {
			float m = e / larg;
			c = mix(vec3(1.25, 0.72, 0.28), vec3(1.0, 0.97, 0.88) * 1.25, smoothstep(0.0, 0.35, m) * smoothstep(1.0, 0.65, m));
		}
		// o sol vaza para os dois lados, em faixas
		float raio = 0.55 + 0.45 * n(vec2(q.x * 9.0 - q.y * 3.0 + tempo * 0.10, 1.0));
		c += sol * abre * (0.42 * exp(-abs(e - larg * 0.5) * 20.0) + 0.16 * exp(-abs(e - larg * 0.5) * 5.0) * raio);
	}
	if (sombra > 0.0) {
		float z = longe(q, textureLod(fundo, q, 0.0).r, INV_PROJECTION_MATRIX);
		float l = dot(c, vec3(0.3, 0.6, 0.1));
		vec3 e = mix(vec3(l), c, 0.55) * mix(vec3(0.80, 0.84, 0.92), vec3(0.30, 0.34, 0.44), smoothstep(12.0, 400.0, z));
		c = mix(c, e, sombra * smoothstep(perto * 0.4, perto, z) + sombra * 0.35 * (1.0 - smoothstep(perto * 0.4, perto, z)) * 0.0);
	}
	if (fio > 0.0 && ponta > 0.0) {
		float g = 0.0012 + 0.0035 * fio;
		float k = exp(-abs(d) / g) + 0.35 * exp(-abs(d) / (g * 7.0));
		c += vec3(0.92, 0.96, 1.0) * k * fio * 1.6 * ponta * (longe(q, textureLod(fundo, q, 0.0).r, INV_PROJECTION_MATRIX) > 6.0 ? 1.0 : 0.0);
	}
	c = mix(c, vec3(1.0), clarao);
	ALBEDO = c;
	ALPHA = 1.0;
}
