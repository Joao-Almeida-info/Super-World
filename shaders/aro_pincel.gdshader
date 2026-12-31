shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// UM ARO DE UMA PINCELADA SÓ: começa grosso, seca antes de fechar. uv.x em volta, uv.y da beira de fora para a de dentro
uniform vec4 cor : source_color = vec4(1.0);
uniform float some = 0.0;
uniform float semente = 0.0;
const vec3 TINTA = vec3(0.012, 0.010, 0.020);
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	float v = fract(UV.x + semente);
	float larg = smoothstep(0.0, 0.10, v) * mix(1.0, 0.35, v);
	float y = abs(UV.y - 0.5) * 2.0;
	float pelo = vn(vec2(v * 7.0 + semente * 20.0, UV.y * 9.0)) * 0.7 + vn(vec2(v * 40.0, UV.y * 22.0)) * 0.3;
	if (y > larg || pelo < v * 0.42 + some * 0.85 || v > 0.965) discard;
	vec3 c = mix(cor.rgb, vec3(1.0, 0.97, 0.90), smoothstep(0.62, 0.72, pelo) * 0.7);
	ALBEDO = mix(c, TINTA, smoothstep(larg * 0.72, larg * 0.80, y) * step(0.12, larg));
}
