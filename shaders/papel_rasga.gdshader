shader_type canvas_item;
// o mundo de dentro era papel: a folha rasga na diagonal e as duas metades caem para fora
uniform sampler2D foto : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float k = 0.0;          // 0 inteira, 1 foi embora
uniform float asp = 2.0;
void fragment() {
	vec2 nn = normalize(vec2(0.42, 1.0)); vec2 lg = vec2(nn.y, -nn.x);
	vec4 c = vec4(0.0);
	for (int i = 0; i < 2; i++) {
		float sd = i == 0 ? 1.0 : -1.0;
		// cada metade escorrega, gira um pouco e cai
		float g = -sd * k * k * 0.55;
		vec2 q = (UV - 0.5) * vec2(asp, 1.0);
		q -= -nn * sd * (k * 0.10 + k * k * 1.25) + lg * sd * k * 0.16;
		q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * q;
		float l = dot(q, lg);
		float dente = (texture(ruido, vec2(l * 0.30, 0.3)).r - 0.5) * 0.30 + (texture(ruido, vec2(l * 1.7, 0.7)).r - 0.5) * 0.07;
		float s = -(dot(q, nn) - dente) * sd;
		vec2 u = q / vec2(asp, 1.0) + 0.5;
		if (s > 0.0 && u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) {
			vec3 p = texture(foto, u).rgb;
			float fibra = 0.016 + 0.030 * texture(ruido, vec2(l * 3.0, 0.1 + 0.4 * float(i))).g;
			p = mix(vec3(0.97, 0.94, 0.86) * (0.86 + 0.2 * texture(ruido, q * 9.0).g), p, smoothstep(fibra * 0.8, fibra, s));
			c = vec4(p, 1.0);
		} else if (s > -0.05 && c.a < 0.5) {
			c = vec4(0.0, 0.0, 0.0, 0.34 * (1.0 + s / 0.05) * step(0.02, k));
		}
	}
	COLOR = c;
}
