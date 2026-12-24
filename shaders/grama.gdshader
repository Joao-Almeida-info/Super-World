shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled, shadows_disabled, skip_vertex_transform;
// touceira: cartões com folhas de capim, pé escuro, ponta acesa pelo sol
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D folhas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
uniform vec3 who;
uniform float reach = 18.0;
uniform float gust = 1.0;
uniform float green = 1.0;
uniform vec2 offset;
varying vec3 tint;
varying float up;
varying float flower;
varying float glow;
varying vec3 vn;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 abs_p = root.xz + offset;
	up = UV2.y;
	tint = COLOR.rgb * COLOR.rgb;
	flower = COLOR.a;
	float d = length(root.xz - who.xz);
	float s = smoothstep(reach, reach * 0.55, d);
	float h = w.y - root.y;
	float wave = texture(grain, abs_p * 0.012 - vec2(TIME * 0.05, TIME * 0.021)).r;
	float push = (wave - 0.36) * 1.25 * gust + sin(TIME * 3.4 + abs_p.x * 1.7 + abs_p.y) * 0.08;
	vec2 away = (root.xz - who.xz) / max(d, 0.05) * smoothstep(1.25, 0.25, d) * smoothstep(1.4, 0.3, abs(who.y - root.y));
	vec2 lean = vec2(0.85, 0.42) * push + away * 1.3;
	w.xz += lean * h * up;
	w.y = root.y + h * s * (1.0 - 0.3 * min(dot(lean, lean), 1.6) * up);
	glow = smoothstep(0.45, 0.7, wave) * up;
	float mac = textureLod(chao, abs_p * 0.0078125, 0.0).a * 0.40 + textureLod(chao, abs_p.yx * 0.0625, 0.0).a * 0.28 + textureLod(chao, vec2(abs_p.x * 0.81 - abs_p.y * 0.59, abs_p.x * 0.59 + abs_p.y * 0.81) * 0.0017, 0.0).a * 0.32;
	tint = mix(tint, relva(tint), green) * mix(vec3(0.80, 0.90, 0.86), vec3(1.20, 1.10, 0.92), smoothstep(0.25, 0.75, mac));
	if (green < 0.5) { tint = mix(vec3(dot(tint, vec3(0.36, 0.5, 0.14))), tint, 0.55); }
	// onde é terra batida não nasce capim
	if (mac > 0.80 && green > 0.5) { w = root - vec3(0.0, 0.4, 0.0); }
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	vn = (VIEW_MATRIX * vec4(normalize(vec3(lean.x * 0.4, 1.0, lean.y * 0.4)), 0.0)).xyz;
}
void fragment() {
	vec4 t = texture(folhas, UV);
	if (t.a < 0.42) discard;
	vec3 c = tint * vec3(0.94, 0.86, 0.84) * (0.40 + 0.92 * t.r) * mix(0.70, 1.10, up);
	c = mix(c, c * vec3(1.22, 1.10, 0.80), up * up * 0.45);
	c *= 1.0 + 0.22 * glow;
	if (flower > 0.5 && up > 0.70 && t.r > 0.55) c = tint.r > 0.20 ? vec3(0.80, 0.76, 0.70) : vec3(0.95, 0.62, 0.12);
	NORMAL = normalize(vn);
	ALBEDO = c;
	EMISSION = c * ambient(1.0) * mix(0.75, 1.25, up);
	ROUGHNESS = 1.0;
}
void light() {
	float a = mix(0.15, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
	float thru = pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * 0.6 * up;
	DIFFUSE_LIGHT += LIGHT_COLOR * (clamp(dot(NORMAL, LIGHT) * 0.8 + 0.2, 0.0, 1.0) * 0.80 + thru) * a;
}
