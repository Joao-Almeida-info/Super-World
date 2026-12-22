extends Node3D

const Blast = preload("res://scripts/blast.gd")
const Beam = preload("res://scripts/beam.gd")
const Fx = preload("res://scripts/fx.gd")
const World = preload("res://scripts/world.gd")
const MapView = preload("res://scripts/map_view.gd")
const Creator = preload("res://scripts/creator.gd")
const Perf = preload("res://scripts/perf.gd")
const Look = preload("res://scripts/look.gd")
const TURBO_SPEED := 170.0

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
var btn := {"atk": false, "blk": false, "pulo": false, "ki": false}
var buttons := {}
var held := {}
var gravity_level := 1.0
var in_room := false
var wins := 0
var msg_timer := 0.0
var player_dead := false
var fx
var world
var gfx := 1
var minimap
var bigmap
var map_panel: Control
var map_info: Label
var map_open := false
var creator
var perf
var testing := false
var room: MeshInstance3D
var calm := 0.0
var ui: CanvasLayer
var hud: Control
var locked := true
var marker: MeshInstance3D
var cam_focus := Vector3.ZERO
var cam_dist := 5.0
# choque de ondas
var clash := false
var clash_k := 0.5
var clash_t := 0.0
var beam_p: Node3D
var beam_e: Node3D
var clash_bar: ProgressBar

var hp_bar: ProgressBar
var ki_bar: ProgressBar
var sta_bar: ProgressBar
var enemy_bar: ProgressBar
var status_label: Label
var msg_label: Label
var joy_base: Panel
var joy_knob: Panel


func _ready() -> void:
	if FileAccess.file_exists("user://graficos.txt"):
		gfx = clampi(FileAccess.get_file_as_string("user://graficos.txt").to_int(), 0, 2)
	world = World.new()
	add_child(world)
	world.set_quality(gfx)
	world.load_planet(0)
	fx = Fx.new()
	fx.world = world
	add_child(fx)
	_build_world()
	player = CharacterBody3D.new()
	player.set_script(load("res://scripts/player.gd"))
	add_child(player)
	_build_ui()
	_to_spawn()


func _build_world() -> void:
	room = MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 5.0
	dome.height = 7.0
	room.mesh = dome
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1, 0.55, 0.15, 0.28)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	room.material_override = rmat
	add_child(room)

	marker = MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.14
	dm.height = 0.36
	dm.radial_segments = 4
	dm.rings = 1
	marker.mesh = dm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1.0, 0.25, 0.15)
	mm.no_depth_test = true
	marker.material_override = mm
	marker.visible = false
	add_child(marker)

	camera = Camera3D.new()
	camera.fov = 65.0
	camera.near = 0.1
	camera.far = 7000.0
	add_child(camera)
	camera.current = true


# sala de gravidade: 40 m ao lado do ponto inicial de cada planeta
func room_abs() -> Vector2:
	return world.spawn + Vector2(40, 0)


func set_gfx(q: int) -> void:
	gfx = q
	world.set_quality(q)
	var f := FileAccess.open("user://graficos.txt", FileAccess.WRITE)
	if f:
		f.store_string(str(q))


func change_planet(i: int) -> void:
	for m in [minimap, bigmap]:
		m.finish()
	world.load_planet(i)
	bigmap.target = Vector2(INF, INF)
	_to_spawn()


func _to_spawn() -> void:
	travel(world.spawn)


# leva o jogador a qualquer ponto do planeta
func travel(p: Vector2) -> void:
	_remove_enemy()
	for b in get_tree().get_nodes_in_group("blast"):
		b.queue_free()
	for c in fx.craters:
		c.queue_free()
	fx.craters.clear()
	world.go_to(p)
	var x: float = p.x - world.ox
	var z: float = p.y - world.oz
	player.global_position = Vector3(x, world.ground(x, z), z)
	player.velocity = Vector3.ZERO
	player.flying = world.is_water(x, z)
	if player.flying:
		player.global_position.y = 6.0
	player.action = ""
	cam_focus = player.global_position + Vector3(0, 1.4, 0)
	calm = 0.0


# mantém a cena perto da origem: números pequenos = sem tremedeira
func _recenter() -> void:
	var p: Vector3 = player.global_position
	if maxf(absf(p.x), absf(p.z)) < 1500.0:
		return
	var d := Vector3(snappedf(p.x, 128.0), 0, snappedf(p.z, 128.0))
	world.shift(d.x, d.z)
	cam_focus -= d
	for c in get_children():
		if c is Node3D and c != world and c != fx:
			c.global_position -= d
			if c == beam_p or c == beam_e:
				c.origin -= d
	for c in fx.get_children():
		if c is Node3D:
			c.global_position -= d


# direção do direcional no chão, girada pela câmera
func move_dir() -> Vector3:
	return Basis(Vector3.UP, cam_yaw) * Vector3(joy_vec.x, 0, joy_vec.y)


func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	ui.add_child(hud)
	minimap = MapView.new()
	minimap.world = world
	minimap.main = self
	minimap.position = Vector2(16, 14)
	minimap.size = Vector2(170, 170)
	hud.add_child(minimap)

	var top := VBoxContainer.new()
	top.position = Vector2(200, 12)
	hud.add_child(top)
	status_label = Label.new()
	status_label.add_theme_font_size_override("font_size", 20)
	status_label.add_theme_constant_override("outline_size", 8)
	status_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	top.add_child(status_label)
	hp_bar = _make_bar(Color(0.9, 0.2, 0.2))
	top.add_child(hp_bar)
	ki_bar = _make_bar(Color(1, 0.85, 0.2))
	top.add_child(ki_bar)
	sta_bar = _make_bar(Color(0.3, 0.9, 0.4))
	top.add_child(sta_bar)

	enemy_bar = _make_bar(Color(0.7, 0.3, 0.9))
	enemy_bar.custom_minimum_size = Vector2(400, 18)
	hud.add_child(enemy_bar)
	clash_bar = _make_bar(Color(1.0, 0.55, 0.12))
	clash_bar.custom_minimum_size = Vector2(560, 30)
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.6, 0.15, 0.9)
	cb.set_corner_radius_all(6)
	clash_bar.add_theme_stylebox_override("background", cb)
	clash_bar.max_value = 1.0
	clash_bar.step = 0.001
	clash_bar.visible = false
	hud.add_child(clash_bar)

	msg_label = Label.new()
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.add_theme_font_size_override("font_size", 28)
	msg_label.add_theme_constant_override("outline_size", 8)
	msg_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	hud.add_child(msg_label)

	joy_base = Panel.new()
	joy_base.custom_minimum_size = Vector2(180, 180)
	joy_base.size = Vector2(180, 180)
	joy_base.add_theme_stylebox_override("panel", _circle(Color(1, 1, 1, 0.15), 90))
	hud.add_child(joy_base)
	joy_knob = Panel.new()
	joy_knob.custom_minimum_size = Vector2(70, 70)
	joy_knob.size = Vector2(70, 70)
	joy_knob.add_theme_stylebox_override("panel", _circle(Color(1, 1, 1, 0.5), 35))
	hud.add_child(joy_knob)

	buttons["atk"] = _round_button("Atacar", Color(0.95, 0.35, 0.15), 120)
	buttons["blk"] = _round_button("Bloquear", Color(0.2, 0.5, 0.95), 96)
	buttons["pulo"] = _round_button("Pular", Color(0.3, 0.8, 0.4), 96)
	buttons["ki"] = _round_button("Ki", Color(1, 0.8, 0.1), 96)
	buttons["fly"] = _round_button("Voar", Color(0.5, 0.3, 0.9), 96)
	buttons["tp"] = _round_button("Teleporte", Color(0.1, 0.65, 0.7), 110)
	buttons["blast"] = _round_button("Rajada", Color(0.2, 0.35, 0.8), 96)
	buttons["beam"] = _round_button("Onda", Color(0.95, 0.5, 0.1), 110)
	buttons["lock"] = _round_button("Travar", Color(0.75, 0.15, 0.2), 90)
	buttons["dodge"] = _round_button("Esquiva", Color(0.15, 0.7, 0.55), 110)
	buttons["menu"] = _round_button("Menu", Color(0.25, 0.28, 0.42), 74)
	for b in buttons.values():
		hud.add_child(b)

	_build_map()
	perf = Perf.new()
	perf.main = self
	creator = Creator.new()
	creator.main = self
	ui.add_child(creator)
	ui.add_child(perf)
	creator.play_pressed.connect(func(): _begin(false))
	creator.test_pressed.connect(func(): _begin(true))

	_layout()
	get_viewport().size_changed.connect(_layout)


func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	msg_label.position = Vector2(0, 110)
	msg_label.size = Vector2(s.x, 40)
	enemy_bar.position = Vector2(s.x * 0.5 - 200, 16)
	joy_base.position = Vector2(40, s.y - 220)
	buttons["atk"].position = Vector2(s.x - 160, s.y - 160)
	buttons["dodge"].position = Vector2(s.x - 285, s.y - 135)
	buttons["blk"].position = Vector2(s.x - 395, s.y - 125)
	buttons["pulo"].position = Vector2(s.x - 125, s.y - 270)
	buttons["ki"].position = Vector2(s.x - 240, s.y - 250)
	buttons["tp"].position = Vector2(s.x - 365, s.y - 250)
	buttons["fly"].position = Vector2(s.x - 125, s.y - 378)
	buttons["beam"].position = Vector2(s.x - 250, s.y - 370)
	buttons["blast"].position = Vector2(s.x - 360, s.y - 358)
	buttons["lock"].position = Vector2(s.x - 104, 16)
	buttons["menu"].position = Vector2(s.x - 190, 22)
	clash_bar.position = Vector2(s.x * 0.5 - 280, 170)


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


func _build_map() -> void:
	map_panel = Control.new()
	map_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.visible = false
	ui.add_child(map_panel)
	bigmap = MapView.new()
	bigmap.mini = false
	bigmap.world = world
	bigmap.main = self
	bigmap.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.add_child(bigmap)
	map_info = Label.new()
	map_info.position = Vector2(20, 14)
	map_info.add_theme_font_size_override("font_size", 22)
	map_info.add_theme_constant_override("outline_size", 9)
	map_info.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	map_panel.add_child(map_info)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.offset_right = -16
	col.add_theme_constant_override("separation", 7)
	map_panel.add_child(col)
	for b in [["Fechar", func(): _open_map(false)], ["Aproximar", func(): bigmap.zoom(0.35)], ["Afastar", func(): bigmap.zoom(2.86)], ["Planeta todo", _map_all], ["Onde estou", _map_here], ["IR ATÉ O DESTINO", _map_go]]:
		col.add_child(creator_button(b[0], b[1]))
	for i in 5:
		col.add_child(creator_button("Planeta " + World.Planets.LIST[i]["name"], func():
			change_planet(i)
			_map_all()))


func creator_button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(210, 53)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", _circle(Color(0.12, 0.15, 0.3, 0.92), 10))
	b.add_theme_stylebox_override("hover", _circle(Color(0.12, 0.15, 0.3, 0.92), 10))
	b.add_theme_stylebox_override("pressed", _circle(Color(0.95, 0.55, 0.15), 10))
	b.pressed.connect(f)
	return b


func _open_map(on: bool) -> void:
	if clash or testing:
		return
	map_open = on
	map_panel.visible = on
	hud.visible = not on
	for index in held.keys():
		_release(index)
	_release(joy_touch)
	_release(look_touch)
	fx.loop_sound("charge", false)
	fx.loop_sound("wind", false)
	if on:
		_map_here()


func _map_all() -> void:
	bigmap.center = Vector2.ZERO
	bigmap.span = world.HALF * 2.0 * get_viewport().get_visible_rect().size.aspect()


func _map_here() -> void:
	bigmap.center = world.to_abs(player.global_position)
	bigmap.span = 24000.0


func _map_go() -> void:
	if bigmap.target.x == INF:
		return
	travel(bigmap.target)
	bigmap.target = Vector2(INF, INF)
	_open_map(false)
	fx.sound("teleport")
	fx.flash(player.global_position + Vector3(0, 1, 0), player.aura_color, 3.0)


func _begin(test: bool) -> void:
	started = true
	testing = test
	creator.visible = false
	hud.visible = not test
	cam_yaw = 0.0
	calm = 0.0
	_to_spawn()
	if test:
		locked = false
		player.flying = true
		player.global_position.y += 90.0
		perf.start()
	else:
		_msg("Amarelo: bloqueie. Vermelho: esquive. Roxo: responda com Onda!", 6.0)


func test_done() -> void:
	testing = false
	joy_vec = Vector2.ZERO
	_to_menu()


func _to_menu() -> void:
	started = false
	locked = true
	joy_vec = Vector2.ZERO
	player.revive()
	player_dead = false
	clash = false
	clash_bar.visible = false
	for b in [beam_p, beam_e]:
		if is_instance_valid(b):
			b.queue_free()
	for n in ["charge", "wind", "beam"]:
		fx.loop_sound(n, false)
	player.set_aura(false)
	hud.visible = false
	creator.visible = true
	creator._refresh(false)
	_to_spawn()


func _on_fly_pressed() -> void:
	if started and not player_dead and not clash:
		player.toggle_fly()


func _toggle_lock() -> void:
	locked = not locked
	_msg("Mira travada" if locked else "Câmera livre", 1.2)


func _input(event: InputEvent) -> void:
	if map_open:
		return
	if event is InputEventScreenTouch:
		_release(event.index)
		if event.pressed and started and not map_open and not testing:
			_press(event.index, event.position)
	elif event is InputEventScreenDrag:
		if event.index == joy_touch:
			joy_vec = ((event.position - joy_origin) / 80.0).limit_length(1.0)
		elif event.index == look_touch:
			cam_yaw -= event.relative.x * 0.008
			cam_pitch = clampf(cam_pitch + event.relative.y * 0.005, -1.25 if player.flying else -0.3, 1.3)


func _press(index: int, pos: Vector2) -> void:
	if Rect2(minimap.position, minimap.size).has_point(pos):
		_open_map(true)
		return
	for key in buttons:
		var b: Panel = buttons[key]
		if pos.distance_to(b.position + b.size * 0.5) <= b.size.x * 0.55:
			held[index] = key
			b.modulate = Color(0.6, 0.6, 0.6)
			if clash:
				if key in ["atk", "beam"]:
					clash_k += 0.05
					fx.shake(0.12)
			elif key == "fly":
				_on_fly_pressed()
			elif key == "menu":
				_release(index)
				_to_menu()
			elif key == "lock":
				_toggle_lock()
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


func _physics_process(delta: float) -> void:
	_update_clash(delta)
	if camera == null or player == null:
		return
	_recenter()
	var rp: Vector2 = room_abs() - Vector2(world.ox, world.oz)
	room.visible = rp.length() < 4000.0
	room.global_position = Vector3(rp.x, world.spawn_h, rp.y)
	if not started:
		# menu: câmera de frente para o boneco
		player.rotation.y = PI + creator.spin
		player.anim.play("p/idle") if player.anim.assigned_animation != "p/idle" else null
		var side := get_viewport().get_visible_rect().size.aspect() * 0.32
		camera.global_position = player.global_position + Vector3(0.0 + side, 1.15, 3.0)
		camera.look_at(player.global_position + Vector3(side, 0.98, 0))
		camera.fov = 45.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		marker.visible = false
		world.update(player.global_position)
		return
	if testing:
		# voo automático em curva por cima do relevo
		joy_vec = Vector2(0, -1)
		cam_yaw += delta * 0.05
		cam_pitch = clampf((player.altitude() - 90.0) * 0.006, -0.5, 0.5)
	_spawn_logic(delta)
	var head: Vector3 = player.global_position + Vector3(0, 1.35, 0)
	var focus := head
	var want_dist: float = 5.0 + player.turbo * 1.2
	var on: bool = locked and started and is_instance_valid(enemy) and not enemy.dead
	if on:
		# por cima do ombro, com o inimigo sempre no quadro
		var away: Vector3 = player.global_position - enemy.global_position
		var gap := Vector2(away.x, away.z).length()
		if gap > 0.6:
			cam_yaw = lerp_angle(cam_yaw, atan2(away.x, away.z) + 0.32, 1.0 - exp(-6.0 * delta))
		cam_pitch = lerpf(cam_pitch, clampf(0.2 + away.y / maxf(gap, 3.0) * 0.6, -0.6, 1.0), 1.0 - exp(-4.0 * delta))
		focus = head.lerp(enemy.global_position + Vector3(0, 1.2, 0), 0.35 if gap < 12.0 else 0.15)
		want_dist = clampf(4.4 + gap * 0.25, 4.6, 7.5)
	if clash:
		want_dist = 11.0
		cam_yaw += 0.9 * (1.0 - exp(-6.0 * delta))
	cam_dist = lerpf(cam_dist, want_dist, 1.0 - exp(-5.0 * delta))
	cam_focus = cam_focus.lerp(focus, 1.0 - exp(-(14.0 + player.velocity.length() * 0.6) * delta))
	if cam_focus.distance_to(focus) > 9.0:
		cam_focus = focus
	var offset := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var pos := cam_focus + offset
	pos.y = maxf(pos.y, world.ground(pos.x, pos.z) + 0.35)
	camera.global_position = pos
	camera.look_at(cam_focus, Vector3.UP)
	camera.fov = lerpf(camera.fov, 65.0 + 13.0 * player.turbo, 1.0 - exp(-4.0 * delta))
	world.update(player.global_position)
	var sh: float = fx.shake_amount
	camera.h_offset = randf_range(-sh, sh) * 0.5
	camera.v_offset = randf_range(-sh, sh) * 0.5
	marker.visible = on
	if on:
		marker.global_position = enemy.global_position + Vector3(0, 2.35 + sin(Time.get_ticks_msec() * 0.006) * 0.06, 0)


func spawn_beam(from: Node3D, from_player: bool, damage: float) -> Node3D:
	var b := Node3D.new()
	b.set_script(Beam)
	b.from_player = from_player
	b.damage = damage
	b.color = player.aura_color if from_player else Color(0.65, 0.15, 1.0)
	b.origin = from.global_position + Vector3(0, 1.3, 0) - from.global_transform.basis.z * 0.9
	var target = enemy if from_player else player
	b.dir = -from.global_transform.basis.z
	if is_instance_valid(target) and not target.dead:
		b.dir = (target.global_position + Vector3(0, 1.1, 0) - b.origin).normalized()
	add_child(b)
	if from_player:
		beam_p = b
		# o inimigo já estava carregando a dele: solta na hora e as duas se chocam
		if is_instance_valid(enemy) and enemy.move == "onda" and enemy.state == "windup":
			enemy.t = enemy.windup
	else:
		beam_e = b
	fx.sound("blast", 0.6)
	fx.shake(0.25)
	fx.ring(b.origin, b.color, 2.5)
	return b


func beam_hit(b: Node3D, target) -> void:
	fx.explosion(target.global_position + Vector3(0, 1.0, 0), b.color, 1.3)
	if b.from_player:
		target.take_damage(b.damage, true)
	else:
		target.take_hit(b.damage, b.origin, true)


func _update_clash(delta: float) -> void:
	var p_on: bool = is_instance_valid(beam_p) and not beam_p.is_queued_for_deletion()
	var e_on: bool = is_instance_valid(beam_e) and not beam_e.is_queued_for_deletion()
	fx.loop_sound("beam", p_on or e_on)
	if not (p_on and e_on):
		if clash:
			_end_clash()
		return
	var gap: Vector3 = beam_e.origin - beam_p.origin
	if not clash:
		if beam_p.hit_done or beam_e.hit_done or beam_p.length + beam_e.length < gap.length():
			return
		clash = true
		clash_k = 0.5
		clash_t = 0.0
		beam_p.clashing = true
		beam_e.clashing = true
		clash_bar.visible = true
		_msg("CHOQUE! Toque Atacar sem parar!", 9.0)
		fx.sound("boom")
		fx.shake(0.5)
	clash_t += delta
	clash_k -= (0.15 + 0.02 * wins + 0.02 * clash_t) * delta
	beam_p.dir = gap.normalized()
	beam_e.dir = -gap.normalized()
	beam_p.length = gap.length() * clampf(clash_k, 0.03, 0.97)
	beam_e.length = gap.length() * (1.0 - clampf(clash_k, 0.03, 0.97))
	clash_bar.value = clash_k
	fx.shake(0.1)
	if randf() < delta * 14.0:
		fx.impact(beam_p.origin + beam_p.dir * beam_p.length, true)
	if clash_k >= 1.0 or clash_k <= 0.0:
		var won := clash_k >= 1.0
		var strong: Node3D = beam_p if won else beam_e
		var weak: Node3D = beam_e if won else beam_p
		weak.queue_free()
		_end_clash()
		strong.damage *= 1.4
		strong.hit_done = true
		strong.life = 0.4
		if not won:
			player.invul = 0.0
		_msg("Você venceu o choque!" if won else "Você perdeu o choque!", 2.0)
		beam_hit(strong, enemy if won else player)


func _end_clash() -> void:
	clash = false
	clash_bar.visible = false
	msg_timer = minf(msg_timer, 0.1)
	for b in [beam_p, beam_e]:
		if is_instance_valid(b):
			b.clashing = false


func _process(delta: float) -> void:
	joy_knob.position = joy_base.position + Vector2(55, 55) + joy_vec * 60.0

	if started and not testing and player and not player_dead:
		in_room = player.global_position.distance_to(room.global_position) < 4.8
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
		status_label.text = "%s  |  Vitórias: %d" % [player.race, wins]
		if in_room:
			status_label.text += "  |  Gravidade x%.1f" % gravity_level
		if player.flying:
			status_label.text += "\n%d km/h  |  %d m de altura" % [int(player.velocity.length() * 3.6), int(player.altitude())]
	if map_open:
		var side: float = world.HALF * 2.0 / 1000.0
		map_info.text = "%s  -  %d x %d km\nToque para marcar o destino. Arraste para mover." % [world.data["name"], int(side), int(side)]
		if bigmap.target.x != INF:
			map_info.text += "\nDestino a %d km" % int(bigmap.target.distance_to(world.to_abs(player.global_position)) / 1000.0)

	enemy_bar.visible = is_instance_valid(enemy)
	if is_instance_valid(enemy):
		enemy_bar.max_value = enemy.max_hp
		enemy_bar.value = max(0.0, enemy.hp)


func _msg(text: String, seconds: float) -> void:
	msg_label.text = text
	msg_timer = seconds


func _remove_enemy() -> void:
	if is_instance_valid(enemy):
		enemy.queue_free()
	enemy = null


# inimigos só aparecem quando você para um pouco; explorando em velocidade, ninguém atrapalha
func _spawn_logic(delta: float) -> void:
	if testing or player_dead or map_open:
		return
	if is_instance_valid(enemy):
		if not enemy.dead and enemy.global_position.distance_to(player.global_position) > 130.0:
			_remove_enemy()
			calm = 0.0
		return
	calm = calm + delta if player.velocity.length() < 16.0 and player.altitude() < 25.0 and not in_room else 0.0
	if calm > 5.0:
		calm = 0.0
		_spawn_enemy()


func _spawn_enemy() -> void:
	enemy = CharacterBody3D.new()
	enemy.set_script(load("res://scripts/enemy.gd"))
	enemy.max_hp = 180.0 * (1.0 + 0.2 * wins)
	enemy.hp = enemy.max_hp
	enemy.dmg = 8.0 + 1.5 * wins
	add_child(enemy)
	var a := randf() * TAU
	var x: float = player.global_position.x + cos(a) * 13.0
	var z: float = player.global_position.z + sin(a) * 13.0
	enemy.global_position = Vector3(x, maxf(world.ground(x, z), player.global_position.y if player.flying else -9.0), z)
	fx.flash(enemy.global_position + Vector3(0, 1, 0), Color(0.7, 0.3, 1.0), 3.0)
	fx.sound("teleport", 0.7)


func spawn_blast(origin: Vector3, dir: Vector3, damage: float, from_player: bool) -> void:
	var b := MeshInstance3D.new()
	b.set_script(Blast)
	b.dir = dir
	b.damage = damage
	b.from_player = from_player
	add_child(b)
	b.global_position = origin


func on_enemy_defeated(dead_enemy: Node3D) -> void:
	wins += 1
	enemy = null
	_msg("Inimigo derrotado!", 2.5)
	get_tree().create_timer(3.0).timeout.connect(func():
		if is_instance_valid(dead_enemy):
			dead_enemy.queue_free())


func on_player_defeated() -> void:
	if player_dead:
		return
	player_dead = true
	_msg("Você caiu... reiniciando", 3.0)
	get_tree().create_timer(3.0).timeout.connect(_respawn_player)


func _respawn_player() -> void:
	if not started:
		return
	player.global_position.y = world.ground(player.global_position.x, player.global_position.z)
	player.revive()
	player_dead = false
