shader_type spatial;
// árvore: casca com relevo, folhas recortadas com luz passando por dentro. alfa: 1 folha, 0 tronco
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
uniform sampler2D folhas : filter_linear_mipmap, repeat_disable;
uniform float sway = 1.0;
uniform float fancy = 0.0;
uniform float calm = 0.0;
uniform vec2 offset;
varying float leaf;
varying float var_k;
varying float inner;
varying vec3 p;
varying vec3 vn;
varying vec3 amb;
varying float gordo;
varying float inner_y;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 ab = o.xz + offset;
	var_k = fract(sin(dot(floor(ab * 3.0), vec2(12.9, 78.2))) * 43758.5);
	leaf = COLOR.a;
	inner = UV2.x;
	p = VERTEX;
	inner_y = clamp(-NORMAL.z * 0.6 + 0.25 + 0.5 * exp(-max(VERTEX.y, 0.0) * 1.1), 0.0, 1.0);
	vn = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	amb = ambient(normalize(MODEL_NORMAL_MATRIX * NORMAL).y) * 1.05;
	gordo = mix(0.48, 0.32, smoothstep(20.0, 160.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)));
	float k = max(VERTEX.y - 1.0, 0.0) * sway;
	float gust = texture(grain, ab * 0.004 - vec2(TIME * 0.02, TIME * 0.009)).r;
	VERTEX.x += (sin(TIME * 1.2 + ab.x * 0.13 + VERTEX.y * 0.3) + gust * 1.6 - 0.6) * k * 0.022;
	VERTEX.z += cos(TIME * 1.0 + ab.y * 0.11 + VERTEX.y * 0.3) * k * 0.014;
	VERTEX += leaf * sway * (0.3 + gust) * 0.05 * vec3(sin(TIME * 4.3 + VERTEX.x * 2.0 + VERTEX.y * 3.0), cos(TIME * 5.1 + VERTEX.z * 2.0), sin(TIME * 3.7 + VERTEX.y * 2.0));
}
void fragment() {
	mediump vec3 c = COLOR.rgb * COLOR.rgb;
	vec3 n = normalize(vn);     // a mesma dos dois lados: o cartão não tem costas escuras
	float h = 0.5;
	float lum = 1.0;
	if (leaf > 0.5) {
		vec4 t = texture(folhas, UV);
		// longe, o recorte engorda um pouco para a copa não ficar rala
		if (t.a < gordo) discard;
		lum = 0.30 + 1.05 * t.r;
		c = (c.g > c.r ? relva(c) : c) * (c.g > c.r ? mix(vec3(0.84, 0.95, 0.92), vec3(1.20, 1.05, 0.78), var_k) : mix(vec3(0.95, 0.90, 0.97), vec3(1.05, 1.04, 1.0), var_k));
		c = mix(c, vec3(dot(c, vec3(0.4, 0.5, 0.1))) * vec3(1.45, 1.05, 0.42), t.g * 0.55);     // folha velha, galho à mostra
		c *= lum * mix(0.34, 1.12, inner);
	} else {
		h = texture(chao, vec2(atan(p.x, p.z) * 0.95, p.y * 0.13)).b;
		// limo do lado da sombra e pé úmido
		float li = smoothstep(0.30, 0.95, h * 0.6 + 0.5 * inner_y);
		c = mix(c, vec3(0.11, 0.15, 0.05), li * 0.55);
		c *= 0.62 + 1.30 * h;
	}
	NORMAL = n;
	ALBEDO = c;
	EMISSION = c * amb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float a = mix(0.25, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
	float k = leaf > 0.5 ? clamp(d * 0.62 + 0.38, 0.0, 1.0) : clamp(d, 0.0, 1.0);
	// contra o sol a folha acende por dentro
	float thru = leaf > 0.5 ? pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * 0.55 : 0.0;
	DIFFUSE_LIGHT += LIGHT_COLOR * (k * 0.88 + thru) * a;
}
