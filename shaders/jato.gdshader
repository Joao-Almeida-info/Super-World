shader_type spatial;
// fogo de jato: miolo branco, corpo na cor da energia, ponta rasgada que treme
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
uniform vec3 cor : source_color = vec3(0.35, 0.75, 1.0);
uniform float forca = 1.0;
varying float s;
void vertex() {
	s = float(INSTANCE_ID) * 1.7;
	float k = UV.y;
	VERTEX.xz *= 1.0 + 0.16 * sin(TIME * 47.0 + k * 9.0 + s) * k;
	VERTEX.y *= forca * (0.88 + 0.12 * sin(TIME * 61.0 + s) + 0.08 * sin(TIME * 97.0 + s * 2.0));
}
void fragment() {
	float k = UV.y;
	float bo = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float anel = 0.5 + 0.5 * sin(k * 26.0 - TIME * 30.0);
	vec3 c = mix(vec3(1.0), cor, smoothstep(0.0, 0.45, k)) * (0.8 + 0.3 * anel * (1.0 - k));
	ALBEDO = c * bo * pow(1.0 - k, 1.1) * min(forca * 1.5, 1.0);
}
