shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, world_vertex_coords;
void vertex() {
	float d = distance(CAMERA_POSITION_WORLD, VERTEX);
	VERTEX += normalize(NORMAL) * 0.0052 * clamp(d * 0.22, 0.6, 2.6);
}
void fragment() { ALBEDO = vec3(0.05, 0.03, 0.07); }
