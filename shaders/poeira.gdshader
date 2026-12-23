shader_type spatial;
// nuvem de poeira de desenho: três bolotas que se desmancham pelas bordas
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float k = 0.0;
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(0.72, 0.64, 0.5, 0.55);
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= s;
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float d = 9.0;
	for (int i = 0; i < 4; i++) {
		float a = seed + float(i) * 2.1;
		vec2 c = vec2(cos(a) * 0.42, sin(a * 1.7) * 0.26);
		d = min(d, length(p - c) - (0.46 - 0.06 * float(i)) * (1.0 - k * 0.55));
	}
	float hole = length(p - vec2(sin(seed) * 0.3, -0.45)) - k * k * 1.15;   // abre por baixo e some
	float m = max(d, -hole);
	if (m > 0.0) discard;
	vec3 col = tint.rgb * mix(0.86, 1.12, smoothstep(-0.25, 0.35, p.y - d * 0.4));
	ALBEDO = col;
	ALPHA = clamp(tint.a * 1.35, 0.0, 0.92) * (1.0 - k * k);
}
