shader_type spatial;
// nuvem vista do chão: o céu preso ao mundo, pintado só acima do horizonte
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
#include "res://shaders/nuvem.gdshaderinc"
