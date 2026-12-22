shader_type spatial;
render_mode unshaded;
uniform vec3 base : source_color = vec3(0.3, 0.6, 0.4);
uniform float seed = 0.0;
varying vec3 v;
void vertex() { v = NORMAL; }
float n3(vec3 p) { return sin(p.x * 3.1 + seed) * sin(p.y * 2.7 + seed * 1.7) + 0.5 * sin(p.x * 7.3 + p.z * 5.9) * sin(p.y * 6.1 - p.z * 4.3) + 0.25 * sin(p.z * 14.0 + p.x * 11.0) * sin(p.y * 13.0); }
void fragment() {
	float h = n3(v * 1.3);
	vec3 c = h > 0.12 ? base : base * vec3(0.35, 0.45, 0.75);
	if (h > 0.5) c = mix(base, vec3(1.0), 0.35);
	float l = dot(normalize((VIEW_MATRIX * vec4(0.6, 0.5, 0.6, 0.0)).xyz), NORMAL);
	c *= l > 0.15 ? 1.0 : (l > -0.1 ? 0.55 : 0.22);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	ALBEDO = c + vec3(0.4, 0.7, 1.0) * rim * 0.7;
}
