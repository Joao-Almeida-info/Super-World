shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Pátio de pedra molhada, de noite: a luz fria vem de trás e risca a água; cada gota abre um anel.
uniform float agora = 0.0;
uniform vec3 fundo : source_color = vec3(0.030, 0.042, 0.075);
uniform vec3 luz : source_color = vec3(0.50, 0.66, 1.0);
uniform vec3 quente : source_color = vec3(1.0, 0.5, 0.2);
uniform vec3 aura : source_color = vec3(0.0);
uniform vec3 quem = vec3(0.0);
uniform float aura_r = 1.0;
varying vec3 w;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ru(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = w.xz;
	// lajes desencontradas
	vec2 q = p * vec2(0.72, 0.95); q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 c = floor(q); vec2 f = fract(q);
	float junta = smoothstep(0.0, 0.035, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	float tom = 0.65 + 0.5 * h2(c) + 0.35 * ru(p * 5.0);
	float poca = smoothstep(0.46, 0.60, ru(p * 0.55 + 7.0) * 0.7 + ru(p * 1.7) * 0.3);
	// anéis
	float an = 0.0;
	for (int k = 0; k < 3; k++) {
		vec2 g = p * 1.7 + float(k) * 3.7; vec2 ci = floor(g); float s = h2(ci + float(k) * 9.0);
		float t = fract(agora * 1.15 + s); vec2 o = vec2(h2(ci + 2.0), h2(ci + 5.0)) * 0.5 + 0.25;
		float r = distance(fract(g), o);
		an += smoothstep(0.035, 0.0, abs(r - t * 0.24)) * (1.0 - t);
	}
	vec3 v = normalize(CAMERA_POSITION_WORLD - w);
	float ra = pow(1.0 - clamp(v.y, 0.0, 1.0), 3.0);
	float risca = ra * (0.25 + 0.9 * poca) * (0.55 + 0.6 * ru(vec2(p.x * 3.0, p.y * 0.8)));
	vec3 col = fundo * tom * (0.45 + 0.55 * junta);
	col += luz * risca * 0.34 * junta + luz * an * (0.10 + 0.34 * ra);
	float d = distance(p, quem.xz);
	col += aura * (exp(-d * d / (aura_r * aura_r)) * (0.5 + 0.9 * poca) + 0.25 * exp(-d * 0.7)) * (0.4 + 0.6 * junta);
	float longe = smoothstep(7.0, 19.0, length(p));
	ALBEDO = mix(col, fundo * 0.75, longe);
}
