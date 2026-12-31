shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, blend_premul_alpha;
// O CONTATO. Uma folha só, na ordem que os olhos leem: clarão branco já no tamanho inteiro, estrela pontuda que segura e afina,
// linhas de foco que apontam para o golpe e um anel que abre. k é o tempo de 0 a 1.
#include "luz_ki.gdshaderinc"
uniform vec3 cor : source_color = vec3(1.0, 0.5, 0.1);
uniform float k = 0.0;
uniform float forte = 0.0;
uniform float semente = 0.0;
void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float s = length(MODEL_MATRIX[0].xyz);
	VERTEX = c.xyz + vec3(VERTEX.xy * s, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = atan(p.y, p.x);
	vec3 c = vec3(0.0); float al = 0.0;
	// estrela: pontas desiguais, nunca um asterisco certinho
	float est = 0.0, fina = 1.0 - smoothstep(0.24, 0.80, k);
	int n = forte > 0.5 ? 11 : 8;
	for (int i = 0; i < n; i++) {
		float s1 = kh(vec2(float(i) * 3.7, semente)), s2 = kh(vec2(float(i) * 5.3 + 2.0, semente));
		float an = (float(i) + (s1 - 0.5) * 0.9) * 6.2831 / float(n) + semente;
		vec2 d = vec2(cos(an), sin(an));
		float lon = mix(0.30, 0.86, s2 * s2) * (0.85 + 0.25 * smoothstep(0.0, 0.2, k));
		float x = dot(p, d), y = abs(dot(p, vec2(-d.y, d.x)));
		float w = mix(0.060, 0.115, s1) * fina * (1.0 - x / lon);
		if (x > 0.0 && x < lon) est = max(est, 1.0 - y / max(w, 0.0005));
	}
	est = max(est, 1.0 - r / (0.17 * fina + 0.001));
	float on = smoothstep(0.0, 0.10, est);
	c = mix(cor, vec3(1.0, 1.0, 0.97), smoothstep(0.14, 0.34, est)) * on; al = on;
	// clarão
	float cl = exp(-r * 7.0) * 1.7 + exp(-r * 2.8) * 0.42;
	c += mix(cor, vec3(1.0), 0.25) * cl * pow(1.0 - k, 3.0);
	// linhas de foco: o meio fica limpo
	float m = 58.0, id = floor((a / 6.2831 + 0.5) * m), f = abs(fract((a / 6.2831 + 0.5) * m) - 0.5) * 2.0;
	float s3 = kh(vec2(id, semente + 4.0)), de = 0.40 + 0.26 * s3 + 0.35 * k;
	float ln = step(0.58 - 0.18 * forte, kh(vec2(id, semente + 9.0))) * step(de, r) * smoothstep(1.0, 0.88, r);
	ln *= step(f, 0.80 * smoothstep(de, 1.0, r) * (1.0 - smoothstep(0.10, 0.42, k)));
	c = mix(c, vec3(1.0), ln * 0.9); al = max(al, ln * 0.85);
	// anel
	float ra = 0.12 + 0.66 * (1.0 - pow(1.0 - k, 3.0)), wi = 0.075 * (1.0 - k) * forte;
	float q = 1.0 - abs(r - ra) / max(wi, 0.001);
	float g = smoothstep(k * 1.1 + 0.10, k * 1.1 + 0.24, q * 0.6 + kv(vec2((a / 6.2831 + 0.5) * 22.0, 3.0 + semente), 22.0) * 0.6) * step(0.0, q);
	c += mix(cor, vec3(1.0), 0.45) * g * (1.0 - k); al = max(al, g * 0.4 * (1.0 - k));
	ALBEDO = c; ALPHA = clamp(al, 0.0, 1.0);
}
