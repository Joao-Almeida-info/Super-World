shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, skip_vertex_transform;
// espinhos e gotas grossas de tinta que saltam quando o risco se abre
uniform float idade = -1.0;        // conta a partir da abertura
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.15);
varying float quente;
void vertex() {
	// custom: atraso, tipo (0 espinho, 1 gota), sorteio, queda
	float d = idade - INSTANCE_CUSTOM.x;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 y = MODEL_MATRIX[1].xyz;
	float s;
	vec3 p;
	if (INSTANCE_CUSTOM.y < 0.5) {
		s = 1.0 - pow(1.0 - clamp(d / 0.09, 0.0, 1.0), 3.0);
		s *= 1.0 - smoothstep(0.32, 0.62, d);
		s *= smoothstep(2.6, 5.2, length(CAMERA_POSITION_WORLD - o));      // nunca espeta a lente
		p = o + (MODEL_MATRIX * vec4(VERTEX.x * s, VERTEX.y * mix(0.2, 1.0, s) * step(0.001, s), VERTEX.z * s, 0.0)).xyz;
		quente = smoothstep(0.55, 1.0, VERTEX.y);
	} else {
		float q = max(d, 0.0);
		s = step(0.0, d) * (1.0 - smoothstep(0.35, 0.95, d));
		vec3 c = o + y * q * exp(-q * 1.2) + vec3(0.0, -5.5, 0.0) * q * q * INSTANCE_CUSTOM.w;
		float t = 0.10 + 0.16 * INSTANCE_CUSTOM.z;
		vec3 v = VERTEX; v.y -= 0.5;
		p = c + v * vec3(1.0, 0.8, 1.0) * t * s * 2.2;
		quente = smoothstep(0.2, 0.5, v.y) * 0.8;
	}
	if (s <= 0.001) p = vec3(0.0, -9000.0, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float r = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(vec3(0.006, 0.004, 0.010), cor, clamp(smoothstep(0.70, 0.95, r) + quente * 0.85, 0.0, 1.0));
}
