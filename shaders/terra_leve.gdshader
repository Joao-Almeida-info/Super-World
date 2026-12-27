shader_type spatial;
// O chão de perto para placa simples: a mesma receita do terra.gdshaderinc, com o que muda devagar resolvido no vértice,
// a leitura simples no lugar da caprichada, e cada trecho raro (areia, serra, estrada, bosque) só pago onde ele existe
render_mode specular_disabled, ambient_light_disabled;
#include "res://shaders/terra_leve.gdshaderinc"
