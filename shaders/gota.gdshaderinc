// Onde e quando cada pétala toca a água. Quem desenha a pétala e quem desenha a água fazem esta mesma conta:
// por isso o anel nasce exatamente embaixo dela.
const float CELA_P = 2.2;
const float NO_AR = 0.40;       // parte do ciclo em que ela ainda está caindo
vec4 gota(vec2 id, float agora) {
	float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 4375.85);
	float per = 11.0 + 6.0 * h;
	float x = agora / per + h * 7.0;
	float volta = mod(floor(x), 64.0);
	vec2 r = fract(sin(vec2(dot(id + volta, vec2(27.17, 61.7)), dot(id - volta, vec2(39.3, 11.13)))) * 4375.85) - 0.5;
	return vec4((id + 0.5 + r * 0.5) * CELA_P, fract(x), per);      // lugar da queda, fase do ciclo, duração
}
