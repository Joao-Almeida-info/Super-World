shader_type spatial;
// estátua: pedra clara com camadas, rachadura e musgo onde a chuva bate
render_mode specular_disabled, ambient_light_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.62, 0.60, 0.58);
uniform vec3 moss : source_color = vec3(0.30, 0.46, 0.22);
uniform float size = 26.0;
varying vec3 p;
varying vec3 wn;
void vertex() {
	p = VERTEX;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec2 u = abs(NORMAL.x) > 2.0 ? p.zy : vec2(p.x + p.z, p.y);
	float g = texture(grain, u * 1.4).r;
	float g2 = texture(grain, u * 0.45 + 0.3).r;
	float lay = step(0.5, fract(p.y * 9.0 + g2 * 1.6));
	vec3 c = color * (0.97 + 0.03 * lay) * (0.93 + 0.10 * smoothstep(0.44, 0.58, g));
	c *= mix(0.72, 1.0, smoothstep(0.004, 0.016, abs(g2 - 0.47)));      // rachaduras finas
	c *= mix(0.80, 1.0, smoothstep(0.0, 0.5, p.y));                     // mais escura no pé
	float m = smoothstep(0.55, 0.80, wn.y + (g - 0.5) * 1.0) * smoothstep(0.42, 0.52, g2);
	c = mix(c, moss * (0.8 + 0.5 * g), m);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float lit = smoothstep(0.10, 0.30, dot(NORMAL, LIGHT)) * smoothstep(0.2, 0.5, ATTENUATION);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(vec3(0.40, 0.40, 0.60), vec3(1.0), lit) * 0.72;
}
