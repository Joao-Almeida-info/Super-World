shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/corte.gdshaderinc"
uniform vec4 ki : source_color = vec4(0.0); // luz da aura na borda do corpo
uniform float bulk = 0.0;
uniform float pattern = 0.0; // 1 pedra, 2 metal, 3 escamas
uniform vec4 glow : source_color = vec4(0.0);
varying vec3 p;
varying float head;
varying float hid;
#include "res://shaders/bulk.gdshaderinc"
#include "res://shaders/coberto.gdshaderinc"
void vertex() { p = vec3(UV, UV2.x); head = UV2.y; hid = pattern > 4.5 && pattern < 5.5 ? 0.0 : covered(p, head, int(cut + 0.5)); VERTEX += NORMAL * (bulk * bulk_mask(p, head) + shape_off(p, head)) - NORMAL * SHRINK * hid; }
void fragment() {
	if (pattern > 5.5 && p.y > 0.80 && p.y < 1.53 && abs(p.x) < 0.20) discard;   // dentro da fantasia só sobram a cabeça e as pernas
	if (hid > 0.75) discard; // escondido pela roupa: some de vez
	float ax = abs(p.x);
	vec3 c = cut_color(p, head);
	// por baixo da manga solta e da gola aparece a pele
	int kk = int(cut + 0.5);
	if (kk == 0 || kk == 3 || kk == 6) {
		if (p.y > 1.2 && ax > 0.225 && ax < 0.3) c = skin;
		if (kk != 6 && ax < 0.085 && p.y > 1.44) c = skin;
	}
	if (kk == 1 && p.y > 1.2 && ax > 0.2 && ax < 0.3) c = skin;
	if (kk == 2 && p.y > 1.36 && ax < 0.13) c = skin;
	// faixa no peito quando a roupa deixa a pele à mostra
	if (fem > 0.5 && head < 0.5 && (kk == 1 || kk == 5) && p.y > 1.195 && p.y < 1.375 && ax < 0.2) c = (p.y < 1.207 || p.y > 1.363) ? accent : detail;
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
	if (pattern > 4.5 && pattern < 5.5) {
		// enfaixado dos pés à cabeça, só com uma fresta nos olhos
		bool arm = ax > 0.215 && p.y > 1.15;
		float k = arm ? ax * 26.0 + p.y * 9.0 : p.y * (p.y > 1.5 ? 40.0 : 21.0) + p.x * (sin(floor(p.y * 7.0) * 2.4) * 9.0) + p.z * 3.0;
		float f = fract(k);
		float tone = 0.90 + 0.10 * fract(sin(floor(k) * 12.9) * 43.7);
		c = vec3(0.97, 0.95, 0.88) * tone * mix(0.80, 1.0, smoothstep(0.0, 0.35, f));
		if (f < 0.07) c = vec3(0.52, 0.48, 0.42);
		if (p.y > 1.5 && abs(p.y - 1.694) < 0.017 && p.z > 0.05) c = skin;
	}
	ALBEDO = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	EMISSION = glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
