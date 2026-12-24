shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
// rosto desenhado: cada parte tem formato próprio e é movida pela expressão
uniform vec3 iris : source_color = vec3(0.2, 0.45, 0.8);
uniform vec3 iris2 : source_color = vec3(0.2, 0.45, 0.8);
uniform vec3 brow : source_color = vec3(0.15, 0.08, 0.05);
uniform vec3 skin : source_color = vec3(0.9, 0.7, 0.55);
uniform vec3 mark_color : source_color = vec3(0.6, 0.2, 0.2);
uniform float marks = 0.0;
uniform float beard = 0.0;
uniform float shine = 0.0;      // olhos acesos
// formato
#include "res://shaders/olho.gdshaderinc"
uniform vec4 eye_b = vec4(0.0112, 0.0150, 0.0, 1.0);     // íris larga, íris alta, pupila (0 redonda 1 fenda 2 anel), cílio
uniform vec4 brow_a = vec4(0.0040, 0.0, 0.0245, 1.0);    // grossura, arco, distância do olho, comprimento
uniform float nose = 0.0;
uniform float lips = 0.0;       // 0 traço, 1 lábio cheio, 2 fina, 3 larga
// expressão, animada quadro a quadro
uniform vec2 look = vec2(0.0);
uniform vec3 brow_e = vec3(0.0); // altura, raiva, uma mais alta
uniform vec4 mouth = vec4(1.0, 0.15, 0.0, 0.0); // largura, sorriso, abertura, torta
uniform float teeth = 0.0;      // 1 dentes cerrados
uniform float fang = 0.0;
uniform float blush = 0.0;
uniform float tears = 0.0;      // lágrima escorrendo, 0 a 1
uniform float blood = 0.0;      // fio de sangue no canto da boca, 0 a 1
uniform float mummy = 0.0;      // só a fresta dos olhos aparece
uniform vec4 ki : source_color = vec4(0.0);

void put(inout vec3 c, inout float a, vec3 col, float k) { c = mix(c, col, k); a = max(a, k); }
float inside(float d, float w) { return smoothstep(-w, w, d); }

uniform float boca_l = 0.0;    // língua no céu da boca
uniform float boca_s = 0.0;    // dente com dente
uniform float arco = 0.0;      // olho fechado em ^
uniform float age = 0.0;        // rugas
uniform float esforco = 0.0;    // grito, força, choro: a cara inteira enruga
#include "res://shaders/bulk.gdshaderinc"
void vertex() { vec3 rq = vec3(UV, VERTEX.z); VERTEX += NORMAL * shape_off(rq, 1.0) + face_move(rq, 1.0); }

void fragment() {
	vec2 q = UV;
	if (mummy > 0.5 && abs(q.y - 1.694) > 0.0175) discard;
	float px = max(fwidth(q.y), fwidth(q.x)) * 0.7 + 0.00012;
	float side = q.x >= 0.0 ? 1.0 : -1.0;
	vec3 c = skin;
	float a = 0.0;
	float glow = 0.0;
	// bochecha corada
	// barba
	int bd = int(beard + 0.5);
	if (a < 0.5 && bd > 0) {
		float ch = q.y - 1.6185;
		bool jaw = q.y < 1.655 - 0.010 * cos(q.x * 60.0) && (abs(q.x) > 0.026 || ch < -0.007 || (ch > 0.005 && ch < 0.017));
		bool chin = abs(q.x) < 0.017 && ch < -0.007;
		bool mus = abs(q.x) < 0.027 && ch > 0.0045 + abs(q.x) * 0.05 && ch < 0.0145 - abs(q.x) * 0.28;
		if (bd == 1 && jaw) { put(c, a, mix(skin, brow, 0.3), 1.0); }
		if (bd == 2 && (chin || (mus && abs(q.x) < 0.022))) { put(c, a, brow, 1.0); }
		if (bd == 3 && (jaw || mus)) { put(c, a, brow, 1.0); }
		if (bd == 4 && mus) { put(c, a, brow, 1.0); }
	}
	// marcas do rosto
	int mk = int(marks + 0.5);
	if (a < 0.5) {
		bool on = false;
		if (mk == 1 && q.x > 0.0) {
			// cicatriz: fina nas pontas, torta de leve, pele repuxada mais clara com a beirada escura
			float sy = (q.y - 1.692) / 0.036;
			float sxx = q.x - 0.034 - (q.y - 1.692) * 0.15 - 0.0007 * sin(q.y * 420.0);
			float wd = 0.0019 * pow(max(1.0 - sy * sy, 0.0), 0.6);
			if (abs(sy) < 1.0 && abs(sxx) < wd) { put(c, a, abs(sxx) < wd * 0.55 ? mix(skin, vec3(0.96, 0.70, 0.62), 0.55) : skin * vec3(0.66, 0.44, 0.40), 1.0); }
		}
		if (mk == 2) on = abs(q.x) > 0.03 && abs(q.y - 1.652) < 0.012 && abs(fract((q.y + abs(q.x) * 0.25) * 110.0) - 0.5) < 0.2;
		if (mk == 3) on = abs(q.x) > 0.02 && abs(q.x) < 0.052 && abs(q.y - 1.663 + abs(q.x) * 0.2) < 0.0042;
		if (mk == 4) { vec2 g = q * 170.0; on = abs(q.x) > 0.01 && abs(q.x) < 0.048 && abs(q.y - 1.66) < 0.009 && length(fract(g) - 0.5) < 0.23 && fract(sin(dot(floor(g), vec2(12.9, 78.2))) * 43758.5) > 0.45; }
		if (mk == 5) { vec2 g = vec2(abs(q.x), q.y - 1.738); on = (g.x + abs(g.y) * 0.6 < 0.0085 && g.x + abs(g.y) * 0.6 > 0.005) || length(g) < 0.0022; }
		if (mk == 6) on = abs(q.x) < 0.024 && abs(q.y - 1.668 - q.x * 0.1) < 0.0014 || (abs(q.y - 1.668) < 0.005 && abs(abs(q.x) - 0.012) < 0.0011); // corte no nariz
		if (mk == 7) on = abs(q.x + 0.047 - (q.y - 1.65) * 0.5) < 0.0014 && abs(q.y - 1.645) < 0.02 || abs(q.x + 0.039 - (q.y - 1.65) * 0.5) < 0.0012 && abs(q.y - 1.642) < 0.013; // garra na bochecha
		if (mk == 8) on = q.x < 0.0 && abs(q.x + 0.036 + (q.y - 1.725) * 0.4) < 0.0013 && abs(q.y - 1.722) < 0.012; // corte na sobrancelha
		if (mk == 9) on = length(vec2(q.x + 0.030, q.y - 1.664)) < 0.0017; // pinta
		if (on) { put(c, a, mark_color, 1.0); }
	}
	// ---- olho
	vec3 irs = side > 0.0 ? iris : iris2;
	vec2 e = vec2(abs(q.x) - 0.0335, q.y - 1.6915);
	float op = side > 0.0 ? open.y : open.x;
	float W = eye_a.x;
	float u = e.x / W;
	float sl = e.x * eye_a.w;
	// curva de cima com o pico para dentro, como olho desenhado; embaixo mais chata
	float cu = clamp(u + 0.12, -1.2, 1.2);
	float arc_t = 1.0 - pow(min(abs(cu) / 1.1, 1.0), 2.4);
	float arc_b = 1.0 - pow(min(abs(u), 1.0), 3.0);
	float top = eye_a.y * arc_t * op + sl;
	float bot = -eye_a.z * arc_b * (1.0 - 0.75 * squint) * mix(0.55, 1.0, min(op, 1.0)) + sl * 0.7;
	top = max(top, bot + 0.0006);
	float in_eye = inside(top - e.y, px) * inside(e.y - bot, px) * inside(W - abs(e.x), px);
	float shut = smoothstep(0.22, 0.08, op);
	if (in_eye > 0.0 && shut < 1.0) {
		vec3 w = vec3(0.97, 0.975, 1.0);
		w = mix(w, vec3(0.70, 0.72, 0.86), smoothstep(-0.0065, -0.001, e.y - top)); // sombra da pálpebra
		vec2 i = vec2(e.x * side - look.x * W * 0.34 + 0.0012 * side, e.y - look.y * 0.004 - sl * 0.4 - (eye_a.y - eye_a.z) * 0.32) / eye_b.xy;
		float r = length(i);
		float ip = px / eye_b.x;
		vec3 ic = mix(irs * 0.32, irs * 1.05, smoothstep(0.75, -0.55, i.y));
		ic = mix(ic, min(irs * 1.7 + 0.18, vec3(1.0)), smoothstep(-0.25, -0.75, i.y) * smoothstep(1.0, 0.7, r)); // luz embaixo
		ic *= 0.92 + 0.16 * step(0.0, sin(atan(i.y, i.x) * 17.0)) * smoothstep(0.45, 0.75, r);  // raios da íris
		ic = mix(ic, irs * 0.16, smoothstep(0.80, 0.90, r));
		float pup;
		if (eye_b.z < 0.5) pup = inside(0.40 - length(i * vec2(1.0, 0.82)), ip);
		else if (eye_b.z < 1.5) pup = inside(0.19 * (1.0 - i.y * i.y * 0.9) - abs(i.x), ip);
		else pup = inside(0.10 - abs(r - 0.42), ip) + inside(0.13 - r, ip);
		ic = mix(ic, irs * 0.05 + 0.01, clamp(pup, 0.0, 1.0));
		// brilhos: um grande em cima, um pequeno embaixo, sempre do mesmo lado
		ic = mix(ic, vec3(1.0), inside(0.27 - length((i - vec2(-0.34, 0.42)) * vec2(1.0, 0.85)), ip));
		ic = mix(ic, vec3(1.0), inside(0.13 - length(i - vec2(0.36, -0.46)), ip) * 0.9);
		w = mix(w, ic, inside(1.0 - r, ip));
		w = mix(w, w * vec3(0.55, 0.52, 0.7), smoothstep(-0.0042, -0.0012, e.y - top) * 0.75);
		w = mix(w, mix(irs, vec3(1.0), 0.45), shine * mix(0.16, 0.60, step(r, 1.0)));
		if (buraco < 0.5) put(c, a, w, in_eye * (1.0 - shut));
		else if (in_eye * (1.0 - shut) > 0.5) a = 0.0;      // o olho é furo: nada pintado por cima (cicatriz para na pálpebra)
		glow = in_eye * shine * (1.0 - buraco);
	}
	// cílio de cima: engrossa para fora e termina em ponta
	float ltop = mix(top, bot + 0.0012 - 0.0018 * arc_b, shut);
	ltop = mix(ltop, bot * 0.2 + 0.0085 * (1.0 - u * u * 0.95), arco * shut);
	float lw = (0.0021 + 0.0019 * smoothstep(-0.9, 0.9, u)) * eye_b.w;
	float tail = smoothstep(1.24, 0.86, u) * smoothstep(-1.12, -0.86, u);
	float lift = max(u - 0.8, 0.0) * 0.011 * eye_b.w;
	put(c, a, vec3(0.045, 0.03, 0.05), inside(ltop + lift + lw * tail - e.y, px) * inside(e.y - ltop - lift + 0.0006, px) * step(0.02, tail));
	if (eye_b.w > 1.25) for (int k = 0; k < 2; k++) {
		vec2 o = e - vec2(W * (0.86 + 0.13 * float(k)), sl + eye_a.y * (0.36 - 0.24 * float(k)));
		put(c, a, vec3(0.045, 0.03, 0.05), inside(0.0009 * (1.0 - o.x / 0.0065) - abs(o.y - o.x * 0.75), px) * step(0.0, o.x) * step(o.x, 0.0065));
	}
	// dobra da pálpebra e linha de baixo
	float fold = top + lw + 0.0032 * op;
	put(c, a, skin * vec3(0.62, 0.48, 0.46), inside(0.00055 - abs(e.y - fold), px) * step(abs(u - 0.08), 0.68) * step(0.5, op) * 0.8);
	put(c, a, vec3(0.25, 0.13, 0.14), inside(0.0006 - abs(e.y - bot), px) * smoothstep(-0.35, 0.1, u) * step(u, 0.96) * (1.0 - shut) * 0.9);
	put(c, a, skin * vec3(0.72, 0.56, 0.55), inside(0.0005 - abs(e.y - bot + 0.0042 - 0.002 * u * u), px) * step(abs(u), 0.55) * squint);
	// ---- sobrancelha
	float ub = (e.x + 0.001) / (0.0225 * brow_a.w);
	float up = side > 0.0 ? 1.0 : 0.0;
	float bh = brow_a.z + brow_e.x * 0.0055 + brow_e.z * up * 0.0062 + (eye_a.y - 0.0165) * 0.7;
	float by = e.y - bh - max(e.x, -0.0170) * (0.14 + clamp(brow_e.y, -0.8, 1.2) * 0.30) + brow_a.y * (e.x * e.x * 24.0 - 0.0022) + e.x * e.x * 5.0;
	float bt = brow_a.x * (1.0 + 0.55 * smoothstep(1.1, 1.5, brow_e.y)) * smoothstep(-1.12, -0.72, ub) * (1.0 - 0.82 * smoothstep(0.05, 1.12, ub));
	put(c, a, brow, inside(bt - abs(by), px) * step(abs(ub), 1.12));
	// vinco de raiva entre as sobrancelhas
	put(c, a, skin * vec3(0.66, 0.5, 0.48), inside(0.0006 - abs(abs(q.x) - 0.0052 - (q.y - 1.712) * 0.18), px) * step(abs(q.y - 1.709), 0.0058) * smoothstep(0.55, 0.9, brow_e.y));
	// raiva de verdade: a ruga entre as sobrancelhas afunda, junta em V e franze o osso do nariz
	float fury = smoothstep(1.1, 1.5, brow_e.y);
	if (fury > 0.0) {
		vec3 fold = skin * vec3(0.46, 0.42, 0.44);
		float gy = q.y - 1.7115;
		float gl = 1.0 - abs(gy) / 0.0105;
		put(c, a, skin * vec3(0.80, 0.72, 0.72), inside(0.0050 * gl - abs(q.x), px) * step(0.0, gl) * fury * 0.75);
		put(c, a, fold, inside(0.0014 * gl - abs(abs(q.x) - 0.0036 - gy * 0.30), px) * step(0.0, gl) * fury);
		float ny = q.y - 1.6985 + abs(q.x) * 0.55;
		put(c, a, fold, inside(0.0008 - abs(ny), px) * step(abs(q.x), 0.0062) * fury);
		put(c, a, fold, inside(0.0006 - abs(ny + 0.0042), px) * step(abs(q.x), 0.0046) * fury * 0.8);
	}
	// ---- nariz
	vec3 ns = skin * vec3(0.6, 0.42, 0.4);
	vec2 np = vec2(q.x, q.y - 1.6465);
	int nk = int(nose + 0.5);
	if (nk == 0) put(c, a, ns, inside(0.0011 - length(np * vec2(0.45, 1.0)), px));
	if (nk == 1) { put(c, a, ns, inside(0.0008 - abs(np.x - 0.0035 + np.y * 0.16), px) * step(-0.001, np.y) * step(np.y, 0.021)); put(c, a, ns, inside(0.0009 - abs(np.y + 0.0004), px) * step(abs(np.x - 0.0005), 0.0034)); }
	if (nk == 2) { float ay = np.y + 0.0006 - np.x * np.x * 75.0; put(c, a, ns, inside(0.0009 - abs(ay), px) * step(abs(np.x), 0.0062)); put(c, a, ns * 0.8, inside(0.0011 - length((vec2(abs(np.x) - 0.0043, np.y - 0.0004)) * vec2(0.6, 1.0)), px)); }
	if (nk == 3) { put(c, a, mix(skin, ns, 0.55), inside(0.0052 - abs(np.x) * 1.5 - abs(np.y - 0.0008), px) * step(np.x * 0.4, np.y + 0.0026) * step(0.0, np.x)); put(c, a, ns, inside(0.0008 - abs(np.y + 0.0012), px) * step(abs(np.x), 0.0036)); }
	if (nk == 4) { put(c, a, ns, inside(0.0008 - abs(np.x + 0.0032 - sin(np.y * 260.0) * 0.0009), px) * step(0.001, np.y) * step(np.y, 0.026)); put(c, a, ns, inside(0.0010 - abs(np.y + 0.0004 - abs(np.x) * 0.25), px) * step(abs(np.x), 0.0056)); }
	// ---- boca: vão com dente e língua, lábio de cima e de baixo com cor e brilho
	vec2 m = vec2(q.x, q.y - 1.6185);
	int lk = int(lips + 0.5);
	float wide_k = lk == 3 ? 1.14 : (lk == 2 ? 0.86 : 1.0);
	float mw = 0.0165 * wide_k;
	float mu = clamp(m.x / mw, -1.4, 1.4);
	float cor = (mouth.y * 0.0014 * mu * mu + mouth.w * 0.0030 * mu) * (1.0 - buraco);
	float line = m.y - cor;
	float lim = smoothstep(1.03, 0.97, abs(mu));
	float cap = pow(max(1.0 - mu * mu, 0.0), 0.62);
	float op_m = boca.x * (1.0 - boca.w);
	float open_k = smoothstep(0.03, 0.10, op_m);
	float lo = -FENDA * open_k * smoothstep(0.0, 0.25, cap);
	float gap = max(0.0185 * op_m * cap, 0.0001);
	// lábios
	float thu = (lk == 1 ? 0.0036 : 0.0027) * (1.0 - 0.45 * boca.w) * pow(max(1.0 - mu * mu, 0.0), 0.5) * (1.0 - 0.28 * smoothstep(0.16, 0.0, abs(mu)));
	float thl = (lk == 1 ? 0.0050 : 0.0040) * (1.0 - 0.40 * boca.w) * (1.0 - 0.7 * testa.w) * pow(max(1.0 - mu * mu, 0.0), 0.7);
	vec3 lc = mix(skin * vec3(0.86, 0.60, 0.56), vec3(0.74, 0.27, 0.28), lk == 1 ? 0.42 : 0.10);
	float ul = smoothstep(-0.0002, 0.0002, line) * smoothstep(thu + 0.0008, thu - 0.0006, line) * lim;
	float ll = smoothstep(lo + 0.0002, lo - 0.0002, line) * smoothstep(lo - thl - 0.0009, lo - thl + 0.0006, line) * lim;
	put(c, a, lc * 0.86, ul * 0.92);
	put(c, a, lc * 1.04, ll * 0.88);
	put(c, a, min(lc * 1.35 + 0.10, vec3(1.0)), ll * bell(line, lo - thl * 0.42, 0.0009) * smoothstep(0.75, 0.2, abs(mu + 0.12)) * 0.45);
	// sombra debaixo do lábio de baixo
	put(c, a, skin * vec3(0.74, 0.58, 0.56), bell(line, lo - thl - 0.0032, 0.0017) * smoothstep(0.62, 0.1, abs(mu)) * 0.55);
	// vão
	if (open_k > 0.0) {
		float in_m = smoothstep(0.00025, -0.00015, line) * smoothstep(lo - 0.00025, lo + 0.00015, line) * lim * open_k;
		float dep = clamp(line / min(lo, -0.0004), 0.0, 1.0) * gap;       // quanto desceu do lábio de cima, em metros de verdade
		vec3 mc = vec3(0.17, 0.035, 0.045) * (0.65 + 0.35 * dep / gap);
		// língua no fundo; encosta no céu da boca no l, n, t, d
		float tg = smoothstep(gap * (0.62 - 0.48 * boca_l), gap * (0.74 - 0.40 * boca_l), dep) * smoothstep(0.86, 0.55, abs(mu));
		mc = mix(mc, vec3(0.74, 0.30, 0.31) * (0.80 + 0.25 * smoothstep(0.30, 0.0, abs(mu))), tg);
		// dentes de cima, e os de baixo quando a boca fecha neles (s, z, ch)
		float th = min(0.0046, gap * 0.46) * (1.0 - 0.25 * mu * mu);
		float te = smoothstep(th + 0.0003, th - 0.0003, dep) * smoothstep(0.98, 0.84, abs(mu));
		te = max(te, max(teeth, boca_s) * smoothstep(gap - th - 0.0004, gap - th + 0.0004, dep) * smoothstep(0.92, 0.74, abs(mu)));
		vec3 tc = vec3(0.93, 0.915, 0.875) * (0.72 + 0.28 * smoothstep(1.0, 0.2, abs(mu)));
		tc *= 1.0 - 0.16 * smoothstep(0.10, 0.02, abs(fract(mu * 4.2 + 0.5) - 0.5));
		mc = mix(mc, tc, te);
		if (fang > 0.5) mc = mix(mc, tc, smoothstep(0.0078, 0.0070, dep + abs(abs(m.x) - mw * 0.52) * 1.6));
		mc *= mix(0.55, 1.0, smoothstep(0.0, 0.0014, dep));   // sombra do lábio de cima
		if (buraco > 0.5) {
			// parede úmida do lado de dentro; o miolo é furo
			float k = clamp(line / min(lo, -0.0004), 0.0, 1.0);
			float wall = max(1.0 - smoothstep(0.16, 0.20, k), smoothstep(0.80, 0.84, k)) * in_m;
			put(c, a, lc * mix(0.62, 0.30, smoothstep(0.0, 0.18, min(k, 1.0 - k))), wall);
		} else put(c, a, mc, in_m);
	}
	put(c, a, lc * vec3(0.34, 0.26, 0.28), smoothstep(0.00075, 0.0002, abs(line)) * lim * (1.0 - open_k) * mix(0.85, 1.0, boca.w));
	if (fang > 0.5 && open_k < 0.5) put(c, a, vec3(0.97), inside(0.0024 - abs(m.x - mw * 0.5) * 1.9 + line * 0.75, px) * step(line, -0.0002) * step(-0.0036, line));
	// canto da boca: covinha de sombra
	put(c, a, skin * vec3(0.62, 0.46, 0.45), smoothstep(0.0022, 0.0004, length(vec2(abs(m.x) - mw * 1.03, line))) * (0.45 + 0.4 * max(mouth.y, 0.0)));
	if (esforco > 0.02) {
		// sulco do nariz até a boca, vincos entre as sobrancelhas, bolsa apertada do olho
		vec3 wr = skin * vec3(0.70, 0.50, 0.48);
		float nx = abs(q.x) - 0.0195 - (1.652 - q.y) * 0.60;
		float w2 = smoothstep(0.0013, 0.0002, abs(nx)) * smoothstep(1.612, 1.624, q.y) * smoothstep(1.654, 1.644, q.y);
		w2 = max(w2, smoothstep(0.0011, 0.0002, abs(abs(q.x) - 0.0068 - (q.y - 1.700) * 0.16)) * smoothstep(1.690, 1.697, q.y) * smoothstep(1.716, 1.706, q.y) * 0.8);
		vec2 bg = vec2(abs(q.x) - 0.0335, q.y - 1.6725);
		w2 = max(w2, smoothstep(0.0010, 0.0002, abs(bg.y - bg.x * bg.x * 12.0)) * smoothstep(0.016, 0.009, abs(bg.x)) * 0.55);
		put(c, a, wr, w2 * esforco * 0.85);
	}
	if (age > 0.0) {
		vec3 wr = skin * vec3(0.78, 0.64, 0.61);
		float w1 = 0.0;
		// testa, bigode chinês, pé de galinha e bolsa embaixo do olho
		for (int k = 0; k < 2; k++) w1 = max(w1, inside(0.00055 - abs(q.y - 1.742 - 0.0085 * float(k) + q.x * q.x * 1.6), px) * step(abs(q.x), 0.034 - 0.006 * float(k)));
		float nx = abs(q.x) - 0.0190 - (1.650 - q.y) * 0.62 + (1.650 - q.y) * (1.650 - q.y) * 9.0;
		w1 = max(w1, inside(0.0007 - abs(nx), px) * smoothstep(1.622, 1.630, q.y) * smoothstep(1.653, 1.645, q.y));
		for (int k = 0; k < 3; k++) w1 = max(w1, inside(0.00055 - abs(q.y - 1.692 - (abs(q.x) - 0.058) * (0.5 * float(k) - 0.5)), px) * step(0.0585, abs(q.x)) * step(abs(q.x), 0.0675));
		vec2 bg = vec2(abs(q.x) - 0.0335, q.y - 1.6735);
		w1 = max(w1, inside(0.0006 - abs(bg.y - bg.x * bg.x * 9.0), px) * step(abs(bg.x), 0.0125) * 0.8);
		put(c, a, wr, w1 * age);
	}
	if (tears > 0.0) {
		// brilho juntando na pálpebra e dois fios que descem pela bochecha
		float td = bot - e.y;
		float tl = 0.042 * tears;
		float wob = sin(e.y * 210.0) * 0.0007;
		for (int k = 0; k < 2; k++) {
			float tx = e.x - (k == 0 ? 0.0035 : -0.0085) - td * (k == 0 ? 0.10 : -0.16) - wob;
			float ln = tl * (k == 0 ? 1.0 : clamp((tears - 0.55) * 1.9, 0.0, 0.8));
			float tw = 0.0012 + 0.0010 * smoothstep(ln * 0.7, ln, td);
			float on = inside(tw - abs(tx), px) * step(0.0, td) * step(td, ln);
			put(c, a, vec3(0.80, 0.93, 1.0), on * 0.70);
			put(c, a, vec3(1.0), inside(tw * 0.35 - abs(tx + 0.0003), px) * step(0.0, td) * step(td, ln));
		}
		put(c, a, vec3(0.86, 0.95, 1.0), inside(0.0012 - abs(e.y - bot - 0.0008), px) * step(abs(u), 0.72) * min(tears * 3.0, 1.0));
	}
	if (blood > 0.0) {
		float bd = -(m.y - mouth.y * 0.004);
		float bx = m.x - mw * 0.72 - bd * 0.16 - sin(bd * 260.0) * 0.0006;
		float bl2 = 0.034 * blood;
		put(c, a, vec3(0.62, 0.04, 0.07), inside(0.0016 + 0.0008 * smoothstep(bl2 * 0.75, bl2, bd) - abs(bx), px) * step(-0.001, bd) * step(bd, bl2));
	}
	ALPHA_SCISSOR_THRESHOLD = 0.04;
	ALPHA = a;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = iris * glow * 0.55 + ki.rgb * ki.a * pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
}
void light() { toon_light(NORMAL, LIGHT, VIEW, 1.0, LIGHT_COLOR, DIFFUSE_LIGHT); }
