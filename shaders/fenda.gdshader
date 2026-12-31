shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A FENDA: a lua que o corte pesado deixa parada no ar. Escura por dentro, brasa na beirada, branca no fio; rasga de dentro para fora.
// uv.x ao longo do arco (0 onde a lâmina entrou, 1 onde saiu), uv.y de dentro para o fio
uniform float idade = 0.0;         // 0 a 1
uniform float semente = 0.0;
uniform float tinta = 0.0;         // 1: a Nanquim, preta de verdade
uniform vec3 cor : source_color = vec3(0.4, 0.8, 1.0);
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	float x = UV.x, v = UV.y;
	float corre = smoothstep(0.0, 0.16, idade);                  // ela se abre no sentido do golpe
	float nasce = smoothstep(corre * 1.12, corre * 1.12 - 0.10, x);
	float f1 = n(vec2(x * 9.0 - idade * 2.0 + semente, v * 7.0)), f2 = n(vec2(x * 24.0 - idade * 4.0, v * 30.0 + semente));
	float m = f1 * 0.6 + f2 * 0.4;
	float some = smoothstep(0.24, 1.0, idade) * 1.15;
	float viva = m * 0.62 + v * 0.42 + (x - 0.5) * 0.14;
	float a = nasce * smoothstep(some - 0.05, some + 0.03, viva) * smoothstep(0.0, 0.10, v + (m - 0.5) * 0.25);
	vec3 fundo = mix(cor * cor * 0.16, cor * 0.42, smoothstep(0.35, 0.70, f1));
	vec3 preto = mix(vec3(0.004, 0.003, 0.010), vec3(0.055, 0.020, 0.110), smoothstep(0.40, 0.62, f1));
	vec3 c = mix(fundo, preto, tinta);
	c = mix(c, cor, smoothstep(0.66, 0.76, f2) * smoothstep(0.25, 0.8, v) * 0.8);
	float queima = smoothstep(some + 0.16, some + 0.02, viva) * step(0.01, some);
	c = mix(c, cor, clamp(smoothstep(0.62, 0.86, v) + queima, 0.0, 1.0));
	c = mix(c, vec3(1.0), smoothstep(0.84, 0.95, v) * (1.0 - smoothstep(0.35, 0.8, idade)));
	c = mix(c, vec3(1.0), exp(-idade * 22.0) * 0.8);
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, idade));
}
