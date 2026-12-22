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
var foe
var beat := 0
var stars
var base := Vector3.ZERO
# início, duração, legenda
const SHOTS := [
	[0.0, 6.0, "Há mil anos, existia um mundo só."],
	[6.0, 5.5, "Alguém o partiu em cinco."],
	[11.5, 6.0, "Desde então, cada pedaço guarda uma luz. E algo com fome espera entre eles."],
	[17.5, 5.0, "Hoje, alguém acordou na beira da estrada."],
	[22.5, 5.5, "Sem nome. Sem memória."],
	[28.0, 5.0, "Com o chão pulsando no ritmo do peito."],
	[33.0, 5.5, ""],
]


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
	if is_instance_valid(foe):
		foe.queue_free()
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
	_space(i < 2)
	shot = i
	beat = 0
	sub_l.text = SHOTS[i][2]
	var p = main.player
	p.global_position = base
	p.visible = i >= 3
	p.effort(false)
	match i:
		0:
			_ball(Vector3(0, 5000, 0), 100.0, Color(0.3, 0.6, 0.45))
		1:
			orbs[0].queue_free()
			orbs.clear()
			var cs := [Color(0.35, 0.75, 0.4), Color(0.9, 0.42, 0.25), Color(0.78, 0.92, 1.0), Color(0.6, 0.35, 0.75), Color(0.32, 0.25, 0.38)]
			for k in 5:
				_ball(Vector3(0, 5000, 0), 58.0, cs[k])
			main.fx.sound("sonic", 0.6, 2.0)
		3:
			for o in orbs:
				o.queue_free()
			orbs.clear()
			p.rotation.y = PI
			p.play("p/tired", 0.5, true)
		4:
			p.play("p/scout", 0.8, true)
		5:
			p.play("p/charge_in", 1.0, true)
		6:
			p.set_aura(false)
			main.fx.charging(p.global_position, 0.0, p.aura_color, 0.1)
			main.fx.loop_sound("charge", false)
			p.effort(true)
			p.play("p/takeoff", 1.0, true)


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
	fade.color.a = maxf(1.0 - u / 0.5, 1.0 - (SHOTS[i][1] - u) / 0.35) if i < 6 else 1.0 - u / 0.3
	fade.color.a = clampf(fade.color.a, 0.0, 1.0)
	sub_l.modulate.a = clampf(minf(u - 0.4, SHOTS[i][1] - u - 0.3) * 2.0, 0.0, 1.0)
	var cam: Camera3D = main.camera
	var p = main.player
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.fov = 45.0
	p.model.rotation = Vector3(0, PI, 0)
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
		2:
			cam.fov = 58.0
			var g := base + Vector3(lerpf(-520, -300, k), 0, lerpf(420, 150, k))
			cam.global_position = g + Vector3(0, main.world.ground(g.x, g.z) + 38.0 - base.y, 0)
			cam.look_at(base + Vector3(-60, 6, -120))
			main.world.clock = lerpf(0.70, 0.76, k)
		3:
			main.world.clock = 0.29
			cam.global_position = base + Vector3(lerpf(2.6, 1.7, s), lerpf(0.5, 0.75, s), lerpf(3.4, 2.7, s))
			cam.look_at(base + Vector3(0, 0.95, 0))
		4:
			cam.fov = 34.0
			cam.global_position = base + Vector3(lerpf(-1.1, -0.5, s), 1.7, 2.5)
			cam.look_at(base + Vector3(0, 1.62, 0))
		5:
			cam.fov = 52.0
			cam.global_position = base + Vector3(sin(0.5 + s * 1.5) * 5.2, 0.6 + s * 0.8, cos(0.5 + s * 1.5) * 5.2)
			cam.look_at(base + Vector3(0, 1.2, 0))
			if u > 0.25 and beat == 0:
				beat = 1
				p.effort(true)
				main.fx.sound("kistart")
				main.fx.voice("voz_impeto", p.tone)
				main.fx.smash_ground(base, 1.6)
				main.fx.loop_sound("charge", true)
			if u > 0.62:
				p.play("p/charge")
			if beat == 1:
				p.set_aura(true, p.aura_color, 0.95 + 0.3 * s)
				main.fx.charging(base, clampf(u * 0.4, 0.2, 1.0), p.aura_color, delta)
			var q: float = main.fx.shake_amount * 0.3
			cam.h_offset = randf_range(-q, q)
			cam.v_offset = randf_range(-q, q)
		6:
			if u > 0.24 and beat == 0:
				beat = 1
				main.fx.smash_ground(base, 1.6)
				main.fx.sound("sonic")
				main.fx.loop_sound("wind", true)
			var fly := maxf(0.0, u - 0.24)
			if fly > 0.0:
				p.play("p/fly_fast" if fly > 0.55 else "p/fly_up", 1.0, false, 0.25)
				p.velocity = Vector3(0, 12, 45) if fly > 0.5 else Vector3(0, 24, 4)
				p.global_position = base + Vector3(0, minf(fly * 22.0, 11.0 + fly * 5.0), maxf(0.0, fly - 0.4) * 52.0)
				if fly > 0.5:
					p.model.rotation = Vector3(-0.25, PI, sin(fly * 2.0) * 0.4)
				p.set_aura(true, p.aura_color, 0.75)
			cam.fov = 60.0
			cam.global_position = base + Vector3(3.4, 1.0, 9.0) if fly < 0.6 else p.global_position + Vector3(2.4, 0.9, 6.5 - minf(fly, 2.0))
			cam.look_at(p.global_position + Vector3(0, 0.9, 0))
			if u > 2.4:
				logo.visible = true
				logo.k = clampf((u - 2.4) * 2.5, 0.0, 1.0)
				logo.position = Vector2(size.x * 0.5 - 400, size.y * 0.5 - 120)
				if beat == 1:
					beat = 2
					main.fx.sound("boom")
			if k >= 1.0:
				stop()
				return
	main.world.advance(0.0)
	p.update_aura(delta)
	main.world.update(cam.global_position if i == 2 else p.global_position)
