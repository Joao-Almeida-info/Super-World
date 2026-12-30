shader_type spatial;
// respingo da chuva: 0 a coroa que o pingo abre quando bate, 1 a gota que voa quando o pé bate na água
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix, skip_vertex_transform;
uniform float agora = 0.0;
uniform vec3 cor : source_color = vec3(0.85, 0.92, 1.0);
varying vec3 t;          // idade de 0 a 1, tipo, sorteio
void vertex() {
	float idade = agora - INSTANCE_CUSTOM.x;
	float tipo = INSTANCE_CUSTOM.z;
	float vida = tipo < 0.5 ? 0.26 : 0.55;
	t = vec3(idade / vida, tipo, INSTANCE_CUSTOM.w);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 vel = MODEL_MATRIX[0].xyz;       // a velocidade vem no lugar do eixo
	float s = INSTANCE_CUSTOM.y;
	vec3 frente = normalize(CAMERA_POSITION_WORLD - o);
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), frente));
	vec3 w;
	if (t.x < 0.0 || t.x > 1.0) { w = vec3(0.0, -9000.0, 0.0); }
	else if (tipo < 0.5) {
		w = o + (lado * VERTEX.x + vec3(0.0, 1.0, 0.0) * (VERTEX.y + 0.42)) * s * (0.55 + 0.75 * t.x);
	} else {
		vec3 q = o + vel * idade + vec3(0.0, -4.9, 0.0) * idade * idade;
		vec3 v = vel + vec3(0.0, -9.8, 0.0) * idade;
		vec3 r = normalize(v + vec3(0.0001));
		vec3 l2 = normalize(cross(r, frente));
		w = q + (l2 * VERTEX.x + r * VERTEX.y * (1.0 + length(v) * 0.30)) * s;
	}
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV - 0.5;
	float a;
	if (t.y < 0.5) {
		// cinco fiapos de água abrindo em leque e o aro no chão
		float ang = atan(p.x, 0.62 - UV.y + 0.30), l = length(vec2(p.x, 0.92 - UV.y));
		float d = abs(fract(ang * 2.1 + t.z) - 0.5) * 2.0;
		float sobe = 0.62 * t.x + 0.12;
		a = smoothstep(0.55, 0.95, d) * smoothstep(sobe + 0.10, sobe - 0.02, l) * smoothstep(sobe - 0.34, sobe - 0.05, l) * step(UV.y, 0.94);
		float aro = length(vec2(p.x, (UV.y - 0.90) * 3.4));
		a = max(a, smoothstep(0.05, 0.0, abs(aro - 0.42 * t.x)) * 0.7);
		a *= 1.0 - t.x * t.x;
	} else {
		a = smoothstep(0.5, 0.22, length(p)) * (1.0 - t.x * t.x * t.x);
	}
	ALBEDO = cor;
	ALPHA = a * 0.72;
}
