shader_type spatial;
// dentro da boca: esmalte, gengiva, língua e céu da boca, molhados e escurecendo para o fundo
render_mode specular_disabled, ambient_light_disabled, shadows_disabled, cull_disabled;
uniform float abertura = 0.0;
varying vec3 p;
varying float wet;
void vertex() { p = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; p = VERTEX; wet = COLOR.a; }
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.7));
	float deep = smoothstep(0.050, 0.092, UV.x);         // UV.x: distância para a frente, UV.y: altura longe do lábio
	c *= mix(0.06, 1.0, deep) * mix(0.80, 1.0, clamp(abertura * 2.0, 0.0, 1.0));
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.0050, UV.y));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT) * 0.45 + 0.60, 0.0, 1.0);
	float at = LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * d / PI * 1.95 * at;
	SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), 60.0) * 0.35 * wet * at;
}
