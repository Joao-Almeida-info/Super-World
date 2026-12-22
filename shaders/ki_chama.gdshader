shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// línguas soltas: nascem em pontos do corpo, sobem (ou ficam para trás no voo), torcem e somem
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 dir = vec3(0.0, 1.0, 0.0);
uniform vec3 body[14];
uniform float power = 0.0;
uniform float reach = 1.0;
varying float life;
varying float rnd;
varying float spark;
varying float behind;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	spark = 1.0;
	float sp = mix(2.6, 1.1, spark) * (0.8 + 0.5 * h1(id + 5.0)) * (0.8 + 0.35 * reach);
	float c = TIME * sp + h1(id) * 7.0;
	float cyc = floor(c);
	life = fract(c);
	rnd = h1(id * 1.7 + cyc * 13.1);
	float r2 = h1(id * 2.3 + cyc * 7.7);
	float r3 = h1(id * 4.1 + cyc * 3.3);
	vec3 base = body[int(rnd * 13.99)];
	vec3 sidev = normalize(cross(dir, abs(dir.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 side2 = cross(dir, sidev);
	float an = r2 * 6.2831 + life * (r3 - 0.5) * 3.0;
	vec3 out1 = sidev * cos(an) + side2 * sin(an);
	float rad = (0.1 + 0.16 * r3) * (1.0 - 0.45 * life) + spark * (0.25 + life * 0.5) * r2;
	float go = mix(0.32, 1.1, spark) * (life * 0.55 + life * life * 0.6) * (0.55 + 0.65 * r2) * (0.6 + 0.75 * reach);
	vec3 pos = base + out1 * rad + dir * go;
	float grow = sin(min(life * 1.25 + 0.12, 1.0) * 3.14159);
	float len = mix(0.62 + 0.55 * r3, 0.07, spark) * (0.7 + 0.5 * reach) * grow * power;
	float wid = mix(0.2 + 0.1 * r2, 0.03, spark) * grow * power;
	vec3 vp = (MODELVIEW_MATRIX * vec4(pos, 1.0)).xyz;
	float mid = min((MODELVIEW_MATRIX * vec4(base, 1.0)).z, (MODELVIEW_MATRIX * vec4(body[3], 1.0)).z + 0.1);
	behind = smoothstep(0.03, -0.1, vp.z - mid); // na frente do corpo quase some
	vec3 ax = normalize((MODELVIEW_MATRIX * vec4(dir + out1 * (0.62 - 0.2 * life), 0.0)).xyz);
	vec3 sd = cross(ax, normalize(vp));
	float sl = length(sd);
	sd = sl > 0.05 ? sd / sl : vec3(1.0, 0.0, 0.0);
	// vista na direção do fluxo, a língua encurta em vez de virar uma placa
	vec3 v = vp + sd * VERTEX.x * wid + ax * VERTEX.y * len;
	VERTEX = v;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	if (spark > 0.5) {
		float d = 1.0 - length(vec2(p.x, p.y * 2.0 - 1.0));
		if (d < 0.0) discard;
		ALBEDO = mix(color, vec3(1.0), 0.75);
		ALPHA = smoothstep(0.0, 0.5, d);
	} else {
		// ponta afiada: larga na base, reta até a agulha, com dentes menores nos lados
		float t = floor(TIME * 16.0) / 16.0;
		float k = 1.0 - p.y;
		float bendx = (h2(vec2(rnd * 9.0, 1.0)) - 0.5) * 0.7 * p.y * p.y + sin(t * 21.0 + rnd * 20.0) * 0.07 * p.y;
		float x = p.x + bendx;
		float teeth = fract(p.y * 2.6 - t * 2.4 + step(0.0, x) * 0.5 + rnd * 3.0);
		float w = 0.8 * pow(k, 1.25) + 0.3 * k * p.y * (1.0 - teeth);
		float d = w - abs(x);
		if (d < 0.0) discard;
		float rel = d / max(w, 0.02);
		ALBEDO = rel < 0.2 ? color * 0.88 : (rel < 0.5 ? mix(color, vec3(1.0), 0.22) : mix(color, vec3(1.0), 0.8));
		ALPHA = (0.95 - 0.6 * life) * smoothstep(0.0, 0.22, p.y) * mix(0.0, 0.95, behind);
	}
}
