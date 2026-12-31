shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// O QUE SAI DAS ESPADAS (`poder.gd`): coisas de verdade, com volume, pintadas a nanquim. Tom chapado em três degraus, contorno grosso
// de pincel onde a forma vira, e uma cor só. Cada instância nasce na sua hora (INSTANCE_CUSTOM.x) e tem a sua sorte (.y).
uniform vec3 cor : source_color = vec3(0.5, 0.9, 1.0);
uniform int modo = 0;          // 0 gelo 1 água 2 fogo 3 pedra 4 bronze 5 folha 6 vento
uniform float tempo = 0.0;
uniform float cresce = 0.16;   // segundos até ficar inteira
uniform float some = 0.0;      // 0 a 1: gasta como tinta seca
uniform float em_pe = 1.0;     // 1: nasce de baixo para cima; 0: cresce por igual
const vec3 TINTA = vec3(0.012, 0.010, 0.020);
const vec3 PAPEL = vec3(0.95, 0.90, 0.78);
varying vec3 op;
varying float sorte;
varying float idade;
varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.3183, 0.3678) + 0.1); p *= 17.0; return fract(p.x * p.y * (p.x + p.y)); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	op = VERTEX;
	sorte = INSTANCE_CUSTOM.y;
	idade = tempo - INSTANCE_CUSTOM.x;
	float k = clamp(idade / cresce, 0.0, 1.0);
	float e = 1.0 - pow(1.0 - k, 3.0);
	e *= 1.0 + 0.22 * sin(k * 3.1416);           // passa do ponto e assenta
	if (idade < 0.0) e = 0.0;
	if (modo == 2) {
		// fogo: a língua dança mais quanto mais alto
		float y = VERTEX.y;
		VERTEX.x += sin(idade * 11.0 + y * 4.0 + sorte * 6.3) * 0.13 * y;
		VERTEX.z += cos(idade * 9.0 + y * 3.0 + sorte * 9.1) * 0.11 * y;
		VERTEX.y *= 0.80 + 0.20 * sin(idade * 13.0 + sorte * 20.0);
	}
	if (modo == 9) {
		// pingo: voa para onde foi jogado, perde força e cai
		mat3 mm = mat3(MODEL_MATRIX);
		vec3 rumo = normalize(mm[1]);
		vec3 anda = rumo * (1.0 - exp(-idade * 7.0)) * (0.55 + 0.75 * sorte) + vec3(0.0, -4.2, 0.0) * idade * idade;
		VERTEX += inverse(mm) * anda;
		e = 1.0;
	}
	if (modo != 9) {
		if (em_pe > 0.5) VERTEX *= vec3(mix(0.35, 1.0, e), e, mix(0.35, 1.0, e));
		else VERTEX *= e;
	}
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 nn = normalize(wn) * (FRONT_FACING ? 1.0 : -1.0);
	float luz = dot(nn, normalize(vec3(0.35, 0.80, 0.45))) * 0.5 + 0.5;
	float perfil = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float gr = n(op.xy * 7.0 + op.z * 5.0 + sorte * 31.0);
	luz += (gr - 0.5) * (modo == 4 ? 0.05 : 0.22);             // a mão não pinta reto
	vec3 c; float vive = 1.0;
	if (modo == 0) {
		vec3 az = cor * vec3(0.55, 0.82, 1.0);
		c = luz > 0.74 ? mix(cor, vec3(1.0), 0.65) : (luz > 0.50 ? az : (luz > 0.32 ? az * 0.62 : az * 0.30 + TINTA));
		// planos internos do cristal: riscos claros que atravessam
		c = mix(c, vec3(0.97, 1.0, 1.0), smoothstep(0.70, 0.76, n(vec2(op.x * 3.0 + op.y * 5.0, op.y * 1.5 - op.x * 9.0) + sorte * 9.0)) * 0.55);
	} else if (modo == 1) {
		// uv.x ao longo da crista, uv.y subindo pela onda até a ponta que dobra. As linhas sobem com a água
		float ond = (n(vec2(UV.x * 5.0, UV.y * 2.5 - tempo * 1.8)) - 0.5) * 2.6;
		float veio = UV.x * 11.0 + sin(UV.y * 4.0 + UV.x * 6.0) * 0.9 + ond;
		float f = abs(fract(veio) - 0.5) * 2.0, larga = h(vec2(floor(veio), 4.0));
		c = mix(cor * 0.34, cor * 0.62, smoothstep(0.30, 0.36, f));
		c = mix(c, cor * 0.95, smoothstep(0.62 + larga * 0.2, 0.66 + larga * 0.2, f));
		c = mix(c, TINTA + cor * 0.10, smoothstep(0.05, 0.02, f) * step(0.35, larga));
		// espuma: garras brancas que escorrem da crista, dos dois lados
		float gar = UV.y + pow(0.5 + 0.5 * sin(UV.x * 60.0 + sin(UV.x * 13.0) * 4.0), 2.0) * 0.17 + pow(0.5 + 0.5 * sin(UV.x * 143.0 + 2.0), 2.0) * 0.07 + (n(vec2(UV.x * 40.0, UV.y * 9.0 - tempo * 3.0)) - 0.5) * 0.12;
		float esp = smoothstep(0.545, 0.56, gar);
		c = mix(c, TINTA, smoothstep(0.515, 0.525, gar) * (1.0 - esp));
		c = mix(c, PAPEL, esp);
		c = mix(c, cor * 0.75, esp * smoothstep(0.62, 0.66, n(vec2(UV.x * 44.0, UV.y * 13.0 - tempo * 2.0))));
		perfil *= 0.6;
	} else if (modo == 2) {
		float q = op.y + (n(vec2(op.x * 5.0 + sorte * 20.0, op.y * 4.0 - tempo * 7.0)) - 0.5) * 0.7;
		c = q < 0.16 ? vec3(1.0, 0.96, 0.78) : (q < 0.36 ? vec3(1.0, 0.76, 0.22) : (q < 0.68 ? cor : cor * vec3(0.55, 0.28, 0.30)));
		c = mix(c, vec3(0.05, 0.02, 0.02), smoothstep(0.92, 0.96, q));
		vive = step(q, 1.10);
		perfil *= 0.55;
	} else if (modo == 3) {
		c = luz > 0.66 ? vec3(0.64, 0.58, 0.50) : (luz > 0.40 ? vec3(0.36, 0.32, 0.30) : vec3(0.12, 0.10, 0.11));
		c = mix(c, TINTA, smoothstep(0.62, 0.68, n(op.xy * vec2(9.0, 2.5) + sorte * 13.0)) * 0.8);
		float bri = smoothstep(0.045, 0.0, abs(n(op.xy * 3.1 + op.z * 2.0 + sorte * 5.0) - 0.5));
		c = mix(c, cor * 1.15, bri * smoothstep(1.1, 0.1, idade) * smoothstep(0.75, 0.2, op.y));
	} else if (modo == 4) {
		// bronze: brilho de metal em faixas, pátina verde nos cantos
		float m = fract(luz * 2.3 + 0.1);
		c = m > 0.72 ? mix(cor, vec3(1.0), 0.45) : (m > 0.34 ? cor * 0.80 : cor * vec3(0.42, 0.34, 0.30));
		c = mix(c, vec3(0.20, 0.42, 0.36), smoothstep(0.70, 0.78, n(vec2(atan(op.z, op.x) * 3.0, op.y * 2.2))) * 0.55);
	} else if (modo == 5) {
		c = luz > 0.52 ? mix(cor, PAPEL, 0.25) : cor * 0.55;
		c = mix(c, TINTA, smoothstep(0.022, 0.010, abs(op.x)) * 0.7);
		perfil = 0.0;
	} else if (modo == 8) {
		// estalo: papel branco no miolo, a cor no corpo, tinta na ponta
		float q = op.y + (gr - 0.5) * 0.30;
		c = q < 0.34 ? PAPEL : (q < 0.68 ? cor : TINTA);
		c = mix(c, PAPEL, smoothstep(0.70, 0.76, n(vec2(op.x * 22.0 + sorte * 9.0, op.y * 2.0))) * step(q, 0.68) * 0.8);
		perfil *= 0.92;
	} else if (modo == 9) {
		c = sorte > 0.55 ? TINTA : cor;
		perfil *= 0.6;
	} else if (modo == 7) {
		// aro de som
		c = mix(cor, PAPEL, 0.55);
		perfil = 0.0;
		vive = step(0.22, n(vec2(atan(op.z, op.x) * 4.0 + sorte * 9.0, idade * 3.0)));
	} else {
		// vento: fita de pincel, uv.x ao longo, uv.y de lado. O pincel anda e o rabo seca
		float cab = fract(UV.x - tempo * 1.1 + sorte);
		float seco = n(vec2(UV.x * 9.0, UV.y * 7.0 + sorte * 11.0));
		vive = step(cab, 0.40 + seco * 0.42) * step(abs(UV.y - 0.5), 0.5 * smoothstep(0.0, 0.10, cab) * (1.0 - cab * 0.7));
		c = mix(PAPEL, cor, smoothstep(0.25, 0.60, cab));
		c = mix(c, TINTA, step(0.32, abs(UV.y - 0.5)) * 0.85);
		perfil = 0.0;
	}
	c = mix(c, TINTA, smoothstep(0.70, 0.80, perfil + (gr - 0.5) * 0.12) * 0.92);
	c = mix(c, vec3(1.0), exp(-max(idade, 0.0) * 22.0) * 0.55);
	float gasto = n(op.xy * 5.0 + op.zx * 3.0 + sorte * 17.0) * 0.7 + gr * 0.3;
	if (vive < 0.5 || idade < 0.0 || gasto < some * 1.05 - 0.02) discard;
	c = mix(c, PAPEL, smoothstep(some * 1.05 + 0.10, some * 1.05, gasto) * step(0.01, some));
	ALBEDO = c;
}
