shader_type spatial;
// chão: capim, terra, areia e pedra na mesma textura, escolhidos pela ladeira e pela altura
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float calm = 0.0;
uniform float fancy = 0.0;
uniform vec2 offset;
uniform vec3 soil : source_color = vec3(0.46, 0.35, 0.24);
uniform float green = 1.0;       // quanto o planeta tem mato
uniform float snow = 0.0;        // neve: relevo macio, quase sem contraste
uniform vec3 hole = vec3(0.0, 0.0, -1.0);
uniform vec4 trilha[6];           // estradas perto: começo e fim
uniform int trilhas = 0;
varying vec2 wp;
varying vec2 sp;
varying float wy;
varying float slope;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = w.xz + offset;
	sp = w.xz;
	wy = w.y;
	slope = normalize(NORMAL).y;
}
void fragment() {
	if (max(abs(sp.x - hole.x), abs(sp.y - hole.y)) < hole.z) discard;
	float cam = length(VERTEX);
	float near = 1.0 - smoothstep(8.0, 60.0, cam);
	// cada tamanho girado num ângulo, e de longe o miúdo dá lugar ao graúdo: some a trama de azulejo
	vec4 t1 = texture(chao, vec2(wp.x * 0.96 - wp.y * 0.28, wp.x * 0.28 + wp.y * 0.96) * 0.3125);
	vec4 t3 = texture(chao, vec2(wp.x * 0.92 + wp.y * 0.39, wp.y * 0.92 - wp.x * 0.39) * 0.0067);
	vec4 t2 = texture(chao, vec2(wp.x * 0.60 - wp.y * 0.80, wp.x * 0.80 + wp.y * 0.60) * 0.0571 + (t3.rg - 0.35) * 0.55);
	t1 = mix(t1, t2, smoothstep(25.0, 120.0, cam));
	t2 = mix(t2, t3, smoothstep(110.0, 520.0, cam) * 0.85);
	float mac = t3.a * 0.40 + t2.a * 0.28 + texture(chao, vec2(wp.x * 0.81 - wp.y * 0.59, wp.x * 0.59 + wp.y * 0.81) * 0.0017).a * 0.32;
	float rock = 1.0 - smoothstep(0.70, 0.86, slope + (t2.b - 0.5) * 0.10);
	float sand = 1.0 - smoothstep(2.0, 5.2, wy + (mac - 0.5) * 2.5);
	// clareira de terra batida no meio do mato
	float bare = smoothstep(0.72, 0.90, mac + (t2.g - 0.5) * 0.35) * green * (1.0 - sand);
	vec3 c = COLOR.rgb * COLOR.rgb;
	c = mix(c, relva(c), green * (1.0 - rock) * (1.0 - sand));
	c = mix(c, soil * soil * 1.15, bare * 0.72 * (1.0 - rock));
	// estrada: dois sulcos de roda, capim que insiste no meio e a beirada comida
	float via = 0.0, sulco = 0.0;
	for (int i = 0; i < trilhas; i++) {
		vec2 ab = trilha[i].zw - trilha[i].xy;
		float l = length(ab);
		vec2 u = ab / max(l, 1.0);
		vec2 r = sp - trilha[i].xy;
		float s = dot(r, u);
		if (s < 0.0 || s > l) continue;
		float fim = smoothstep(0.0, 60.0, s) * smoothstep(0.0, 60.0, l - s);
		float d = abs(dot(r, vec2(-u.y, u.x)) - (sin(s * 0.021 + l * 0.37) * 7.0 + sin(s * 0.057 + l) * 3.0) * fim);
		float b = 1.0 - smoothstep(1.35, 2.15, d + (t2.a - 0.5) * 1.6 + (t1.g - 0.5) * 0.5);
		via = max(via, b);
		sulco = max(sulco, (1.0 - smoothstep(0.10, 0.42, abs(d - 0.72))) * b);
	}
	via *= (1.0 - rock) * (1.0 - sand) * (1.0 - 0.45 * snow);
	bare = max(bare, via);
	c = mix(c, soil * soil * mix(1.35, 0.85, sulco), via * mix(0.80, 0.55, snow));
	float dd = mix(t2.g, t1.g, 0.35 + 0.35 * near);
	float dg = mix(dd, mix(t2.r, t1.r, 0.30 + 0.45 * near), smoothstep(0.2, 0.9, green));
	float dr = mix(t2.b, t1.b, 0.30 + 0.30 * near);
	float h = mix(mix(dg, dd, max(sand, bare)), dr, rock);
	// deserto e cinza: cor de terra, não de tinta
	c = mix(c, mix(vec3(dot(c, vec3(0.36, 0.5, 0.14))), c, 0.66) * vec3(1.0, 1.06, 1.10), (1.0 - green) * (1.0 - snow));
	c = mix(c, mix(c, vec3(0.80, 0.85, 0.92), 0.55) * 0.50, snow * (1.0 - rock));
	// neve pisada: mais escura e azulada no sulco
	c *= mix(vec3(1.0), mix(vec3(0.80, 0.84, 0.90), vec3(0.50, 0.55, 0.64), sulco), via * snow);
	float soft = (1.0 - 0.72 * snow * (1.0 - rock)) * mix(1.0, 0.45, smoothstep(120.0, 900.0, cam)) * (1.0 - 0.5 * calm);
	float k = mix(mix(0.50 + 1.05 * dg, 0.74 + 0.52 * dd, max(sand, bare)), 0.46 + 1.05 * dr, rock);
	c *= mix(1.0, k, soft);
	// manchas grandes: mais seco aqui, mais úmido ali
	c *= mix(vec3(0.80, 0.90, 0.86), vec3(1.20, 1.10, 0.92), smoothstep(0.25, 0.75, mac));
	float cloud = mix(texture(grain, wp * 0.0011 + vec2(TIME * 0.0016, TIME * 0.0007)).r, 0.53, calm);
	c *= mix(vec3(0.62, 0.68, 0.78), vec3(1.0), smoothstep(0.38, 0.56, cloud));
	vec3 n = normalize(NORMAL);
	if (fancy > 0.5) { n = bump(n, VERTEX, h, (0.16 * near + 0.05 * rock) * (1.0 - 0.6 * snow)); }
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	ALBEDO = c;
	EMISSION = c * ambient(wn.y) * (0.85 + 0.45 * h);
	ROUGHNESS = 1.0;
}
void light() {
	float k = clamp(dot(NORMAL, LIGHT) * 0.9 + 0.1, 0.0, 1.0) * mix(0.12, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.92;
}
