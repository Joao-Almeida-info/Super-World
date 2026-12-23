shader_type spatial;
// sol da hora dourada: miolo estourado, luz que se espalha pelo céu, raios e faixa quente no horizonte.
// Soma por cima do céu e das nuvens, então as nuvens perto do sol também acendem.
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, fog_disabled, depth_draw_never;
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.74);
uniform vec3 gold : source_color = vec3(1.0, 0.62, 0.20);
uniform vec3 halo : source_color = vec3(1.0, 0.34, 0.10);
uniform float power = 1.0;
uniform float ground_y = -0.05;   // onde fica o horizonte, na altura do quadro
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	q.y = -q.y;
	float r = length(q);
	float edge = smoothstep(1.0, 0.70, r);
	float a = atan(q.y, q.x);
	// raios largos e finos, girando devagar
	float ray = texture(grain, vec2(a * 0.55 + TIME * 0.0022, 0.31)).r * 0.6 + texture(grain, vec2(a * 1.7 - TIME * 0.0031, 0.77)).r * 0.4;
	ray = smoothstep(0.42, 0.66, ray);
	float disc = 1.0 - smoothstep(0.043, 0.050, r);
	float near = exp(-r * 20.0);
	float mid = exp(-r * 6.5);
	float wide = exp(-r * 2.6);
	float band = exp(-abs(q.y - ground_y) * 11.0) * exp(-abs(q.x) * 1.5);
	vec3 c = core * (disc * 1.4 + near * 1.3);
	c += gold * (mid * 0.95 + mid * ray * 0.75);
	c += halo * (wide * 0.42 + wide * ray * 0.30 + band * 0.55);
	ALBEDO = c * power * edge;
}
