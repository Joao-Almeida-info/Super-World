shader_type sky;
// céu: azul que clareia até o horizonte, nuvens com volume por cima (cobrindo, não somando) e clarão em volta do sol
uniform vec3 top : source_color = vec3(0.13, 0.42, 0.85);
uniform vec3 hor : source_color = vec3(0.72, 0.89, 1.0);
uniform vec3 low : source_color = vec3(0.5, 0.6, 0.7);
uniform vec4 cover : source_color = vec4(1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float disc = 1.0;      // sol pequeno do meio do dia
uniform float glow = 1.0;
uniform float stars = 0.0;
uniform sampler2D clouds : source_color, filter_linear, repeat_enable;
void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	float k = 1.0 - pow(1.0 - clamp(y, 0.0, 1.0), 4.2);
	vec3 c = y > 0.0 ? mix(hor, top, k) : mix(hor, low, clamp(-y * 5.0, 0.0, 1.0));
	float s = max(dot(d, sun_dir), 0.0);
	c += sun_color * (pow(s, 7.0) * 0.10 + pow(s, 60.0) * 0.22 + pow(s, 700.0) * 0.5) * glow;
	if (stars > 0.01 && y > 0.0) {
		vec3 q = floor(d * 190.0);
		float h = fract(sin(dot(q, vec3(12.9, 78.2, 37.7))) * 43758.5);
		float m = smoothstep(0.55, 0.0, length(fract(d * 190.0) - 0.5));
		c += vec3(0.85, 0.92, 1.0) * step(0.9965, h) * m * stars * smoothstep(0.0, 0.25, y);
	}
	c = mix(c, vec3(1.0, 0.98, 0.92) * 1.3, smoothstep(0.99955, 0.99985, s) * disc);
	vec4 t = texture(clouds, SKY_COORDS);
	// perto do sol a beirada fina acende
	float thin = t.a * (1.0 - smoothstep(0.3, 1.0, t.a));
	vec3 cl = t.rgb * cover.rgb + sun_color * (pow(s, 18.0) * thin * 1.1 + pow(s, 5.0) * 0.10) * glow;
	COLOR = mix(c, cl, t.a * cover.a);
}
