shader_type spatial;
// O chão leve, com a luz e a névoa resolvidas no vértice
render_mode unshaded, fog_disabled;
#define SEMLUZ
#include "res://shaders/terra_leve.gdshaderinc"
