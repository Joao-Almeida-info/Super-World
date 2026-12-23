shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 color : source_color = vec3(0.12, 0.12, 0.17);
void vertex() {
	float k = abs(VERTEX.x);
	float ph = float(INSTANCE_ID) * 1.7;
	float flap = sin(TIME * 9.0 + ph) * (0.35 + 0.65 * smoothstep(-0.2, 0.4, sin(TIME * 0.7 + ph)));
	VERTEX.y += flap * k * 0.9;
}
void fragment() { ALBEDO = color; }
