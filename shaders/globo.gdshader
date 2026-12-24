shader_type spatial;
// globo ocular: branco úmido com veia fina, íris funda atrás da córnea, sombra da pálpebra e reflexo de verdade
render_mode specular_disabled, ambient_light_disabled, shadows_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/olho.gdshaderinc"
uniform vec3 iris : source_color = vec3(0.2, 0.45, 0.8);
uniform vec4 eye_b = vec4(0.0112, 0.0150, 0.0, 1.0);
uniform vec2 look = vec2(0.0);
uniform float side = 1.0;
uniform float shine = 0.0;
uniform float raio = 0.040;
uniform float iris_k = 1.0;     // susto encolhe, pidão cresce
uniform float vida = 1.0;       // 0: olho de peixe morto; 2: estrelinha
varying vec3 p;
varying vec3 vdir;
void vertex() {
	p = VERTEX;          // esfera de raio 1, frente em +Z
	vdir = normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz - VERTEX);
}
float ring(float a, float b, float x) { return smoothstep(a, b, x); }
void fragment() {
	vec3 n = normalize(p);
	vec2 e = n.xy * raio / 1.125;                     // mesma régua do recorte
	float s = side;
	float op = s > 0.0 ? open.y : open.x;
	float top, bot;
	lids(vec2(e.x * s, e.y), op, top, bot);
	float W = eye_a.x;
	vec3 c = vec3(0.93, 0.925, 0.93);
	c = mix(c, vec3(0.90, 0.72, 0.68), 0.45 * smoothstep(0.55, 1.05, abs(e.x) / W));       // canto rosado
	float ve = sin(e.x * 900.0 + sin(e.y * 700.0) * 2.0) * sin(e.y * 520.0 + e.x * 300.0);
	c = mix(c, vec3(0.86, 0.55, 0.52), 0.10 * smoothstep(0.6, 1.0, ve) * smoothstep(0.5, 1.0, abs(e.x) / W));
	// íris: disco 1,6 mm para dentro, a vista entra de lado e ela anda
	vec2 ctr = vec2(look.x * W * 0.42 - 0.0012, look.y * 0.0052 + (eye_a.y - eye_a.z) * 0.32);
	vec2 sz = eye_b.xy * iris_k;
	vec2 i0 = (e - ctr) / sz;
	vec2 par = vdir.xy / max(vdir.z, 0.35) * 0.0017;
	vec2 i = (e - par - ctr) / sz;
	float r = length(i);
	float a = atan(i.y, i.x);
	float fib = 0.5 + 0.5 * sin(a * 31.0 + sin(a * 7.0) * 2.0 + r * 5.0);
	vec3 ic = mix(iris * 0.50, min(iris * 1.45 + 0.06, vec3(1.0)), smoothstep(0.35, -0.75, i.y));     // luz atravessa por baixo
	ic *= mix(0.80, 1.18, fib * smoothstep(0.34, 0.60, r));
	ic = mix(ic, min(iris * 1.7 + 0.10, vec3(1.0)), 0.45 * (1.0 - smoothstep(0.0, 0.10, abs(r - 0.52))));
	ic *= mix(1.0, 0.28, smoothstep(0.76, 0.98, r));
	float pu;
	if (eye_b.z < 0.5) pu = 1.0 - smoothstep(0.35, 0.41, length(i * vec2(1.0, 0.86)));
	else if (eye_b.z < 1.5) pu = 1.0 - smoothstep(0.0, 0.05, abs(i.x) - 0.17 * (1.0 - i.y * i.y * 0.9));
	else pu = max(1.0 - smoothstep(0.08, 0.12, abs(r - 0.42)), 1.0 - smoothstep(0.10, 0.15, r));
	ic = mix(ic, vec3(0.012, 0.010, 0.014), clamp(pu, 0.0, 1.0));
	float on = 1.0 - smoothstep(0.96, 1.04, length(i0));
	ic = mix(vec3(dot(ic, vec3(0.33))) * 0.7, ic, min(vida, 1.0) * 0.75 + 0.25);
	c = mix(c, ic, on);
	c *= mix(1.0, 0.80, (1.0 - smoothstep(0.0, 0.10, abs(length(i0) - 1.04))) * 0.6);
	// sombra da pálpebra e dos cílios
	c *= mix(vec3(0.36, 0.33, 0.42), vec3(1.0), smoothstep(-0.0005, 0.0085, top - e.y));
	c *= mix(0.70, 1.0, smoothstep(0.0, 0.0022, e.y - bot));
	c = mix(c, mix(iris, vec3(1.0), 0.45), shine * mix(0.10, 0.45, on));
	// lágrima na pálpebra de baixo
	c += vec3(0.35) * (1.0 - smoothstep(0.0, 0.0007, abs(e.y - bot - 0.0010))) * smoothstep(0.9, 0.3, abs(e.x) / W) * 0.6;
	ALBEDO = c;
	// reflexos: a janela de luz fica do lado da câmera; outro menor embaixo
	vec3 vn = normalize(NORMAL);
	vec2 hl = (e - ctr) / sz - vec2(-0.36, 0.44) - par / sz * 0.5;
	float k1 = 1.0 - smoothstep(0.20, 0.26, length(hl * vec2(1.0, 0.82)));
	float k2 = 1.0 - smoothstep(0.08, 0.13, length((e - ctr) / sz - vec2(0.38, -0.48)));
	k1 *= min(vida, 1.0); k2 *= min(vida, 1.0);
	if (vida > 1.0) {
		// olho marejado: brilho tremido e estrelinhas
		vec2 w = (e - ctr) / sz;
		w.x += 0.05 * sin(TIME * 9.0 + w.y * 7.0);
		k1 = max(k1, (vida - 1.0) * (1.0 - smoothstep(0.22, 0.30, length((w - vec2(0.30, 0.30)) * vec2(1.0, 0.8)))));
		k2 = max(k2, (vida - 1.0) * (1.0 - smoothstep(0.30, 0.40, length((w - vec2(-0.10, -0.55)) * vec2(0.55, 1.4)))));
	}
	EMISSION = vec3(1.0, 0.98, 0.95) * (k1 * 0.95 + k2 * 0.45) * smoothstep(0.10, 0.45, op) + iris * shine * on * 0.35;
	ROUGHNESS = 1.0;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.5 + 0.62, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * d / PI * (LIGHT_IS_DIRECTIONAL ? 1.30 : ATTENUATION * 0.9);
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, h), 0.0), 240.0) * 1.2 * (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION);
}
