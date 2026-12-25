shader_type spatial;
// neblina no pé das serras: bola achatada de vapor, medida pela espessura que o olhar atravessa
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform highp sampler3D ruido : filter_linear, repeat_enable;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.8, 0.85, 0.95);
uniform vec3 back : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform float power = 1.0;
uniform int passos = 3;
varying vec3 wp;
varying vec3 ctr;
varying float size;
varying float seed;
void vertex() {
	ctr = MODEL_MATRIX[3].xyz;
	size = length(MODEL_MATRIX[0].xyz);
	seed = INSTANCE_CUSTOM.x;
	vec3 to = normalize(CAMERA_POSITION_WORLD - ctr);
	vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(0.0001, 0.0, 0.0));
	wp = ctr + (r * VERTEX.x + cross(to, r) * VERTEX.y) * size / sqrt(max(1.0 - pow(size / distance(CAMERA_POSITION_WORLD, ctr), 2.0), 0.25));
	// o cartão vai para a frente da bola de vapor: atravessando a pedra ele fazia um corte reto
	float cd = distance(CAMERA_POSITION_WORLD, ctr);
	wp = CAMERA_POSITION_WORLD + (wp - CAMERA_POSITION_WORLD) * clamp(1.0 - 0.80 * size / cd, 0.15, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
	const vec3 K = vec3(1.0, 2.6, 1.0);
	vec3 o = (CAMERA_POSITION_WORLD - ctr) * K / size;
	vec3 d = normalize(wp - CAMERA_POSITION_WORLD) * K;
	float l = length(d); d /= l;
	float b = dot(o, d);
	float q = b * b - dot(o, o) + 0.92;
	if (q <= 0.0) discard;
	q = sqrt(q);
	float t0 = max(-b - q, 0.0), t1 = -b + q;
	if (t1 <= t0) discard;
	float a = 0.0;
	for (int i = 0; i < passos; i++) {
		vec3 p = o + d * mix(t0, t1, (float(i) + 0.5) / float(passos));
		float n = texture(ruido, p * vec3(0.42, 0.20, 0.42) + vec3(seed * 7.0 + TIME * 0.006, seed, 0.0)).r;
		a += smoothstep(0.0, 0.8, 1.0 - dot(p, p) + (n - 0.62) * 1.1);
	}
	a = (1.0 - exp(-a / float(passos) * (t1 - t0) * 1.3)) * smoothstep(0.0, 0.88, q * q);      // a beira some antes de acabar
	float cam = distance(CAMERA_POSITION_WORLD, ctr);
	float s = max(dot(normalize(wp - CAMERA_POSITION_WORLD), sun_dir), 0.0);
	ALBEDO = mix(shade * 0.75 + lit * (0.30 + 0.35 * pow(s, 5.0)), back, smoothstep(300.0, 2200.0, cam) * 0.7);
	ALPHA = a * power * smoothstep(0.3, 1.1, cam / size) * (1.0 - smoothstep(1800.0, 2600.0, cam));
}
