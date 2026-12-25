extends SceneTree
# retrato de cada árvore (malha de perto, três lados) para quem está longe. Esquerda: r claridade, g tronco, a recorte. Direita: para onde olha
const Mata = preload("res://scripts/mata.gd")
const L := 192
var vp: SubViewport
var f := 0
var k := 0
var out: Image
var mi: MeshInstance3D
var cam: Camera3D
var mat := ShaderMaterial.new()
func _process(_d):
	f += 1
	if f == 1:
		out = Image.create(L * 16, L * 3, false, Image.FORMAT_RGBA8)
		vp = SubViewport.new()
		vp.size = Vector2i(L * 4, L * 4)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		cam = Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		vp.add_child(cam)
		mi = MeshInstance3D.new()
		mat.shader = Shader.new()
		mat.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled; uniform float lado; varying float inn; varying vec2 u; varying vec4 co; varying vec3 nn; void vertex() { inn = UV2.x; u = UV; co = COLOR; nn = MODELVIEW_NORMAL_MATRIX * NORMAL; } void fragment() { float ax = abs(u.x); vec3 c; if (co.a > 0.5) c = vec3(mix(0.84, 1.16, u.y) * (1.0 - 0.20 * smoothstep(0.18, 0.0, ax)) * mix(0.24, 1.12, inn) * mix(0.68, 1.34, co.r) * 0.5, 0.0, 0.0); else c = vec3(0.5 * mix(0.3, 1.0, inn), 1.0, 0.0); if (lado > 0.5) c = vec3(normalize(nn).xy * 0.5 + 0.5, 0.0); ALBEDO = c; }"
		mi.material_override = mat
		vp.add_child(mi)
	if f < 2:
		return false
	var t := (f - 2) % 4
	var esp := k / 6
	if t == 0:
		var ma = Mata.new()
		var me: ArrayMesh = ma.malha(esp, 0)
		var s: float = ma.lado(me)
		mi.mesh = me
		mi.rotation.y = TAU * (k % 3) / 3.0
		mat.set_shader_parameter("lado", float((k % 6) / 3))
		cam.size = s * 0.98
		cam.position = Vector3(0, s * 0.5 - 0.4, 40)
		cam.far = 90.0
	if t == 3:
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		im.resize(L, L, Image.INTERPOLATE_LANCZOS)
		im.fix_alpha_edges()
		out.blit_rect(im, Rect2i(0, 0, L, L), Vector2i((esp + 8 * ((k % 6) / 3)) * L, (k % 3) * L))
		k += 1
	if k >= 48:
		out.save_png(OS.get_environment("OUT") + "vultos.png")
		return true
	return false
