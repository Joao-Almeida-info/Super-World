shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_always;
// O CORTE GROSSO: um corpo de fios, não uma folha. uv.x ao longo, uv.y do fio de fora (0) ao de dentro (1); uv2.x que parte é (0 corpo, 1 fio solto, 2 clarão)
uniform float idade = 0.0;         // 0 a 1
uniform float nasce = 1.0;         // 0 a 1: corre no sentido do golpe
uniform float some = 0.0;
uniform float semente = 0.0;
uniform vec3 cor : source_color = vec3(1.0, 0.13, 0.16);
uniform vec3 cor2 : source_color = vec3(0.32, 0.10, 0.75);
float h1(float x) { return fract(sin(x * 91.345 + semente) * 4375.5453); }
float n1(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h1(i), h1(i + 1.0), f); }
void fragment() {
	float u = UV.x, v = UV.y;
	float corre = smoothstep(nasce * 1.15, nasce * 1.15 - 0.06, u);
	vec3 nn = normalize(NORMAL);
	float de_lado = 1.0 - abs(dot(nn, normalize(VIEW)));
	vec3 c; float a = 1.0;
	// na hora de sumir ele se desfia: cada fio morre no seu tempo, da cauda para a ponta
	float fio_id = floor(v * 26.0 + n1(u * 3.0) * 1.6);
	float vida = h1(fio_id * 3.1 + floor(UV2.y * 60.0 + 0.5) * 0.37) * 0.55 + u * 0.35 + 0.08;
	float morre = smoothstep(some * 1.05, some * 1.05 - 0.04, 1.0 - vida) ;
	morre = 1.0 - step(vida, some * 1.02);
	float queima = smoothstep(some * 1.02 + 0.16, some * 1.02, vida) * step(0.001, some);
	if (UV2.x > 1.5) {
		// clarão em volta do fio de fora: só soma luz
		float k = pow(1.0 - v, 2.2);
		c = mix(cor, vec3(1.0, 0.85, 0.8), k * k * 0.5) * k * 0.95;
		a = 0.0;
		float sai = (1.0 - smoothstep(0.35, 0.95, some)) * corre * smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.90, u);
		ALBEDO = c * sai; ALPHA = 0.0;
	} else {
		float x = v + (n1(u * 2.3 + UV2.y * 9.0) - 0.5) * 0.10;
		// base: quase preta, com largas faixas da segunda cor
		c = mix(vec3(0.008, 0.002, 0.018), cor2 * 0.22, n1(x * 7.0 + 2.0));
		float f2 = abs(fract(x * 6.0 + 0.2) - 0.5);
		float forte = step(0.45, h1(floor(x * 6.0 + 0.2)));
		c = mix(c, cor2 * 1.05, smoothstep(0.10, 0.05, f2) * forte * smoothstep(0.02, 0.2, u) * smoothstep(0.98, 0.75, u) * 0.95);
		// fios de luz: finos, nítidos, alguns brancos no miolo
		float g = x * 17.0;
		float perto = 1.0 - smoothstep(0.22, 0.65, fwidth(v) * 17.0);      // fio mais fino que um ponto da tela vira tracejado: de longe ele se junta
		float f1 = abs(fract(g) - 0.5), sorte = h1(floor(g) + 40.0);
		float ate = smoothstep(sorte * 0.4, sorte * 0.4 + 0.12, u) * smoothstep(1.0 - sorte * 0.22, 0.80 - sorte * 0.22, u);
		float dentro = smoothstep(0.55, 0.95, v);      // perto da borda de dentro eles se juntam e acendem
		float on = step(0.58 - dentro * 0.45, sorte) * ate;
		c = mix(c, cor, mix(0.45 * dentro, smoothstep(0.17 + dentro * 0.12, 0.07, f1) * on, perto));
		c = mix(c, vec3(1.0, 0.86, 0.76), smoothstep(0.055, 0.015, f1) * on * perto * step(0.74, h1(floor(g) + 80.0)));
		c += cor * 0.30 * dentro;
		// volume: o lado que foge da vista acende
		c += cor * pow(de_lado, 3.0) * 0.75;
		c *= 0.80 + 0.35 * clamp(nn.y * 0.5 + 0.5, 0.0, 1.0);
		// os dois fios
		float borda = max(smoothstep(0.045, 0.0, v), smoothstep(0.965, 1.0, v));
		c = mix(c, vec3(1.0, 0.90, 0.84), borda);
		c = mix(c, cor * 1.1, smoothstep(0.10, 0.045, v) * (1.0 - borda) * 0.85);
		if (UV2.x > 0.5) c = mix(cor * 0.9, vec3(1.0, 0.90, 0.80), step(0.62, h1(floor(UV2.y * 60.0 + 0.5))) * smoothstep(0.1, 0.4, u) * smoothstep(1.0, 0.7, u));
		c = mix(c, vec3(1.0, 0.8, 0.6) , queima * 0.8);
		c = mix(c, vec3(1.0), exp(-idade * 40.0) * 0.6);
		a = corre * morre;
		if (a < 0.02) discard;
		ALBEDO = c * a; ALPHA = a;
	}
}
