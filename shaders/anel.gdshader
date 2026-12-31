shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_premul_alpha;
// onda de choque: a frente é um fio branco, atrás dela a cor se gasta em buracos. uv.x em volta, uv.y da frente (0) para trás (1)
#include "luz_ki.gdshaderinc"
uniform vec4 cor : source_color = vec4(1.0);
uniform float some = 0.0;
uniform float semente = 0.0;
void fragment() {
	float n = kv(vec2(UV.x * 18.0, UV.y * 2.2 + semente * 9.0 - some * 1.5), 18.0) * 0.65 + kv(vec2(UV.x * 44.0, UV.y * 5.0 + semente * 5.0), 44.0) * 0.35;
	float corpo = (1.0 - UV.y) * smoothstep(0.0, 0.06, UV.y);
	float v = corpo * 0.95 + n * 0.55 - 0.40 - some * 0.95;
	float on = smoothstep(0.0, 0.10, v);
	vec3 c = rampa(v * 1.1 + corpo * 0.25, cor.rgb);
	ALBEDO = c * on * (1.0 - some * 0.5);
	ALPHA = on * mix(0.75, 0.25, some);
}
