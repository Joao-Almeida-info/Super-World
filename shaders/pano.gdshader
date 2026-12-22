shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
// pano solto: a malha é uma superfície lisa que passa pelos pontos simulados
#include "res://shaders/toon.gdshaderinc"
uniform vec3 pts[64];
uniform int gw = 2;
uniform int gh = 2;
uniform bool ring = false;
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 trim : source_color = vec3(1.0);
uniform vec4 ki : source_color = vec4(0.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform float slit = 0.0;
uniform float ink_w = 1.0;
uniform float seam = 0.0;      // 1 costurado no lado direito, -1 no esquerdo
uniform float seam_v = 0.0;    // até onde vai a costura
varying float shade;
vec3 pt(int i, int j) {
	i = ring ? (i + gw) % gw : clamp(i, 0, gw - 1);
	return pts[clamp(j, 0, gh - 1) * gw + i];
}
vec4 cr(float t) { return vec4(-t + 2.0 * t * t - t * t * t, 2.0 - 5.0 * t * t + 3.0 * t * t * t, t + 4.0 * t * t - 3.0 * t * t * t, t * t * t - t * t) * 0.5; }
vec4 crd(float t) { return vec4(-1.0 + 4.0 * t - 3.0 * t * t, -10.0 * t + 9.0 * t * t, 1.0 + 8.0 * t - 9.0 * t * t, 3.0 * t * t - 2.0 * t) * 0.5; }
void vertex() {
	float fx = UV.x * float(ring ? gw : gw - 1);
	float fy = UV.y * float(gh - 1);
	int i = min(int(fx), ring ? gw - 1 : max(gw - 2, 0));
	int j = min(int(fy), max(gh - 2, 0));
	vec4 wx = cr(fx - float(i)); vec4 dx = crd(fx - float(i));
	vec4 wy = cr(fy - float(j)); vec4 dy = crd(fy - float(j));
	vec3 p = vec3(0.0); vec3 du = vec3(0.0); vec3 dv = vec3(0.0);
	for (int b = 0; b < 4; b++) {
		vec3 r = vec3(0.0); vec3 rd = vec3(0.0);
		for (int a = 0; a < 4; a++) {
			vec3 q = pt(i + a - 1, j + b - 1);
			r += q * wx[a];
			rd += q * dx[a];
		}
		p += r * wy[b];
		du += rd * wy[b];
		dv += r * dy[b];
	}
	vec3 n = cross(dv, du);
	n = length(n) > 0.000001 ? normalize(n) : vec3(0.0, 0.0, 1.0);
	// pregas verticais
	float pl = sin(UV.x * float(gw) * 3.14159 * 2.0) * (ring ? 1.0 : 0.6);
	VERTEX = p + n * pl * 0.009 * smoothstep(0.0, 0.5, UV.y);
	NORMAL = normalize(n + normalize(du + vec3(0.00001)) * cos(UV.x * float(gw) * 6.28318) * -0.35 * smoothstep(0.0, 0.5, UV.y));
	shade = pl;
}
void fragment() {
	float u = UV.x;
	float e = ring ? 1.0 : min(u, 1.0 - u);
	if (seam != 0.0 && UV.y < seam_v) e = seam > 0.0 ? u : 1.0 - u;
	if (slit > 0.0) {
		// aberturas para a perna passar
		float s = min(abs(u - 0.25), abs(u - 0.75));
		float open = slit * smoothstep(0.12, 1.0, UV.y);
		if (s < open) discard;
		e = min(e, s - open);
	}
	vec2 fw = fwidth(UV);
	float eb = (1.0 - UV.y);
	vec3 c = color;
	if (e < 0.022 || eb < 0.07) c = trim;
	if (!FRONT_FACING) c *= vec3(0.55, 0.5, 0.62);
	c *= 1.0 - 0.13 * smoothstep(0.3, 0.9, -shade) * smoothstep(0.1, 0.6, UV.y);
	if (e < fw.x * 1.6 * ink_w || eb < fw.y * 1.6 * ink_w) c = vec3(0.05, 0.03, 0.07);
	ALBEDO = mix(c, glow.rgb, glow.a);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	EMISSION = glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
