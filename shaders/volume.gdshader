shader_type canvas_item;
// Nuvem de verdade: cada ponto do céu anda por dentro do volume e soma o vapor que encontra. Não há desenho de nuvem.
// Tipos na mesma conta: cúmulo, cúmulo-nimbo com bigorna, estrato-cúmulo, altocúmulo, cirro e cirro-cúmulo.
// Saída (já multiplicada pela opacidade): R sol que chegou, G distância, B luz do céu, A opacidade
render_mode blend_disabled, unshaded;
uniform highp sampler3D ruido : filter_linear_mipmap, repeat_enable;
uniform highp sampler2D tempo : filter_linear, repeat_enable;
uniform vec3 eye;             // y contado da base das nuvens
uniform vec2 off;             // canto do mapa, já com o vento
uniform mat3 cam;
uniform vec2 lens;            // metade da tela em tangente
uniform vec3 sun = vec3(0.3, 0.6, 0.4);
uniform vec4 clima = vec4(0.0);
uniform float cirro = 1.0;
uniform float passo = 14.0;
uniform int voltas = 44;
uniform vec4 trail[8];
uniform int trail_n = 0;
uniform vec4 trail_c;         // esfera que envolve o rasgo todo
uniform vec2 banda = vec2(0.0, 1.0);    // que faixa da tela está sendo calculada agora
uniform float idade = 0.0;     // segundos: cada nuvem nasce rala lá embaixo, sobe, engorda, ferve e se desfaz
// o céu calculado da vez passada: cada volta só acrescenta um pouco, e o grão some na soma
uniform sampler2D antes : filter_linear, repeat_disable;
uniform mat3 cam_a;
uniform vec2 lens_a = vec2(1.0);
uniform vec3 anda;             // quanto a câmera andou desde a vez passada
uniform float memoria = 0.0;
uniform float vez = 0.0;
uniform vec2 ponto = vec2(0.003, 0.006);
uniform bool redonda = false;      // calculando a cúpula: o céu inteiro num quadrado, sem depender de para onde a câmera olha
uniform bool metade = false;       // o céu visto do chão: não depende de para onde a câmera olha, então girar não custa nada
uniform sampler2D cupula : filter_linear, repeat_disable;
#include "res://shaders/cupula.gdshaderinc"
const float FUNDO = -165.0;
const float SPAN = 5200.0;
const float TOPO = 585.0;
const float LONGE = 5200.0;

float campo(vec3 p, vec4 w, float lump, float vida) {
	float h = p.y;
	// cúmulo: base reta, cabeça de couve-flor. A nova ainda está embaixo e não tem base nem cabeça: é um tufo
	float novo = 1.0 - smoothstep(0.02, 0.42, vida);
	float velho = smoothstep(0.70, 1.0, vida);
	float hc = h + 45.0 * novo;
	float r = w.r * 1.62 * smoothstep(0.0, 0.30, vida) * (1.0 - 0.70 * velho) - 0.16;      // nuvem baixinha é neblina: ou tem corpo, ou não tem nuvem
	float e = min(r - max(hc, 0.0) / 270.0 + lump * 0.62 * smoothstep(0.02, 0.25, r) - velho * 0.18, (hc + 5.0 + lump * mix(16.0, 60.0, max(novo, velho))) / 26.0);
	float chao = (h + 5.0 + lump * 16.0) / 26.0;
	// tempestade: torre que abre em bigorna lá em cima
	float k = h / 560.0;
	float need = mix(mix(0.34, 0.60, smoothstep(0.0, 0.62, k)), 0.10, smoothstep(0.70, 0.86, k));
	e = max(e, min(min((w.g - need) * 2.2 + lump * 0.75, (1.0 - k) * 7.0 + lump), chao));
	// lençol em gomos
	e = max(e, (w.b - 0.46) * 1.7 + lump * 0.95 - abs(h - 176.0) / 58.0);
	return e;
}

float denso(vec3 p, float fino, float lod) {
	vec4 w = textureLod(tempo, (p.xz + off) / SPAN, 0.0) + clima;
	float alto = abs(p.y - 352.0);
	if (p.y < -5.0 && w.r < 0.02) return 0.0;
	if (max(max(w.r, w.g), max(w.b - 0.2, alto < 36.0 ? w.a : 0.0)) < 0.02) return 0.0;
	vec3 q = p + vec3(off.x, 0.0, off.y);
	// o miolo ferve para cima, a beirada fica
	vec2 n = textureLod(ruido, (q - vec3(0.0, idade * 1.6, 0.0)) / 235.0, lod).rg;
	float vida = w.r > 0.02 ? fract(idade / 300.0 + textureLod(ruido, vec3(q.x / SPAN, 0.37, q.z / SPAN), 0.0).r * 1.6) : 0.5;
	float e = campo(p, w, n.r - 0.5, vida);
	if (alto < 36.0 && w.a > 0.25) {
		// carneirinhos em fileira
		vec2 r = vec2(q.x * 0.8 + q.z * 0.6, q.z * 0.8 - q.x * 0.6) / vec2(58.0, 44.0);
		vec2 c = textureLod(ruido, vec3(q.xz / 330.0, 0.3), 0.0).rg - 0.5;
		vec2 f = fract(r + c * 1.7) - 0.5;
		e = max(e, (w.a - 0.66) * 1.5 + 0.46 + c.x * 0.7 - length(f) * 1.1 - alto / 52.0 + (n.g - 0.5) * 0.5);
	}
	if (e <= 0.0) return 0.0;
	if (fino > 0.01) {
		float d = textureLod(ruido, q / 61.0 + vec3(0.0, -off.x * 0.0006, 0.0), lod + 1.95).g;
		e -= (1.0 - d) * 0.36 * fino * (1.0 - clamp(e * 1.4, 0.0, 1.0));
	}
	if (trail_n > 0 && distance(p, trail_c.xyz) < trail_c.w) {
		for (int i = 0; i < trail_n; i++) e -= 0.9 * (1.0 - smoothstep(trail[i].w * 0.4, trail[i].w * 1.15, distance(p, trail[i].xyz) + (n.g - 0.5) * trail[i].w * 0.6));
	}
	return smoothstep(0.03, 0.26, e);      // borda firme: macia demais, a nuvem parecia neblina
}

// fiapo de gelo a 960 m: fina demais para ter dentro
vec2 gelo(vec3 d) {
	float a = (660.0 - eye.y) / d.y;
	if (a < 0.0 || a > 14000.0) return vec2(0.0);
	vec2 p = eye.xz + off + d.xz * a;
	vec2 r = vec2(p.x * 0.83 + p.y * 0.55, p.y * 0.83 - p.x * 0.55);
	float onde = textureLod(ruido, vec3(r / 5200.0, 0.62), 0.0).r;
	float dobra = textureLod(ruido, vec3(r / 1900.0, 0.17), 0.0).r;
	float fio = textureLod(ruido, vec3(r.x / 2600.0, r.y / 340.0 + dobra * 0.9, 0.41), 0.0).r * 0.62 + textureLod(ruido, vec3(r.x / 900.0, r.y / 105.0 + dobra * 2.0, 0.83), 0.0).g * 0.38;
	float c = smoothstep(0.46, 0.92, fio) * smoothstep(0.40, 0.75, onde) * 0.62;
	// cirro-cúmulo: ondinhas miúdas onde o fiapo falta
	float mi = textureLod(ruido, vec3(r / 610.0 + vec2(dobra, onde) * 2.3, 0.5 + onde), 0.0).g * 0.6 + textureLod(ruido, vec3(r.yx / 1370.0 + dobra, 0.2), 0.0).g * 0.4;
	c = max(c, smoothstep(0.48, 0.85, mi) * smoothstep(0.42, 0.15, onde) * smoothstep(0.55, 0.80, dobra) * 0.26);
	return vec2(c * (1.0 - smoothstep(5000.0, 14000.0, a)) * cirro, a);
}

void fragment() {
	vec2 uv = vec2(UV.x, banda.x + UV.y * banda.y);
	vec2 mexe = (fract(vec2(0.7549, 0.5698) * (vez + 1.0)) - 0.5) * ponto;
	vec2 s = ((uv + mexe) * 2.0 - 1.0) * vec2(1.0, -1.0) * lens;
	vec3 d = metade ? meia_volta(uv + mexe) : (redonda ? dobra_volta(uv) : normalize(cam * vec3(s, -1.0)));
	float dy = abs(d.y) < 0.0004 ? 0.0004 : d.y;
	float ta = (FUNDO - eye.y) / dy, tb = (TOPO - eye.y) / dy;
	float t0 = max(min(ta, tb), 0.0), t1 = min(max(ta, tb), LONGE);
	// cada ponto começa a andar num lugar do passo, e a cada volta noutro: somadas, as voltas preenchem o passo inteiro
	int bx = int(FRAGCOORD.x), by = int(FRAGCOORD.y);
	int g1 = ((bx ^ by) & 1) * 2 + (by & 1), g2 = (((bx >> 1) ^ (by >> 1)) & 1) * 2 + ((by >> 1) & 1);
	float gr = fract((float(g1 * 4 + g2) + 0.5) / 16.0 + vez * 0.618034);
	float olho = redonda ? (metade ? 1.9 : 2.6) * ponto.y : 2.0 * lens.y * ponto.y;      // tamanho de um ponto da imagem a um metro
	vec4 o = vec4(0.0);
	vec2 g = gelo(vec3(d.x, dy, d.z));
	bool por_cima = eye.y > 660.0;
	float tr = 1.0;
	if (por_cima && g.x > 0.0) { o += vec4(0.80, sqrt(g.y / 14000.0), 1.0, 1.0) * g.x; tr -= g.x; }
	if (t1 > t0) {
		float t = t0 + gr * clamp(4.0 + t0 * 0.12, 4.0, max(passo, t0 * 0.055));
		float pula = 1.0;
		float rel = -1.0, chuva = 0.0, gomo = 1.0;
		for (int i = 0; i < voltas; i++) {
			if (t > t1 || tr < 0.02) break;
			float dt = clamp(4.0 + t * 0.12, 4.0, max(passo, t * 0.055));      // colado no rosto, passo curto: passo grande ali era uma peneira
			vec3 p = eye + d * t;
			float lod = max(log2(t * olho / 3.67), 0.0);
			float den = denso(p, 1.0 - smoothstep(500.0, 1700.0, t), lod);
			if (den > 0.0) {
				// quanto do sol atravessa até aqui
				float som = denso(p + sun * 20.0, 0.0, lod + 0.5) * 26.0 + denso(p + sun * 62.0, 0.0, lod + 1.0) * 62.0;
				float od = som * 0.020;
				float sol = max(exp(-od), exp(-od * 0.25) * 0.36) * mix(0.72, 1.0, den) * gomo * (1.0 - 0.55 * chuva * (1.0 - smoothstep(-40.0, 330.0, p.y)));
				// relevo da barriga: sem isto a nuvem de tempestade, vista de baixo, era uma chapa cinza
				if (rel < 0.0) {
					vec3 q = p + vec3(off.x, -idade, off.y);
					chuva = smoothstep(0.26, 0.62, textureLod(tempo, (p.xz + off) / SPAN, 0.0).g + clima.g);
					rel = mix(1.0, rel, 0.25 + 0.75 * chuva);
					// gomo por gomo: de perto a nuvem tem crista clara e fresta azul, e é isso que o olho segue quando ele voa por cima
					float go = textureLod(ruido, q / 118.0, lod + 1.0).g * 0.6 + textureLod(ruido, q / 47.0, lod + 2.3).g * 0.4;
					gomo = mix(1.0, 0.52 + 0.80 * smoothstep(0.30, 0.68, go), 1.0 - smoothstep(700.0, 2600.0, t));
					rel = 0.60 + 0.80 * smoothstep(0.25, 0.75, textureLod(ruido, q / vec3(420.0, 320.0, 420.0), 0.0).r);
				}
				// nuvem de chuva é grossa: a luz não chega embaixo. Barriga de chumbo, topo claro
				float ceu = rel * mix(1.0, gomo, 0.45) * mix(1.0, mix(0.40, 1.0, smoothstep(-40.0, 330.0, p.y)), chuva) * mix(0.74, 1.0, smoothstep(-30.0, 130.0, p.y)) * mix(1.0, 0.92, den);
				float ab = 1.0 - exp(-den * 0.055 * dt);
				ab *= 1.0 - smoothstep(LONGE * 0.62, LONGE, t);
				float en = ab * tr;
				o += vec4(sol, sqrt(t / 14000.0), ceu, 1.0) * en;
				tr -= en;
				pula = 1.0;
			} else {
				pula = min(pula + 0.35, 2.0);
			}
			t += dt * pula;
		}
	}
	if (!por_cima && g.x > 0.0) o += vec4(0.92, sqrt(g.y / 14000.0), 1.0, 1.0) * g.x * tr;
	if (metade) {
		if (memoria > 0.0) {
			// o céu da volta passada, posto no lugar de agora: o grão some na soma e a troca não aparece
			vec3 dc = meia_volta(uv);
			// a distância já somada das voltas passadas é lisa; a de uma volta só rasgava a beirada
			vec4 h = textureLod(antes, uv + ponto * vec2(1.5, 0.5), 0.0) + textureLod(antes, uv - ponto * vec2(1.5, 0.5), 0.0) + textureLod(antes, uv + ponto * vec2(-0.5, 1.5), 0.0) + textureLod(antes, uv + ponto * vec2(0.5, -1.5), 0.0);
			float r = h.a > 0.08 ? h.g / h.a : (o.a > 0.02 ? o.g / o.a : 0.6);
			vec3 v = dc * max(r * r * 14000.0, 220.0) + anda;
			if (v.y > 0.0) o = mix(textureLod(antes, meia(v), 0.0), o, 0.26);
		}
	} else if (memoria > 0.0) {
		vec3 dc = normalize(cam * vec3((uv * 2.0 - 1.0) * vec2(1.0, -1.0) * lens, -1.0));      // o centro do ponto, sem o tiquinho para o lado
		float r = o.a > 0.02 ? o.g / o.a : 0.6;
		if (o.a <= 0.02) {
			// céu vazio agora: se antes havia nuvem aqui, a distância que vale é a dela. Sem isto ela deixava um borrão para trás
			vec3 v0 = transpose(cam_a) * dc;
			vec4 h = textureLod(antes, v0.xy / max(-v0.z, 0.03) / lens_a * vec2(0.5, -0.5) + 0.5, 0.0);
			if (h.a > 0.02) r = h.g / h.a;
		}
		float perto = r * r * 14000.0;
		r = max(perto, 220.0);
		vec3 vp = transpose(cam_a) * (dc * r + anda);
		vec2 u = vp.xy / max(-vp.z, 0.03) / lens_a * vec2(0.5, -0.5) + 0.5;
		if (vp.z < 0.0 && u.x > 0.0 && u.x < 1.0 && u.y > 0.0 && u.y < 1.0) {
			// de perto e andando a nuvem muda de verdade: aí vale mais o que se vê agora
			float novo = mix(0.12, 0.58, smoothstep(0.006, 0.16, length(anda) / max(perto, 30.0)));
			o = mix(textureLod(antes, u, 0.0), o, novo);
		} else {
			// parte do céu que acabou de entrar na vista: começa da cúpula em vez de grão puro
			o = mix(textureLod(cupula, dobra(dc), 0.0), o, 0.5);
		}
	}
	// nuvem de verdade sempre tem luz do céu. Sem ela é dado estragado (a imagem trocou de tamanho no meio da conta):
	// na tela virava um clarão amarelo gigante, e a memória o guardava para sempre
	if (!(o.b >= o.a * 0.05)) o = vec4(0.0);
	COLOR = clamp(o + (gr - 0.5) / 255.0 * step(0.004, o.a) * 1.0, 0.0, 1.0);
}
