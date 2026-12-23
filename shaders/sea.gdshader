shader_type spatial;
render_mode unshaded, cull_disabled;
// Mar: ondas de Gerstner somadas, relevo fino por espectro, espelho por ângulo, luz sumindo com a fundura,
// trilha de brilho do sol, verde aceso na crista contra a luz e espuma só onde quebra.
uniform vec3 color : source_color = vec3(0.1, 0.45, 0.7);
uniform vec3 sky : source_color = vec3(0.7, 0.85, 1.0);
uniform vec3 zenith : source_color = vec3(0.2, 0.45, 0.85);
uniform vec4 cover : source_color = vec4(1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float dusk = 0.0;
uniform float night = 0.0;
uniform float turn = 0.0;
uniform vec2 offset;
uniform float calm = 0.0;
uniform float fancy = 0.0;
uniform float swell = 1.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform sampler2D ondas : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D espuma : filter_linear_mipmap, repeat_enable;
uniform sampler2D fundo : filter_linear, repeat_disable;     // altura do chão em volta
uniform vec3 fundo_at = vec3(0.0, 0.0, 1.0);                   // canto e tamanho do mapa
varying vec3 wv;
varying vec2 base;
varying float hgt;
const vec4 W0 = vec4(0.87, 0.49, 63.0, 0.44);   // direção, comprimento, altura
const vec4 W1 = vec4(0.42, 0.91, 38.0, 0.27);
const vec4 W2 = vec4(0.99, -0.12, 22.0, 0.16);
const vec4 W3 = vec4(-0.25, 0.97, 13.0, 0.085);
const vec4 W4 = vec4(0.70, -0.71, 7.7, 0.045);
void wave(vec4 w, vec2 p, float amp, inout vec3 d, inout vec3 n) {
	float k = 6.28318 / w.z;
	float f = k * dot(w.xy, p) - sqrt(9.8 * k) * TIME;
	float a = w.w * amp;
	float s = sin(f);
	float c = cos(f);
	d += vec3(w.x * a * 0.85 * c, a * s, w.y * a * 0.85 * c);
	n -= vec3(w.x * k * a * c, k * a * s * 0.85, w.y * k * a * c);
}
float ground_at(vec2 p) {
	vec2 u = (p - fundo_at.xy) / fundo_at.z;
	vec2 e = min(u, 1.0 - u);
	return mix(-14.0, texture(fundo, u).r * 20.0 - 15.0, smoothstep(0.0, 0.05, min(e.x, e.y)));
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float r = length(w.xz - CAMERA_POSITION_WORLD.xz);
	base = w.xz;
	vec2 p = w.xz + offset;
	vec3 d = vec3(0.0);
	vec3 n = vec3(0.0, 1.0, 0.0);
	float s = swell * smoothstep(0.0, -7.0, ground_at(w.xz));
	wave(W0, p, s * (1.0 - smoothstep(110.0, 420.0, r)), d, n);
	wave(W1, p, s * (1.0 - smoothstep(70.0, 260.0, r)), d, n);
	wave(W2, p, s * (1.0 - smoothstep(40.0, 150.0, r)), d, n);
	wave(W3, p, s * (1.0 - smoothstep(24.0, 90.0, r)), d, n);
	wave(W4, p, s * (1.0 - smoothstep(14.0, 50.0, r)), d, n);
	w += d;
	hgt = d.y;
	wv = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
vec3 heaven(vec3 r, float blur) {
	vec3 s = mix(sky, zenith, pow(clamp(r.y, 0.0, 1.0), 0.42));
	vec2 cu = vec2(atan(r.x, -r.z) / 6.28318 + 0.5 + turn, acos(clamp(r.y, -1.0, 1.0)) / 3.14159);
	vec4 cl = textureLod(clouds, cu, blur);
	return mix(s, cl.rgb * cover.rgb, cl.a * cover.a);
}
void fragment() {
	vec2 p = base + offset;
	vec3 v = CAMERA_POSITION_WORLD - wv;
	float dist = length(v);
	v /= dist;
	float far = 1.0 - exp(-dist * 0.0022);
	float floor_y = ground_at(base);
	float depth = max(wv.y - floor_y, 0.0);
	float s = swell * smoothstep(0.0, -7.0, floor_y);
	// ondas grandes
	vec3 dd = vec3(0.0);
	vec3 n = vec3(0.0, 1.0, 0.0);
	float lod = 1.0 - far * 0.75;
	wave(W0, p, s * lod, dd, n);
	wave(W1, p, s * lod, dd, n);
	wave(W2, p, s * lod, dd, n);
	wave(W3, p, s * lod * (1.0 - smoothstep(60.0, 260.0, dist)), dd, n);
	wave(W4, p, s * lod * (1.0 - smoothstep(40.0, 160.0, dist)), dd, n);
	// encrespado do vento em três tamanhos, cada um andando para um lado
	vec3 t1 = texture(ondas, p * 0.0125 + TIME * vec2(0.006, 0.0045)).rgb;
	vec3 t2 = texture(ondas, p.yx * 0.043 + TIME * vec2(-0.011, 0.014)).rgb;
	vec3 t3 = texture(ondas, p * 0.15 + TIME * vec2(0.030, -0.024)).rgb;
	vec2 rip = (t1.xy - 0.5) * 0.42 + (t2.xy - 0.5) * 0.46 * (1.0 - far * 0.55) + (t3.xy - 0.5) * 0.34 * exp(-dist * 0.018);
	n.xz += rip * mix(0.85, 0.42, far) * mix(0.45, 1.0, smoothstep(0.2, 4.0, depth));
	n = normalize(n);
	if (!FRONT_FACING) {
		// de baixo: janela de céu em cima da cabeça, espelho fundo em volta
		float win = smoothstep(0.60, 0.74, abs(dot(v, n)));
		ALBEDO = mix(color * 0.55, mix(sky, vec3(1.0), 0.25), win) + sun_color * pow(max(dot(-v, normalize(sun_dir + vec3(n.x, 0.0, n.z) * 0.8)), 0.0), 60.0);
		ALPHA = mix(0.90, 0.72, win);
	} else {
		float ndv = max(dot(n, v), 0.0);
		// bem de longe a água nunca é espelho perfeito: as ondas viradas para você mostram a cor dela
		float f = 0.02 + 0.98 * pow(1.0 - max(ndv, 0.075 * far), 5.0);
		f = clamp(f * (1.0 + 0.55 * dusk) + 0.16 * dusk, 0.0, 0.90);
		vec3 r = reflect(-v, n);
		r.y = abs(r.y) * 0.96 + 0.035;
		r = normalize(r);
		vec3 mir = heaven(r, 1.2 + 2.6 * far);
		// a luz vermelha morre primeiro, depois a verde: raso turquesa, fundo azul
		float way = depth / max(v.y, 0.22);
		vec3 day = mix(vec3(1.0), sun_color, 0.55 - 0.35 * dusk) * (1.0 - night * 0.80) * (1.0 - 0.28 * dusk);
		vec3 shallow = mix(color, vec3(0.10, 0.62, 0.60), 0.62) * 0.95;
		vec3 deep = color * vec3(0.20, 0.36, 0.46);
		vec3 body = mix(shallow, deep, 1.0 - exp(-way * 0.075)) * day;
		// sol atravessando a crista
		vec2 sh = normalize(sun_dir.xz + 0.0001);
		float thru = pow(max(dot(-v.xz, sh), 0.0), 3.0) * clamp(dd.y * 1.1 + 0.25, 0.0, 1.0) * (1.0 - far) * s;
		body += shallow * thru * 0.9 * day;
		body *= 0.82 + 0.35 * clamp(dot(n, sun_dir), 0.0, 1.0);
		vec3 c = mix(body, mir, f);
		// brilho do sol quebrado pelas ondas
		vec3 h = normalize(sun_dir + v);
		float spec = max(dot(n, h), 0.0);
		float tight = mix(1500.0, 260.0, far) * mix(1.0, 0.22, dusk);
		float g = pow(spec, tight) * mix(9.0, 3.6, far) + pow(spec, mix(90.0, 26.0, dusk)) * (0.16 + 0.34 * dusk);
		c += sun_color * mix(vec3(1.0), vec3(1.0, 0.72, 0.42), dusk) * g * (1.0 - night * 0.86) * smoothstep(-0.02, 0.05, sun_dir.y);
		// espuma: rebentação que vai e volta na praia e um pouco nas cristas
		float e1 = texture(espuma, p * 0.055 + TIME * 0.006).r;
		float e2 = texture(espuma, p * 0.021 - TIME * 0.004).r;
		float wash = sin(depth * 2.6 + TIME * 0.9 + t1.z * 5.0) * 0.5 + 0.5;
		float shore = (1.0 - smoothstep(0.05, 2.6, depth)) * (0.30 + 0.70 * wash) + (1.0 - smoothstep(0.0, 0.5, depth));
		float cap = smoothstep(0.42, 0.95, dd.y + (t1.z - 0.5) * 0.9) * 0.55 * (1.0 - far) * s;
		float foam = clamp(shore * 1.15, 0.0, 1.0) * smoothstep(0.10, 0.55, e1 + e2 * 0.6 + shore * 0.3) + cap * smoothstep(0.25, 0.75, e1 * e2 * 3.0);
		foam = clamp(foam, 0.0, 1.0) * (1.0 - far * 0.7);
		c = mix(c, vec3(0.94, 0.97, 1.0) * day * 0.96, foam * 0.92);
		ALBEDO = c;
		ALPHA = clamp(max(max(1.0 - exp(-way * 0.34), f), foam), 0.0, 1.0);
	}
}
