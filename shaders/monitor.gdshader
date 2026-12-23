shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float t = 0.0;
float beat(float x) { x = fract(x); return smoothstep(0.42, 0.46, x) * smoothstep(0.50, 0.46, x) * 0.75 - smoothstep(0.50, 0.53, x) * smoothstep(0.57, 0.53, x) * 0.35; }
void fragment() {
	vec2 p = UV;
	float y = 0.55 - beat(p.x * 1.6) * 0.55;
	float w = fwidth(p.y) * 2.0 + 0.018 + abs(beat(p.x * 1.6 + 0.01) - beat(p.x * 1.6 - 0.01)) * 0.3;
	float head = fract(t * 0.62);
	float fade = fract(head - p.x);
	float g = step(abs(p.y - y), w) * (1.0 - fade);
	vec2 q = abs(fract(p * vec2(8.0, 5.0)) - 0.5);
	ALBEDO = mix(vec3(0.02, 0.09, 0.06) + 0.05 * step(0.47, max(q.x, q.y)), vec3(0.35, 1.0, 0.5), g);
}
