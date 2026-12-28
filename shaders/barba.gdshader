shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_back;
#include "res://shaders/anime.gdshaderinc"
#include "res://shaders/barba.gdshaderinc"
uniform vec3 pelo : source_color = vec3(0.1);
uniform float capuz = 0.0;
void vertex() { rp = CUSTOM0.xyz; ponta = UV.y; sorte = UV.x; mecha(VERTEX, NORMAL, CUSTOM0.xyz, UV2, UV); }
void fragment() {
	// raiz no escuro, ponta mais clara, e cada mecha um tom: é isso que separa uma da outra
	vec3 c = mix(pelo * vec3(0.50, 0.45, 0.55), pelo, smoothstep(0.05, 0.75, ponta)) * (0.84 + 0.34 * sorte);
	c = mix(c, min(pelo * 1.35 + 0.06, vec3(1.0)), 0.45 * smoothstep(0.55, 1.0, ponta) * step(0.55, sorte));
	if (capuz > 0.5) c *= vec3(0.52, 0.50, 0.60);
	vec3 em; acaba(c, NORMAL, VIEW, em);
	ALBEDO = c; EMISSION = em; ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? 0.92 : 0.50), DIFFUSE_LIGHT); }
