shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://shaders/cauda.gdshaderinc"
void vertex() {
	tube(VERTEX, NORMAL, UV.x, 0.0);
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * 0.0034 * clamp(d * 0.22, 0.55, 2.5);
}
void fragment() { ALBEDO = vec3(0.05, 0.03, 0.07); }
