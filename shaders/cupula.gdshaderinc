// dobra a esfera num quadrado (octaedro): todas as direções cabem numa imagem só
vec2 dobra(vec3 d) {
	d /= abs(d.x) + abs(d.y) + abs(d.z);
	vec2 u = d.y >= 0.0 ? d.xz : (1.0 - abs(d.zx)) * vec2(d.x >= 0.0 ? 1.0 : -1.0, d.z >= 0.0 ? 1.0 : -1.0);
	return u * 0.49 + 0.5;
}
vec3 dobra_volta(vec2 u) {
	u = (u - 0.5) / 0.49;
	vec3 d = vec3(u.x, 1.0 - abs(u.x) - abs(u.y), u.y);
	float t = max(-d.y, 0.0);
	d.x += d.x >= 0.0 ? -t : t;
	d.z += d.z >= 0.0 ? -t : t;
	return normalize(d);
}
