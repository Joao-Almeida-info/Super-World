shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// o ki empurra o chão: riscos de pincel correndo para fora em volta do pé, e um círculo de tinta que ninguém fechou
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform float power = 0.0;
const vec3 TINTA = vec3(0.012, 0.010, 0.020);
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), a = atan(p.y, p.x) / 6.2831 + 0.5;
	float luz = pow(max(1.0 - r, 0.0), 2.6) * 0.42;
	float n = 34.0, id = floor(a * n), f = abs(fract(a * n) - 0.5) * 2.0;
	float s = h2(vec2(id, 3.0)), an = fract(r * 0.9 - TIME * (0.9 + 0.6 * s) + s * 5.0);
	float larg = (0.25 + 0.55 * s) * smoothstep(0.0, 0.3, an) * smoothstep(1.0, 0.55, an);
	float faixa = smoothstep(0.16, 0.26, r) * smoothstep(0.98, 0.62, r) * step(0.35, s);
	float risco = step(f, larg) * faixa, tinta = step(larg * 0.55, f) * risco;
	// o círculo
	float raio = 0.34 + 0.02 * sin(a * 18.0) + 0.012 * sin(TIME * 9.0);
	float pinc = vn(vec2(a * 9.0 - TIME * 0.35, r * 60.0));
	float volta = fract(a - TIME * 0.35);
	float circ = step(abs(r - raio), 0.034 * smoothstep(0.0, 0.20, volta) * smoothstep(1.0, 0.86, volta)) * step(0.30 * volta, pinc);
	vec3 c = mix(color, vec3(1.0), 0.15);
	float al = luz;
	c = mix(c, mix(color, TINTA, tinta), risco); al = max(al, risco * 0.85);
	c = mix(c, TINTA, circ); al = max(al, circ * 0.9);
	ALBEDO = c;
	ALPHA = clamp(al * power, 0.0, 1.0);
}
