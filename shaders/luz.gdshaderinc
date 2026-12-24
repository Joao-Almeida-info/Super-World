// luz do mundo: sol direto com sombra macia, céu enchendo por cima e chão devolvendo por baixo
uniform vec3 sky_light : source_color = vec3(0.45, 0.58, 0.80);
uniform vec3 floor_light : source_color = vec3(0.24, 0.25, 0.17);
vec3 ambient(float up) { return mix(floor_light, sky_light, up * 0.5 + 0.5); }
// cor de mato de verdade: menos verde-limão, mais oliva
vec3 relva(vec3 c) {
	float g = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(vec3(g), c, 0.56);
	return c * vec3(1.10, 0.84, 0.54);
}
// relevo por pixel a partir de uma altura
vec3 bump(vec3 n, vec3 vtx, float h, float k) {
	vec3 px = dFdx(vtx);
	vec3 py = dFdy(vtx);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	return normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * k);
}
