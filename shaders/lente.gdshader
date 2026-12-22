shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// clima de filme: sol estourando com raios, borda escura e luz quente. Não lê a tela, por isso é leve.
uniform vec2 sun = vec2(0.5);
uniform float power = 0.0;
uniform float aspect = 2.2;
uniform vec3 tone : source_color = vec3(1.0, 0.86, 0.6);
void fragment() {
	vec2 p = UV - 0.5;
	float vig = smoothstep(0.42, 0.86, length(p * vec2(1.0, 0.85))) * 0.34;
	vec2 d = (UV - sun) * vec2(aspect, 1.0);
	float r = length(d);
	float a = atan(d.y, d.x);
	float rays = 0.55 + 0.25 * sin(a * 7.0 + TIME * 0.13) + 0.2 * sin(a * 13.0 - TIME * 0.21);
	float g = exp(-r * 6.5) * 0.75 + exp(-r * 1.9) * 0.3 * rays;
	// reflexos na lente
	vec2 c = (vec2(0.5) - sun) * vec2(aspect, 1.0);
	float gh = smoothstep(0.075, 0.06, length(d - c * 1.45)) * 0.07 + smoothstep(0.035, 0.025, length(d - c * 0.75)) * 0.09 + smoothstep(0.12, 0.1, length(d - c * 2.05)) * 0.045;
	COLOR = vec4(tone * (g + gh) * power, vig);
}
