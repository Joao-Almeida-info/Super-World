// a névoa muda em centenas de metros: um valor por vértice basta. O motor fazia exponencial e potência em cada ponto da tela
uniform vec3 nev_cor = vec3(0.7);
uniform vec4 nev = vec4(0.0003, 0.0, 0.0, 0.0);    // densidade, altura, densidade da altura
uniform vec3 nev_sol = vec3(0.0);
varying mediump vec4 nevoa;
vec4 nevoa_em(vec3 w, vec3 olho, vec3 sol) {
	float d = distance(w, olho);
	float fa = 1.0 - exp(min(0.0, -d * nev.x));
	if (abs(nev.z) >= 0.0001) fa = max(fa, 1.0 - exp(min(0.0, (w.y - nev.y) * nev.z)));
	return vec4(nev_cor + nev_sol * pow(max(dot((w - olho) / max(d, 0.01), sol), 0.0), 8.0), fa);
}
