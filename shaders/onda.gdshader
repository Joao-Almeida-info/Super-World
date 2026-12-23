shader_type spatial;
// feixe de ki: miolo branco, borda colorida rasgada e energia correndo para a frente
render_mode unshaded, cull_back, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.3, 0.7, 1.0, 1.0);
uniform float speed = 3.0;
uniform float bands = 7.0;      // quantas ondulações no comprimento
uniform float soft = 0.0;       // 1 = só o halo de fora
uniform float gain = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float w = 8.0;          // fecha a volta do cilindro sem emenda
	return mix(mix(h(vec2(mod(i.x, w), i.y)), h(vec2(mod(i.x + 1.0, w), i.y)), f.x), mix(h(vec2(mod(i.x, w), i.y + 1.0)), h(vec2(mod(i.x + 1.0, w), i.y + 1.0)), f.x), f.y);
}
void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec2 p = vec2(UV.x * 8.0, UV.y * bands + TIME * speed * bands * 0.35);
	float n = n2(p) * 0.65 + n2(p * vec2(2.0, 2.3) + 7.0) * 0.35;
	float v = rim + (n - 0.5) * 0.75;
	if (soft > 0.5) {
		ALBEDO = tint.rgb;
		ALPHA = clamp(smoothstep(0.25, 0.95, v) * 0.42 * gain, 0.0, 1.0);
	} else {
		vec3 c = tint.rgb * 0.75;
		c = mix(c, tint.rgb * 1.15, smoothstep(0.24, 0.30, v));
		c = mix(c, mix(tint.rgb, vec3(1.0), 0.7), smoothstep(0.44, 0.50, v));
		c = mix(c, vec3(1.0), smoothstep(0.60, 0.68, v));
		ALBEDO = c;
		ALPHA = smoothstep(0.08, 0.16, v) * gain;
	}
}
