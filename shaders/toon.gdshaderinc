// Luz de desenho: dois tons, com sombra colorida e brilho na borda
const vec3 SHADE = vec3(0.56, 0.5, 0.72);
void toon_light(vec3 n, vec3 l, vec3 v, float att, vec3 lc, inout vec3 diff) {
	float d = dot(n, l);
	float lit = smoothstep(0.02, 0.07, d) * smoothstep(0.25, 0.45, att);
	diff += lc * mix(SHADE * 0.52, vec3(0.98), lit) / PI * 1.72;
	float rim = 1.0 - max(dot(n, v), 0.0);
	diff += lc * step(0.74, rim) * lit * 0.22;
}
