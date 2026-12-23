shader_type spatial;
// água caindo em fios
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.55, 0.82, 0.95);
uniform float flat_water = 0.0;
void fragment() {
	if (flat_water > 0.5) {
		float r = length(UV - 0.5) * 2.0;
		float w = texture(grain, UV * 3.0 + vec2(TIME * 0.03, 0.0)).r;
		float ring = step(0.80, fract(r * 5.0 - TIME * 0.5 + w * 0.5)) * (1.0 - r);
		ALBEDO = mix(color * 0.72, vec3(1.0), ring * 0.8 + step(0.95, r) * 0.6);
		ALPHA = 0.88;
	} else {
		float a = texture(grain, vec2(UV.x * 5.0, UV.y * 1.2 - TIME * 0.55)).r;
		float b = texture(grain, vec2(UV.x * 9.0 + 0.4, UV.y * 0.8 - TIME * 0.85)).r;
		float v = a * 0.6 + b * 0.4;
		ALBEDO = mix(color, vec3(1.0), smoothstep(0.46, 0.58, v) + smoothstep(0.86, 1.0, UV.y) * 0.7);
		ALPHA = smoothstep(0.30, 0.44, v + 0.16) * 0.92;
	}
}
