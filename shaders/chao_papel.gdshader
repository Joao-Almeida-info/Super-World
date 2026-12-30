shader_type spatial;
// o chão do mundo de dentro: papel com capim riscado em tufos. O traço quem faz é desenho_luta
render_mode shadows_disabled, specular_disabled, fog_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float m = texture(ruido, w.xz * 0.012).r, f = texture(ruido, w.xz * vec2(0.055, 0.021)).b;
	float tufo = smoothstep(0.54, 0.62, m) * smoothstep(0.52, 0.60, texture(ruido, w.xz * vec2(0.42, 0.10)).r);
	float d = length(w.xz - NODE_POSITION_WORLD.xz);
	// o terreiro de terra batida no meio, limpo de tanto brincar
	tufo *= smoothstep(9.0, 20.0, d + (f - 0.5) * 14.0);
	ALBEDO = mix(vec3(0.80, 0.76, 0.66), vec3(0.30, 0.30, 0.26), tufo) * (0.90 + 0.2 * f);
}
