shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// O CORTE DA NANQUIM: uma lua grossa de tinta preta. Só a beirada de fora tem a cor de quem cortou. Ela fica no ar, seca, rasga e cai em fiapo.
// uv.x idade (0 no fio, 1 na cauda), uv.y da base da lâmina até a ponta
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.15);
uniform vec3 cor2 : source_color = vec3(0.32, 0.10, 0.75);
uniform float escuro = 1.0;      // 1 a Nanquim
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	float k = UV.x, v = UV.y;
	float dentro = mix(0.06, 0.62, pow(k, 0.9));
	float w = (v - dentro) / max(1.0 - dentro, 0.01);
	// a tinta corre no sentido do corte
	float fio = n(vec2(k * 3.0 + 4.0, v * 34.0)) * 0.6 + n(vec2(k * 7.0, v * 80.0)) * 0.4;
	float mancha = n(vec2(k * 11.0, v * 9.0 + 3.0));
	// rasga de dentro para fora, e a cauda primeiro
	float gasta = smoothstep(0.30, 1.0, k) * 0.95 + (1.0 - w) * 0.30;
	float viva = mix(fio, mancha, 0.45);
	float a = smoothstep(0.0, 0.05, w) * smoothstep(gasta - 0.06, gasta + 0.02, viva + 0.30) * (1.0 - smoothstep(0.985, 1.0, v));
	vec3 c = mix(vec3(0.006, 0.003, 0.014), cor2 * mix(0.42, 0.20, escuro), smoothstep(0.36, 0.62, mancha));
	c = mix(c, cor2, smoothstep(0.60, 0.66, n(vec2(k * 2.0 + 9.0, v * 15.0))) * 0.8);
	c = mix(c, cor * cor * 0.55 + vec3(0.02, 0.0, 0.05), smoothstep(0.56, 0.70, fio) * (1.0 - k * 0.6));
	c = mix(c, cor, smoothstep(0.74, 0.80, fio) * smoothstep(0.35, 0.8, w));
	// beirada: brasa por dentro, branca no fio
	float b = smoothstep(0.86, 0.95, w) + smoothstep(gasta + 0.14, gasta + 0.01, viva + 0.30) * 0.6 * step(0.25, k);
	c = mix(c, cor, clamp(b, 0.0, 1.0));
	c = mix(c, vec3(1.0), smoothstep(0.945, 0.975, w) * (1.0 - smoothstep(0.35, 0.75, k)));
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - smoothstep(0.86, 1.0, k));
}
