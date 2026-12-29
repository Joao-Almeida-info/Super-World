shader_type spatial;
// pilar de arenito: bloco e junta em pé, lasca, escorrido de chuva, mato onde a pedra deita, copa verde no topo e o pé na névoa
// a conta do sol é feita aqui mesmo: a serra está sempre longe, sem sombra nem lâmpada em cima
render_mode unshaded, cull_back, fog_disabled;
#define CONTA
#include "res://shaders/serra.gdshaderinc"
