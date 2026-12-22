shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/corte.gdshaderinc"
#include "res://shaders/roupa.gdshaderinc"
uniform vec3 ink : source_color = vec3(0.05, 0.03, 0.07);
varying vec3 p;
varying float head;
void vertex() {
	p = vec3(UV, UV2.x);
	head = UV2.y;
	drape(VERTEX, NORMAL, p, head);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * 0.0055 * clamp(d * 0.22, 0.55, 2.5);
}
void fragment() {
	if (bare(p, head)) discard;
	if (part < 0.5 && cut_color(vec3(p.x, max(p.y, int(cut + 0.5) == 6 ? 1.135 : 1.06), p.z), head) == skin && !(p.y > 1.2 && abs(p.x) > 0.2)) discard;
	ALBEDO = ink;
}
