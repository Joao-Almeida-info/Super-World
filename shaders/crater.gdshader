shader_type spatial;
// terra revirada: textura de chão, borda que se desfaz no mato e fundo escuro
render_mode cull_disabled, shadows_disabled, depth_draw_never, specular_disabled;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// só um fio à frente do chão: não pisca nem cobre os pés
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.9965;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	vec4 t = texture(chao, wp.xz * 0.31);
	float rough = texture(chao, wp.xz * 0.9).g;
	ALBEDO = pow(COLOR.rgb, vec3(1.9)) * (0.45 + 1.1 * mix(t.g, rough, 0.5));
	ALPHA = smoothstep(0.12, 0.42, COLOR.a - (1.0 - t.g) * 0.30 * (1.0 - COLOR.a));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
