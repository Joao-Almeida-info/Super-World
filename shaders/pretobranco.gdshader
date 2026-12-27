shader_type canvas_item;
// clarão de fúria: a tela inteira vira tinta preta e papel branco por um instante. Só existe enquanto aparece
render_mode unshaded;
uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform float k = 1.0;
uniform float troca = 0.0;
uniform vec3 tinta : source_color = vec3(0.0);
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = smoothstep(0.30, 0.42, dot(c, vec3(0.30, 0.59, 0.11)));
	l = mix(l, 1.0 - l, troca);
	COLOR = vec4(mix(tinta, vec3(1.0), l), k);
}
