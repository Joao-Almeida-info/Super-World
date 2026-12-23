extends Control
# Filme de abertura feito com o próprio jogo. Toque para pular.
signal ended
var main
var t := 0.0
var shot := -1
var on := false
var bars: Array = []
var sub_l: Label
var fade: ColorRect
var logo
var orbs: Array = []
var beat := 0
var height := 1e9
var stars
var base := Vector3.ZERO
# início, duração, legenda: só o mundo, sem personagem
const SHOTS := [
	[0.0, 6.0, "Cinco mundos. Uma Copa. E muita gente querendo brigar."],
	[6.0, 5.5, "De dez em dez anos, começa a Copa Estrondo!"],
	[11.5, 4.2, "Terranova. Terra do padeiro que amassa pedra."],
	[15.7, 4.2, "Rubra. Aqui, quem pisca perde a corrida."],
	[19.9, 4.2, "Glacius. O campeão daqui luta dormindo."],
	[24.1, 4.2, "Viridia. A floresta anda. E tem ciúme."],
	[28.3, 4.2, "Umbra. A arena do Barão, que não perde há trinta anos."],
	[32.5, 6.5, "E no meio disso tudo, alguém que só veio entregar macarrão."],
	[39.0, 6.0, "Com o coração mais barulhento do universo."],
	[45.0, 6.5, ""],
]
const COLORS := [Color(0.35, 0.75, 0.4), Color(0.9, 0.42, 0.25), Color(0.78, 0.92, 1.0), Color(0.6, 0.35, 0.75), Color(0.32, 0.25, 0.38)]
var clock0 := 0.3


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(b)
		b.anchor_right = 1.0
		b.anchor_top = float(i)
		b.anchor_bottom = float(i)
		b.offset_top = 0.0 if i == 0 else -84.0
		b.offset_bottom = 84.0 if i == 0 else 0.0
		bars.append(b)
	sub_l = Label.new()
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_l.add_theme_font_size_override("font_size", 26)
	add_child(sub_l)
	sub_l.anchor_right = 1.0
	sub_l.anchor_top = 1.0
	sub_l.anchor_bottom = 1.0
	sub_l.offset_top = -82
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	logo = preload("res://scripts/logo.gd").new()
	logo.size = Vector2(560, 150)
	logo.scale = Vector2(1.5, 1.5)
	logo.visible = false
	add_child(logo)
	var skip := Label.new()
	skip.text = "Toque para pular"
	skip.add_theme_font_size_override("font_size", 17)
	skip.modulate.a = 0.6
	add_child(skip)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -170
	skip.offset_top = 28


func start() -> void:
	on = true
	visible = true
	t = 0.0
	shot = -1
	logo.visible = false
	base = main.player.global_position
	clock0 = main.world.clock
	main.ajustes.now = ""
	main.ajustes.music("tema", 0.4)


func _gui_input(e: InputEvent) -> void:
	if on and e is InputEventMouseButton and e.pressed and t > 0.6:
		stop()


func stop() -> void:
	if not on:
		return
	on = false
	visible = false
	_space(false)
	main.fx.clear_ground()
	for o in orbs:
		o.queue_free()
	orbs.clear()
	main.world.clock = clock0
	main.world.advance(0.0)
	var p = main.player
	p.global_position = base
	p.rotation.y = PI
	p.set_aura(false)
	p.aura_size = 0.0
	p.effort(false)
	p.hair_glow(Color(0, 0, 0, 0))
	p.model.rotation = Vector3(0, PI, 0)
	p.velocity = Vector3.ZERO
	p.visible = true
	main.fx.charging(base, 0.0, Color.WHITE, 0.1)
	for n in ["charge", "wind"]:
		main.fx.loop_sound(n, false)
	Engine.time_scale = 1.0
	ended.emit()


func _ball(at: Vector3, r: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/planeta.gdshader")
	mt.set_shader_parameter("base", c)
	mt.set_shader_parameter("seed", r + c.h * 10.0)
	m.material_override = mt
	main.add_child(m)
	m.global_position = at
	orbs.append(m)
	return m


# céu escuro com estrelas nas cenas do espaço
func _space(yes: bool) -> void:
	var e: Environment = main.world.env
	e.background_mode = Environment.BG_COLOR if yes else Environment.BG_SKY
	e.background_color = Color(0.012, 0.015, 0.045)
	e.fog_enabled = not yes
	if yes and stars == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var b := SphereMesh.new()
		b.radius = 1.0
		b.height = 2.0
		b.radial_segments = 4
		b.rings = 2
		mm.mesh = b
		mm.instance_count = 420
		for i in 420:
			var d := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 0.4)).normalized()
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.8, 3.4)), Vector3(0, 5000, 0) + d * randf_range(1200, 1900)))
		stars = MultiMeshInstance3D.new()
		stars.multimesh = mm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.9, 0.95, 1.0)
		m.disable_fog = true
		stars.material_override = m
		main.add_child(stars)
	elif not yes and stars:
		stars.queue_free()
		stars = null


func _enter(i: int) -> void:
	_space(i < 7)
	shot = i
	beat = 0
	height = 1e9
	sub_l.text = SHOTS[i][2]
	main.player.visible = false
	if i == 0 or i == 1 or i == 7:
		for o in orbs:
			o.queue_free()
		orbs.clear()
	match i:
		0:
			_ball(Vector3(0, 5000, 0), 100.0, Color(0.3, 0.6, 0.45))
		1:
			for k in 5:
				_ball(Vector3(0, 5000, 0), 58.0, COLORS[k])
			main.fx.sound("sonic", 0.6, 2.0)
		2:
			# os cinco mundos em fila, para a câmera passar de um em um
			for k in 5:
				orbs[k].global_position = Vector3(k * 420.0, 5000 + sin(k * 1.9) * 30.0, -k * 60.0)
		7:
			main.fx.loop_sound("wind", true)
		9:
			main.fx.loop_sound("wind", false)


# altura segura da câmera por cima do relevo
func _over(x: float, z: float, up: float) -> Vector3:
	var top: float = main.world.ground(x, z)
	for d in [Vector2(20, 0), Vector2(-20, 0), Vector2(0, 20), Vector2(0, -20)]:
		top = maxf(top, main.world.ground(x + d.x, z + d.y))
	return Vector3(x, top + up, z)


func _process(delta: float) -> void:
	if not on:
		return
	t += delta
	var i := 0
	while i < SHOTS.size() - 1 and t >= SHOTS[i + 1][0]:
		i += 1
	if i != shot:
		_enter(i)
	var k: float = clampf((t - SHOTS[i][0]) / SHOTS[i][1], 0.0, 1.0)
	var s := smoothstep(0.0, 1.0, k)
	var u: float = t - SHOTS[i][0]
	fade.color.a = maxf(1.0 - u / 0.5, 1.0 - (SHOTS[i][1] - u) / 0.35) if i < 9 else 1.0 - u / 0.5
	fade.color.a = clampf(fade.color.a, 0.0, 1.0)
	sub_l.modulate.a = clampf(minf(u - 0.4, SHOTS[i][1] - u - 0.3) * 2.0, 0.0, 1.0)
	var cam: Camera3D = main.camera
	var p = main.player
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 45.0
	match i:
		0:
			cam.global_position = Vector3(lerpf(-60, 40, s), 5030, lerpf(420, 300, s))
			cam.look_at(Vector3(0, 5000, 0))
			orbs[0].rotation.y = t * 0.1
		1:
			var out := 1.0 - exp(-u * 1.5)
			for n in orbs.size():
				var a := TAU * n / 5.0 + 0.3
				orbs[n].global_position = Vector3(cos(a) * 190.0 * out, 5000 + sin(a) * 120.0 * out, sin(a * 2.0) * 60.0 * out)
				orbs[n].rotation.y = t * (0.2 + n * 0.05)
			cam.global_position = Vector3(20, 5020, 300 + out * 190)
			cam.look_at(Vector3(0, 5000, 0))
			var sh := maxf(0.0, 1.0 - u) * 6.0
			cam.h_offset = randf_range(-sh, sh)
			cam.v_offset = randf_range(-sh, sh)
		2, 3, 4, 5, 6:
			var n := i - 2
			var c: Vector3 = orbs[n].global_position
			cam.fov = 40.0
			orbs[n].rotation.y = t * 0.16
			# o planeta fica de um lado, enorme, e a câmera desliza
			var side := 1.0 if n % 2 == 0 else -1.0
			cam.global_position = c + Vector3(lerpf(46, 18, s) * side, lerpf(16, 4, s), lerpf(196, 158, s))
			cam.look_at(c + Vector3(26.0 * side, 0, 0))
			cam.rotation.z = 0.12 * side
		7:
			# voo rasante sobre o campo de manhã
			cam.fov = 60.0
			var g := base + Vector3(lerpf(-60, 45, k), 0, lerpf(150, 55, k))
			var goal := _over(g.x, g.z, lerpf(3.0, 9.0, s)).y
			height = goal if height > 1e8 else lerpf(height, goal, 1.0 - exp(-3.0 * delta))
			cam.global_position = Vector3(g.x, height, g.z)
			cam.look_at(cam.global_position + Vector3(0.55, -0.05, -1.0))
			cam.rotation.z = 0.05 * sin(u * 0.7)
			main.world.clock = lerpf(0.32, 0.36, k)
		8:
			# o sol cai e a noite chega
			cam.fov = 62.0
			var g := base + Vector3(lerpf(30, 60, k), 0, lerpf(20, -25, k))
			cam.global_position = _over(g.x, g.z, 14.0 + 4.0 * s)
			cam.look_at(cam.global_position + Vector3(-0.7, 0.06, -0.8))
			main.world.clock = lerpf(0.70, 0.80, s)
		9:
			# amanhece e o nome aparece no céu
			cam.fov = 58.0
			var g := base + Vector3(40, 0, 40)
			cam.global_position = _over(g.x, g.z, lerpf(5.0, 12.0, s))
			cam.look_at(cam.global_position + Vector3(-0.35, lerpf(-0.04, 0.17, s), -1.0))
			main.world.clock = lerpf(0.262, 0.31, s)
			if u > 1.4:
				logo.visible = true
				logo.k = clampf((u - 1.4) * 1.6, 0.0, 1.0)
				logo.position = Vector2(size.x * 0.5 - 420, size.y * 0.5 - 150)
				if beat == 0:
					beat = 1
					main.fx.sound("boom", 0.8, -3.0)
			if k >= 1.0:
				stop()
				return
	main.world.advance(0.0)
	main.world.update(cam.global_position if i >= 7 else base)
