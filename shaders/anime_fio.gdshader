shader_type spatial;
// cílio, linha do olho e sobrancelha
render_mode specular_disabled, ambient_light_disabled, cull_disabled, depth_draw_never, blend_mix;
#include "res://shaders/anime.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 cor : source_color = vec3(0.1, 0.05, 0.05);
uniform float por_cima = 0.0;      // sobrancelha aparece por cima da franja, como em desenho
uniform float grossura = 0.0;
uniform vec3 sobe = vec3(0.0);     // sobrancelha: engrossa, altura, inclinação
uniform float meio_y = 1.690;      // altura do meio da sobrancelha neste rosto: engrossar parte daí
void vertex() { rp = CUSTOM0.xyz; expressa(VERTEX, NORMAL, VERTEX_ID); VERTEX += molda(rp) + NORMAL * 0.0006; VERTEX.y += (rp.y - meio_y) * sobe.x * step(0.5, por_cima) + sobe.y * step(0.5, por_cima) + sobe.z * (abs(rp.x) - 0.034) * step(0.5, por_cima);
	// a sobrancelha aparece por cima da franja: a profundidade dela vem uns dedos para a frente
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	if (por_cima > 0.5) { vec4 q = PROJECTION_MATRIX * vec4(v.xy, min(v.z + 0.055, -0.03), 1.0); POSITION.z = q.z / q.w * POSITION.w; }
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec3 c = mix(cor, min(cor * 1.8 + 0.05, vec3(1.0)), smoothstep(0.35, 1.0, t.r) * 0.5);
	vec3 em; acaba(c, NORMAL, VIEW, em);
	ALBEDO = c; EMISSION = em; ROUGHNESS = 1.0;
	ALPHA = clamp(t.a * (1.0 + grossura), 0.0, 1.0);
}
void light() { toon_light(normalize(NORMAL + vec3(0.0, 0.0, 1.0)), LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
