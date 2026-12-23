shader_type spatial;
// poeira de verdade: tufo de fumaça que gira, abre e some
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D fumaca : filter_linear_mipmap, repeat_disable;
uniform float k = 0.0;
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(0.72, 0.64, 0.5, 0.55);
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= s * 1.25;
}
void fragment() {
	float a = seed + k * 0.5 * sign(sin(seed * 7.0));
	vec2 p = UV - 0.5;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	vec4 f = texture(fumaca, clamp(q + 0.5, 0.0, 1.0));
	float fade = smoothstep(0.5, 0.36, length(p));
	ALBEDO = tint.rgb * mix(0.62, 1.12, f.r) * mix(0.85, 1.08, 1.0 - UV.y);
	ALPHA = clamp(f.a * fade * tint.a * 1.5, 0.0, 0.85) * (1.0 - k) * smoothstep(0.0, 0.06, k + 0.02);
}
