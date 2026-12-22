shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	float g = texture(grain, UV).r;
	float g2 = texture(grain, UV * 0.13).r;
	vec3 c = pow(COLOR.rgb, vec3(2.0)) * (0.86 + 0.2 * step(0.52, g2)) * (0.93 + 0.12 * step(0.55, g));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float lit = smoothstep(0.15, 0.4, dot(NORMAL, LIGHT)) * smoothstep(0.2, 0.5, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(vec3(0.44, 0.42, 0.62), vec3(1.0), lit) * 0.66;
}
