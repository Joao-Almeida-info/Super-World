shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform vec4 glow : source_color = vec4(0.0);
void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = mix(c, glow.rgb, glow.a);
	EMISSION = glow.rgb * glow.a * 0.7;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
