shader_type spatial;
// árvore de perto: casca com relevo e folha de verdade, com luz passando por dentro. alfa: 1 folha, 0 tronco
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
#include "res://shaders/arvore.gdshaderinc"
