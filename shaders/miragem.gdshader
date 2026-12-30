shader_type spatial;
// GENTE QUE TALVEZ NÃO ESTEJA ALI: vulto liso que treme como ar quente e não chega a encostar no chão
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always, blend_mix;
uniform float forca = 0.0;          // 0 não existe, 1 quase gente
uniform float noite = 0.0;
varying float alto;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	alto = w.y - MODEL_MATRIX[3].y;
	// ar quente: treme mais embaixo, e muito mais quando está indo embora
	float treme = mix(0.10, 0.018, forca) * mix(1.6, 0.7, clamp(alto / 1.7, 0.0, 1.0));
	float d = sin(alto * 8.0 - TIME * 5.0) * 0.6 + sin(alto * 19.0 + TIME * 7.3) * 0.4;
	vec3 lado = vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z);
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * lado) * d * treme;
}
void fragment() {
	float pe = smoothstep(0.05, 0.85, alto);
	float beira = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.0);
	vec3 cor = mix(vec3(0.020, 0.022, 0.040), vec3(0.075, 0.095, 0.150), noite);
	vec3 ar = mix(vec3(0.25, 0.30, 0.38), vec3(0.30, 0.40, 0.58), noite);
	ALBEDO = mix(cor, ar, beira * 0.55);
	ALPHA = forca * mix(0.06, 1.0, pe) * mix(1.0, 0.72, beira) * (0.93 + 0.07 * sin(alto * 30.0 - TIME * 6.0));
}
