shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform vec3 iris : source_color = vec3(0.2, 0.45, 0.8);
uniform vec3 brow : source_color = vec3(0.15, 0.08, 0.05);
uniform float eye_style = 0.0; // 0 calmo, 1 bravo, 2 brilhante
uniform float marks = 0.0;
uniform vec3 mark_color : source_color = vec3(0.6, 0.2, 0.2);
uniform float beard = 0.0;
uniform vec3 skin : source_color = vec3(0.9, 0.7, 0.55);
uniform float effort = 0.0;    // boca aberta ao fazer forca
uniform float seed = 0.0;
void vertex() {}
void fragment() {
	vec2 q = UV;
	float side = sign(q.x);
	vec2 e = vec2(abs(q.x) - 0.0315, q.y - 1.692) / 1.16; // olho
	float a = 0.0;
	vec3 c = vec3(1.0);
	float blink = step(0.965, fract(TIME * 0.27 + seed)) * (1.0 - effort);
	int st = int(eye_style + 0.5);
	float slant = st == 1 ? 0.42 : (st == 3 ? 0.02 : (st == 4 ? 0.5 : (st == 5 ? 0.3 : 0.2)));
	float tall = st == 3 ? 1.2 : (st == 5 ? 0.68 : (st == 4 ? 0.88 : 1.0));
	float u = e.x / 0.0185;
	float top = 0.0135 * tall * (1.0 - pow(abs(u), 2.6)) + e.x * slant;
	float bot = -0.0125 * (1.0 - pow(abs(u * 0.95), 2.2)) + e.x * slant * 0.6;
	top = mix(top, bot + 0.002, blink);
	if (abs(u) < 1.0 && e.y < top && e.y > bot) {
		a = 1.0;
		c = vec3(0.97, 0.97, 1.0) * mix(1.0, 0.78, step(top - 0.004, e.y));
		if (st == 2) {
			c = mix(iris, vec3(1.0), 0.35);
		} else {
			vec2 i = vec2(e.x + 0.002, e.y + 0.0) / vec2(0.0088, 0.0118);
			float r = length(i);
			if (r < 1.0) {
				c = mix(iris * 0.45, iris * 1.35, smoothstep(0.6, -0.9, i.y));
				if (r > 0.86) c = iris * 0.25;
				if (st == 4 ? abs(i.x) < 0.17 * (1.0 - i.y * i.y) : length(i * vec2(1.0, 0.9)) < 0.42) c = vec3(0.02, 0.02, 0.04);
				if (length(vec2(i.x * side + 0.32, i.y - 0.42)) < 0.27) c = vec3(1.0);
				if (length(vec2(i.x * side - 0.35, i.y + 0.45)) < 0.14) c = vec3(0.9);
			}
		}
	}
	// cilios: traco grosso em cima, fino embaixo
	float lash = 0.0034 + 0.0016 * clamp(u, -0.5, 1.0);
	if (abs(u) < 1.14 && e.y >= top - 0.0004 && e.y < top + lash) { a = 1.0; c = vec3(0.03, 0.02, 0.04); }
	if (u > -0.2 && u < 0.95 && abs(e.y - bot) < 0.0009) { a = 1.0; c = vec3(0.12, 0.07, 0.08); }
	// sobrancelha
	float bs = st == 3 ? 0.05 : (st == 0 ? 0.26 : 0.42);
	bs += effort * 0.15;
	float by = e.y - 0.0245 + effort * 0.003 - (e.x) * bs + e.x * e.x * 9.0;
	float bw = 0.0036 * smoothstep(-1.25, -0.9, u) * (1.0 - smoothstep(0.4, 1.35, u) * 0.85);
	if (u > -1.2 && u < 1.35 && abs(by) < bw) { a = 1.0; c = brow; }
	// barba
	int bd = int(beard + 0.5);
	if (a < 0.5 && bd > 0) {
		float ch = q.y - 1.6185;
		bool jaw = q.y < 1.655 - 0.010 * cos(q.x * 60.0) && (abs(q.x) > 0.026 || ch < -0.007 || (ch > 0.005 && ch < 0.017));
		bool chin = abs(q.x) < 0.017 && ch < -0.007;
		bool mus = abs(q.x) < 0.027 && ch > 0.0045 + abs(q.x) * 0.05 && ch < 0.0145 - abs(q.x) * 0.28;
		if (bd == 1 && jaw) { a = 1.0; c = mix(skin, brow, 0.3); }
		if (bd == 2 && (chin || (mus && abs(q.x) < 0.022))) { a = 1.0; c = brow; }
		if (bd == 3 && (jaw || mus)) { a = 1.0; c = brow; }
		if (bd == 4 && mus) { a = 1.0; c = brow; }
	}
	// marcas do rosto
	int mk = int(marks + 0.5);
	if (a < 0.5) {
		bool on = false;
		if (mk == 1) on = q.x > 0.0 && abs(q.x - 0.034 - (q.y - 1.692) * 0.15) < 0.0016 && abs(q.y - 1.692) < 0.036;
		if (mk == 2) on = abs(q.x) > 0.03 && abs(q.y - 1.652) < 0.012 && abs(fract((q.y + abs(q.x) * 0.25) * 110.0) - 0.5) < 0.2;
		if (mk == 3) on = abs(q.x) > 0.02 && abs(q.x) < 0.052 && abs(q.y - 1.663 + abs(q.x) * 0.2) < 0.0042;
		if (mk == 4) { vec2 g = q * 170.0; on = abs(q.x) > 0.01 && abs(q.x) < 0.048 && abs(q.y - 1.66) < 0.009 && length(fract(g) - 0.5) < 0.23 && fract(sin(dot(floor(g), vec2(12.9, 78.2))) * 43758.5) > 0.45; }
		if (mk == 5) { vec2 g = vec2(abs(q.x), q.y - 1.738); on = (g.x + abs(g.y) * 0.6 < 0.0085 && g.x + abs(g.y) * 0.6 > 0.005) || length(g) < 0.0022; }
		if (on) { a = 1.0; c = mark_color; }
	}
	// nariz: so uma sombrinha
	if (q.x > -0.0012 && q.x < 0.0035 && q.y < 1.6485 && q.y > 1.6462) { a = 1.0; c = vec3(0.45, 0.24, 0.2); }
	// boca
	vec2 m = vec2(q.x, q.y - 1.6185);
	if (effort > 0.5) {
		float mw = 0.0165;
		float mt = 0.0055 * (1.0 - pow(abs(m.x) / mw, 3.0));
		float mb = -0.0085 * (1.0 - pow(abs(m.x) / mw, 3.0));
		if (abs(m.x) < mw && m.y < mt + 0.0012 && m.y > mb - 0.0012) { a = 1.0; c = vec3(0.12, 0.03, 0.04); }
		if (abs(m.x) < mw * 0.92 && m.y < mt && m.y > mb) c = abs(m.y + 0.0012) < 0.0008 ? vec3(0.25, 0.1, 0.1) : vec3(0.96);
	} else {
		float ml = m.y + 26.0 * (0.00006 - m.x * m.x * 0.25);
		if (abs(m.x) < 0.0155 && abs(ml) < 0.00095) { a = 1.0; c = vec3(0.32, 0.13, 0.12); }
	}
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = a;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = st == 2 && abs(u) < 1.0 && e.y < top && e.y > bot ? c * 0.4 : vec3(0.0);
}
void light() { toon_light(NORMAL, LIGHT, VIEW, 1.0, LIGHT_COLOR, DIFFUSE_LIGHT); }
