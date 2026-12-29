#ifdef CONTA
uniform vec3 sol_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sol_cor = vec3(1.0);
#include "res://shaders/nevoa_v.gdshaderinc"
vec3 reta(vec3 x) { return x * (x * (x * 0.305306 + 0.682171) + 0.0125229); }
vec3 junta_luz(vec3 sombra, vec3 cc, vec3 sol) {
	return max(1.055 * pow(max(mix(reta(sombra) + reta(cc) * sol, nevoa.rgb, nevoa.a), vec3(0.0)), vec3(0.416667)) - 0.055, vec3(0.0));
}
#endif
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
#include "res://shaders/luz.gdshaderinc"
uniform vec3 mist : source_color = vec3(0.8, 0.9, 1.0);
uniform vec3 moss : source_color = vec3(0.26, 0.40, 0.16);
uniform float fancy = 1.0;
uniform float mist_top = 60.0;
uniform float mist_k = 0.8;
#include "res://shaders/nublado.gdshaderinc"
#include "res://shaders/frio.gdshaderinc"
varying float nev_v;
varying vec3 wp;
varying float sol_n;
varying vec3 wn;
varying float seed;
varying float topo;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = INSTANCE_CUSTOM.x * 40.0;
	topo = VERTEX.y;
	sol_n = nublado(w);
	nev_v = gelo(MODEL_MATRIX[3].xz);
	wp = vec3(VERTEX.x * length(MODEL_MATRIX[0]), w.y, VERTEX.z * length(MODEL_MATRIX[2]));
	NORMAL = normalize(NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)));
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
#ifdef CONTA
	nevoa = nevoa_em(w, CAMERA_POSITION_WORLD, sol_dir);
#endif
}
// relevo com ladeira máxima: onde a pedra troca de face a altura pula, e o pulo virava uma costura de pontinhos
vec3 relevo(vec3 n, vec3 vtx, float h, float k) {
	vec3 px = dFdx(vtx), py = dFdy(vtx);
	float hx = dFdx(h), hy = dFdy(h);
	float lx = length(px) * 0.9, ly = length(py) * 0.9;
	// ladeira impossível é emenda, não é pedra: ali fica liso
	hx *= 1.0 - smoothstep(lx, lx * 2.0, abs(hx));
	hy *= 1.0 - smoothstep(ly, ly * 2.0, abs(hy));
	vec3 r1 = cross(py, n), r2 = cross(n, px);
	float det = dot(px, r1);
	return normalize(abs(det) * n - sign(det) * (hx * r1 + hy * r2) * k);
}
void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;
	float cam = length(VERTEX);
	float near = 1.0 - smoothstep(60.0, 240.0, cam);
	vec3 n = normalize(NORMAL);
	vec3 b = abs(normalize(wn));
	float big, mid, junta, fin = 0.5;
	vec3 dwx = dFdx(wp), dwy = dFdy(wp);
	// uma face por ponto; a troca acontece em cima de uma fenda
	if (b.y > 0.80) {
		vec2 y = wp.xz + seed;
		big = texture(chao, y * 0.0125).b; mid = texture(chao, y * 0.042).b; junta = 0.6;
		if (near > 0.0) fin = texture(chao, y * 0.15).b;
	} else {
		vec2 q = b.x > b.z ? wp.zy + seed : wp.xy + seed * 1.7;
		// a leitura leva a inclinação da própria face: na troca, a automática via um salto, pegava a cor média e pintava pontinhos
		vec2 gx = b.x > b.z ? dwx.zy : dwx.xy, gy = b.x > b.z ? dwy.zy : dwy.xy;
		vec2 e1 = vec2(0.0125, 0.0048), e2 = vec2(0.042, 0.019), e3 = vec2(0.060, 0.0040);
		big = textureGrad(chao, q * e1, gx * e1, gy * e1).b; mid = textureGrad(chao, q * e2, gx * e2, gy * e2).b; junta = textureGrad(grain, q * e3, gx * e3, gy * e3).r;
		if (near > 0.0) fin = textureGrad(chao, q * 0.15, gx * 0.15, gy * 0.15).b;
	}
	fin = mix(0.5, fin, near);
	float racha = smoothstep(0.0, 0.055, abs(junta - 0.47));      // junta em pé, de cima a baixo
	racha = mix(racha, 0.86, smoothstep(0.025, 0.085, fwidth(junta)));      // fenda mais fina que um ponto da tela virava linha pontilhada
	float h = big * 0.40 + mid * 0.38 + fin * 0.22;
	// cor: cinza quente de arenito; camadas mais claras e mais ferrugem; escorrido escuro debaixo das bordas
	c = mix(vec3(dot(c, vec3(0.36, 0.5, 0.14))), c, 0.70);
	float bed = texture(grain, vec2(wp.y * 0.0085 + big * 0.10 + seed, 0.3)).r;
	c *= mix(vec3(0.84, 0.90, 0.98), vec3(1.14, 0.98, 0.82), smoothstep(0.38, 0.60, bed));
	float suja = smoothstep(0.52, 0.36, texture(grain, vec2((wp.x - wp.z) * 0.040 + seed, wp.y * 0.0018)).r);
	c *= mix(1.0, 0.52, suja * 0.8);
	c *= 1.16 * (0.52 + 1.06 * h) * mix(0.70, 1.0, racha);
	float metros = big * 7.0 * smoothstep(60.0, 300.0, cam) + mid * (0.7 * smoothstep(18.0, 90.0, cam) + 1.0 * smoothstep(90.0, 300.0, cam)) * (1.0 - 0.5 * smoothstep(500.0, 1500.0, cam)) + fin * 0.14 + racha * 0.5 * smoothstep(6.0, 40.0, cam);
	n = relevo(n, VERTEX, metros, 0.55 + 0.45 * fancy);
	n = normalize(mix(n, normalize(NORMAL), 0.32));
	vec3 w2 = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// mato: na prateleira, na fenda úmida e na copa, que escorre pela beira
	float m = smoothstep(0.34, 0.62, wn.y * 0.75 + w2.y * 0.35 + (mid - 0.5) * 0.45);
	m = max(m, (1.0 - racha) * smoothstep(0.45, 0.62, bed + (big - 0.5) * 0.3) * 0.75);
	m = max(m, smoothstep(0.925, 0.965, topo + (mid - 0.5) * 0.085 + (junta - 0.5) * 0.12));
	float fo = texture(chao, wp.xz * 0.11 + wp.y * vec2(0.07, 0.09)).r;
	c = mix(c, mix(relva(moss * moss) * (0.35 + 1.25 * fo) * (0.75 + 0.5 * mid), vec3(0.62, 0.67, 0.74) * (0.85 + 0.3 * mid), nev_v), m);
	n = normalize(mix(n, normalize(NORMAL), m * 0.5));
	c *= mix(vec3(0.50, 0.56, 0.66), vec3(1.0), sol_n);
#ifndef CONTA
	NORMAL = n;
#endif
	vec3 wnn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 amb = mix(floor_light, sky_light, wnn.y * 0.5 + 0.5) * (0.66 + 0.75 * h) * 1.12;
	float nv = exp(-max(wp.y - mist_top * 0.12, 0.0) / (mist_top * 0.42)) * mist_k * smoothstep(60.0, 420.0, cam);
#ifdef CONTA
	float ks = clamp(dot(n, mat3(VIEW_MATRIX) * sol_dir) * 0.96 + 0.04, 0.0, 1.0);
	ALBEDO = junta_luz(mist * nv * 0.92 + c * amb * (1.0 - nv), c * (1.0 - nv), sol_cor * ks * 1.05);
#else
	ALBEDO = c * (1.0 - nv);
	EMISSION = mist * nv * 0.92 + c * amb * (1.0 - nv);
	ROUGHNESS = 1.0;
#endif
}
#ifndef CONTA
void light() {
	float k = clamp(dot(NORMAL, LIGHT) * 0.96 + 0.04, 0.0, 1.0) * smoothstep(0.2, 0.5, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 1.05;
}
#endif
