shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/mecha.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform vec4 ki : source_color = vec4(0.0);
uniform vec4 tip : source_color = vec4(0.0);  // cor das pontas
uniform float buzz = 0.0; // cabelo raspado
varying vec3 tint;
varying float scalp;
varying float loose;
void vertex() {
	tint = COLOR.rgb;
	scalp = COLOR.b;
	loose = step(0.05, CUSTOM0.w);
	bend(VERTEX, NORMAL, CUSTOM0, UV.x, COLOR.r);
	over_coat(VERTEX);
}
void fragment() {
	float t = UV.x;
	float tk = tip.a * loose * smoothstep(0.42, 0.62, UV.x + (tint.r - 0.5) * 0.16) * (1.0 - step(0.5, scalp));
	vec3 hue = mix(color, tip.rgb, tk);
	vec3 deep = hue * vec3(0.5, 0.45, 0.6);
	vec3 c = mix(deep, hue, smoothstep(0.0, 0.42, t));
	c *= 0.95 + 0.1 * tint.r;
	c = mix(c, min(hue * 1.18 + 0.05, vec3(1.0)), smoothstep(0.7, 1.0, t) * 0.6);
	// sulcos finos entre os fios
	float s = abs(fract(UV.y * 3.0 + tint.r * 2.0) - 0.5);
	c *= 1.0 - 0.09 * smoothstep(0.13, 0.04, s) * smoothstep(0.08, 0.3, t) * smoothstep(1.0, 0.75, t);
	// anel de brilho em zigue-zague, como cabelo de desenho
	float z = abs(fract(UV.y * 2.0 + tint.r) - 0.5) * 0.16;
	float ny = NORMAL.y + z - 0.04 * tint.r;
	float shine = smoothstep(0.50, 0.53, ny) * smoothstep(0.72, 0.69, ny) * step(0.12, t) * step(t, 0.8) * step(0.25, NORMAL.z);
	c = mix(c, min(hue * 1.35 + 0.2, vec3(1.0)), shine * 0.75);
	if (scalp > 0.5) c = mix(deep, hue, buzz * 0.55);
	ALBEDO = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	EMISSION = glow.rgb * glow.a * 0.7 + ki.rgb * ki.a * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
