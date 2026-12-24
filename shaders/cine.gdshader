shader_type spatial;
// lente e película: desfoque pela distância, halo na luz forte, cor de cinema, vinheta e grão
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest, repeat_disable;
uniform float foco = 1.0;         // metros até o que está nítido
uniform float abre = 1.0;         // abertura da lente: mais alto desfoca mais
uniform vec3 sombra = vec3(0.82, 0.98, 1.20);
uniform vec3 luz = vec3(1.02, 1.00, 0.97);
uniform float contraste = 1.0;
uniform float cor = 0.90;
uniform float escuro = 0.0;       // corte para o preto
uniform float raios = 0.0;        // riscos de velocidade nas bordas
uniform float branco = 0.0;
uniform float tinta = 0.0;        // quadro de impacto: 1 tinta preta no papel, -1 o contrário
uniform float exposicao = 0.87;
uniform int amostras = 26;        // menos pontos na lente em celular fraco
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
// (o sampler de profundidade só existe dentro do fragment no modo leve)
#define DIST(U) lin(texture(fundo, U).r, U, INV_PROJECTION_MATRIX)
float lin(float r, vec2 uv, mat4 ip) {
	vec4 v = ip * vec4(uv * 2.0 - 1.0, r * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}
float coc(float d) { return clamp(abs(1.0 / foco - 1.0 / max(d, 0.05)) * abre * 0.030, 0.0, 0.017); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float d0 = DIST(uv);
	float c0 = coc(d0);
	vec3 s = texture(tela, uv).rgb;
	float w = 1.0;
	float an = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5) * 6.283;
	for (int i = 1; i <= amostras; i++) {
		float r = sqrt(float(i) / float(amostras));
		float a = float(i) * 2.39996 + an;
		vec2 o = vec2(cos(a), sin(a)) * r;
		float R = 0.017;
		vec2 p = uv + o * R * vec2(1.0 / asp, 1.0) * max(c0 / R, 0.35);
		float d = DIST(p);
		float c = coc(d);
		float reach = r * max(c0, R * 0.35);
		// quem está nítido não vaza para o fundo; o da frente desfocado vaza por cima
		float k = d > d0 ? min(c, c0) : c;
		float m = smoothstep(reach * 0.75, reach * 1.05 + 0.0004, k);
		vec3 q = texture(tela, p).rgb;
		m *= 1.0 + 1.6 * smoothstep(0.75, 1.0, max(q.r, max(q.g, q.b)));   // luz forte vira bolinha
		s += q * m; w += m;
	}
	vec3 c = s / w;
	// halo
	vec3 h = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785;
		h += max(textureLod(tela, uv + vec2(cos(a) / asp, sin(a)) * 0.030, 4.0).rgb - 0.62, 0.0);
	}
	c += h / 8.0 * vec3(1.0, 0.80, 0.62) * 0.50;
	c *= exposicao;
	// curva de película: preto levantado, ombro macio
	c = max(c, 0.0);
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(l), c, cor);
	vec3 t = mix(sombra, luz, smoothstep(0.08, 0.72, l));
	c *= t;
	c = mix(c, c * c * (3.0 - 2.0 * min(c, 1.0)), 0.55 * contraste);
	c = c / (1.0 + max(c - 0.78, 0.0) * 0.75);
	c = c * 0.972 + vec3(0.016, 0.019, 0.026);
	vec2 q = (uv - 0.5) * vec2(1.0, 0.86);
	c *= 1.0 - 0.36 * smoothstep(0.22, 0.75, length(q));
	float g = fract(sin(dot(floor(FRAGCOORD.xy / 1.3) + floor(TIME * 24.0) * 7.13, vec2(127.1, 311.7))) * 43758.5) - 0.5;
	c += g * 0.030 * (1.0 - 0.6 * l);
	if (raios > 0.0) {
		vec2 z = (uv - vec2(0.5, 0.52)) * vec2(asp, 1.0);
		float a = atan(z.y, z.x) * 28.0;
		float n = fract(sin(floor(a) * 91.7 + floor(TIME * 12.0) * 13.1) * 4375.5);
		float edge = smoothstep(0.42 + 0.45 * n, 1.05, length(z) * 1.25);
		float ray = step(abs(fract(a) - 0.5), 0.46 * edge * n);
		c = mix(c, vec3(1.0, 0.99, 0.96), ray * raios);
	}
	if (abs(tinta) > 0.5) {
		vec2 z = (uv - 0.5) * vec2(asp, 1.0);
		float a = atan(z.y, z.x) * 24.0;
		float n = fract(sin(floor(a) * 57.3) * 4375.5);
		float corta = step(abs(fract(a) - 0.5), 0.40 * n * smoothstep(0.30, 0.95, length(z)));
		float lk = dot(texture(tela, uv).rgb, vec3(0.30, 0.55, 0.15));
		float b = smoothstep(0.24, 0.30, lk);
		b = max(b, corta);
		if (tinta < 0.0) b = 1.0 - b;
		c = mix(vec3(0.05, 0.01, 0.08), vec3(1.0, 0.97, 0.90), b);
	}
	c = mix(c, vec3(1.0), branco);
	ALBEDO = pow(max(c, 0.0), vec3(1.0)) * (1.0 - escuro);
}
