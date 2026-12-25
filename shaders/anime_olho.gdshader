shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/anime.gdshaderinc"
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform float parte = 0.0;     // 0 branco, 1 íris, 2 brilho
uniform vec3 iris : source_color = vec3(0.2, 0.45, 0.8);
uniform vec3 iris2 : source_color = vec3(0.2, 0.45, 0.8);
uniform vec2 look = vec2(0.0);
uniform float tam = 1.0;       // tamanho da íris
uniform float pupila = 0.0;    // 0 redonda, 1 fenda, 2 anel, 3 estrela, 4 cruz, 5 sem pupila, 6 coração, 7 espiral
uniform float shine = 0.0;
uniform float vida = 1.0;
void vertex() {
	rp = CUSTOM0.xyz;
	expressa(VERTEX, NORMAL, VERTEX_ID);
	VERTEX += molda(rp);
	if (parte > 0.5) VERTEX.xy += look * vec2(0.0062, 0.0050);
	if (parte > 1.5) VERTEX.z += 0.0004;
}
void fragment() {
	vec4 t = texture(tex, UV);
	vec3 c = t.rgb;
	float a = 1.0;
	vec3 em = vec3(0.0);
	if (parte < 0.5) {
		c = mix(vec3(0.80, 0.80, 0.88), vec3(1.0), smoothstep(0.35, 0.75, t.g)) * mix(0.62, 1.0, smoothstep(1.668, 1.655, rp.y));
	} else if (parte < 1.5) {
		bool dir = UV.x > 0.5;
		vec2 q = (vec2(dir ? UV.x - 0.754 : UV.x - 0.249, UV.y - 0.5)) / vec2(0.1155, 0.258) / tam;
		float r = length(q);
		if (r > 1.0) discard;
		vec3 ic = dir ? iris : iris2;
		vec3 fundo = ic * vec3(0.30, 0.26, 0.40);
		vec3 claro = min(ic * 1.35 + 0.10, vec3(1.0));
		c = mix(fundo, ic, smoothstep(-0.55, 0.35, q.y));
		c = mix(c, claro, smoothstep(0.75, 0.0, length(q - vec2(0.0, 0.62)) / 0.72) * 0.95);
		float an = atan(q.y, q.x);
		c *= 0.92 + 0.10 * step(0.5, fract(an * 5.1)) * smoothstep(0.35, 0.7, r);
		vec2 pq = q - vec2(0.0, -0.02);
		float pr = length(pq * vec2(1.25, 0.95));
		float pu = 0.0;
		if (pupila < 0.5) pu = smoothstep(0.40, 0.35, pr);
		else if (pupila < 1.5) pu = smoothstep(1.0, 0.86, abs(pq.x) / 0.13 + abs(pq.y) / 0.74);
		else if (pupila < 2.5) pu = smoothstep(0.07, 0.04, abs(pr - 0.46)) + smoothstep(0.17, 0.13, pr);
		else if (pupila < 3.5) pu = smoothstep(0.42, 0.36, pr * (1.0 + 0.42 * cos(atan(pq.y, pq.x) * 5.0 + 1.57)));
		else if (pupila < 4.5) pu = step(min(abs(pq.x), abs(pq.y)), 0.075) * step(max(abs(pq.x), abs(pq.y)), 0.46);
		else if (pupila < 5.5) pu = 0.0;
		else if (pupila < 6.5) { vec2 h = pq * vec2(2.1, -2.1); h.y += 0.25; h.y -= sqrt(abs(h.x)) * 0.45; pu = smoothstep(0.62, 0.55, length(h)); }
		else pu = smoothstep(0.30, 0.42, abs(fract(pr * 3.2 - an / 6.283) - 0.5) * 2.0) * step(pr, 0.75) * 0.9;
		c = mix(c, ic * 0.10, clamp(pu, 0.0, 1.0));
		c = mix(c, ic * 0.12, smoothstep(0.80, 0.93, r));
		c *= mix(0.55, 1.0, smoothstep(-0.95, -0.35, q.y));
		c = mix(c, vec3(dot(c, vec3(0.33))) * 0.7, clamp(1.0 - vida, 0.0, 1.0) * 0.7);
		em = ic * shine * 0.9 * (1.0 - r * 0.5);
	} else {
		if (t.a < 0.25 || vida < 0.25) discard;
		c = vec3(1.0);
	}
	vec3 e2; acaba(c, NORMAL, VIEW, e2);
	ALBEDO = c; EMISSION = e2 + em + c * (parte > 1.5 ? 0.55 : 0.10); ROUGHNESS = 1.0;
}
void light() { toon_light(normalize(NORMAL + vec3(0.0, 0.0, 1.2)), LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
