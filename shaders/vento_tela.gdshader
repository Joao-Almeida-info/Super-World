shader_type canvas_item;
render_mode unshaded;
// VENTO NA TELA: riscos de pincel que nascem na borda e correm do ponto para onde ele vai. Não lê a tela.
uniform vec2 foco = vec2(0.5);
uniform float k = 0.0;           // 0 parado, 1 no limite
uniform float aspect = 2.2;
uniform float tempo = 0.0;
uniform float noite = 0.0;
float h(float x) { return fract(sin(x * 127.1) * 43758.5453); }
void fragment() {
	vec2 d = (UV - foco) * vec2(aspect, 1.0);
	float r = length(d);
	float a = atan(d.y, d.x) / 6.2831853 + 0.5;
	float s = 0.0;
	for (int i = 0; i < 2; i++) {
		float n = i == 0 ? 96.0 : 170.0;
		float x = a * n; float id = floor(x) + float(i) * 200.0;
		// cada risco vive pouco e volta noutro lugar
		float q = tempo * (5.0 + 4.0 * h(id + 3.0)) + h(id) * 9.0;
		float vez = floor(q), u = fract(q);
		float tem = step(1.0 - 0.34 * k, h(id * 3.7 + vez * 17.0));
		float ini = 0.50 + 0.34 * h(id + vez) - 0.10 * k + u * 0.20;
		float fio = smoothstep(0.5, 0.12, abs(fract(x) - 0.5 - 0.2 * (h(id + vez * 2.0) - 0.5)) * (2.2 - r));
		s += tem * fio * smoothstep(ini, ini + 0.30, r) * sin(u * 3.14159) * (i == 0 ? 1.0 : 0.6);
	}
	COLOR = vec4(mix(vec3(1.0), vec3(0.72, 0.84, 1.0), noite), min(s, 1.0) * 0.62 * smoothstep(0.0, 0.35, k));
}
