shader_type spatial;
// nuvem com volume: a imagem guarda a luz vinda da direita, da esquerda e de cima, calculada dentro do volume
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.66, 0.74, 0.90);
uniform vec3 back : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform float power = 1.0;
uniform float reach = 1500.0;
uniform sampler2D novelos : filter_linear_mipmap, repeat_disable;
uniform vec4 trail[12];       // por onde ele passou: a nuvem fica rasgada
varying vec3 ctr;
varying vec3 wp;
varying float seed;
varying float d;
varying float size;
varying vec3 rgt;
varying vec3 upv;
uniform int trail_n = 0;
varying float base_y;
varying float tipo;
varying float torn;
void vertex() {
	ctr = MODEL_MATRIX[3].xyz;
	seed = INSTANCE_CUSTOM.x;
	size = length(MODEL_MATRIX[0].xyz);
	base_y = INSTANCE_CUSTOM.y > 8.0 ? -99999.0 : ctr.y - INSTANCE_CUSTOM.y * size;
	tipo = INSTANCE_CUSTOM.z;
	float flat_k = INSTANCE_CUSTOM.w > 0.01 ? INSTANCE_CUSTOM.w : 1.0;
	vec3 to = CAMERA_POSITION_WORLD - ctr;
	float l = length(to);
	to /= max(l, 0.001);
	// sempre em pé, mesmo quando você voa de cabeça para baixo
	rgt = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(0.0001, 0.0, 0.0));
	upv = cross(to, rgt);
	if (tipo > 2.5) {
		// cirro: cartão deitado no céu, comprido no rumo do vento
		wp = ctr + vec3(0.83 * VERTEX.x - 0.55 * VERTEX.y * 0.32, 0.02 * VERTEX.x, 0.55 * VERTEX.x + 0.83 * VERTEX.y * 0.32) * size;
	} else {
		// achatada de lado, mas inteira quando vista de cima
		float side_k = mix(flat_k, 1.0, abs(to.y));
		wp = ctr + (rgt * VERTEX.x + upv * VERTEX.y * side_k) * size;
	}
	torn = 0.0;
	for (int i = 0; i < trail_n; i++) torn = max(torn, step(distance(trail[i].xyz, ctr), size * 1.2));
	d = l / size;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
}
void fragment() {
	float id = floor(seed * 3.999);
	float flip = step(0.5, fract(seed * 13.7));
	vec2 u = UV;
	u.x = mix(u.x, 1.0 - u.x, flip);
	vec4 t = texture(novelos, (clamp(u, 0.004, 0.996) + vec2(mod(id, 2.0), floor(id / 2.0))) * 0.5);
	float ri = mix(t.r, t.g, flip);
	float le = mix(t.g, t.r, flip);
	float sx = dot(sun_dir, rgt);
	float sy = dot(sun_dir, upv);
	float sz = dot(sun_dir, normalize(CAMERA_POSITION_WORLD - ctr));
	float avg = (t.r + t.g + t.b) * 0.333;
	float l = max(sx, 0.0) * sx * ri - max(-sx, 0.0) * sx * le + max(sy, 0.0) * sy * t.b + max(-sy, 0.0) * -sy * 0.2;
	l += sz * sz * (sz > 0.0 ? 0.30 + 0.80 * avg : 0.22 * avg);
	// contra a luz, a beirada fina acende
	float thin = 1.0 - smoothstep(0.15, 0.95, t.a);
	float glow = max(-sz, 0.0) * thin * 1.25;
	l = clamp(l * 1.25, 0.0, 1.0);
	vec3 c = shade * (0.80 + 0.32 * t.b) * (1.0 - l * 0.55) + lit * (l * 0.78 + glow);
	float cam = length(CAMERA_POSITION_WORLD - ctr);
	c = mix(c, back, smoothstep(reach * 0.25, reach, cam) * 0.62);
	float a = t.a;
	if (tipo > 2.5) {
		// fibras de gelo
		vec2 f = UV * vec2(2.0, 13.0) + seed * 17.0;
		f.y += sin(UV.x * 5.0 + seed * 30.0) * 1.3;
		float fb = 0.0, am = 0.5;
		for (int i = 0; i < 3; i++) {
			vec2 ip = floor(f), fp = fract(f); fp = fp * fp * (3.0 - 2.0 * fp);
			float h0 = fract(sin(dot(ip, vec2(127.1, 311.7))) * 43758.5), h1 = fract(sin(dot(ip + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5);
			float h2 = fract(sin(dot(ip + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5), h3 = fract(sin(dot(ip + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5);
			fb += am * mix(mix(h0, h1, fp.x), mix(h2, h3, fp.x), fp.y); f *= vec2(1.9, 2.1); am *= 0.5;
		}
		vec2 q = abs(UV * 2.0 - 1.0);
		a = smoothstep(0.38, 0.80, fb) * (1.0 - smoothstep(0.35, 1.0, q.x)) * (1.0 - smoothstep(0.2, 1.0, q.y)) * 0.62;
		c = mix(lit, back, 0.25);
	}
	// base reta e escura: o vapor só vira gota dali para cima
	if (base_y > -9999.0) {
		a *= smoothstep(base_y - 5.0, base_y + 9.0, wp.y + (t.b - 0.5) * 16.0);
		float low = 1.0 - smoothstep(0.0, tipo > 0.5 ? 210.0 : 60.0, wp.y - base_y);
		c = mix(c, shade * (tipo > 0.5 ? 0.42 : 0.70), low * (tipo > 0.5 ? 0.80 : 0.55));
	}
	// o rasgo
	if (cam < 420.0 && torn > 0.5) {
		vec3 ro = CAMERA_POSITION_WORLD;
		vec3 rd = normalize(wp - ro);
		for (int i = 0; i < trail_n; i++) {
			if (trail[i].w <= 0.0) { continue; }
			vec3 q = trail[i].xyz - ro;
			float along = dot(q, rd);
			float gap = length(q - rd * along);
			float same = 1.0 - smoothstep(size * 0.7, size * 1.1, distance(trail[i].xyz, ctr));
			float open = smoothstep(trail[i].w * 0.35, trail[i].w, gap + (t.b - 0.5) * trail[i].w * 0.7);
			a *= mix(1.0, open, same);
		}
	}
	ALBEDO = c;
	ALPHA = a * smoothstep(0.12, 0.75, d) * (1.0 - smoothstep(reach * 0.72, reach, cam)) * power;
}
