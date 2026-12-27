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
		"porta":
			_porta()
		"prato":
			_prato()
		"despertar":
			_despertar()
		"odio":
			_odio()
		"gravidade":
			_gravidade()
		"louca":
			_louca()
		"telao":
			_telao()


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
	var pl: Node3D = main.player
	main.camera.global_position = pl.global_position - pl.global_transform.basis.z * 1.9 + Vector3(0.4, 1.6, 0)
	main.camera.look_at(pl.global_position + Vector3(0, 1.45, 0), Vector3.UP)
	main.fx.loop_sound("suga", false)
	main.fx.loop_sound("ferve", false)


# material pelo jeito da cor: marrom vira tábua, cinza vira pedra, claro vira reboco, verde vira capim
static var skins := {}

func _skin(m: StandardMaterial3D, c: Color, big: float) -> void:
	if big < 0.45:
		return
	var k := "reboco"
	if c.s > 0.28 and c.h > 0.18 and c.h < 0.45:
		k = "capim"
	elif c.s > 0.22 and (c.h < 0.13 or c.h > 0.95):
		k = "tabua" if c.v < 0.80 else "reboco"
	elif c.s < 0.25 and c.v < 0.72 and c.v > 0.22:
		k = "pedra"
	if not skins.has(k):
		var src: Image = (main.world.tex["chao" if k == "capim" else "obra"] as ImageTexture).get_image()
		src.clear_mipmaps()
		var ch: int = {"reboco": 0, "tabua": 1, "pedra": 3, "capim": 0}[k]
		var d := src.get_data()
		var o := PackedByteArray()
		o.resize(src.get_width() * src.get_height())
		var lo: float = {"reboco": 0.62, "tabua": 0.42, "pedra": 0.44, "capim": 0.50}[k]
		for i in o.size():
			o[i] = int(255.0 * minf(1.0, lo + (1.0 - lo) * 1.25 * d[i * 4 + ch] / 255.0))
		var im := Image.create_from_data(src.get_width(), src.get_height(), false, Image.FORMAT_L8, o)
		var nm := Image.create_from_data(src.get_width(), src.get_height(), false, Image.FORMAT_L8, o)
		nm.convert(Image.FORMAT_RGBA8)
		nm.bump_map_to_normal_map(3.0)
		im.generate_mipmaps()
		nm.generate_mipmaps()
		skins[k] = [ImageTexture.create_from_image(im), ImageTexture.create_from_image(nm)]
	m.albedo_texture = skins[k][0]
	m.normal_enabled = true
	m.normal_texture = skins[k][1]
	m.normal_scale = 0.7
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * float({"reboco": 0.34, "tabua": 0.55, "pedra": 0.40, "capim": 0.45}[k])


func _box(at: Vector3, s: Vector3, c: Color, glow := false, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if not glow:
		_skin(m, c, maxf(s.x, maxf(s.y, s.z)))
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
	var cap := BoneAttachment3D.new()
	cap.bone_name = "Head"
	who.skeleton.add_child(cap)
	var top := _ball(cap, Vector3(0.092, 0.080, 0.104), Vector3.ZERO, Color(0.96, 0.92, 0.80))
	top.transform = who.skeleton.get_bone_global_rest(who.skeleton.find_bone("Head")).affine_inverse() * Transform3D(Basis().scaled(Vector3(0.092, 0.080, 0.104)), Vector3(0, 1.758, -0.010))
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
	if kind == "porta":
		_porta_move(delta)
		return
	if kind == "prato":
		_prato_move(delta)
		return
	if kind == "despertar":
		_despertar_move(delta)
		return
	if kind == "odio":
		_odio_move(delta)
		return
	if kind == "louca":
		_louca_move(delta)
		return
	if kind == "telao":
		_telao_move(delta)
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
		"porta":
			_porta_cam(c)
		"prato":
			c.fov = 38.0
			c.global_position = global_position + Vector3(-0.42 + minf(ph_t, 9.0) * 0.03, 1.62, 3.1 - minf(ph_t, 9.0) * 0.10)
			c.look_at(global_position + Vector3(-0.25, 1.22, 0), Vector3.UP)
		"despertar":
			_despertar_cam(c)
		"odio":
			_odio_cam(c)
		"louca":
			_louca_cam(c)
		"telao":
			c.fov = 40.0
			var j: float = 0.0
			for b in [0.55, 1.55]:
				j = maxf(j, 0.07 - absf(ph_t - b - 0.1) * 0.35 if ph == 2 else 0.0)
			c.global_position = global_position + Vector3(0.7 + randf_range(-j, j), 0.95 + randf_range(-j, j), 6.0 - minf(t, 10.0) * 0.05)
			c.look_at(global_position + Vector3(0, 1.45, 0), Vector3.UP)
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


# bola vira fumaça: cartão macio que olha para a câmera
func _smoke(mi: MeshInstance3D) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 3.0)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: StandardMaterial3D = mi.material_override
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = load("res://sky/fumaca.png")


func _ball(p: Node3D, r: Vector3, at: Vector3, c: Color) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 16
	s.rings = 8
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.roughness = 0.7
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
		var sc: float = f.model.scale.y
		var hy := 1.60
		var c := Node3D.new()      # o queijo cresce junto com quem está dentro
		n.add_child(c)
		c.scale = Vector3.ONE * sc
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
		c.add_child(mi)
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
		c.add_child(ri)
		ri.position = Vector3(0, hy - 0.22, -0.05)
		ri.rotation.x = PI * 0.5
		for h in [[-0.45, 0.10, 0.10], [0.42, 0.22, 0.13], [0.30, -0.42, 0.12], [-0.30, -0.45, 0.08], [0.0, -0.58, 0.07], [-0.55, -0.20, 0.07], [0.56, -0.12, 0.06]]:
			_ball(c, Vector3(h[2], h[2], 0.02), Vector3(h[0] * (1.0 if i == 0 else -1.0), hy - 0.22 + h[1], -0.028), Color(0.80, 0.56, 0.12))
		# abertura escura em volta do rosto
		_ball(c, Vector3(0.215, 0.235, 0.015), Vector3(0, hy + 0.045, -0.026), Color(0.30, 0.17, 0.05))
		# rolo de queijo em volta do pescoço: a cabeça sai de dentro dele
		var col := TorusMesh.new()
		col.inner_radius = 0.060
		col.outer_radius = 0.190
		col.rings = 28
		var ci := MeshInstance3D.new()
		ci.mesh = col
		ci.material_override = rm
		c.add_child(ci)
		ci.position = Vector3(0, hy - 0.085, 0.09)
		ci.scale = Vector3(1.0, 0.8, 0.95)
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
	if kind in ["vazia", "nox", "gravidade", "despertar", "odio", "porta", "prato", "louca", "telao"]:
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
					main.fx.sound("splat", 1.0, 0.0)
					main.fx.sound("risada_dela", 1.0, -1.0)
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
		main.fx.sound("pedrao", 1.0, 3.0)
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
		_smoke(m)
		bits["steam"].append(m)


func _vazia_move(delta: float) -> void:
	ph_t += delta
	main.fx.loop_sound("ferve", true)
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
	if kind == "porta":
		return [0.0, 1.0, 1.6, 2.6, 4.2, 4.6, 2.0, 4.2, 2.6, 6.5, 3.6, 3.4, 9.0, 15.0, 8.5, 10.5][n]
	if kind == "prato":
		return 9.0
	if kind == "despertar":
		return [0.0, 3.2, 3.6, 7.4, 3.0][n]
	if kind == "odio":
		return [0.0, 3.4, 9.2, 1.7, 1.75][n]
	if kind == "louca":
		return [0.0, 1.0, 1.4, 1.2, 2.8, 2.6, 4.2, 2.2][n]
	if kind == "telao":
		return [0.0, 1.0, 2.6][n]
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
			main.fx.sound("desliga", 1.0, 0.0)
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
				main.fx.sound("moeda", 1.0, -4.0)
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
	# orelha de gato vem no próprio penteado; sem orelha, o mesmo penteado sem ela
	var gata: bool = int(d.get("extra", 0)) == 1
	d["hair"] = Look.HAIRS.find("Gatinha" if gata else "Maria-chiquinha")
	if gata:
		d["extra"] = 0
	d["alt"] = 0
	d["peso"] = 0
	for k in Look.AJUSTE:
		d[k] = 5
	d.merge({"base": 1, "rosto": 1, "sex": 1, "corpo": 1, "build": 1, "marks": 0, "cut": 3, "cima": 5, "baixo": 4, "pes": 1, "est": 11, "c1": 6, "c2": 4, "c3": 8, "b1": 7, "s1": 7, "height": 1, "brows": 1, "faixa": 0, "voice": 2, "mood": 0, "acc": 0, "beard": 0, "acess": 0, "cabeca": 1, "cinto": 1, "luva": 4, "luvac": 5}, true)
	d.erase("auto")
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
	main.fx.sound("coracao", pitch / 0.42, vol + 5.0)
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
			main.fx.sound("raio", 1.0, 0.0)
	if ph_t > 1.62 and not bits.has("vira"):
		bits["vira"] = true
		main.fx.sound("vira", 1.0, 4.0)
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
	main.fx.sound("pisada", 1.0, 3.0)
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
			main.fx.sound("torcida", 1.0, 4.0)
			main.ajustes.buzz(120)
			bits["jolt"] = 0.6
			who.set_form(2, ac)
			who.play("p/calm", 0.7, true, 0.25)
			main.fx.sound("raio", 0.8, 3.0)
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
			main.fx.sound("tapa", 1.0, 3.0)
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


# ---- o final: a placa, a despedida e a porta
const FACES := ["Ione", "Nox", "Mirel", "Tavo", "Oskar", "Luma", "Vorath"]

func _porta() -> void:
	ph = 1
	ph_t = 0.0
	clock0 = main.world.clock
	main.world.clock = 0.745
	bits = {"jolt": 0.0, "gap": 0.0, "leaf": [], "bits": [], "run": [], "beat": 0.8, "gapbeat": 0.9, "sm": 0.0}
	var stone := Color(0.50, 0.46, 0.48)
	_box(Vector3(0, -0.5, 6), Vector3(60, 1.0, 40), stone)
	_box(Vector3(-9.6, 4.0, -3.4), Vector3(14, 10.0, 0.9), Color(0.34, 0.29, 0.37))
	_box(Vector3(9.6, 4.0, -3.4), Vector3(14, 10.0, 0.9), Color(0.34, 0.29, 0.37))
	_box(Vector3(0, 7.0, -3.4), Vector3(6, 4.0, 0.9), Color(0.34, 0.29, 0.37))
	for x in [-2.75, 2.75]:
		_box(Vector3(x, 2.5, -3.1), Vector3(0.5, 5.4, 0.9), Color(0.24, 0.21, 0.29))
	# o que tem do outro lado
	bits["void"] = _box(Vector3(0, 2.5, -4.1), Vector3(5.2, 5.4, 0.1), Color(0.86, 0.66, 1.0), true)
	for sd in [-1.0, 1.0]:
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(1.25 * sd, 0, -3.0)
		for q in [[Vector3(0, 2.5, 0), Vector3(2.5, 5.0, 0.35), Color(0.30, 0.25, 0.36)], [Vector3(0, 4.2, 0.2), Vector3(2.3, 0.18, 0.12), Color(0.62, 0.50, 0.28)], [Vector3(0, 0.8, 0.2), Vector3(2.3, 0.18, 0.12), Color(0.62, 0.50, 0.28)], [Vector3(-1.0 * sd, 1.6, 0.26), Vector3(0.10, 0.75, 0.14), Color(0.72, 0.60, 0.34)]]:
			_box(q[0], q[1], q[2]).reparent(n, false)
		bits["leaf"].append(n)
	# a placa, encardida
	var pl := _box(Vector3(0.0, 2.35, 0.22), Vector3(1.0, 0.36, 0.05), Color(0.78, 0.72, 0.58))
	pl.reparent(bits["leaf"][1], false)
	var l := Label3D.new()
	l.text = "PUXE"
	l.font_size = 120
	l.pixel_size = 0.0024
	l.modulate = Color(0.16, 0.12, 0.12)
	l.outline_size = 0
	bits["leaf"][1].add_child(l)
	l.position = Vector3(0.0, 2.35, 0.26)
	for q in [Vector3(-0.32, 2.42, 0.255), Vector3(0.38, 2.27, 0.255), Vector3(0.1, 2.22, 0.255)]:
		_ball(self, Vector3(0.13, 0.05, 0.004), q, Color(0.45, 0.38, 0.30)).reparent(bits["leaf"][1], false)
	# a máquina de empurrar
	var mc := Node3D.new()
	add_child(mc)
	bits["machine"] = mc
	mc.position = Vector3(0, 0, 13.5)
	for q in [[Vector3(0, 1.9, 0.6), Vector3(4.4, 3.0, 3.0), Color(0.42, 0.26, 0.24)], [Vector3(0, 2.0, -1.7), Vector3(1.0, 1.0, 2.6), Color(0.58, 0.58, 0.64)], [Vector3(0, 2.0, -3.1), Vector3(2.4, 2.4, 0.4), Color(0.72, 0.60, 0.30)], [Vector3(-1.5, 3.9, 1.0), Vector3(0.5, 1.6, 0.5), Color(0.20, 0.19, 0.23)], [Vector3(1.5, 3.9, 1.0), Vector3(0.5, 1.6, 0.5), Color(0.20, 0.19, 0.23)]]:
		_box(q[0], q[1], q[2]).reparent(mc, false)
	for x in [-2.3, 2.3]:
		for z in [-0.4, 1.6]:
			_ball(self, Vector3(0.22, 0.75, 0.75), Vector3(x, 0.75, z), Color(0.16, 0.15, 0.19)).reparent(mc, false)
	var em := Label3D.new()
	em.text = "EMPURRADOR 3000"
	em.font_size = 90
	em.pixel_size = 0.0035
	em.modulate = Color(1.0, 0.85, 0.45)
	mc.add_child(em)
	em.position = Vector3(0, 3.95, -0.93)
	em.rotation.y = PI
	var S = main.Story.CH
	who = _man(main.player.look, Vector3(-0.32, 0, -0.5), -PI * 0.5 - 0.3)
	bits["cast"] = {
		"Ione": _man(S[0]["mlook"], Vector3(0.45, 0, -0.4), PI * 0.5 + 0.3),
		"Nox": _man(_nox_look(), Vector3(-1.1, 0, 0.7), 0.0),
		"Mirel": _man(S[2]["mlook"], Vector3(-2.1, 0, 1.2), -0.2),
		"Tavo": _man(S[1]["mlook"], Vector3(1.7, 0, 0.9), 0.25),
		"Oskar": _man(S[2]["look"], Vector3(2.7, 0, 1.6), 0.4),
		"Luma": _man(S[3]["mlook"], Vector3(0.4, 0, 1.6), 0.1),
		"Vorath": _man(S[4]["look"], Vector3(-0.35, 0, 3.4), 0.0),
	}
	# pó e lascas que a porta suga
	for i in 40:
		var s := randf_range(0.02, 0.075)
		var b := _box(Vector3(randf_range(-4, 4), randf_range(0.1, 4), randf_range(0, 9)), Vector3(s, s, s * 1.6), stone.darkened(randf() * 0.5))
		b.visible = false
		bits["bits"].append([b, randf_range(5.0, 11.0)])
	# a panela
	var pot := CylinderMesh.new()
	pot.top_radius = 0.19
	pot.bottom_radius = 0.17
	pot.height = 0.22
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.17, 0.17, 0.21)
	var p := MeshInstance3D.new()
	p.mesh = pot
	p.material_override = pm
	add_child(p)
	p.visible = false
	bits["pot"] = p


# quem está falando agora, sem o título
func _talker() -> String:
	var n: String = main.talk.who_now
	for k in FACES:
		if n.contains(k):
			return k
	return "@" if n == "@" else ""


func _hold(k := 1.0) -> void:
	# as duas mãos nas folhas da porta
	var g: float = bits["gap"]
	var w: Vector3 = global_position + who.position
	var y: float = 1.16 * who.model.scale.y
	who.reach = {"l": [w + Vector3(-clampf(g * 0.5, 0.30, 0.62), y, -0.42), k, Vector3(-0.2, 0.9, -0.3), Vector3(0.9, 0, 0.3), 0.55], "r": [w + Vector3(clampf(g * 0.5, 0.30, 0.62), y, -0.42), k, Vector3(0.2, 0.9, -0.3), Vector3(-0.9, 0, 0.3), 0.55]}


func _set_tears(f, k: float) -> void:
	f.face_mat.set_shader_parameter("tears", clampf(k, 0.0, 1.0))


func _porta_move(delta: float) -> void:
	ph_t += delta
	bits["jolt"] = maxf(0.0, bits["jolt"] - delta * 1.8)
	var cast: Dictionary = bits["cast"]
	var tk := _talker()
	var said: Vector2 = main.talk.lip()
	who.lip = said if tk == "@" else Vector2(-1, 0)
	bits["machine"].visible = ph < 13
	if ph < 5:
		for k in cast:
			cast[k].visible = ph > 2 or k == "Ione"
	for k in cast:
		cast[k].lip = said if tk == k else Vector2(-1, 0)
	var ac: Color = main.player.aura_color
	var g: float = bits["gap"]
	# a força da porta
	if ph >= 4 and ph < 14:
		main.fx.loop_sound("suga", true)
		for q in bits["bits"]:
			var b: MeshInstance3D = q[0]
			# nunca na cara da câmera
			b.visible = (ph < 13 or g > 0.25) and b.global_position.distance_to(main.camera.global_position) > 1.7
			b.position += (Vector3(0, 1.8, -3.6) - b.position).normalized() * q[1] * delta
			b.rotation += Vector3(4, 3, 5) * delta
			if b.position.z < -3.0:
				b.position = Vector3(randf_range(-5, 5), randf_range(0.1, 4.5), randf_range(5, 11))
		_tint(bits["void"], Color(0.86, 0.66, 1.0).lerp(Color(1, 0.95, 1), 0.5 + 0.5 * sin(t * 9.0)))
	else:
		main.fx.loop_sound("suga", false)
	for i in 2:
		var sd := -1.0 if i == 0 else 1.0
		bits["leaf"][i].position.x = sd * (1.25 + bits["gap"] * 0.5) + (sin(t * 43.0 + i) * 0.012 if ph >= 4 and ph < 14 else 0.0)
	match ph:
		1, 2:
			who.gaze = cast["Ione"].bone_at("Head") if ph == 1 else to_global(Vector3(1.2, 2.3, -3.0))
			cast["Ione"].gaze = who.bone_at("Head") if ph == 1 else to_global(Vector3(1.2, 2.3, -3.0))
		3:
			# todo mundo se vira para ele
			for k in cast:
				if k != "Vorath":
					cast[k].rotation.y = lerp_angle(cast[k].rotation.y, PI + (0.3 if cast[k].position.x > 0 else -0.3), 1.0 - exp(-5.0 * delta))
					cast[k].gaze = cast["Vorath"].bone_at("Head")
			who.rotation.y = lerp_angle(who.rotation.y, PI, 1.0 - exp(-5.0 * delta))
			who.gaze = cast["Vorath"].bone_at("Head")
			cast["Vorath"].feel = "talk"
			if ph_t > 0.9 and not bits.has("vapor"):
				bits["vapor"] = true
				main.fx.sound("vapor", 1.0, -2.0)
			cast["Vorath"].gaze = to_global(Vector3(2.0, 0.6, 1.0)) if ph_t > 1.2 else to_global(Vector3(1.2, 2.3, -3.0))
		4:
			_porta_open(delta, cast)
		5:
			_hold()
			_shirt()
		6:
			_hold()
			for k in cast:
				cast[k].feel = "hurt"
		7:
			_hold()
			var ta = cast["Tavo"]
			ta.feel = "happy" if ph_t < 1.3 else "cry"
			_set_tears(ta, (ph_t - 0.9) / 1.6)
			if ph_t > 1.5 and not bits.has("knees"):
				bits["knees"] = true
				ta.play("p/hurt_gut", 0.35, true, 0.35)
			if ph_t > 2.0:
				ta.anim.speed_scale = 0.0
				ta.position.y = lerpf(ta.position.y, -0.20, 1.0 - exp(-4.0 * delta))
		8:
			# não responde nada; só sorri
			_hold()
			who.feel = "smile"
		9:
			# a canção de ninar; ela não consegue direito
			_hold()
			var nx = cast["Nox"]
			nx.feel = "cry"
			nx.lip = Vector2(0.14 + 0.12 * sin(t * 2.4), 0.35)
			nx.gaze = who.bone_at("Head")
			_set_tears(nx, ph_t / 3.0)
			who.feel = "smile"
		10:
			_porta_cough(delta)
		11:
			_hold()
			who.feel = "smile"
			_leave(delta, cast, ["Mirel", "Tavo", "Oskar", "Nox", "Vorath"])
			for k in ["Mirel", "Oskar", "Luma"]:
				_set_tears(cast[k], ph_t / 2.0)
			cast["Ione"].feel = "cry"
		12:
			_porta_last(delta, cast, ac)
		13:
			_porta_long(delta, cast, ac)
		14:
			_porta_end(delta)
		15:
			_porta_wait(delta, cast)
	if ph in [5, 6, 7, 8, 9, 10, 11]:
		for k in cast:
			if ph != 11 or k in ["Ione", "Luma"]:
				cast[k].gaze = who.bone_at("Head")
		# de costas, o rosto por cima do ombro
		if ph > 5 or ph_t > 2.6:
			who.rotation.y = lerp_angle(who.rotation.y, 0.75, 1.0 - exp(-4.0 * delta))
			who.gaze = to_global(who.position + Vector3(-1.6, 1.55, 0.95))
	if ph == 11:
		var io = cast["Ione"]
		_set_tears(io, 0.4 + ph_t * 0.03)
		who.crackle(delta, 0.25, ac)
		_set_tears(who, clampf((ph_t - 14.0) / 6.0, 0.0, 0.7))


func _porta_open(delta: float, cast: Dictionary) -> void:
	if ph_t > 0.35 and not bits.has("open"):
		bits["open"] = true
		main.fx.sound("porta_abre", 1.0, 5.0)
		main.fx.flash(to_global(Vector3(0, 2, -2.6)), Color(0.9, 0.7, 1.0), 7.0)
		main.ajustes.buzz(300)
		bits["jolt"] = 1.4
		for k in cast:
			cast[k].feel = "shout"
	if ph_t > 0.35 and ph_t < 2.0:
		bits["gap"] = minf(1.9, bits["gap"] + delta * 2.6)
		bits["jolt"] = maxf(bits["jolt"], 0.35)
	for k in cast:
		cast[k].rotation.y = lerp_angle(cast[k].rotation.y, -0.12 * cast[k].position.x, 1.0 - exp(-7.0 * delta))
		cast[k].gaze = to_global(Vector3(0, 1.6, -2.4))
	# ele corre e segura
	who.rotation.y = lerp_angle(who.rotation.y, 0.0, 1.0 - exp(-9.0 * delta))
	who.gaze = to_global(Vector3(0, 1.7, -4.0))
	if ph_t > 1.5 and ph_t < 2.1:
		if not bits.has("dash"):
			bits["dash"] = true
			who.play("Jog_Fwd_Loop", 1.8, true, 0.08)
			main.fx.sound("whoosh", 0.9)
		who.position = Vector3(-0.32, 0, -0.5).lerp(Vector3(0, 0, -2.42), smoothstep(1.5, 2.1, ph_t))
	elif ph_t >= 2.1:
		if not bits.has("grab"):
			bits["grab"] = true
			who.play("p/calm", 0.7, true, 0.12)
			main.fx.sound("heavy", 0.6, 4.0)
			main.fx.sound("block", 0.6, 2.0)
			main.fx.dust(who.global_position, 8, 2.0)
			_crack(Vector3(0, 0, -2.42), 0.9, Color(0.50, 0.46, 0.48))
			bits["jolt"] = 1.0
			cast["Ione"].position = Vector3(0.75, 0, 0.35)
			cast["Vorath"].position = Vector3(-2.9, 0, 2.2)
		bits["gap"] = lerpf(bits["gap"], 1.15, 1.0 - exp(-5.0 * delta))
		who.position = Vector3(0, 0, -2.42)
		who.feel = "effort"
		_hold(clampf((ph_t - 2.1) * 7.0, 0.0, 1.0))


# rasga a camisa, se tiver
func _shirt() -> void:
	who.feel = "yell" if ph_t < 1.9 else "effort"
	if ph_t > 0.9 and not bits.has("shirt"):
		bits["shirt"] = true
		main.fx.voice("voz_impeto", main.player.tone, 3.0)
		main.fx.sound("rasga", 1.0, 4.0)
		bits["jolt"] = 0.9
		var d: Dictionary = main.player.look.duplicate()
		if int(d.get("cut", 0)) != 5:
			var c: Color = Look.CLOTH[d["c1"]]
			d["cut"] = 5
			d["acc"] = 0
			who.apply_look(d)
			for i in 22:
				var s := randf_range(0.06, 0.17)
				var b := _box(who.position + Vector3(randf_range(-0.3, 0.3), randf_range(1.0, 1.6), randf_range(-0.15, 0.2)), Vector3(s, s * 0.7, 0.012), c.darkened(randf() * 0.3))
				b.rotation = Vector3(randf(), randf(), randf()) * TAU
				var tw := b.create_tween()
				tw.tween_property(b, "position", b.position + Vector3(randf_range(-2.2, 2.2), randf_range(-0.2, 1.4), randf_range(0.6, 3.0)), randf_range(0.5, 1.1)).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(b, "rotation", b.rotation + Vector3(9, 7, 5), 1.0)
				tw.tween_property(b, "position:y", 0.01, 0.6)


func _porta_cough(delta: float) -> void:
	_hold()
	var hit := 0.0
	for q in [0.15, 0.51, 1.35, 1.72]:
		hit = maxf(hit, exp(-9.0 * absf(ph_t - q)))
		var k := "c%d" % int(q * 100)
		if ph_t > q and not bits.has(k):
			bits[k] = true
			if q in [0.15, 1.35]:
				main.fx.sound("tosse" if q < 1.0 else "tosse2", 1.0, 4.0)
			main.ajustes.buzz(140)
			bits["jolt"] = 0.4
			var m: Vector3 = to_local(who.bone_at("Head")) + Vector3(-0.10, -0.03, 0.03)
			for i in 9:
				var b := _ball(self, Vector3.ONE * randf_range(0.007, 0.018), m, Color(0.62, 0.03, 0.06))
				var tw := b.create_tween()
				var to := m + Vector3(randf_range(-0.55, -0.12), randf_range(-0.12, 0.12), randf_range(-0.2, 0.25))
				tw.tween_property(b, "position", to, 0.16)
				tw.tween_property(b, "position", Vector3(to.x - 0.15, 0.01, to.z), 0.34).set_ease(Tween.EASE_IN)
	who.feel = "hurt" if ph_t < 2.2 else "smile"
	who.lip = Vector2(0.95 * hit, 0.4) if hit > 0.2 else Vector2(-1, 0)
	who.position.y = -0.05 * hit
	who.face_mat.set_shader_parameter("blood", clampf((ph_t - 0.2) / 1.4, 0.0, 1.0))
	bits["cast"]["Nox"].feel = "shout" if ph_t < 1.8 else "cry"
	bits["cast"]["Nox"].lip = Vector2(-1, 0)
	bits["gap"] = lerpf(bits["gap"], 1.15 + 0.35 * hit, 1.0 - exp(-12.0 * delta))


func _leave(delta: float, cast: Dictionary, names: Array) -> void:
	for k in names:
		var f = cast[k]
		if not f.has_meta("go"):
			f.set_meta("go", true)
			f.anim.speed_scale = 1.0
			f.position.y = 0.0
			f.play("Jog_Fwd_Loop", 1.0, true, 0.2)
			f.feel = "cry"
			f.gaze = Vector3.INF
		f.rotation.y = lerp_angle(f.rotation.y, PI + 0.12 * f.position.x, 1.0 - exp(-6.0 * delta))
		f.position += Vector3(0.10 * signf(f.position.x), 0, 1) * delta * 3.4
		if f.position.z > 14.0:
			f.on(false)


func _porta_last(delta: float, cast: Dictionary, ac: Color) -> void:
	_hold()
	var io = cast["Ione"]
	var lu = cast["Luma"]
	# a Luma leva a Ione, que vai olhando para trás
	io.feel = "cry"
	_set_tears(io, 1.0)
	_set_tears(lu, 1.0)
	if ph_t > 1.4:
		for f in [io, lu]:
			if not f.has_meta("go"):
				f.set_meta("go", true)
				f.play("Walk_Loop", 1.0, true, 0.25)
			f.rotation.y = lerp_angle(f.rotation.y, PI, 1.0 - exp(-4.0 * delta))
			f.position.z += delta * 1.5
		lu.position.x = lerpf(lu.position.x, io.position.x - 0.42, 1.0 - exp(-4.0 * delta))
		lu.position.z = lerpf(lu.position.z, io.position.z + 0.05, 1.0 - exp(-4.0 * delta))
		lu.reach = {"r": [io.global_position + Vector3(0.12, 1.32, 0.12), 0.9]}
		io.gaze = io.global_position + Vector3(-1.4, 1.5, -0.5)
	_set_tears(who, clampf(0.7 + ph_t * 0.1, 0.0, 1.0))
	if ph_t < 5.2:
		# sorri até ninguém mais estar olhando
		who.feel = "smile"
		who.rotation.y = 0.75
		who.gaze = to_global(who.position + Vector3(-1.6, 1.55, 0.95))
	else:
		who.feel = "hurt" if ph_t < 6.6 else "focus"
		who.rotation.y = lerp_angle(who.rotation.y, 0.0, 1.0 - exp(-3.0 * delta))
		who.gaze = to_global(Vector3(0, 1.75, -4.0))
	if ph_t > 7.0:
		if who.form != 3:
			# sem grito
			who.set_form(3, ac)
			main.fx.ring(who.global_position + Vector3(0, 0.3, 0), Color(1, 1, 1, 0.7), 9.0, 1.4)
			main.fx.sound("kistart", 0.6, -6.0)
			_heart(-2.0)
		who.set_aura(true, Color(0.92, 0.96, 1.0), 0.8)
		who.crackle(delta, 0.25, ac)


func _porta_long(delta: float, cast: Dictionary, ac: Color) -> void:
	# o povo saindo; a porta fecha aos poucos; as batidas vão ficando longe
	_hold()
	who.feel = "focus"
	who.set_aura(true, Color(0.92, 0.96, 1.0), lerpf(0.8, 0.15, ph_t / 14.0))
	who.crackle(delta, 0.3 * (1.0 - ph_t / 14.0), ac)
	bits["gap"] = lerpf(1.15, 0.0, smoothstep(5.0, 13.6, ph_t))
	bits["beat"] -= delta
	if bits["beat"] <= 0.0 and ph_t < 13.0:
		bits["gapbeat"] = float(bits["gapbeat"]) * 1.22
		bits["beat"] = bits["gapbeat"]
		_heart(lerpf(0.0, -9.0, ph_t / 13.0), lerpf(0.44, 0.34, ph_t / 13.0))
	if bits["run"].is_empty():
		for k in cast:
			cast[k].on(false)
		for i in 7:
			var d := Look.random()
			d["tail"] = 0
			var f = _man(d, Vector3(_lane(i), 0, -0.6 + i * 1.0), PI, "Jog_Fwd_Loop")
			f.feel = "hurt"
			f.visible = false     # só aparece já correndo, nunca na pose de montagem
			if i == 0:
				# o último a passar é uma criança
				f.scale = Vector3.ONE * 0.62
				f.position = Vector3(1.3, 0, -9.0)
				f.visible = false
			bits["run"].append(f)
	for i in bits["run"].size():
		var f = bits["run"][i]
		if i == 0:
			if ph_t > 9.4 and not f.visible:
				f.visible = true
				f.position = Vector3(1.5, 0, -0.9)
		elif not f.visible and ph_t > 0.12 and ph_t < 1.0:
			f.visible = true
		elif f.position.z > 6.6 and ph_t < 4.6:
			f.position = Vector3(_lane(i), 0, -1.0)
		f.position.z += delta * (3.4 if i > 0 else 2.6)
		if i > 0 and ph_t > 6.0 and f.position.x > 0.6:
			f.visible = false     # a câmera está deste lado
	if ph_t > 13.7 and not bits.has("shut"):
		bits["shut"] = true
		bits["gap"] = 0.0
		main.fx.sound("porta_fecha", 1.0, 5.0)
		main.ajustes.buzz(200)
		bits["jolt"] = 0.7


# cada um corre na sua faixa, longe da câmera e longe dos outros
func _lane(i: int) -> float:
	return [0.0, -1.9, 1.75, -2.9, -1.15, -2.4, 1.35][i % 7] + randf_range(-0.12, 0.12)


func _porta_end(_delta: float) -> void:
	if ph_t < 0.7:
		_hold(1.0 - smoothstep(0.1, 0.7, ph_t))
	else:
		who.reach.clear()
	if not bits.has("normal"):
		bits["normal"] = true
		for f in bits["run"]:
			f.on(false)
		who.set_aura(false)
		who.crackle(1.0, 0.0, Color.WHITE)
	if ph_t > 3.0 and who.form == 3:
		who.set_form(0)
	who.lip = Vector2(-1, 0)
	# se vira para ver se todo mundo saiu. Sorri. E fica assim, de pé, de olhos abertos
	who.rotation.y = lerp_angle(0.0, PI, smoothstep(0.5, 1.7, ph_t))
	who.gaze = to_global(Vector3(0.1, 1.62, 6.0))
	who.feel = "smile" if ph_t < 4.2 else "gone"
	if ph_t > 3.4:
		who.anim.speed_scale = 0.0


func _porta_wait(_delta: float, cast: Dictionary) -> void:
	who.feel = "gone"
	who.anim.speed_scale = 0.0
	if not bits.has("back"):
		bits["back"] = true
		var i := 0
		for k in ["Nox", "Ione", "Tavo", "Luma", "Mirel", "Oskar", "Vorath"]:
			var f = cast[k]
			f.on(true)
			f.reach.clear()
			f.position = Vector3(-3.0 + i * 1.0, 0, 3.4 + absf(i - 3) * 0.25)
			f.rotation.y = 0.0
			f.play("p/calm", 0.6, true, 0.0)
			f.feel = "cry"
			f.gaze = who.bone_at("Head")
			i += 1
	# batem o pé para completar a batida, como na luta. Uma pessoa, depois outra, depois todas
	var beats := [1.0, 2.1, 2.9, 3.6, 4.2, 4.8, 5.4]
	for n in beats.size():
		if ph_t > beats[n] and not bits.has("st%d" % n):
			bits["st%d" % n] = true
			var many := minf(1.0, n / 4.0)
			main.fx.sound("torcida" if n > 2 else "pisada", 1.0, lerpf(-9.0, 5.0, many))
			main.ajustes.buzz(int(40 + 120 * many))
			bits["jolt"] = 0.10 + 0.45 * many
			var j := 0
			for k in ["Nox", "Ione", "Tavo", "Luma", "Mirel", "Oskar", "Vorath"]:
				if j <= n * 2:
					bits["sm"] = 1.0
					main.fx.dust(cast[k].global_position + Vector3(0.1, 0, -0.1), 2, 0.7)
				j += 1
	bits["sm"] = maxf(0.0, bits["sm"] - _delta * 5.0)
	var jj := 0
	for k in ["Nox", "Ione", "Tavo", "Luma", "Mirel", "Oskar", "Vorath"]:
		cast[k].position.y = -0.035 * float(bits["sm"]) if ph_t > beats[mini(jj / 2, 6)] else 0.0
		jj += 1


func _porta_cam(c: Camera3D) -> void:
	var g := global_position
	var j: float = bits["jolt"] * 0.05
	var sh := Vector3(randf_range(-j, j), randf_range(-j, j), 0)
	var cast: Dictionary = bits["cast"]
	var h: Vector3 = who.bone_at("Head")
	var tk := _talker()
	c.fov = 40.0
	var from := g + Vector3(0, 1.6, 4.4)
	var to := g + Vector3(0, 1.5, 0)
	# o rosto dele, por cima do ombro; o rosto de quem ficou
	var over_from := h + Vector3(-1.45, 0.06, 0.52)
	var over_to := h + Vector3(0.10, -0.03, 0.04)
	match (0 if ph == 6 and main.talk.visible else ph):
		1:
			c.fov = 36.0
			from = g + Vector3(0.05, 1.55, 2.0)
			to = g + Vector3(0.05, 1.42, -0.5)
		2:
			c.fov = 30.0
			from = g + Vector3(1.35, 1.6, 0.5)
			to = g + Vector3(1.25, 2.32, -3.0)
		3:
			c.fov = lerpf(50.0, 42.0, smoothstep(0.0, 2.0, ph_t))
			from = g + Vector3(0.9, 1.9, -2.3)
			to = g + Vector3(-0.1, 1.75, 4.0)
		4:
			if ph_t < 1.5:
				from = g + Vector3(0.6, 1.3, 4.6)
				to = g + Vector3(0, 1.9, -3.0)
				c.fov = 52.0
			elif tk == "Nox" and ph_t > 4.2:
				var n: Vector3 = cast["Nox"].bone_at("Head")
				c.fov = 32.0
				from = n + Vector3(0.45, 0.0, -1.5)
				to = n
			elif ph_t > 4.2:
				# de dentro da porta: o rosto dele na frente, os amigos no fundo
				c.fov = 46.0
				from = h + Vector3(0.18, -0.02, -1.15)
				to = h + Vector3(0.0, -0.03, 0)
			else:
				from = g + Vector3(-0.35, 2.05, 2.7)
				to = g + Vector3(0, 1.45, -2.6)
				c.fov = 42.0
		5:
			if ph_t < 2.6:
				c.fov = 44.0
				from = g + Vector3(0.0, 2.0, 2.6)
				to = g + Vector3(0, 1.5, -2.6)
			else:
				c.fov = 34.0
				from = over_from
				to = over_to
		6:
			from = g + Vector3(0.5, 1.75, -1.7)
			to = g + Vector3(0, 1.35, 2.0)
			c.fov = 58.0
		12:
			if ph_t < 1.4 or ph_t > 3.4 and ph_t < 6.4:
				c.fov = lerpf(32.0, 26.0, clampf(ph_t / 6.0, 0.0, 1.0))
				from = over_from
				to = over_to
			elif ph_t <= 3.4:
				var io: Vector3 = cast["Ione"].bone_at("Head")
				c.fov = 34.0
				from = io + Vector3(-0.45, 0.25, 3.1)
				to = io + Vector3(-0.10, 0.12, 0)
			else:
				c.fov = 46.0
				from = g + Vector3(0.0, 1.2, 1.4 + (ph_t - 6.4) * 0.3)
				to = g + Vector3(0, 1.7, -2.6)
		13:
			# de longe, contra a luz; depois do lado; depois perto
			if ph_t < 6.0:
				c.fov = 48.0
				from = g + Vector3(0.4, 1.9, 8.5 + ph_t * 0.15)
				to = g + Vector3(0, 1.7, -2.6)
			elif ph_t < 10.6:
				c.fov = 42.0
				from = g + Vector3(2.9, 1.1, -0.2)
				to = g + Vector3(0.35, 1.25, -2.1)
			else:
				c.fov = 34.0
				from = h + Vector3(-1.15, 0.05, 0.25)
				to = h + Vector3(0.02, 0.0, -0.05)
		14:
			c.fov = lerpf(38.0, 20.0, smoothstep(1.0, 8.0, ph_t))
			from = h + Vector3(0.35, 0.02, 1.55)
			to = h + Vector3(0.0, 0.03, 0)
		15:
			if ph_t < 6.4:
				c.fov = 46.0
				from = g + Vector3(0.0, 1.55, 6.6)
				to = g + Vector3(0, 1.5, -2.6)
			else:
				# esperam
				c.fov = 34.0
				var io: Vector3 = cast["Ione"].bone_at("Head")
				from = io + Vector3(0.4, 0.0, -1.35 + (ph_t - 6.4) * 0.04)
				to = io + Vector3(0, -0.02, 0)
		_:
			# quem fala aparece; ele, sempre por cima do ombro
			c.fov = 34.0
			var k := tk
			if ph == 7 and not main.talk.visible:
				k = "Tavo"
			elif ph == 8 or ph == 10:
				k = "@"
			elif ph == 9:
				k = "Nox"
			if ph == 8 and main.talk.visible and tk == "Nox":
				k = "Nox"
			if k == "@" or k == "":
				from = over_from
				to = over_to
			else:
				var f: Vector3 = cast[k].bone_at("Head")
				var near: float = 1.55 if k == "Tavo" else 1.15
				from = f + Vector3(-0.40 * signf(f.x - g.x), 0.03, -near)
				to = f + Vector3(0, -0.14 if k == "Tavo" else -0.03, 0)
				if ph == 11 and ph_t < 3.4 and not main.talk.visible:
					c.fov = 50.0
					from = g + Vector3(-0.4, 1.7, -1.6)
					to = g + Vector3(0.2, 1.3, 3.0)
	# a panela nas mãos do Tavo
	var pot: MeshInstance3D = bits["pot"]
	pot.visible = ph in [6, 7] and (tk == "Tavo" or tk == "@" or ph == 7)
	if pot.visible:
		var ta = cast["Tavo"]
		var p: Vector3 = ta.global_position + ta.global_transform.basis * Vector3(0, 1.12, -0.42)
		pot.global_position = p
		var bx: Vector3 = ta.global_transform.basis.x
		ta.reach = {"l": [p - bx * 0.20, 1.0], "r": [p + bx * 0.20, 1.0]}
	c.global_position = from + sh
	c.look_at(to + sh, Vector3.UP)


# de noite, a Ione cobre o prato
func _prato() -> void:
	_vazia()
	main.world.clock = 0.87
	who = _man(main.Story.CH[0]["mlook"], Vector3(-0.28, 0, -0.62), PI)
	_set_tears(who, 0.8)
	_ball(self, Vector3(0.09, 0.12, 0.09), Vector3(0.9, 2.05, 0.3), Color(1.0, 0.72, 0.30)).material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var l := OmniLight3D.new()
	l.add_to_group("lampada")
	l.light_color = Color(1.0, 0.72, 0.40)
	l.light_energy = 1.6
	l.omni_range = 4.5
	add_child(l)
	l.position = Vector3(0.7, 1.9, 0.7)
	# o pano ainda está na mão dela
	for q in get_children():
		if q is MeshInstance3D and q.position.is_equal_approx(Vector3(-0.10, 1.0, 0.18)):
			bits["cloth"] = q
			q.position = Vector3(-0.1, 1.42, 0.0)


func _prato_move(delta: float) -> void:
	_vazia_move(delta)
	who.feel = "hurt"
	who.lip = Vector2(-1, 0)
	who.gaze = to_global(Vector3(-0.1, 0.9, 0.5))
	if ph_t > 4.1 and not bits.has("pano"):
		bits["pano"] = true
		main.fx.sound("pano", 1.0, 0.0)
	var k := smoothstep(2.4, 4.6, ph_t)
	if bits.has("cloth"):
		var b: MeshInstance3D = bits["cloth"]
		b.position = Vector3(-0.10, lerpf(1.36, 1.0, k), lerpf(-0.12, 0.18, k))
		var w := global_position + b.position
		var a := 1.0 - smoothstep(5.4, 6.6, ph_t)
		who.reach = {"l": [w + Vector3(0.15, 0.05, -0.04), a], "r": [w + Vector3(-0.15, 0.05, -0.04), a]}


# lavando a louça do jantar: ela lava, ele seca. O terceiro prato fica coberto
func _louca() -> void:
	_vazia()
	main.world.clock = 0.87
	for q in get_children():
		if q is MeshInstance3D and q.position.z > 0.17 and q.position.z < 0.19 and q.position.x < 0.0 and q.position.y < 1.1:
			if q.position.x > -0.2:
				q.position.x = -1.18
				q.position.z = 0.14
			else:
				q.queue_free()
		# de noite ninguém deixou banco caído
		elif q is MeshInstance3D and q.position.z > 1.0:
			q.queue_free()
	who = _man(main.player.look, Vector3(0.20, 0, -0.56), PI)
	var tall: float = who.model.scale.y
	var io = _man(main.Story.CH[0]["mlook"], Vector3(-0.60, 0.20 + (tall - 1.0) * 0.5, -0.56), PI)
	bits["io"] = io
	ph = 0
	# a bacia com espuma
	var bs := CylinderMesh.new()
	bs.top_radius = 0.27
	bs.bottom_radius = 0.20
	bs.height = 0.15
	var b := _ball(self, Vector3.ONE, Vector3(-0.58, 1.02, 0.02), Color(0.35, 0.55, 0.78))
	b.mesh = bs
	for i in 11:
		_ball(self, Vector3(0.055, 0.03, 0.055) * (1.0 + (i % 3) * 0.25), Vector3(-0.58 + sin(i * 2.4) * 0.17, 1.095, 0.02 + cos(i * 2.4) * 0.15), Color(0.95, 0.98, 1.0))
	bits["wash"] = _dish()
	bits["dry"] = _dish()
	bits["rag"] = _ball(self, Vector3(0.080, 0.070, 0.022), Vector3.ZERO, Color(0.93, 0.62, 0.34))
	# a foto, presa no poste
	var f: Node3D = main.Objetos.make("foto")
	add_child(f)
	f.position = Vector3(-1.35, 1.52, 0.475)
	f.scale = Vector3.ONE * 1.15
	f.rotation.z = -0.06
	bits["foto"] = f
	var glow := _ball(self, Vector3(0.09, 0.12, 0.09), Vector3(-0.18, 2.08, 0.25), Color(1.0, 0.72, 0.30))
	glow.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bits["bulb"] = glow
	_rod(Vector3(-0.18, 2.15, 0.25), Vector3(-0.18, 2.44, 0.25), 0.012, Color(0.15, 0.10, 0.08))
	# a vila dormindo lá atrás
	var w = main.world
	var ms: Array = load("res://scripts/cidade.gd").new().some(0, w.data["rock"], [[Vector3(-13.0, 0, -19.0), 0.35, 1], [Vector3(-1.5, 0, -25.0), 0.05, 4], [Vector3(11.0, 0, -20.0), -0.30, 2], [Vector3(24.0, 0, -28.0), -0.5, 1], [Vector3(-26.0, 0, -30.0), 0.6, 5]])
	for i in ms.size():
		if ms[i] == null or ms[i].get_surface_count() == 0:
			continue
		var h := MeshInstance3D.new()
		h.mesh = ms[i]
		h.material_override = w.prop_mat if i < 5 else main.places.glow_mat
		add_child(h)
	for q in [[Vector3(-7.0, 0, -13.0), 1.0], [Vector3(5.0, 0, -16.5), 1.15], [Vector3(17.0, 0, -18.0), 1.2]]:
		var tr := MeshInstance3D.new()
		tr.mesh = w.trees[mini(2, 4)][0] if w.trees[2][0] != null else (w.trees[3][0] if w.trees[3][0] != null else w.trees[1][0])
		tr.material_override = w.tree_mat
		tr.position = q[0]
		tr.scale = Vector3.ONE * float(q[1])
		add_child(tr)
	var l := OmniLight3D.new()
	l.add_to_group("lampada")
	l.light_color = Color(1.0, 0.74, 0.44)
	l.light_energy = 0.55
	l.omni_range = 4.5
	add_child(l)
	l.position = Vector3(-0.18, 1.95, 0.85)
	bits["lamp"] = l


# prato fundo de louça, de pé, com a beirada azul
func _dish() -> Node3D:
	var n := Node3D.new()
	add_child(n)
	for q in [[0.135, 0.090, 0.022, Color(0.90, 0.88, 0.84), 0.0], [0.088, 0.088, 0.024, Color(0.80, 0.79, 0.78), 0.0], [0.140, 0.140, 0.006, Color(0.35, 0.45, 0.70), 0.004]]:
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[1]
		c.height = q[2]
		c.radial_segments = 28
		var b := _ball(n, Vector3.ONE, Vector3(0, 0, q[4]), q[3])
		b.mesh = c
		b.rotation.x = PI * 0.5
	return n


func _louca_move(delta: float) -> void:
	_vazia_move(delta)
	main.fx.loop_sound("ferve", false)
	var io = bits["io"]
	var said: Vector2 = main.talk.lip()
	var me: bool = main.talk.who_now == "@" and main.talk.visible
	var her: bool = main.talk.who_now != "@" and main.talk.visible
	who.lip = said if me else Vector2(-1, 0)
	io.lip = said if her else Vector2(-1, 0)
	var asleep := ph >= 4 and ph <= 6
	var hh: Vector3 = who.bone_at("Head") + Vector3(0, 0.08, 0)
	var ih: Vector3 = io.bone_at("Head") + Vector3(0, 0.08, 0)
	# olha para o outro quando fala; senão, para o prato
	who.gaze = ih if me and fposmod(t, 3.4) < 2.2 else bits["dry"].global_position
	io.gaze = hh if asleep or (her and fposmod(t, 4.0) < 1.5) else bits["wash"].global_position
	io.feel = "hurt" if ph == 5 or (ph == 7) else ("smile" if ph == 4 else "")
	# esfrega, para para ouvir, recomeça
	var w: float = 0.0 if asleep else (0.35 if her or me else 1.0) * smoothstep(-0.3, 0.3, sin(t * 0.9))
	bits["turn"] = bits.get("turn", 0.0) + delta * (0.15 + w * 4.8) * (0.0 if asleep else 1.0)
	var a: float = bits["turn"]
	if not asleep:
		var wp: Node3D = bits["wash"]
		wp.position = Vector3(-0.58, 1.15 + sin(a * 0.5) * 0.015, 0.0)
		wp.rotation = Vector3(-0.35, 0, sin(a * 0.4) * 0.2)
		var sg := wp.position + Vector3(-0.02 + cos(a) * 0.045, 0.02 + sin(a) * 0.045, 0.045)
		io.reach = {"l": [to_global(wp.position + Vector3(0.190, -0.050, -0.030)), 1.0, Vector3(-0.88, 0.46, 0.0), Vector3(0.15, 0.10, -0.98), 0.15], "r": [to_global(sg + Vector3(-0.085, -0.020, 0.030)), 1.0, Vector3(0.92, 0.36, -0.10), Vector3(-0.10, 0.10, 0.99), 0.30]}
		var dp: Node3D = bits["dry"]
		dp.position = Vector3(0.20, 1.17 + (who.model.scale.y - 0.94) * 0.7, -0.14)
		dp.rotation = Vector3(-0.25, 0, a * 0.15)
		var rg := dp.position + Vector3(cos(a * 1.1) * 0.05, sin(a * 1.1) * 0.05, 0.035)
		bits["rag"].position = rg
		who.reach = {"r": [to_global(dp.position + Vector3(-0.190, -0.080, -0.030)), 1.0, Vector3(0.85, 0.52, 0.0), Vector3(-0.15, 0.10, -0.98), 0.15], "l": [to_global(rg + Vector3(0.085, -0.030, 0.050)), 1.0, Vector3(-0.92, 0.36, -0.10), Vector3(0.10, 0.10, 0.99), 0.18]}
		return
	# caiu no sono em cima do balcão
	var k := smoothstep(0.0, 0.9, ph_t) if ph == 4 else 1.0
	who.feel = "gone"
	who.gaze = Vector3.INF
	who.position = Vector3(0.20, -0.02 * k, lerpf(-0.56, -1.02, k))
	who.rotation.x = -0.80 * k
	who.reach = {"l": [to_global(Vector3(0.42, 0.99, 0.10)), k], "r": [to_global(Vector3(-0.02, 0.99, 0.12)), k]}
	if ph == 4 and ph_t > 0.7 and not bits.has("bonk"):
		bits["bonk"] = true
		main.fx.sound("heavy", 1.3, -10.0)
	bits["dry"].position = Vector3(0.52, 0.965, 0.22)
	bits["dry"].rotation = Vector3(PI * 0.5, 0, 0)
	bits["rag"].position = Vector3(0.52, 0.985, 0.22)
	io.reach = {}
	# ela põe o pano de prato grande nas costas dele
	if ph == 5 or ph == 6:
		var g: float = smoothstep(0.2, 1.5, ph_t) if ph == 5 else 1.0
		if not bits.has("cob"):
			bits["cob"] = _ball(self, Vector3(0.25, 0.045, 0.24), Vector3.ZERO, Color(0.80, 0.18, 0.15))
			main.fx.sound("pano", 1.0, 0.0)
		var sh: Vector3 = to_local((who.bone_at("upperarm_l") + who.bone_at("upperarm_r")) * 0.5)
		var cb: Node3D = bits["cob"]
		cb.position = sh + Vector3(-0.35 * (1.0 - g), 0.045 + 0.30 * (1.0 - g), -0.17)
		cb.rotation = Vector3(0.75, 0, 0.3 * (1.0 - g))
		if ph == 5 and ph_t < 2.3:
			io.reach = {"l": [to_global(cb.position + Vector3(-0.05, 0.07, 0.1)), minf(1.0, ph_t * 3.0)]}
	if ph == 6:
		var o := 1.0 - smoothstep(1.2, 1.5, ph_t)
		bits["lamp"].light_energy = 0.55 * lerpf(0.12, 1.0, o)
		_tint(bits["bulb"], Color(0.25, 0.2, 0.2).lerp(Color(1.0, 0.72, 0.30), o))
		if o < 0.5 and not bits.has("click"):
			bits["click"] = true
			main.fx.sound("desliga", 1.4, -8.0)


func _louca_cam(c: Camera3D) -> void:
	var g := global_position + Vector3(0, maxf(0.0, (who.model.scale.y - 0.94) * 1.1), 0)
	var s := minf(ph_t, 8.0)
	match ph:
		2:
			# as mãos dele no prato
			c.fov = 34.0
			c.global_position = g + Vector3(0.35, 1.52, 1.75 - s * 0.015)
			c.look_at(g + Vector3(0.05, 1.28, -0.3), Vector3.UP)
		4:
			c.fov = 34.0
			c.global_position = g + Vector3(0.05, 1.42, 2.2 - s * 0.03)
			c.look_at(g + Vector3(-0.10, 1.22, -0.1), Vector3.UP)
		5:
			var h: Vector3 = bits["io"].bone_at("Head")
			c.fov = 34.0
			c.global_position = h + Vector3(0.70, 0.10, 2.25 - s * 0.04)
			c.look_at(h + Vector3(0.36, -0.30, 0), Vector3.UP)
		7:
			var f: Vector3 = bits["foto"].global_position
			c.fov = 30.0
			c.global_position = f + Vector3(0.10 - s * 0.01, 0.02, 0.62)
			c.look_at(f + Vector3(0, -0.05, 0), Vector3.UP)
		1:
			c.fov = 34.0
			c.global_position = g + Vector3(-0.20, 1.60, 2.35 - s * 0.03)
			c.look_at(g + Vector3(-0.20, 1.36, -0.3), Vector3.UP)
		_:
			c.fov = 40.0
			c.global_position = g + Vector3(-0.1, 1.65, (4.1 if ph != 3 and ph != 6 else 5.0) - s * 0.05)
			c.look_at(g + Vector3(-0.15, 1.25, 0), Vector3.UP)


# o Barão no telão da praça, maior que a padaria
func _telao() -> void:
	ph = 0
	ph_t = 0.0
	bits = {"pix": []}
	clock0 = main.world.clock
	main.world.clock = 0.42
	_box(Vector3(0, 2.0, -0.9), Vector3(4.6, 3.6, 0.1), Color(0.22, 0.10, 0.34), true)
	for i in 6:
		_box(Vector3(-1.5 + i * 0.6, 2.0, -0.84), Vector3(0.22, 3.3, 0.02), Color(0.30, 0.14, 0.44), true, Vector3(0, 0, 0.3))
	var fr := Color(0.12, 0.12, 0.17)
	for y in [0.62, 3.38]:
		_box(Vector3(0, y, 0.35), Vector3(4.1, 0.26, 0.35), fr)
	_box(Vector3(0, -0.9, 0.30), Vector3(3.9, 2.9, 0.4), fr.lightened(0.04))
	for x in [-1.92, 1.92]:
		_box(Vector3(x, 2.0, 0.35), Vector3(0.28, 3.0, 0.35), fr)
		_box(Vector3(x, -0.6, 0.2), Vector3(0.22, 2.4, 0.22), fr)
	for y in 15:
		var m := _box(Vector3(0, 0.80 + y * 0.175, 0.36), Vector3(3.6, 0.018, 0.01), Color(0.6, 0.8, 1.0, 0.16), true)
		(m.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bits["pix"].append(m)
	who = _man(main.Story.CH[4]["look"], Vector3(0, -1.75, -0.35), PI)
	who.scale = Vector3.ONE * 2.35
	# a cabeça de quem assiste
	for i in 9:
		var x := -2.6 + i * 0.66
		var sk := Color(0.93, 0.70, 0.55).darkened((i * 7 % 5) * 0.12)
		_ball(self, Vector3(0.15, 0.17, 0.15), Vector3(x, 0.05 + (i % 3) * 0.07, 2.3), sk)
		_ball(self, Vector3(0.165, 0.16, 0.165), Vector3(x, 0.10 + (i % 3) * 0.07, 2.34), [Color(0.12, 0.10, 0.12), Color(0.35, 0.20, 0.12), Color(0.75, 0.55, 0.25)][i % 3])
		_ball(self, Vector3(0.27, 0.22, 0.17), Vector3(x, -0.30 + (i % 3) * 0.07, 2.3), [Color(0.7, 0.3, 0.25), Color(0.25, 0.45, 0.6), Color(0.35, 0.55, 0.3)][i % 3])


func _telao_move(delta: float) -> void:
	ph_t += delta
	who.lip = main.talk.lip()
	for i in bits["pix"].size():
		bits["pix"][i].position.y = 0.75 + fposmod(i * 0.175 + t * 0.12, 2.6)
	who.gaze = main.camera.global_position
	who.feel = ""
	if ph != 2:
		return
	who.feel = "focus"
	# o coração dele bate, e a imagem treme lá do outro lado
	for i in 2:
		var at: float = [0.55, 1.55][i]
		if ph_t > at and not bits.has("b%d" % i):
			bits["b%d" % i] = true
			main.fx.sound("heavy", 0.42, -2.0)
			main.ajustes.buzz(60)
		var d := ph_t - at
		if d > 0.0 and d < 0.3:
			who.position.x = sin(d * 90.0) * 0.05 * (1.0 - d / 0.3)
