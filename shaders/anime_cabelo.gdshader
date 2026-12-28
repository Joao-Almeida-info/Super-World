shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/anime.gdshaderinc"
#include "res://shaders/mecha.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 color : source_color = vec3(0.2);
uniform vec4 tip : source_color = vec4(0.0);
uniform vec4 mecha_cor : source_color = vec4(0.0);   // mechas de outra cor
uniform float capuz = 0.0;
uniform float couro = 0.0;
void vertex() {
	rp = CUSTOM0.xyz;
	float s = UV2.x;
	vec4 root = vec4(rp.x * 0.72, min(1.70, rp.y + 0.35), rp.z * 0.72 - 0.006, 1.0);
	VERTEX.y += franja(rp);
	bend(VERTEX, NORMAL, root, s, fract(rp.x * 37.0) * 0.4);
	VERTEX.z -= coat * 0.07 * smoothstep(1.56, 1.42, rp.y) * smoothstep(0.03, -0.06, rp.z);
}
void fragment() {
	vec4 t = texture(tex, UV);
	if (couro > 0.5 && t.a < 0.4) discard;
	float l = t.r / 0.72;
	vec3 hue = color;
	float ma = mecha_cor.a * step(0.72, fract(sin(floor(atan(rp.x, rp.z + 0.02) * 5.5) * 12.9) * 43.7));
	hue = mix(hue, mecha_cor.rgb, ma);
	hue = mix(hue, tip.rgb, tip.a * smoothstep(1.66, 1.50, rp.y));
	vec3 deep = hue * vec3(0.42, 0.36, 0.55);
	vec3 c = mix(deep, hue, smoothstep(0.30, 1.0, l));
	c = mix(c, min(hue * 1.25 + 0.08, vec3(1.0)), smoothstep(1.0, 1.35, l) * 0.8);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	// anel de brilho que acompanha a cabeça
	float ny = normalize(rp - vec3(0.0, 1.70, -0.03)).y + (l - 0.9) * 0.10;
	float anel = smoothstep(0.52, 0.58, ny) * smoothstep(0.74, 0.67, ny) * step(0.15, n.z);
	c = mix(c, min(hue * 1.45 + 0.20, vec3(1.0)), anel * 0.65 * step(couro, 0.5));
	vec3 em; if (capuz > 0.5) c *= vec3(0.52, 0.50, 0.60); acaba(c, n, VIEW, em);
	ALBEDO = c; EMISSION = em; ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? 0.92 : 0.50), DIFFUSE_LIGHT); }
