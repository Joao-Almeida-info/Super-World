shader_type spatial;
// dragão: cada pedaço do corpo passa exatamente por onde a cabeça passou. Escama em relevo, pele, juba e brilho.
render_mode ambient_light_disabled, cull_disabled;
uniform float at = 0.0;
uniform vec3 orbit = vec3(420.0, 60.0, 0.0);
uniform vec3 mist : source_color = vec3(0.8, 0.9, 1.0);
uniform vec3 sky_light : source_color = vec3(0.45, 0.55, 0.75);
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float pisca = 0.0;                 // 0 aberto, 1 fechado
uniform float orelha = 0.0;                // 0 em pé, 1 deitada para trás
uniform float boca = 0.25;                 // 0 fechada, 1 rugido
uniform vec3 olha = vec3(0.0, 0.0, 30.0);  // o que ele está olhando, no espaço da cabeça
const vec3 OLHO = vec3(1.36, 1.42, 2.40);
const vec3 FRENTE = vec3(0.70, 0.10, 0.70);
const float RAIO = 0.40;
varying flat vec4 parte;
varying vec3 globo;                        // direção dentro do olho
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
	ln = NORMAL;
	int cod = int(CUSTOM0.r + 0.5);
	parte = vec4(float(cod & 1), (cod & 4) > 0 ? 1.0 : ((cod & 2) > 0 ? 0.5 : 0.0), (cod & 8) > 0 ? 1.0 : 0.0, (cod & 16) > 0 ? 1.0 : 0.0);
	globo = vec3(0.0);
	vec3 V0 = VERTEX, N0 = NORMAL;
	if (parte.r > 0.5) {
		// a mandíbula gira na junta, atrás da bochecha
		float g = mix(-0.17, 0.30, boca) * smoothstep(-0.6, 0.9, V0.z + 0.6);
		vec2 j = vec2(-0.35, 0.55), d = V0.yz - j;
		V0.yz = j + vec2(d.x * cos(g) - d.y * sin(g), d.x * sin(g) + d.y * cos(g));
		N0.yz = vec2(N0.y * cos(g) - N0.z * sin(g), N0.y * sin(g) + N0.z * cos(g));
	}
	if ((cod & 32) > 0) {
		// gira na raiz, levando a ponta para trás e para baixo
		float sg = parte.a > 0.5 ? 1.0 : -1.0;
		vec3 raiz = vec3(sg * 1.38, 1.22, 0.10), e = normalize(cross(vec3(sg * 0.76, 0.36, -0.54), vec3(0.0, -0.35, -1.0)));
		float g = orelha * 0.62, cs = cos(g), sn = sin(g);
		vec3 d = V0 - raiz;
		V0 = raiz + d * cs + cross(e, d) * sn + e * dot(e, d) * (1.0 - cs);
		N0 = N0 * cs + cross(e, N0) * sn + e * dot(e, N0) * (1.0 - cs);
	}
	if (parte.g > 0.2 || parte.b > 0.5) {
		float sg = parte.a > 0.5 ? 1.0 : -1.0;
		vec3 c = OLHO * vec3(sg, 1.0, 1.0), n = normalize(FRENTE * vec3(sg, 1.0, 1.0));
		vec3 h = normalize(cross(vec3(0.0, 1.0, 0.0), n)), up = cross(n, h);
		if (parte.g > 0.2) {
			float dentro = (UV.x - 0.5) * 2.0 * sg;            // -1 canto de fora, +1 canto do focinho
			float az = (UV.x - 0.5) * 2.75;
			float el;
			if (parte.g > 0.8) {
				// a de cima cai para o lado do focinho: é o que dá a cara fechada
				float aberta = 0.40 - 0.30 * dentro - 0.10 * dentro * dentro;
				el = mix(1.45, mix(aberta, -0.20, pisca), UV.y);
			} else {
				el = mix(-1.35, mix(-0.40 - 0.08 * dentro, -0.18, pisca), UV.y);
			}
			vec3 dir = cos(el) * (cos(az) * n + sin(az) * h) + sin(el) * up;
			V0 = c + dir * RAIO * (1.07 + 0.05 * UV.y * (1.0 - UV.y) + 0.03 * step(0.9, UV.y));
			N0 = dir;
		} else {
			vec3 d = normalize(V0 - c);
			vec3 g = normalize(olha - c);
			float k = acos(clamp(dot(g, n), -1.0, 1.0));
			g = normalize(mix(n, g, min(1.0, 0.55 / max(k, 0.001))));      // o olho não vira além da órbita
			vec3 gh = normalize(cross(vec3(0.0, 1.0, 0.0), g));
			globo = vec3(dot(d, gh), dot(d, cross(g, gh)), dot(d, g));
			N0 = d;
		}
	}
	lp = V0;
	float u = at - back;
	vec3 p = path(u);
	vec3 f = normalize(path(u + 1.5) - path(u - 1.5));
	vec3 f2 = normalize(path(u + 14.0) - path(u + 11.0));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	float roll = clamp(dot(f2, side) * 1.6, -0.9, 0.9);
	vec3 up = normalize(cross(f, side));
	vec3 s2 = side * cos(roll) - up * sin(roll);
	vec3 u2 = up * cos(roll) + side * sin(roll);
	vec3 v = V0;
	float w = lay > 1.8 ? 0.0 : lay * lay;
	v.x += (sin(TIME * 3.2 - back * 0.35 + v.y + v.z * 0.5) + 0.4 * sin(TIME * 7.1 + v.z * 1.7)) * w * 0.9;
	v.y += (cos(TIME * 2.6 - back * 0.30 + v.z * 0.6) + 0.3 * sin(TIME * 6.3 + v.x * 2.0)) * w * 0.6;
	VERTEX = p + s2 * v.x + u2 * v.y + f * v.z;
	NORMAL = normalize(s2 * N0.x + u2 * N0.y + f * N0.z);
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
	if (COLOR.a > 0.45 && COLOR.a < 0.8) c = mix(c, pow(COLOR.rgb, vec3(1.45)), 0.55);      // a pele da cara não pode sumir no preto
	vec3 n = normalize(NORMAL);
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
	} else if (parte.b > 0.5) {
		// íris de brasa com fenda em pé, borda escura e o branco amarelado
		vec2 q = globo.xy;
		float r = length(q), ang = atan(q.y, q.x);
		float raio_i = texture(grain, vec2(ang * 0.48, r * 0.5)).r;
		vec3 iris = mix(vec3(1.0, 0.72, 0.10), vec3(0.80, 0.16, 0.02), smoothstep(0.16, 0.74, r + (raio_i - 0.5) * 0.35));
		vec3 c2 = mix(iris, vec3(0.62, 0.36, 0.13) * (0.75 + 0.3 * raio_i), smoothstep(0.74, 0.80, r));
		c2 *= 1.0 - 0.85 * smoothstep(0.62, 0.74, r) * smoothstep(0.84, 0.74, r);
		c2 *= smoothstep(0.0, 0.05, length(q * vec2(1.0, 0.20)) - 0.095);
		c = globo.z > 0.0 ? c2 : vec3(0.45, 0.25, 0.09);
		c *= 0.55 + 0.45 * smoothstep(0.42, 0.0, globo.y);                   // sombra da pálpebra
		rough = 0.12; spec = 1.0;
	} else if (kind > 0.45) {
		// pele grossa da cabeça e das patas: escaminha miúda
		float gr = mix(3.4, 6.0, smoothstep(1.5, 5.0, lp.z));       // escama graúda na nuca, miúda no focinho
		vec2 q = vec2(atan(lp.x, lp.y + 0.3) * gr + lp.x * 0.8, lp.z * gr * 0.85 + lp.y * 1.2);
		float e;
		float id;
		float h = scale_h(q, e, id) * step(0.55, kind) + 0.6 * step(kind, 0.55);      // dentro da orelha é liso
		float g1 = texture(grain, lp.xz * 0.35 + lp.y * 0.21).r;
		c *= (0.78 + 0.26 * h * near + 0.10 * (1.0 - near)) * (0.80 + 0.40 * g1);
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec3 r1 = cross(py, n);
		vec3 r2 = cross(n, px);
		float det = dot(px, r1);
		n = normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * 0.011 * near2);
		rough = 0.88;
		spec = 0.08;
	} else if (kind > 0.15) {
		if (!FRONT_FACING) n = -n;      // mecha vista pelo avesso: a placa vira a luz sozinha e um lado do pelo saía escuro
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
	EMISSION = c * amb * (kind > 0.15 && kind < 0.45 ? 1.25 : 0.95) * (1.0 - far * 0.5) + sky_light * rim * 0.20 * spec * (1.0 - parte.b) + mist * far * 0.48 + c * step(1.8, UV2.y) * 0.5 + (parte.b > 0.5 ? c * 0.55 : vec3(0.0));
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
		SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, h), 0.0), mix(110.0, 14.0, ROUGHNESS)) * SPECULAR_AMOUNT * k * 0.55 * mix(1.0, 0.10, smoothstep(0.45, 0.85, ROUGHNESS));
	}
}
