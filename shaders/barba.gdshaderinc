// BARBA EM MECHAS: cada mecha nasce num ponto do rosto e anda com ele quando a boca mexe
uniform float barba_s = 1.0;
uniform vec3 vento_b = vec3(0.0);
varying float ponta;
varying float sorte;
void mecha(inout vec3 v, inout vec3 n, vec3 raiz, vec2 q, vec2 u) {
	vec3 anda = vec3(0.0), nn = n;
	if (q.x > -0.5) expressa(anda, nn, int(q.x + 0.5));
	v += anda + molda(raiz) + vento_b * u.y * u.y;
}
