extends Control
# Abertura no formato de anime de TV: 90 segundos, cortes no tempo da música (165 bpm) e letra acompanhando a voz.
signal ended
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
const Story = preload("res://scripts/story.gd")
const BEAT := 60.0 / 165.0
const FIRST := 0.333
const SKY := Vector3(0, 5000, 0)
const COLORS := [Color(0.35, 0.75, 0.4), Color(0.9, 0.42, 0.25), Color(0.78, 0.92, 1.0), Color(0.6, 0.35, 0.75), Color(0.32, 0.25, 0.38)]
# quem ainda não tem lugar no jogo já aparece aqui
const NEW := {
	"ravel": {"race": "Humano", "build": 1, "height": 2, "hair": 21, "hairc": 3, "skin": 0, "eyes": 1, "iris": 4, "brows": 3, "nose": 1, "mouth": 0, "mood": 4, "marks": 0, "beard": 0, "extra": 0, "cut": 4, "c1": 4, "c2": 6, "c3": 8, "tail": 0, "acc": 1, "aura": 4, "voice": 1},
	"zuca": {"race": "Ferino", "build": 0, "height": 0, "hair": 14, "hairc": 7, "skin": 2, "eyes": 3, "iris": 3, "brows": 5, "nose": 0, "mouth": 1, "mood": 3, "marks": 3, "beard": 0, "extra": 1, "cut": 2, "c1": 8, "c2": 7, "c3": 1, "tail": 2, "acc": 0, "aura": 0, "voice": 2},
	"nox": {"race": "Humano", "build": 0, "height": 1, "hair": 8, "hairc": 0, "skin": 0, "eyes": 5, "iris": 5, "brows": 2, "nose": 0, "mouth": 1, "mood": 4, "marks": 0, "beard": 0, "extra": 0, "cut": 4, "c1": 6, "c2": 6, "c3": 1, "tail": 0, "acc": 1, "aura": 4, "voice": 2},
	"trombeta": {"race": "Autômato", "build": 2, "height": 0, "hair": 15, "hairc": 2, "skin": 11, "eyes": 2, "iris": 3, "brows": 5, "nose": 0, "mouth": 3, "mood": 3, "marks": 1, "beard": 0, "extra": 0, "cut": 3, "c1": 8, "c2": 1, "c3": 3, "tail": 0, "acc": 0, "aura": 0, "voice": 0},
}
# em que compasso cada cena começa
const SHOTS := [
	[0.0, "olho"], [1.0, "mundos"], [3.0, "vilao"], [4.0, "titulo"], [6.0, "corrida"], [10.0, "ceu"], [12.0, "estrelas"],
	[14.0, "sahra"], [16.0, "brann"], [18.0, "zuca"], [19.0, "tavo"], [20.0, "passos"], [22.0, "medo"], [24.5, "soco"],
	[25.6, "decola"], [28.0, "mirel"], [29.0, "oskar"], [30.0, "trovao"], [31.75, "tum1"], [32.25, "tum2"], [32.75, "tum3"], [33.0, "peito"],
	[34.0, "luta1"], [36.0, "luta2"], [38.0, "ar"], [40.0, "ondas"], [42.0, "pratos"], [44.0, "todos"],
	[45.75, "infinito"], [48.0, "bonito"], [49.75, "queda"], [51.75, "tum4"], [52.25, "tum5"], [52.75, "tum6"], [53.25, "final"],
]
const END := 86.0
var main
var t := 0.0
var shot := -1
var on := false
var beat := -1
var bars: Array = []
var fade: ColorRect
var white: ColorRect
var wait_l: Label
var logo
var letra
var orbs: Array = []
var cast := {}
var line: Array = []      # elenco ainda por montar
var stars
var back: MeshInstance3D
var props: Array = []
var base := Vector3.ZERO
var clock0 := 0.3
var height := 1e9
var roll := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	white = ColorRect.new()
	white.color = Color(1, 1, 1, 0)
	white.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(white)
	white.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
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
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(b)
		b.anchor_right = 1.0
		b.anchor_top = float(i)
		b.anchor_bottom = float(i)
		b.offset_top = 0.0 if i == 0 else -76.0
		b.offset_bottom = 44.0 if i == 0 else 0.0
		bars.append(b)
	letra = preload("res://scripts/letreiro.gd").new()
	add_child(letra)
	wait_l = Label.new()
	wait_l.add_theme_font_size_override("font_size", 24)
	wait_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(wait_l)
	wait_l.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	wait_l.grow_horizontal = GROW_DIRECTION_BOTH
	wait_l.offset_top = -130
	var skip := Label.new()
	skip.text = "Toque para pular"
	skip.add_theme_font_size_override("font_size", 16)
	skip.modulate.a = 0.55
	add_child(skip)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -150
	skip.offset_top = 10


func start() -> void:
	on = true
	visible = true
	t = 0.0
	shot = -1
	beat = -1
	logo.visible = false
	fade.color.a = 1.0
	white.color.a = 0.0
	letra.t = 0.0
	letra.who = ""
	base = main.player.global_position
	clock0 = main.world.clock
	main.ajustes.now = ""
	main.ajustes.music("")
	main.player.visible = false
	# o elenco entra um por quadro, para não travar
	line = [["heroi", main.player.look]]
	for c in Story.CH:
		for p in [["boss", "look"], ["mentor", "mlook"]]:
			var n: String = str(c[p[0]]).to_lower()
			for k in ["ione", "tavo", "mirel", "luma", "brann", "sahra", "oskar", "nhara", "vorath"]:
				if n.contains(k) and not line.any(func(x): return x[0] == k):
					line.append([k, c[p[1]]])
	for k in NEW:
		line.append([k, NEW[k]])
	back = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(235, 100)
	back.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fundo.gdshader")
	back.material_override = m
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.visible = false
	main.add_child(back)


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
	_clear()
	for k in cast:
		cast[k].queue_free()
	cast.clear()
	line.clear()
	back.queue_free()
	main.world.clock = clock0
	main.world.advance(0.0)
	var p = main.player
	p.global_position = base
	p.rotation.y = PI
	p.visible = true
	main.fx.charging(base, 0.0, Color.WHITE, 0.1)
	for n in ["charge", "wind"]:
		main.fx.loop_sound(n, false)
	Engine.time_scale = 1.0
	main.camera.h_offset = 0.0
	main.camera.v_offset = 0.0
	ended.emit()


func _clear() -> void:
	for o in orbs + props:
		if is_instance_valid(o):
			o.queue_free()
	orbs.clear()
	props.clear()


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


# espaço: fundo liso e, se pedido, estrelas
func _space(yes: bool, with_stars := true) -> void:
	var e: Environment = main.world.env
	e.background_mode = Environment.BG_COLOR if yes else Environment.BG_SKY
	e.background_color = Color(0.012, 0.015, 0.045)
	e.fog_enabled = not yes
	if yes and with_stars and stars == null:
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
			var d := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.8, 3.4)), SKY + d * randf_range(1200, 1900)))
		stars = MultiMeshInstance3D.new()
		stars.multimesh = mm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.9, 0.95, 1.0)
		m.disable_fog = true
		stars.material_override = m
		main.add_child(stars)
	if stars:
		stars.visible = yes and with_stars
	if not yes and stars:
		stars.queue_free()
		stars = null


# altura segura da câmera por cima do relevo
func _over(x: float, z: float, up: float) -> Vector3:
	var top: float = main.world.ground(x, z)
	for d in [Vector2(20, 0), Vector2(-20, 0), Vector2(0, 20), Vector2(0, -20)]:
		top = maxf(top, main.world.ground(x + d.x, z + d.y))
	return Vector3(x, top + up, z)


func _bg(mode: int, a: Color, b: Color) -> void:
	_space(true, false)
	back.visible = true
	var m: ShaderMaterial = back.material_override
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("a", a)
	m.set_shader_parameter("b", b)


# põe alguém em cena
func _put(n: String, at: Vector3, yaw: float, anim: String, speed := 1.0, feel := ""):
	var f = cast[n]
	f.on(true)
	f.global_position = at
	f.rotation = Vector3(0, yaw, 0)
	f.model.rotation = Vector3(0, PI, 0)
	f.feel = feel
	f.gaze = Vector3.INF
	f.velocity = Vector3.ZERO
	f.grounded = false
	f.ease_from = []
	f.shown = []
	f.play(anim, speed, true, 0.0)
	return f


func _g(x: float, z: float) -> Vector3:
	var p := base + Vector3(x, 0, z)
	return Vector3(p.x, main.world.ground(p.x, p.z), p.z)


func _look(from: Vector3, to: Vector3, fov := 45.0, tilt := 0.0) -> void:
	var c: Camera3D = main.camera
	c.fov = fov
	c.global_position = from
	c.look_at(to)
	c.rotation.z = tilt


func _pop(a := 0.8) -> void:
	white.color.a = a


func _bar(b: float) -> float:
	return FIRST + b * BEAT * 4.0


func _enter(i: int) -> void:
	shot = i
	height = 1e9
	letra.who = ""
	logo.visible = false
	for k in cast:
		if cast[k].visible:
			cast[k].set_aura(false)
			cast[k].aura_size = 0.0
			cast[k].on(false)
	_clear()
	back.visible = false
	_space(false)
	main.world.clock = 0.36
	main.fx.charging(base, 0.0, Color.WHITE, 0.1)
	var ac: Color = Look.AURAS[int(main.player.look.get("aura", 1))]
	match SHOTS[i][1]:
		"olho":
			_bg(0, Color(0.10, 0.14, 0.35), Color(0.01, 0.01, 0.05))
			_put("heroi", SKY, PI, "p/calm", 0.4, "focus")
		"mundos":
			_space(true)
			for k in 5:
				_ball(SKY, 58.0, COLORS[k])
			_pop()
		"vilao":
			_bg(0, Color(0.55, 0.1, 0.65), Color(0.05, 0.0, 0.1))
			_put("vorath", SKY, PI, "p/fold", 0.5, "focus").set_aura(true, Color(0.7, 0.25, 1.0), 0.9)
			_pop(0.5)
		"titulo":
			main.world.clock = 0.262
			_put("heroi", _g(0, 0), 0.0, "p/hip", 0.5)
			logo.visible = true
			_pop(1.0)
		"corrida":
			main.world.clock = 0.268
			_put("heroi", _g(-40, 0), -PI * 0.5, "Sprint_Loop", 1.15, "happy")
		"ceu":
			_put("heroi", _g(0, 0), PI, "p/scout", 0.6)
		"estrelas":
			_space(true)
			for k in 5:
				_ball(SKY + Vector3([-190, 170, -120, 210, 40][k], [40, -50, -90, 80, 110][k], -260.0 - k * 130.0), 60.0, COLORS[k])
			_put("heroi", SKY, 0.0, "p/fly_fast", 1.0, "happy").set_aura(true, ac, 0.8)
		"sahra":
			_bg(1, Color(1.0, 0.72, 0.25), Color(0.85, 0.25, 0.08))
			_put("sahra", SKY, PI * 0.74, "Sprint_Loop", 1.5, "happy")
			letra.card("SAHRA", "A MAIS RÁPIDA DE TODAS")
			_pop(0.5)
		"brann":
			_bg(0, Color(0.95, 0.85, 0.45), Color(0.45, 0.28, 0.12))
			_put("brann", SKY, PI + 0.25, "p/palmfist", 0.9, "happy")
			letra.card("BRANN", "O PADEIRO DE PEDRA", false)
			_pop(0.5)
		"zuca":
			_bg(2, Color(1.0, 0.65, 0.8), Color(0.85, 0.25, 0.5))
			_put("zuca", SKY, PI - 0.3, "p/wave", 1.1, "happy")
			letra.card("ZUCA", "NÃO ACEITA FIADO")
			_pop(0.5)
		"tavo":
			_bg(2, Color(0.95, 0.6, 0.35), Color(0.4, 0.15, 0.1))
			_put("tavo", SKY, PI + 0.3, "p/fold", 0.7)
			letra.card("TAVO", "UMA ÚLTIMA CORRIDA", false)
			_pop(0.5)
		"passos":
			main.world.clock = 0.712
			_put("heroi", _g(-0.55, 0), PI, "Walk_Loop", 1.0, "happy")
			_put("ravel", _g(0.6, 0.15), PI, "Walk_Formal_Loop", 1.0)
			letra.card("RAVEL", "O RIVAL", false)
		"medo":
			_bg(0, Color(0.35, 0.05, 0.45), Color(0.02, 0.0, 0.05))
			_put("vorath", SKY + Vector3(0.75, 0, -0.9), PI, "p/fold", 0.4)
			_put("nox", SKY + Vector3(-0.7, 0, 0), PI + 0.15, "p/calm", 0.6)
			letra.card("NOX", "QUEM É ELA?")
		"soco":
			_bg(0, Color(1.0, 0.85, 0.3), ac.darkened(0.3))
			_put("heroi", SKY, PI, "p/cross", 0.8, "shout")
			_pop()
		"decola":
			var f = _put("heroi", _g(0, 0), 0.0, "p/fly_up", 1.0, "happy")
			f.set_aura(true, ac, 1.0)
			main.fx.dust(f.global_position, 16, 3.0)
			main.fx.ring(f.global_position + Vector3(0, 0.2, 0), ac, 9.0, 0.8)
			_pop(0.9)
		"mirel":
			_bg(2, Color(0.75, 0.92, 1.0), Color(0.35, 0.45, 0.85))
			_put("mirel", SKY, PI - 0.3, "Idle_Talking_Loop", 1.2, "happy")
			letra.card("MIREL", "PLANO DE 37 PASSOS")
			_pop(0.5)
		"oskar":
			_bg(2, Color(0.55, 0.75, 1.0), Color(0.1, 0.15, 0.4))
			_put("oskar", SKY, PI + 0.3, "p/tired", 0.6).mood = [0.0, 0.0, 0.2, 0.0, 0.0, 0.8, 0.1, 0.35, 0.0, 0.0, 0.0]
			letra.card("OSKAR", "LUTA DORMINDO", false)
			_pop(0.5)
		"trovao":
			_put("heroi", _g(0, 0), PI, "p/charge", 1.0, "rage").set_aura(true, ac, 1.3)
		"tum1", "tum4":
			_bg(0, Color(0.4, 1.0, 0.6), Color(0.05, 0.25, 0.15))
			_put("luma" if SHOTS[i][1] == "tum1" else "ravel", SKY, PI, "p/calm", 1.0, "happy" if SHOTS[i][1] == "tum1" else "")
			_pop(0.7)
		"tum2", "tum5":
			_bg(0, Color(0.95, 0.6, 1.0), Color(0.25, 0.05, 0.3))
			_put("nhara" if SHOTS[i][1] == "tum2" else "nox", SKY, PI, "p/calm", 1.0)
			_pop(0.7)
		"tum3", "tum6":
			_bg(0, Color(1.0, 0.8, 0.5), Color(0.4, 0.1, 0.05))
			_put("ione", SKY, PI, "p/calm", 1.0, "happy")
			_pop(0.7)
		"peito":
			_bg(0, Color(1.0, 0.95, 0.7), ac)
			_put("heroi", SKY, PI, "p/palmfist", 0.8, "happy").set_aura(true, ac, 0.8)
			_pop()
		"luta1", "luta2":
			_put("heroi", _g(-0.62, 0), -PI * 0.5, "p/idle", 1.0, "shout")
			_put("brann" if SHOTS[i][1] == "luta1" else "ravel", _g(0.62, 0), PI * 0.5, "p/idle", 1.0, "focus")
			_pop(0.6)
		"ar":
			main.world.clock = 0.722
			_put("heroi", _g(-0.7, 0) + Vector3(0, 60, 0), -PI * 0.5, "p/flurry", 1.3, "shout").set_aura(true, ac, 0.8)
			_put("sahra", _g(0.7, 0) + Vector3(0, 60, 0), PI * 0.5, "p/flurry", 1.3, "focus").set_aura(true, Color(1.0, 0.35, 0.2), 0.8)
			_pop(0.6)
		"ondas":
			main.world.clock = 0.80
			_put("heroi", _g(-9, 0), -PI * 0.5, "p/beam_fire", 0.6, "yell").set_aura(true, ac, 1.1)
			_put("vorath", _g(9, 0), PI * 0.5, "p/beam_fire", 0.6, "rage").set_aura(true, Color(0.7, 0.25, 1.0), 1.1)
			for k in 2:
				var c: Color = [ac, Color(0.7, 0.25, 1.0)][k]
				var m := CylinderMesh.new()
				m.top_radius = 0.42
				m.bottom_radius = 0.42
				m.height = 8.2
				for z in 2:
					var b := MeshInstance3D.new()
					b.mesh = m
					b.material_override = main.fx._mat(Color(1, 1, 1, 0.95) if z == 0 else Color(c.r, c.g, c.b, 0.45))
					main.add_child(b)
					b.scale = Vector3(0.45, 1, 0.45) if z == 0 else Vector3.ONE
					b.rotation.z = PI * 0.5
					b.global_position = _g(0, 0) + Vector3(-4.4 + 8.8 * k, 1.35, 0)
					props.append(b)
			var s := MeshInstance3D.new()
			s.mesh = main.fx._sphere(1.0)
			s.material_override = main.fx._mat(Color(1, 1, 1, 0.9))
			main.add_child(s)
			s.global_position = _g(0, 0) + Vector3(0, 1.35, 0)
			props.append(s)
			_pop(0.8)
		"pratos":
			# três pratos para duas pessoas: ninguém explica
			_bg(2, Color(1.0, 0.75, 0.45), Color(0.35, 0.14, 0.08))
			_put("ione", SKY + Vector3(0, 0, -0.55), PI, "p/calm", 0.6).gaze = SKY + Vector3(0.42, 0.95, 0.15)
			var wood := StandardMaterial3D.new()
			wood.albedo_color = Color(0.42, 0.24, 0.13)
			var cup := StandardMaterial3D.new()
			cup.albedo_color = Color(0.93, 0.9, 0.84)
			var cloth := StandardMaterial3D.new()
			cloth.albedo_color = Color(0.85, 0.25, 0.2)
			var tb := BoxMesh.new()
			tb.size = Vector3(1.7, 0.06, 0.6)
			_prop(tb, wood, SKY + Vector3(0, 0.86, 0.1))
			for k in 3:
				var bw := CylinderMesh.new()
				bw.top_radius = 0.13
				bw.bottom_radius = 0.07
				bw.height = 0.09
				_prop(bw, cup, SKY + Vector3(-0.46 + 0.46 * k, 0.935, 0.14))
			var cl := SphereMesh.new()
			cl.radius = 0.155
			cl.height = 0.14
			_prop(cl, cloth, SKY + Vector3(0.46, 0.975, 0.14))
		"todos":
			var row := ["heroi", "ravel", "zuca", "tavo", "mirel", "luma", "sahra"]
			for k in row.size():
				var x: float = [0.0, 1.3, -1.3, 2.7, -2.6, 0.9, -0.8][k]
				_put(row[k], _g(x, -[0.0, 0.8, 0.9, 1.7, 1.8, 2.6, 2.7][k]), PI, "Sprint_Loop" if k % 2 == 0 else "Jog_Fwd_Loop", 1.1 + 0.05 * k, "happy" if k != 1 else "focus")
			_pop(0.5)
		"infinito":
			_space(true)
			for k in 5:
				_ball(SKY + Vector3(cos(TAU * k / 5.0) * 200.0, sin(TAU * k / 5.0) * 130.0, -520), 58.0, COLORS[k])
			_put("heroi", SKY, 0.0, "p/fly_fast", 1.0, "happy").set_aura(true, ac, 1.2)
			_pop()
		"bonito":
			main.world.clock = 0.712
			var row := ["heroi", "ravel", "zuca", "luma", "ione"]
			for k in 5:
				_put(row[k], _g(-2.2 + k * 1.1, 0.25 * absf(k - 2)), 0.0, ["p/hip", "p/fold", "p/wave", "p/calm", "p/calm"][k], 0.6)
		"queda":
			main.world.clock = 0.80
			var f = _put("heroi", _g(0, 0) + Vector3(0, 40, 0), PI, "p/drop", 0.35)
			f.mood = [1.25, 0.0, 0.7, -0.35, 0.0, 0.8, -0.1, 0.25, 0.0, 0.0, 0.0]
		"final":
			main.world.clock = 0.266
			var row := [["heroi", 0.0, 0.0, "p/palmfist"], ["ravel", 1.15, 0.5, "p/fold"], ["zuca", -1.1, 0.45, "p/wave"], ["ione", -2.2, 0.8, "p/calm"], ["luma", 2.25, 0.8, "p/hip"], ["tavo", 3.3, 1.2, "p/fold"], ["mirel", -3.2, 1.2, "Idle_Talking_Loop"], ["brann", 1.75, 2.1, "p/palmfist"], ["sahra", -1.75, 2.0, "p/stretch"], ["oskar", 3.0, 2.6, "p/tired"], ["nhara", -3.0, 2.6, "p/hip"], ["trombeta", 0.35, 2.3, "p/scout"], ["nox", -4.6, 3.4, "p/calm"], ["vorath", 4.6, 3.4, "p/fold"]]
			for r in row:
				_put(r[0], _g(r[1] * 1.12, -r[2] * 0.8), PI, r[3], 0.7, "happy" if r[0] in ["heroi", "zuca", "brann", "mirel", "ione", "trombeta"] else "")
			cast["oskar"].mood = [0.0, 0.0, 0.2, 0.0, 0.0, 0.8, 0.1, 0.35, 0.0, 0.0, 0.0]
			cast["heroi"].mood = Look.MOOD[3]
			logo.visible = true
			_pop(1.0)


func _prop(m: Mesh, mat: Material, at: Vector3) -> void:
	var b := MeshInstance3D.new()
	b.mesh = m
	b.material_override = mat
	main.add_child(b)
	b.global_position = at
	props.append(b)


# acontecimentos em cima da batida
func _on_beat(n: int) -> void:
	var s: String = SHOTS[shot][1] if shot >= 0 else ""
	var fx = main.fx
	match s:
		"luta1", "luta2":
			var a = cast["heroi"]
			var b = cast["brann" if s == "luta1" else "ravel"]
			var k := n % 4
			var mine: bool = k < 2 or s == "luta2" and k == 3
			var hit = a if mine else b
			var got = b if mine else a
			hit.play("p/" + (["cross", "hook", "upper", "palm"] if s == "luta1" else ["kick", "spin", "jab", "knee"])[k], 1.7, true, 0.05)
			got.play("p/" + ["hurt_l", "block", "hurt_gut", "hurt_r"][k], 1.4, true, 0.05)
			fx.impact(_g(0.25 if mine else -0.25, 0) + Vector3(0, 1.35, 0), k == 3)
			roll = [0.10, -0.12, 0.06, -0.16][k]
		"ar":
			fx.impact(_g(randf_range(-0.2, 0.2), 0) + Vector3(0, 61.0 + randf_range(0.0, 0.7), 0), n % 2 == 0)
			fx.ghost(cast["heroi" if n % 2 == 0 else "sahra"], Color(1.0, 0.8, 0.4), 0.3)
		"trovao":
			fx.shake(0.4)
			fx.ring(_g(0, 0) + Vector3(0, 0.2, 0), cast["heroi"].ki_color, 7.0, 0.5)
		"ondas":
			fx.shake(0.5)
			fx.ring_facing(_g(0, 0) + Vector3(0, 1.35, 0), Vector3.RIGHT, Color(1, 1, 1, 0.9), 4.0)
		"soco":
			if n % 2 == 1:
				_pop(0.7)


func _process(delta: float) -> void:
	if not on:
		return
	if not line.is_empty():
		wait_l.text = "Preparando a abertura..."
		var one: Array = line.pop_front()
		var f = Ator.new()
		main.add_child(f)
		f.build_body()
		f.apply_look(Look.full((one[1] as Dictionary).duplicate()))
		f.on(false)
		cast[one[0]] = f
		if line.is_empty():
			wait_l.text = ""
			main.ajustes.music("abertura", 0.02)
		return
	t += delta
	# a imagem segue o relógio da música, mesmo se o celular engasgar
	if not main.ajustes.players.is_empty():
		var a: float = main.ajustes.players[0].get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if main.ajustes.players[0].playing and absf(a - t) > 0.07 and a > 0.1:
			t = a
	letra.t = t
	var i := 0
	while i < SHOTS.size() - 1 and t >= _bar(SHOTS[i + 1][0]):
		i += 1
	if i != shot:
		_enter(i)
	var bn := int(floorf((t - FIRST) / BEAT))
	if bn != beat:
		beat = bn
		_on_beat(maxi(bn, 0))
	var from := _bar(SHOTS[i][0]) if i > 0 else 0.0
	var to := _bar(SHOTS[i + 1][0]) if i < SHOTS.size() - 1 else END
	var u := t - from
	var k := clampf(u / (to - from), 0.0, 1.0)
	var s := smoothstep(0.0, 1.0, k)
	var pulse := pow(1.0 - fposmod((t - FIRST) / BEAT, 1.0), 3.0)
	white.color.a = maxf(0.0, white.color.a - delta * 3.6)
	fade.color.a = clampf(maxf(1.0 - t / 0.5, (t - END + 2.0) / 2.0), 0.0, 1.0)
	var cam: Camera3D = main.camera
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	_frame(SHOTS[i][1], u, k, s, pulse, delta)
	var sh: float = main.fx.shake_amount
	if sh > 0.01:
		cam.h_offset += randf_range(-sh, sh) * 0.12
		cam.v_offset += randf_range(-sh, sh) * 0.12
	if back.visible:
		var fwd := -cam.global_transform.basis.z
		back.global_transform = Transform3D(cam.global_transform.basis, cam.global_position + fwd * 60.0)
		var wide := tan(deg_to_rad(cam.fov * 0.5)) * 120.0
		back.scale = Vector3.ONE * wide / 100.0 * 1.02
		var m: ShaderMaterial = back.material_override
		m.set_shader_parameter("tempo", t)
		m.set_shader_parameter("pulso", pulse)
	main.world.advance(0.0)
	main.world.update(base if cam.global_position.y > 3000.0 else cam.global_position)
	if t >= END:
		stop()


func _frame(n: String, u: float, k: float, s: float, pulse: float, delta: float) -> void:
	var w = main.world
	var hs: float = cast["heroi"].model.scale.y
	match n:
		"olho":
			# bem perto dos olhos, que se abrem na primeira batida
			_look(SKY + Vector3(lerpf(-0.05, 0.03, k), 1.665 * hs, 0.62), SKY + Vector3(0, 1.668 * hs, 0), 24.0 - 4.0 * s)
			if u < 0.45:
				cast["heroi"].blink_t = -0.07
		"mundos":
			var out := 1.0 - exp(-u * 1.8)
			for q in orbs.size():
				var a := TAU * q / 5.0 + 0.3 + u * 0.25
				orbs[q].global_position = SKY + Vector3(cos(a) * 190.0 * out, sin(a) * 120.0 * out, sin(a * 2.0) * 60.0 * out)
				orbs[q].rotation.y = t * 0.3
			_look(SKY + Vector3(20, 20, 300 + out * 170), SKY, 45.0, 0.12 * k)
		"vilao":
			_look(SKY + Vector3(0.5, 1.15, 2.1 - 0.35 * k), SKY + Vector3(0, 1.55, 0), 42.0, -0.12)
		"titulo":
			var g := _g(0, 0)
			_look(g + Vector3(1.4 + 0.5 * k, 0.45, 4.6 + k), g + Vector3(0.2, 2.3, 0), 58.0)
			logo.k = clampf(u * 4.0, 0.0, 1.0)
			var z := 1.75 + 1.6 * pow(1.0 - clampf(u * 4.0, 0.0, 1.0), 2.0) + 0.05 * pulse
			logo.scale = Vector2(z, z)
			logo.position = Vector2(size.x * 0.5 - 270.0 * z, size.y * 0.36 - 75.0 * z)
		"corrida":
			var f = cast["heroi"]
			var x := -40.0 + u * 8.6
			f.global_position = _g(x, 0)
			height = lerpf(height, f.global_position.y, 1.0 - exp(-6.0 * delta)) if height < 1e8 else f.global_position.y
			var c := Vector3(f.global_position.x + 1.6 - 2.4 * k, height + 0.9, base.z + lerpf(6.2, 3.4, s))
			c.y = maxf(c.y, w.ground(c.x, c.z) + 0.35)
			_look(c, Vector3(f.global_position.x + 0.5, height + 1.1, base.z), 48.0)
			w.clock = lerpf(0.266, 0.30, k)
		"ceu":
			var g := _g(0, 0)
			var a := lerpf(0.5, -0.5, s)
			_look(g + Vector3(sin(a) * 2.6, 0.7, cos(a) * 2.6), g + Vector3(0, 1.75 + 0.35 * s, 0), 46.0)
			cast["heroi"].gaze = g + Vector3(0.5, 9, 6)
		"estrelas", "infinito":
			var f = cast["heroi"]
			f.global_position = SKY + Vector3(sin(u * 1.7) * 1.4, cos(u * 1.3) * 0.7, -u * (30.0 if n == "estrelas" else 75.0))
			f.model.rotation.z = sin(u * 1.7 + 1.2) * 0.4
			f.pitch_extra = 0.0
			var p: Vector3 = f.global_position + Vector3(0, 1.0, 0)
			_look(p + Vector3(lerpf(2.6, -2.2, s), lerpf(-0.6, 1.5, s), lerpf(3.0, 5.6, s)), p + Vector3(0, 0, -5), 62.0, 0.2 * sin(u * 1.4))
			for q in orbs.size():
				orbs[q].rotation.y = t * 0.2
		"sahra", "brann", "zuca", "tavo", "mirel", "oskar":
			# apresentação: entra rápido, freia e desliza devagar
			var in_k := 1.0 - pow(1.0 - clampf(u / 0.3, 0.0, 1.0), 3.0)
			var side := 1.0 if letra.left else -1.0
			var who = cast[n]
			var tall: float = who.model.scale.y
			var far := lerpf(3.6, 2.15, in_k) - 0.22 * k
			_look(SKY + Vector3(-0.95 * side, 1.12 * tall, far * tall), SKY + Vector3(-0.62 * side, 1.28 * tall, 0), 44.0, 0.07 * side)
		"passos":
			for q in 2:
				var f = cast[["heroi", "ravel"][q]]
				f.global_position = _g([-0.55, 0.6][q], u * 1.35 + 0.15 * q)
			var g := _g(0, u * 1.35)
			_look(g + Vector3(lerpf(-0.7, 0.4, s), 1.05, 3.3), g + Vector3(0.0, 1.25, 0), 42.0)
			w.clock = lerpf(0.712, 0.726, k)
		"medo":
			_look(SKY + Vector3(lerpf(-0.5, 0.35, s), 0.85, 2.7 - 0.4 * k), SKY + Vector3(0.05, 1.45, -0.4), 46.0, 0.08)
		"soco":
			_look(SKY + Vector3(0.25, 1.38, 1.75 + 0.5 * k), SKY + Vector3(0, 1.38, 0), 58.0, -0.1)
		"decola":
			var f = cast["heroi"]
			var up := 2.0 + pow(u, 2.2) * 13.0
			f.global_position = _g(0, -u * 9.0) + Vector3(0, up, 0)
			var p: Vector3 = f.global_position
			var c := p + Vector3(lerpf(3.2, 1.4, s), lerpf(-1.7, -3.2, s), lerpf(4.2, 6.0, s))
			c.y = maxf(c.y, w.ground(c.x, c.z) + 0.4)
			_look(c, p + Vector3(0, 1.4, 0), 64.0, 0.1 * sin(u * 2.0))
		"trovao":
			var g := _g(0, 0)
			_look(g + Vector3(lerpf(0.9, 0.0, s), lerpf(0.5, 1.5, s), lerpf(4.6, 1.5, s)), g + Vector3(0, lerpf(1.15, 1.5, s), 0), 50.0, 0.05 * sin(u * 9.0))
			main.fx.charging(g, 0.8, cast["heroi"].ki_color, delta)
		"tum1", "tum2", "tum3", "tum4", "tum5", "tum6":
			var who: String = {"tum1": "luma", "tum2": "nhara", "tum3": "ione", "tum4": "ravel", "tum5": "nox", "tum6": "ione"}[n]
			var tall: float = cast[who].model.scale.y
			_look(SKY + Vector3(0.0, 1.62 * tall, 1.0 - 0.14 * pulse), SKY + Vector3(0, 1.6 * tall, 0), 40.0)
		"peito":
			_look(SKY + Vector3(0.35, 1.3, 1.9 + 0.5 * k), SKY + Vector3(0, 1.32, 0), 46.0, 0.06)
		"luta1", "luta2":
			var g := _g(0, 0)
			var a: float = [0.30, -0.42, 0.12, -0.2][int(u / (BEAT * 2.0)) % 4]
			var far := 2.9 - 0.25 * pulse
			var c := g + Vector3(sin(a) * far, 0.95 + 0.45 * absf(a), cos(a) * far)
			c.y = maxf(c.y, w.ground(c.x, c.z) + 0.3)
			_look(c, g + Vector3(0, 1.2, 0), 52.0, roll)
		"ar":
			var g := _g(0, 0) + Vector3(0, 61.1, 0)
			var a := lerpf(-1.1, 1.3, k)
			_look(g + Vector3(sin(a) * 3.4, -0.7 + 1.2 * k, cos(a) * 3.4), g, 56.0, 0.25 * sin(u * 3.0))
		"ondas":
			var g := _g(0, 0)
			_look(g + Vector3(lerpf(-4.0, 3.0, s), 1.3 + k, lerpf(8.5, 7.0, s)), g + Vector3(0, 1.7, 0), 66.0, 0.08)
			if props.size() > 4:
				props[4].scale = Vector3.ONE * (1.0 + 0.5 * k + 0.35 * pulse)
			cast["heroi"].anim.seek(minf(cast["heroi"].anim.current_animation_position, 0.35))
		"pratos":
			_look(SKY + Vector3(lerpf(-0.35, 0.3, s), 1.5, 2.25 - 0.3 * s), SKY + Vector3(lerpf(0.0, 0.18, s), 1.24, 0), 46.0)
		"todos":
			var g := _g(0, 0)
			_look(g + Vector3(lerpf(-1.2, 0.8, s), 0.65, 3.7), g + Vector3(0, 1.25, -0.9), 58.0, 0.05 * sin(u * 8.0))
		"bonito":
			var g := _g(0, 0)
			_look(g + Vector3(lerpf(-0.8, 0.8, s), 1.5, 4.4 + 1.6 * s), g + Vector3(0, 1.75, -4), 56.0)
			w.clock = lerpf(0.710, 0.730, k)
		"queda":
			# o olho arregalado do final já está aqui
			var f = cast["heroi"]
			f.global_position = _g(0, 0) + Vector3(0, 46.0 - u * 3.0, 0)
			f.model.rotation = Vector3(-1.35, PI, 0)
			var hb: int = f.skeleton.find_bone("Head")
			var h: Transform3D = f.skeleton.global_transform * f.skeleton.get_bone_global_pose(hb)
			var out: Vector3 = f.model.global_transform.basis.orthonormalized() * Vector3(0, 0, 1)
			var eye: Vector3 = h.origin + f.model.global_transform.basis.orthonormalized() * Vector3(0, 0.09, 0)
			var c := eye + out * lerpf(2.4, 0.62, s) + Vector3(0.25 * (1.0 - s), 0, 0)
			main.camera.fov = 34.0
			main.camera.global_position = c
			main.camera.look_at(eye, f.model.global_transform.basis.y.normalized())
			f.blink_t = 1.0
			f.gaze = c
		"final":
			var g := _g(0, 0)
			var e := 1.0 - exp(-u * 1.3)
			_look(g + Vector3(0, lerpf(1.2, 1.55, e), lerpf(2.6, 5.3, e)), g + Vector3(0, lerpf(1.45, 1.72, e), 0), 52.0)
			logo.k = clampf(u * 3.0 - 0.4, 0.0, 1.0)
			var z := 1.25 + 1.2 * pow(1.0 - clampf(u * 3.0 - 0.4, 0.0, 1.0), 2.0) + 0.03 * pulse
			logo.scale = Vector2(z, z)
			logo.position = Vector2(size.x * 0.5 - 270.0 * z, 58.0)
			w.clock = lerpf(0.264, 0.30, k)
