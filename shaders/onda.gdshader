shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// RAIO. soft 0: o miolo, branco e cheio, com a cor rasgada na beira e energia correndo para a frente.
// soft 1: a capa, um véu de luz com fios em espiral que entortam e quebram
#include "luz_ki.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.3, 0.7, 1.0, 1.0);
uniform float speed = 3.0;
uniform float bands = 7.0;
uniform float soft = 0.0;
uniform float gain = 1.0;
void vertex() {
	float a = UV.x * 8.0, y = UV.y * bands;
	float n = kv(vec2(a, y * 1.1 + TIME * speed * 3.4), 8.0) - 0.5 + (kv(vec2(a * 2.0, y * 2.3 + TIME * speed * 6.0), 16.0) - 0.5) * 0.5;
	VERTEX += NORMAL * n * length(VERTEX.xz) * mix(0.30, 0.45, soft);
}
void fragment() {
	float cen = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float y = UV.y * bands;
	float n = kv(vec2(UV.x * 12.0, y * 0.55 + TIME * speed * 2.6), 12.0) * 0.6 + kv(vec2(UV.x * 24.0, y * 1.3 + TIME * speed * 4.4), 24.0) * 0.4;
	if (soft > 0.5) {
		float g = UV.x * 3.0 + y * 0.34 + TIME * speed * 0.9 + (n - 0.5) * 0.55;
		float fio = 1.0 - abs(fract(g) - 0.5) * 2.0;
		float e = smoothstep(0.74, 0.92, fio + (n - 0.5) * 0.35);
		float veu = pow(cen, 1.6) * 0.34 + 0.05;
		ALBEDO = (tint.rgb * veu + mix(tint.rgb, vec3(1.0), 0.55) * e * 0.85 * smoothstep(0.0, 0.35, cen)) * gain;
		ALPHA = e * 0.35 * gain;
	} else {
		float v = cen * 1.15 + (n - 0.5) * 0.75;
		float on = smoothstep(0.10, 0.24, v);
		vec3 c = rampa(v * 0.98, tint.rgb);
		c = mix(c, tint.rgb, smoothstep(0.70, 0.82, n) * 0.55);      // veias de cor correndo no branco
		ALBEDO = c * on * gain;
		ALPHA = on * gain;
	}
}
