extends Node3D

const Blast = preload("res://scripts/blast.gd")
const ROOM_POS := Vector3(15, 0, 0)
const ROOM_HALF := Vector2(4, 4)

var player
var enemy
var camera: Camera3D
var started := false
var joy_vec := Vector2.ZERO
var joy_touch := -1
var joy_origin := Vector2.ZERO
var look_touch := -1
var cam_yaw := 0.0
var cam_pitch := 0.3
var chosen_race := ""
var btn := {"atk": false, "blk": false, "pulo": false, "ki": false}
var buttons := {}
var held := {}
var gravity_level := 1.0
var in_room := false
var wins := 0
var msg_timer := 0.0
var player_dead := false

var hp_bar: ProgressBar
var ki_bar: ProgressBar
var sta_bar: ProgressBar
var enemy_bar: ProgressBar
var status_label: Label
var msg_label: Label
var menu: VBoxContainer
var joy_base: Panel
var joy_knob: Panel


func _ready() -> void:
	_build_world()
	_build_ui()
	player = CharacterBody3D.new()
	player.set_script(load("res://scripts/player.gd"))
	player.position = Vector3(0, 1, 0)
	add_child(player)
	_spawn_enemy()


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.7, 1.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.8)
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)

	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground_mesh.mesh = plane
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.35, 0.6, 0.3)
	ground_mesh.material_override = gmat
	add_child(ground_mesh)

	var ground := StaticBody3D.new()
	var gshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	gshape.shape = box
	gshape.position = Vector3(0, -0.5, 0)
	ground.add_child(gshape)
	add_child(ground)

	# Pilares em volta do mapa (só visual)
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var rock := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.5
		cyl.bottom_radius = 2.0
		cyl.height = 4.0
		rock.mesh = cyl
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.5, 0.45, 0.4)
		rock.material_override = rm
		rock.position = Vector3(cos(a) * 40.0, 2.0, sin(a) * 40.0)
		add_child(rock)

	# Sala de gravidade (visual, sem colisão)
	var room := MeshInstance3D.new()
	var rbox := BoxMesh.new()
	rbox.size = Vector3(8, 4, 8)
	room.mesh = rbox
	room.position = Vector3(ROOM_POS.x, 2, ROOM_POS.z)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1, 0.5, 0.1, 0.3)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	room.material_override = rmat
	add_child(room)

	camera = Camera3D.new()
	add_child(camera)
	camera.current = true


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	var top := VBoxContainer.new()
	top.position = Vector2(20, 16)
	ui.add_child(top)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 20)
	top.add_child(status_label)
	hp_bar = _make_bar(Color(0.9, 0.2, 0.2))
	top.add_child(hp_bar)
	ki_bar = _make_bar(Color(1, 0.85, 0.2))
	top.add_child(ki_bar)
	sta_bar = _make_bar(Color(0.3, 0.9, 0.4))
	top.add_child(sta_bar)

	enemy_bar = _make_bar(Color(0.7, 0.3, 0.9))
	enemy_bar.custom_minimum_size = Vector2(400, 18)
	ui.add_child(enemy_bar)

	msg_label = Label.new()
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.add_theme_font_size_override("font_size", 28)
	ui.add_child(msg_label)

	joy_base = Panel.new()
	joy_base.custom_minimum_size = Vector2(180, 180)
	joy_base.size = Vector2(180, 180)
	joy_base.add_theme_stylebox_override("panel", _circle(Color(1, 1, 1, 0.15), 90))
	ui.add_child(joy_base)
	joy_knob = Panel.new()
	joy_knob.custom_minimum_size = Vector2(70, 70)
	joy_knob.size = Vector2(70, 70)
	joy_knob.add_theme_stylebox_override("panel", _circle(Color(1, 1, 1, 0.5), 35))
	ui.add_child(joy_knob)

	buttons["atk"] = _round_button("Atacar", Color(0.95, 0.35, 0.15), 120)
	buttons["blk"] = _round_button("Bloquear", Color(0.2, 0.5, 0.95), 96)
	buttons["pulo"] = _round_button("Pular", Color(0.3, 0.8, 0.4), 96)
	buttons["ki"] = _round_button("Ki", Color(1, 0.8, 0.1), 96)
	buttons["fly"] = _round_button("Voar", Color(0.5, 0.3, 0.9), 96)
	buttons["tp"] = _round_button("Teleporte", Color(0.1, 0.65, 0.7), 110)
	buttons["blast"] = _round_button("Rajada", Color(0.2, 0.35, 0.8), 96)
	for b in buttons.values():
		ui.add_child(b)

	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 16)
	ui.add_child(menu)
	var title := Label.new()
	title.text = "Escolha sua raça"
	title.add_theme_font_size_override("font_size", 32)
	menu.add_child(title)
	for race_name in ["Terráqueo", "Saiyajin", "Namekuseijin"]:
		var rb := Button.new()
		rb.text = race_name
		rb.custom_minimum_size = Vector2(400, 70)
		var nm: String = race_name
		rb.pressed.connect(func(): _on_race_chosen(nm))
		menu.add_child(rb)

	_layout()
	get_viewport().size_changed.connect(_layout)


func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	msg_label.position = Vector2(0, 110)
	msg_label.size = Vector2(s.x, 40)
	enemy_bar.position = Vector2(s.x * 0.5 - 200, 16)
	menu.position = Vector2(s.x * 0.5 - 200, s.y * 0.5 - 170)
	joy_base.position = Vector2(40, s.y - 220)
	buttons["atk"].position = Vector2(s.x - 160, s.y - 160)
	buttons["pulo"].position = Vector2(s.x - 150, s.y - 290)
	buttons["blk"].position = Vector2(s.x - 290, s.y - 150)
	buttons["ki"].position = Vector2(s.x - 280, s.y - 280)
	buttons["fly"].position = Vector2(s.x - 410, s.y - 150)
	buttons["tp"].position = Vector2(s.x - 415, s.y - 285)
	buttons["blast"].position = Vector2(s.x - 150, s.y - 415)


func _circle(color: Color, radius: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius))
	return sb


func _make_bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(300, 20)
	b.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(6)
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(6)
	b.add_theme_stylebox_override("background", bg)
	return b


func _round_button(text: String, color: Color, px: float) -> Panel:
	var b := Panel.new()
	b.size = Vector2(px, px)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("panel", _circle(color, px * 0.5))
	var l := Label.new()
	l.text = text
	l.size = Vector2(px, px)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 18)
	b.add_child(l)
	return b


func _on_race_chosen(race_name: String) -> void:
	chosen_race = race_name
	player.set_race(race_name)
	started = true
	menu.visible = false
	_msg("Aviso amarelo: bloqueie. Vermelho: teleporte!", 5.0)


func _on_fly_pressed() -> void:
	if started and not player_dead:
		player.flying = not player.flying
		if player.flying:
			player.takeoff = 0.5


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_release(event.index)
		if event.pressed and started:
			_press(event.index, event.position)
	elif event is InputEventScreenDrag:
		if event.index == joy_touch:
			joy_vec = ((event.position - joy_origin) / 80.0).limit_length(1.0)
		elif event.index == look_touch:
			cam_yaw -= event.relative.x * 0.008
			cam_pitch = clampf(cam_pitch + event.relative.y * 0.005, 0.05, 1.2)


func _press(index: int, pos: Vector2) -> void:
	for key in buttons:
		var b: Panel = buttons[key]
		if pos.distance_to(b.position + b.size * 0.5) <= b.size.x * 0.55:
			held[index] = key
			b.modulate = Color(0.6, 0.6, 0.6)
			if key == "fly":
				_on_fly_pressed()
			else:
				if btn.has(key):
					btn[key] = true
				player.on_button(key)
			return
	if pos.x < get_viewport().get_visible_rect().size.x * 0.45:
		if joy_touch == -1:
			joy_touch = index
			joy_origin = pos
	elif look_touch == -1:
		look_touch = index


func _release(index: int) -> void:
	if index == joy_touch:
		joy_touch = -1
		joy_vec = Vector2.ZERO
	if index == look_touch:
		look_touch = -1
	if held.has(index):
		var key: String = held[index]
		held.erase(index)
		buttons[key].modulate = Color.WHITE
		if btn.has(key):
			btn[key] = false


func _notification(what: int) -> void:
	# Ao sair do jogo, solta tudo para não ficar toque preso
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for index in held.keys():
			_release(index)
		_release(joy_touch)
		_release(look_touch)


func _physics_process(_delta: float) -> void:
	if camera and player:
		var dist := 5.5
		var target: Vector3 = player.global_position + Vector3(0, 1.2, 0)
		var offset := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * dist
		camera.global_position = target + offset
		camera.look_at(target, Vector3.UP)


func _process(delta: float) -> void:
	joy_knob.position = joy_base.position + Vector2(55, 55) + joy_vec * 60.0

	if started and player and not player_dead:
		var d: Vector3 = player.global_position - ROOM_POS
		in_room = abs(d.x) < ROOM_HALF.x and abs(d.z) < ROOM_HALF.y
		if in_room:
			gravity_level = min(5.0, gravity_level + 0.3 * delta)
			player.ki -= 4.0 * gravity_level * delta
			if player.ki <= 0.0:
				player.hp -= 5.0 * delta
		elif gravity_level > 1.0:
			var bonus := (gravity_level - 1.0) * 0.1
			player.dmg_bonus += bonus
			_msg("Treino concluído! Dano +%d%%" % int(bonus * 100.0), 3.0)
			gravity_level = 1.0
		player.gravity_mult = gravity_level

	if msg_timer > 0.0:
		msg_timer -= delta
		if msg_timer <= 0.0:
			msg_label.text = ""

	if started and player:
		hp_bar.max_value = player.max_hp
		hp_bar.value = max(0.0, player.hp)
		ki_bar.max_value = player.max_ki
		ki_bar.value = player.ki
		sta_bar.max_value = player.max_stamina
		sta_bar.value = player.stamina
		status_label.text = "%s  |  Vitórias: %d" % [chosen_race, wins]
		if in_room:
			status_label.text += "  |  Gravidade x%.1f" % gravity_level

	enemy_bar.visible = is_instance_valid(enemy)
	if is_instance_valid(enemy):
		enemy_bar.max_value = enemy.max_hp
		enemy_bar.value = max(0.0, enemy.hp)


func _msg(text: String, seconds: float) -> void:
	msg_label.text = text
	msg_timer = seconds


func _spawn_enemy() -> void:
	enemy = CharacterBody3D.new()
	enemy.set_script(load("res://scripts/enemy.gd"))
	var angle := randf() * TAU
	enemy.position = Vector3(cos(angle) * 9.0, 0.1, sin(angle) * 9.0)
	enemy.max_hp = 180.0 * (1.0 + 0.3 * wins)
	enemy.hp = enemy.max_hp
	enemy.dmg = 8.0 + 2.0 * wins
	add_child(enemy)


func spawn_blast(origin: Vector3, dir: Vector3, damage: float, from_player: bool) -> void:
	var b := MeshInstance3D.new()
	b.set_script(Blast)
	b.dir = dir
	b.damage = damage
	b.from_player = from_player
	add_child(b)
	b.global_position = origin


func spawn_flash(pos: Vector3, color := Color(1, 1, 1)) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r, color.g, color.b, 0.7)
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos + Vector3(0, 1.1, 0)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(2.2, 2.2, 2.2), 0.18)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(mi.queue_free)


func on_enemy_defeated(dead_enemy: Node3D) -> void:
	wins += 1
	enemy = null
	_msg("Inimigo derrotado! Outro chegando...", 3.0)
	get_tree().create_timer(3.0).timeout.connect(func():
		dead_enemy.queue_free()
		_spawn_enemy())


func on_player_defeated() -> void:
	if player_dead:
		return
	player_dead = true
	_msg("Você caiu... reiniciando", 3.0)
	get_tree().create_timer(3.0).timeout.connect(_respawn_player)


func _respawn_player() -> void:
	player.position = Vector3(0, 0.1, 0)
	player.revive()
	player_dead = false
