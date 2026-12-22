// caimento do pano por cima do corpo: folga, dobras, peso, vento e inércia
uniform float part = 0.0;           // 0 cima, 1 baixo
uniform vec3 pull = vec3(0.0, -1.0, 0.0); // para onde o pano é puxado, no espaço do modelo
uniform float wind = 0.0;
uniform float bulk = 0.0;
#include "res://shaders/bulk.gdshaderinc"
// por corte: folga da calça, barra da calça, folga do tronco, fim da manga, folga da manga, barra de cima
void cloth_cfg(int k, out vec3 leg, out vec4 top) {
	leg = vec3(0.022, 0.37, 0.0);
	top = vec4(0.016, 0.31, 0.030, 0.90);
	if (k == 1) { leg = vec3(0.044, 0.37, 0.0); top = vec4(0.030, 0.0, 0.0, 0.86); }
	if (k == 2) { leg = vec3(0.036, 0.19, 0.0); top = vec4(0.026, 0.0, 0.0, 0.90); }
	if (k == 3) { leg = vec3(0.020, 0.37, 0.0); top = vec4(0.012, 0.30, 0.018, 0.97); }
	if (k == 4) { leg = vec3(0.012, 0.38, 0.0); top = vec4(0.009, 0.66, 0.010, 0.97); }
	if (k == 5) { leg = vec3(0.055, 0.17, 0.0); top = vec4(0.0, 0.0, 0.0, 9.0); }
	if (k == 6) { leg = vec3(0.048, 0.21, 0.0); top = vec4(0.026, 0.56, 0.075, 0.95); }
	if (k == 7) { leg = vec3(0.034, 0.37, 0.0); top = vec4(0.028, 0.65, 0.032, 0.97); }
}
float loose_at(vec3 q, int k) {
	vec3 leg; vec4 top;
	cloth_cfg(k, leg, top);
	float ax = abs(q.x);
	if (part > 0.5) {
		float l = leg.x * smoothstep(1.0, 0.86, q.y) * mix(1.0, 1.35, smoothstep(0.62, 0.42, q.y));
		l *= mix(0.3, 1.0, smoothstep(leg.y, leg.y + 0.07, q.y));             // franze na barra
		return l * mix(mix(0.3, 0.75, smoothstep(0.75, 0.5, q.y)), 1.0, smoothstep(0.07, 0.13, ax)); // menos por dentro da coxa
	}
	if (q.y > 1.2 && ax > 0.2) {
		float u = clamp((ax - 0.2) / max(top.y - 0.2, 0.05), 0.0, 1.0);
		float l = mix(top.x * smoothstep(1.46, 1.28, q.y), top.z, smoothstep(0.0, 0.7, u)); // sem degrau no ombro
		if (k == 7 || k == 4) l *= mix(0.35, 1.0, smoothstep(1.0, 0.86, u));  // punho
		return l;
	}
	float l = top.x * smoothstep(1.46, 1.28, q.y);
	if (k == 0 || k == 6 || k == 1) l = mix(l, 0.006, smoothstep(0.065, 0.015, abs(q.y - 1.0)) * (k == 1 ? 0.0 : 1.0)); // cinto aperta
	return l + 0.03 * smoothstep(0.98, 0.88, q.y);
}
float crease(vec3 q) {
	float a = atan(q.x - sign(q.x) * (part > 0.5 ? 0.114 : 0.0), q.z + 0.04);
	if (part < 0.5 && abs(q.x) > 0.2) return sin(abs(q.x) * 62.0 + q.y * 40.0 + sin(q.z * 40.0)) * 0.7;
	return sin(q.y * 48.0 + a * 1.7 + sin(q.y * 17.0 + a * 3.0) * 1.6);
}
void drape(inout vec3 vert, inout vec3 nor, vec3 q, float head) {
	int k = int(cut + 0.5);
	vert += nor * bulk * bulk_mask(q, head);
	float l = loose_at(q, k);
	float along = dot(nor, pull);
	float w = min(wind, 2.0);
	vert += nor * (part > 0.5 ? 0.004 : 0.008) + nor * l * mix(0.55, 0.12, smoothstep(0.0, 1.2, -along));
	vert += pull * l * 0.75 * smoothstep(-0.35, 1.0, along);
	// ondas que correm pelo pano com o vento
	float ph = q.y * 34.0 + q.x * 21.0 + q.z * 26.0;
	float wave = sin(ph + TIME * (3.0 + 15.0 * w)) + 0.6 * sin(ph * 1.9 + TIME * (4.0 + 23.0 * w));
	vert += nor * wave * l * (0.03 + 0.17 * w) * smoothstep(-0.6, 0.6, along);
	float cr = crease(q);
	vert += nor * cr * l * 0.13;
	nor = normalize(nor + vec3(0.0, 1.0, 0.0) * cr * min(l * 9.0, 0.42) + vec3(0.0, wave * 0.1 * w, 0.0));
}
bool bare(vec3 q, float head) {
	int k = int(cut + 0.5);
	vec3 leg; vec4 top;
	cloth_cfg(k, leg, top);
	float ax = abs(q.x);
	if (part > 0.5) return q.y < leg.y || q.y > 1.05;
	if (q.y < top.w) return true;
	if (q.y > 1.2 && ax > (top.y > 0.0 ? top.y : 0.236)) return true;
	return false;
}
