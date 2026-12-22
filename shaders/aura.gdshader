shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Chama de desenho: silhueta cheia de pontas que muda aos saltos, como animação feita à mão
uniform vec3 color : source_color = vec3(1.0, 0.82, 0.15);
uniform vec3 color2 : source_color = vec3(0.8, 0.2, 0.1);
uniform float fill = 0.75;
uniform float seed = 0.0;
uniform float power = 1.0;
uniform float round_k = 0.0; // 0 chama para cima, 1 halo redondo

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

float spikes(float a, float n, float t, float k) {
	float side = a > 0.0 ? 17.0 : 0.0;
	float u = abs(a) / 3.14159 * n + t;
	float cell = floor(u) + side + k;
	float f = fract(u);
	return pow(1.0 - f, 1.7) * smoothstep(0.0, 0.06, f) * (0.45 + 0.55 * hash(cell));
}

void fragment() {
	float t = floor(TIME * 15.0) / 15.0 + seed;
	vec2 P = vec2((UV.x - 0.5) * 4.4, (1.0 - UV.y) * 5.0 - 1.35);
	float r = length(P);
	float a = atan(P.x, P.y);
	float up = mix(P.y > 0.0 ? 2.15 : 1.15, 0.78, round_k);
	float R = 1.0 / sqrt(pow(sin(a) / mix(0.86, 0.78, round_k), 2.0) + pow(cos(a) / up, 2.0));
	float grow = mix(0.55 + 0.45 * cos(a * 0.8), 0.12, round_k);
	R += (spikes(a, 9.0, t * 2.6, 3.0) * 0.85 + spikes(a, 15.0, t * 4.1, 41.0) * 0.4) * (0.35 + 0.65 * grow) * power;
	float e = R - r;
	float inside = smoothstep(0.0, 0.03, e);
	float edge = 1.0 - smoothstep(0.03, 0.42, e);
	float halo = exp(min(e, 0.0) * 6.0) * 0.4;
	vec3 hot = mix(color, vec3(1.0, 1.0, 0.94), 0.72);
	// três camadas recortadas: borda escura, cor viva e miolo claro
	float rag = spikes(a, 12.0, t * 3.3, 71.0) * 0.55 + spikes(a, 21.0, t * 5.0, 13.0) * 0.25;
	vec3 c = mix(color2, color, step(0.16 + rag * 0.45, e));
	c = mix(c, hot, step(0.62 + rag * 0.8, e));
	ALBEDO = mix(color * 0.95, c, inside);
	float base = mix(smoothstep(-1.3, -0.95, P.y), 1.0, round_k);
	float al = mix(halo, mix(fill, min(1.0, fill * 1.15 + 0.1), edge), inside);
	ALPHA = clamp(al * base, 0.0, 1.0);
}
