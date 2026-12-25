shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/anime.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
void vertex() { rp = CUSTOM0.xyz; expressa(VERTEX, NORMAL, VERTEX_ID); VERTEX += molda(rp); }
void fragment() { vec3 c = texture(tex, UV).rgb; vec3 em; acaba(c, NORMAL, VIEW, em); ALBEDO = c; EMISSION = em + c * 0.12; ROUGHNESS = 1.0; }
void light() { toon_light(normalize(NORMAL + vec3(0.0, 0.0, 1.0)), LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
