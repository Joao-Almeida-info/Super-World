shader_type spatial;
// planta pequena de fio e lâmina: cor no vértice, e o alfa diz quanto o vento mexe ali
render_mode specular_disabled, ambient_light_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/luz.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float rajada = 0.8;
uniform vec2 sopro = vec2(0.89, 0.45);
uniform vec2 offset;
varying vec3 amb;
varying float tom;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 ab = o.xz + offset;
	tom = 0.86 + 0.28 * fract(sin(dot(floor(ab * 5.0), vec2(12.9, 78.2))) * 43758.5);
	float onda = smoothstep(0.34, 0.66, textureLod(grain, ab * 0.011 - sopro * TIME * 0.055, 0.0).r);
	float forca = (0.22 + 0.95 * onda) * rajada;
	vec3 so = normalize(vec3(sopro.x, 0.0, sopro.y) * mat3(MODEL_MATRIX));
	float f = COLOR.a;
	float fase = ab.x * 0.6 + ab.y * 0.5;
	VERTEX += so * f * f * (0.34 * forca + 0.10 * forca * sin(TIME * 2.2 + fase)) + vec3(-so.z, 0.0, so.x) * f * 0.03 * sin(TIME * 3.1 + fase * 1.7);
	VERTEX.y -= f * f * forca * 0.10;
	VERTEX *= smoothstep(86.0, 68.0, distance(o, CAMERA_POSITION_WORLD));      // some encolhendo, não de uma vez
	amb = ambient(normalize(MODEL_NORMAL_MATRIX * NORMAL).y) * 1.05;
}
void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb * tom;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz * 0.6 + (FRONT_FACING ? NORMAL : -NORMAL) * 0.4);
	ALBEDO = c;
	EMISSION = c * amb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
void light() {
	float k = clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0);
	float thru = pow(max(dot(-VIEW, LIGHT), 0.0), 3.0) * 0.7;
	DIFFUSE_LIGHT += LIGHT_COLOR * (k + thru) * mix(0.35, 1.0, smoothstep(0.1, 0.9, ATTENUATION));
}
