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
var cheese: Array = []
var rats: Array = []
var run_t := -1.0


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
		"queijo":
			_queijo()
		"plantados":
			_plantados()


func stop() -> void:
	if kind == "":
		return
	kind = ""
	who = null
	line_mat = null
	cheese.clear()
	rats.clear()
	run_t = -1.0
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
	who.grounded = false
	who.play("p/mumia", 1.0, true, 0.0)
	# deitado de costas, cabeça no travesseiro
	who.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)), Vector3(0.72, 0.80, 0))
	who.model.rotation = Vector3(0, PI, 0)
	# trave que segura a perna e o braço
	_rod(Vector3(-1.45, 2.0, 0.0), Vector3(1.1, 2.0, 0.0), 0.05, Color(0.55, 0.6, 0.64))
	_rod(Vector3(1.1, 0.5, 0.0), Vector3(1.1, 2.0, 0.0), 0.05, Color(0.55, 0.6, 0.64))
	_rod(Vector3(-1.45, 0.0, 0.0), Vector3(-1.45, 2.0, 0.0), 0.05, Color(0.55, 0.6, 0.64))


var roped := false

func _process(delta: float) -> void:
	if kind == "":
		return
	t += delta
	if kind == "plantados":
		for i in cheese.size():
			# as pernas balançam, sem pressa
			cheese[i][0].rotation.z = PI + sin(t * (2.1 + i * 0.4) + i) * 0.05
		return
	if kind == "queijo":
		_queijo_move(delta)
		return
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
		"plantados":
			c.fov = 44.0
			c.global_position = global_position + Vector3(lerpf(-0.5, 0.35, minf(t / 4.0, 1.0)), 0.95, 4.6)
			c.look_at(global_position + Vector3(0, 0.42, 0), Vector3.UP)
		"queijo":
			c.fov = 40.0
			var k := minf(t * 0.02, 0.2)
			c.global_position = global_position + Vector3(0, 1.15, 4.25 - k)
			if run_t >= 0.0:
				c.global_position += Vector3(sin(run_t * 40.0), cos(run_t * 33.0), 0) * 0.02
			c.look_at(global_position + Vector3(0, 0.76, 0), Vector3.UP)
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


func _ball(p: Node3D, r: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 16
	s.rings = 8
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = m
	mi.scale = r
	mi.position = at
	p.add_child(mi)
	return mi


# dois queijos sérios na porta do cofre
func _queijo() -> void:
	_box(Vector3(0, 1.6, -1.7), Vector3(12, 5, 0.1), Color(0.33, 0.36, 0.48), true)
	for x in range(-5, 6):
		_box(Vector3(x * 1.1, 1.6, -1.64), Vector3(0.04, 5, 0.04), Color(0.26, 0.28, 0.39), true)
	_box(Vector3(0, -0.05, 0), Vector3(12, 0.1, 9), Color(0.45, 0.47, 0.58), true)
	# porta redonda do cofre
	var door := CylinderMesh.new()
	door.top_radius = 1.25
	door.bottom_radius = 1.25
	door.height = 0.2
	door.radial_segments = 40
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.62, 0.66, 0.74)
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var dr := MeshInstance3D.new()
	dr.mesh = door
	dr.material_override = dm
	add_child(dr)
	dr.position = Vector3(0, 1.45, -1.55)
	dr.rotation.x = PI * 0.5
	for a in 8:
		_ball(self, Vector3.ONE * 0.07, Vector3(cos(a * TAU / 8.0) * 1.08, 1.45 + sin(a * TAU / 8.0) * 1.08, -1.43), Color(0.42, 0.45, 0.54))
	var mir: Dictionary = main.Story.CH[2]["mlook"].duplicate()
	mir["hair"] = 10      # cabelo preso para caber no queijo
	for i in 2:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(-0.92 if i == 0 else 0.92, 0, 0)
		var f = Ator.new()
		n.add_child(f)
		f.build_body()
		f.apply_look(main.player.look if i == 0 else mir)
		f.in_costume()
		f.grounded = false
		f.rotation.y = PI
		f.play("p/calm", 0.6 + i * 0.1, true, 0.0)
		f.position.z = 0.13
		var hy: float = 1.60 * f.model.scale.y
		# o queijo: roda amarela de casca escura, com furos, e o rosto saindo do meio
		var q := CylinderMesh.new()
		q.top_radius = 0.80
		q.bottom_radius = 0.80
		q.height = 0.40
		q.radial_segments = 40
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.80, 0.26)
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		n.add_child(mi)
		mi.position = Vector3(0, hy - 0.22, -0.23)
		mi.rotation.x = PI * 0.5
		var rind := TorusMesh.new()
		rind.inner_radius = 0.74
		rind.outer_radius = 0.86
		rind.rings = 40
		var rm := m.duplicate()
		rm.albedo_color = Color(0.86, 0.52, 0.14)
		var ri := MeshInstance3D.new()
		ri.mesh = rind
		ri.material_override = rm
		n.add_child(ri)
		ri.position = Vector3(0, hy - 0.22, -0.05)
		ri.rotation.x = PI * 0.5
		for h in [[-0.45, 0.10, 0.10], [0.42, 0.22, 0.13], [0.30, -0.42, 0.12], [-0.30, -0.45, 0.08], [0.0, -0.58, 0.07], [-0.55, -0.20, 0.07], [0.56, -0.12, 0.06]]:
			_ball(n, Vector3(h[2], h[2], 0.02), Vector3(h[0] * (1.0 if i == 0 else -1.0), hy - 0.22 + h[1], -0.028), Color(0.80, 0.56, 0.12))
		# abertura escura em volta do rosto
		_ball(n, Vector3(0.215, 0.235, 0.015), Vector3(0, hy + 0.045, -0.026), Color(0.30, 0.17, 0.05))
		cheese.append([n, f])
	rats.append(_rat())
	rats[0].position = Vector3(3.4, 0, 0.42)


func _rat() -> Node3D:
	var r := Node3D.new()
	add_child(r)
	var g := Color(0.50, 0.47, 0.52)
	_ball(r, Vector3(0.20, 0.12, 0.12), Vector3(0, 0.13, 0), g)
	_ball(r, Vector3(0.11, 0.085, 0.085), Vector3(-0.22, 0.16, 0), g.lightened(0.08))
	_ball(r, Vector3(0.022, 0.022, 0.022), Vector3(-0.335, 0.155, 0), Color(0.95, 0.5, 0.55))
	for z in [-1.0, 1.0]:
		_ball(r, Vector3(0.02, 0.055, 0.05), Vector3(-0.17, 0.255, 0.06 * z), Color(0.90, 0.60, 0.62))
		_ball(r, Vector3(0.016, 0.02, 0.012), Vector3(-0.275, 0.185, 0.055 * z), Color(0.05, 0.04, 0.06))
	for k in 6:
		_ball(r, Vector3(0.05, 0.013, 0.013), Vector3(0.23 + k * 0.07, 0.10 + sin(k * 1.1) * 0.03, 0), Color(0.90, 0.60, 0.62))
	return r


func _queijo_move(delta: float) -> void:
	var one: Node3D = rats[0]
	if run_t < 0.0:
		# um rato passa devagar, para, olha para eles e continua parado
		var x: float = one.position.x
		if x > 0.05:
			one.position.x = maxf(0.05, x - delta * 1.25)
			one.position.y = absf(sin(t * 18.0)) * 0.025
		else:
			one.rotation.y = lerp_angle(one.rotation.y, -PI * 0.5, 1.0 - exp(-7.0 * delta))
			one.position.y = 0.0
		for c in cheese:
			# rosto parado e sério; só o olho acompanha o rato
			var d: float = one.position.x - c[0].position.x
			c[1].eyes_to = Vector2(clampf(-d * 0.9, -1.0, 1.0), 0.75)
			c[1].feel = ""
		if main.talk.visible and main.talk.full.contains("QUATRO"):
			run_t = 0.0
			for i in 22:
				var r := _rat()
				r.position = Vector3(3.2 + randf() * 3.4, 0, 0.1 + randf() * 0.9)
				rats.append(r)
			main.fx.sound("sonic", 1.3, -8.0)
		return
	run_t += delta
	for i in cheese.size():
		var n: Node3D = cheese[i][0]
		cheese[i][1].feel = "shout"
		cheese[i][1].eyes_to = Vector2.INF
		if run_t < 0.02 + delta:
			cheese[i][1].play("Walk_Loop", 3.2, true, 0.0)
		n.position.x -= delta * 4.2 * smoothstep(0.1, 0.5, run_t)
		n.position.y = absf(sin(run_t * 13.0 + i)) * 0.09
		n.rotation.z = sin(run_t * 13.0 + i) * 0.14
	for i in rats.size():
		var r: Node3D = rats[i]
		r.rotation.y = 0.0
		r.position.x -= delta * (4.4 + fmod(i * 0.37, 1.0))
		r.position.y = absf(sin(run_t * 22.0 + i * 1.7)) * 0.10


# os Cobradores que foram "conversar" com a Luma: de cabeça na terra, só as pernas de fora
func _plantados() -> void:
	_box(Vector3(0, -0.5, -10), Vector3(90, 1.0, 60), Color(0.36, 0.66, 0.26))
	for k in 9:
		var x := -11.0 + k * 2.8
		var z := -9.0 - fmod(k * 3.7, 4.0)
		_box(Vector3(x, 1.0, z), Vector3(0.35, 2.4, 0.35), Color(0.42, 0.28, 0.18))
		_ball(self, Vector3(1.4, 1.2, 1.4), Vector3(x, 2.9, z), Color(0.95, 0.55, 0.70) if k % 3 == 0 else Color(0.24, 0.55, 0.28))
	for i in 4:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3([-1.35, 0.15, 1.75, 0.95][i], [0.88, 0.92, 0.86, 0.90][i], [0.3, 0.0, 0.2, -2.1][i])
		n.rotation = Vector3(0, i * 1.3, PI)
		var f = Ator.new()
		n.add_child(f)
		f.build_body()
		var d := Look.random()
		d["tail"] = 0
		d["c1"] = 6
		d["c2"] = 4
		f.apply_look(d)
		f.grounded = false
		f.play(["p/calm", "Jog_Fwd_Loop", "p/idle", "p/calm"][i], 0.5, true, 0.0)
		cheese.append([n, f])
		# terra levantada em volta
		for a in 9:
			_ball(self, Vector3(0.13, 0.09, 0.13), n.position * Vector3(1, 0, 1) + Vector3(cos(a * TAU / 9.0) * 0.36, 0.02, sin(a * TAU / 9.0) * 0.36), Color(0.44, 0.31, 0.20))
	# e a Luma lá atrás, dando tchauzinho
	var l = Ator.new()
	add_child(l)
	l.build_body()
	l.apply_look(main.Story.CH[3]["mlook"])
	l.grounded = false
	l.position = Vector3(-0.62, 0, -2.6)
	l.rotation.y = PI
	l.feel = "happy"
	l.play("p/wave", 0.8, true, 0.0)
	l.anim.animation_finished.connect(func(_n): l.play("p/wave", 0.8, true, 0.0))
