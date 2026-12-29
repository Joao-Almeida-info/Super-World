shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// uv.x idade (0 no fio, 1 na cauda), uv.y da base da lâmina até a ponta
uniform vec3 cor : source_color = vec3(0.35, 0.7, 1.0);

float h(float x) { return fract(sin(x * 91.7) * 4375.5); }
float cerda(float x) { float i = floor(x); float f = fract(x); return mix(h(i), h(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	float k = UV.x;
	float v = UV.y;
	// a pincelada afina para o lado de fora conforme envelhece
	float dentro = mix(0.10, 0.80, pow(k, 0.7));
	float w = (v - dentro) / max(1.0 - dentro, 0.01);
	// cerdas: riscos ao longo do movimento, que secam na cauda
	float r = cerda(v * 26.0) * 0.6 + cerda(v * 61.0 + 7.0) * 0.4;
	float seco = smoothstep(0.25, 1.0, k + (1.0 - w) * 0.45);
	float a = smoothstep(0.0, 0.10, w) * step(seco * 0.92, r + 0.12);
	a *= 1.0 - smoothstep(0.985, 1.0, v);
	vec3 fundo = cor * cor * 0.55;
	vec3 c = mix(fundo, cor, smoothstep(0.15, 0.45, w - k * 0.25));
	c = mix(c, vec3(1.0), smoothstep(0.80, 0.90, w - k * 0.35));
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, k)) * 0.94;
}
