// dobra a mecha em volta da raiz: vento, inércia e gravidade no espaço da cabeça
uniform vec3 flow = vec3(0.0);
uniform vec3 flow2 = vec3(0.0);
uniform float gust = 0.0; // fase acumulada, sem trancos
uniform float air = 0.0;
uniform float surge = 0.0; // ki correndo no cabelo: 0 parado, 1 aura, 2 transformado
const vec3 HC = vec3(0.0, 1.73, -0.006);
const vec3 HR = vec3(0.103, 0.112, 0.119);
vec3 turn_by(vec3 v, vec3 ax, float a) {
	float c = cos(a);
	return v * c + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - c);
}
uniform float empurra = 1.0;   // tira a mecha de dentro do crânio antigo
uniform float coat = 0.0;   // tem capa: o cabelo cai por fora dela
void over_coat(inout vec3 v) { v.z -= coat * 0.085 * smoothstep(1.62, 1.46, v.y) * smoothstep(0.03, -0.06, v.z); }
void bend(inout vec3 vert, inout vec3 nor, vec4 root, float t, float rnd) {
	if (root.w <= 0.001 || t <= 0.0) return;
	vec3 f = mix(flow, flow2, rnd * 0.45); // vizinhas andam quase juntas
	float tw = (TIME * 1.2 + gust * 1.3) + root.x * 9.0 + root.z * 7.0 + rnd * 0.9;
	f += vec3(sin(tw - t * 3.0), cos(tw * 0.8 - t * 2.5) * 0.6, sin(tw * 1.27 - t * 3.0)) * (0.02 + 0.055 * min(air, 4.2));
	vec3 r = vert - root.xyz;
	float l = length(r);
	if (l < 0.0005) return;
	vec3 ax = cross(r / l, f);
	float s = length(ax);
	if (s < 0.0005) return;
	float ang = min(s * 0.95, 1.15) * root.w * pow(t, 0.85);
	vert = root.xyz + turn_by(r, ax / s, ang);
	nor = turn_by(nor, ax / s, ang);
	if (surge > 0.01) {
		// labareda: a onda sobe da raiz para a ponta, cada mecha no seu tempo, com um tranco de vez em quando
		float w = TIME * (9.0 + 3.5 * surge) + rnd * 31.0 + root.x * 23.0 - t * 4.5;
		float kick = pow(max(sin(TIME * 2.7 + rnd * 9.0), 0.0), 6.0);
		vec3 d = normalize(vert - root.xyz + vec3(0.0001));
		vec3 sidev = normalize(cross(d, vec3(0.13, 0.31, 0.94)));
		float amp = t * t * surge * l;
		vert += sidev * sin(w) * amp * 0.050 + cross(d, sidev) * cos(w * 0.83) * amp * 0.040;
		vert += (d * 0.6 + vec3(0.0, 0.4, 0.0)) * amp * (0.045 * sin(w * 0.61) + 0.10 * kick);
	}
	vec3 q = (vert - HC) / HR;
	float ql = length(q);
	if (ql < 1.0 && empurra > 0.5) vert = HC + q / ql * HR;
}

// franja que caía em cima do olho para na altura da sobrancelha: o olho tem que aparecer, ainda mais de cabeça baixa
float franja(vec3 r) {
	float k = smoothstep(0.035, 0.055, r.z) * smoothstep(0.066, 0.052, abs(r.x)) * mix(0.45, 1.0, smoothstep(0.004, 0.014, abs(r.x)));
	return max(1.676 - r.y, 0.0) * 0.66 * k * smoothstep(1.55, 1.60, r.y);
}
