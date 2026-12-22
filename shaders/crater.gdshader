shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void vertex() {
	// só um fio à frente do chão: não pisca nem cobre os pés
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 0.9965;
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(1.9)); }
