shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Pó de pedra do tamanho de um bairro: nasce na beira do corte, incha devagar e desce a encosta.
uniform float quando = -1.0;
uniform vec3 vai = vec3(1.0, 0.0, 0.0);
varying float vida;
varying float sem;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0)), f.x), f.y); }
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float t = quando - s.x;
	vida = clamp(t / 5.5, 0.0, 1.0) * step(0.0, t);
	sem = s.y * 40.0;
	float tam = s.z * (0.30 + 1.1 * (1.0 - exp(-max(t, 0.0) * 1.1))) * step(0.0, t);
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vai * 26.0 * (1.0 - exp(-max(t, 0.0) * 0.8)) + vec3(0.0, 9.0 * max(t, 0.0) - 2.2 * t * t, 0.0);
	vec3 dir = normalize(CAMERA_POSITION_WORLD - o);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), dir));
	vec3 y = cross(dir, x);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + (x * VERTEX.x + y * VERTEX.y) * tam, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float f = n(p * 2.3 + sem) * 0.6 + n(p * 5.1 - sem + vida * 1.4) * 0.4;
	float a = smoothstep(1.0, 0.25, r + (f - 0.5) * 0.85) * smoothstep(0.0, 0.05, vida) * (1.0 - smoothstep(0.35, 1.0, vida));
	float luz = smoothstep(-0.7, 0.6, -p.y + (f - 0.5) * 1.3);
	ALBEDO = mix(vec3(0.42, 0.40, 0.43), vec3(0.86, 0.83, 0.80), luz);
	ALPHA = a * 0.85;
}
