shader_type spatial;
// casa, móvel, pedra solta: o material vem no alfa da cor do vértice
// 1 liso, .9 reboco, .8 madeira, .7 telha, .6 pedra assentada, .5 rocha, .4 terra/palha, .3 folha
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
uniform sampler2D obra : filter_linear_mipmap, repeat_enable;
uniform float fancy = 0.0;
uniform float calm = 0.0;
uniform float sway = 0.0;
uniform vec2 offset;
#include "res://shaders/frio.gdshaderinc"
#include "res://shaders/molhado.gdshaderinc"
varying vec3 cena;
varying float nev_v;
varying float cima;
varying vec3 p;
varying vec3 q;
varying vec2 fu;          // tecido da face, já pronto
varying float cimo;
void vertex() {
	p = VERTEX;
	cena = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nev_v = gelo((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
	cima = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	q = NORMAL;
	vec3 qn = normalize(NORMAL);
	vec3 tu = abs(qn.y) > 0.97 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), qn));
	fu = vec2(dot(VERTEX, tu), -dot(VERTEX, cross(qn, tu)));
	cimo = 0.62 + 0.38 * smoothstep(0.0, 1.6, VERTEX.y);
}
void fragment() {
	mediump vec3 c = COLOR.rgb * COLOR.rgb;
	mediump float m = COLOR.a;
	float cam = length(VERTEX);
	float near = 1.0 - smoothstep(14.0, 70.0, cam);
	vec3 qn = normalize(q);
	// tecido da superfície: anda pela face, seja parede, chão ou água do telhado
	vec2 u = fu;
	mediump float g = texture(chao, u * 0.045).a;
	mediump float h = 0.5;
	mediump float k = 1.0;
	float deep = 0.0;
	if (m > 0.95) {
		h = texture(chao, u * 0.35).g;
		k = 0.90 + 0.16 * h;
	} else if (m > 0.85) {
		h = texture(obra, u * 0.30).r;
		k = 0.36 + 0.66 * h;
		// barro que respinga no pé da parede e escorrido debaixo do beiral
		float mud = 1.0 - smoothstep(0.35, 1.5, p.y + (g - 0.5) * 1.4);
		c = mix(c, c * vec3(0.62, 0.52, 0.42), mud * 0.7 * step(0.2, 1.0 - abs(qn.y)));
		deep = 0.020;
	} else if (m > 0.75) {
		h = texture(obra, u * vec2(0.95, 0.42)).g;
		k = 0.34 + 1.15 * h;
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.05, 1.0, 0.94), 0.22 * g);
		deep = 0.022;
	} else if (m > 0.65) {
		h = texture(obra, u * vec2(0.42, 0.42)).b;
		k = 0.30 + 1.30 * h;
		// telha velha: umas mais queimadas, limo nas de baixo
		c *= mix(vec3(0.80, 0.78, 0.80), vec3(1.12, 1.02, 0.94), smoothstep(0.3, 0.7, g));
		c = mix(c, vec3(0.10, 0.12, 0.05), smoothstep(0.62, 0.90, g + (0.5 - h) * 0.3) * 0.45);
		deep = 0.055;
	} else if (m > 0.55) {
		h = texture(obra, u * 0.42).a;
		k = 0.36 + 1.05 * h;
		c = mix(c, vec3(0.10, 0.13, 0.05), smoothstep(0.66, 0.92, g + (0.45 - h) * 0.4) * 0.5);
		deep = 0.045;
	} else if (m > 0.45) {
		// pedra solta tem lado para todo canto: três planos misturados
		vec3 w = pow(abs(qn), vec3(4.0));
		w /= w.x + w.y + w.z;
		h = texture(chao, p.zy * 0.26).b * w.x + texture(chao, p.xz * 0.26).b * w.y + texture(chao, p.xy * 0.26).b * w.z;
		c = mix(vec3(dot(c, vec3(0.36, 0.5, 0.14))), c, 0.45);
		k = 0.44 + 1.05 * h;
		float mo = smoothstep(0.45, 0.85, qn.y + (h - 0.5) * 0.7) * smoothstep(0.50, 0.75, g);
		c = mix(c, vec3(0.09, 0.13, 0.04), mo * 0.55);
		deep = 0.05;
	} else if (m > 0.35) {
		h = texture(chao, u * 0.5).g;
		k = 0.62 + 0.72 * h;
		deep = 0.02;
	} else {
		h = texture(chao, u * 0.9).r;
		k = 0.45 + 1.25 * h;
		c = relva(c);
		deep = 0.05;
	}
	c *= k;
	mediump float ne = 0.0;
	if (nev_v > 0.01) {
		// neve no telhado, na pedra e na soleira: fina na quina, grossa no meio, e a parede fica como era
		ne = nev_v * smoothstep(0.42, 0.72, cima + (g - 0.5) * 0.45 + (h - 0.5) * 0.12);
		c = mix(c, vec3(0.62, 0.67, 0.74) * (0.90 + 0.2 * g), ne);
		h = mix(h, 0.6, ne);
	}
	vec3 n = normalize(NORMAL);
	if (fancy > 0.5 && deep > 0.0 && near > 0.0) { n = bump(n, VERTEX, h, deep * near); }
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// perto do chão chega menos céu
	vec3 brilha = vec3(0.0);
	if (molha > 0.01) {
		// o que olha para cima encharca; a parede só escorre
		mediump float topo = smoothstep(0.10, 0.60, cima) * (1.0 - ne);
		c = encharca(c, mix(0.30, 1.0, topo));
		vec3 I = (INV_VIEW_MATRIX * vec4(normalize(VERTEX), 0.0)).xyz;
		brilha = m_beira * pow(1.0 - max(-dot(I, wn), 0.0), 4.0) * molha * topo * (m > 0.35 ? 0.38 : 0.12);
		// calçada e pátio: a poça mora na junta e na pedra gasta. Mesa e telhado não
		if (m_poca > 0.5 && cima > 0.985 && p.y < 0.40 && cam < 70.0 && m > 0.35) {
			mediump float a = poca(cena.xz + offset, 1.0 - h * 0.8, (1.0 - ne) * smoothstep(70.0, 45.0, cam));
			if (a > 0.01) {
				float f;
				vec3 e = poca_cor(cena, CAMERA_POSITION_WORLD, f);
				c = mix(c, c * 0.46 * (1.0 - f), a);
				brilha = mix(brilha, e * f, a);
				NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, a));
			}
		}
	}
	ALBEDO = c;
	EMISSION = c * ambient(wn.y) * 1.25 * cimo * (0.70 + 0.45 * h) + brilha;
	ROUGHNESS = 1.0;
}
void light() {
	float k = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * smoothstep(0.15, 0.85, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.74;
}
