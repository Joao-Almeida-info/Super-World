shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/corte.gdshaderinc"
#include "res://shaders/roupa.gdshaderinc"
uniform vec4 glow : source_color = vec4(0.0);
uniform vec4 ki : source_color = vec4(0.0);
varying vec3 p;
varying float edge;
varying float fold;
varying float kind;
void vertex() {
	p = vec3(UV2, (COLOR.g - 0.5) * 0.5);
	edge = UV.x;
	fold = COLOR.r;
	kind = COLOR.b * 8.0;
	drape(VERTEX, NORMAL, p, UV.y, edge, COLOR.a);
}
void fragment() {
	int k = int(cut + 0.5);
	int g = int(kind + 0.5);
	float ax = abs(p.x);
	vec3 c = suit;
	if (g == 0) {
		c = k == 5 ? detail : cut_color(vec3(min(ax, 0.19), clamp(p.y, 0.43, 0.97), p.z), 0.0);
		if (edge < 0.02) c = (k == 5 || k == 6) ? accent * 0.85 : c * 0.7;
	} else if (g == 1) {
		vec3 q = vec3(sign(p.x) * min(ax, 0.199), clamp(p.y, k == 6 ? 1.135 : 1.06, 1.42), p.z);
		c = cut_color(q, 0.0);
		if (c == skin || (k == 1 && c == accent)) c = suit;
		if (k == 6 && p.z > -0.01 && p.y > 1.18 && edge < 0.036) c = detail;
		if (edge < 0.013) c = accent;
	} else if (g == 4) {
		if (k == 7 && abs(ax - 0.44) < 0.03) c = detail;
		if (k == 4 && abs(p.y - 1.452) < 0.006) c = accent;
		if (k == 6 && edge < 0.055) c = detail;
		if (edge < 0.016) c = accent;
	} else if (g == 2) {
		c = (k == 1 ? suit * 0.7 : detail * 0.85);
		if (edge < 0.014) c = accent;
	} else {
		c = k == 6 || k == 1 || k == 5 ? accent * 0.9 : (k == 0 ? detail : detail * 0.8);
		if (k == 0 && edge < 0.012) c = accent;
	}
	if (!FRONT_FACING) c *= vec3(0.5, 0.45, 0.58);
	// vale das dobras, como traço de sombra
	c *= 1.0 - 0.24 * smoothstep(0.22, 0.12, fold) * step(kind, 6.0);
	// trama do pano e desbotado de uso
	float px = max(fwidth(p.x), fwidth(p.y));
	float wv = sin(p.x * 1500.0 + p.z * 900.0) * sin(p.y * 1500.0);
	c *= 1.0 + 0.10 * wv * (1.0 - smoothstep(0.00025, 0.0007, px));
	c *= 0.94 + 0.10 * sin(p.y * 17.0 + sin(p.x * 23.0) * 1.3) * sin(p.x * 19.0 + p.z * 11.0);
	c *= 0.86 + 0.14 * smoothstep(0.05, 0.55, fold);
	ALBEDO = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	EMISSION = glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
