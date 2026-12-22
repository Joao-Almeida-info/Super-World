// dobra a mecha em volta da raiz: vento, inércia e gravidade no espaço da cabeça
uniform vec3 flow = vec3(0.0);
uniform vec3 flow2 = vec3(0.0);
uniform float gust = 0.0; // fase acumulada, sem trancos
uniform float air = 0.0;
const vec3 HC = vec3(0.0, 1.73, -0.006);
const vec3 HR = vec3(0.103, 0.112, 0.119);
vec3 turn_by(vec3 v, vec3 ax, float a) {
	float c = cos(a);
	return v * c + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - c);
}
void bend(inout vec3 vert, inout vec3 nor, vec4 root, float t, float rnd) {
	if (root.w <= 0.001 || t <= 0.0) return;
	vec3 f = mix(flow, flow2, rnd * 0.45); // vizinhas andam quase juntas
	float tw = (TIME * 1.2 + gust * 1.3) + root.x * 9.0 + root.z * 7.0 + rnd * 0.9;
	f += vec3(sin(tw - t * 3.0), cos(tw * 0.8 - t * 2.5) * 0.6, sin(tw * 1.27 - t * 3.0)) * (0.02 + 0.055 * min(air, 2.0));
	vec3 r = vert - root.xyz;
	float l = length(r);
	if (l < 0.0005) return;
	vec3 ax = cross(r / l, f);
	float s = length(ax);
	if (s < 0.0005) return;
	float ang = min(s * 0.95, 1.15) * root.w * pow(t, 0.85);
	vert = root.xyz + turn_by(r, ax / s, ang);
	nor = turn_by(nor, ax / s, ang);
	vec3 q = (vert - HC) / HR;
	float ql = length(q);
	if (ql < 1.0) vert = HC + q / ql * HR;
}
