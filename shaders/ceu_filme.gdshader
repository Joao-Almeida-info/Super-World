shader_type spatial;
// céu dos filmes: três cores do chão ao alto, um sol baixo e, se pedido, estrelas
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec3 alto : source_color = vec3(0.02, 0.03, 0.08);
uniform vec3 meio : source_color = vec3(0.10, 0.12, 0.22);
uniform vec3 chao : source_color = vec3(0.02, 0.02, 0.04);
uniform vec3 sol_c : source_color = vec3(1.0, 0.7, 0.4);
uniform vec3 sol_d = vec3(0.0, 0.05, -1.0);
uniform float sol = 0.0;
uniform float estrelas = 0.0;
uniform float montes = 0.0;        // serras em neblina, uma atrás da outra
varying vec3 d;
void vertex() { d = VERTEX; }
float h(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float m1(float x, float k) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(vec3(i, k, 1.0)), h(vec3(i + 1.0, k, 1.0)), f); }
float serra(float a, float k) { return m1(a * 3.0, k) * 0.55 + m1(a * 7.0, k + 5.0) * 0.28 + m1(a * 19.0, k + 9.0) * 0.12 + m1(a * 47.0, k + 13.0) * 0.05; }
void fragment() {
	vec3 n = normalize(d);
	vec3 c = mix(meio, alto, smoothstep(0.0, 0.55, n.y));
	c = mix(c, chao, smoothstep(0.02, -0.12, n.y));
	float s = max(dot(n, normalize(sol_d)), 0.0);
	c += sol_c * sol * (0.55 * pow(s, 9.0) + 0.9 * pow(s, 90.0) + step(0.9986, s));
	if (montes > 0.0) {
		float a = atan(n.x, -n.z) + 9.0;
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float topo = 0.30 - k * 0.085; float y = topo * (0.25 + serra(a * (1.0 + k * 0.4), k * 3.0 + 2.0));
			float neb = clamp((y - n.y) / (topo * 0.62), 0.0, 1.0);
			float corpo = smoothstep(0.0, 0.004, y - n.y) * (1.0 - neb * neb) * step(-0.02, n.y);
			c = mix(c, meio * (0.74 - k * 0.22), corpo * montes);
		}
	}
	if (estrelas > 0.0) {
		vec3 q = n * 90.0;
		vec3 i = floor(q);
		float r = h(i);
		float e = step(0.975, r) * smoothstep(0.42, 0.0, length(fract(q) - 0.5)) * (0.5 + 0.5 * h(i + 7.0));
		c += vec3(0.85, 0.92, 1.0) * e * estrelas * smoothstep(-0.05, 0.2, n.y + estrelas - 1.0 + 0.2);
	}
	ALBEDO = c;
}
