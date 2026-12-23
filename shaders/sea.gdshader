shader_type spatial;
render_mode unshaded, cull_disabled;
// o mar é um espelho mexido: reflete o céu de agora, as nuvens e o caminho de luz do sol
uniform vec3 color : source_color = vec3(0.1, 0.45, 0.7);
uniform vec3 sky : source_color = vec3(0.7, 0.85, 1.0);       // horizonte
uniform vec3 zenith : source_color = vec3(0.2, 0.45, 0.85);
uniform vec4 cover : source_color = vec4(1.0);                 // tinta das nuvens
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float dusk = 0.0;
uniform float turn = 0.0;      // giro das nuvens
uniform vec2 offset;
uniform float calm = 0.0;
uniform float fancy = 0.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying vec3 wv;
void vertex() { wv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = wv.xz + offset;
	vec3 v = CAMERA_POSITION_WORLD - wv;
	float dist = length(v);
	v /= dist;
	if (!FRONT_FACING) {
		// visto de baixo: teto claro e mole
		float k = texture(grain, w * 0.03 + TIME * 0.02).r;
		ALBEDO = mix(color * 0.9, sky, 0.35 + 0.5 * step(0.52, k));
		ALPHA = 0.75;
	} else {
		float far = clamp(dist / 900.0, 0.0, 1.0);
		vec2 t = vec2(texture(grain, w * 0.022 + vec2(TIME * 0.016, 0.0)).r, texture(grain, w * 0.022 + vec2(0.37, TIME * 0.014)).r) - 0.5;
		vec2 t2 = vec2(texture(grain, w * 0.11 + vec2(TIME * 0.05, 0.2)).r, texture(grain, w * 0.11 + vec2(0.71, TIME * 0.045)).r) - 0.5;
		vec3 n = normalize(vec3(t.x * 0.30 + t2.x * 0.34 * (1.0 - far), 1.0, t.y * 0.30 + t2.y * 0.34 * (1.0 - far)));
		vec3 r = reflect(-v, n);
		r.y = abs(r.y);
		// o céu daquele lado
		vec3 s = mix(sky, zenith, pow(clamp(r.y, 0.0, 1.0), 0.45));
		vec2 cu = vec2(atan(r.x, -r.z) / 6.28318 + 0.5 + turn, acos(clamp(r.y, -1.0, 1.0)) / 3.14159);
		vec4 cl = textureLod(clouds, cu, 1.5 + far * 1.5);
		s = mix(s, cl.rgb * cover.rgb, cl.a * cover.a * 0.85);
		// quanto mais raso o olhar, mais espelho
		float f = 0.10 + 0.86 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.6);
		vec3 deep = color * mix(0.62, 0.95, texture(grain, w * 0.004).r);
		vec3 c = mix(deep, s, f);
		// sol: brilho em volta e a trilha de faíscas
		float a = max(dot(r, sun_dir), 0.0);
		vec2 sd = normalize(sun_dir.xz + 0.0001);
		float line = max(dot(normalize(-v.xz), sd), 0.0);
		float glit = smoothstep(0.50, 0.62, texture(grain, vec2(dot(w, vec2(sd.y, -sd.x)) * 0.020, dot(w, sd) * 0.055) + vec2(TIME * 0.01, TIME * 0.05)).r);
		c += sun_color * (pow(a, 260.0) * 1.6 + pow(a, 26.0) * 0.30);
		c = mix(c, vec3(1.0, 0.74, 0.40), dusk * 0.30 * f);
		c += vec3(1.0, 0.66, 0.28) * dusk * (pow(line, 90.0) * (0.35 + 1.3 * glit) + pow(line, 14.0) * 0.28 * (0.5 + glit));
		// crista branca de perto
		float a1 = texture(grain, w * 0.013 + TIME * 0.008).r;
		float b1 = texture(grain, w * 0.017 - TIME * 0.006).r;
		c = mix(c, vec3(1.0), (1.0 - step(0.018, abs(a1 - b1))) * (1.0 - far) * 0.55);
		ALBEDO = c;
		ALPHA = mix(0.80, 1.0, f);
	}
}
