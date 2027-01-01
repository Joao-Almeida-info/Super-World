shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
// A TEMPESTADE: escurece o que está longe, para o golpe ser a única luz. Quem está perto (`perto` metros) fica como é.
uniform sampler2D tela : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
uniform float perto = 15.0;
uniform float sombra = 0.0;            // céu de tempestade antes do golpe: escurece o que está longe
float longe(vec2 q, float z, mat4 inv) {
	vec4 v = inv * vec4(q * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}
void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }
void fragment() {
	vec2 q = SCREEN_UV;
	vec3 c = textureLod(tela, q, 0.0).rgb;
	if (sombra > 0.0) {
		float z = longe(q, textureLod(fundo, q, 0.0).r, INV_PROJECTION_MATRIX);
		float l = dot(c, vec3(0.3, 0.6, 0.1));
		vec3 e = mix(vec3(l), c, 0.55) * mix(vec3(0.80, 0.84, 0.92), z > 9000.0 ? vec3(0.27, 0.31, 0.41) : vec3(0.50, 0.55, 0.66), smoothstep(12.0, 400.0, z));
		c = mix(c, e, sombra * smoothstep(perto * 0.4, perto, z));
	}
	ALBEDO = c;
	ALPHA = 1.0;
}
