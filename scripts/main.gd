extends Node3D

const Blast = preload("res://scripts/blast.gd")
const Beam = preload("res://scripts/beam.gd")
const Fx = preload("res://scripts/fx.gd")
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
var fx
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
var menu: VBoxContainer
var joy_base: Panel
var joy_knob: Panel


func _ready() -> void:
	_build_world()
	fx = Fx.new()
	add_child(fx)
	_build_ui()
	player = CharacterBody3D.new()
	player.set_script(load("res://scripts/player.gd"))
	player.position = Vector3(0, 1, 0)
	add_child(player)
	_spawn_enemy()


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.36, 0.72)
	sky_mat.sky_horizon_color = Color(0.98, 0.8, 0.62)
	sky_mat.ground_horizon_color = Color(0.9, 0.72, 0.55)
	sky_mat.ground_bottom_color = Color(0.4, 0.33, 0.28)
	sky_mat.sky_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.66, 0.66, 0.78)
	e.fog_enabled = true
	e.fog_light_color = Color(0.93, 0.78, 0.64)
	e.fog_density = 0.0045
	e.fog_sky_affect = 0.0
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 28.0
	add_child(sun)

	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	ground_mesh.mesh = plane
	var gmat := StandardMaterial3D.new()
	# textura de terra e capim gerada por ruído
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var tiled := noise.get_seamless_image(256, 256)
	for y in 256:
		for x in 256:
			var v := tiled.get_pixel(x, y).r
			var c := Color(0.62, 0.44, 0.28).lerp(Color(0.42, 0.5, 0.24), smoothstep(0.42, 0.6, v))
			img.set_pixel(x, y, c.darkened(fposmod(v * 9.0, 1.0) * 0.1 + randf() * 0.05))
	img.generate_mipmaps()
	gmat.albedo_texture = ImageTexture.create_from_image(img)
	gmat.uv1_scale = Vector3(22, 22, 1)
	gmat.roughness = 1.0
	ground_mesh.material_override = gmat
	add_child(ground_mesh)

	var ground := StaticBody3D.new()
	var gshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(600, 1, 600)
	gshape.shape = box
	gshape.position = Vector3(0, -0.5, 0)
	ground.add_child(gshape)
	add_child(ground)

	_build_rocks()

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
	add_child(camera)
	camera.current = true


# Montanhas em degraus ao longe e pedras soltas perto (só visual)
func _build_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var mats: Array = []
	for c in [Color(0.6, 0.36, 0.25), Color(0.68, 0.45, 0.3), Color(0.5, 0.31, 0.25)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		mats.append(m)
	for i in 30:
		var a := TAU * i / 30.0 + rng.randf_range(-0.08, 0.08)
		var far := rng.randf_range(75.0, 150.0)
		var w := rng.randf_range(7.0, 17.0)
		var y := 0.0
		for layer in rng.randi_range(2, 4):
			var cyl := CylinderMesh.new()
			cyl.radial_segments = 9
			cyl.rings = 0
			cyl.bottom_radius = w
			cyl.top_radius = w * rng.randf_range(0.8, 0.95)
			cyl.height = rng.randf_range(6.0, 13.0)
			var mi := MeshInstance3D.new()
			mi.mesh = cyl
			mi.material_override = mats[(i + layer) % 3]
			mi.position = Vector3(cos(a) * far, y + cyl.height * 0.5, sin(a) * far)
			mi.rotation.y = rng.randf() * TAU
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			y += cyl.height
			w *= rng.randf_range(0.6, 0.82)
	for i in 45:
		var sm := SphereMesh.new()
		sm.radial_segments = 6
		sm.rings = 3
		sm.radius = rng.randf_range(0.4, 2.2)
		sm.height = sm.radius * rng.randf_range(1.0, 1.7)
		var rock := MeshInstance3D.new()
		rock.mesh = sm
		rock.material_override = mats[i % 3]
		var a := rng.randf() * TAU
		var r := rng.randf_range(24.0, 70.0)
		rock.position = Vector3(cos(a) * r, sm.height * 0.2, sin(a) * r)
		rock.rotation.y = rng.randf() * TAU
		add_child(rock)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	var top := VBoxContainer.new()
	top.position = Vector2(20, 16)
	ui.add_child(top)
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
	ui.add_child(enemy_bar)
	clash_bar = _make_bar(Color(1.0, 0.55, 0.12))
	clash_bar.custom_minimum_size = Vector2(560, 30)
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.6, 0.15, 0.9)
	cb.set_corner_radius_all(6)
	clash_bar.add_theme_stylebox_override("background", cb)
	clash_bar.max_value = 1.0
	clash_bar.step = 0.001
	clash_bar.visible = false
	ui.add_child(clash_bar)

	msg_label = Label.new()
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.add_theme_font_size_override("font_size", 28)
	msg_label.add_theme_constant_override("outline_size", 8)
	msg_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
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
	buttons["beam"] = _round_button("Onda", Color(0.95, 0.5, 0.1), 110)
	buttons["lock"] = _round_button("Travar", Color(0.75, 0.15, 0.2), 90)
	for b in buttons.values():
		ui.add_child(b)

	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 16)
	ui.add_child(menu)
	var title := Label.new()
	title.text = "Escolha sua raça"
	title.add_theme_font_size_override("font_size", 32)
	menu.add_child(title)
	for race_name in ["Humano", "Áureo", "Cristalino"]:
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
	buttons["beam"].position = Vector2(s.x - 290, s.y - 410)
	buttons["lock"].position = Vector2(s.x - 110, 20)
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


func _on_race_chosen(race_name: String) -> void:
	chosen_race = race_name
	player.set_race(race_name)
	started = true
	menu.visible = false
	_msg("Amarelo: bloqueie. Vermelho: teleporte. Roxo: responda com Onda!", 5.0)


func _on_fly_pressed() -> void:
	if started and not player_dead and not clash:
		player.toggle_fly()


func _toggle_lock() -> void:
	locked = not locked
	_msg("Mira travada" if locked else "Câmera livre", 1.2)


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
			if clash:
				if key in ["atk", "beam"]:
					clash_k += 0.05
					fx.shake(0.12)
			elif key == "fly":
				_on_fly_pressed()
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
	var head: Vector3 = player.global_position + Vector3(0, 1.35, 0)
	var focus := head
	var want_dist := 5.0
	var on: bool = locked and started and is_instance_valid(enemy) and not enemy.dead
	if on:
		# por cima do ombro, com o inimigo sempre no quadro
		var away: Vector3 = player.global_position - enemy.global_position
		var gap := Vector2(away.x, away.z).length()
		if gap > 0.6:
			cam_yaw = lerp_angle(cam_yaw, atan2(away.x, away.z) + 0.32, 1.0 - exp(-6.0 * delta))
		cam_pitch = lerpf(cam_pitch, clampf(0.2 + away.y / maxf(gap, 3.0) * 0.6, -0.15, 1.0), 1.0 - exp(-4.0 * delta))
		focus = head.lerp(enemy.global_position + Vector3(0, 1.2, 0), 0.35 if gap < 12.0 else 0.15)
		want_dist = clampf(4.4 + gap * 0.25, 4.6, 7.5)
	if clash:
		want_dist = 11.0
		cam_yaw += 0.9 * (1.0 - exp(-6.0 * delta))
	cam_dist = lerpf(cam_dist, want_dist, 1.0 - exp(-5.0 * delta))
	cam_focus = cam_focus.lerp(focus, 1.0 - exp(-14.0 * delta))
	if cam_focus.distance_to(focus) > 9.0:
		cam_focus = focus
	var offset := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var pos := cam_focus + offset
	pos.y = maxf(pos.y, 0.35)
	camera.global_position = pos
	camera.look_at(cam_focus, Vector3.UP)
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
	enemy.position = Vector3(player.position.x + cos(angle) * 9.0, 0.1, player.position.z + sin(angle) * 9.0)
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
