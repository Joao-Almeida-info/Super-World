shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// O RISCO: um fio de luz que atravessa tudo, espera, e então se abre num rasgo de tinta
uniform float idade = 0.0;
uniform float abre = 1.02;         // quando ele se abre
uniform float largo = 1.55;
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.15);
varying float ab;
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz, ax = normalize(MODEL_MATRIX[0].xyz);
	float x = VERTEX.x;                          // -1 a 1
	float meio = length(MODEL_MATRIX[0].xyz);
	vec3 p = o + ax * x * meio;
	vec3 lado = normalize(cross(ax, CAMERA_POSITION_WORLD - p));
	float corre = smoothstep(0.0, 0.05, idade) * 2.4 - 1.2;      // o fio risca de uma ponta à outra
	float d = idade - abre;
	ab = d > 0.0 ? 1.0 - pow(1.0 - min(d / 0.10, 1.0), 3.0) : 0.0;
	float ponta = 1.0 - pow(abs(x), 3.0);
	float fio = 0.020 + 0.030 * exp(-idade * 14.0) + length(CAMERA_POSITION_WORLD - p) * 0.0011;
	float w = mix(fio, largo * (0.72 + 0.28 * sin(x * 9.0 + 1.3)), ab) * ponta;
	w *= step(x, corre);
	p += lado * VERTEX.y * w;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() {
	float v = abs(UV.y - 0.5) * 2.0, x = UV.x;
	float d = idade - abre;
	if (ab < 0.01) {
		ALBEDO = mix(cor, vec3(1.0), 0.75);
		ALPHA = (0.55 + 0.45 * exp(-idade * 9.0)) * smoothstep(1.0, 0.3, v);
	} else {
		// fibras de pincel seco: compridas no sentido do corte, tortas, abrindo do meio para fora
		float s = UV.y + (n(vec2(x * 26.0, 3.0 + UV.y * 2.0)) - 0.5) * 0.34;
		float lado = UV.y < 0.5 ? -1.0 : 1.0;
		float f1 = n(vec2(x * 22.0 - d * 3.0 * lado, s * 11.0)), f2 = n(vec2(x * 58.0 + d * 5.0 * lado, s * 34.0 + 7.0));
		float m = f1 * 0.62 + f2 * 0.38;
		float some = smoothstep(0.14, 0.62, d) * 1.05;
		float borda = 1.0 - v + (m - 0.5) * 0.95;
		float a = smoothstep(0.02, 0.10, borda) * smoothstep(some - 0.05, some + 0.02, m * 0.9 + (1.0 - v) * 0.20);
		vec3 c = mix(vec3(0.004, 0.003, 0.010), vec3(0.055, 0.020, 0.110), smoothstep(0.40, 0.62, f1));
		float veio = 1.0 - abs(f1 * 2.0 - 1.0);
		c = mix(c, cor * cor * 0.75, smoothstep(0.90, 0.985, veio) * smoothstep(0.10, 0.75, v) * smoothstep(0.35, 0.6, f2));
		float quente = smoothstep(0.24, 0.06, borda) + smoothstep(some + 0.14, some, m * 0.9 + (1.0 - v) * 0.20) * step(0.05, some);
		c = mix(c, cor, clamp(quente, 0.0, 1.0));
		c = mix(c, vec3(1.0), exp(-d * 16.0) * 0.9);
		ALBEDO = c;
		ALPHA = clamp(a, 0.0, 1.0);
	}
}
