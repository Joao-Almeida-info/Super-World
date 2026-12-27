shader_type spatial;
// o estouro no pé da cachoeira: nuvem de vapor que ferve para cima e para fora, densa no meio e desfeita nas beiras
render_mode unshaded, cull_back, shadows_disabled, blend_mix, depth_draw_never;
uniform sampler2D agua : filter_linear_mipmap, repeat_enable;
uniform vec3 claro : source_color = vec3(1.0);
varying vec3 p;
void vertex() {
	p = VERTEX;
	VERTEX *= 1.0 + 0.07 * sin(TIME * 2.3 + p.x * 4.0 + p.y * 6.0) + 0.05 * sin(TIME * 3.7 + p.z * 5.0);
}
void fragment() {
	float h = p.y;
	vec2 fora = p.xz / max(length(p.xz), 0.05);
	float r = 1.0 - h;
	// dois jeitos de estender o desenho na cúpula, conforme o lado: sem emenda nem bico
	vec2 lado = pow(abs(fora), vec2(3.0)); lado /= lado.x + lado.y;
	float a1 = texture(agua, vec2(p.x * 0.8, r * 0.7 + TIME * 0.20)).b, a2 = texture(agua, vec2(p.z * 0.8 + 0.4, r * 0.7 + TIME * 0.20)).b;
	float b1 = texture(agua, vec2(p.x * 1.9 + 0.2, r * 1.6 + TIME * 0.42)).b, b2 = texture(agua, vec2(p.z * 1.9 + 0.7, r * 1.6 + TIME * 0.42)).b;
	float n = mix(a1, a2, lado.x) * 0.6 + mix(b1, b2, lado.x) * 0.4;
	float vira = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);    // some antes de mostrar o contorno
	float a = smoothstep(0.10, 0.85, vira) * smoothstep(h * 0.85 - 0.25, h * 0.85 + 0.30, n);
	ALBEDO = mix(vec3(0.74, 0.82, 0.88), vec3(1.0), smoothstep(0.25, 0.75, n) * 0.8 + 0.2 * h) * claro;
	ALPHA = a * 0.80 * smoothstep(4.0, 14.0, -VERTEX.z);
}
