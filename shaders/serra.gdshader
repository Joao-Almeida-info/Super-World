shader_type spatial;
// pilar de arenito: bloco e junta em pé, lasca, escorrido de chuva, mato onde a pedra deita, copa verde no topo e o pé na névoa
render_mode ambient_light_disabled, specular_disabled, cull_back;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
#include "res://shaders/luz.gdshaderinc"
uniform vec3 mist : source_color = vec3(0.8, 0.9, 1.0);
uniform vec3 moss : source_color = vec3(0.26, 0.40, 0.16);
uniform float fancy = 1.0;
uniform float mist_top = 60.0;
uniform float mist_k = 0.8;
varying vec3 wp;
varying vec3 wn;
varying float seed;
varying float topo;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = INSTANCE_CUSTOM.x * 40.0;
	topo = VERTEX.y;
	wp = vec3(VERTEX.x * length(MODEL_MATRIX[0]), w.y, VERTEX.z * length(MODEL_MATRIX[2]));
	NORMAL = normalize(NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)));
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;
	float cam = length(VERTEX);
	float near = 1.0 - smoothstep(60.0, 240.0, cam);
	vec3 n = normalize(NORMAL);
	vec3 b = pow(abs(normalize(wn)), vec3(5.0));
	b /= b.x + b.y + b.z;
	b = max(b - 0.08, 0.0);
	b /= b.x + b.y + b.z;
	vec2 x = wp.zy + seed, z = wp.xy + seed * 1.7, y = wp.xz + seed;
	float big = 0.0, mid = 0.0, fin = 0.0, junta = 0.0;
	// quase toda face olha para um lado só: os outros planos nem são lidos
	if (b.x > 0.0) { big += b.x * texture(chao, x * vec2(0.0125, 0.0048)).b; mid += b.x * texture(chao, x * vec2(0.042, 0.019)).b; junta += b.x * texture(grain, x * vec2(0.060, 0.0040)).r; if (near > 0.0) fin += b.x * texture(chao, x * 0.15).b; }
	if (b.z > 0.0) { big += b.z * texture(chao, z * vec2(0.0125, 0.0048)).b; mid += b.z * texture(chao, z * vec2(0.042, 0.019)).b; junta += b.z * texture(grain, z * vec2(0.060, 0.0040)).r; if (near > 0.0) fin += b.z * texture(chao, z * 0.15).b; }
	if (b.y > 0.0) { big += b.y * texture(chao, y * 0.0125).b; mid += b.y * texture(chao, y * 0.042).b; junta += b.y * 0.6; if (near > 0.0) fin += b.y * texture(chao, y * 0.15).b; }
	fin = mix(0.5, fin, near);
	float racha = smoothstep(0.0, 0.055, abs(junta - 0.47));      // junta em pé, de cima a baixo
	float h = big * 0.40 + mid * 0.38 + fin * 0.22;
	// cor: cinza quente de arenito; camadas mais claras e mais ferrugem; escorrido escuro debaixo das bordas
	c = mix(vec3(dot(c, vec3(0.36, 0.5, 0.14))), c, 0.70);
	float bed = texture(grain, vec2(wp.y * 0.0085 + big * 0.10 + seed, 0.3)).r;
	c *= mix(vec3(0.84, 0.90, 0.98), vec3(1.14, 0.98, 0.82), smoothstep(0.38, 0.60, bed));
	float suja = smoothstep(0.52, 0.36, texture(grain, vec2((wp.x - wp.z) * 0.040 + seed, wp.y * 0.0018)).r);
	c *= mix(1.0, 0.52, suja * 0.8);
	c *= 1.16 * (0.52 + 1.06 * h) * mix(0.70, 1.0, racha);
	float metros = big * 7.0 * smoothstep(60.0, 300.0, cam) + mid * (0.7 * smoothstep(18.0, 90.0, cam) + 1.0 * smoothstep(90.0, 300.0, cam)) * (1.0 - 0.5 * smoothstep(500.0, 1500.0, cam)) + fin * 0.14 + racha * 0.5 * smoothstep(6.0, 40.0, cam);
	n = bump(n, VERTEX, metros, 0.55 + 0.45 * fancy);
	n = normalize(mix(n, normalize(NORMAL), 0.32));
	vec3 w2 = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// mato: na prateleira, na fenda úmida e na copa, que escorre pela beira
	float m = smoothstep(0.34, 0.62, wn.y * 0.75 + w2.y * 0.35 + (mid - 0.5) * 0.45);
	m = max(m, (1.0 - racha) * smoothstep(0.45, 0.62, bed + (big - 0.5) * 0.3) * 0.75);
	m = max(m, smoothstep(0.925, 0.965, topo + (mid - 0.5) * 0.085 + (junta - 0.5) * 0.12));
	float fo = texture(chao, wp.xz * 0.11 + wp.y * vec2(0.07, 0.09)).r;
	c = mix(c, relva(moss * moss) * (0.35 + 1.25 * fo) * (0.75 + 0.5 * mid), m);
	n = normalize(mix(n, normalize(NORMAL), m * 0.5));
	NORMAL = n;
	vec3 wnn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 amb = mix(floor_light, sky_light, wnn.y * 0.5 + 0.5) * (0.66 + 0.75 * h) * 1.12;
	float nv = exp(-max(wp.y - mist_top * 0.12, 0.0) / (mist_top * 0.42)) * mist_k * smoothstep(60.0, 420.0, cam);
	ALBEDO = c * (1.0 - nv);
	EMISSION = mist * nv * 0.92 + c * amb * (1.0 - nv);
	ROUGHNESS = 1.0;
}
void light() {
	float k = clamp(dot(NORMAL, LIGHT) * 0.96 + 0.04, 0.0, 1.0) * smoothstep(0.2, 0.5, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 1.05;
}
