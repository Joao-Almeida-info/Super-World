shader_type spatial;
// o mesmo chão, dos anéis de longe: abre o buraco onde o perto já cobre, sem estrada nem relevo miúdo
render_mode specular_disabled, ambient_light_disabled;
#define LONGE
#include "res://shaders/luz.gdshaderinc"
#include "res://shaders/terra.gdshaderinc"
