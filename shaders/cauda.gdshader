shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/cauda.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 spike : source_color = vec3(1.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform vec4 ki : source_color = vec4(0.0);
varying float sp;
void vertex() { sp = COLOR.r; tube(VERTEX, NORMAL, UV.x, 0.0); }
void fragment() {
	vec3 c = sp > 0.5 ? spike : color * (0.96 + 0.04 * step(0.5, fract(UV.x * 9.0)));
	ALBEDO = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	EMISSION = glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
