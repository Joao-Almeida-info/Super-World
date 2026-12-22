shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void vertex() {
	// sempre de frente para a câmera, em pé
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	float t = floor(TIME * 14.0) / 14.0;
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float w = (0.62 - p.y * 0.55) * (0.8 + 0.2 * sin(p.y * 9.0 - t * 17.0)) + 0.12 * sin(p.x * 13.0 + t * 9.0) * p.y;
	float d = w - abs(p.x + 0.12 * sin(p.y * 6.0 - t * 12.0) * p.y);
	if (d < 0.0) discard;
	ALBEDO = d > 0.3 ? vec3(1.0, 0.95, 0.6) : (d > 0.13 ? vec3(1.0, 0.62, 0.12) : vec3(0.9, 0.22, 0.05));
}
