shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform float strands = 0.0;
uniform float sway = 0.0;
#include "res://shaders/capuz.gdshaderinc"
void vertex() {
	VERTEX = capuz_vento(VERTEX, NORMAL, UV2.x);
	float k = UV.x * UV.x * sway;
	VERTEX.x += sin(TIME * 3.2 - UV.x * 4.0) * k;
	VERTEX.y += cos(TIME * 2.5 - UV.x * 5.0) * k * 0.4;
}
void fragment() {
	vec3 c = color;
	// faixa de brilho do cabelo
	if (strands > 0.5) c = mix(c, min(c * 1.5 + 0.12, vec3(1.0)), step(0.3, UV.x) * step(UV.x, 0.5) * step(0.12, UV.y) * step(UV.y, 0.4));
	ALBEDO = mix(c, glow.rgb, glow.a);
	EMISSION = glow.rgb * glow.a * 0.7;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
