shader_type spatial;
// as moitas espalhadas pelo mapa: o mesmo fio, com a sombra de nuvem do lugar delas
render_mode specular_disabled, ambient_light_disabled, cull_disabled, shadows_disabled, skip_vertex_transform;
#define SOLTA
#include "res://shaders/fio.gdshaderinc"
