shader_type spatial;
// põe o volume de vapor na cena: cor do sol e do céu, borda que acende contra a luz, e profundidade para montanha passar na frente
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform sampler2D volume : filter_linear, repeat_disable;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.66, 0.74, 0.90);
uniform vec3 back : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform mat3 cam;           // câmera de quando o volume foi calculado: virar a cabeça não arrasta a nuvem
uniform vec2 lens;
uniform vec2 pixel;
uniform float power = 1.0;
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 view = normalize(v.xyz / v.w);
	vec3 d = normalize(mat3(INV_VIEW_MATRIX) * view);
	vec3 o = transpose(cam) * d;
	vec2 u = o.xy / max(-o.z, 0.05) / lens * vec2(0.5, -0.5) + 0.5;
	u = clamp(u, vec2(0.002), vec2(0.998));
	// quatro toques em volta do ponto: desfazem o grão 2x2 da conta e o degrau da baixa resolução
	if (textureLod(volume, u, 0.0).a < 0.003) discard;       // céu limpo sai na hora
	vec2 m = pixel * 0.5;
	vec4 t = (texture(volume, u + m) + texture(volume, u - m) + texture(volume, u + m * vec2(1.0, -1.0)) + texture(volume, u + m * vec2(-1.0, 1.0))) * 0.25;
	if (t.a < 0.006) discard;
	vec3 q = t.rgb / t.a;
	float far = q.g * q.g * 14000.0;
	float s = dot(d, sun_dir);
	float frente = pow(max(s, 0.0), 6.0);
	float sol = q.r * (0.80 + 0.22 * s * s);
	vec3 c = shade * q.b * 0.94 + lit * sol * 0.40;
	c += lit * frente * (1.0 - smoothstep(0.10, 0.90, t.a)) * 0.75;      // beirada fina contra o sol
	c = mix(c, back, smoothstep(900.0, 5600.0, far) * 0.72);
	ALBEDO = min(c, vec3(1.08));
	ALPHA = smoothstep(0.0, 1.0, t.a * 1.04) * 0.35 + t.a * 0.65;
	ALPHA *= power;
	vec4 k = PROJECTION_MATRIX * vec4(view * (max(far, 1.0) / 1.0), 1.0);
	DEPTH = k.z / k.w * 0.5 + 0.5;
}
