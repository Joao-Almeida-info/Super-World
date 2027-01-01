shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// A pedra por dentro: lisa do corte, com as camadas da montanha em volta do miolo e a beira ainda acesa.
uniform float quente = 0.0;
uniform float baixo = 0.0;        // 1: a face de baixo do bico, na sombra
varying float beira;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0)), f.x), f.y); }
void vertex() { beira = COLOR.r; }
void fragment() {
	float r = beira + (n(UV * 1.6) - 0.5) * 0.16;
	float camada = smoothstep(0.35, 0.65, fract(r * 7.0 + 0.4 * n(UV * 3.0)));
	vec3 c = mix(vec3(0.20, 0.17, 0.18), vec3(0.36, 0.29, 0.26), camada);
	c = mix(c, vec3(0.45, 0.36, 0.30), smoothstep(0.35, 0.0, r));
	c *= 0.86 + 0.28 * n(UV * 9.0);
	c = mix(c, vec3(0.93, 0.95, 1.0), smoothstep(0.962, 0.975, beira));      // a capa de neve, fininha
	c *= mix(1.0, 0.45, baixo);
	c = mix(c, vec3(0.50, 0.60, 0.74), 0.14);      // um pouco do ar que tem no meio
	float fogo = smoothstep(0.72, 1.0, beira) * quente;
	c += vec3(1.7, 0.70, 0.18) * fogo * fogo;
	ALBEDO = c;
}
