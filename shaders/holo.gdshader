shader_type spatial;
// O MENU NO AR: folha curva de luz. Nasce de um risco que desce com a mão, abre para os lados, e ondula onde o dedo encosta.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D tela : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 cor : source_color = vec3(1.0, 0.75, 0.35);
uniform float abre = 0.0;          // 0 nada, 0.35 o risco inteiro, 1 aberto
uniform float tempo = 0.0;
uniform vec2 toque = vec2(-9.0);
uniform float toque_t = 9.0;
uniform float aperta = 0.0;        // dedo encostado agora
uniform float asp = 1.45;
uniform float brilho = 1.0;        // de noite a folha branca baixa, senão cega
float h(float x) { return fract(sin(x * 91.7) * 43758.5); }
void fragment() {
	vec2 uv = UV;
	float a2 = smoothstep(0.35, 1.0, abre);
	float solto = 1.0 - a2;
	// enquanto abre, as linhas chegam fora do lugar
	uv.x += (h(floor(uv.y * 46.0) + floor(tempo * 24.0)) - 0.5) * 0.10 * solto * solto;
	float meia = max(0.004, 0.5 * a2);
	float fora = abs(uv.x - 0.5) - meia;
	float desce = smoothstep(0.0, 0.35, abre);
	if (fora > 0.006 || uv.y > desce + 0.002) discard;
	vec2 d = (uv - toque) * vec2(asp, 1.0);
	float r = length(d);
	float onda = toque_t * 0.85;
	float anel = exp(-pow((r - onda) / 0.018, 2.0)) * exp(-toque_t * 4.5) * step(toque_t, 1.2);
	uv -= d / max(r, 0.01) * anel * 0.010 / vec2(asp, 1.0);
	vec4 c = texture(tela, clamp(uv, 0.0, 1.0));
	c.rgb /= max(c.a, 0.004);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	// o vidro: quase nada no meio, mais claro na beira
	vec2 e = min(uv, 1.0 - uv) * vec2(asp, 1.0);
	float bor = min(e.x, e.y);
	float beira = exp(-bor * 90.0) + 0.35 * exp(-bor * 16.0);
	float quad = step(0.965, fract(uv.x * asp * 17.0)) + step(0.965, fract(uv.y * 17.0));
	vec3 vidro = cor * (0.35 + beira * 1.3 + quad * 0.20);
	float av = 0.07 + beira * 0.55 + quad * 0.05;
	float at = c.a * mix(0.98, 0.93, smoothstep(0.3, 0.9, lum));
	vec3 col = mix(vidro, c.rgb * mix(vec3(1.0), 0.97 + cor * 0.06, 0.6) * brilho, at);
	float al = max(av, at + av * (1.0 - at));
	// varredura fina, e uma faixa clara que sobe devagar
	// de longe as linhas somem, em vez de brigar com os pontos da tela
	float fw = fwidth(uv.y) * 90.0;
	float ln = 1.0 - 0.035 * (0.5 + 0.5 * sin(uv.y * 565.0)) * smoothstep(0.5, 0.22, fw);
	float faixa = exp(-pow((fract(uv.y + tempo * 0.11) - 0.5) * 16.0, 2.0)) * 0.045;
	col = col * ln + cor * faixa;
	// o dedo: clarão no ponto e o anel que sai dele
	col += cor * (anel * 1.5 + aperta * (exp(-r * r * 2600.0) * 1.6 + exp(-r * 22.0) * 0.30));
	al = max(al, clamp(anel + aperta * exp(-r * 40.0), 0.0, 1.0));
	// a ponta que ainda está abrindo é luz pura
	float ponta = exp(-pow(fora / 0.012, 2.0)) * solto + exp(-pow((uv.y - desce) / 0.02, 2.0)) * step(abre, 0.36);
	col = mix(col, cor * 1.5 + 0.35, clamp(ponta, 0.0, 1.0));
	al = max(al, clamp(ponta, 0.0, 1.0));
	if (FRONT_FACING) { col = mix(col, cor * lum, 0.6); al *= 0.55; }
	ALBEDO = col;
	ALPHA = clamp(al, 0.0, 1.0);
}
