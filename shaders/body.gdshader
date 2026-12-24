shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/corte.gdshaderinc"
uniform vec4 ki : source_color = vec4(0.0); // luz da aura na borda do corpo
uniform float bulk = 0.0;
uniform float pavor = 0.0;     // sombra azul e riscos descendo pela testa
uniform float corado = 0.0;    // risquinhos na bochecha
uniform float larga = 1.0;     // boca larga ou miúda
uniform float pattern = 0.0; // 1 pedra, 2 metal, 3 escamas
uniform vec4 glow : source_color = vec4(0.0);
varying vec3 p;
varying float head;
varying float hid;
#include "res://shaders/bulk.gdshaderinc"
#include "res://shaders/coberto.gdshaderinc"
#include "res://shaders/olho.gdshaderinc"
void vertex() { p = vec3(UV, UV2.x); head = UV2.y; hid = pattern > 4.5 && pattern < 5.5 ? 0.0 : covered(p, head, int(cut + 0.5)); VERTEX += NORMAL * (bulk * bulk_mask(p, head) + shape_off(p, head)) - NORMAL * SHRINK * hid + hb * face_move(p, head); }
void fragment() {
	if (pattern > 5.5 && p.y > 0.80 && p.y < 1.53 && abs(p.x) < 0.20) discard;   // dentro da fantasia só sobram a cabeça e as pernas
	if (hid > 0.75) discard; // escondido pela roupa: some de vez
	if (buraco > 0.5 && head > 0.5 && p.z > 0.045) {
		// furo do olho e da boca
		vec2 e = vec2(abs(p.x) - 0.0335, p.y - 1.6915);
		if (abs(e.x) < eye_a.x) {
			float op = p.x >= 0.0 ? open.y : open.x;
			float tp, bt;
			lids(e, op, tp, bt);
			if (op > 0.15 && e.y < tp && e.y > bt) discard;
		}
		float ly = p.y - 1.6185;
		float op_m = boca.x * (1.0 - boca.w);
		float mu = p.x / (0.0165 * larga);
		if (op_m > 0.03 && abs(mu) < 1.0) {
			float cp = pow(1.0 - mu * mu, 0.62);
			float lo = -FENDA * smoothstep(0.03, 0.10, op_m) * smoothstep(0.0, 0.25, cp);
			if (ly < 0.0007 * cp && ly > lo - 0.0014 * cp) discard;     // a beirada quem cobre é o lábio
		}
	}
	float ax = abs(p.x);
	vec3 c = cut_color(p, head);
	// por baixo da manga solta e da gola aparece a pele
	int kk = int(cut + 0.5);
	if (kk == 0 || kk == 3 || kk == 6) {
		if (p.y > 1.2 && ax > 0.225 && ax < 0.3) c = skin;
		if (kk != 6 && ax < 0.085 && p.y > 1.44) c = skin;
	}
	if (kk == 1 && p.y > 1.2 && ax > 0.2 && ax < 0.3) c = skin;
	if (kk == 2 && p.y > 1.36 && ax < 0.13) c = skin;
	// faixa no peito quando a roupa deixa a pele à mostra
	if (fem > 0.5 && head < 0.5 && (kk == 1 || kk == 5) && p.y > 1.195 && p.y < 1.375 && ax < 0.2) c = (p.y < 1.207 || p.y > 1.363) ? accent : detail;
	if (c == skin && pattern > 0.5) {
		vec2 q = ax > 0.2 && p.y > 1.2 ? p.xz * vec2(1.0, 1.6) : p.xy;
		if (pattern < 1.5) {
			// pedra: lascas de tamanhos diferentes, fenda escura e aspereza
			vec2 k = q * 9.0 + 0.35 * sin(q.yx * 21.0);
			vec2 ic = floor(k); vec2 fc = fract(k);
			float d1 = 9.0, d2 = 9.0, id = 0.0;
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				vec2 h = fract(sin(vec2(dot(ic + g, vec2(127.1, 311.7)), dot(ic + g, vec2(269.5, 183.3)))) * 43758.5);
				float dd = length(g + h * 0.9 - fc);
				if (dd < d1) { d2 = d1; d1 = dd; id = h.x; } else if (dd < d2) d2 = dd;
			}
			float gr = fract(sin(dot(floor(q * 420.0), vec2(12.9, 78.2))) * 43758.5);
			c *= (0.84 + 0.24 * id) * mix(0.50, 1.0, smoothstep(0.02, 0.11, d2 - d1)) * (0.95 + 0.10 * gr);
		} else if (pattern < 2.5) {
			vec2 e = abs(fract(q * 7.0 + 0.2) - 0.5);
			if (max(e.x, e.y) > 0.485) c *= 0.4;
			if (length(e - 0.42) < 0.035) c = accent;
		} else if (head < 0.5) {
			// escama de peixe: cada uma acende na ponta e some debaixo da de cima
			vec2 k = q * vec2(30.0, 34.0); k.x += 0.5 * mod(floor(k.y), 2.0);
			float sc = length((fract(k) - vec2(0.5, 0.95)) * vec2(1.15, 1.0));
			c *= mix(1.06, 0.84, smoothstep(0.45, 0.98, sc));
		}
	}
	if (c == skin && head > 0.5 && pattern < 0.5) {
		// sangue por baixo da pele: bochecha, ponta do nariz e orelha
		float bl = 0.55 * bell(ax, 0.045, 0.020) * bell(p.y, 1.652, 0.016) * step(0.02, p.z) + 0.60 * bell(ax, 0.0, 0.013) * bell(p.y, 1.652, 0.010) * step(0.08, p.z) + 0.6 * smoothstep(0.082, 0.094, ax) * bell(p.y, 1.665, 0.03);
		c *= mix(vec3(1.0), vec3(1.0, 0.82, 0.78), min(bl, 0.8));
	}
	if (pattern > 4.5 && pattern < 5.5) {
		// enfaixado dos pés à cabeça, só com uma fresta nos olhos
		bool arm = ax > 0.215 && p.y > 1.15;
		float k = arm ? ax * 26.0 + p.y * 9.0 : p.y * (p.y > 1.5 ? 40.0 : 21.0) + p.x * (sin(floor(p.y * 7.0) * 2.4) * 9.0) + p.z * 3.0;
		float f = fract(k);
		float tone = 0.90 + 0.10 * fract(sin(floor(k) * 12.9) * 43.7);
		c = vec3(0.97, 0.95, 0.88) * tone * mix(0.80, 1.0, smoothstep(0.0, 0.35, f));
		if (f < 0.07) c = vec3(0.52, 0.48, 0.42);
		if (p.y > 1.5 && abs(p.y - 1.694) < 0.017 && p.z > 0.05) c = skin;
	}
	if (head > 0.5 && p.z > 0.0) {
		float up = smoothstep(1.625 + 0.05 * (1.0 - pavor), 1.735, p.y);
		c = mix(c, c * vec3(0.40, 0.50, 0.86), pavor * up * 0.85);
		float id = floor(p.x * 105.0);
		float end = 1.700 + 0.030 * fract(sin(id * 12.9) * 43758.5) + 0.05 * (1.0 - pavor);
		float ln = step(abs(fract(p.x * 105.0) - 0.5), 0.13) * step(end, p.y) * step(p.y, 1.775);
		c = mix(c, vec3(0.06, 0.08, 0.28), ln * step(0.25, pavor) * 0.85);
		vec2 q = vec2(ax - 0.044, p.y - 1.657);
		c = mix(c, vec3(1.0, 0.42, 0.40), corado * 0.50 * exp(-dot(q * vec2(48.0, 80.0), q * vec2(48.0, 80.0))));
		float bl = step(abs(fract((q.x * 0.9 + q.y * 0.5) * 230.0) - 0.5), 0.15) * step(abs(q.x), 0.0125) * step(abs(q.y), 0.0062);
		c = mix(c, vec3(0.86, 0.22, 0.24), bl * step(0.4, corado));
	}
	ALBEDO = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	EMISSION = glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
