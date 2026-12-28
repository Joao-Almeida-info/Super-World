shader_type spatial;
// nuvem vista do alto: o volume calculado para esta câmera. A do chão mora em nuvem_chao: juntas, cada ponto carregava as duas contas
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#define SO_VISTA
#include "res://shaders/nuvem.gdshaderinc"
