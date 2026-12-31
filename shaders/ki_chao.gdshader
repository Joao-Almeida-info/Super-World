shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// a luz da aura no chão: clarão, ondas que saem do pé e se gastam no caminho, e raios de vento
#include "luz_ki.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform float power = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), a = atan(p.y, p.x) / 6.2831 + 0.5;
	float fim = smoothstep(1.0, 0.70, r);
	vec3 c = color * (exp(-r * 4.6) * 0.95 + exp(-r * 1.9) * 0.16);
	float al = exp(-r * 6.0) * 0.30;
	for (int i = 0; i < 2; i++) {
		float k = fract(TIME * 0.95 + float(i) * 0.5);
		float raio = 0.10 + 0.84 * (1.0 - pow(1.0 - k, 2.0));
		float n = kv(vec2(a * 14.0, r * 7.0 - TIME * 2.0 + float(i) * 9.0), 14.0);
		float w = 0.085 * (1.0 - k * 0.6);
		float q = 1.0 - abs(r - raio) / w;
		float on = smoothstep(k * 0.95, k * 0.95 + 0.10, q * 0.75 + n * 0.55) * step(0.0, q);
		c += rampa(q * 0.9 - k * 0.45, color) * on * (1.0 - k) * 1.1;
		al = max(al, on * (1.0 - k) * 0.6);
	}
	float v = kv(vec2(a * 46.0, r * 1.6 - TIME * 3.2), 46.0);
	c += mix(color, vec3(1.0), 0.3) * smoothstep(0.70, 0.86, v) * smoothstep(0.10, 0.30, r) * 0.42;
	ALBEDO = c * power * fim;
	ALPHA = clamp(al * power * fim, 0.0, 1.0);
}
