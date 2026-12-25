// sombra da nuvem que está mesmo lá em cima: do chão, segue a direção do sol até a altura dela e pergunta se tem vapor
uniform highp sampler2D n_tempo : filter_linear, repeat_enable;
uniform highp sampler3D n_ruido : filter_linear, repeat_enable;
uniform vec2 n_off;         // canto do mapa, já com o vento
uniform vec3 n_sol = vec3(0.3, 0.6, 0.4);
uniform vec4 n_clima = vec4(0.0);
uniform float n_base = 340.0;
uniform float n_idade = 0.0;
uniform float n_liga = 0.0;
// 1 sol cheio, perto de 0 debaixo de tempestade
float nublado(vec3 w) {
	if (n_liga < 0.01) return 1.0;
	vec2 q = w.xz + n_sol.xz / n_sol.y * max(n_base + 40.0 - w.y, 0.0) + n_off;
	vec4 t = textureLod(n_tempo, q / 5200.0, 0.0) + n_clima;
	float vida = fract(n_idade / 300.0 + textureLod(n_ruido, vec3(q.x / 5200.0, 0.37, q.y / 5200.0), 0.0).r * 1.6);
	float lump = textureLod(n_ruido, vec3(q.x, 40.0 - n_idade * 1.6, q.y) / 235.0, 0.0).r - 0.5;
	float r = t.r * 1.62 * smoothstep(0.0, 0.30, vida) * (1.0 - 0.70 * smoothstep(0.70, 1.0, vida)) - 0.16;
	float e = max(r - 0.17 + lump * 0.62, (t.b - 0.46) * 1.7 + lump * 0.95);
	float chuva = (t.g - 0.36) * 2.2 + lump * 0.75;
	return 1.0 - n_liga * max(0.48 * smoothstep(0.0, 0.30, e), 0.68 * smoothstep(0.0, 0.35, chuva));
}
