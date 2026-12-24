shader_type spatial;
// água caindo: cada fio despenca como coisa solta (acelera), desmancha em gota e chega branco embaixo
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.55, 0.82, 0.95);
uniform vec3 claro : source_color = vec3(1.0);      // luz do dia que chega nela
uniform float flat_water = 0.0;
varying float alt;
varying float lado;
void vertex() {
	alt = length(MODEL_MATRIX[1].xyz);
	lado = INSTANCE_CUSTOM.x;
}
void fragment() {
	if (flat_water > 0.5) {
		float r = length(UV - 0.5) * 2.0;
		float w = texture(grain, UV * 3.0 + vec2(TIME * 0.03, 0.0)).r;
		float w2 = texture(grain, UV * 7.0 - vec2(TIME * 0.05, TIME * 0.02)).r;
		float ring = smoothstep(0.62, 0.95, sin((r * 7.0 - TIME * 0.6 + w * 1.4) * 6.2832) * 0.5 + 0.5) * (1.0 - r) * smoothstep(0.42, 0.60, w2);
		vec3 c = mix(color * color * vec3(0.30, 0.52, 0.55), color * 0.75, smoothstep(0.40, 0.62, w2) * 0.35 + r * 0.25);
		ALBEDO = mix(c, vec3(0.95), ring * 0.55 + smoothstep(0.93, 1.0, r + (w - 0.5) * 0.12) * 0.55) * claro;
		ALPHA = 0.90;
	} else {
		// tempo de queda até aqui: a mesma água desce junta e estica conforme ganha velocidade
		float m = UV.y * max(alt, 20.0);
		float s = sqrt(m * 0.204 + 0.05);
		float a = texture(grain, vec2(UV.x * 1.7 + 0.13, (s - TIME) * 0.62)).r;
		float b = texture(grain, vec2(UV.x * 4.3 + 0.41 + a * 0.12, (s - TIME) * 1.15)).r;
		float f = texture(grain, vec2(UV.x * 11.0, (s - TIME) * 1.9)).r;
		float v = a * 0.42 + b * 0.36 + f * 0.22;
		float borda = 1.0 - abs(UV.x - 0.5) * 2.0;
		float solta = smoothstep(0.02, 0.75, UV.y);           // quanto já se desmanchou
		float corpo = smoothstep(mix(0.30, 0.41, solta), mix(0.44, 0.60, solta), v + borda * 0.20 - 0.04);
		corpo = max(corpo, smoothstep(0.80, 1.0, UV.y) * smoothstep(0.0, 0.5, borda) * 0.85);
		float espuma = clamp(smoothstep(0.40, 0.60, v) + solta * 0.35, 0.0, 1.0);
		vec3 agua = color * vec3(0.62, 0.74, 0.80);
		vec3 c = mix(agua, vec3(0.93, 0.96, 0.98), espuma);
		c *= 0.80 + 0.30 * smoothstep(0.35, 0.62, b);
		ALBEDO = c * claro;
		ALPHA = corpo * smoothstep(0.0, 0.10 + 0.22 * solta, borda) * smoothstep(0.0, 0.015, UV.y) * mix(0.90, 0.80, solta);
	}
}
