shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/anime.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec2 labio = vec2(1.590, 0.055);      // altura e profundidade da beira do lábio neste rosto
void vertex() {
	rp = CUSTOM0.xyz; expressa(VERTEX, NORMAL, VERTEX_ID); VERTEX += molda(rp);
	// em rosto fino, com a boca aberta, o fundo dela e a gengiva furavam a bochecha e o queixo: o que fica atrás do lábio recolhe
	float fundo = smoothstep(0.004, 0.018, labio.y - rp.z), longe = smoothstep(0.003, 0.010, abs(rp.y - labio.x));
	VERTEX.x *= 1.0 - 0.34 * fundo;
	VERTEX.z -= 0.0075 * longe + 0.004 * fundo;
	// a gengiva de baixo sobe um pouco mais no rosto feminino, que tem o queixo curto
	float baixo = smoothstep(0.002, 0.011, labio.x - rp.y) * smoothstep(0.057, 0.060, labio.y);
	VERTEX.y += 0.0052 * baixo; VERTEX.z -= 0.0045 * baixo; VERTEX.x *= 1.0 - 0.16 * baixo;
}
void fragment() { vec3 c = texture(tex, UV).rgb; vec3 em; acaba(c, NORMAL, VIEW, em); ALBEDO = c; EMISSION = em + c * 0.12; ROUGHNESS = 1.0; }
void light() { toon_light(normalize(NORMAL + vec3(0.0, 0.0, 1.0)), LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
