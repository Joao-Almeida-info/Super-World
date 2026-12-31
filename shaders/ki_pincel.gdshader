shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A AURA: pinceladas vivas. Cada uma nasce num ponto do corpo, corre para onde o fluxo vai, faz a curva da mão e seca pela cauda.
// Beirada de tinta preta, a cor do ki no meio, papel onde o pincel falhou. Na frente do corpo sobra só um fio: o rosto nunca some.
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 dir = vec3(0.0, 1.0, 0.0);
uniform vec3 body[14];
uniform float power = 0.0;
uniform float reach = 1.0;
uniform float outra = 0.0;
const vec3 TINTA = vec3(0.012, 0.010, 0.020);
const vec3 PAPEL = vec3(0.97, 0.94, 0.84);
varying float rnd;
varying float cab;
varying float cauda;
varying float tapa;
varying float gros;
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
vec3 caminho(float s, vec3 base, vec3 a, vec3 b, float an, float r2, float r3, float comp) {
	float g = an + s * (r3 - 0.5) * 2.4;
	float rad = 0.16 + 0.24 * r2 + 0.16 * sin(s * 3.1416) * (0.6 + r3) - 0.10 * s * s;
	float onda = sin(s * 5.0 - TIME * 4.0 + r2 * 20.0) * 0.07 * s;
	return base + (a * cos(g) + b * sin(g)) * (rad + onda) + dir * (s * comp - 0.10);
}
void vertex() {
	float id = float(INSTANCE_ID) + outra;
	float grande = step(h1(id + 3.0), 0.42);
	float sp = mix(1.7, 1.05, grande) * (0.85 + 0.4 * h1(id + 5.0)) * (0.85 + 0.30 * reach);
	float c = TIME * sp + h1(id) * 7.0;
	float cyc = floor(c), life = fract(c);
	rnd = h1(id * 1.7 + cyc * 13.1);
	float r2 = h1(id * 2.3 + cyc * 7.7), r3 = h1(id * 4.1 + cyc * 3.3);
	vec3 base = body[int(rnd * 13.99)];
	vec3 a = normalize(cross(dir, abs(dir.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 b = cross(dir, a);
	float an = r2 * 6.2831;
	float comp = mix(0.60, 1.35, grande) * (0.70 + 0.6 * r3) * (0.45 + 0.75 * reach);
	float s = VERTEX.y;
	vec3 p = caminho(s, base, a, b, an, r2, r3, comp);
	vec3 q = caminho(s + 0.03, base, a, b, an, r2, r3, comp);
	vec3 vp = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz, vq = (MODELVIEW_MATRIX * vec4(q, 1.0)).xyz;
	vec3 lado = cross(vq - vp, vp);
	lado = length(lado) > 0.0001 ? normalize(lado) : vec3(1.0, 0.0, 0.0);
	float ref_z = min((MODELVIEW_MATRIX * vec4(base, 1.0)).z, (MODELVIEW_MATRIX * vec4(body[3], 1.0)).z + 0.10);
	tapa = smoothstep(-0.12, 0.06, vp.z - ref_z);
	cab = min(life * 1.9, 1.0);
	cauda = max(0.0, life * 1.9 - 0.9);
	// o pincel encosta fino, aperta no meio e sai em ponta
	float ponta = max(cab, 0.02);
	float u = clamp((s - cauda) / max(ponta - cauda, 0.02), 0.0, 1.0);
	gros = pow(sin(3.1416 * pow(u, 0.75)), 0.8);
	float larg = mix(0.055, 0.165, grande) * (0.7 + 0.5 * r2) * gros * mix(0.50, 1.0, power) * step(0.03, power) * mix(1.0, 0.30, tapa);
	VERTEX = vp + lado * VERTEX.x * larg;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	float x = UV.x * 2.0 - 1.0, s = UV.y;
	if (s > cab || s < cauda || power < 0.02) discard;
	float pelo = vn(vec2(x * 4.0 + rnd * 40.0, s * 2.2 + rnd * 9.0));
	float grao = vn(vec2(x * 2.2 + rnd * 20.0, s * 9.0));
	float seca = smoothstep(0.35, 1.0, cauda) + smoothstep(0.30, 0.0, s - cauda) * 0.55 * step(0.01, cauda);
	if (pelo * 0.75 + grao * 0.25 < seca * 0.72) discard;
	float e = abs(x) + (grao - 0.5) * 0.18;
	// linha de tinta que não engole a cor de longe: no máximo um terço da largura
	float linha = 1.0 - clamp(fwidth(x) * 1.6, 0.13, 0.34);
	vec3 c = mix(color, PAPEL, smoothstep(0.60, 0.74, pelo) * 0.90);
	c = mix(c, color * 0.72, smoothstep(0.30, 0.20, pelo));
	c = mix(c, TINTA, smoothstep(linha - 0.05, linha, e));
	c = mix(c, PAPEL, smoothstep(0.10, 0.0, cab - s) * step(cab, 0.99) * 0.8);
	ALBEDO = c;
}
