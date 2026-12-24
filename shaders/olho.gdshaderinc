// recorte da pálpebra e da boca: o corpo e o rosto usam a mesma conta, e por trás ficam o globo, os dentes e a língua
uniform vec4 eye_a = vec4(0.0205, 0.0165, 0.0135, 0.16); // meia largura, altura de cima, de baixo, inclinação
uniform vec2 open = vec2(1.0);  // pálpebra direita e esquerda
uniform float squint = 0.0;
uniform float buraco = 0.0;      // 1 quando o rosto tem olho e boca de verdade
void lids(vec2 e, float op, out float top, out float bot) {
	float W = eye_a.x;
	float u = e.x / W;
	float sl = e.x * eye_a.w;
	float cu = clamp(u + 0.12, -1.2, 1.2);
	float arc_t = 1.0 - pow(min(abs(cu) / 1.1, 1.0), 2.4);
	float arc_b = 1.0 - pow(min(abs(u), 1.0), 3.0);
	top = eye_a.y * arc_t * op + sl;
	bot = -eye_a.z * arc_b * (1.0 - 0.75 * squint) * mix(0.55, 1.0, min(op, 1.0)) + sl * 0.7;
	top = max(top, bot + 0.0006);
}
