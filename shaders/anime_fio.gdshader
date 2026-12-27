shader_type spatial;
// cílio, linha do olho e sobrancelha
render_mode specular_disabled, ambient_light_disabled, cull_disabled, depth_draw_never, blend_mix;
#include "res://shaders/anime.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform vec3 cor : source_color = vec3(0.1, 0.05, 0.05);
uniform float por_cima = 0.0;      // sobrancelha aparece por cima da franja, como em desenho
uniform float grossura = 0.0;
uniform vec3 sobe = vec3(0.0);     // sobrancelha: engrossa, altura, inclinação
// sobrancelha desenhada: cada tipo tem a sua linha, medida no rosto e não esticada de um desenho só
uniform int traco = 0;                 // 0 pintada na textura, 1 lisa, 2 cortada, 3 raio, 4 farpada, 5 redonda, 6 sem
uniform vec4 t_a = vec4(0.015, 0.060, 0.0, 0.0);       // começo, fim, inclinação, arco
uniform vec4 t_b = vec4(0.5, 0.0015, 0.0015, 0.0008);  // onde o arco é mais alto; meia grossura no começo, meio e ponta
uniform float meio_y = 1.690;      // altura do meio da sobrancelha neste rosto: engrossar parte daí
void vertex() { rp = CUSTOM0.xyz; expressa(VERTEX, NORMAL, VERTEX_ID); VERTEX += molda(rp) + NORMAL * 0.0006; VERTEX.y += (rp.y - meio_y) * sobe.x * step(0.5, por_cima) + sobe.y * step(0.5, por_cima) + sobe.z * (abs(rp.x) - 0.034) * step(0.5, por_cima);
	// a sobrancelha aparece por cima da franja: a profundidade dela vem uns dedos para a frente
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * v;
	if (por_cima > 0.5) { vec4 q = PROJECTION_MATRIX * vec4(v.xy, min(v.z + 0.055, -0.03), 1.0); POSITION.z = q.z / q.w * POSITION.w; }
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec3 c = mix(cor, min(cor * 1.8 + 0.05, vec3(1.0)), smoothstep(0.35, 1.0, t.r) * 0.5);
	float al = clamp(t.a * (1.0 + grossura), 0.0, 1.0);
	if (traco > 0) {
		float ax = abs(rp.x), u = (ax - t_a.x) / (t_a.y - t_a.x), k = clamp(u, 0.0, 1.0);
		float lado = (k - t_b.x) / max(t_b.x, 1.0 - t_b.x);
		float cy = -0.0045 + t_a.z * (k - 0.5) + t_a.w * (0.5 - lado * lado);
		float w = k < 0.5 ? mix(t_b.y, t_b.z, smoothstep(0.0, 0.5, k)) : mix(t_b.z, t_b.w, smoothstep(0.5, 1.0, k));
		if (traco == 3) { float z = k * 3.0; cy += (abs(fract(z * 0.5 + 0.25) - 0.5) - 0.25) * 0.0125; }
		if (traco == 4) w *= 0.62 + 0.75 * fract(k * 4.0 + 0.15);
		float dy = abs(rp.y - meio_y - cy);
		// ponta arredondada no começo e fina no fim
		float fora = max(-u, u - 1.0) * (t_a.y - t_a.x);
		float d = fora > 0.0 ? length(vec2(fora, dy)) - w : dy - w;
		if (traco == 5) d = (length(vec2((ax - (t_a.x + t_a.y) * 0.5) / (t_a.y - t_a.x) * 2.0, (rp.y - meio_y + 0.0045) / t_b.z)) - 1.0) * t_b.z;
		if (traco == 2) d = max(d, 0.0013 - abs((k - 0.70) * (t_a.y - t_a.x) + (rp.y - meio_y - cy) * 0.45));
		float aa = max(fwidth(d), 0.00012);
		al = traco == 6 ? 0.0 : smoothstep(aa * 0.8, -aa * 0.8, d);
		c = cor;
	}
	vec3 em; acaba(c, NORMAL, VIEW, em);
	ALBEDO = c; EMISSION = em; ROUGHNESS = 1.0;
	ALPHA = al;
}
void light() { toon_light(normalize(NORMAL + vec3(0.0, 0.0, 1.0)), LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
