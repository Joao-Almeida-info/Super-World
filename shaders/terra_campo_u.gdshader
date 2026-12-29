shader_type spatial;
// O campo comum, com a luz e a névoa resolvidas no vértice
render_mode unshaded, fog_disabled;
#define SIMPLES
#define SEMLUZ
#include "res://shaders/terra_leve.gdshaderinc"
