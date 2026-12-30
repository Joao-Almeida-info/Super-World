shader_type spatial;
// papel em branco com um sol só, enorme e vermelho, como criança desenha
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 sol_d = vec3(-0.40, 0.56, -0.80);
varying vec3 d;
void vertex() { d = VERTEX; }
void fragment() {
	vec3 n = normalize(d);
	float s = acos(clamp(dot(n, normalize(sol_d)), -1.0, 1.0));
	float a = atan(n.x, -n.z);
	float bor = (texture(ruido, vec2(a * 0.9, n.y * 1.4)).r - 0.5) * 0.035;
	// nuvens: três ou quatro pinceladas compridas de aguada
	float nu = smoothstep(0.57, 0.66, texture(ruido, vec2(a * 0.42, n.y * 1.9 + 0.2)).r) * smoothstep(0.05, 0.14, n.y) * smoothstep(0.62, 0.36, n.y);
	vec3 c = mix(vec3(0.86), vec3(0.42), nu * 0.75);
	c = mix(c, vec3(0.82, 0.045, 0.03), smoothstep(0.004, -0.004, s - 0.165 + bor) * (1.0 - nu * 0.55));
	ALBEDO = c;
}
