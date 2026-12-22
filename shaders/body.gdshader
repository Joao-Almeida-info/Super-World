shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform vec3 skin : source_color = vec3(0.95, 0.72, 0.56);
uniform vec3 suit : source_color = vec3(0.1, 0.4, 0.45);
uniform vec3 detail : source_color = vec3(0.12, 0.13, 0.2);
uniform vec3 accent : source_color = vec3(0.95, 0.5, 0.15);
uniform float bulk = 0.0;
uniform float pattern = 0.0; // 1 pedra, 2 metal, 3 escamas
uniform vec4 glow : source_color = vec4(0.0);
varying vec3 p;
varying float head;
#include "res://shaders/bulk.gdshaderinc"
void vertex() { p = vec3(UV, UV2.x); head = UV2.y; VERTEX += NORMAL * bulk * bulk_mask(p, head); }
void fragment() {
	float ax = abs(p.x);
	vec3 c = suit;
	if (p.y > 1.2 && ax > 0.2) {
		c = skin;
		if (ax < 0.285) c = suit;
		if (ax > 0.268 && ax < 0.285) c = accent;
		if (ax > 0.53 && ax < 0.69) c = detail;
		if ((ax > 0.53 && ax < 0.542) || (ax > 0.678 && ax < 0.69)) c = accent;
	} else {
		// peitoral com faixa diagonal assimetrica
		float band = p.y - 1.28 - p.x * 0.75;
		if (p.y > 1.06 && abs(band) < 0.055) c = detail;
		if (p.y > 1.06 && abs(abs(band) - 0.055) < 0.007) c = accent;
		if (p.y > 0.985 && p.y < 1.055) c = detail;
		if (p.y > 0.985 && p.y < 1.055 && ax < 0.035 && p.z > 0.0) c = accent;
		// listra lateral da calca
		if (p.y < 0.985 && ax > 0.185) c = detail;
		if (p.y < 0.40) c = detail;
		if (p.y > 0.385 && p.y < 0.405) c = accent;
		if (p.y < 0.022) c = accent * 0.7;
		if (p.y > 1.485 + ax * 0.25 || head > 0.5) c = skin;
	}
	if (c == skin && pattern > 0.5) {
		vec2 q = ax > 0.2 && p.y > 1.2 ? p.xz * vec2(1.0, 1.6) : p.xy;
		if (pattern < 1.5) {
			vec2 k = q * 13.0; k.x += floor(k.y) * 0.43;
			vec2 e = abs(fract(k) - 0.5);
			if (max(e.x, e.y) > 0.455) c *= 0.55;
		} else if (pattern < 2.5) {
			vec2 e = abs(fract(q * 7.0 + 0.2) - 0.5);
			if (max(e.x, e.y) > 0.485) c *= 0.4;
			if (length(e - 0.42) < 0.035) c = accent;
		} else if (head < 0.5) {
			vec2 k = q * 26.0; k.x += 0.5 * mod(floor(k.y), 2.0);
			if (length(fract(k) - vec2(0.5, 1.0)) > 0.86) c *= 0.72;
		}
	}
	ALBEDO = mix(c, glow.rgb, glow.a);
	EMISSION = glow.rgb * glow.a * 0.5;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, DIFFUSE_LIGHT); }
