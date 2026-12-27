shader_type spatial;
// água caindo: despenca com o peso e o freio do ar, então acelera até uns 90 km/h e daí não passa. Na beira é lisa e esverdeada;
// logo se rasga em tufos de cabeça densa e cauda desfiada, que chegam embaixo já virando vapor
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D agua : filter_linear_mipmap, repeat_enable;   // r tufo, g fio, b vapor, a luz no relevo
uniform vec3 color : source_color = vec3(0.55, 0.82, 0.95);
uniform vec3 claro : source_color = vec3(1.0);      // luz do dia que chega nela
uniform float flat_water = 0.0;
varying float alt;
const float VT = 26.0;                 // velocidade em que o ar segura a água (m/s)
// segundos de queda até m metros abaixo da beira
float tempo_de(float m) {
	float u = 9.8 * m / (VT * VT);
	return VT / 9.8 * (u + log(1.0 + sqrt(1.0 - exp(-2.0 * u))));
}
varying vec3 wp;
varying vec3 ex;                       // de um lado a outro da cortina
uniform vec4 corpo = vec4(0.0);        // quem está debaixo dela, e quanto
uniform vec3 deita = vec3(0.0, 1.0, 0.0);
uniform vec4 furo[3];                  // buracos de energia: lugar e tamanho
void vertex() {
	alt = length(MODEL_MATRIX[1].xyz);
	ex = normalize(vec3(MODEL_MATRIX[0].x, 0.0, MODEL_MATRIX[0].z) + 0.00001);
	if (flat_water < 0.5) {
		// as golfadas engordam a queda enquanto descem com ela
		float s = tempo_de(UV.y * max(alt, 20.0)) - TIME;
		float solto = smoothstep(0.02, 0.35, UV.y) * (1.0 - pow(abs(UV.x * 2.0 - 1.0), 3.0));
		VERTEX.z += (sin(s * 3.1 + UV.x * 5.0) + 0.6 * sin(s * 5.3 - UV.x * 11.0)) * 0.020 * solto;
		VERTEX.x += sin(s * 2.2 + 1.7) * 0.018 * solto;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (flat_water > 0.5) {
		float r = length(UV - 0.5) * 2.0;
		float w = texture(grain, UV * 3.0 + vec2(TIME * 0.03, 0.0)).r;
		float w2 = texture(grain, UV * 7.0 - vec2(TIME * 0.05, TIME * 0.02)).r;
		float ring = smoothstep(0.62, 0.95, sin((r * 7.0 - TIME * 0.6 + w * 1.4) * 6.2832) * 0.5 + 0.5) * (1.0 - r) * smoothstep(0.42, 0.60, w2);
		vec3 c = mix(color * color * vec3(0.30, 0.52, 0.55), color * 0.75, smoothstep(0.40, 0.62, w2) * 0.35 + r * 0.25);
		ALBEDO = mix(c, vec3(0.95), ring * 0.55 + smoothstep(0.93, 1.0, r + (w - 0.5) * 0.12) * 0.55) * claro;
		ALPHA = 0.90;
	} else {
		float m = UV.y * max(alt, 20.0);
		float s = tempo_de(m), ag = s - TIME;
		float vel = VT * sqrt(1.0 - exp(-2.0 * 9.8 * (m + 0.4) / (VT * VT)));
		float larga = 21.0;
		float X = (UV.x - 0.5) * larga;                                   // metros de um lado ao outro
		float solta = smoothstep(0.015, 0.30, UV.y);                      // quanto já se desmanchou
		float x2 = UV.x * 2.0 - 1.0;
		float lento = texture(agua, vec2(X * 0.021 + 0.3, ag * 0.16)).b;
		float X2 = X + (lento - 0.5) * 1.5 * solta;
		// água devagar pede desenho mais comprido no tempo: troca de escala a cada vez que a velocidade dobra, sem emenda
		float e = clamp(log2(VT / vel), 0.0, 4.0);
		float k0 = 2.0 * floor((e + 1.0) * 0.5), k1 = 2.0 * floor(e * 0.5) + 1.0;
		vec4 t0 = texture(agua, vec2(X2 * 0.070 + k0 * 0.13, ag * 0.62 * exp2(-k0)));
		vec4 t1 = texture(agua, vec2(X2 * 0.070 + k1 * 0.13 + 0.4, ag * 0.62 * exp2(-k1)));
		vec4 g = mix(t1, t0, abs(mod(e, 2.0) - 1.0));
		// tufos menores por cima, um pouco mais depressa: de perto é o que se vê
		vec4 p = texture(agua, vec2(X2 * 0.21 + 0.37, ag * 1.35));
		vec4 q = texture(agua, vec2(X2 * 0.70 + 0.11, ag * 3.3));
		float perto = 1.0 - smoothstep(18.0, 70.0, length(VERTEX));
		float a = g.r, b = p.r, f = mix(0.5, q.r, 0.35 + 0.65 * perto);
		float v = g.r * 0.46 + p.r * 0.34 + f * 0.20;
		float beirada = 1.0 - x2 * x2;                                      // grossura da água no olhar
		float borda = 1.0 - abs(x2);
		// de cheia no meio a rasgada nas beiras
		float falta = mix(0.08, 0.23, solta) + (1.0 - smoothstep(0.0, 0.75, beirada)) * 0.62 - 0.20 * smoothstep(0.55, 1.0, UV.y) * beirada;
		float cheio = smoothstep(falta - 0.10, falta + 0.24, v);
		// luz: cabeça do tufo clara, vão entre eles azulado
		float luz = (g.a - 0.5) * 0.75 + (p.a - 0.5) * 0.55 + (q.a - 0.5) * 0.9 * perto + (p.g - 0.5) * 0.30;
		float branco = clamp(smoothstep(0.16, 0.66, v) + luz * 0.55 + 0.10 * lento, 0.0, 1.0);
		vec3 sombra = mix(color * vec3(0.42, 0.56, 0.62), vec3(0.52, 0.63, 0.72), 0.35 + 0.65 * solta);
		vec3 c = mix(sombra, vec3(0.97, 0.985, 1.0), branco);
		c *= 0.86 + 0.14 * sqrt(max(beirada, 0.0));                         // vira para o lado, pega menos sol
		// na beira de cima ainda é um lençol liso, dá para ver o verde da água
		float liso = 1.0 - smoothstep(0.0, 0.055, UV.y);
		vec3 lencol = mix(color * vec3(0.34, 0.50, 0.46), color * vec3(0.92, 1.02, 0.98), smoothstep(0.25, 0.80, g.g * 0.35 + p.r * 0.65));
		c = mix(c, mix(lencol, vec3(0.96), smoothstep(0.66, 0.95, v) * 0.8), liso * 0.85);
		cheio = max(cheio, liso * smoothstep(0.02, 0.22, borda) * 0.80);
		// no pé vira nuvem
		float pe = smoothstep(0.90, 1.0, UV.y);
		c = mix(c, vec3(0.93, 0.96, 0.98), pe * 0.7);
		// a água bate no corpo, abre dos dois lados e só se junta de novo mais abaixo
		float abre = 1.0, racha = 0.0;
		if (corpo.w > 0.01) {
			vec3 q = wp - corpo.xyz;
			float hd = abs(dot(q, ex));
			float topo = mix(0.55, 1.80, clamp(deita.y, 0.0, 1.0));
			float bb = topo - q.y;                                         // metros abaixo da cabeça
			// abóbada em volta da cabeça, larga nos ombros, e a água fecha aos fiapos lá embaixo
			float meia = 0.52 * sqrt(clamp(bb / 0.55, 0.0, 1.0)) * (1.0 - smoothstep(1.8, 5.0, bb)) * corpo.w;
			float fiapo = (b - 0.5) * 0.55 + (f - 0.5) * 0.30;
			float x = hd + fiapo * smoothstep(0.0, 0.8, bb);
			abre = mix(1.0, smoothstep(meia - 0.16, meia + 0.14, x), step(0.0, bb) * step(0.02, meia));
			racha = smoothstep(meia + 0.42, meia + 0.08, x) * step(0.02, meia) * (1.0 - smoothstep(1.6, 4.5, bb)) * (0.35 + 0.9 * smoothstep(0.35, 0.65, b));
			racha = max(racha, exp(-pow(length(vec2(hd, bb * 1.4)) * 2.3, 2.0)) * corpo.w * smoothstep(0.30, 0.60, f + 0.15));      // a coroa em cima da cabeça
		}
		for (int i = 0; i < 3; i++) {
			if (furo[i].w > 0.01) {
				float d = length(wp - furo[i].xyz) + (v - 0.5) * 0.9;
				abre *= smoothstep(furo[i].w * 0.85, furo[i].w, d);
				racha = max(racha, smoothstep(furo[i].w * 1.5, furo[i].w, d));
			}
		}
		c = mix(c, vec3(0.96, 0.98, 1.0), clamp(racha, 0.0, 1.0) * 0.85);
		cheio = max(cheio, racha * 0.9) * abre;
		ALBEDO = c * claro;
		ALPHA = cheio * smoothstep(0.0, 0.10 + 0.16 * solta, borda + (g.b - 0.5) * 0.12) * smoothstep(0.0, 0.006, UV.y) * 0.96;
	}
}
