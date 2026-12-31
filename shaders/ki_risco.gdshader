shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_add;
// riscos de energia subindo em volta do corpo, em 3D: finos, rápidos, pontudos. Só somam luz
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 dir = vec3(0.0, 1.0, 0.0);
uniform vec3 body[14];
uniform float power = 0.0;
uniform float reach = 1.0;
varying float vida;
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	float c = TIME * (1.3 + 1.2 * h1(id + 5.0)) * (0.8 + 0.4 * reach) + h1(id) * 7.0;
	float cy = floor(c); vida = fract(c);
	float r1 = h1(id * 1.7 + cy * 13.1), r2 = h1(id * 2.3 + cy * 7.7), r3 = h1(id * 4.1 + cy * 3.3);
	vec3 a = normalize(cross(dir, abs(dir.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 b = cross(dir, a);
	float an = r2 * 6.2831;
	vec3 base = body[r3 > 0.5 ? 12 : 3] + (a * cos(an) + b * sin(an)) * (0.40 + 0.75 * r1) * (0.7 + 0.35 * reach);
	float comp = (0.35 + 0.95 * r3) * (0.6 + 0.6 * reach);
	vec3 p0 = base + dir * (vida * (1.5 + 1.6 * r1) * (0.6 + 0.6 * reach) - 0.1);
	vec3 vp = (MODELVIEW_MATRIX * vec4(p0 + dir * comp * VERTEX.y, 1.0)).xyz;
	vec3 vd = (MODELVIEW_MATRIX * vec4(dir, 0.0)).xyz;
	vec3 l = cross(vd, vp);
	l = length(l) > 0.0001 ? normalize(l) : vec3(1.0, 0.0, 0.0);
	float g = 0.014 + 0.020 * r2;
	VERTEX = vp + l * VERTEX.x * g * sin(3.1416 * clamp(VERTEX.y, 0.0, 1.0)) * sin(3.1416 * vida) * power * 1.4;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	ALBEDO = mix(vec3(1.0), color, smoothstep(0.15, 0.65, x)) * (1.0 - x * x) * (1.0 - vida * 0.6);
}
