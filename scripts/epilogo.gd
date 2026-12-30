extends "res://scripts/corte.gd"
const Tema = preload("res://scripts/tema.gd")
# Um ano depois. Quem joga é a Ione: um toque para cada gesto.
signal tapped
var ui: Control
var ask_b: Button
var title: Label
var paper: PanelContainer
var letter: Label
var sign_l: Label
var io                       # a Ione
var goal := Vector3.ZERO
var face_to := 0.0
var walking := false
var on := false
var shot := "sala"
var shot_t := 0.0
var warm: OmniLight3D
var flame: MeshInstance3D
var shutters: Array = []
var beamer: MeshInstance3D
var plates: Array = []
var guests: Array = []
var kid = null
var steam_on := false
var hands := []              # [ponto esquerdo, ponto direito, força]
const HERE := Vector3(0, 1500, 0)
const LETTER := "Mestra,\n\nse a senhora está lendo é porque acendeu o fogo, então está tudo bem.\n\nEu sabia do terceiro prato.\n\nNão foi a Copa que gastou o meu coração. Foi ela que usou ele direito.\n\nDevolve as três moedas do Beto. Estão no fundo da marmita.\n\nDesculpa pelo jantar.\n\nCome primeiro, chora depois.\n\nE obrigado pela caixa."


func _build_ui() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 40
	add_child(cl)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(ui)
	title = Label.new()
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.modulate.a = 0.0
	ui.add_child(title)
	ask_b = Button.new()
	ask_b.focus_mode = Control.FOCUS_NONE
	ask_b.custom_minimum_size = Vector2(380, 82)
	ask_b.add_theme_font_size_override("font_size", 28)
	for n in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.10, 0.07, 0.06, 0.88) if n != "pressed" else Tema.VERM
		s.border_color = Color(1.0, 0.78, 0.40)
		s.set_border_width_all(3)
		s.set_corner_radius_all(40)
		ask_b.add_theme_stylebox_override(n, s)
	ui.add_child(ask_b)
	ask_b.anchor_left = 0.5
	ask_b.anchor_right = 0.5
	ask_b.anchor_top = 1.0
	ask_b.anchor_bottom = 1.0
	ask_b.offset_left = -190
	ask_b.offset_right = 190
	ask_b.offset_top = -120
	ask_b.offset_bottom = -38
	ask_b.visible = false
	ask_b.pressed.connect(func(): tapped.emit())
	paper = PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.95, 0.90, 0.78)
	ps.shadow_color = Color(0, 0, 0, 0.5)
	ps.shadow_size = 18
	ps.set_content_margin_all(24)
	paper.add_theme_stylebox_override("panel", ps)
	ui.add_child(paper)
	paper.anchor_left = 0.26
	paper.anchor_right = 0.74
	paper.anchor_top = 0.04
	paper.anchor_bottom = 0.96
	paper.rotation = -0.015
	paper.visible = false
	var v := VBoxContainer.new()
	paper.add_child(v)
	letter = Label.new()
	letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	letter.size_flags_vertical = Control.SIZE_EXPAND_FILL
	letter.add_theme_font_size_override("font_size", 20)
	letter.add_theme_color_override("font_color", Color(0.42, 0.22, 0.08))
	v.add_child(letter)
	sign_l = Label.new()
	sign_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sign_l.add_theme_font_size_override("font_size", 32)
	sign_l.add_theme_color_override("font_color", Color(0.42, 0.22, 0.08))
	v.add_child(sign_l)


# ---------- a cozinha ----------
func _room() -> void:
	global_position = HERE + main.player.global_position * Vector3(1, 0, 1)
	bits = {"steam": [], "jolt": 0.0}
	var wood := Color(0.44, 0.28, 0.18)
	var wall := Color(0.86, 0.74, 0.58)
	_box(Vector3(0, -0.1, 0), Vector3(8.4, 0.2, 7.0), Color(0.52, 0.35, 0.22))
	for i in 9:
		_box(Vector3(-4.0 + i, 0.005, 0), Vector3(0.03, 0.01, 7.0), Color(0.36, 0.23, 0.15))
	_box(Vector3(0, -0.13, 9.4), Vector3(40, 0.2, 12.0), Color(0.40, 0.64, 0.30))
	# parede do fundo com janela no meio à esquerda
	_box(Vector3(-3.35, 1.5, -2.6), Vector3(1.7, 3.0, 0.2), wall)
	_box(Vector3(1.45, 1.5, -2.6), Vector3(5.5, 3.0, 0.2), wall)
	_box(Vector3(-1.9, 0.5, -2.6), Vector3(1.4, 1.0, 0.2), wall)
	_box(Vector3(-1.9, 2.65, -2.6), Vector3(1.4, 0.7, 0.2), wall)
	_box(Vector3(-4.2, 1.5, 0), Vector3(0.2, 3.0, 5.4), wall.darkened(0.10))
	_box(Vector3(4.2, 1.5, 0), Vector3(0.2, 3.0, 5.4), wall.darkened(0.06))
	for x in [-4.05, 4.05]:
		_box(Vector3(x, 1.5, -2.45), Vector3(0.24, 3.0, 0.24), wood)
	# lá fora
	_box(Vector3(-1.9, 1.6, -9.0), Vector3(16, 9, 0.1), Color(0.55, 0.82, 0.98), true)
	_ball(self, Vector3(5, 1.6, 1), Vector3(-3.5, -0.2, -8.0), Color(0.42, 0.70, 0.30), )
	_ball(self, Vector3(4, 1.2, 1), Vector3(1.0, -0.3, -7.6), Color(0.36, 0.62, 0.28))
	# telhado em tábuas, com o buraco que ela nunca deixou consertar
	for i in 11:
		var x := -4.0 + i * 0.8
		if i in [6, 7]:
			_box(Vector3(x, 3.05, -1.95), Vector3(0.78, 0.08, 1.4), wood.darkened(0.12))
			_box(Vector3(x, 3.05, 1.85), Vector3(0.78, 0.08, 1.9), wood.darkened(0.12))
		else:
			_box(Vector3(x, 3.05, 0.1), Vector3(0.78, 0.08, 5.4), wood.darkened(0.06 * (i % 3)))
	for q in [[0.55, -1.1, 0.5], [1.55, -1.0, -0.4], [0.7, 0.75, -0.6], [1.7, 0.8, 0.3]]:
		_box(Vector3(q[0], 3.0, q[1]), Vector3(0.5, 0.06, 0.14), wood.lightened(0.1), false, Vector3(0.3, q[2], 0.35))
	beamer = _box(Vector3(1.15, 1.5, -0.15), Vector3(1.35, 3.1, 1.35), Color(1.0, 0.93, 0.66, 0.10), true)
	(beamer.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# folhas da janela
	for sd in [-1.0, 1.0]:
		var h := Node3D.new()
		add_child(h)
		h.position = Vector3(-1.9 + 0.7 * sd, 1.65, -2.48)
		for k in 4:
			_box(Vector3(-0.35 * sd, -0.45 + k * 0.32, 0), Vector3(0.68, 0.27, 0.05), Color(0.36, 0.55, 0.42)).reparent(h, false)
		shutters.append(h)
	# balcão, prateleira, armário e fogão
	_box(Vector3(0.2, 0.46, 0.75), Vector3(3.6, 0.92, 0.62), wood)
	_box(Vector3(0.2, 0.95, 0.75), Vector3(3.8, 0.07, 0.78), wood.lightened(0.18))
	_box(Vector3(2.9, 0.45, -2.1), Vector3(1.5, 0.9, 0.8), Color(0.30, 0.28, 0.32))
	_box(Vector3(2.9, 0.92, -2.1), Vector3(1.55, 0.05, 0.85), Color(0.20, 0.19, 0.23))
	flame = _ball(self, Vector3(0.16, 0.05, 0.16), Vector3(2.65, 0.97, -2.05), Color(1.0, 0.50, 0.15))
	(flame.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.visible = false
	_pot(Vector3(2.65, 1.14, -2.05), 0.24)
	_box(Vector3(-3.55, 1.0, -1.6), Vector3(1.0, 2.0, 0.6), Color(0.52, 0.32, 0.22))
	var door := Node3D.new()
	add_child(door)
	door.position = Vector3(-4.0, 1.0, -1.28)
	_box(Vector3(0.48, 0, 0), Vector3(0.92, 1.9, 0.05), Color(0.62, 0.40, 0.27)).reparent(door, false)
	_ball(self, Vector3(0.035, 0.035, 0.035), Vector3(0.84, 0, 0.05), Color(0.9, 0.75, 0.35)).reparent(door, false)
	bits["door"] = door
	bits["box"] = _box(Vector3(-3.5, 1.05, -1.4), Vector3(0.34, 0.20, 0.26), Color(0.78, 0.20, 0.17))
	_box(Vector3(1.0, 2.1, -2.44), Vector3(1.9, 0.05, 0.26), wood)
	for i in 5:
		_ball(self, Vector3(0.09, 0.12, 0.09), Vector3(0.3 + i * 0.35, 2.24, -2.42), Color.from_hsv(fmod(0.06 + i * 0.17, 1.0), 0.45, 0.75))
	# pia
	_box(Vector3(3.7, 0.45, 0.75), Vector3(0.8, 0.9, 1.3), Color(0.70, 0.72, 0.75))
	bits["cloth2"] = _ball(self, Vector3(0.13, 0.025, 0.10), Vector3(-1.2, 1.0, 0.72), Color(0.45, 0.65, 0.85))
	warm = OmniLight3D.new()
	warm.add_to_group("lampada")
	warm.light_color = Color(1.0, 0.72, 0.42)
	warm.light_energy = 0.0
	warm.omni_range = 6.0
	add_child(warm)
	warm.position = Vector3(2.4, 1.6, -1.4)
	var S = main.Story.CH
	io = _man(S[0]["mlook"], Vector3(-0.4, 0, -0.6), PI)
	goal = io.position
	face_to = PI
	bits["vo"] = _man(S[4]["look"], Vector3(3.05, 0, 0.75), -PI * 0.5)
	bits["vo"].on(false)
	bits["nx"] = _man(_nox_look(), Vector3(-2.6, 0, 0.35), PI - 0.5)
	bits["nx"].on(false)


func _pot(at: Vector3, r: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 0.88
	c.height = r * 1.2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.17, 0.21)
	var p := MeshInstance3D.new()
	p.mesh = c
	p.material_override = m
	add_child(p)
	p.position = at
	_ball(self, Vector3(r * 1.05, 0.03, r * 1.05), at + Vector3(0, r * 0.62, 0), Color(0.25, 0.25, 0.31))
	for i in 7:
		var b := _ball(self, Vector3.ONE * 0.05, at, Color(1, 1, 1, 0.0))
		(b.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(b.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		b.set_meta("at", at + Vector3(0, 0.2, 0))
		_smoke(b)
		bits["steam"].append(b)


# ---------- ajudas de cena ----------
func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _press(t_: String) -> void:
	ask_b.text = t_
	ask_b.visible = true
	ask_b.modulate.a = 0.0
	create_tween().tween_property(ask_b, "modulate:a", 1.0, 0.5)
	await tapped
	ask_b.visible = false
	main.ajustes.buzz(15)


# ela anda devagar; chega, e vira para onde precisa
func _go(to: Vector3, yaw: float) -> void:
	goal = to
	face_to = yaw
	walking = true
	while walking and on:
		await get_tree().process_frame


func _cut(s: String) -> void:
	shot = s
	shot_t = 0.0


func _say_it(who_: String, l: String) -> void:
	main.talk._put(who_, l)
	await main.talk.advanced
	main.talk.visible = false


# ---------- a história ----------
func run() -> void:
	on = true
	kind = "epilogo"
	main.talking = true
	main._free_touch()
	main._curtain()
	main.curtain.color = Color.BLACK
	main.curtain.modulate.a = 1.0
	main.curtain.visible = true
	fov0 = main.camera.fov
	clock0 = main.world.clock
	main.world.clock = 0.40
	if ui == null:
		_build_ui()
	_room()
	main.comic = "silencio"
	_cut("sala")
	title.text = "Um ano depois"
	(title.get_parent().get_parent() as CanvasLayer).layer = 60
	create_tween().tween_property(title, "modulate:a", 1.0, 1.2)
	await _wait(3.4)
	create_tween().tween_property(title, "modulate:a", 0.0, 1.0)
	await _wait(1.0)
	main.lift(2.0)
	await _wait(2.2)
	# manhã
	await _press("Abrir a janela")
	await _go(Vector3(-1.9, 0, -1.85), 0.0)
	hands = [Vector3(-2.3, 1.6, -2.4), Vector3(-1.5, 1.6, -2.4), 1.0]
	await _wait(0.5)
	main.fx.sound("dodge", 0.6, -10.0)
	bits["open"] = 0.0
	await _wait(1.6)
	hands = []
	await _press("Limpar o balcão")
	await _go(Vector3(-0.8, 0, 0.12), PI)
	_cut("balcao")
	bits["wipe"] = 0.0
	await _wait(3.4)
	bits.erase("wipe")
	hands = []
	await _press("Acender o fogo")
	_cut("sala")
	await _go(Vector3(2.55, 0, -1.35), 0.0)
	_cut("fogo")
	hands = [Vector3(2.45, 1.0, -1.85), Vector3(2.75, 1.0, -1.85), 1.0]
	await _wait(0.7)
	flame.visible = true
	steam_on = true
	main.fx.sound("kistart", 1.8, -16.0)
	main.fx.loop_sound("ferve", true)
	create_tween().tween_property(warm, "light_energy", 1.5, 1.2)
	await _wait(1.8)
	hands = []
	# os outros já estão de pé
	bits["vo"].on(true)
	bits["nx"].on(true)
	_cut("todos")
	await _wait(0.8)
	await _say_it("Vorath", "Esse prato tava limpo ou eu que lavei?")
	await _say_it("Nox", "Você que lavou.")
	await _say_it("Vorath", "...Então lava de novo.")
	await _press("Pôr os pratos")
	await _go(Vector3(0.2, 0, 0.12), PI)
	_cut("pratos")
	for i in 4:
		if i == 3:
			# um a mais. Ninguém pergunta
			await _wait(1.6)
		var x := -0.55 + i * 0.5
		hands = [Vector3(x + 0.12, 1.06, 0.55), Vector3(x - 0.12, 1.06, 0.55), 1.0]
		await _wait(0.55)
		_plate(x)
		main.fx.sound("moeda", 0.45, -14.0)
		if i < 3:
			await _wait(0.45)
	bits["hush"] = true
	await _wait(3.0)
	hands = []
	await _press("Abrir o armário")
	_cut("sala")
	await _go(Vector3(-3.35, 0, -0.75), 0.0)
	_cut("armario")
	hands = [Vector3(-3.6, 1.0, -1.2), Vector3(-3.1, 1.1, -1.2), 1.0]
	await _wait(0.4)
	bits["door_t"] = 0.0
	main.fx.sound("dodge", 0.5, -12.0)
	await _wait(1.8)
	hands = [Vector3(-3.65, 1.08, -1.28), Vector3(-3.35, 1.08, -1.28), 1.0]
	bits["carry"] = true
	await _wait(1.0)
	await _say_it("Mestra Ione", "A última marmita. ...Veio com um bilhete em branco.")
	await _say_it("Mestra Ione", "Moleque preguiçoso.")
	await _press("Jogar o bilhete no fogo")
	_cut("sala")
	await _go(Vector3(2.35, 0, -1.35), 0.0)
	_cut("fogo")
	bits["note"] = true
	bits.erase("carry")
	hands = [Vector3(2.55, 1.22, -1.75), Vector3(2.72, 1.22, -1.75), 1.0]
	await _wait(2.2)
	main.fx.sound("fire" if false else "pano", 0.8, -4.0)
	await _letter()
	bits.erase("note")
	bits["sheet"].visible = false
	hands = []
	_set_tears(io, 1.0)
	io.feel = "cry"
	_cut("rosto")
	await _wait(3.4)
	# "a senhora nunca me chama pelo nome". Uma vez só, e ele não está mais para ouvir
	await _say_it("Mestra Ione", "...%s." % main.creator.hero_name())
	await _wait(1.6)
	# ela encosta a mão no chão, como fazia quando ele dormia
	await _press("Encostar a mão no chão")
	_cut("chao")
	bits["kneel"] = 0.0
	hands = [Vector3(2.15, 0.04, -0.75), Vector3(2.62, 0.04, -0.72), 1.0]
	main.fx.loop_sound("ferve", false)
	await _wait(4.2)
	# uma pessoa bate o pé. Depois outra. Depois todo mundo
	var gap := 1.7
	for i in 13:
		var many := clampf((i - 2) / 7.0, 0.0, 1.0)
		main.fx.sound("coracao" if i < 3 else "torcida", 1.0, lerpf(-8.0, 3.0, many))
		main.ajustes.buzz(int(40 + 90 * many))
		bits["jolt"] = 0.15 + 0.4 * many
		if i == 2:
			io.feel = ""
			io.gaze = to_global(Vector3(0, 1.4, 6.0))
		if i == 4:
			bits.erase("kneel")
			hands = []
			_cut("porta")
			_guests()
		if i == 7:
			_go(Vector3(0.9, 0, -0.5), PI)
		await _wait(gap)
		gap = maxf(0.62, gap * 0.86)
	_cut("todos2")
	io.feel = "happy"
	await _wait(2.4)
	# e alguém atravessa o telhado
	_kid()
	await _wait(1.7)
	await _say_it("Criança", "Desculpa! Eu posso explicar!")
	_cut("buracos")
	io.feel = ""
	await _wait(3.4)
	_cut("rosto2")
	io.feel = "happy"
	await _wait(2.2)
	await _say_it("Mestra Ione", "...Come primeiro.")
	main.comic = "abertura"
	_cut("fim")
	await _credits()
	stop()


func _letter() -> void:
	letter.text = LETTER
	sign_l.text = main.creator.hero_name()
	letter.visible_ratio = 0.0
	sign_l.modulate.a = 0.0
	paper.visible = true
	paper.modulate.a = 0.0
	main.comic = "ninar"
	var tw := create_tween()
	tw.tween_property(paper, "modulate:a", 1.0, 0.8)
	await _wait(1.8)
	var tw2 := create_tween()
	tw2.tween_property(letter, "visible_ratio", 1.0, 17.0)
	await tw2.finished
	create_tween().tween_property(sign_l, "modulate:a", 1.0, 1.4)
	await _wait(1.6)
	await _press("...")
	var tw3 := create_tween()
	tw3.tween_property(paper, "modulate:a", 0.0, 1.2)
	await tw3.finished
	paper.visible = false
	main.comic = "silencio"


func _credits() -> void:
	var l := Label.new()
	l.text = "SUPER WORLD\n\n\nCriação e direção\nJoão Almeida\n\n\nObrigado por voar até aqui.\n\n\nGuarda o seu prato.\nA gente já volta."
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	ui.add_child(l)
	var s := ui.size
	l.size = Vector2(s.x, 10)
	l.position = Vector2(0, s.y)
	var tw := create_tween()
	tw.tween_property(l, "position:y", -l.get_combined_minimum_size().y - 40.0, 19.0)
	await tw.finished
	l.queue_free()
	await main.veil(Color.BLACK, 1.5)


func _plate(x: float) -> void:
	plates.append(_ball(self, Vector3(0.17, 0.045, 0.17), Vector3(x, 1.01, 0.75), Color(0.97, 0.94, 0.88)))
	_ball(self, Vector3(0.13, 0.02, 0.13), Vector3(x, 1.047, 0.75), Color(0.88, 0.62, 0.28))


func _guests() -> void:
	# quem ele ajudou: quanto mais pedidos cumpridos e chefes levantados, mais gente
	var S = main.Story.CH
	var list := [S[1]["mlook"], S[2]["mlook"], S[3]["mlook"], S[0]["look"], S[1]["look"], S[2]["look"], S[3]["look"]]
	for i in list.size():
		var f = _man(list[i], Vector3(-2.7 + i * 0.9, 0, 4.6 + (i % 2) * 0.9), 0.0, "Walk_Loop")
		f.feel = "happy"
		guests.append([f, Vector3(-2.7 + i * 0.9, 0, 2.15 + (i % 2) * 0.55)])


func _kid() -> void:
	var d := Look.random()
	d["build"] = 0
	d["height"] = 0
	d["tail"] = 0
	d["hair"] = 17
	kid = _man(d, Vector3(-1.1, 4.2, -0.9), PI, "p/sky")
	kid.scale = Vector3.ONE * 0.62
	kid.feel = "shout"
	bits["fall"] = 0.0


func stop() -> void:
	if not on:
		return
	on = false
	kind = ""
	ask_b.visible = false
	paper.visible = false
	main.fx.loop_sound("ferve", false)
	main.world.clock = clock0
	clock0 = -1.0
	for c in get_children():
		if not c is CanvasLayer:
			c.queue_free()
	guests.clear()
	plates.clear()
	shutters.clear()
	hands = []
	kid = null
	io = null
	main.comic = ""
	main.camera.fov = fov0
	main.talking = false


func _process(delta: float) -> void:
	if not on or io == null:
		return
	t += delta
	shot_t += delta
	bits["jolt"] = maxf(0.0, float(bits.get("jolt", 0.0)) - delta * 1.8)
	# andar
	if walking:
		var d: Vector3 = goal - io.position
		d.y = 0.0
		if d.length() < 0.06:
			walking = false
			io.play("p/calm", 0.7, true, 0.3)
		else:
			if io.anim.assigned_animation != "Walk_Loop":
				io.play("Walk_Loop", 0.85, true, 0.25)
			io.position += d.normalized() * minf(d.length(), delta * 1.25)
			io.rotation.y = lerp_angle(io.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * delta))
	else:
		io.rotation.y = lerp_angle(io.rotation.y, face_to, 1.0 - exp(-5.0 * delta))
	if hands.size() == 3 and not walking:
		io.reach = {"l": [to_global(hands[0]), hands[2]], "r": [to_global(hands[1]), hands[2]]}
	else:
		io.reach.clear()
	var tk: String = main.talk.who_now
	io.lip = main.talk.lip() if tk.contains("Ione") else Vector2(-1, 0)
	bits["vo"].lip = main.talk.lip() if tk == "Vorath" else Vector2(-1, 0)
	bits["nx"].lip = main.talk.lip() if tk == "Nox" else Vector2(-1, 0)
	if bits.has("open"):
		bits["open"] = minf(1.0, bits["open"] + delta * 0.9)
		for i in 2:
			shutters[i].rotation.y = (-1.0 if i == 0 else 1.0) * smoothstep(0.0, 1.0, bits["open"]) * 1.9
	if bits.has("door_t"):
		bits["door_t"] = minf(1.0, bits["door_t"] + delta * 0.9)
		bits["door"].rotation.y = -smoothstep(0.0, 1.0, bits["door_t"]) * 1.8
	if bits.has("wipe"):
		bits["wipe"] += delta
		var x: float = -0.8 + sin(bits["wipe"] * 3.4) * 0.32
		bits["cloth2"].position = Vector3(x, 1.0, 0.70 + cos(bits["wipe"] * 3.4) * 0.06)
		hands = [Vector3(-0.35, 1.0, 0.52), Vector3(x, 1.03, 0.62), 1.0]
	if bits.has("carry") and not bits.has("note"):
		var m: Vector3 = (to_local(io.bone_at("hand_l")) + to_local(io.bone_at("hand_r"))) * 0.5
		bits["box"].position = m + Vector3(0, 0.02, 0)
		if walking:
			var fw: Vector3 = -io.global_transform.basis.z
			var side: Vector3 = io.global_transform.basis.x
			var c: Vector3 = io.global_position + fw * 0.36 + Vector3(0, 1.08, 0)
			io.reach = {"l": [c - side * 0.15, 1.0], "r": [c + side * 0.15, 1.0]}
	elif bits.has("note"):
		if not bits.has("sheet"):
			bits["box"].position = Vector3(3.3, 1.05, -2.0)
			bits["sheet"] = _box(Vector3(2.64, 1.30, -1.85), Vector3(0.20, 0.27, 0.006), Color(0.96, 0.92, 0.80), false, Vector3(-0.35, 0, 0))
		bits["sheet"].position.y = 1.30 + sin(t * 1.3) * 0.006
	if steam_on:
		for i in bits["steam"].size():
			var b: MeshInstance3D = bits["steam"][i]
			var k := fposmod(t * 0.4 + i / 7.0, 1.0)
			b.position = b.get_meta("at") + Vector3(sin(t + i) * 0.05 * k, k * 0.9, 0)
			b.scale = Vector3.ONE * lerpf(0.05, 0.16, k)
			(b.material_override as StandardMaterial3D).albedo_color.a = 0.3 * (1.0 - k) * smoothstep(0.0, 0.2, k)
		flame.scale.y = 0.05 + 0.02 * absf(sin(t * 13.0))
	if bits.has("kneel"):
		bits["kneel"] = minf(1.0, bits["kneel"] + delta * 0.8)
		if io.anim.assigned_animation != "p/agacha":
			io.play("p/agacha", 0.0, true, 0.5)
		io.anim.seek(0.04, true)
		io.gaze = to_global(Vector3(2.4, 0.1, -0.6))
	elif io.anim.assigned_animation == "p/agacha":
		io.play("p/calm", 0.7, true, 0.4)
	# Vorath lava a louça, mal; a Nox amarra marmita
	var vo = bits["vo"]
	if vo.visible:
		var c: Vector3 = to_global(Vector3(3.55, 1.0, 0.75))
		vo.reach = {"l": [c + Vector3(0, 0.02, 0.10), 1.0], "r": [c + Vector3(-0.04 + sin(t * 7.0) * 0.05, 0.05, -0.06 + cos(t * 7.0) * 0.05), 1.0]}
		vo.gaze = to_global(Vector3(3.6, 0.9, 0.75)) if not bits.has("hush") else to_global(Vector3(0.95, 1.0, 0.75))
		var nx = bits["nx"]
		var e: Vector3 = to_global(Vector3(-1.95, 1.05, 0.72))
		nx.reach = {"l": [e + Vector3(-0.08, sin(t * 3.0) * 0.03, 0), 1.0], "r": [e + Vector3(0.08, cos(t * 3.0) * 0.03, 0), 1.0]}
		nx.gaze = e if not bits.has("hush") else to_global(Vector3(0.95, 1.0, 0.75))
	for q in guests:
		var f = q[0]
		var d2: Vector3 = q[1] - f.position
		if d2.length() > 0.08:
			f.position += d2.normalized() * delta * 1.3
		elif f.anim.assigned_animation == "Walk_Loop":
			f.play(["p/fold", "p/wave", "p/calm", "p/hip"][guests.find(q) % 4], 0.9, true, 0.3)
		f.gaze = io.bone_at("Head")
	if bits.has("fall"):
		bits["fall"] += delta
		var ft: float = bits["fall"]
		kid.position.y = maxf(0.0, 4.2 - 9.0 * ft * ft)
		if kid.position.y <= 3.0 and not bits.has("hole"):
			bits["hole"] = true
			main.fx.sound("pedrao", 1.4, 3.0)
			main.fx.sound("crack", 1.2, 2.0)
			main.ajustes.buzz(120)
			bits["jolt"] = 1.0
			for i in 12:
				var p := _box(Vector3(-1.1 + randf_range(-0.4, 0.4), 3.0, -0.9 + randf_range(-0.4, 0.4)), Vector3(randf_range(0.1, 0.4), 0.05, 0.12), Color(0.40, 0.25, 0.16))
				var tw := p.create_tween()
				tw.tween_property(p, "position", Vector3(p.position.x + randf_range(-0.7, 0.7), 0.04, p.position.z + randf_range(-0.7, 0.7)), 0.7).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(p, "rotation", Vector3(randf(), randf(), randf()) * 6.0, 0.7)
			# o buraco novo: um clarão nas tábuas
			_box(Vector3(-1.1, 2.995, -0.9), Vector3(0.9, 0.03, 0.8), Color(0.72, 0.90, 1.0), true, Vector3(0, 0.4, 0))
			var b2 := _box(Vector3(-1.1, 1.5, -0.9), Vector3(0.85, 3.0, 0.75), Color(1.0, 0.93, 0.66, 0.12), true)
			(b2.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if kid.position.y <= 0.0 and kid.anim.assigned_animation == "p/sky":
			kid.play("p/land", 1.0, true, 0.03)
			main.fx.dust(kid.global_position, 8, 1.2)
			main.fx.sound("heavy", 1.0, 0.0)
		if ft > 1.4 and kid.anim.assigned_animation == "p/land":
			kid.play("p/wave", 1.2, true, 0.2)
			kid.feel = "hurt"
		kid.lip = main.talk.lip() if tk == "Criança" else Vector2(-1, 0)
		kid.gaze = io.bone_at("Head")
		if not walking and shot != "buracos":
			io.gaze = kid.global_position + Vector3(0, 0.9, 0)
		if shot == "buracos":
			io.gaze = to_global(Vector3(-1.1, 3.1, -0.9) if shot_t < 1.6 else Vector3(1.15, 3.1, -0.15))


func frame() -> bool:
	if not on or io == null:
		return false
	var c: Camera3D = main.camera
	c.h_offset = 0.0
	c.v_offset = 0.0
	var g := global_position
	var h: Vector3 = io.bone_at("Head")
	var from := g + Vector3(0.2, 1.75, 5.3)
	var to := g + Vector3(0.1, 1.15, -0.6)
	c.fov = 46.0
	var slow := minf(shot_t, 12.0)
	match shot:
		"sala":
			from = g + Vector3(0.2 + sin(slow * 0.12) * 0.3, 1.8, 5.2 - slow * 0.05)
			to = g + Vector3(io.position.x * 0.35, 1.2, -0.8)
		"balcao":
			c.fov = 40.0
			from = g + Vector3(-1.5, 1.6, 2.9 - slow * 0.04)
			to = g + Vector3(-0.75, 1.15, 0.2)
		"fogo":
			c.fov = 38.0
			from = g + Vector3(0.9, 1.65, -0.5 + slow * 0.03)
			to = g + Vector3(2.55, 1.22, -1.75)
		"todos":
			c.fov = 50.0
			from = g + Vector3(-0.6, 1.7, 3.9)
			to = g + Vector3(0.7, 1.15, -0.4)
		"pratos":
			c.fov = 40.0
			from = g + Vector3(0.35, 1.75, 3.0 - slow * 0.05)
			to = g + Vector3(0.2, 1.12, 0.5)
		"armario":
			c.fov = 40.0
			from = g + Vector3(-1.5, 1.55, 0.2)
			to = g + Vector3(-3.4, 1.15, -1.2)
		"rosto":
			c.fov = 30.0
			from = h + Vector3(-0.85, 0.02, -0.95)
			to = h + Vector3(0, -0.02, 0)
		"chao":
			c.fov = 42.0
			from = g + Vector3(1.0, 0.45, 0.6 - slow * 0.02)
			to = g + Vector3(2.35, 0.55, -0.95)
		"porta":
			c.fov = 52.0
			from = g + Vector3(0.6, 1.7, -2.0)
			to = g + Vector3(0.0, 1.2, 3.0)
		"todos2":
			c.fov = 56.0
			from = g + Vector3(2.2, 2.0, -2.2)
			to = g + Vector3(-0.7, 0.95, 0.6)
		"buracos":
			c.fov = 48.0
			from = g + Vector3(0.1, 1.0, 1.9)
			to = g + Vector3(0.05, 2.25, -0.6)
		"rosto2":
			c.fov = 30.0
			from = h + Vector3(-0.25, 0.0, 1.45)
			to = h + Vector3(0, -0.04, 0)
		"fim":
			c.fov = 48.0
			from = g + Vector3(0.2, 1.8 + slow * 0.04, 6.2 + slow * 0.12)
			to = g + Vector3(0.1, 1.2, -0.2)
	var j: float = bits["jolt"] * 0.03
	var sh := Vector3(randf_range(-j, j), randf_range(-j, j), 0)
	c.global_position = from + sh
	c.look_at(to + sh, Vector3.UP)
	return true
