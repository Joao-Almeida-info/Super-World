shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/anime.gdshaderinc"
#include "res://shaders/garra.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 c1 : source_color = vec3(0.2, 0.3, 0.6);
uniform vec3 c2 : source_color = vec3(0.9);
uniform vec3 c3 : source_color = vec3(0.9, 0.7, 0.2);
uniform float peca = 0.0;       // 0 blusa/vestido, 1 moletom, 2 colete, 3 calça, 4 saia, 5 sapato, 6 enfeite
uniform float estampa = 0.0;
uniform float solta = 0.0;
uniform float folga = 0.0;
uniform float xmin = -1.0;
uniform vec4 corte = vec4(-9.0, 9.0, 9.0, 0.0);  // y de baixo, y de cima, |x| máximo da manga, decote em V
uniform vec3 pull = vec3(0.0, -1.0, 0.0);
uniform float wind = 0.0;
uniform float gust = 0.0;
varying float dupla;
void vertex() {
	rp = CUSTOM0.xyz;
	VERTEX += NORMAL * (engorda(rp) + estufa(rp));
	VERTEX += barriga(rp);
	cede(VERTEX, rp, folga > 0.0005 ? 1.0 : 0.4);
	VERTEX += NORMAL * folga * (bainha > 0.1 ? smoothstep(0.94, 0.82, rp.y) : 1.0);      // a folga vem depois de ceder: onde o braço aperta, o pano continua por cima da pele
	agarra(VERTEX, NORMAL, rp);
	vd = VERTEX;
	if (solta > 0.0) {
		float k = solta * smoothstep(0.98, 0.30, rp.y);
		VERTEX += (pull - vec3(0.0, -1.0, 0.0)) * vec3(0.16, 0.05, 0.16) * k;
		VERTEX.xz += vec2(sin(gust * 1.3 + rp.x * 9.0 + rp.y * 7.0), cos(gust * 1.1 + rp.z * 11.0 + rp.y * 6.0)) * k * 0.022 * min(wind, 1.6);
	}
}
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec4 t = texture(tex, UV);
	float ax = abs(rp.x);
	if (rp.y < corte.x || rp.y > corte.y || (ax > corte.z && rp.y > 1.20) || ax < xmin) discard;
	if (corte.w > 0.0 && rp.z > -0.02 && rp.y > 1.0 && ax < (rp.y - (1.52 - corte.w)) * 0.30) discard;
	float manga = smoothstep(0.17, 0.19, ax) * step(1.15, rp.y);
	vec3 c = c1;
	if (peca > 1.5 && peca < 2.5 && t.a > 0.5) c = c2;          // camisa por baixo do colete
	if (peca > 4.5 && peca < 5.5) c = rp.y < 0.022 ? c2 : c1;
	int e = int(estampa + 0.5);
	float base = peca > 2.5 ? (peca > 3.5 ? 0.24 : 0.07) : 0.98;
	float topo = peca > 2.5 ? 1.03 : 1.47;
	float y01 = clamp((rp.y - base) / (topo - base), 0.0, 1.0);
	float ang = atan(rp.x, rp.z + 0.04);
	// na manga o desenho gira em volta do braço
	vec2 g0 = manga > 0.5 ? vec2(atan(rp.y - 1.455, rp.z + 0.068) * 0.55, ax) : vec2(ang, rp.y);
	if (e == 1) {   // barrado na bainha, no punho e na gola
		float b = smoothstep(0.075, 0.070, rp.y - base) * (1.0 - manga) + step(0.56, ax) * manga * step(ax, 0.63);
		c = mix(c, c2, clamp(b, 0.0, 1.0)); float f = smoothstep(0.004, 0.003, abs(rp.y - base - 0.082)) * (1.0 - manga); c = mix(c, c3, f);
	} else if (e == 2) {   // quimono: uma aba por cima da outra
		float l = rp.x * 1.0 + (1.47 - rp.y) * 0.42 - 0.06; float fr = step(-0.02, rp.z) * (1.0 - manga);
		c = mix(c, c1 * 0.86, fr * step(l, 0.0)); c = mix(c, c2, fr * smoothstep(0.026, 0.024, abs(l))); c = mix(c, c3, fr * smoothstep(0.004, 0.003, abs(abs(l) - 0.026)));
		c = mix(c, c2, manga * step(0.585, ax) * step(ax, 0.64));
	} else if (e == 3) c = rp.x > 0.0 ? c1 : c2;
	else if (e == 4) c = mix(c1, c2, step(0.5, fract(g0.y * 15.0)));
	else if (e == 5) c = mix(c1, c2, step(0.5, fract(g0.x * 5.0)) * (1.0 - manga));
	else if (e == 6) { vec2 q = vec2(g0.x * 3.2, g0.y * 13.0); float x = abs(mod(floor(q.x) + floor(q.y), 2.0)); c = mix(c1, c2, x); }
	else if (e == 7) c = mix(c2, c1, smoothstep(0.05, 0.75, y01));
	else if (e == 8) { float d = fract(g0.x * 4.0) - 0.5; float fl = 0.10 + 0.22 * abs(sin(g0.x * 6.0)) + 0.08 * sin(g0.x * 13.0); c = mix(c1, c2, (1.0 - manga) * step(y01, fl)); c = mix(c, c3, (1.0 - manga) * step(y01, fl * 0.55)); }
	else if (e == 9) { vec2 q = vec2(g0.x * 5.0, g0.y * 17.0); q.x += 0.5 * mod(floor(q.y), 2.0); c = mix(c1, c2, smoothstep(0.30, 0.26, length(fract(q) - 0.5))); }
	else if (e == 10) { float d = abs(rp.x + g0.y * 0.55 - 0.70) ; c = mix(c1, c2, smoothstep(0.055, 0.052, d) * (1.0 - manga)); c = mix(c, c3, smoothstep(0.006, 0.004, abs(d - 0.062)) * (1.0 - manga)); }
	else if (e == 11) { c = mix(c1, c2, smoothstep(0.045, 0.042, ax) * step(-0.02, rp.z) * (1.0 - manga)); c = mix(c, c3, smoothstep(0.005, 0.003, abs(ax - 0.049)) * step(-0.02, rp.z) * (1.0 - manga)); }
	else if (e == 12) { vec2 q = vec2(g0.x * 3.0, g0.y * 9.0); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 g = fract(q) - vec2(0.5, 0.0); float d = length(g * vec2(1.0, 0.9)); c = mix(c1, c2, smoothstep(0.05, 0.03, min(abs(d - 0.48), min(abs(d - 0.32), abs(d - 0.16)))) * step(d, 0.52)); }
	else if (e == 13) { vec2 q = vec2(g0.x * 3.0, g0.y * 10.0); vec2 g = abs(fract(q) - 0.5); c = mix(c1, c2, smoothstep(0.06, 0.03, abs(g.x + g.y - 0.42))); c = mix(c, c3, step(g.x + g.y, 0.12)); }
	else if (e == 14) { vec2 q = vec2(g0.x * 6.0, g0.y * 20.0); vec2 ic = floor(q); float s = h2(ic); vec2 g = fract(q) - 0.5; float a = atan(g.y, g.x); c = mix(c1, s > 0.86 ? c3 : c2, step(0.62, s) * smoothstep(0.34, 0.28, length(g) * (1.0 + 0.35 * cos(a * 5.0)))); }
	else if (e == 15) { vec2 q = g0 * vec2(3.2, 11.0); float n = sin(q.x + 1.7 * sin(q.y * 0.9)) + sin(q.y * 1.3 + 1.9 * sin(q.x * 0.7 + 2.0)); c = n > 0.45 ? c2 : (n < -0.7 ? c3 : c1); }
	else if (e == 16) { vec2 g = abs(fract(vec2(g0.x * 4.0, g0.y * 13.0)) - 0.5); c = mix(c1, c2, step(0.42, max(g.x, g.y))); }
	else if (e == 17) { float z = abs(fract(g0.x * 5.0) - 0.5) * 0.5; c = mix(c1, c2, step(0.5, fract(g0.y * 10.0 + z))); }
	if (bufa > 0.0) c *= mix(1.0, 0.80, smoothstep(0.35, 0.85, sin(ang * 13.0 + rp.y * 5.0) * 0.5 + 0.5) * smoothstep(1.0, 0.6, rp.y) * 0.8) * mix(0.72, 1.0, smoothstep(bainha, bainha + 0.03, rp.y));
	if (tinta_n > 0) c = tinta(c, rp, 0.0);
	// ombro, lateral e bolsos ganham vivo
	vec3 dob = vec3(clamp(t.r / 0.80, 0.0, 1.25));
	vec3 fundo = c * mix(vec3(0.62, 0.60, 0.74), vec3(0.72, 0.70, 0.82), dot(c, vec3(0.33)));
	c = mix(fundo, c, smoothstep(0.35, 1.02, dob.r)) * mix(1.0, dob.r, 0.35);
	c *= 1.0 - 0.50 * garra_prega(rp);
	if (!FRONT_FACING) c *= 0.55;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	vec3 em; acaba(c, n, VIEW, em);
	if (aperta_n + toca_n > 0) c *= mix(vec3(1.0), vec3(0.58, 0.56, 0.68), pregas(rp) * 0.8);
	ALBEDO = c; EMISSION = em; ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? 0.92 : 0.50), DIFFUSE_LIGHT); }
