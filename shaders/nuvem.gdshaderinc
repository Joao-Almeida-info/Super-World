uniform sampler2D volume : filter_linear, repeat_disable;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.66, 0.74, 0.90);
uniform vec3 back : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform mat3 cam;           // câmera de quando o volume foi calculado: virar a cabeça não arrasta a nuvem
uniform vec2 lens;
uniform vec3 salto;         // quanto a câmera andou desde que o volume foi calculado
uniform vec2 pixel;
uniform float power = 1.0;
uniform sampler2D cupula : filter_linear, repeat_disable;      // o céu inteiro, borrado, sempre pronto
#include "res://shaders/cupula.gdshaderinc"
uniform vec3 salto_c;
float dentro(vec2 u) { vec2 b = min(u, 1.0 - u); return smoothstep(0.004, 0.13, min(b.x, b.y)); }
vec4 olha_cupula(vec3 dd) {
	const float e = 0.0065;
	vec2 k = dobra(dd);
	vec4 g = textureLod(cupula, k + vec2(0.012, 0.005), 0.0) + textureLod(cupula, k - vec2(0.012, 0.005), 0.0) + textureLod(cupula, k + vec2(-0.005, 0.012), 0.0) + textureLod(cupula, k + vec2(0.005, -0.012), 0.0);
	float r = g.a > 0.02 ? g.g / g.a : 1.0;
	k = dobra(dd * max(r * r * 14000.0, 220.0) + salto_c);      // a câmera andou desde então: acerta o lugar da nuvem
	return (textureLod(cupula, k + vec2(e, e * 0.4), 0.0) + textureLod(cupula, k - vec2(e, e * 0.4), 0.0) + textureLod(cupula, k + vec2(-e * 0.4, e), 0.0) + textureLod(cupula, k + vec2(e * 0.4, -e), 0.0)) * 0.25;
}
uniform sampler2D ceu_t : filter_linear, repeat_disable;       // o céu do chão, preso ao mundo
uniform vec3 ceu_s;
uniform sampler2D ceu_t2 : filter_linear, repeat_disable;      // o céu de antes: um some enquanto o outro chega, senão as nuvens piscavam na troca
uniform vec3 ceu_s2;
uniform float ceu_f = 1.0;
#ifndef SO_VISTA
// o tamanho sai da própria imagem: na troca de qualidade, a velha e a nova têm tamanhos diferentes por um instante
vec4 pinta_ceu(sampler2D q, vec3 anda, vec3 dn, out vec4 t0) {
	vec2 e = 1.0 / vec2(textureSize(q, 0));
	vec2 k = meia(dn);
	t0 = (textureLod(q, k + e * vec2(2.5, 0.8), 0.0) + textureLod(q, k - e * vec2(2.5, 0.8), 0.0) + textureLod(q, k + e * vec2(-0.8, 2.5), 0.0) + textureLod(q, k + e * vec2(0.8, -2.5), 0.0)) * 0.25;
	float lo = t0.a > 0.02 ? t0.g / t0.a : 1.0;
	k = meia(dn * max(lo * lo * 14000.0, 220.0) + anda);
	vec2 g = k / e - 0.5, f = fract(g);
	g = floor(g) + 0.5;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w3 = f * f * f / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0, w2 = 1.0 - w0 - w1 - w3, a = w0 + w1, b = w2 + w3;
	vec2 p0 = (g - 1.0 + w1 / a) * e, p1 = (g + 1.0 + w3 / b) * e;
	vec4 t = (textureLod(q, p0, 0.0) * a.x + textureLod(q, vec2(p1.x, p0.y), 0.0) * b.x) * a.y + (textureLod(q, vec2(p0.x, p1.y), 0.0) * a.x + textureLod(q, p1, 0.0) * b.x) * b.y;
	return mix(t, t0, 0.22);
}
#endif
varying vec3 vv;      // direção do olhar: é reta na tela, então a conta cabe no vértice
varying vec3 vd;
varying vec3 vo;
void vertex() {
	vec2 xy = VERTEX.xy;
	// do chão, nuvem só existe acima do horizonte: o pano para ali, em vez de cobrir a tela inteira e jogar metade fora
	vec3 fr = -INV_VIEW_MATRIX[2].xyz;
#ifndef SO_VISTA
	if (length(fr.xz) > 0.25 && abs(INV_VIEW_MATRIX[0].y) < 0.25) {
		vec4 h = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * vec3(fr.x, 0.0, fr.z), 0.0);
		// a imagem é pintada de cabeça para baixo antes de ir à tela: quem diz qual lado é "para cima" é a própria projeção
		float cima = sign(PROJECTION_MATRIX[1][1]), folga = 0.03 + abs(INV_VIEW_MATRIX[0].y) * 3.0;
		xy.y = cima * max(cima * xy.y, min(cima * h.y / h.w - folga, 1.0));
	}
#endif
	POSITION = vec4(xy, 1.0, 1.0);
	vec4 v = INV_PROJECTION_MATRIX * vec4(xy, 0.5, 1.0);
	vv = v.xyz / v.w;
	vd = mat3(INV_VIEW_MATRIX) * vv;
	vo = transpose(cam) * vd;
	vo /= length(vv);
}
void fragment() {
	vec4 t, t0;
#ifndef SO_VISTA
	{
		vec3 dn = normalize(vd);
		if (dn.y < 0.002) discard;
		t = pinta_ceu(ceu_t, ceu_s, dn, t0);
		if (ceu_f < 0.995) {
			vec4 a0;
			vec4 a = pinta_ceu(ceu_t2, ceu_s2, dn, a0);
			t = mix(a, t, ceu_f);
			t0 = mix(a0, t0, ceu_f);
		}
		t *= smoothstep(0.002, 0.03, dn.y);
	}
#else
	{
	vec2 u = vo.xy / max(-vo.z, 0.03) / lens * vec2(0.5, -0.5) + 0.5;
	// girando rápido, a borda ainda não foi calculada: ali entra a cúpula, que tem o céu inteiro. Nada de espelhar nem esticar
	vec3 dd = normalize(vd);
	float tem = vo.z < -0.05 ? dentro(u) : 0.0;
	vec4 geral = vec4(0.0);
	if (tem < 1.0) {
		geral = olha_cupula(dd);
	}
	u = clamp(u, vec2(0.002), vec2(0.998));
	// quatro toques em volta do ponto: desfazem o grão 2x2 da conta e o degrau da baixa resolução
	t0 = (textureLod(volume, u + pixel * vec2(2.5, 0.5), 0.0) + textureLod(volume, u - pixel * vec2(1.5, 0.5), 0.0) + textureLod(volume, u + pixel * vec2(-0.5, 2.5), 0.0) + textureLod(volume, u + pixel * vec2(0.5, -1.5), 0.0)) * 0.25;      // distância média: a de um ponto só salpicava
	// prende a nuvem no lugar dela no mundo: pela distância guardada, vê de que ponto do volume antigo ela veio.
	// Sem isto ela andava grudada na câmera e pulava quando o céu novo ficava pronto
	t0 = mix(geral, t0, tem);
	float longe = t0.a > 0.02 ? t0.g / t0.a : 1.0;
	longe = max(longe * longe * 14000.0, 220.0);
	vec3 vp = transpose(cam) * (normalize(vd) * longe + salto);
	u = vp.xy / max(-vp.z, 0.03) / lens * vec2(0.5, -0.5) + 0.5;
	float tem2 = vp.z < 0.0 ? dentro(u) : 0.0;
	if (tem2 < 1.0 && tem >= 1.0) geral = olha_cupula(dd);
	tem = min(tem, tem2);
	u = clamp(u, vec2(0.002), vec2(0.998));
	if (t0.a < 0.003 && textureLod(volume, u, 0.0).a < 0.003) discard;       // céu limpo sai na hora
	// amplia com curva em vez de quadradinho: a média pesada de 16 pontos em quatro leituras
	vec2 g = u / pixel - 0.5;
	vec2 f = fract(g);
	g = floor(g) + 0.5;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w3 = f * f * f / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 a = w0 + w1, b = w2 + w3;
	vec2 p0 = (g - 1.0 + w1 / a) * pixel, p1 = (g + 1.0 + w3 / b) * pixel;
	t = (textureLod(volume, p0, 0.0) * a.x + textureLod(volume, vec2(p1.x, p0.y), 0.0) * b.x) * a.y + (textureLod(volume, vec2(p0.x, p1.y), 0.0) * a.x + textureLod(volume, p1, 0.0) * b.x) * b.y;
	t = mix(geral, t, tem);
	t = mix(t, t0, 0.70 * (1.0 - smoothstep(230.0, 650.0, longe)));      // vapor colado no rosto não tem contorno
	}
#endif
	if (t.a < 0.006 || !(t.b >= t.a * 0.04)) discard;      // sem luz do céu não é nuvem, é dado estragado
	vec3 view = normalize(vv);
	vec3 d = normalize(vd);
	vec3 q = t.rgb / t.a;
	float df = t0.a > 0.02 ? t0.g / t0.a : q.g;      // distância alisada: a crua fazia dente de serra onde a nuvem encosta no morro
	float far = df * df * 14000.0;
	float s = dot(d, sun_dir);
	float frente = pow(max(s, 0.0), 6.0);
	float sol = q.r * (0.80 + 0.22 * s * s);
	vec3 c = shade * vec3(0.90, 0.95, 1.04) * q.b * 0.80 + lit * sol * 0.58;      // fresta azulada, gomo branco
	c += lit * frente * (1.0 - smoothstep(0.10, 0.90, t.a)) * 0.75;      // beirada fina contra o sol
	c = mix(c, back, smoothstep(900.0, 5600.0, far) * 0.72);
	ALBEDO = min(c, vec3(1.08));
	ALPHA = smoothstep(0.0, 1.0, t.a * 1.04) * 0.35 + t.a * 0.65;
	ALPHA *= power;
	vec4 k = PROJECTION_MATRIX * vec4(view * (max(far, 1.0) / 1.0), 1.0);
	DEPTH = k.z / k.w * 0.5 + 0.5;
}
