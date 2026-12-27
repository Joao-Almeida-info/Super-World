shader_type spatial;
// Gota, vapor e fumaça: cada cartão sabe sozinho quando nasce, para onde vai e quando some.
// Não usa cor de vértice nem de cópia: há celular que entrega essas duas estragadas (saía amarelo e verde puro).
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D pinta : filter_linear_mipmap, repeat_disable;
uniform vec3 cor : source_color = vec3(1.0);
uniform float opaco = 1.0;
uniform float agora = 0.0;
uniform float vida = 1.0;
uniform float entra = 0.0;             // parte da vida em que ela aparece
uniform float estoura = 0.0;           // 1: todas nascem quase juntas, uma vez só
uniform vec3 caixa = vec3(0.0);
uniform vec2 vel = vec2(1.0, 2.0);
uniform vec2 porte = vec2(1.0);
uniform vec3 cresce = vec3(1.0);       // tamanho ao nascer, no terço e no fim
uniform float abre = 0.3;              // meio ângulo do leque, em radianos
uniform vec3 peso = vec3(0.0, -9.8, 0.0);
uniform float freia = 0.0;
uniform float tam = 1.0;
uniform highp vec4 onde[16];           // de onde saiu quem tem essa idade (no espaço do nó) e com que força
uniform highp vec4 rumo[16];           // para que lado; w guarda a velocidade extra
uniform float passo = 0.08;
uniform float resto = 0.0;
varying float alfa;
float sorte(float a, float b) { return fract(sin(a * 91.7 + b * 47.3) * 437.585); }
void vertex() {
	highp float t = agora / vida + UV2.x;
	float volta = floor(t);
	float id = fract(t) * vida;
	if (estoura > 0.5) { volta = 0.0; id = agora - UV2.x * vida * 0.08; }
	float q = id / vida;
	float a = sorte(VERTEX.x, volta), b = sorte(VERTEX.y, volta + 3.0), c = sorte(VERTEX.z, volta + 7.0), d = sorte(UV2.y, volta + 5.0);
	float e = sorte(VERTEX.x + VERTEX.y, volta + 2.0), f = sorte(VERTEX.y + VERTEX.z, volta + 9.0);
	vec4 o = onde[0], r = rumo[0];
	if (id > 0.0 && estoura < 0.5) {
		float s = id < resto ? id / max(resto, 0.001) : 1.0 + (id - resto) / passo;
		int i = int(clamp(floor(s), 0.0, 14.0));
		float k = clamp(s - float(i), 0.0, 1.0);
		o = mix(onde[i], onde[i + 1], k);
		r = mix(rumo[i], rumo[i + 1], k);
	}
	vec3 y = normalize(r.xyz + vec3(0.0, 0.0001, 0.0));
	vec3 x = normalize(cross(abs(y.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), y));
	float w = a * 6.2831853, l = abre * sqrt(b);
	vec3 dir = y * cos(l) + (x * cos(w) + cross(y, x) * sin(w)) * sin(l);
	float v = mix(vel.x, vel.y, c) * max(r.w, 0.0);
	float anda = freia > 0.0 ? min(id, v / freia) : id;
	vec3 p = o.xyz + (vec3(d, e, f) * 2.0 - 1.0) * caixa + dir * (v * anda - 0.5 * freia * anda * anda) + peso * id * id * 0.5;
	bool viva = id > 0.0 && q < 1.0 && o.w > 0.02;
	float g = tam * mix(porte.x, porte.y, e) * (q < 0.35 ? mix(cresce.x, cresce.y, q / 0.35) : mix(cresce.y, cresce.z, (q - 0.35) / 0.65));
	if (!viva) g = 0.0;
	float gira = f * 6.2831853;
	vec2 m = (UV - 0.5) * g;
	m = vec2(m.x * cos(gira) - m.y * sin(gira), m.x * sin(gira) + m.y * cos(gira));
	alfa = o.w * (entra > 0.0 ? smoothstep(0.0, entra, q) : 1.0) * (1.0 - max(q - entra, 0.0) / (1.0 - entra));
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + p, 1.0)).xyz + vec3(m, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	ALBEDO = cor;
	ALPHA = texture(pinta, UV).a * alfa * opaco;
}
