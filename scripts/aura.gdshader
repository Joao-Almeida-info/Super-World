shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.85, 0.2, 1.0);
uniform float phase = 0.0;
varying float h;
varying float ang;

float flame(float a, float y, float t) {
	return sin(a * 4.0 + sin(y * 5.0 - t * 6.0) * 1.3) * 0.5
		+ sin(a * 7.0 - y * 8.0 + t * 9.0) * 0.3
		+ sin(a * 11.0 + y * 13.0 - t * 15.0) * 0.2;
}

void vertex() {
	h = clamp(VERTEX.y / 3.0 + 0.5, 0.0, 1.0);
	ang = atan(VERTEX.z, VERTEX.x);
	float t = TIME + phase;
	// chama: bojo embaixo que fecha em ponta
	float body = (0.55 + 0.45 * sin(min(h * 3.4, 1.5708))) * pow(1.0 - h, 0.62);
	float r = body * (1.05 + flame(ang, h, t) * 0.16);
	vec2 n = normalize(VERTEX.xz);
	VERTEX.xz = n * r;
	VERTEX.x += sin(t * 9.0 + h * 5.0) * 0.12 * h * h;
	VERTEX.y += (0.5 + 0.5 * flame(ang, h, t)) * h * 0.55;
	NORMAL = normalize(vec3(n.x, 0.45, n.y));
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = pow(1.0 - facing, 1.4);
	float t = TIME + phase;
	// línguas que sobem pela superfície
	float lick = sin(ang * 6.0 + sin(h * 9.0 - t * 11.0) * 1.6 + h * 3.0) * 0.5 + 0.5;
	lick *= sin(h * 14.0 - t * 16.0 + ang * 3.0) * 0.35 + 0.65;
	float fade = smoothstep(0.0, 0.08, h) * smoothstep(1.0, 0.45, h);
	float glow = rim * 1.0 + smoothstep(0.45, 1.0, lick) * 0.5 + 0.14;
	ALBEDO = mix(color.rgb, vec3(1.0, 0.98, 0.88), clamp(rim * 0.55 + lick * 0.1, 0.0, 0.5));
	ALPHA = clamp(glow * fade, 0.0, 0.85);
}
