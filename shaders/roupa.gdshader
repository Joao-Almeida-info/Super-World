shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/corte.gdshaderinc"
#include "res://shaders/roupa.gdshaderinc"
uniform vec4 glow : source_color = vec4(0.0);
uniform vec4 ki : source_color = vec4(0.0);
varying vec3 p;
varying float head;
void vertex() {
	p = vec3(UV, UV2.x);
	head = UV2.y;
	drape(VERTEX, NORMAL, p, head);
}
void fragment() {
	if (bare(p, head)) discard;
	int k = int(cut + 0.5);
	float ax = abs(p.x);
	vec3 c;
	if (part > 0.5) {
		c = cut_color(vec3(p.x, max(p.y, 0.43), p.z), head);
		vec3 leg; vec4 top;
		cloth_cfg(k, leg, top);
		if (k == 5) c = detail;
		if (p.y < leg.y + 0.022) c = (k == 5 || k == 6) ? accent * 0.85 : c * 0.7;
	} else if (p.y > 1.2 && ax > 0.2) {
		vec3 leg; vec4 top;
		cloth_cfg(k, leg, top);
		c = suit;
		if (k == 1 || k == 2) { c = cut_color(p, head); if (c == skin) discard; if (ax > 0.224) c = accent; }
		else if (ax > top.y - 0.016) c = accent;
		else if (k == 6 && ax > top.y - 0.05) c = detail;
		else if (k == 4 && abs(p.y - 1.462) < 0.006) c = accent;
		else if (k == 7 && abs(ax - 0.44) < 0.03) c = detail;
	} else {
		c = cut_color(vec3(p.x, max(p.y, k == 6 ? 1.135 : 1.06), p.z), head);
		if (c == skin) discard;
		if ((k == 0 || k == 6) && abs(p.y - 1.0) < 0.034) c = abs(p.y - 1.0) > 0.026 ? accent : (k == 6 ? detail : detail * 0.85);
		vec3 leg; vec4 top;
		cloth_cfg(k, leg, top);
		if (p.y < top.w + 0.014) c = accent;
	}
	if (!FRONT_FACING) c *= vec3(0.55, 0.5, 0.62);
	// vincos desenhados
	float l = loose_at(p, k);
	c *= 1.0 - 0.2 * smoothstep(0.55, 0.85, -crease(p)) * smoothstep(0.012, 0.035, l);
	ALBEDO = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	EMISSION = glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
