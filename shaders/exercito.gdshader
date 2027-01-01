shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled;
// Mil homens. INSTANCE_CUSTOM: três sorteios e a distância. `clique` é há quanto tempo a bainha fechou (negativo: ainda não).
uniform float tempo = 0.0;
uniform float clique = -1.0;
uniform vec3 ceu = vec3(0.30, 0.34, 0.42);      // a luz que vem do céu
varying vec3 cor;
mat3 gira(vec3 e, float a) {
	float c = cos(a), s = sin(a), o = 1.0 - c;
	return mat3(vec3(o * e.x * e.x + c, o * e.x * e.y + e.z * s, o * e.x * e.z - e.y * s), vec3(o * e.x * e.y - e.z * s, o * e.y * e.y + c, o * e.y * e.z + e.x * s), vec3(o * e.x * e.z + e.y * s, o * e.y * e.z - e.x * s, o * e.z * e.z + c));
}
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	cor = COLOR.rgb * (0.78 + 0.44 * s.y);
	vec3 p = VERTEX;
	// respira, balança o peso; a ponta da lança se mexe mais
	float b = sin(tempo * (1.4 + s.y) + s.x * 40.0);
	p.x += b * 0.012 * p.y * p.y;
	p.z += sin(tempo * 1.9 + s.z * 30.0) * 0.006 * p.y * p.y;
	if (UV.x > 0.0) p.z += sin(tempo * 5.0 + UV.y * 4.0 + s.x * 20.0) * 0.22 * UV.x;
	float t = clique - 0.10 - s.w * 0.0042 - s.z * 0.10;
	if (t > 0.0) {
		float v = 9.0 + 9.0 * s.x;
		float alto = max(v * t - 7.5 * t * t, -0.2);
		float chao = step(alto, 0.0) * step(0.1, t);
		float dur = v / 7.5;
		vec3 e = normalize(vec3(s.x - 0.5, 0.35 * (s.y - 0.5), s.z - 0.5) + vec3(0.001));
		float a = min(t, dur) * (3.0 + 6.0 * s.y) * (s.z > 0.5 ? 1.0 : -1.0);
		p = gira(e, a) * (p - vec3(0.0, 1.0, 0.0)) + vec3(0.0, mix(1.0, 0.35, chao), 0.0);
		p += vec3((s.x - 0.5) * 7.0, 0.0, -(4.0 + 8.0 * s.y)) * min(t, dur) + vec3(0.0, max(alto, 0.0), 0.0);
		NORMAL = gira(e, a) * NORMAL;
	}
	VERTEX = p;
}
void fragment() {
	ALBEDO = cor;
	ROUGHNESS = 1.0;
	EMISSION = cor * ceu;
}
void light() {
	float l = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * mix(0.30, 1.0, smoothstep(-0.05, 0.10, l)) * 0.85;
}
