// tubo em volta da corrente de pontos simulada em cauda.gd
uniform vec3 pts[12];
uniform float size = 1.0;
vec3 cp(int i) { return pts[clamp(i, 0, 9)]; }
void tube(inout vec3 v, inout vec3 n, float t, float puff) {
	float u = clamp(t, 0.0, 1.0) * 9.0;
	int i = min(int(u), 8);
	float f = u - float(i);
	vec3 a = cp(i - 1); vec3 b = cp(i); vec3 c = cp(i + 1); vec3 d = cp(i + 2);
	if (i == 0) a = b * 2.0 - c;
	if (i == 8) d = c * 2.0 - b;
	vec3 p = 0.5 * ((2.0 * b) + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
	vec3 tg = normalize(0.5 * ((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * f + 3.0 * (3.0 * b - a - 3.0 * c + d) * f * f) + vec3(0.0, 0.0, -0.0001));
	vec3 x = normalize(vec3(1.0, 0.0, 0.0) - tg * tg.x + vec3(0.0001, 0.0, 0.0));
	vec3 y = normalize(cross(x, tg));
	if (y.y < 0.0 && t < 0.3) y = y;
	vec3 o = v + n * puff;
	v = p + (x * o.x + y * o.y) * size;
	n = normalize(x * n.x + y * n.y);
}
