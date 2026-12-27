shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// bolha de ki: casca em 3D, transparente no meio e acesa na borda; a borda solta pontas que correm para cima
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform float power = 0.0;
uniform float reach = 1.0;
uniform float layer = 0.0;
varying float edge;   // quanto este ponto é ponta
varying float hgt;
varying vec3 base_n;
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
// uma coluna de dentes: cresce devagar e corta de repente, como chama desenhada
float tooth(float col, float h, float t) {
	float r = h1(col + layer * 31.0);
	float x = h * (4.2 + 1.4 * r) - t * (1.5 + 0.7 * r) + r * 7.0;
	float f = fract(x);
	return pow(f, 1.6) * smoothstep(1.0, 0.93, f) * (0.55 + 0.6 * h1(col * 3.1 + floor(x)));
}
void vertex() {
	float t = floor(TIME * 20.0) / 20.0;
	float a = UV.x * 24.0;
	float h = UV.y;
	float c = floor(a);
	float k = abs(fract(a) - 0.5) * 2.0;      // 0 no meio da coluna, 1 entre colunas
	float s = tooth(mod(c, 24.0), h, t) * (1.0 - k * k);
	// silhueta: base redonda, barriga embaixo, afina no alto
	float body = pow(max(sin(3.14159 * pow(h, 0.66)), 0.0), 0.55);
	float topk = smoothstep(0.62, 1.0, h);
	float amp = smoothstep(0.02, 0.2, h) * (0.17 + 0.17 * h) * (0.7 + 0.3 * reach);
	float breathe = 1.0 + 0.025 * sin(TIME * 21.0) + 0.02 * sin(TIME * 33.0);
	float rad = body * 0.92 * breathe + s * amp * (1.0 - 0.55 * topk);
	float ang = UV.x * 6.28318;
	float tall = 2.25 * (0.86 + 0.16 * reach);
	float y = h * tall + s * amp * 1.25 + topk * topk * (0.25 + 0.5 * h1(floor(t * 7.0) + 3.0)) * 0.7;
	VERTEX = vec3(sin(ang) * rad, y, cos(ang) * rad) * mix(1.0, 0.84, layer);
	VERTEX.y += layer * 0.12;
	base_n = normalize(vec3(sin(ang), (h - 0.4) * 0.7 + 5.0 * pow(max(h - 0.62, 0.0) * 2.4, 2.0), cos(ang)));
	NORMAL = base_n;
	edge = s;
	hgt = h;
}
void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float rim = smoothstep(0.28, 0.9, f);
	float hard = smoothstep(0.72, 0.8, f);
	vec3 hot = mix(color, vec3(1.0), 0.78 * smoothstep(0.10, 0.35, dot(color, vec3(0.30, 0.59, 0.11))));      // cor escura não vira branco no brilho
	vec3 c = mix(color, hot, hard * (1.0 - edge * 0.8));
	c = mix(c, color * 0.92, smoothstep(0.35, 0.7, edge));
	float al = 0.13 + 0.5 * rim + 0.25 * hard;
	al *= mix(1.0, 0.8, smoothstep(0.75, 1.0, hgt)) * smoothstep(0.0, 0.07, hgt);
	// a metade da frente quase não cobre o personagem
	if (FRONT_FACING) al *= 0.12 + 0.88 * rim * rim;
	ALBEDO = c;
	ALPHA = clamp(al * power * mix(0.95, 0.6, layer), 0.0, 1.0);
}
