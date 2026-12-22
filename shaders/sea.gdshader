shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color = vec3(0.1, 0.45, 0.7);
uniform vec2 offset;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz + offset; }
void fragment() {
	float a = texture(grain, w * 0.013 + TIME * 0.008).r;
	float b = texture(grain, w * 0.017 - TIME * 0.006).r;
	float line = step(0.035, abs(a - b));
	ALBEDO = mix(min(color * 1.7 + 0.15, vec3(1.0)), color, line);
	ALPHA = 0.88;
}
