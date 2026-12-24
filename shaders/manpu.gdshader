shader_type spatial;
// sinais de anime: 0 gota, 1 veia, 2 brilho, 3 suspiro, 4 flor. Cartão que olha para a câmera, com traço preto
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform int tipo = 0;
uniform float k = 0.0;       // vida 0..1
uniform float gira = 0.0;
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= s;
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float c = cos(gira), s = sin(gira);
	p = mat2(vec2(c, s), vec2(-s, c)) * p;
	float d = 1.0; vec3 col = vec3(1.0); float ink = 0.09;
	if (tipo == 0) {
		// gota: bola embaixo, ponta em cima
		float w = 0.52 * sqrt(max(1.0 - pow(clamp((p.y + 0.30) / 0.52, -1.0, 0.0), 2.0), 0.0));
		if (p.y > -0.30) w = 0.52 * pow(max(1.0 - (p.y + 0.30) / 1.15, 0.0), 0.85);
		d = (abs(p.x) - w) * 0.8; if (p.y < -0.82 || p.y > 0.85) d = 1.0;
		col = mix(vec3(0.42, 0.74, 1.0), vec3(0.86, 0.96, 1.0), smoothstep(-0.8, 0.5, p.y));
		col = mix(col, vec3(1.0), smoothstep(0.13, 0.09, length((p - vec2(-0.20, -0.30)) * vec2(1.0, 0.7))));
	} else if (tipo == 1) {
		// veia: quatro cotovelos que não se tocam
		vec2 q = abs(p);
		d = min(seg(q, vec2(0.20, 0.82), vec2(0.24, 0.30)), seg(q, vec2(0.24, 0.30), vec2(0.82, 0.20))) - 0.13;
		col = vec3(0.93, 0.10, 0.12);
	} else if (tipo == 2) {
		float r = length(p), a = atan(p.y, p.x);
		d = r - mix(0.16, 0.92, pow(abs(cos(a * 2.0)), 6.0));
		col = mix(vec3(1.0, 0.93, 0.55), vec3(1.0), smoothstep(0.5, 0.0, r)); ink = 0.0;
	} else if (tipo == 3) {
		d = min(length(p - vec2(-0.25, 0.0)) - 0.42, min(length(p - vec2(0.22, 0.12)) - 0.36, length(p - vec2(0.42, -0.18)) - 0.26));
		d = max(d, -(length(p - vec2(0.7, 0.4)) - 0.35 * k));
		col = vec3(0.96, 0.97, 1.0) * mix(0.86, 1.0, smoothstep(-0.4, 0.2, p.y));
	} else {
		float r = length(p), a = atan(p.y, p.x);
		d = r - (0.50 + 0.30 * abs(cos(a * 2.5)));
		col = mix(vec3(1.0, 0.96, 0.60), vec3(1.0, 0.62, 0.78), smoothstep(0.16, 0.20, r));
	}
	if (d > ink) discard;
	ALBEDO = d > 0.0 ? vec3(0.05, 0.04, 0.09) : col;
}
