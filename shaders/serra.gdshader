shader_type spatial;
// rocha: camadas de sedimento, rachadura em pé, escorrido de chuva, limo nas prateleiras, relevo por pixel e o pé na névoa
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
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = INSTANCE_CUSTOM.x * 40.0;
	wp = vec3(VERTEX.x * length(MODEL_MATRIX[0]), w.y, VERTEX.z * length(MODEL_MATRIX[2]));
	NORMAL = normalize(NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)));
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float tex(vec2 u) { return texture(grain, u).r; }
void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;
	float rock = COLOR.a;
	float cam = length(VERTEX);
	float near = 1.0 - smoothstep(180.0, 700.0, cam);
	vec3 n = normalize(NORMAL);
	if (rock > 0.5) {
		// giro em volta do pilar, sem emenda
		vec3 b = pow(abs(normalize(wn)), vec3(4.0));
		b /= b.x + b.y + b.z;
		vec2 x = wp.zy + seed;
		vec2 z = wp.xy + seed * 1.7;
		vec2 y = wp.xz;
		b = max(b - 0.06, 0.0);
		b /= b.x + b.y + b.z;
		float crack = 0.0, lump = 0.0, r1 = 0.0, r2 = 0.0;
		// quase toda face olha para um lado só: os outros planos nem são lidos
		if (b.x > 0.0) { crack += b.x * tex(x * vec2(0.030, 0.0065)); lump += b.x * tex(x * vec2(0.012, 0.010)); r1 += b.x * texture(chao, x * 0.045).b; if (near > 0.0) r2 += b.x * texture(chao, x * vec2(0.17, 0.13)).b; }
		if (b.z > 0.0) { crack += b.z * tex(z * vec2(0.030, 0.0065)); lump += b.z * tex(z * vec2(0.012, 0.010)); r1 += b.z * texture(chao, z * 0.045).b; if (near > 0.0) r2 += b.z * texture(chao, z * vec2(0.17, 0.13)).b; }
		if (b.y > 0.0) { crack += b.y * tex(y * 0.03); lump += b.y * tex(y * 0.012); r1 += b.y * texture(chao, y * 0.045).b; if (near > 0.0) r2 += b.y * texture(chao, y * 0.17).b; }
		if (near <= 0.0) r2 = r1;
		float fine = mix(r1, r2, 0.35 * near + 0.10);
		float warp = wp.y * 0.16 + (lump - 0.5) * 9.0;
		float lay = fract(warp);
		float ledge = smoothstep(0.0, 0.12, lay) * (1.0 - smoothstep(0.55, 1.0, lay) * 0.7);
		float bed = tex(vec2(floor(warp) * 0.137 + seed, 0.3));
		float split = smoothstep(0.0, 0.05, abs(crack - 0.485));
		float h = ledge * 0.55 + split * 0.45 + (fine - 0.5) * 0.95 + (lump - 0.5) * 0.9;
		c = mix(c * vec3(1.05, 0.96, 0.86), c * vec3(0.86, 0.92, 1.0), smoothstep(0.40, 0.60, bed)) * (0.80 + 0.45 * bed);
		c *= 1.75 * (0.55 + 0.50 * clamp(h, 0.0, 1.0));
		c *= mix(0.74, 1.0, smoothstep(0.38, 0.50, tex(vec2((wp.x + wp.z) * 0.05 + seed, wp.y * 0.0022))));   // escorrido
		n = bump(n, VERTEX, h, fancy * 0.26 * near * smoothstep(1.5, 14.0, cam));
		vec3 w2 = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
		float m = smoothstep(0.30, 0.62, w2.y + (fine - 0.5) * 0.7 + (lump - 0.5) * 0.6);
		c = mix(c, moss * moss * (0.7 + 0.9 * fine), m);
	} else {
		float l1 = tex(wp.xz * 0.16 + wp.y * 0.11);
		float l2 = tex(wp.xz * 0.05 - wp.y * 0.04);
		float l3 = texture(chao, wp.xz * 0.22 + wp.y * 0.15).r;
		c = relva(c) * (0.42 + 0.95 * l3) * (0.70 + 0.55 * smoothstep(0.35, 0.65, l1 * 0.6 + l2 * 0.4));
	}
	NORMAL = n;
	vec3 wnn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 amb = mix(vec3(0.17, 0.19, 0.15), sky_light, wnn.y * 0.5 + 0.5) * 1.05;
	float m = exp(-max(wp.y - mist_top * 0.12, 0.0) / (mist_top * 0.42)) * mist_k;
	ALBEDO = c * (1.0 - m);
	EMISSION = mist * m * 0.92 + c * amb * (1.0 - m);
	ROUGHNESS = 1.0;
}
void light() {
	float k = clamp(dot(NORMAL, LIGHT) * 0.92 + 0.08, 0.0, 1.0) * smoothstep(0.2, 0.5, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 1.05;
}
