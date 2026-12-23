shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// fundo de cena de anime: 0 = linhas saindo do centro, 1 = linhas de velocidade, 2 = degradê com pontos
uniform vec3 a : source_color = vec3(1.0, 0.6, 0.1);
uniform vec3 b : source_color = vec3(0.8, 0.1, 0.1);
uniform int mode = 0;
uniform float tempo = 0.0;
uniform float pulso = 0.0;
float h1(float n) { return fract(sin(n * 91.7) * 43758.5); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.35, 1.0);
	float f = floor(tempo * 14.0);
	vec3 c;
	if (mode == 0) {
		float an = atan(p.y, p.x) / 6.28318 + 0.5;
		float r = length(p);
		float q = an * 110.0; float id = floor(q);
		float on = step(0.52, h1(id + f * 3.0)) * step(0.25 + 0.45 * h1(id * 1.7 + f), r) * step(abs(fract(q) - 0.5), 0.5 * smoothstep(0.2, 1.1, r));
		c = mix(b, a, smoothstep(0.95, 0.05, r - pulso * 0.25));
		c = mix(c, vec3(1.0), on * 0.65);
	} else if (mode == 1) {
		vec2 q = vec2(p.x + p.y * 0.35, p.y - p.x * 0.12);
		float id = floor(q.y * 46.0);
		float s = fract(q.x * 0.35 + tempo * (2.2 + 2.0 * h1(id)) + h1(id * 3.1));
		float on = step(0.55, h1(id * 1.3)) * smoothstep(0.55, 0.95, s) * step(s, 0.97);
		c = mix(b, a, clamp(0.5 + q.y, 0.0, 1.0));
		c = mix(c, vec3(1.0), on * 0.7);
	} else {
		c = mix(b, a, clamp(UV.y * 1.1 + pulso * 0.2, 0.0, 1.0));
		vec2 g = fract((mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * p) * 30.0) - 0.5;
		c = mix(c, a * 1.25 + 0.05, step(length(g), 0.42 * clamp(0.9 - UV.y, 0.0, 1.0)) * 0.6);
	}
	ALBEDO = c + vec3(pulso * 0.18);
}
