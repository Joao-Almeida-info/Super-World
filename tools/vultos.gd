extends SceneTree
# retrato de cada árvore (malha de perto) para a versão de muito longe. r: claridade, g: tronco, b: folha velha, a: recorte
const Mata = preload("res://scripts/mata.gd")
var vp: SubViewport
var f := 0
var k := 0
var out: Image
var mi: MeshInstance3D
var cam: Camera3D
func _process(_d):
	f += 1
	if f == 1:
		out = Image.create(640, 128, false, Image.FORMAT_RGBA8)
		vp = SubViewport.new()
		vp.size = Vector2i(512, 512)
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		cam = Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		vp.add_child(cam)
		mi = MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled; varying float inn; varying vec2 u; varying vec4 co; void vertex() { inn = UV2.x; u = UV; co = COLOR; } void fragment() { float ax = abs(u.x); float l = u.y > 1.5 ? 0.85 : mix(0.98, 1.48, u.y) * (1.0 - 0.24 * smoothstep(0.20, 0.0, ax)) + 0.10 * smoothstep(0.35, 0.60, ax); l *= mix(0.34, 1.12, inn) / 1.67; vec3 c = co.a > 0.5 ? vec3(l, 0.0, 0.0) : vec3(0.35, 1.0, 0.0); ALBEDO = c; }"
		mi.material_override = m
		vp.add_child(mi)
	var t := (f - 2) % 4
	if f < 2:
		return false
	if t == 0:
		var ma = Mata.new()
		var me: ArrayMesh = ma.make(k, Color(0.3, 0.5, 0.2), true)
		var s: float = ma.lado(me)
		mi.mesh = me
		cam.size = s * 0.98
		cam.position = Vector3(0, s * 0.5 - 0.4, 40)
		cam.far = 90.0
	if t == 3:
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		# borda: a cor da folha escorre para fora do recorte, senão a miniatura escurece
		im.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		im.fix_alpha_edges()
		out.blit_rect(im, Rect2i(0, 0, 128, 128), Vector2i(k * 128, 0))
		k += 1
	if k > 4:
		out.save_png(OS.get_environment("OUT") + "vultos.png")
		return true
	return false
