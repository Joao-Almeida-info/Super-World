shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
uniform vec3 skin : source_color = vec3(0.95, 0.72, 0.56);
uniform vec3 suit : source_color = vec3(0.1, 0.4, 0.45);
uniform vec3 detail : source_color = vec3(0.12, 0.13, 0.2);
uniform vec3 accent : source_color = vec3(0.95, 0.5, 0.15);
uniform float cut = 0.0;
uniform float bulk = 0.0;
uniform float pattern = 0.0; // 1 pedra, 2 metal, 3 escamas
uniform vec4 glow : source_color = vec4(0.0);
varying vec3 p;
varying float head;
#include "res://shaders/bulk.gdshaderinc"
void vertex() { p = vec3(UV, UV2.x); head = UV2.y; VERTEX += NORMAL * bulk * bulk_mask(p, head); }
void fragment() {
	float ax = abs(p.x);
	int k = int(cut + 0.5);
	bool front = p.z > -0.01;
	vec3 c = suit;
	if (p.y > 1.2 && ax > 0.2) {
		// braços
		c = skin;
		if (k == 0 || k == 3 || k == 6) { if (ax < 0.285) c = suit; if (ax > 0.268 && ax < 0.285) c = accent; }
		if (k == 4 || k == 7) { if (ax < 0.69) c = suit; }
		if (k == 4 && (abs(p.y - 1.462) < 0.006 || abs(ax - 0.46) < 0.006) && ax < 0.69) c = accent;
		if (k == 7 && abs(ax - 0.44) < 0.03) c = detail;
		if (k == 1 && ax < 0.232) c = suit;
		if (k != 5 && k != 4) {
			if (ax > 0.53 && ax < 0.69) c = detail;
			if ((ax > 0.53 && ax < 0.542) || (ax > 0.678 && ax < 0.69)) c = accent;
		} else if (k == 5 && ax > 0.6 && ax < 0.7) c = mod(ax * 90.0, 2.0) < 1.5 ? vec3(0.9, 0.87, 0.8) : vec3(0.7, 0.66, 0.6);
		if (k == 3 && ax > 0.55 && ax < 0.68) c = detail * 1.25;
	} else if (p.y > 1.055) {
		// tronco
		if (k == 0) {
			float band = p.y - 1.28 - p.x * 0.75;
			if (abs(band) < 0.055) c = detail;
			if (abs(abs(band) - 0.055) < 0.007) c = accent;
		} else if (k == 1) {
			if (front && ax < 0.045 + (p.y - 1.06) * 0.17) c = skin;
			else if (front && ax < 0.066 + (p.y - 1.06) * 0.17) c = accent;
			if (abs(p.y - 1.1) < 0.008 && c == suit) c = detail;
		} else if (k == 2) {
			if (p.y > 1.40 + ax * 0.45 || (ax > 0.155 && p.y > 1.36)) c = skin;
			else if (p.y > 1.385 + ax * 0.45) c = accent;
			if (ax > 0.15 && p.y < 1.36) c = detail;
		} else if (k == 3) {
			float seg = fract((p.y - 1.06) * 9.5);
			if (p.y < 1.27) c = seg < 0.12 ? detail * 0.6 : detail;
			else { c = suit; if (ax < 0.008 || abs(p.y - 1.275) < 0.008) c = detail * 0.7; if (length(vec2(ax - 0.0, (p.y - 1.37) * 1.2)) < 0.035 && front) c = accent; }
		} else if (k == 4) {
			if (abs(ax - 0.07 - max(0.0, 1.3 - p.y) * 0.35) < 0.006 || abs(p.y - 1.41) < 0.005) c = accent;
			if (ax > 0.15) c = detail;
			if (front && length(vec2(p.x, p.y - 1.33)) < 0.026) c = accent;
		} else if (k == 5) {
			c = skin;
			if (p.y < 1.12) c = detail;
			if (abs(p.x * 0.8 + (p.y - 1.3)) < 0.022) c = detail;
		} else if (k == 6) {
			float lap = p.x - (p.y - 1.2) * 0.42;
			if (front && p.y > 1.2 && ax < (p.y - 1.2) * 0.30) c = skin;
			if (front && abs(lap - 0.0) < 0.016) c = accent;
			if (!front && abs(p.y - 1.42) < 0.02) c = accent;
			if (p.y < 1.13) c = detail;
		} else {
			if (front && ax < 0.007) c = detail * 0.7;
			if (abs(p.y - 1.33) < 0.035 && ax > 0.045 && ax < 0.115 && front) c = detail;
			if (p.y > 1.43) c = accent;
		}
		if (p.y > 1.485 + ax * 0.25 || head > 0.5) c = skin;
	} else {
		// cintura, pernas e botas
		if (k == 1 || k == 5 || k == 6) c = k == 6 ? suit * 0.82 : detail;
		if (k == 3) { c = detail; if (p.y < 0.92 && p.y > 0.6 && front) c = suit; if (abs(p.y - 0.53) < 0.05 && front) c = accent; }
		if (k == 2) c = detail;
		if (k == 4) { if (abs(ax - 0.17) < 0.006) c = accent; }
		if ((k == 0 || k == 7) && ax > 0.185) c = detail;
		if (p.y > 0.985) { c = k == 6 || k == 1 ? accent * 0.85 : detail * 0.9; if (ax < 0.035 && front) c = accent; }
		float top = k == 5 ? 0.0 : (k == 6 ? 0.24 : (k == 2 ? 0.2 : 0.4));
		if (p.y < top) c = k == 2 ? vec3(0.93) : (k == 1 ? suit * 0.7 : detail * 0.85);
		if (abs(p.y - top) < 0.01 && top > 0.0) c = accent;
		if (k == 5 && p.y < 0.13) c = skin;
		if (k == 5 && p.y > 0.13 && p.y < 0.24) c = vec3(0.88, 0.85, 0.78);
		if (p.y < 0.022 && k != 5) c = detail * 0.45;
		if (k == 2 && p.y < 0.1) c = accent * 0.9;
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
