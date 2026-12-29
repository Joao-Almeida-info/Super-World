shader_type spatial;
// marca de pé na neve: a sola afunda, a beira sobe, e o sol diz qual parede fica no escuro
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform vec3 sol_dir = vec3(0.4, 0.8, 0.3);
uniform float luz = 1.0;
varying vec3 dado;      // quanto já sumiu, lado, fundura
varying vec2 sol2;
void vertex() {
	dado = INSTANCE_CUSTOM.xyz;
	vec3 l = sol_dir * mat3(MODEL_MATRIX);
	sol2 = vec2(l.x / length(MODEL_MATRIX[0].xyz), l.z / length(MODEL_MATRIX[2].xyz));
}
float elipse(vec2 p, vec2 c, vec2 r) { vec2 q = (p - c) / r; return (length(q) - 1.0) * min(r.x, r.y); }
float une(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
// sola em metros: planta larga, arco cavado do lado de dentro, calcanhar redondo
float sola(vec2 p) {
	float d = elipse(p, vec2(0.004, 0.066), vec2(0.044, 0.072));
	d = une(d, elipse(p, vec2(0.002, -0.088), vec2(0.032, 0.042)), 0.030);
	return une(d, elipse(p, vec2(0.012, -0.015), vec2(0.022, 0.060)), 0.018);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.30, 0.46);
	p.y = -p.y;
	p.x *= dado.y;
	p *= 0.92;
	float gr = fract(sin(dot(floor(UV * 46.0), vec2(12.9, 78.2))) * 43758.5);
	float d = sola(p) + (gr - 0.5) * 0.006;
	vec2 g = vec2(sola(p + vec2(0.004, 0.0)) - sola(p - vec2(0.004, 0.0)), sola(p + vec2(0.0, 0.004)) - sola(p - vec2(0.0, 0.004))) / 0.008;
	g.x *= dado.y;
	float parede = smoothstep(0.004, -0.006, d) * smoothstep(-0.026, -0.008, d);
	float fundo = smoothstep(0.0, -0.012, d);
	float beira = smoothstep(0.000, 0.008, d) * smoothstep(0.034, 0.010, d);
	float lado = dot(normalize(g + 0.0001), normalize(sol2 + 0.0001));
	// dentro do buraco quem está do lado do sol fica no escuro; do lado de fora é o contrário
	vec3 c = vec3(0.50, 0.60, 0.78) * luz;
	float a = fundo * 0.62 + parede * 0.36 * smoothstep(-0.3, 0.8, lado);
	vec3 alto = vec3(1.0) * luz;
	float b = beira * (0.55 * smoothstep(-0.2, 0.9, lado) + 0.12) + parede * 0.35 * smoothstep(0.2, 1.0, -lado);
	float s = beira * 0.28 * smoothstep(0.2, 0.9, -lado);
	float t = a + b + s;
	ALBEDO = (c * (a + s) + alto * b) / max(t, 0.001);
	ALPHA = clamp(t, 0.0, 0.92) * dado.z * (1.0 - smoothstep(0.55, 1.0, dado.x));
}
