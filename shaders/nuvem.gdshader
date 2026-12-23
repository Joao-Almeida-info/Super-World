shader_type spatial;
// novelos de nuvem para atravessar voando: fofos, acesos do lado do sol
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.66, 0.74, 0.90);
uniform vec3 back : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform float power = 1.0;
uniform float reach = 1500.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 ctr;
varying float seed;
varying float d;
varying vec3 rgt;
varying vec3 upv;
void vertex() {
	ctr = MODEL_MATRIX[3].xyz;
	seed = INSTANCE_CUSTOM.x;
	float s = length(MODEL_MATRIX[0].xyz);
	rgt = INV_VIEW_MATRIX[0].xyz;
	upv = INV_VIEW_MATRIX[1].xyz;
	vec3 w = ctr + (rgt * VERTEX.x + upv * VERTEX.y * 0.62) * s;
	d = length(CAMERA_POSITION_WORLD - ctr) / s;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float n = texture(grain, UV * 0.55 + vec2(seed * 7.3, seed * 3.1) + TIME * 0.0016).r;
	float n2 = texture(grain, UV * 1.5 + vec2(seed * 2.7, -seed * 5.9) - TIME * 0.0022).r;
	float r = length(q * vec2(1.0, 1.12)) + (n - 0.5) * 1.05 + (n2 - 0.5) * 0.36;
	float a = 1.0 - smoothstep(0.52, 0.74, r);
	vec3 nor = normalize(rgt * q.x - upv * q.y + INV_VIEW_MATRIX[2].xyz * 0.55 + (n - 0.5) * 1.2);
	float l = smoothstep(-0.12, 0.46, dot(nor, sun_dir) * 0.65 + nor.y * 0.35);
	vec3 c = mix(shade, lit, l);
	float cam = length(CAMERA_POSITION_WORLD - ctr);
	c = mix(c, back, smoothstep(reach * 0.35, reach, cam) * 0.75);
	ALBEDO = c;
	// de dentro ela se abre em vez de tapar a tela
	ALPHA = a * 0.90 * smoothstep(0.10, 0.62, d) * (1.0 - smoothstep(reach * 0.72, reach, cam)) * power;
}
