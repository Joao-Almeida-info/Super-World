shader_type spatial;
// árvore muito longe, com a luz do sol calculada nela mesma: o motor não percorre luz nenhuma por causa dela
render_mode unshaded, cull_disabled, fog_disabled;
#define FOTO
#define CONTA
#include "res://shaders/arvore.gdshaderinc"
