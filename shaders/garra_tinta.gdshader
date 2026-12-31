shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, skip_vertex_transform;
// O que sai de dentro da costura: garras de pedra preta com brasa nas rachaduras. Crescem tortas, seguram a beira, e quando ela fecha voam em pedaços.
uniform float idade = -1.0;        // desde que começaram a sair
uniform float fim = -1.0;          // desde que a costura fechou
uniform vec3 cor : source_color = vec3(1.0, 0.13, 0.16);
uniform vec3 cor2 : source_color = vec3(0.32, 0.10, 0.75);
varying vec3 pc;
varying float s0;
varying float tipo;
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	float d = idade - INSTANCE_CUSTOM.x;
	tipo = INSTANCE_CUSTOM.y; s0 = INSTANCE_CUSTOM.z;
	float tempo = mix(0.42, 0.13, tipo);
	float s = 1.0 - pow(1.0 - clamp(d / tempo, 0.0, 1.0), 3.0);
	float y = VERTEX.y;
	vec3 p = VERTEX;
	pc = VERTEX;
	// a casca é irregular: pedra, não chifre liso
	float br = n(vec2(y * 7.0 + s0 * 30.0, atan(p.z, p.x) * 1.4 + 9.0));
	p.xz *= mix(1.0, 0.70 + 0.60 * br, (1.0 - tipo * 0.7) * (1.0 - y * 0.6));
	// ela se desenrola enquanto sai: primeiro reta, depois a ponta dobra de volta
	float curva = mix(1.05, 0.16, tipo) * s * (1.0 + 0.10 * sin(idade * 5.0 + s0 * 9.0));
	float a = curva * y * y;
	vec3 q = vec3(p.x + sin(a) * y * 0.62, y * mix(1.0, cos(a), 0.72), p.z);
	q *= vec3(s, s, s) * step(0.001, s);
	vec3 v = (MODEL_MATRIX * vec4(q, 0.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	if (fim >= 0.0) {
		vec3 fora = normalize(MODEL_MATRIX[1].xyz + vec3(sin(s0 * 40.0), 0.6, cos(s0 * 31.0)) * 0.6);
		float k = 1.0 - exp(-fim * 3.2);
		o += fora * k * (2.4 + 3.5 * s0) + vec3(0.0, -3.6, 0.0) * fim * fim;
		float g = fim * (6.0 + 9.0 * s0);
		v = vec3(v.x * cos(g) - v.y * sin(g), v.x * sin(g) + v.y * cos(g), v.z) * 0.42 * (1.0 - smoothstep(0.35, 0.85, fim));
	}
	VERTEX = (VIEW_MATRIX * vec4(o + v, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 nn = normalize(NORMAL);
	float lado = atan(pc.z, pc.x);
	float r1 = n(vec2(pc.y * 6.0 + s0 * 40.0, lado * 1.6)), r2 = n(vec2(pc.y * 17.0, lado * 4.0 + s0 * 20.0));
	float luz = clamp(nn.y * 0.55 + 0.45, 0.0, 1.0);
	vec3 pedra = mix(vec3(0.012, 0.006, 0.030), cor2 * 0.34, luz * (0.45 + 0.55 * r2));
	vec3 verm = mix(cor * 0.10, cor * 0.95, luz * (0.5 + 0.5 * r2));
	vec3 c = mix(pedra, verm, tipo * step(0.30, fract(s0 * 7.0)));
	// brasa nas rachaduras, mais viva perto da raiz
	float racha = smoothstep(0.075, 0.015, abs(r1 - 0.5)) * smoothstep(1.0, 0.25, pc.y);
	float quente = 0.75 + 0.25 * sin(idade * 9.0 + pc.y * 8.0);
	c = mix(c, cor * 1.1, racha * quente * (1.0 - tipo * 0.5));
	c = mix(c, vec3(1.0, 0.82, 0.55), smoothstep(0.024, 0.0, abs(r1 - 0.5)) * smoothstep(0.7, 0.1, pc.y) * quente * 0.8);
	c += cor * pow(1.0 - abs(dot(nn, normalize(VIEW))), 3.0) * 0.55;
	if (fim >= 0.0) c = mix(c, mix(cor, vec3(1.0, 0.85, 0.55), 0.6), smoothstep(0.45, 0.0, pc.y) * 0.9);
	ALBEDO = c;
}
