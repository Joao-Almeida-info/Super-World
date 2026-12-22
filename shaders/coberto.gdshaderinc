// quanto o corpo está escondido pela roupa: ali ele encolhe, para nunca furar o pano.
// Os decotes e barras repetem os números de tools/costura.py
float covered(vec3 q, float hd, int k) {
	if (hd > 0.5 || k < 0) return 0.0;
	float ax = abs(q.x);
	float hem = k == 2 ? 0.19 : (k == 5 ? 0.17 : (k == 6 ? 0.20 : 0.36));
	if (q.y < 1.0) return smoothstep(hem + 0.02, hem + 0.07, q.y);
	if (k == 5) return smoothstep(1.06, 1.03, q.y);
	float slv = k == 0 ? 0.335 : (k == 3 ? 0.31 : (k == 4 ? 0.665 : (k == 6 ? 0.50 : (k == 7 ? 0.655 : 0.205))));
	if (q.y > 1.2 && ax > 0.17) return smoothstep(slv, slv - 0.045, ax);
	bool front = q.z > -0.05;
	if (k == 1 && front) return smoothstep(0.075, 0.10, ax);
	vec3 n = vec3(0.078, 1.455, 2.2);
	if (k == 2) n = vec3(0.118, 1.385, 2.6);
	if (k == 3) n = vec3(0.072, 1.475, 2.2);
	if (k == 4) n = vec3(0.070, 1.485, 2.2);
	if (k == 6) n = vec3(0.092, 1.205, 0.85);
	if (k == 7) n = vec3(0.074, 1.465, 2.0);
	if (!front) n.y = k == 2 ? 1.45 : 1.51;
	float yn = mix(n.y, 1.56, pow(min(ax / n.x, 1.0), n.z));
	return smoothstep(yn - 0.01, yn - 0.045, q.y) * smoothstep(0.0, 0.02, 1.52 - q.y + ax * 0.3);
}
const float SHRINK = 0.022;
