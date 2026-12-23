shader_type spatial;
// estrela de impacto desenhada, oca no meio para o punho aparecer
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform float k = 0.0;      // 0 nasce, 1 some
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.12, 1.0);
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= s;
}
float h(float n) { return fract(sin(n * 91.7 + seed * 13.1) * 4375.5); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = (atan(p.y, p.x) / 6.28318 + 0.5) * 13.0;
	float c = floor(a);
	float t = abs(fract(a) - 0.5) * 2.0;
	float tip = mix(0.42, 1.0, h(c));
	float edge = mix(tip, 0.30, pow(t, 0.6));
	float hole = mix(0.10, 0.95, k * k);
	float body = step(r, edge) * step(hole * mix(1.0, 0.7, t), r);
	if (body < 0.5) discard;
	float in1 = step(r, edge * 0.80);
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.97, 0.80), in1);
	ALPHA = 1.0;
}
