shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 color : source_color = vec3(0.1, 0.45, 0.7);
uniform vec3 sky : source_color = vec3(0.7, 0.85, 1.0);
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.4);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform vec2 offset;
uniform float calm = 0.0;    // visto do alto: o grão sossega
uniform float fancy = 0.0;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 wv;
void vertex() { wv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 w = wv.xz + offset;
	float a = mix(texture(grain, w * 0.013 + TIME * 0.008).r, 0.53, calm);
	float b = mix(texture(grain, w * 0.017 - TIME * 0.006).r, 0.53, calm);
	float line = step(0.035, abs(a - b));
	vec3 c = mix(min(color * 1.7 + 0.15, vec3(1.0)), color, line);
	if (fancy > 0.5) {
		vec3 v = normalize(CAMERA_POSITION_WORLD - wv);
		vec2 t = vec2(texture(grain, w * 0.05 + vec2(TIME * 0.03, 0.0)).r, texture(grain, w * 0.05 + vec2(0.37, TIME * 0.026)).r) - 0.5;
		vec3 n = normalize(vec3(t.x * 0.42, 1.0, t.y * 0.42));
		float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
		c = mix(mix(c, color * 1.25 + vec3(0.0, 0.05, 0.05), 0.35), sky, clamp(f * 0.85, 0.0, 0.8));
		float sp = pow(max(dot(n, normalize(v + sun_dir)), 0.0), 190.0);
		c += sun_color * smoothstep(0.25, 0.6, sp) * 0.9;
	}
	ALBEDO = c;
	ALPHA = 0.88;
}
