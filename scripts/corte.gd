extends Node3D
# Corte de cena no meio da conversa: monta um cenariozinho longe do mapa, a câmera vai lá e volta.
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
var main
var kind := ""
var t := 0.0
var who = null
var line_mat: ShaderMaterial
var beep_t := 0.0
var fov0 := 65.0


func start(k: String) -> void:
	stop()
	kind = k
	t = 0.0
	beep_t = 0.35
	fov0 = main.camera.fov
	global_position = main.player.global_position + Vector3(0, 1500, 0)
	global_rotation = Vector3.ZERO
	match k:
		"hospital":
			_hospital()
	main.fx.sound("bipe", 0.62, -12.0)


func stop() -> void:
	if kind == "":
		return
	kind = ""
	who = null
	for c in get_children():
		c.queue_free()
	main.camera.fov = fov0


func _box(at: Vector3, s: Vector3, c: Color, glow := false, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
	mi.position = at
	mi.rotation = turn
	return mi


# de um ponto a outro: cordas, canos
func _rod(a: Vector3, b: Vector3, w: float, c: Color) -> void:
	var mi := _box((a + b) * 0.5, Vector3(w, a.distance_to(b), w), c, true)
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


func _hospital() -> void:
	var wall := Color(0.72, 0.86, 0.80)
	_box(Vector3(0, 1.5, -1.6), Vector3(9, 5, 0.1), wall, true)
	_box(Vector3(0, 0.42, -1.54), Vector3(9, 0.85, 0.04), Color(0.50, 0.70, 0.66), true)
	_box(Vector3(-3.2, 1.5, 0), Vector3(0.1, 5, 9), wall.darkened(0.08), true)
	_box(Vector3(0, -0.05, 0), Vector3(9, 0.1, 9), Color(0.80, 0.82, 0.80), true)
	# janela com sol
	_box(Vector3(1.35, 1.85, -1.53), Vector3(1.3, 1.0, 0.04), Color(1, 1, 1), true)
	_box(Vector3(1.35, 1.85, -1.50), Vector3(1.16, 0.86, 0.04), Color(0.55, 0.82, 1.0), true)
	_box(Vector3(1.35, 1.85, -1.47), Vector3(0.05, 0.9, 0.04), Color(1, 1, 1), true)
	# cama
	_box(Vector3(0, 0.45, 0), Vector3(2.25, 0.12, 1.0), Color(0.62, 0.66, 0.70), true)
	_box(Vector3(0, 0.58, 0), Vector3(2.2, 0.16, 0.98), Color(0.96, 0.97, 1.0))
	_box(Vector3(-0.86, 0.70, 0), Vector3(0.42, 0.13, 0.66), Color(0.86, 0.92, 1.0))
	_box(Vector3(-1.14, 0.85, 0), Vector3(0.06, 0.85, 1.0), Color(0.62, 0.66, 0.70), true)
	for x in [-1.05, 1.05]:
		for z in [-0.42, 0.42]:
			_box(Vector3(x, 0.2, z), Vector3(0.05, 0.42, 0.05), Color(0.5, 0.54, 0.58), true)
	# monitor do coração
	_box(Vector3(-1.75, 0.95, -0.75), Vector3(0.05, 1.0, 0.05), Color(0.5, 0.54, 0.58), true)
	_box(Vector3(-1.75, 1.55, -0.75), Vector3(0.62, 0.46, 0.2), Color(0.86, 0.88, 0.90), true)
	var q := QuadMesh.new()
	q.size = Vector2(0.52, 0.34)
	line_mat = ShaderMaterial.new()
	line_mat.shader = preload("res://shaders/monitor.gdshader")
	var scr := MeshInstance3D.new()
	scr.mesh = q
	scr.material_override = line_mat
	add_child(scr)
	scr.position = Vector3(-1.75, 1.55, -0.645)
	# soro
	_rod(Vector3(-0.95, 0.0, -0.8), Vector3(-0.95, 2.05, -0.8), 0.035, Color(0.6, 0.64, 0.68))
	_box(Vector3(-0.95, 1.9, -0.74), Vector3(0.17, 0.27, 0.07), Color(0.75, 0.93, 1.0), true)
	# a múmia
	who = Ator.new()
	add_child(who)
	who.build_body()
	var d: Dictionary = main.player.look.duplicate()
	for k in ["hair", "tail", "extra", "acc", "beard", "marks"]:
		d[k] = 0
	d["cut"] = 5
	who.apply_look(d)
	who.wrap_up()
	who.play("p/mumia", 1.0, true, 0.0)
	# deitado de costas, cabeça no travesseiro
	who.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(0.72, 0.80, 0))
	who.model.rotation = Vector3(0, PI, 0)
	# trave que segura a perna e o braço
	_rod(Vector3(-1.1, 2.0, 0.0), Vector3(1.1, 2.0, 0.0), 0.05, Color(0.55, 0.6, 0.64))
	_rod(Vector3(1.1, 0.5, 0.0), Vector3(1.1, 2.0, 0.0), 0.05, Color(0.55, 0.6, 0.64))
	_rod(Vector3(-1.1, 0.5, 0.0), Vector3(-1.1, 2.0, 0.0), 0.05, Color(0.55, 0.6, 0.64))


var roped := false

func _process(delta: float) -> void:
	if kind == "":
		return
	t += delta
	beep_t -= delta
	if beep_t <= 0.0:
		beep_t = 1.0
		main.fx.sound("bipe", 0.95, -17.0)
	if line_mat:
		line_mat.set_shader_parameter("t", t)
	if who == null:
		return
	who.feel = ""
	if t > 0.2 and not roped:
		roped = true
		for b in ["foot_r", "hand_l"]:
			var p: Vector3 = to_local(who.bone_at(b))
			_rod(p, Vector3(p.x, 2.0, 0.0), 0.022, Color(0.35, 0.33, 0.30))
	# os olhos são a única coisa que mexe
	var look := 0.0
	if t > 1.9:
		look = sin((t - 1.9) * 2.6)
	who.eyes_to = Vector2(clampf(look * 1.7, -1.0, 1.0), 0.0)


# câmera da cena; devolve falso quando não há corte
func frame() -> bool:
	if kind == "":
		roped = false
		return false
	var c: Camera3D = main.camera
	c.h_offset = 0.0
	c.v_offset = 0.0
	match kind:
		"hospital":
			if t < 1.7:
				c.fov = 46.0
				c.global_position = global_position + Vector3(lerpf(0.75, 0.55, t / 1.7), 1.75, 3.0)
				c.look_at(global_position + Vector3(-0.10, 0.62, 0), Vector3.UP)
			else:
				# chega nos olhos
				var k := smoothstep(0.0, 2.2, t - 1.7)
				var e: Vector3 = who.bone_at("Head") + Vector3(-0.05, 0.10, 0)
				c.fov = 30.0
				c.global_position = e + Vector3(0.10, lerpf(1.05, 0.80, k), 0.0)
				c.look_at(e + Vector3(0.05, 0, 0), Vector3.LEFT)
	return true
