extends Node3D

# Fatia vertical: criação de raça, mundo 3D, sala de gravidade, inimigo, HUD touch.

const ROOM_POS := Vector3(15, 0, 0)
const ROOM_HALF := Vector2(4, 4)

var player
var enemy
var camera: Camera3D
var started := false
var joy_vec := Vector2.ZERO
var joy_touch := -1
var joy_origin := Vector2.ZERO
var btn := {"atk": false, "blk": false, "pulo": false, "ki": false}
var gravity_level := 1.0
var in_room := false
var wins := 0
var msg_timer := 0.0
var player_dead := false

var status_label: Label
var msg_label: Label
var menu: VBoxContainer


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

	status_label = Label.new()
	status_label.position = Vector2(16, 12)
	status_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(status_label)

	msg_label = Label.new()
	msg_label.position = Vector2(400, 120)
	msg_label.add_theme_font_size_override("font_size", 28)
	ui.add_child(msg_label)

	menu = VBoxContainer.new()
	menu.position = Vector2(440, 200)
	menu.add_theme_constant_override("separation", 16)
	ui.add_child(menu)
	var title := Label.new()
	title.text = "Escolha sua raça"
	title.add_theme_font_size_override("font_size", 32)
	menu.add_child(title)
	for race_name in ["Terráqueo", "Saiyajin", "Namekuseijin"]:
		var b := Button.new()
		b.text = race_name
		b.custom_minimum_size = Vector2(400, 70)
		b.pressed.connect(_on_race_chosen.bind(race_name))
		menu.add_child(b)

	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.offset_right = -16
	bar.offset_bottom = -16
	ui.add_child(bar)
	bar.add_child(_make_hold_button("Atacar", "atk"))
	bar.add_child(_make_hold_button("Bloquear", "blk"))
	bar.add_child(_make_hold_button("Pular", "pulo"))
	bar.add_child(_make_hold_button("Ki", "ki"))
	var fly := Button.new()
	fly.text = "Voar"
	fly.custom_minimum_size = Vector2(110, 110)
	fly.pressed.connect(_on_fly_pressed)
	bar.add_child(fly)


func _make_hold_button(text: String, key: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 110)
	b.button_down.connect(func(): btn[key] = true)
	b.button_up.connect(func(): btn[key] = false)
	return b


func _on_race_chosen(race_name: String) -> void:
	player.set_race(race_name)
	started = true
	menu.visible = false
	_msg("Você escolheu: " + race_name, 3.0)


func _on_fly_pressed() -> void:
	if started and not player_dead:
		player.flying = not player.flying


func _input(event: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and joy_touch == -1 and event.position.x < half:
			joy_touch = event.index
			joy_origin = event.position
		elif not event.pressed and event.index == joy_touch:
			joy_touch = -1
			joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == joy_touch:
		joy_vec = ((event.position - joy_origin) / 80.0).limit_length(1.0)


func _process(delta: float) -> void:
	if camera and player:
		camera.global_position = player.global_position + Vector3(0, 3, 6)
		camera.look_at(player.global_position + Vector3(0, 1, 0))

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
		status_label.text = "Raça: %s\nVida: %d/%d\nKi: %d/%d\nStamina: %d\nVitórias: %d" % [
			player.race, int(player.hp), int(player.max_hp),
			int(player.ki), int(player.max_ki), int(player.stamina), wins]
		if in_room:
			status_label.text += "\nGravidade: x%.1f" % gravity_level
		if is_instance_valid(enemy):
			status_label.text += "\nInimigo: %d" % int(enemy.hp)


func _msg(text: String, seconds: float) -> void:
	msg_label.text = text
	msg_timer = seconds


func _spawn_enemy() -> void:
	enemy = CharacterBody3D.new()
	enemy.set_script(load("res://scripts/enemy.gd"))
	enemy.position = Vector3(-8, 1, 0)
	enemy.max_hp = 150.0 * (1.0 + 0.3 * wins)
	enemy.hp = enemy.max_hp
	enemy.dmg = 8.0 + 2.0 * wins
	add_child(enemy)


func on_enemy_defeated() -> void:
	wins += 1
	enemy = null
	_msg("Inimigo derrotado! Outro chegando...", 3.0)
	get_tree().create_timer(3.0).timeout.connect(_spawn_enemy)


func on_player_defeated() -> void:
	if player_dead:
		return
	player_dead = true
	_msg("Você caiu... reiniciando", 2.5)
	get_tree().create_timer(2.5).timeout.connect(_respawn_player)


func _respawn_player() -> void:
	player.position = Vector3(0, 1, 0)
	player.velocity = Vector3.ZERO
	player.hp = player.max_hp
	player.ki = player.max_ki
	player.stamina = player.max_stamina
	player.flying = false
	player.dead = false
	player_dead = false
