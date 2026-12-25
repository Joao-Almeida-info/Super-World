shader_type spatial;
// árvore: casca com relevo, folhas recortadas com luz passando por dentro. alfa: 1 folha, 0 tronco
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
uniform sampler2D folhas : filter_linear_mipmap, repeat_disable;
uniform sampler2D vultos : filter_linear_mipmap, repeat_disable;
uniform float sway = 1.0;
uniform vec3 olho;             // onde está a câmera (na conta da sombra a câmera é o sol)
uniform vec3 centro;           // em volta de onde foi feita a lista das árvores inteiras
uniform vec2 lod = vec2(-1.0, 1e9);     // até onde vai a árvore de perto, e até onde a do meio
uniform float fancy = 0.0;
uniform float calm = 0.0;
uniform float rajada = 0.8;                 // o mesmo vento do capim
uniform vec2 sopro = vec2(0.89, 0.45);
uniform vec2 offset;
#include "res://shaders/nublado.gdshaderinc"
varying float foto;
varying float leaf;
varying float sol_n;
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
	sol_n = nublado(o);
	inner = UV2.x;
	p = VERTEX;
	inner_y = clamp(-NORMAL.z * 0.6 + 0.25 + 0.5 * exp(-max(VERTEX.y, 0.0) * 1.1), 0.0, 1.0);
	vn = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	amb = ambient(normalize(MODEL_NORMAL_MATRIX * NORMAL).y) * 1.05;
	gordo = mix(0.48, 0.32, smoothstep(20.0, 160.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)));
	foto = 0.0;
	float dist = distance(o, olho);
	if (UV2.y > 1.5) {
		foto = 1.0;
		vec3 to = normalize(olho - o);
		to = normalize(vec3(to.x, to.y * 0.6, to.z));
		vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), to));
		vec3 u = cross(to, r);
		float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
		vec3 w = o + vec3(0.0, (UV2.x * 0.5 - 0.4) * sy, 0.0) + r * VERTEX.x * sx * (var_k > 0.5 ? 1.0 : -1.0) + u * VERTEX.y * sy;
		vec3 nn = normalize(r * VERTEX.x * (var_k > 0.5 ? 1.0 : -1.0) + u * VERTEX.y + to * UV2.x * 0.30 + vec3(0.0, UV2.x * 0.16, 0.0));
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
		vn = mat3(VIEW_MATRIX) * nn;
		amb = ambient(nn.y) * 1.05;
		if (lod.x >= 0.0 && dist < lod.y) VERTEX = vec3(0.0);
	} else {
	if (lod.x >= 0.0 && UV2.y > 0.5 && (distance(o, centro) < lod.x || dist >= lod.y)) VERTEX = vec3(0.0);
	float k = max(VERTEX.y - 1.0, 0.0) * sway;
	// VENTO em três tempos: a rajada que atravessa o campo (a mesma que deita o capim) verga a copa; o galho responde balançando;
	// e a folha treme depressa, cada cacho no seu ritmo, mais forte quando a rajada passa e mais na beira da copa que no miolo
	float onda = smoothstep(0.34, 0.66, textureLod(grain, ab * 0.011 - sopro * TIME * 0.055, 0.0).r);
	float forca = (0.22 + 0.95 * onda) * rajada;
	mat3 mm = mat3(MODEL_MATRIX);
	vec3 so = normalize(vec3(sopro.x, 0.0, sopro.y) * mm);      // para onde sopra, na conta desta árvore (cada uma está virada para um lado)
	float fase = ab.x * 0.13 + ab.y * 0.11;
	float curva = k * k / (k + 2.5);
	VERTEX += so * curva * 0.058 * (forca * 0.75 + forca * 0.55 * sin(TIME * 1.45 + fase));
	VERTEX += vec3(-so.z, 0.0, so.x) * curva * 0.022 * forca * sin(TIME * 1.05 + fase * 1.7);
	if (leaf > 0.5) {
		// galho: cachos inteiros sobem e descem
		vec3 ca = floor(VERTEX * 0.55 + 0.5);
		float f2 = dot(ca, vec3(2.1, 3.7, 1.3)) + fase;
		float beira = 0.35 + 0.65 * UV2.x;
		VERTEX += (vec3(0.0, 1.0, 0.0) * sin(TIME * 2.3 + f2) + so * 0.8 * sin(TIME * 1.9 + f2 * 1.3)) * 0.085 * forca * beira * sway;
		// folha
		VERTEX += vec3(sin(TIME * 8.5 + VERTEX.x * 5.0 + VERTEX.y * 4.0), cos(TIME * 9.7 + VERTEX.z * 5.0), sin(TIME * 7.9 + VERTEX.y * 6.0)) * (0.016 + 0.040 * forca) * beira * sway;
	}
	}
}
void fragment() {
	mediump vec3 c = COLOR.rgb * COLOR.rgb;
	vec3 n = normalize(vn);     // a mesma dos dois lados: o cartão não tem costas escuras
	float h = 0.5;
	float lum = 1.0;
	if (foto > 0.5) {
		vec4 t = texture(vultos, UV);
		if (t.a < 0.40) discard;
		c = (c.g > c.r ? relva(c) : c) * (c.g > c.r ? mix(vec3(0.84, 0.95, 0.92), vec3(1.20, 1.05, 0.78), var_k) : mix(vec3(0.95, 0.90, 0.97), vec3(1.05, 1.04, 1.0), var_k));
		c = mix(c, vec3(dot(c, vec3(0.4, 0.5, 0.1))) * vec3(1.45, 1.05, 0.42), t.b * 0.55);
		c = mix(c * t.r * 1.67, vec3(0.20, 0.145, 0.10) * (0.4 + t.r), smoothstep(0.4, 0.6, t.g));
	} else if (leaf > 0.5) {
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
	c *= mix(vec3(0.50, 0.56, 0.66), vec3(1.0), sol_n);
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
