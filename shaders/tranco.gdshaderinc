// TRANCO: pancada no chão, explosão ou batida no tronco sacode o que está em volta; a onda chega depois em quem está longe e morre sozinha
uniform vec4 tranco[2];        // lugar e alcance
uniform vec2 tranco_f[2];      // força e há quanto tempo
vec3 sacode(vec3 o) {
	vec3 r = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		if (tranco_f[i].x > 0.001) {
			vec3 d = o - tranco[i].xyz;
			float l = length(d.xz);
			float t = tranco_f[i].y - l * 0.025;
			if (t > 0.0 && l < tranco[i].w && abs(d.y) < 30.0) r += normalize(vec3(d.x, 0.0, d.z) + 0.001) * tranco_f[i].x * smoothstep(tranco[i].w, 0.0, l) * exp(-t * 2.3) * sin(t * 12.0 + 0.9);
		}
	}
	return r;
}
