shader_type canvas_item;
render_mode unshaded;
// O que voa na abertura: pétala, folha de bambu, folha de bordo, penugem. Cada uma sabe o seu caminho sozinha.
#include "res://shaders/gota.gdshaderinc"
uniform float agora = 0.0;
uniform vec4 vista = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec2 cam = vec2(0.0);
uniform vec2 tela = vec2(1600.0, 720.0);
uniform vec3 agua = vec3(0.0);
uniform int forma = 0;
uniform vec2 rumo = vec2(0.05, 0.08);
uniform float tam = 0.03;
uniform vec4 cor_a : source_color = vec4(1.0);
uniform vec4 cor_b : source_color = vec4(1.0);
uniform float opaco = 1.0;
const float T = 0.60086;
const float ASP = 2.2222;
varying float alfa;
varying float tom;
varying float foco;
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec2 v = VERTEX, p;
	float t, px, giro, par;
	alfa = 1.0; foco = 0.0;
	if (agua.z > 0.0) {
		// a mesma conta da água: a pétala pousa exatamente onde o anel nasce
		vec2 id = floor(r.xy + 0.5);
		vec4 g = gota(id, agora);
		float c = min(g.z / NO_AR, 1.0), boia = max(g.z - NO_AR, 0.0) * g.w;
		float alto = (1.0 - c) * (3.4 + 1.6 * fract(g.w * 3.7));
		float s = g.z * g.w * 2.1 + id.x * 1.7;
		vec2 l = vec2(sin(s), cos(s * 0.83 + id.y)) * 0.5 * smoothstep(0.0, 0.35, 1.0 - c);
		float Z = max(g.y + l.y, 0.8), X = g.x + l.x + boia * 0.025;
		p = vec2(0.5 + X / (Z * 2.0 * T * ASP), 0.5 + ((agua.x - alto) / Z - agua.y) / (2.0 * T));
		par = min(3.0 / Z, 1.0);
		px = 0.15 / Z / (2.0 * T);
		giro = s;
		float deita = smoothstep(0.86, 1.0, c);
		v.y *= mix(0.35 + 0.65 * abs(cos(s * 1.3)), 0.34, deita);
		giro = mix(s, id.x * 2.0 + boia * 0.1, deita);
		alfa = smoothstep(0.0, 0.05, g.z) * (1.0 - smoothstep(0.86, 1.0, g.z)) * smoothstep(0.9, 1.6, Z);
	} else {
		par = mix(0.22, 1.0, r.z * r.z);
		t = agora * mix(0.55, 1.0, par);
		p = vec2(fract(r.x + t * rumo.x * (0.7 + 0.6 * r.w)) * 1.3 - 0.15, fract(r.y + t * rumo.y * (0.7 + 0.6 * r.z)) * 1.3 - 0.15);
		p += vec2(sin(t * 1.3 + r.w * 40.0), 0.7 * sin(t * 1.9 + r.x * 40.0)) * 0.018 * (0.4 + par);
		px = tam * par * (0.75 + 0.5 * r.w);
		giro = t * (0.7 + r.w) * (r.x > 0.5 ? 1.0 : -1.0) + r.y * 6.28;
		if (forma != 3) v.y *= 0.30 + 0.70 * abs(sin(t * (1.1 + r.w) + r.x * 9.0));
		foco = smoothstep(0.75, 1.0, par);          // bem perto da câmera fica fora de foco
		alfa = mix(1.0, 0.75, foco);
	}
	p += cam * par;
	p = (p - 0.5 - vista.zw) / vista.xy + 0.5;
	float k = px * tela.y / vista.y;
	v = vec2(v.x * cos(giro) - v.y * sin(giro), v.x * sin(giro) + v.y * cos(giro));
	VERTEX = p * tela + v * k;
	tom = fract(r.w * 7.3 + r.x * 3.1);
}
void fragment() {
	vec2 z = UV * 2.0 - 1.0;
	float b = 0.10 + foco * 0.45, a;
	if (forma == 0) {               // pétala: gota larga com um corte na ponta
		float w = 0.66 * sqrt(max(1.0 - z.y * z.y, 0.0)) * (0.80 - 0.32 * z.y);
		a = smoothstep(0.0, b * 1.4, w - abs(z.x)) * smoothstep(-0.02, b, abs(z.x) * 0.9 + z.y + 0.93 );
	} else if (forma == 1) {        // folha de bambu: fina e pontuda
		a = smoothstep(0.0, b * 0.7, 0.17 * (1.0 - z.y * z.y) * (1.2 - 0.5 * z.y) - abs(z.x));
	} else if (forma == 2) {        // bordo: cinco pontas
		float an = atan(z.x, -z.y), l = length(z);
		float R = 0.34 + 0.60 * pow(abs(cos(an * 2.5)), 1.6) * (0.72 + 0.28 * cos(an));
		a = smoothstep(0.0, b, R - l);
		a = max(a, smoothstep(0.05, 0.0, abs(z.x)) * step(0.0, z.y) * step(z.y, 0.95));
	} else {                        // penugem
		a = pow(max(1.0 - length(z), 0.0), 1.5);
	}
	vec4 c = mix(cor_a, cor_b, tom);
	c.rgb *= 0.86 + 0.22 * (0.5 - 0.5 * z.y) + 0.05;
	COLOR = vec4(c.rgb, c.a * a * alfa * opaco);
}
