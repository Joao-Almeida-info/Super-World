shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// luz e vento de ki correndo pelo chão
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform float power = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float glow = pow(max(1.0 - r, 0.0), 2.2) * 0.5;
	float n = sin(a * 9.0 + sin(r * 7.0 - TIME * 5.0) * 1.2) * sin(a * 4.0 - TIME * 0.8);
	float wavef = fract(r * 1.6 - TIME * 1.7);
	float streak = smoothstep(0.45, 0.8, n) * smoothstep(0.0, 0.35, wavef) * smoothstep(1.0, 0.6, wavef) * smoothstep(1.0, 0.55, r) * smoothstep(0.08, 0.25, r);
	ALBEDO = mix(color, vec3(1.0), streak * 0.6);
	ALPHA = clamp((glow + streak * 0.5) * power, 0.0, 1.0);
}
