shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// A AURA. Uma folha virada para a câmera, atrás do corpo, que conhece o esqueleto: a luz nasce colada na silhueta e a chama corre para o fluxo.
// Quem está dentro nunca é coberto: o corpo tampa a folha. `frente` 1 é a segunda folha, só alguns fios por cima.
#include "luz_ki.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 color2 : source_color = vec3(1.0, 0.8, 0.2);
uniform vec2 j[14];            // cabeça, peito, barriga, bacia, ombros, cotovelos, mãos, joelhos, pés: no plano da folha
uniform vec2 flui = vec2(0.0, 1.0);
uniform float corre = 0.0;
uniform float power = 0.0;
uniform float reach = 1.0;
uniform float frente = 0.0;
uniform vec2 tam = vec2(1.6, 2.0);
uniform vec2 sobe_c = vec2(0.0);
varying vec2 p;
void vertex() { VERTEX.xy = VERTEX.xy * tam + sobe_c; p = VERTEX.xy; }
float osso(vec2 q, int a, int b, float r, vec2 fl, vec2 la, float est) {
	vec2 ab = j[b] - j[a], ap = q - j[a];
	float t = clamp(dot(ap, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	vec2 rel = ap - ab * t;
	float al = dot(rel, fl), ld = dot(rel, la);
	// quanto mais longe no fluxo, mais a chama se fecha em ponta
	if (al > 0.0) { ld *= 1.0 + 0.62 * al * al; al /= est; } else al *= 1.35;
	return length(vec2(al, ld)) - r;
}
float junta(float a, float b) { float h = clamp(0.5 + 0.5 * (b - a) / 0.20, 0.0, 1.0); return mix(b, a, h) - 0.20 * h * (1.0 - h); }
void fragment() {
	float fo = length(flui);
	vec2 fl = fo > 0.05 ? flui / fo : vec2(0.0, 1.0);
	vec2 la = vec2(fl.y, -fl.x);
	float est = 1.0 + (1.5 + 1.7 * reach) * fo;
	float d = osso(p, 1, 3, 0.17, fl, la, est);
	d = junta(d, osso(p, 0, 0, 0.13, fl, la, est));
	d = junta(d, osso(p, 4, 6, 0.06, fl, la, est));
	d = junta(d, osso(p, 6, 8, 0.05, fl, la, est));
	d = junta(d, osso(p, 5, 7, 0.06, fl, la, est));
	d = junta(d, osso(p, 7, 9, 0.05, fl, la, est));
	d = junta(d, osso(p, 3, 10, 0.09, fl, la, est));
	d = junta(d, osso(p, 10, 12, 0.06, fl, la, est));
	d = junta(d, osso(p, 3, 11, 0.09, fl, la, est));
	d = junta(d, osso(p, 11, 13, 0.06, fl, la, est));
	float u = dot(p, la) + 31.7, v = dot(p - j[3], fl);
	// dois ruídos em velocidades diferentes; o primeiro entorta o segundo, e a crista vira língua de fogo
	float n1 = kn(vec2(u * 3.4, v * 1.5 - corre * 2.3));
	float n2 = kn(vec2(u * 7.5 + n1 * 1.6, v * 2.4 - corre * 4.1 + 7.0));
	float n3 = kn(vec2(u * 15.0 + n2, v * 5.0 - corre * 6.5 + 19.0));
	float crista = 1.0 - abs(n2 * 2.0 - 1.0);
	float R = 0.13 + 0.13 * reach;
	float h = 1.0 - d / R;
	float sobe = smoothstep(-0.3, 1.6, v);
	float f = h * 0.80 + (crista * 0.62 + n1 * 0.45 + n3 * 0.22 - 0.76) * mix(0.60, 1.45, sobe) - (1.0 - power) * 0.85;
	vec3 cb = mix(color, color2, smoothstep(0.35, 0.75, n1) * 0.85);
	if (frente > 0.5) {
		// por cima do corpo: poucos fios finos, e nunca na cabeça
		float cabeca = smoothstep(0.20, 0.42, distance(p, j[0]));
		float fio = smoothstep(0.88, 0.99, crista) * smoothstep(0.35, 0.7, n1) * smoothstep(-0.2, 0.5, h) * cabeca;
		ALBEDO = mix(cb, vec3(1.0), 0.35) * fio * 0.55 * power;
		ALPHA = 0.0;
	} else {
		float a = smoothstep(0.10, 0.16, f);
		vec3 c = rampa(f * 0.80 - 0.02, cb);
		float den = mix(0.80, 1.0, smoothstep(0.30, 0.60, f)) * a * smoothstep(0.0, 0.20, power);
		// clarão macio em volta: é ele que faz parecer luz, não papel
		float cl = exp(-max(d, 0.0) * 3.6) * 0.50 + exp(-max(d, 0.0) * 9.0) * 0.45;
		float borda = smoothstep(1.0, 0.72, abs(UV.x * 2.0 - 1.0)) * smoothstep(1.0, 0.80, abs(UV.y * 2.0 - 1.0));
		ALBEDO = (c * den + cb * cl * (1.0 - den * 0.8) * power) * borda;
		ALPHA = den * borda;
	}
}
