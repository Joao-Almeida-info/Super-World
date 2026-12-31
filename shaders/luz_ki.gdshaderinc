// ferramentas de tudo o que é ki: ruído que corre, erosão e a rampa de calor (branco no miolo, a cor no corpo, funda na ponta)
float kh(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float kn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(kh(i), kh(i + vec2(1.0, 0.0)), f.x), mix(kh(i + vec2(0.0, 1.0)), kh(i + vec2(1.0, 1.0)), f.x), f.y); }
// fecha a volta em x
float kv(vec2 p, float w) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, w), b = mod(i.x + 1.0, w);
	return mix(mix(kh(vec2(a, i.y)), kh(vec2(b, i.y)), f.x), mix(kh(vec2(a, i.y + 1.0)), kh(vec2(b, i.y + 1.0)), f.x), f.y); }
vec3 funda(vec3 c) { return c * c * vec3(0.75, 0.62, 0.80) + c * 0.10; }
vec3 rampa(float v, vec3 c) {
	vec3 r = mix(funda(c), c, smoothstep(0.10, 0.24, v));
	r = mix(r, mix(c, vec3(1.0), 0.45), smoothstep(0.40, 0.48, v));
	return mix(r, vec3(1.0, 1.0, 0.98), smoothstep(0.66, 0.74, v));
}
