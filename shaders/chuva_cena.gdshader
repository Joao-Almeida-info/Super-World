shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// A chuva da abertura. Quem passa correndo por ela deixa um corredor vazio: `via` são os pontos por onde passou.
uniform float agora = 0.0;
uniform vec3 caixa = vec3(20.0, 9.0, 20.0);
uniform vec3 cor : source_color = vec3(0.62, 0.74, 0.95);
uniform vec3 via[14];
uniform float via_k = 0.0;       // 1: o corredor existe; volta a 0 quando a água fecha
uniform float abre = 0.0;        // o vento do golpe empurra a chuva para fora, em metros
uniform float estica = 1.0;
uniform float neve = 0.0;        // 1: flocos que descem devagar, rodando
varying float luz;
float trecho(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return distance(p, a + d * clamp(dot(p - a, d) / max(dot(d, d), 0.0001), 0.0, 1.0));
}
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 p = vec3((s.x - 0.5) * caixa.x, 0.0, (s.y - 0.5) * caixa.z);
	p.y = mod(s.z * caixa.y - agora * mix(11.0 + 3.0 * s.w, 0.9 + 0.7 * s.w, neve), caixa.y);
	p.x += neve * (0.5 * sin(agora * (0.7 + s.w) + s.x * 40.0) - agora * 0.0);
	luz = 0.35 + 0.65 * s.w;
	if (via_k > 0.0 && p.y < 2.15) {
		float m = 99.0;
		for (int i = 0; i < 13; i++) m = min(m, trecho(p.xz, via[i].xz, via[i + 1].xz));
		luz *= mix(1.0, smoothstep(0.52, 0.66, m) + 3.2 * smoothstep(0.20, 0.0, abs(m - 0.70)), via_k);
	}
	if (abre > 0.0) {
		float r = length(p.xz);
		float q = sqrt(r * r + abre * abre);
		p.xz *= q / max(r, 0.01);
		luz *= smoothstep(abre * 0.9, abre * 1.15, q);
	}
	vec3 mundo = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - mundo));
	float g = mix(0.0065 + 0.0016 * distance(CAMERA_POSITION_WORLD, mundo), 0.030 + 0.030 * s.y, neve);
	mundo += lado * VERTEX.x * g + vec3(0.0, VERTEX.y * mix(0.42 * estica, 0.030 + 0.030 * s.y, neve), 0.0);
	luz *= smoothstep(0.5, 1.6, distance(CAMERA_POSITION_WORLD, mundo));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mundo, 1.0);
}
void fragment() {
	ALBEDO = cor * luz * 0.62 * (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.7, UV.y);
}
