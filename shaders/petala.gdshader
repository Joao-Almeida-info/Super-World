shader_type spatial;
// a pétala solta, cai rodando, encosta na água, boia um pouco e some
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/gota.gdshaderinc"
uniform float dia = 1.0;
varying float tom;
void vertex() {
	vec2 id = floor(COLOR.rg * 16.0 - 8.0 + 0.5);
	vec4 g = gota(id, TIME);
	float q = min(g.z / NO_AR, 1.0);                 // 0 no galho, 1 na água
	float boia = max(g.z - NO_AR, 0.0) * g.w;        // segundos na água
	float y = (1.0 - q) * (4.2 + 1.6 * fract(g.w * 3.7));
	// balança como folha: vai e volta, e cada volta é menor perto da água
	float s = g.z * g.w * 2.1 + id.x * 1.7;
	vec2 lado = vec2(sin(s), cos(s * 0.83 + id.y)) * 0.55 * smoothstep(0.0, 0.35, 1.0 - q);
	vec3 v = VERTEX * 1.35;
	float a = mix(sin(s) * 1.0, 0.0, smoothstep(0.86, 1.0, q)), b = s * (1.0 - smoothstep(0.90, 1.0, q)) + id.x + boia * 0.10;
	v = vec3(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a), v.z);
	v = vec3(v.x * cos(b) + v.z * sin(b), v.y, -v.x * sin(b) + v.z * cos(b));
	v *= smoothstep(0.0, 0.04, g.z) * (1.0 - smoothstep(0.90, 1.0, g.z));
	vec2 base = (id + 0.5) * CELA_P;
	VERTEX = v + vec3(g.x - base.x + lado.x + boia * 0.025, y + 0.015, g.y - base.y + lado.y);
	tom = 0.88 + 0.24 * fract(g.w * 9.1) - 0.10 * sin(a);
}
void fragment() { ALBEDO = vec3(0.96, 0.52, 0.64) * tom * dia; }
