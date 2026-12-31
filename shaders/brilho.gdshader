shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// clarão macio que sempre olha para a câmera. riscos > 0 solta raios de estrela
uniform vec3 cor : source_color = vec3(1.0);
uniform float forca = 1.0;
uniform float riscos = 0.0;
void vertex() {
	vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float s = length(MODEL_MATRIX[0].xyz);
	VERTEX = c.xyz + vec3(VERTEX.xy * s, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float g = exp(-r * 5.5) * 1.3 + exp(-r * 2.2) * 0.30;
	if (riscos > 0.0) {
		float t = TIME * 1.7;
		vec2 q = vec2(p.x * cos(t) - p.y * sin(t), p.x * sin(t) + p.y * cos(t));
		g += riscos * (exp(-abs(p.y) * 60.0) * exp(-abs(p.x) * 3.2) + exp(-abs(q.x) * 80.0) * exp(-abs(q.y) * 4.5) * 0.7);
	}
	g *= smoothstep(1.0, 0.65, r) * forca;
	ALBEDO = mix(cor * g, vec3(1.0) * g, smoothstep(0.55, 1.1, g));
}
