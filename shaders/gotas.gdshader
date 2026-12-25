shader_type canvas_item;
// gotinhas na lente depois de atravessar a nuvem ou sair do mar
uniform float wet = 0.0;
uniform float aspect = 2.2;
uniform float rush = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	float a = 0.0;
	float lum = 1.0;
	for (int k = 0; k < 3; k++) {
		float s = 9.0 + float(k) * 8.0;
		vec2 u = UV * vec2(aspect, 1.0) * s;
		// com vento elas escorrem para fora; parado, para baixo
		vec2 dir = (UV - 0.5) * rush * 0.5 + vec2(0.0, 0.10);
		float id0 = h(floor(u) + float(k) * 17.0);
		u -= dir * s * fract(TIME * (0.05 + 0.10 * id0) + id0) * 0.35;
		vec2 c = floor(u);
		vec2 q = fract(u) - 0.5;
		float r = h(c + float(k) * 31.0);
		float cabe = wet * (0.42 - 0.12 * float(k));
		if (r < cabe) {
			vec2 o = (vec2(h(c + 3.0), h(c + 9.0)) - 0.5) * 0.5;
			float rad = (0.08 + 0.17 * h(c + 21.0)) * smoothstep(0.0, 0.035, cabe - r);      // seca encolhendo, em vez de sumir num estalo
			vec2 e = (q - o) / rad;
			e.y *= 0.86;
			float l = length(e);
			if (l < 1.0) {
				float rim = smoothstep(0.55, 1.0, l);
				float hi = smoothstep(0.38, 0.0, length(e - vec2(-0.32, -0.38)));
				float lo = smoothstep(0.6, 0.0, length(e - vec2(0.25, 0.45)));
				lum = mix(0.12, 1.0, max(hi, lo * 0.8));
				a = max(a, (hi * 0.85 + lo * 0.35 + rim * 0.30) * (1.0 - smoothstep(0.93, 1.0, l)));
			}
		}
	}
	COLOR = vec4(vec3(lum), a * smoothstep(0.0, 0.12, wet));
}
