shader_type spatial;
// RAIO DE KI: um feixe de pinceladas correndo para a frente e torcendo em volta do miolo. soft 1 = a camada de fora, só os fios soltos.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.3, 0.7, 1.0, 1.0);
uniform float speed = 3.0;
uniform float bands = 7.0;      // quantas ondulações no comprimento
uniform float soft = 0.0;
uniform float gain = 1.0;
const vec3 TINTA = vec3(0.012, 0.010, 0.020);
const vec3 PAPEL = vec3(1.0, 0.97, 0.88);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n2(vec2 p, float w) {      // w fecha a volta do cilindro sem emenda
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(vec2(mod(i.x, w), i.y)), h(vec2(mod(i.x + 1.0, w), i.y)), f.x), mix(h(vec2(mod(i.x, w), i.y + 1.0)), h(vec2(mod(i.x + 1.0, w), i.y + 1.0)), f.x), f.y);
}
void vertex() {
	float a = UV.x * 6.2831, y = UV.y * bands;
	float k = sin(a * 3.0 + y * 2.2 + TIME * 26.0) * 0.5 + sin(a * 2.0 - y * 1.3 + TIME * 17.0) * 0.5;
	VERTEX.xz *= 1.0 + k * mix(0.07, 0.16, soft);
}
void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float corre = UV.y * bands * 0.55 + TIME * speed * bands * 0.35;
	float gira = UV.x + UV.y * bands * 0.06 + TIME * 0.7;
	float pelo = n2(vec2(gira * 14.0, corre * 0.55), 14.0) * 0.7 + n2(vec2(gira * 28.0, corre * 1.7 + 5.0), 28.0) * 0.3;
	vec3 c;
	if (soft > 0.5) {
		// fios que se soltam: faixas em espiral, vazias entre uma e outra
		float fx = fract(gira * 5.0), id = floor(fract(gira) * 5.0);
		float larg = 0.10 + 0.16 * n2(vec2(id, corre * 0.5), 5.0);
		if (abs(fx - 0.5) > larg || pelo < 0.34 || gain < 0.05) discard;
		c = mix(tint.rgb, PAPEL, smoothstep(0.62, 0.70, pelo) * 0.8);
		c = mix(c, TINTA, smoothstep(larg * 0.55, larg * 0.68, abs(fx - 0.5)));
	} else {
		float v = rim + (pelo - 0.5) * 0.55;
		if (gain < 0.05) discard;
		c = mix(tint.rgb * 0.55, tint.rgb, smoothstep(0.26, 0.31, v));
		c = mix(c, PAPEL, smoothstep(0.50, 0.56, v));
		c = mix(c, tint.rgb, smoothstep(0.66, 0.72, pelo) * 0.75);
		c = mix(c, TINTA, smoothstep(0.22, 0.15, v));
	}
	ALBEDO = c;
}
