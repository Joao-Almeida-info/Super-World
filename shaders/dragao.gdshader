shader_type spatial;
// dragão: cada pedaço do corpo passa exatamente por onde a cabeça passou. Escama em relevo, pele, juba e brilho.
render_mode ambient_light_disabled, cull_disabled;
uniform float at = 0.0;
uniform vec3 orbit = vec3(420.0, 60.0, 0.0);
uniform vec3 mist : source_color = vec3(0.8, 0.9, 1.0);
uniform vec3 sky_light : source_color = vec3(0.45, 0.55, 0.75);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float back;
varying float lay;
varying vec3 lp;
varying vec3 ln;
varying vec3 tan_v;
varying float cam;
varying float kd;
vec3 path(float u) {
	float a = u / orbit.x;
	float r = orbit.x * (1.0 + 0.22 * sin(a * 3.0 + orbit.z)) + 16.0 * sin(u * 0.045);
	return vec3(cos(a) * r, orbit.y * sin(a * 2.0 + orbit.z) + 13.0 * sin(u * 0.036 + 1.0), sin(a) * r);
}
void vertex() {
	back = UV2.x;
	kd = COLOR.a;
	lay = UV2.y;
	lp = VERTEX;
	ln = NORMAL;
	float u = at - back;
	vec3 p = path(u);
	vec3 f = normalize(path(u + 1.5) - path(u - 1.5));
	vec3 f2 = normalize(path(u + 14.0) - path(u + 11.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	float roll = clamp(dot(f2, side) * 1.6, -0.9, 0.9);
	vec3 up = normalize(cross(f, side));
	vec3 s2 = side * cos(roll) - up * sin(roll);
	vec3 u2 = up * cos(roll) + side * sin(roll);
	vec3 v = VERTEX;
	float w = lay > 1.8 ? 0.0 : lay * lay;
	v.x += (sin(TIME * 3.2 - back * 0.35 + v.y + v.z * 0.5) + 0.4 * sin(TIME * 7.1 + v.z * 1.7)) * w * 0.9;
	v.y += (cos(TIME * 2.6 - back * 0.30 + v.z * 0.6) + 0.3 * sin(TIME * 6.3 + v.x * 2.0)) * w * 0.6;
	VERTEX = p + s2 * v.x + u2 * v.y + f * v.z;
	NORMAL = normalize(s2 * NORMAL.x + u2 * NORMAL.y + f * NORMAL.z);
	tan_v = normalize((MODELVIEW_MATRIX * vec4(f, 0.0)).xyz);
	cam = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}
// altura da escama: cada fileira cobre a de trás
float scale_h(vec2 q, out float edge, out float id) {
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 c = floor(q);
	vec2 e = fract(q) - vec2(0.5, 0.0);
	float r = length(e * vec2(1.02, 0.92));
	id = fract(sin(dot(c, vec2(12.9, 78.2))) * 43758.5);
	edge = smoothstep(0.50, 0.60, r);
	return mix(0.35 + 0.65 * smoothstep(0.0, 0.56, r) - 0.25 * smoothstep(0.03, 0.0, abs(e.x)), 0.0, edge);
}
void fragment() {
	vec3 c = COLOR.rgb;
	c = pow(c, vec3(1.9));
	vec3 n = normalize(NORMAL) * (FRONT_FACING ? 1.0 : -1.0);
	float rough = 0.55;
	float spec = 0.35;
	float near = 1.0 - smoothstep(60.0, 260.0, cam);
	float near2 = 1.0 - smoothstep(14.0, 60.0, cam);
	float kind = COLOR.a;          // 1 corpo com escama, 0.6 pele da cabeça, 0.3 pelo, 0 liso
	if (kind > 0.8) {
		vec2 q = vec2(UV.x * 26.0, UV.y * 1.75);
		float e;
		float id;
		float h = scale_h(q, e, id);
		c *= mix(1.0, (0.62 + 0.50 * h) * (0.86 + 0.26 * id), 0.35 + 0.65 * near);
		c *= 0.84 + 0.30 * texture(grain, vec2(UV.x * 2.0, UV.y * 0.02)).r;
		float hx = dFdx(h);
		float hy = dFdy(h);
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec3 r1 = cross(py, n);
		vec3 r2 = cross(n, px);
		float det = dot(px, r1);
		vec3 g = sign(det) * (hx * r1 + hy * r2);
		n = normalize(abs(det) * n - g * 0.075 * near);
		rough = 0.36;
		spec = 0.75;
	} else if (kind > 0.45) {
		// pele grossa da cabeça e das patas: escaminha miúda
		vec2 q = vec2(atan(lp.x, lp.y + 0.3) * 6.0 + lp.x * 1.2, lp.z * 5.2 + lp.y * 1.4);
		float e;
		float id;
		float h = scale_h(q, e, id);
		float g1 = texture(grain, lp.xz * 0.35 + lp.y * 0.21).r;
		c *= (0.78 + 0.26 * h * near + 0.10 * (1.0 - near)) * (0.80 + 0.40 * g1);
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec3 r1 = cross(py, n);
		vec3 r2 = cross(n, px);
		float det = dot(px, r1);
		n = normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * 0.022 * near2);
		rough = 0.42;
		spec = 0.55;
	} else if (kind > 0.15) {
		// pelo: fios ao longo da mecha, raiz escura
		float st = texture(grain, vec2(UV.x * 1.4 + back * 0.013, UV.y * 0.10 + back * 0.07)).r;
		float st2 = texture(grain, vec2(UV.x * 3.6 + back * 0.03, UV.y * 0.05)).r;
		float tip = UV.y;
		float thin = abs(UV.x - 0.5) * 2.0;
		if (thin > 1.02 - tip * tip * 0.55 - (st2 - 0.42) * 0.9 * tip) { discard; }
		c *= mix(0.40, 1.08, smoothstep(0.0, 0.55, tip)) * (0.62 + 0.75 * smoothstep(0.34, 0.66, st * 0.6 + st2 * 0.4));
		rough = 0.5;
		spec = 0.45;
	}
	NORMAL = n;
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	float far = clamp(cam / 2800.0, 0.0, 1.0);
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// céu por cima, chão por baixo
	vec3 amb = mix(vec3(0.20, 0.23, 0.18), sky_light, wn.y * 0.5 + 0.5);
	ALBEDO = c * (1.0 - far * 0.6);
	EMISSION = c * amb * (kind > 0.15 && kind < 0.45 ? 1.25 : 0.95) * (1.0 - far * 0.5) + sky_light * rim * 0.20 * spec + mist * far * 0.48 + c * step(1.8, UV2.y) * 0.5;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float wrap = kd > 0.15 && kd < 0.45 ? 0.35 : 0.12;
	float k = clamp((d + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * k * 0.95;
	vec3 h = normalize(LIGHT + VIEW);
	if (kd > 0.15 && kd < 0.45) {
		float t = dot(normalize(tan_v), h);
		SPECULAR_LIGHT += LIGHT_COLOR * pow(max(1.0 - t * t, 0.0), 26.0) * 0.16 * k;
	} else {
		SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, h), 0.0), mix(110.0, 14.0, ROUGHNESS)) * SPECULAR_AMOUNT * k * 0.55;
	}
}
