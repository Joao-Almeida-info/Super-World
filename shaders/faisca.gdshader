shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// FAÍSCA: sai a toda, o ar freia, a gravidade puxa, e ela estica no caminho que fez. A instância diz para onde (Y) e com que força (tamanho de Y).
// dentro 1: em vez de sair, tudo é sugado para o centro (carga)
uniform vec3 cor : source_color = vec3(1.0, 0.6, 0.2);
uniform float tempo = 0.0;
uniform float vida = 0.4;
uniform float dentro = 0.0;
uniform float peso = 5.0;
varying float q;
vec3 onde(vec3 v, float t) { return v * (1.0 - exp(-t * 6.0)) / 6.0 + vec3(0.0, -peso, 0.0) * t * t * 0.5; }
void vertex() {
	float s = INSTANCE_CUSTOM.y, dur = vida * (0.55 + 0.6 * s);
	float t = tempo - INSTANCE_CUSTOM.x;
	vec3 o = MODEL_MATRIX[3].xyz, v = MODEL_MATRIX[1].xyz;
	vec3 a, b;
	if (dentro > 0.5) {
		q = fract(t / dur + s * 5.0);
		float r = pow(1.0 - q, 1.6), r2 = pow(clamp(1.0 - q + 0.16, 0.0, 1.0), 1.6);
		vec3 g = cross(normalize(v), vec3(0.3, 0.9, 0.2)) * length(v) * 0.5;
		a = o + v * r + g * r * q; b = o + v * r2 + g * r2 * max(q - 0.16, 0.0);
	} else {
		q = clamp(t / dur, 0.0, 1.0);
		a = o + onde(v, max(t, 0.0)); b = o + onde(v, max(t - 0.055, 0.0));
	}
	vec3 va = (VIEW_MATRIX * vec4(a, 1.0)).xyz, vb = (VIEW_MATRIX * vec4(b, 1.0)).xyz;
	vec3 l = cross(vb - va, va);
	l = length(l) > 0.00001 ? normalize(l) : vec3(1.0, 0.0, 0.0);
	float w = length(MODEL_MATRIX[0].xyz) * (dentro > 0.5 ? sin(3.1416 * q) : 1.0 - q) * step(0.0, t) * (1.0 - VERTEX.y);
	VERTEX = mix(va, vb, VERTEX.y) + l * VERTEX.x * w;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	ALBEDO = mix(vec3(1.0), cor, clamp(smoothstep(0.1, 0.7, x) + q * 0.8 + UV.y * 0.4, 0.0, 1.0)) * (1.0 - x * x) * 1.2;
}
