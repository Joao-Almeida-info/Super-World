shader_type spatial;
// fogo: línguas que sobem se rasgando, miolo claro, ponta vermelha e transparente
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying float sd;
void vertex() {
	sd = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.37, 0.11, 0.73)));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0), MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float t = TIME * 0.55 + sd * 9.0;
	float n = texture(grain, vec2(p.x * 0.20 + sd, p.y * 0.16 - t)).r * 0.6 + texture(grain, vec2(p.x * 0.46 - sd, p.y * 0.34 - t * 1.7)).r * 0.4;
	p.x += (n - 0.5) * 1.1 * p.y;
	float body = 1.0 - abs(p.x) / (0.62 * (1.0 - p.y * 0.80) + 0.05);
	float f = clamp(body * 1.35 + (n - 0.55) * 2.6 * (0.35 + p.y) - p.y * 0.75, 0.0, 1.0) * smoothstep(0.0, 0.06, p.y) * smoothstep(1.0, 0.75, p.y);
	vec3 c = vec3(1.0, 0.20, 0.02) * smoothstep(0.02, 0.35, f) + vec3(0.55, 0.42, 0.06) * smoothstep(0.25, 0.65, f) + vec3(0.2, 0.35, 0.35) * smoothstep(0.6, 1.0, f);
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 0.25, f);
}
