shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/anime.gdshaderinc"
#include "res://shaders/barba.gdshaderinc"
uniform vec3 pelo : source_color = vec3(0.1);
void vertex() {
	rp = CUSTOM0.xyz; ponta = UV.y; sorte = UV.x; mecha(VERTEX, NORMAL, CUSTOM0.xyz, UV2, UV);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * 0.0007 * clamp(d * 0.35, 0.40, 2.2);
}
void fragment() { ALBEDO = pelo * 0.22; }
