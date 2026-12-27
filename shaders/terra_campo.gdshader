shader_type spatial;
// O mesmo chão nos triângulos de campo comum, que são quase todos: metade da conta nem entra
render_mode specular_disabled, ambient_light_disabled;
#define SIMPLES
#include "res://shaders/terra_leve.gdshaderinc"
