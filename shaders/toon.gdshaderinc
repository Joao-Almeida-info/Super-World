// Luz dos personagens: ainda é desenho, mas a sombra agora vira aos poucos, com o calor da pele na passagem
const vec3 SHADE = vec3(0.52, 0.49, 0.60);
void toon_light(vec3 n, vec3 l, vec3 v, float att, vec3 lc, inout vec3 diff) {
	float d = dot(n, l);
	float a = smoothstep(0.25, 0.75, att);
	float lit = smoothstep(-0.08, 0.42, d) * a;
	// miolo da sombra, mais fundo longe da luz
	vec3 sh = SHADE * (0.46 + 0.12 * clamp(n.y, -1.0, 1.0) + 0.06 * d);
	vec3 c = mix(sh, vec3(0.92 + 0.10 * d), lit);
	c += vec3(0.16, 0.035, 0.0) * smoothstep(0.0, 0.5, lit) * smoothstep(1.0, 0.5, lit);
	diff += lc * c / PI * 1.52;
	float rim = 1.0 - max(dot(n, v), 0.0);
	diff += lc * smoothstep(0.62, 0.95, rim) * (0.07 + 0.15 * lit);
}
