shader_type spatial;
// pena de gelo: miolo azul, aresta branca, rachadura que cresce quando ele apanha ou quando esquenta
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_opaque;
uniform vec3 cor : source_color = vec3(0.45, 0.80, 0.98);
uniform float racha = 0.0;
uniform float luz = 1.0;
varying vec3 p;
varying float id;
void vertex() { p = VERTEX; id = float(INSTANCE_ID); }
float h(vec2 q) { return fract(sin(dot(q, vec2(12.98, 78.23))) * 43758.5); }
void fragment() {
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float fio = smoothstep(0.55, 0.98, abs(p.x) / max(0.115 * (1.0 - p.y * 0.85), 0.01));
	float veia = smoothstep(0.012, 0.0, abs(p.x)) * 0.35;
	vec2 g = vec2(p.x * 16.0 + p.y * 5.0, p.y * 7.0 - p.x * 9.0 + id);
	float ra = smoothstep(0.10, 0.02, abs(fract(g.x + 0.6 * h(floor(g))) - 0.5)) * step(1.0 - racha, h(floor(g) + 3.0));
	vec3 c = mix(cor * 0.72, vec3(1.0), clamp(fio * 0.7 + f * 0.55 + veia + ra, 0.0, 1.0));
	c = mix(c, vec3(1.0), smoothstep(0.35, 0.0, p.y) * 0.35);
	ALBEDO = c * luz;
	ALPHA = clamp(0.42 + fio * 0.45 + f * 0.35 + ra * 0.5, 0.0, 0.95);
}
