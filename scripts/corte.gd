extends Node3D
# Corte de cena no meio da conversa: monta um cenariozinho longe do mapa, a câmera vai lá e volta.
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
const Poses = preload("res://scripts/poses.gd")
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
		"pedra":
			_pedra()
		"vazia":
			_vazia()
		"guardas":
			_guardas()
		"nox":
			_nox()
		"despertar":
			_despertar()
		"odio":
			_odio()
		"gravidade":
			_gravidade()


func stop() -> void:
	if kind == "":
		return
	kind = ""
	who = null
	line_mat = null
	cheese.clear()
	rats.clear()
	run_t = -1.0
	if clock0 >= 0.0:
		main.world.clock = clock0
		clock0 = -1.0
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
	if kind == "despertar":
		_despertar_move(delta)
		return
	if kind == "odio":
		_odio_move(delta)
		return
	if kind == "gravidade":
		_gravidade_move(delta)
		return
	if kind == "nox":
		_nox_move(delta)
		return
	if kind == "guardas":
		_guardas_move(delta)
		return
	if kind == "vazia":
		_vazia_move(delta)
		return
	if kind == "pedra":
		_pedra_move(delta)
		return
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
		"despertar":
			_despertar_cam(c)
		"odio":
			_odio_cam(c)
		"gravidade":
			# câmera no chão, na altura do nariz
			c.fov = 42.0
			var j: float = maxf(0.0, 0.05 - absf(ph_t - 0.95) * 0.2) if ph == 2 else 0.0
			c.global_position = global_position + Vector3(0.15 + randf_range(-j, j), 0.62 + randf_range(-j, j), 3.5 - minf(t, 8.0) * 0.03)
			c.look_at(global_position + Vector3(0.15, 0.42, 0), Vector3.UP)
		"nox":
			var hd: Vector3 = to_local(bits["nx"].bone_at("Head"))
			var hh: Vector3 = to_local(who.bone_at("Head"))
			if ph == 3:
				# só ela, cantarolando; chega perto bem devagar
				c.fov = 30.0
				c.global_position = global_position + hd + Vector3(-1.0, 0.04, 1.35 - minf(ph_t, 8.0) * 0.04)
				c.look_at(global_position + hd + Vector3(-0.10, -0.02, 0), Vector3.UP)
			elif ph == 4 and ph_t < 2.4:
				# a batida que falhou, no rosto dele
				c.fov = 28.0
				c.global_position = global_position + hh + Vector3(0.75, 0.0, 1.55)
				c.look_at(global_position + hh + Vector3(0.08, -0.03, 0), Vector3.UP)
			else:
				c.fov = 38.0
				c.global_position = global_position + Vector3(0, 1.55, 3.7 - minf(t, 12.0) * 0.06 - (0.5 if ph == 4 else 0.0))
				c.look_at(global_position + Vector3(0, 1.28, 0), Vector3.UP)
		"guardas":
			# passeia por cima das barrigas
			c.fov = 46.0
			var g := smoothstep(0.0, 1.0, minf(t / 5.0, 1.0))
			c.global_position = global_position + Vector3(lerpf(-0.6, 0.0, g), lerpf(2.7, 3.6, g), lerpf(1.7, 2.6, g))
			c.look_at(global_position + Vector3(0, 0, lerpf(-1.0, -1.45, g)), Vector3.UP)
		"vazia":
			# sem ninguém: a barraca inteira, depois os três pratos
			c.fov = 40.0
			if ph < 2:
				c.global_position = global_position + Vector3(0.3, 1.55, 4.7 - minf(ph_t, 3.0) * 0.12)
				c.look_at(global_position + Vector3(0, 1.20, 0), Vector3.UP)
			else:
				c.fov = 32.0
				c.global_position = global_position + Vector3(-0.55 + minf(ph_t, 3.0) * 0.05, 1.62, 1.85)
				c.look_at(global_position + Vector3(-0.42 + minf(ph_t, 3.0) * 0.05, 0.98, 0.1), Vector3.UP)
		"pedra":
			c.fov = 44.0
			if ph == 5:
				var j: float = maxf(0.0, 0.10 - absf(ph_t - 0.34) * 0.3)
				c.fov = lerpf(44.0, 58.0, smoothstep(0.35, 0.9, ph_t))
				c.global_position = global_position + Vector3(0.55 + randf_range(-j, j), 1.6 + randf_range(-j, j), 4.3)
				c.look_at(global_position + Vector3(0.45, 1.25, 0), Vector3.UP)
			elif ph < 4:
				c.global_position = global_position + Vector3(0.2, 1.7, 7.4 - minf(t, 6.0) * 0.06)
				c.look_at(global_position + Vector3(0, 1.45, 0), Vector3.UP)
			else:
				c.global_position = global_position + Vector3(0.45, 1.72, 3.7 - minf(ph_t, 3.0) * 0.16)
				c.look_at(global_position + Vector3(0.45, 1.36, 0), Vector3.UP)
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


# a Nhara manda segurar uma pedra e vai embora: noite, neve, primavera
var clock0 := -1.0
var ph := 1
var ph_t := 0.0
var bits := {}

func _tint(mi: MeshInstance3D, c: Color) -> void:
	(mi.material_override as StandardMaterial3D).albedo_color = c


func _pedra() -> void:
	ph = 1
	ph_t = 0.0
	bits = {"trees": [], "snow": [], "caps": []}
	clock0 = main.world.clock
	main.world.clock = 0.42
	bits["ground"] = _box(Vector3(0, -0.5, -10), Vector3(90, 1.0, 60), Color(0.36, 0.66, 0.26))
	for k in 9:
		var x := -11.0 + k * 2.8
		var z := -9.0 - fmod(k * 3.7, 4.0)
		_box(Vector3(x, 1.0, z), Vector3(0.35, 2.4, 0.35), Color(0.42, 0.28, 0.18))
		bits["trees"].append(_ball(self, Vector3(1.4, 1.2, 1.4), Vector3(x, 2.9, z), Color(0.24, 0.55, 0.28)))
	who = Ator.new()
	add_child(who)
	who.build_body()
	who.apply_look(main.player.look)
	who.grounded = false
	who.rotation.y = PI
	who.position = Vector3(-0.35, 0, 0)
	who.play("p/idle", 0.7, true, 0.0)
	# a pedra: várias bolotas juntas, maior que ele
	var top: float = 2.06 * who.model.scale.y
	var rock := Node3D.new()
	add_child(rock)
	rock.position = Vector3(-0.35, top + 1.0, 0)
	bits["rock"] = rock
	for q in [[0, 0, 0, 1.55, 1.05, 1.2], [0.8, 0.25, 0.1, 0.95, 0.9, 0.9], [-0.85, 0.15, -0.1, 0.9, 0.8, 0.95], [0.1, 0.65, 0.0, 1.05, 0.75, 0.9]]:
		_ball(rock, Vector3(q[3], q[4], q[5]), Vector3(q[0], q[1], q[2]), Color(0.50, 0.49, 0.53))
	var nh = Ator.new()
	add_child(nh)
	nh.build_body()
	nh.apply_look(main.Story.CH[3]["look"])
	nh.grounded = false
	nh.position = Vector3(1.1, 0, 0.2)
	nh.rotation.y = -PI * 0.5
	nh.play("Walk_Loop", 1.0, true, 0.0)
	bits["nh"] = nh


func phase(n: int) -> void:
	if kind in ["vazia", "nox", "gravidade", "despertar", "odio"]:
		ph = n
		ph_t = 0.0
		return
	if kind != "pedra":
		return
	ph = n
	ph_t = 0.0
	var w = main.world
	var nh = bits["nh"]
	nh.visible = n == 5
	match n:
		5:
			# cansou: larga a pedra e vai para cima dela
			who.reach.clear()
			who.gaze = Vector3.INF
			who.feel = "yell"
			who.play("p/upper", 1.6, true, 0.05)
			bits["fall"] = 0.0
			main.fx.sound("whoosh", 0.6)
		2:
			w.clock = 0.80
			main.fx.sound("dodge", 0.5, -14.0)
		3:
			w.clock = 0.40
			_tint(bits["ground"], Color(0.93, 0.96, 1.0))
			for q in bits["trees"]:
				_tint(q, Color(0.90, 0.95, 1.0))
			who.flash(Color(0.55, 0.80, 1.0, 0.55))
			who.feel = "hurt"
			# neve em cima da pedra, da cabeça e dos ombros
			bits["caps"].append(_ball(bits["rock"], Vector3(1.25, 0.35, 1.0), Vector3(0.1, 1.25, 0), Color(1, 1, 1)))
			for q in [[0, 1.80, 0, 0.13, 0.07], [-0.21, 1.52, 0, 0.11, 0.05], [0.21, 1.52, 0, 0.11, 0.05]]:
				bits["caps"].append(_ball(self, Vector3(q[3], q[4], q[3]), who.position + Vector3(q[0], q[1] * who.model.scale.y, q[2]), Color(1, 1, 1)))
			for i in 90:
				bits["snow"].append(_ball(self, Vector3.ONE * randf_range(0.015, 0.035), Vector3(randf_range(-4, 4), randf_range(0, 4.4), randf_range(-3, 3.5)), Color(1, 1, 1)))
			main.fx.sound("wind", 1.0, -10.0)
		4:
			w.clock = 0.36
			_tint(bits["ground"], Color(0.45, 0.76, 0.32))
			for i in bits["trees"].size():
				_tint(bits["trees"][i], Color(0.98, 0.62, 0.76) if i % 2 == 0 else Color(0.40, 0.74, 0.36))
			for q in bits["caps"] + bits["snow"]:
				q.queue_free()
			bits["caps"].clear()
			bits["snow"].clear()
			who.flash(Color(0, 0, 0, 0))
			# ninho e passarinho na cabeça
			var head: Vector3 = to_local(who.bone_at("Head")) + Vector3(0, 0.23, 0)
			var nest := Node3D.new()
			add_child(nest)
			bits["nest"] = nest
			for a in 14:
				_ball(nest, Vector3(0.055, 0.03, 0.055), head + Vector3(cos(a * TAU / 14.0) * 0.12, 0.0 + (a % 3) * 0.012, sin(a * TAU / 14.0) * 0.12), Color(0.50, 0.34, 0.18).lightened(0.12 * (a % 2)))
			var bird := Node3D.new()
			add_child(bird)
			bird.position = head + Vector3(0, 0.07, 0.02)
			_ball(bird, Vector3(0.075, 0.07, 0.09), Vector3.ZERO, Color(0.25, 0.62, 0.95))
			_ball(bird, Vector3(0.055, 0.055, 0.055), Vector3(0.0, 0.085, -0.055), Color(0.25, 0.62, 0.95))
			_ball(bird, Vector3(0.016, 0.014, 0.035), Vector3(0.0, 0.08, -0.115), Color(1.0, 0.70, 0.15))
			for z in [-1.0, 1.0]:
				_ball(bird, Vector3(0.012, 0.014, 0.012), Vector3(0.042 * z, 0.10, -0.085), Color(0.04, 0.04, 0.06))
			_ball(bird, Vector3(0.03, 0.018, 0.06), Vector3(0, 0.01, 0.10), Color(0.16, 0.45, 0.80))
			bird.rotation.y = 0.35
			bits["bird"] = bird
			bits["head"] = head
			nh.visible = true
			nh.position = Vector3(1.05, 0, 0.1)
			nh.rotation.y = PI * 0.5 + 0.55
			nh.play("p/calm", 1.0, true, 0.0)
			who.feel = "focus"


func _pedra_move(delta: float) -> void:
	ph_t += delta
	var up := Vector3.UP
	var under: Vector3 = to_global(who.position) + up * (2.03 * who.model.scale.y)
	if ph == 5:
		_pedra_rage(delta)
		return
	var tr := sin(t * 34.0) * 0.006 * (3.0 if ph == 3 else 1.0)
	bits["rock"].position.x = -0.35 + tr
	who.reach = {"r": [under + Vector3(-0.24 + tr, 0, 0.03), 1.0, Vector3(-0.35, 0.15, -0.9), Vector3(0, -1, 0), 0.15], "l": [under + Vector3(0.24 + tr, 0, 0.03), 1.0, Vector3(0.35, 0.15, -0.9), Vector3(0, -1, 0), 0.15]}
	var nh = bits["nh"]
	match ph:
		1:
			nh.position.x += delta * 1.05
			who.feel = "hurt" if t > 0.6 else ""
		3:
			for s in bits["snow"]:
				s.position.y -= delta * 1.3
				s.position.x += sin(t * 2.0 + s.position.z * 3.0) * delta * 0.4
				if s.position.y < 0.0:
					s.position.y = 4.4
		4:
			var bird: Node3D = bits["bird"]
			bird.position.y = bits["head"].y + 0.07 + absf(sin(ph_t * 5.0)) * 0.012
			if ph_t > 0.75 and not bits.has("poop"):
				bits["poop"] = _ball(bits["nest"], Vector3(0.022, 0.03, 0.022), bits["head"] + Vector3(0.03, 0.05, 0.13), Color(1, 1, 0.96))
				main.fx.sound("dodge", 2.2, -10.0)
			if bits.has("poop"):
				var pp: MeshInstance3D = bits["poop"]
				var stop: float = bits["head"].y - 0.10
				if pp.position.y > stop:
					pp.position.y -= delta * 0.9
				elif not bits.has("splat"):
					bits["splat"] = true
					pp.scale = Vector3(0.05, 0.04, 0.022)
					_ball(bits["nest"], Vector3(0.018, 0.045, 0.014), pp.position + Vector3(0.018, -0.045, 0.004), Color(1, 1, 0.96))
					main.fx.sound("hit2", 2.0, -8.0)
					nh.play("p/hurt_gut", 0.5, true, 0.2)
			if bits.has("splat"):
				# ela se dobra de rir; ele só vira os olhos para ela
				nh.feel = "happy"
				nh.lip = Vector2(0.9 if int(ph_t * 9.0) % 2 == 0 else 0.35, 0.8)
				nh.anim.seek(0.022 + absf(sin(ph_t * 11.0)) * 0.020, true)
				nh.position.y = absf(sin(ph_t * 11.0)) * 0.025
				who.gaze = nh.global_position + Vector3(0, 1.5, 0)
				who.feel = "focus"


func _pedra_rage(_delta: float) -> void:
	var nh = bits["nh"]
	var rock: Node3D = bits["rock"]
	# a pedra cai atrás dele, o chão treme
	var g := clampf(ph_t / 0.34, 0.0, 1.0)
	rock.position = Vector3(-0.35 - 1.5 * g, lerpf(bits["head"].y + 1.05, 0.7, g * g), -1.1 * g)
	bits["bird"].position += Vector3(-0.03, 0.05, 0.0)
	bits["nest"].position += Vector3(-0.02, -0.02 - ph_t * 0.35, 0.0)
	bits["nest"].rotation.z += 0.05
	if ph_t > 0.34 and not bits.has("thud"):
		bits["thud"] = true
		main.fx.sound("boom", 0.8, 2.0)
		main.fx.dust(rock.global_position - Vector3(0, 0.6, 0), 14, 2.4)
		nh.feel = "shout"
		nh.play("p/hurt_head", 0.4, true, 0.1)
	if ph_t > 0.42:
		if not bits.has("go"):
			bits["go"] = true
			who.air = true
			who.rotation.y = -PI * 0.5
			who.set_aura(true, main.player.aura_color, 1.0)
			who.play("p/fly_fast", 1.0, true, 0.05)
			main.fx.sound("sonic", 1.0, -2.0)
		var k := clampf((ph_t - 0.42) / 0.45, 0.0, 1.0)
		who.position = Vector3(-0.35, 0, 0).lerp(Vector3(0.55, 0.25, 0.1), k * k)
		if k >= 1.0 and not bits.has("bam"):
			bits["bam"] = true
			main.fx.impact(nh.global_position + Vector3(-0.2, 1.3, 0.1), true, Vector3.RIGHT)
			main.fx.sound("heavy", 0.8, 2.0)
			nh.play("Hit_Knockback", 1.2, true, 0.03)
		if k >= 1.0:
			nh.position.x += _delta * 7.0


# a barraca da Ione sem ninguém: a panela ferve sozinha e os três pratos ficaram na mesa
func _vazia() -> void:
	ph = 1
	ph_t = 0.0
	bits = {"steam": []}
	clock0 = main.world.clock
	main.world.clock = 0.735
	_box(Vector3(0, -0.5, -10), Vector3(90, 1.0, 60), Color(0.42, 0.50, 0.26))
	var wood := Color(0.36, 0.20, 0.13)
	_box(Vector3(0, 0.45, 0.1), Vector3(2.7, 0.9, 0.62), wood)
	_box(Vector3(0, 0.92, 0.1), Vector3(2.9, 0.06, 0.78), wood.lightened(0.12))
	for x in [-1.35, 1.35]:
		for z in [-0.75, 0.42]:
			_box(Vector3(x, 1.2, z), Vector3(0.08, 2.4, 0.08), wood.darkened(0.15))
	for i in 9:
		_box(Vector3(-1.36 + i * 0.34, 2.42, -0.1), Vector3(0.34, 0.05, 1.7), Color(0.82, 0.16, 0.14) if i % 2 == 0 else Color(0.96, 0.92, 0.84), false, Vector3(0.16, 0, 0))
	# banquinho caído
	_box(Vector3(1.15, 0.16, 1.05), Vector3(0.34, 0.05, 0.34), wood.lightened(0.18), false, Vector3(0, 0.4, 1.35))
	_box(Vector3(1.0, 0.14, 1.1), Vector3(0.40, 0.04, 0.04), wood, false, Vector3(0, 0.4, 0.1))
	# três pratos; o terceiro coberto com um pano
	for i in 3:
		var x := -0.86 + i * 0.38
		_ball(self, Vector3(0.15, 0.045, 0.15), Vector3(x, 0.975, 0.18), Color(0.97, 0.94, 0.88))
		_ball(self, Vector3(0.115, 0.02, 0.115), Vector3(x, 1.012, 0.18), Color(0.86, 0.60, 0.26))
		if i == 2:
			_ball(self, Vector3(0.175, 0.075, 0.175), Vector3(x, 1.0, 0.18), Color(0.80, 0.18, 0.15))
	# a panela no fogo
	var pot := CylinderMesh.new()
	pot.top_radius = 0.25
	pot.bottom_radius = 0.22
	pot.height = 0.30
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.17, 0.17, 0.21)
	var p := MeshInstance3D.new()
	p.mesh = pot
	p.material_override = pm
	add_child(p)
	p.position = Vector3(0.78, 1.13, 0.08)
	bits["lid"] = _ball(self, Vector3(0.26, 0.045, 0.26), Vector3(0.78, 1.30, 0.08), Color(0.25, 0.25, 0.31))
	_ball(bits["lid"], Vector3(0.15, 0.75, 0.15), Vector3(0, 1.2, 0), Color(0.5, 0.3, 0.18))
	_ball(self, Vector3(0.20, 0.035, 0.20), Vector3(0.78, 0.965, 0.08), Color(1.0, 0.45, 0.12))
	for i in 9:
		var m := _ball(self, Vector3.ONE * 0.05, Vector3(0.78, 1.4, 0.08), Color(1, 1, 1, 0.35))
		(m.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(m.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bits["steam"].append(m)


func _vazia_move(delta: float) -> void:
	ph_t += delta
	bits["lid"].position.y = 1.30 + maxf(0.0, sin(t * 21.0)) * 0.012
	bits["lid"].rotation.z = sin(t * 17.0) * 0.03
	for i in bits["steam"].size():
		var k := fposmod(t * 0.45 + i / 9.0, 1.0)
		var m: MeshInstance3D = bits["steam"][i]
		m.position = Vector3(0.78 + sin(t * 1.3 + i) * 0.07 * k, 1.36 + k * 0.85, 0.08)
		m.scale = Vector3.ONE * lerpf(0.05, 0.17, k)
		(m.material_override as StandardMaterial3D).albedo_color.a = 0.34 * (1.0 - k) * smoothstep(0.0, 0.15, k)


# quarenta guardas de barriga cheia. Só os da frente são bonecos inteiros: o resto é barriga e bota
func _guardas() -> void:
	bits = {"men": [], "belly": []}
	ph_t = 0.0
	clock0 = main.world.clock
	main.world.clock = 0.42
	_box(Vector3(0, -0.5, -8), Vector3(40, 1.0, 40), Color(0.40, 0.40, 0.48))
	_box(Vector3(0, 3.0, -11.5), Vector3(40, 8.0, 0.4), Color(0.30, 0.30, 0.38))
	for i in 17:
		_box(Vector3(-8.0 + i, 2.2, -11.2), Vector3(0.12, 4.4, 0.12), Color(0.16, 0.16, 0.21))
	# a panela, no meio, com a concha para fora
	var pot := CylinderMesh.new()
	pot.top_radius = 0.62
	pot.bottom_radius = 0.54
	pot.height = 0.85
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.17, 0.17, 0.21)
	var p := MeshInstance3D.new()
	p.mesh = pot
	p.material_override = pm
	add_child(p)
	p.position = Vector3(0, 0.43, -3.9)
	_ball(self, Vector3(0.55, 0.03, 0.55), Vector3(0, 0.85, -3.9), Color(0.20, 0.10, 0.08))
	_rod(Vector3(0.1, 0.8, -3.9), Vector3(0.62, 1.45, -3.85), 0.05, Color(0.62, 0.62, 0.68))
	var cloth := Color(0.23, 0.23, 0.31)
	for i in 5:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(-2.7 + i * 1.35, 0.14, [-1.9, -1.7, -2.1, -1.7, -1.9][i])
		n.rotation = Vector3(PI * 0.5, [0.5, 0.35, 0.08, -0.35, -0.5][i], 0)
		var f = Ator.new()
		n.add_child(f)
		f.build_body()
		var d := Look.random()
		d["tail"] = 0
		d["c1"] = 6
		d["c2"] = 4
		f.apply_look(d)
		f.grounded = false
		f.play("p/calm", 0.3, true, 0.0)
		f.feel = "happy"
		bits["men"].append(f)
		bits["belly"].append([_ball(n, Vector3(0.29, 0.27, 0.27), Vector3(0, 1.10, -0.13), cloth), Vector3(0.29, 0.27, 0.27), i * 1.1])
		# o prato que ficou em cima dela
		if i % 2 == 0:
			var pr := _ball(n, Vector3(0.15, 0.15, 0.03), Vector3(0, 1.10, -0.41), Color(0.97, 0.94, 0.88))
			bits["belly"].append([pr, Vector3(0.15, 0.15, 0.03), -1.0 - i * 1.1])
	for i in 35:
		var row := i / 7
		var x := -4.6 + (i % 7) * 1.5 + (row % 2) * 0.6
		var z := -3.9 - row * 1.55
		if absf(x) < 0.95 and row == 0:
			x = 1.0 * signf(x + 0.01)
		var skin := Color(0.93, 0.70, 0.55).darkened((i * 7 % 5) * 0.11)
		bits["belly"].append([_ball(self, Vector3(0.36, 0.36, 0.40), Vector3(x, 0.28, z), cloth.lightened((i % 3) * 0.05)), Vector3(0.36, 0.36, 0.40), i * 0.7])
		_ball(self, Vector3(0.28, 0.17, 0.32), Vector3(x, 0.17, z + 0.45), cloth)
		_ball(self, Vector3(0.12, 0.13, 0.14), Vector3(x, 0.17, z + 0.86), skin)
		_ball(self, Vector3(0.13, 0.13, 0.11), Vector3(x, 0.17, z + 0.92), [Color(0.12, 0.10, 0.12), Color(0.35, 0.20, 0.12), Color(0.75, 0.55, 0.25)][i % 3])
		_ball(self, Vector3(0.035, 0.03, 0.025), Vector3(x, 0.295, z + 0.80), Color(0.35, 0.10, 0.10))
		for s in [-1.0, 1.0]:
			_ball(self, Vector3(0.10, 0.10, 0.42), Vector3(x + 0.14 * s, 0.12, z - 0.55), cloth.darkened(0.2))
			_ball(self, Vector3(0.075, 0.15, 0.09), Vector3(x + 0.17 * s, 0.17, z - 0.95), Color(0.13, 0.12, 0.14))
			_ball(self, Vector3(0.07, 0.07, 0.30), Vector3(x + 0.38 * s, 0.09, z + 0.30), cloth)


func _guardas_move(delta: float) -> void:
	for f in bits["men"]:
		f.blink_t = -0.07 + delta
		f.lip = Vector2(0.25 + 0.35 * maxf(0.0, sin(t * 3.1)), 0.5)
	for q in bits["belly"]:
		# todos roncam, cada um no seu tempo
		var k: float = maxf(0.0, sin(t * 3.1 + (q[2] if q[2] >= 0.0 else -1.0 - q[2])))
		if q[2] < 0.0:
			q[0].position.z = -0.41 - k * 0.05
		else:
			q[0].scale = q[1] * (1.0 + k * 0.13)
	ph_t -= delta
	if ph_t <= 0.0:
		ph_t = 2.03
		main.fx.sound("ronco", randf_range(0.85, 1.1), -5.0)


# quanto cada pausa sem fala dura
func wait(n: int) -> float:
	if kind == "despertar":
		return [0.0, 3.2, 3.6, 7.4, 3.0][n]
	if kind == "odio":
		return [0.0, 3.4, 9.2, 1.7, 1.75][n]
	if kind == "gravidade":
		return 2.3
	if kind == "nox":
		return [0.0, 1.9, 3.0, 7.5, 2.4][n]
	return 1.25 if n == 5 else 1.9


# a sala das máquinas: elas param, o visor da Nox apaga, e ela é a irmã dele
func _nox() -> void:
	ph = 1
	ph_t = 0.0
	bits = {"glow": [], "beat": 0.0}
	clock0 = main.world.clock
	main.world.clock = 0.42
	_box(Vector3(0, -0.5, -8), Vector3(40, 1.0, 40), Color(0.20, 0.20, 0.27))
	_box(Vector3(0, 4.0, -6.0), Vector3(40, 10.0, 0.4), Color(0.15, 0.15, 0.21))
	for i in 7:
		var x := -7.5 + i * 2.5
		_box(Vector3(x, 1.7, -4.4), Vector3(1.5, 3.4, 1.4), Color(0.24, 0.24, 0.32))
		_box(Vector3(x, 3.6, -4.4), Vector3(1.1, 0.5, 1.0), Color(0.18, 0.18, 0.25))
		for k in 3:
			bits["glow"].append(_box(Vector3(x, 0.8 + k * 0.85, -3.68), Vector3(1.0, 0.13, 0.04), Color(1.0, 0.25, 0.20), true))
		_rod(Vector3(x + 0.75, 3.1, -4.6), Vector3(x + 1.75, 3.1, -4.6), 0.16, Color(0.13, 0.13, 0.18))
	who = Ator.new()
	add_child(who)
	who.build_body()
	who.apply_look(main.player.look)
	who.grounded = false
	who.position = Vector3(-0.62, 0, 0)
	who.rotation.y = -PI * 0.5 - 0.45
	who.play("p/calm", 0.7, true, 0.0)
	var nx = Ator.new()
	add_child(nx)
	nx.build_body()
	nx.apply_look(_nox_look())
	nx.grounded = false
	nx.position = Vector3(0.62, 0, 0)
	nx.rotation.y = PI * 0.5 + 0.95
	nx.play("p/calm", 0.6, true, 0.0)
	bits["nx"] = nx
	# visor curvo em gomos, preso na cabeça
	var v := Node3D.new()
	add_child(v)
	bits["visor"] = v
	bits["lens"] = []
	for i in 9:
		var a := (i - 4) * 0.27
		var b := _box(Vector3.ZERO, Vector3(0.036, 0.046, 0.010), Color(1.0, 0.22, 0.18), true)
		b.reparent(v, false)
		b.position = Vector3(sin(a) * 0.115, 0, -cos(a) * 0.125)
		b.rotation.y = -a
		bits["lens"].append(b)


func _nox_move(delta: float) -> void:
	ph_t += delta
	var nx = bits["nx"]
	var on := 1.0
	if ph == 2:
		# pisca três vezes e morre
		on = 1.0 if ph_t < 0.35 or (ph_t < 0.95 and int(ph_t * 14.0) % 3 == 0) else 0.0
		if ph_t > 0.95 and not bits.has("off"):
			bits["off"] = true
			main.fx.sound("block", 0.5, -8.0)
	elif ph > 2:
		on = 0.0
	for g in bits["glow"]:
		_tint(g, Color(0.09, 0.08, 0.11).lerp(Color(1.0, 0.25, 0.20), on * (0.75 + 0.25 * sin(t * 6.0 + g.position.x))))
	for g in bits["lens"]:
		_tint(g, Color(0.10, 0.10, 0.14).lerp(Color(1.0, 0.22, 0.18), on))
	# apagado, ela empurra o visor para a testa
	var up := smoothstep(1.3, 2.1, ph_t) if ph == 2 else (1.0 if ph > 2 else 0.0)
	var h: Vector3 = to_local(nx.bone_at("Head"))
	var v: Node3D = bits["visor"]
	# segue a cabeça de verdade, inclusive quando ela abaixa
	var sk: Skeleton3D = nx.skeleton
	var hi := sk.find_bone("Head")
	var turn := (sk.get_bone_global_pose(hi).basis * sk.get_bone_global_rest(hi).basis.inverse()).orthonormalized()
	var b := Basis(Vector3.UP, nx.rotation.y) * (Basis(Vector3.UP, PI) * turn * Basis(Vector3.UP, -PI))
	v.transform = Transform3D(b.scaled(Vector3.ONE * (1.0 + up * 0.03)), h + b * Vector3(0, 0.085 + up * 0.075, 0))
	# quem fala mexe a boca, os dois se olham
	var said: Vector2 = main.talk.lip()
	who.lip = said if main.talk.who_now == "@" else Vector2(-1, 0)
	nx.lip = said if main.talk.who_now != "@" else Vector2(-1, 0)
	who.gaze = nx.bone_at("Head") + Vector3(0, 0.08, 0)
	nx.gaze = who.bone_at("Head") + Vector3(0, 0.08, 0)
	nx.feel = "" if ph < 4 else "hurt"
	if ph == 3:
		# cantarola de olhos baixos, balançando de leve; o coração dele acompanha
		nx.gaze = who.bone_at("Head") + Vector3(0, -0.22, 0)
		nx.lip = Vector2(0.10 + 0.10 * sin(t * 2.6), 0.4)
		nx.rotation.z = sin(t * 1.5) * 0.018
		bits["beat"] -= delta
		if bits["beat"] <= 0.0 and ph_t > 1.0:
			bits["beat"] = 0.95
			main.fx.sound("heavy", 0.42, -12.0)
			main.ajustes.buzz(35)
	if ph == 4:
		# nada: nem música, nem batida. Depois uma, atrasada
		who.feel = "hurt" if ph_t < 1.7 else ""
		if ph_t > 1.7 and not bits.has("late"):
			bits["late"] = true
			main.fx.sound("heavy", 0.38, -6.0)
			main.ajustes.buzz(90)


# câmara de gravidade do Tavo: de cara no chão. Depois, os dois
func _gravidade() -> void:
	ph = 1
	ph_t = 0.0
	clock0 = main.world.clock
	main.world.clock = 0.42
	bits = {"lamp": []}
	_box(Vector3(0, -0.5, -4), Vector3(30, 1.0, 26), Color(0.44, 0.40, 0.38))
	_box(Vector3(0, 3.0, -4.6), Vector3(30, 8.0, 0.4), Color(0.52, 0.42, 0.34))
	for i in 9:
		_box(Vector3(-6.0 + i * 1.5, 1.6, -4.35), Vector3(1.38, 3.1, 0.08), [Color(0.60, 0.44, 0.30), Color(0.46, 0.44, 0.46), Color(0.68, 0.40, 0.24)][i % 3])
		bits["lamp"].append(_box(Vector3(-6.0 + i * 1.5, 3.35, -4.3), Vector3(0.5, 0.12, 0.08), Color(1.0, 0.3, 0.2), true))
	# o painel e o número
	_box(Vector3(-1.2, 1.9, -4.2), Vector3(1.7, 0.9, 0.16), Color(0.14, 0.14, 0.18))
	var n := Label3D.new()
	n.text = "10x"
	n.font_size = 150
	n.pixel_size = 0.004
	n.modulate = Color(1.0, 0.55, 0.2)
	add_child(n)
	n.position = Vector3(-1.2, 1.9, -4.08)
	who = _deitado(Vector3(-1.95, 0.13, 0), -PI * 0.5, main.player.look)
	var ta = Ator.new()
	add_child(ta)
	ta.build_body()
	ta.apply_look(main.Story.CH[1]["mlook"])
	ta.grounded = false
	ta.position = Vector3(2.1, 0, -0.9)
	ta.rotation.y = PI * 0.5 + 0.6
	ta.play("p/calm", 0.8, true, 0.0)
	bits["ta"] = ta
	# as duas moedas
	for q in [Vector3(0.02, 0.012, 0.18), Vector3(0.24, 0.012, 0.06)]:
		_ball(self, Vector3(0.055, 0.012, 0.055), q, Color(1.0, 0.80, 0.25))
	main.fx.sound("boom", 0.8, 0.0)
	main.fx.sound("beamcharge", 0.4, -14.0)


# corpo de bruços, cabeça para o meio da tela
func _deitado(at: Vector3, yaw: float, d: Dictionary):
	var n := Node3D.new()
	add_child(n)
	n.position = at
	n.rotation = Vector3(-PI * 0.5, yaw, 0)
	var f = Ator.new()
	n.add_child(f)
	f.build_body()
	f.apply_look(d)
	f.grounded = false
	f.play("p/calm", 0.4, true, 0.0)
	return f


func _gravidade_move(delta: float) -> void:
	ph_t += delta
	var k := 0.6 + 0.4 * sin(t * 7.0)
	for l in bits["lamp"]:
		_tint(l, Color(0.35, 0.10, 0.08).lerp(Color(1.0, 0.3, 0.2), k))
	var ta = bits["ta"]
	var said: Vector2 = main.talk.lip()
	who.lip = said if main.talk.who_now == "@" else Vector2(-1, 0)
	ta.lip = said if main.talk.who_now != "@" else Vector2(-1, 0)
	who.feel = "hurt"
	who.get_parent().position.x = -1.95 + sin(t * 41.0) * 0.004
	who.gaze = global_position + Vector3(0.6, 0.3, 1.2)
	if ph == 2:
		if ph_t < 0.85:
			# entra todo contente, de olho nas moedas
			if not bits.has("walk"):
				bits["walk"] = true
				ta.play("Walk_Loop", 1.1, true, 0.1)
				ta.rotation.y = PI * 0.5 + 0.2
			ta.feel = "happy"
			ta.position = Vector3(2.1, 0, -0.9).lerp(Vector3(1.5, 0, 0.0), ph_t / 0.85)
		elif not bits.has("flop"):
			bits["flop"] = true
			ta.queue_free()
			ta = _deitado(Vector3(2.15, 0.13, 0), PI * 0.5, main.Story.CH[1]["mlook"])
			bits["ta"] = ta
			main.fx.sound("heavy", 0.7, 3.0)
			main.fx.sound("boom", 1.0, 0.0)
			main.fx.dust(global_position + Vector3(1.2, 0.1, 0), 12, 1.6)
			main.ajustes.buzz(80)
		else:
			ta.feel = "hurt"
			ta.gaze = global_position + Vector3(-0.3, 0.3, 1.2)
			ta.get_parent().position.x = 2.15 + sin(t * 37.0) * 0.004
	else:
		ta.gaze = who.bone_at("Head")


# mesma raça, mesma pele, mesma cor de cabelo e de olho que o jogador escolheu
func _nox_look() -> Dictionary:
	var d: Dictionary = main.player.look.duplicate()
	d["hair"] = 5 if d.get("hair", 0) != 5 else 0
	d.merge({"build": 1, "beard": 0, "voice": 2, "marks": 0, "mood": 0, "cut": 3, "c1": 6, "c2": 4, "c3": 3, "acc": 0, "brows": 2, "height": 1}, true)
	return d


func _man(d: Dictionary, at: Vector3, yaw: float, pose := "p/calm"):
	var f = Ator.new()
	add_child(f)
	f.build_body()
	f.apply_look(d)
	f.grounded = false
	f.position = at
	f.rotation.y = yaw
	f.play(pose, 0.8, true, 0.0)
	return f


# chão rachado: lascas levantadas em roda, sem depender do relevo do mapa
func _crack(at: Vector3, size: float, c: Color) -> void:
	var n := int(5 + size * 4)
	for i in n:
		var a := i * TAU / n + randf() * 0.4
		var r := size * randf_range(0.55, 1.0)
		var s := size * randf_range(0.25, 0.5)
		var b := _box(at + Vector3(cos(a) * r, 0.0, sin(a) * r), Vector3(s, 0.10, s * 0.8), c.darkened(randf() * 0.25))
		b.rotation = Vector3(0, -a, randf_range(0.3, 0.7))
	for i in n:
		# fendas escuras saindo do pé
		var a := i * TAU / n + randf() * 0.5
		var l := size * randf_range(0.8, 1.9)
		var b := _box(at + Vector3(cos(a), 0, sin(a)) * l * 0.5 + Vector3(0, 0.006, 0), Vector3(l, 0.012, 0.05 * size), Color(0.07, 0.06, 0.08))
		b.rotation.y = -a


func _heart(vol := -8.0, pitch := 0.42) -> void:
	main.fx.sound("heavy", pitch, vol)
	main.ajustes.buzz(45)


# ---- primeira forma: ele sozinho, a pensar no terceiro prato
func _despertar() -> void:
	ph = 1
	ph_t = 0.0
	clock0 = main.world.clock
	main.world.clock = 0.755
	bits = {"rocks": [], "beat": 0.6, "jolt": 0.0}
	_box(Vector3(0, -0.5, 0), Vector3(90, 1.0, 90), Color(0.24, 0.33, 0.24))
	for k in 16:
		var a := k * TAU / 16.0
		var p := Vector3(cos(a), 0, sin(a)) * (13.0 + (k * 7 % 5))
		_box(p + Vector3(0, 1.4, 0), Vector3(0.45, 3.0, 0.45), Color(0.22, 0.15, 0.13))
		_ball(self, Vector3(1.9, 1.6, 1.9), p + Vector3(0, 3.7, 0), Color(0.16, 0.30, 0.24))
	# a nave, com o buraco do "vento"
	var hull := Color(0.52, 0.50, 0.56)
	_ball(self, Vector3(3.6, 1.7, 1.9), Vector3(-4.6, 1.5, -5.6), hull)
	_ball(self, Vector3(1.1, 0.8, 0.5), Vector3(-5.9, 2.0, -4.1), Color(0.35, 0.65, 0.80))
	_ball(self, Vector3(0.62, 0.70, 0.30), Vector3(-3.7, 1.55, -3.84), Color(0.05, 0.05, 0.07))
	who = _man(main.player.look, Vector3.ZERO, 0.0)
	bits["lu"] = _man(main.Story.CH[3]["mlook"], Vector3(0.9, 0, -0.5), -PI * 0.75, "Walk_Loop")
	for i in 26:
		var a := randf() * TAU
		var r := randf_range(0.8, 3.4)
		var s := randf_range(0.03, 0.11)
		var b := _box(Vector3(cos(a) * r, 0.03, sin(a) * r), Vector3(s, s * 0.8, s * 1.1), Color(0.40, 0.35, 0.32).darkened(randf() * 0.3))
		bits["rocks"].append([b, 0.2 + i * 0.13, randf_range(0.5, 2.4), randf() * TAU])


func _despertar_move(delta: float) -> void:
	ph_t += delta
	bits["jolt"] = maxf(0.0, bits["jolt"] - delta * 1.6)
	var lu = bits["lu"]
	who.lip = main.talk.lip() if main.talk.who_now == "@" else Vector2(-1, 0)
	var ac: Color = main.player.aura_color
	match ph:
		1:
			lu.position += Vector3(1, 0, -1).normalized() * delta * 1.15
			who.feel = ""
			who.gaze = who.global_position + Vector3(0, 0.9, -1.4)
		2:
			lu.visible = false
			who.feel = "hurt"
			who.gaze = who.global_position + Vector3(0, 0.7, -1.2)
			who.crackle(delta, 0.0, ac)
		3:
			_despertar_burst(delta, ac)
		4:
			lu.visible = true
			if ph_t < 1.0:
				lu.position = Vector3(3.4, 0, 3.6).lerp(Vector3(1.05, 0, 2.3), ph_t)
				if not bits.has("run"):
					bits["run"] = true
					lu.rotation.y = 0.75
					lu.play("Jog_Fwd_Loop", 1.2, true, 0.0)
			elif not bits.has("halt"):
				bits["halt"] = true
				lu.play("p/calm", 0.8, true, 0.2)
			lu.feel = "shout" if ph_t > 1.0 and ph_t < 1.5 else "hurt"
			lu.lip = Vector2(0.35, 0.3) if ph_t > 1.0 else Vector2(-1, 0)
			lu.gaze = who.bone_at("Head")
			# vira só o rosto, devagar
			who.feel = "focus"
			who.gaze = who.global_position + Vector3(0, 1.62, -1.5).lerp(Vector3(1.6, 1.62, 0.25), smoothstep(1.3, 2.7, ph_t))
			who.crackle(delta, 0.4, ac)
			who.set_aura(false)
	# pedrinhas: uma, depois outra, depois todas
	if ph >= 2:
		var tt: float = ph_t if ph == 2 else 9.0
		for q in bits["rocks"]:
			var up := smoothstep(q[1], q[1] + 1.6, tt)
			if ph == 3 and ph_t > 2.75:
				up += (ph_t - 2.75) * 0.5
			if ph == 4:
				up = 0.0
			q[0].position.y = 0.03 + up * q[2] + sin(t * 2.0 + q[3]) * 0.03 * up
			q[0].rotation += Vector3(0.7, 0.9, 0.4) * delta * up


func _despertar_burst(delta: float, ac: Color) -> void:
	# o coração acelera; o cabelo levanta e cai três vezes antes de ficar
	bits["beat"] -= delta
	if ph_t < 2.7 and bits["beat"] <= 0.0:
		bits["beat"] = lerpf(0.62, 0.20, ph_t / 2.7)
		_heart(lerpf(-10.0, 0.0, ph_t / 2.7), lerpf(0.40, 0.55, ph_t / 2.7))
		bits["jolt"] = maxf(bits["jolt"], 0.25)
	var on: bool = ph_t > 2.75 or (ph_t > 0.7 and ph_t < 0.85) or (ph_t > 1.45 and ph_t < 1.70) or (ph_t > 2.1 and ph_t < 2.4)
	if on != (who.form == 1):
		who.set_form(1 if on else 0, ac)
		if on:
			main.fx.sound("zap", 0.9, -2.0)
	who.crackle(delta, clampf(ph_t / 3.2, 0.1, 1.0), ac)
	who.gaze = who.global_position + Vector3(0, 0.9 + 0.7 * smoothstep(1.2, 2.4, ph_t), -1.4)
	if ph_t < 2.75:
		who.feel = "hate" if ph_t > 0.5 else "hurt"
		who.set_aura(on, ac, 0.5)
		return
	if not bits.has("burst"):
		bits["burst"] = true
		who.play("p/charge", 1.0, true, 0.06)
		who.gaze = Vector3.INF
		main.fx.voice("voz_impeto", main.player.tone, 4.0)
		main.fx.sound("boom", 0.7, 4.0)
		main.fx.sound("crack", 0.7, 0.0)
		main.fx.ring(who.global_position + Vector3(0, 0.25, 0), Color(1, 1, 1, 0.9), 14.0, 0.7)
		main.fx.ring(who.global_position + Vector3(0, 0.8, 0), ac, 9.0, 0.9)
		main.fx.flash(who.global_position + Vector3(0, 1.1, 0), Color.WHITE, 4.0)
		main.fx.dust(who.global_position, 14, 4.0)
		_crack(Vector3(0, 0, 0), 1.7, Color(0.36, 0.31, 0.27))
		main.ajustes.buzz(400)
		bits["jolt"] = 1.0
	who.feel = "yell" if ph_t < 6.2 else "focus"
	who.set_aura(true, ac, 1.45 if ph_t < 6.2 else 0.7)
	if ph_t < 6.0:
		bits["jolt"] = maxf(bits["jolt"], 0.30)
		if fmod(ph_t, 0.5) < delta:
			main.fx.dust(who.global_position, 4, 3.0)
	elif who.anim.assigned_animation == "p/charge":
		who.play("p/calm", 0.8, true, 0.5)


func _despertar_cam(c: Camera3D) -> void:
	var g := global_position
	var j: float = bits["jolt"] * 0.05
	var sh := Vector3(randf_range(-j, j), randf_range(-j, j), 0)
	match ph:
		1:
			# de costas, sozinho
			c.fov = 46.0
			c.global_position = g + Vector3(0.95, 1.5, 4.4 - minf(t, 8.0) * 0.10)
			c.look_at(g + Vector3(-0.35, 1.25, 0), Vector3.UP)
		2:
			# de frente, baixo: o rosto e as pedrinhas
			c.fov = 40.0
			c.global_position = g + Vector3(-0.55, 0.85, -2.7 + minf(ph_t, 8.0) * 0.07)
			c.look_at(g + Vector3(0, 1.25, 0), Vector3.UP)
		3:
			var h: Vector3 = who.bone_at("Head")
			if ph_t < 2.75:
				c.fov = lerpf(34.0, 24.0, ph_t / 2.75)
				c.global_position = h + Vector3(-0.35, -0.02, -1.45) + sh
				c.look_at(h + Vector3(0, 0.05, 0) + sh, Vector3.UP)
			else:
				var k := smoothstep(2.75, 5.8, ph_t)
				c.fov = lerpf(62.0, 50.0, k)
				c.global_position = g + Vector3(-0.5 - k * 0.9, 0.45 + k * 0.5, -2.2 - k * 2.6) + sh * 2.0
				c.look_at(g + Vector3(0, 1.45, 0) + sh, Vector3.UP)
		4:
			c.fov = 36.0
			c.global_position = g + Vector3(-0.75, 1.58, -2.7)
			c.look_at(g + Vector3(0.22, 1.42, 0), Vector3.UP)


# ---- segunda forma: a Nox entra na frente do golpe. Ele anda
func _odio() -> void:
	ph = 1
	ph_t = 0.0
	clock0 = main.world.clock
	main.world.clock = 0.745
	bits = {"jolt": 0.0, "step": 0, "stepx": -2.3}
	_box(Vector3(0, -0.5, 0), Vector3(60, 1.0, 60), Color(0.50, 0.46, 0.48))
	_box(Vector3(0, 1.2, -9.0), Vector3(60, 2.4, 0.5), Color(0.36, 0.30, 0.38))
	for r in 4:
		for i in 22:
			var c := Color.from_hsv(fmod(i * 0.37 + r * 0.21, 1.0), 0.38, 0.55)
			_ball(self, Vector3(0.34, 0.46, 0.3), Vector3(-15.0 + i * 1.42 + (r % 2) * 0.7, 2.5 + r * 0.85, -9.8 - r * 1.1), c)
	who = _man(main.player.look, Vector3(-2.3, 0, 0), -PI * 0.5, "p/hurt_gut")
	who.set_form(1, main.player.aura_color)
	bits["vo"] = _man(main.Story.CH[4]["look"], Vector3(2.9, 0, 0), PI * 0.5, "p/calm")
	bits["nx"] = _man(_nox_look(), Vector3(-1.6, 0, -4.2), PI, "Jog_Fwd_Loop")
	var m := Node3D.new()
	add_child(m)
	bits["orb"] = m
	_ball(m, Vector3.ONE * 0.42, Vector3.ZERO, Color(0.70, 0.25, 1.0))
	_ball(m, Vector3.ONE * 0.27, Vector3(0, 0, 0.2), Color(1.0, 0.9, 1.0))
	for q in m.get_children():
		(q.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.visible = false


func _odio_move(delta: float) -> void:
	ph_t += delta
	bits["jolt"] = maxf(0.0, bits["jolt"] - delta * 2.4)
	var vo = bits["vo"]
	var nx = bits["nx"]
	var orb: Node3D = bits["orb"]
	var ac: Color = main.player.aura_color
	vo.lip = main.talk.lip()
	who.lip = Vector2(-1, 0)
	if ph != 1:
		vo.gaze = who.bone_at("Head")
	match ph:
		1:
			if ph_t < 3.4:
				_odio_nox(delta, vo, nx, orb)
			vo.feel = "happy" if ph_t > 3.2 else "shout" if ph_t > 0.5 and ph_t < 1.2 else ""
			who.feel = "hurt"
			who.gaze = nx.bone_at("Head")
			who.set_aura(true, ac, 0.4)
		2:
			_odio_walk(delta, vo, orb, ac)
		3:
			# mais um passo, e o chão inteiro responde
			vo.feel = "hurt"
			who.feel = "hate"
			who.gaze = vo.bone_at("Head")
			who.crackle(delta, 1.0, ac)
			who.set_aura(true, ac, 1.0)
			who.position.x = lerpf(0.55, 1.0, smoothstep(0.1, 0.8, ph_t))
			if ph_t > 0.75 and not bits.has("last"):
				bits["last"] = true
				who.play("p/calm", 0.6, true, 0.25)
				_foot(1.5)
				main.fx.sound("boom", 0.6, 2.0)
		4:
			_odio_end(delta, vo, ac)


func _odio_nox(_delta: float, vo, nx, orb: Node3D) -> void:
	if not bits.has("cast") and ph_t > 0.35:
		bits["cast"] = true
		vo.play("p/beam_fire", 1.0, true, 0.1)
		main.fx.sound("beamcharge", 1.2, -4.0)
	# ela chega correndo de lado e abre os braços
	nx.position = Vector3(-1.6, 0, -4.2).lerp(Vector3(-1.15, 0, 0), smoothstep(0.45, 1.05, ph_t)) if ph_t < 1.32 else nx.position
	nx.rotation.y = PI if ph_t < 0.85 else -PI * 0.5
	if ph_t > 0.95 and ph_t < 1.32:
		if not bits.has("arms"):
			bits["arms"] = true
			nx.play("p/calm", 0.8, true, 0.05)
			nx.feel = "shout"
		var n: Vector3 = nx.global_position
		nx.reach = {"l": [n + Vector3(0.15, 1.35, -0.75), 1.0], "r": [n + Vector3(0.15, 1.35, 0.75), 1.0]}
	if ph_t > 0.72 and ph_t < 1.30:
		if not orb.visible:
			orb.visible = true
			main.fx.sound("blast", 0.7, 2.0)
		orb.position = Vector3(2.0, 1.25, 0).lerp(Vector3(-0.85, 1.2, 0), (ph_t - 0.72) / 0.58)
	elif ph_t >= 1.30 and not bits.has("boom"):
		bits["boom"] = true
		orb.visible = false
		nx.reach.clear()
		nx.feel = "hurt"
		nx.play("p/hurt_head", 0.6, true, 0.02)
		main.fx.flash(global_position + Vector3(-0.8, 1.2, 0), Color.WHITE, 4.0)
		main.fx.ring_facing(global_position + Vector3(-0.8, 1.2, 0), Vector3.RIGHT, Color(0.8, 0.4, 1.0), 4.0)
		main.fx.sound("boom", 0.8, 3.0)
		main.ajustes.buzz(150)
		bits["jolt"] = 1.0
	if ph_t > 1.32:
		# cai aos pés dele
		if ph_t > 1.55 and not bits.has("fall"):
			bits["fall"] = true
			nx.play("Death01", 1.1, true, 0.1)
		nx.position = nx.position.lerp(Vector3(-1.5, 0, 0.55), 1.0 - exp(-3.0 * _delta))
		if ph_t > 2.4:
			nx.blink_t = -0.07 + _delta


# cada pisada racha o chão
func _foot(size := 0.8) -> void:
	var p: Vector3 = to_local(who.bone_at("foot_l" if bits["step"] % 2 == 0 else "foot_r"))
	p.y = 0.0
	bits["step"] += 1
	_crack(p, size, Color(0.56, 0.51, 0.52))
	main.fx.sound("crack", randf_range(0.6, 0.75), 0.0)
	main.fx.sound("heavy", 0.5, 0.0)
	main.fx.dust(to_global(p), 5, 1.4)
	main.fx.ring(to_global(p + Vector3(0, 0.05, 0)), Color(1, 1, 1, 0.5), 2.4 * size + 0.8, 0.3)
	main.ajustes.buzz(60)
	bits["jolt"] = 0.7


func _odio_walk(delta: float, vo, orb: Node3D, ac: Color) -> void:
	bits["nx"].blink_t = -0.07 + delta
	if ph_t < 2.6:
		# olha para ela. O coração falha. A arquibancada completa
		who.feel = "hurt" if ph_t < 0.9 else "hate"
		who.gaze = to_global(Vector3(-1.4, 0.2, 0.6)).lerp(vo.bone_at("Head"), smoothstep(1.7, 2.3, ph_t))
		for q in [[0.25, "a"], [0.85, "b"]]:
			if ph_t > q[0] and not bits.has(q[1]):
				bits[q[1]] = true
				_heart(-4.0)
		if ph_t > 1.55 and not bits.has("crowd"):
			bits["crowd"] = true
			main.fx.sound("boom", 0.55, 4.0)
			main.ajustes.buzz(120)
			bits["jolt"] = 0.6
			who.set_form(2, ac)
			who.play("p/calm", 0.7, true, 0.25)
			main.fx.sound("zap", 0.7, 2.0)
			main.fx.ring(who.global_position + Vector3(0, 0.3, 0), Color.WHITE, 7.0, 0.5)
		who.crackle(delta, 1.0 if bits.has("crowd") else 0.2, ac)
		who.set_aura(true, ac, 1.0 if bits.has("crowd") else 0.3)
		return
	who.feel = "hate"
	who.gaze = vo.bone_at("Head")
	who.crackle(delta, 1.0, ac)
	who.set_aura(true, ac, 1.0)
	vo.feel = "hurt" if ph_t > 7.2 else ""
	if not bits.has("walk"):
		bits["walk"] = true
		who.play("Walk_Loop", 0.62, true, 0.25)
	var k := clampf((ph_t - 2.6) / 6.6, 0.0, 1.0)
	who.position.x = lerpf(-2.3, 0.55, k)
	# a passada marca o som: um pé no chão a cada meia volta da animação
	var a: float = who.anim.current_animation_position / maxf(who.anim.current_animation_length, 0.01)
	var half := int(a * 2.0)
	if half != int(bits.get("half", half)) and ph_t > 2.9:
		_foot()
	bits["half"] = half
	# a rajada do Vorath: um tapa, sem parar de andar
	if ph_t > 6.0 and ph_t < 6.42:
		if not bits.has("shot"):
			bits["shot"] = true
			vo.play("p/beam_fire", 1.3, true, 0.08)
			main.fx.sound("blast", 0.8, 0.0)
			orb.visible = true
		orb.position = Vector3(2.1, 1.3, 0).lerp(Vector3(who.position.x + 0.5, 1.35, 0.1), (ph_t - 6.0) / 0.42)
	elif ph_t >= 6.42 and ph_t < 6.95:
		if not bits.has("slap"):
			bits["slap"] = true
			main.fx.sound("heavy", 1.1, 3.0)
			main.fx.flash(orb.global_position, Color.WHITE, 2.0)
			bits["jolt"] = 0.6
		orb.position += Vector3(2.0, 5.0, -16.0) * delta
	elif ph_t >= 6.95 and not bits.has("far"):
		bits["far"] = true
		orb.visible = false
		main.fx.flash(orb.global_position, Color(0.8, 0.5, 1.0), 5.0)
		main.fx.ring(orb.global_position, Color(0.8, 0.5, 1.0), 6.0, 0.5)
		main.fx.sound("boom", 1.0, 0.0)
		vo.play("p/back", 0.8, true, 0.2)
	if ph_t > 6.28 and ph_t < 6.8:
		var h: Vector3 = who.global_position
		var s := smoothstep(6.28, 6.5, ph_t)
		who.reach = {"r": [h + Vector3(0.5, 1.35, 0.25).lerp(Vector3(0.25, 1.55, -0.75), s), minf(1.0, (ph_t - 6.28) * 9.0)]}
	else:
		who.reach.clear()


func _odio_end(delta: float, vo, ac: Color) -> void:
	who.feel = "hate"
	who.crackle(delta, 1.0, ac)
	if ph_t < 0.28:
		vo.feel = "shout"
		return
	if not bits.has("gone"):
		bits["gone"] = true
		who.visible = false
		who.bolts.visible = false
		main.fx.sound("teleport", 0.8, 2.0)
		main.fx.ink(who.global_position, ac)
		vo.feel = "hurt"
	if ph_t > 0.72 and not bits.has("in"):
		# o soco já entrou
		bits["in"] = true
		who.visible = true
		who.bolts.visible = true
		who.position = Vector3(vo.position.x - 0.78, 0, 0)
		who.play("p/body", 1.0, true, 0.0)
		who.anim.seek(Poses.times["body"][1], true)
		who.anim.speed_scale = 0.0
		vo.play("p/hurt_gut", 0.35, true, 0.03)
		main.fx.impact(vo.global_position + Vector3(-0.2, 1.15, 0), true, Vector3.RIGHT)
		main.fx.ring_facing(vo.global_position + Vector3(0.3, 1.15, 0), Vector3.RIGHT, Color.WHITE, 6.0)
		main.fx.fury(vo.global_position + Vector3(-0.15, 1.15, 0), ac, 3, true, false, who.global_position)
		main.fx.sound("heavy", 0.6, 5.0)
		main.fx.sound("boom", 0.7, 3.0)
		main.ajustes.buzz(300)
		_crack(Vector3(vo.position.x - 0.7, 0, 0), 1.6, Color(0.56, 0.51, 0.52))
		bits["jolt"] = 1.3
	if bits.has("in"):
		vo.position.x += delta * 0.5
		who.set_aura(true, ac, 1.1)


func _odio_cam(c: Camera3D) -> void:
	var g := global_position
	var j: float = bits["jolt"] * 0.05
	var sh := Vector3(randf_range(-j, j), randf_range(-j, j), randf_range(-j, j))
	var h: Vector3 = who.bone_at("Head")
	var v: Vector3 = bits["vo"].bone_at("Head")
	c.fov = 44.0
	var from := g + Vector3(0.2, 1.5, 6.2)
	var to := g + Vector3(0.1, 1.05, 0)
	if ph == 1 and ph_t > 1.25 and ph_t < 3.35:
		# ela caindo, ele vendo
		from = g + Vector3(-0.2, 0.75, 3.1)
		to = g + Vector3(-1.75, 0.85, 0)
	elif ph == 1 and ph_t >= 3.35 or ph == 2 and ph_t > 9.0 or ph == 4 and ph_t < 0.28:
		# o rosto do Vorath
		c.fov = 34.0
		from = v + Vector3(-1.5, -0.12, 0.85)
		to = v + Vector3(0, -0.02, 0)
	elif ph == 2:
		if ph_t < 2.6:
			c.fov = lerpf(34.0, 25.0, ph_t / 2.6)
			from = h + Vector3(1.45, -0.05, 0.75)
			to = h + Vector3(0, 0.03, 0)
		elif ph_t < 4.4:
			# só os pés
			c.fov = 40.0
			from = g + Vector3(who.position.x + 1.7, 0.28, 1.5)
			to = g + Vector3(who.position.x + 0.1, 0.32, 0)
		elif ph_t < 5.9:
			# o ódio no rosto, a câmera recua no passo dele
			c.fov = 28.0
			from = h + Vector3(1.6, -0.10, 0.42)
			to = h + Vector3(0, 0.02, 0)
		elif ph_t < 7.2:
			from = g + Vector3(0.6, 1.25, 5.0)
			to = g + Vector3(0.7, 1.15, 0)
		else:
			# por trás do Vorath, ele vindo
			c.fov = 40.0
			from = g + Vector3(4.3, 1.85, 1.0)
			to = g + Vector3(0.6, 1.15, 0)
	elif ph == 3:
		c.fov = 44.0
		from = g + Vector3(2.5, 0.35, 1.5)
		to = g + Vector3(0.95, 0.75, 0)
	elif ph == 4:
		if ph_t < 0.72:
			from = g + Vector3(4.6, 1.75, 1.6)
			to = g + Vector3(1.0, 1.1, 0)
		else:
			c.fov = 40.0
			from = g + Vector3(2.2, 0.9, 3.0)
			to = g + Vector3(2.5, 1.15, 0)
	c.global_position = from + sh
	c.look_at(to + sh, Vector3.UP)
