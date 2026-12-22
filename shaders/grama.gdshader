shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled, shadows_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 who;            // jogador: a grama abre para ele passar
uniform float reach = 18.0;
uniform float gust = 1.0;
uniform vec2 offset;
varying vec3 tint;
varying float up;
varying float flower;
void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 abs_p = root.xz + offset;
	up = UV.y;
	tint = COLOR.rgb;
	flower = step(0.5, COLOR.a) * step(0.98, UV.x);
	float d = length(root.xz - who.xz);
	float s = smoothstep(reach, reach * 0.62, d);
	float h = w.y - root.y;
	float wave = texture(grain, abs_p * 0.012 - vec2(TIME * 0.05, TIME * 0.021)).r;
	float push = (wave - 0.36) * 1.5 * gust + sin(TIME * 3.4 + abs_p.x * 1.7 + abs_p.y) * 0.09;
	vec2 away = (root.xz - who.xz) / max(d, 0.05) * smoothstep(1.15, 0.25, d) * smoothstep(1.4, 0.3, abs(who.y - root.y));
	vec2 lean = vec2(0.85, 0.42) * push + away * 1.3;
	w.xz += lean * h * up;
	w.y = root.y + h * s * (1.0 - 0.3 * min(dot(lean, lean), 1.6) * up);
	w.xz = mix(root.xz, w.xz, 0.4 + 0.6 * s);
	tint *= 1.0 + 0.22 * smoothstep(0.45, 0.7, wave) * up;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() {
	vec3 c = pow(tint, vec3(2.0));
	float gr = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(vec3(gr), c, 0.72) * vec3(1.12, 1.0, 1.0) + vec3(0.02, 0.022, 0.012);
	c = mix(c * vec3(0.84, 0.9, 0.95), c * vec3(1.16, 1.12, 0.92) + vec3(0.01, 0.012, 0.0), up * up);
	if (flower > 0.5 && up > 0.72) c = tint.r > 0.45 ? vec3(0.95, 0.9, 0.85) : vec3(1.0, 0.72, 0.2);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void light() {
	float lit = smoothstep(0.2, 0.5, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(vec3(0.44, 0.42, 0.62), vec3(1.0), lit) * 0.66;
}
