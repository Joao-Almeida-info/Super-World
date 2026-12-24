shader_type spatial;
// poço da cachoeira e o riacho que sai dele. UV.x de -1 a 1 atravessa, UV.y é a distância em metros; cor: r ladeira, g poço, a some
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao : filter_linear_mipmap, repeat_enable;
uniform sampler2D ondas : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.10, 0.42, 0.60);
uniform vec3 ceu : source_color = vec3(0.6, 0.8, 1.0);
uniform vec3 claro : source_color = vec3(1.0);
uniform vec3 solo : source_color = vec3(0.40, 0.33, 0.25);
uniform vec3 bate;                 // onde a queda bate, no espaço do poço, e o tamanho
varying vec3 p;
varying vec3 wv;
void vertex() { p = VERTEX; wv = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wv);
	float fres = 0.04 + 0.96 * pow(1.0 - clamp(v.y, 0.0, 1.0), 5.0);
	vec3 raso = color * vec3(0.55, 0.95, 0.80) * 0.62, fundo = color * vec3(0.18, 0.38, 0.40);
	if (COLOR.g > 0.5) {
		float d = length(p.xz - bate.xy);
		float r = UV.x;                       // 0 no meio, 1 na beira
		vec2 dir = normalize(p.xz - bate.xy + 0.001);
		vec3 o1 = texture(ondas, p.xz * 0.10 - dir * TIME * 0.10).rgb;
		vec3 o2 = texture(ondas, p.zx * 0.23 + TIME * vec2(0.03, -0.04)).rgb;
		vec2 rip = (o1.xy - 0.5) + (o2.xy - 0.5) * 0.7;
		float br = pow(clamp(0.5 + dot(rip, vec2(0.9, 0.5)), 0.0, 1.0), 3.0);
		vec3 c = mix(fundo, raso, smoothstep(0.45, 1.0, r + rip.x * 0.3));
		c = mix(c, ceu, clamp(fres + br * 0.28, 0.0, 0.85));
		float g = texture(grain, p.xz * 0.11 - dir * TIME * 0.16).r, g2 = texture(grain, p.zx * 0.31 + dir * TIME * 0.10).r;
		float anel = smoothstep(0.55, 1.0, sin(d * 1.5 - TIME * 4.2 + g * 5.0) * 0.5 + 0.5) * exp(-d / (bate.z * 1.6)) * 0.55;
		float esp = smoothstep(0.30, 0.75, (1.0 - smoothstep(bate.z * 0.35, bate.z * 1.35, d)) + (g + g2 - 1.0) * 1.1) + anel;
		esp = max(esp, smoothstep(0.86, 1.0, r + (g2 - 0.5) * 0.4) * 0.45);
		ALBEDO = mix(c, vec3(0.94, 0.97, 0.98), clamp(esp, 0.0, 1.0) * 0.92) * claro;
		ALPHA = clamp(0.78 + 0.22 * r + esp, 0.0, 0.97) * (1.0 - smoothstep(0.985, 1.0, r));
	} else {
		float t = texture(chao, p.xz * 0.16).g;
		float x = abs(UV.x) + (texture(grain, p.xz * 0.05).r - 0.5) * 0.55;
		float ag = 1.0 - smoothstep(0.46, 0.60, x);
		float a = texture(grain, vec2(UV.x * 0.55, UV.y * 0.055 - TIME * 0.20)).r, b = texture(grain, vec2(UV.x * 1.3 + 0.4, UV.y * 0.13 - TIME * 0.42)).r;
		float corre = a * 0.55 + b * 0.45;
		vec3 c = mix(raso, solo * solo * 0.8, 0.42) * (0.65 + 0.7 * t);
		c = mix(c, ceu, clamp(fres * 0.8 + smoothstep(0.50, 0.66, corre) * 0.30, 0.0, 0.8));
		c = mix(c, vec3(0.92, 0.96, 0.97), smoothstep(0.62 - 0.30 * COLOR.r, 0.78 - 0.24 * COLOR.r, corre + smoothstep(0.30, 0.50, x) * 0.10) * (0.35 + 0.6 * COLOR.r));
		// margem molhada: barro escuro e seixo
		vec3 lama = solo * solo * (0.34 + 0.75 * t);
		ALBEDO = mix(lama, c, ag) * claro;
		ALPHA = max(ag * 0.88, (1.0 - smoothstep(0.62, 1.0, x)) * 0.80) * COLOR.a;
	}
}
