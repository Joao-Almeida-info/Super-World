shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/toon.gdshaderinc"
#include "res://shaders/manto.gdshaderinc"
uniform vec3 color : source_color = vec3(0.100, 0.128, 0.185);
uniform vec4 ki : source_color = vec4(0.0);
uniform vec4 glow : source_color = vec4(0.0);
uniform float suja = 0.0;        // quanta neve (ou areia) já grudou
uniform float barra = 0.0;       // o que a barra arrastou do chão
uniform vec3 sujo : source_color = vec3(0.90, 0.94, 1.0);
varying vec3 repouso;
varying float prega;
varying vec3 nw;
void vertex() {
	repouso = VERTEX;
	float h;
	manto(VERTEX, NORMAL, UV2, CUSTOM0.xyz, UV.y, h);
	prega = h;
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 c = color;
	bool dentro = !FRONT_FACING;
	c *= 1.0 - 0.22 * smoothstep(0.1, 0.9, -prega);
	if (dentro) c *= 0.42;
	// a neve pousa onde o pano olha para cima, em placas com a borda comida
	vec2 q = vec2(atan(repouso.x, repouso.z) * 0.32, repouso.y);
	float g = ns(q * 12.0) * 0.58 + ns(q * 44.0) * 0.27 + ns(q * 115.0) * 0.15;
	float cima = smoothstep(0.10, 0.80, nw.y);
	float pousa = suja * (0.20 + 0.50 * cima);
	float pe = smoothstep(0.42, 0.05, repouso.y) * barra;
	float neve = max(step(1.0 - pousa * 0.92, g + 0.14 * cima * suja), step(1.02 - pe * 0.62, g));
	if (dentro) neve = step(1.02 - pe * 0.55, g);
	c = mix(c, sujo * (dentro ? 0.6 : 1.0), neve);
	float beira = min(UV.x, 1.0 - UV.x);
	float fw = fwidth(UV.x);
	if (beira < fw * 1.4 && neve < 0.5 && (repouso.y > 1.50 || abre > 0.2) && repouso.y < 1.622) c *= 0.35;
	ALBEDO = mix(c, glow.rgb, glow.a);
	// um fio de céu na beirada do pano escuro: sem ele o preto vira buraco
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	rim *= max(smoothstep(0.0, 0.05, beira), max(abre, step(1.52, repouso.y)));      // fechado, a aba não vira um risco claro
	EMISSION = glow.rgb * glow.a * 0.5 + ki.rgb * ki.a * rim + (dentro ? 0.0 : 1.0) * vec3(0.050, 0.075, 0.120) * rim;
	ROUGHNESS = 1.0;
}
void light() { toon_light(NORMAL, LIGHT, VIEW, (LIGHT_IS_DIRECTIONAL ? 1.0 : ATTENUATION), LIGHT_COLOR, DIFFUSE_LIGHT); }
