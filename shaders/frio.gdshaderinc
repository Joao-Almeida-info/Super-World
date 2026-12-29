// REGIÃO DE NEVE: onde ela está na cena (xy), até onde vai (z). A mesma conta de world.neve()
uniform vec4 frio = vec4(0.0, 0.0, -1.0, 0.0);
float gelo(vec2 q) {
	if (frio.z < 0.0) return 0.0;
	vec2 d = q - frio.xy;
	float l = length(d);
	if (l > frio.z + 700.0) return 0.0;
	float a = atan(d.y, d.x);
	return 1.0 - smoothstep(frio.z - 260.0, frio.z + 160.0, l + 260.0 * sin(a * 3.0 + 1.0) + 140.0 * sin(a * 7.0));
}
