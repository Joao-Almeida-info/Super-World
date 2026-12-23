shader_type spatial;
// rastro de vapor, espuma da esteira: fita com textura que se desmancha
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float foam = 0.0;
void fragment() {
	float bend = (texture(grain, vec2(0.2, UV.y * 0.018)).r - 0.5) * 0.35 + (texture(grain, vec2(0.7, UV.y * 0.07)).r - 0.5) * 0.18;
	float x = clamp(abs(UV.x - 0.5 + bend * 0.5) * 2.0 + max(abs(UV.x - 0.5) * 2.0 - 0.8, 0.0), 0.0, 1.0);
	float age = COLOR.g;               // 0 novo, 1 velho
	float n = texture(grain, vec2(UV.x * 0.35, UV.y * 0.010)).r * 0.6 + texture(grain, vec2(UV.x * 0.9 + 0.3, UV.y * 0.045)).r * 0.4;
	if (foam > 0.5) {
		float f = texture(tex, vec2(UV.x * 0.5, UV.y * 0.07)).r + texture(tex, vec2(UV.x * 0.2 + 0.4, UV.y * 0.026)).r * 0.7;
		float edge = smoothstep(0.42, 0.80, x) * (1.0 - smoothstep(0.82, 1.0, x));
		float core = (1.0 - smoothstep(0.0, 0.55, x)) * (1.0 - age);
		float a = (edge * 1.1 + core) * smoothstep(0.15 + age * 0.55, 0.65 + age * 0.55, f + (1.0 - age) * 0.35);
		ALBEDO = tint;
		ALPHA = clamp(a, 0.0, 0.95) * COLOR.a;
	} else {
		float a = (1.0 - smoothstep(0.15, 1.0, x + (n - 0.5) * 1.1 * (0.3 + age)));
		a *= smoothstep(age * 0.75 - 0.15, age * 0.75 + 0.25, n + 0.22);
		ALBEDO = tint * (0.86 + 0.20 * n);
		ALPHA = clamp(a, 0.0, 1.0) * COLOR.a;
	}
}
