shader_type spatial;
// chuva, neve, areia e cinza: tudo na placa de vídeo, preso em volta da câmera
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix, skip_vertex_transform;
uniform vec4 color : source_color = vec4(1.0);
uniform vec3 wind = vec3(0.0, -27.0, 0.0);
uniform vec2 size = vec2(0.02, 0.8);
uniform float streak = 1.0;
uniform float sway = 0.0;
uniform float power = 1.0;
varying float fade;
const vec3 BOX = vec3(13.0, 9.0, 13.0);
float h(float n) { return fract(sin(n * 91.345 + 3.7) * 47453.5453); }
void vertex() {
	float i = float(INSTANCE_ID);
	vec3 base = vec3(h(i), h(i + 211.0), h(i + 977.0)) * BOX;
	vec3 q = base + wind * TIME * (0.8 + 0.4 * h(i + 55.0));
	q.xz += sway * vec2(sin(TIME * 1.3 + i), cos(TIME * 1.1 + i * 2.0));
	vec3 rel = mod(q - CAMERA_POSITION_WORLD, BOX) - BOX * 0.5;
	vec3 to = normalize(rel + vec3(0.0001));
	vec3 up = streak > 0.5 ? normalize(wind) : normalize((INV_VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 side = normalize(cross(up, to));
	vec3 w = CAMERA_POSITION_WORLD + rel + side * VERTEX.x * size.x + up * VERTEX.y * size.y;
	// risco colado na lente virava um poste branco na tela: ele some antes de chegar
	fade = smoothstep(7.2, 5.0, length(rel)) * (streak > 0.5 ? smoothstep(1.5, 3.4, length(rel)) : smoothstep(0.5, 1.6, length(rel))) * step(h(i + 5.0), power);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	ALBEDO = color.rgb;
	float a = color.a * fade;
	if (streak < 0.5) a *= smoothstep(0.5, 0.3, length(UV - 0.5));
	else a *= smoothstep(0.0, 0.4, UV.y) * smoothstep(1.0, 0.6, UV.y);
	ALPHA = a;
}
