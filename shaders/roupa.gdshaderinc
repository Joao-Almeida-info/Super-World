// roupa como peça separada (feita em tools/costura.py): a folga já está na malha.
// UV.x distância até a barra, UV.y folga em metros, UV2 e COLOR.g posição de repouso, COLOR.r dobra, COLOR.b tipo de peça, COLOR.a 0 no avesso
uniform vec3 pull = vec3(0.0, -1.0, 0.0); // para onde o pano é puxado, no espaço do modelo
uniform float wind = 0.0;
uniform float gust = 0.0; // fase acumulada das ondas
uniform float bulk = 0.0;
#include "res://shaders/bulk.gdshaderinc"
void drape(inout vec3 vert, inout vec3 nor, vec3 q, float ease, float edge, float outer) {
	nor *= outer > 0.5 ? 1.0 : -1.0; // o avesso da barra anda junto com o lado de fora
	float so = shape_off(q, 0.0);
	if (so < 0.0) so *= q.y > 1.2 && abs(q.x) > 0.17 ? 0.15 : 0.86;   // a manga não pode virar do avesso
	vert += nor * (bulk * bulk_mask(q, 0.0) + so);
	float len = max(length(pull), 0.001);
	vec3 dir = pull / len;
	float along = dot(nor, dir);
	// o tubo inteiro escorrega dentro da folga: encosta de um lado, pende do outro
	float free = 1.0 + 0.5 * smoothstep(0.08, 0.0, edge);
	vert += dir * min(len, 1.2) * ease * mix(0.12, 0.72, abs(along)) * (along > 0.0 ? free : 0.5);
	// ondas que correm pelo pano com o vento
	float w = min(wind, 2.0);
	float ph = q.y * 30.0 + q.x * 24.0 + q.z * 20.0;
	float wave = sin(ph + gust * 2.0) + 0.5 * sin(ph * 1.7 + gust * 3.0);
	vert += nor * wave * ease * 0.10 * w * smoothstep(-0.7, 0.5, along);
	nor = normalize(nor + vec3(0.0, wave * 0.12 * w * min(ease * 20.0, 1.0), 0.0)) * (outer > 0.5 ? 1.0 : -1.0);
}
