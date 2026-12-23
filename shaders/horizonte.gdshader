shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float calm = 0.0;    // visto do alto: o grão sossega
uniform float fancy = 0.0;   // sombra de nuvem, transição pintada
uniform float sway = 0.0;    // copa e arbusto mexem com o vento
uniform vec2 offset;
uniform vec3 hole = vec3(0.0, 0.0, -1.0); // quadrado onde já existe terreno detalhado: aqui o horizonte some
varying vec2 wp;
varying vec2 sp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wp = w.xz + offset;
	sp = w.xz;
	if (sway > 0.0) {
		float k = max(VERTEX.y - 1.2, 0.0) * sway;
		VERTEX.x += sin(TIME * 1.3 + wp.x * 0.13 + VERTEX.y) * k * 0.022 + sin(TIME * 4.1 + VERTEX.x * 3.0 + VERTEX.z * 2.0) * min(k, 1.0) * 0.03;
		VERTEX.z += cos(TIME * 1.1 + wp.y * 0.11 + VERTEX.y) * k * 0.016;
	}
}
void fragment() {
	if (max(abs(sp.x - hole.x), abs(sp.y - hole.y)) < hole.z) discard;
	float g = mix(texture(grain, UV).r, 0.53, calm);
	float g2 = mix(texture(grain, UV * 0.13).r, 0.53, calm);
	float a = mix(step(0.52, g2), smoothstep(0.30, 0.74, g2 * 0.65 + g * 0.35), fancy);
	float b = mix(step(0.55, g), smoothstep(0.30, 0.72, g * 0.55 + texture(grain, UV * 3.7).r * 0.45), fancy);
	vec3 c = pow(COLOR.rgb, vec3(2.0)) * (0.86 + 0.2 * a) * mix(0.93 + 0.12 * b, 0.84 + 0.30 * b, fancy);
	if (fancy > 0.5) {
	float gr = dot(c, vec3(0.3, 0.6, 0.1));
	c = mix(vec3(gr), c, 0.72) * vec3(1.12, 1.0, 1.0) + vec3(0.02, 0.022, 0.012);
		c *= mix(vec3(0.94, 1.0, 1.02), vec3(1.1, 1.03, 0.86), a);
		float cloud = mix(texture(grain, wp * 0.0011 + vec2(TIME * 0.0016, TIME * 0.0007)).r, 0.53, calm);
		c *= mix(vec3(0.66, 0.74, 0.9), vec3(1.0), smoothstep(0.42, 0.52, cloud));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float lit = smoothstep(0.15, 0.4, dot(NORMAL, LIGHT)) * smoothstep(0.2, 0.5, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(vec3(0.44, 0.42, 0.62), vec3(1.0), lit) * 0.66;
}
