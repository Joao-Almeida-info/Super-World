extends Node3D
# O mundo respirando: o caramelo, galinhas, passarinhos, chuva, neve, areia, grilos e galo.
const Bicho = preload("res://scripts/bicho.gd")
const Fighter = preload("res://scripts/fighter.gd")
var main
var dog: Node3D
var hens: Array = []       # [bicho, casa, alvo, espera]
var coop := ""
var birds: Array = []      # [nó, centro, raio, altura, giro, susto]
var bird_mesh: ArrayMesh
var fall: MultiMeshInstance3D
var fall_m := ShaderMaterial.new()
var weather := 0.0
var want := 0.0
var turn_t := 90.0
var kind := -1
var song_t := 6.0
var bolt_t := 9.0
var bark_t := 2.0
var act_t := 60.0
var dog_v := Vector3.ZERO
var crowed := false
var gone := false


func _ready() -> void:
	dog = Bicho.new()
	add_child(dog)
	dog.build("cao")
	dog.visible = false
	fall = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	mm.mesh = q
	mm.instance_count = 760
	for i in 760:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	fall.multimesh = mm
	fall_m.shader = load("res://shaders/tempo.gdshader")
	fall.material_override = fall_m
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	fall.visible = false
	add_child(fall)


func friend() -> bool:
	return main.progress.n.has("cao")


# posição de mundo quando a origem muda
func shift(by: Vector3) -> void:
	for b in birds:
		b[1] += by


var ceu_d := 0.0
func tick(delta: float) -> void:
	var on: bool = main.started and not main.testing and main.corte.kind == "" and main.mode == "jogo" and main.epilogo.kind == ""
	visible = on
	if not on:
		main.world.gray = 0.0
		_ambient(delta, false)
		return
	_dog(delta)
	_hens(delta)
	_birds(delta)
	ceu_d += delta
	if ceu_d > 0.05 or fall.visible:
		_sky(ceu_d)
		_ambient(ceu_d, true)
		ceu_d = 0.0


# ---------- caramelo ----------
func _dog(delta: float) -> void:
	var p = main.player
	var w = main.world
	var space: bool = main.espaco.on
	if main.in_room:
		dog.visible = false
		return
	if not friend():
		# mora na vila do começo, perto da banca
		if main.world.planet != 0 or space or w.to_abs(p.global_position).distance_to(w.spawn) > 160.0:
			dog.visible = false
			return
		if not dog.visible:
			dog.visible = true
			dog.global_position = Vector3(w.spawn.x + 3.0 - w.ox, 0, w.spawn.y + 10.5 - w.oz)
		dog.global_position.y = w.ground(dog.global_position.x, dog.global_position.z)
		var d: Vector3 = p.global_position - dog.global_position
		dog.pose = "senta"
		dog.wag = 1.0 if d.length() < 6.0 else 0.3
		if d.length() < 9.0:
			_face(d, delta)
		dog.pace = 0.0
		dog.animate(delta)
		return
	if not dog.visible:
		dog.visible = true
		dog.global_position = p.global_position + p.global_transform.basis.z * 3.0
	var back: Vector3 = p.global_transform.basis.z
	var side: Vector3 = p.global_transform.basis.x
	var foe = main.enemy if is_instance_valid(main.enemy) and not main.enemy.dead else null
	dog.helmet.visible = space
	if p.flying or space:
		# ele também voa. Ninguém ensinou
		var goal: Vector3 = p.global_position + side * 1.3 + back * 1.1 + Vector3(0, 0.55 + sin(dog.t * 2.3) * 0.12, 0)
		var far := dog.global_position.distance_to(goal)
		if far > 40.0:
			dog.global_position = goal + back * 6.0
		dog.global_position = dog.global_position.lerp(goal, 1.0 - exp(-(5.0 + p.velocity.length() * 0.35) * delta)) + p.velocity * delta * 0.55
		_face(-back, delta, 10.0)
		dog.pose = "nada"
		dog.pace = 0.0
		dog.wag = 1.0
		dog.animate(delta)
		return
	var goal: Vector3 = p.global_position + side * 1.5 + back * 1.0
	if foe:
		# briga: fica atrás de você, latindo
		var away: Vector3 = p.global_position - foe.global_position
		away.y = 0.0
		goal = p.global_position + away.normalized() * 6.5
		bark_t -= delta
		if bark_t <= 0.0:
			bark_t = randf_range(1.6, 4.0)
			bark()
	var to: Vector3 = goal - dog.global_position
	to.y = 0.0
	var gap := to.length()
	if gap > 45.0 or absf(dog.global_position.y - p.global_position.y) > 30.0:
		dog.global_position = p.global_position + back * 9.0
	var speed := 0.0
	if gap > (0.5 if dog.pace > 0.05 else 1.7):
		speed = clampf(gap * 2.4, 1.6, 15.0)
	dog_v = dog_v.lerp(to.normalized() * speed, 1.0 - exp(-7.0 * delta))
	dog.global_position += dog_v * delta
	var v := dog_v.length()
	dog.pace = clampf(v / 9.0, 0.0, 1.0) if v > 0.25 else 0.0
	var gy: float = w.ground(dog.global_position.x, dog.global_position.z)
	dog.global_position.y = gy if absf(gy - dog.global_position.y) < 2.0 else move_toward(dog.global_position.y, gy, 24.0 * delta)
	act_t -= delta
	if dog.pace > 0.0:
		_face(dog_v, delta, 10.0)
		dog.pose = ""
		if act_t < 0.0:
			act_t = randf_range(50.0, 120.0)
	else:
		_face(p.global_position - dog.global_position if foe == null else foe.global_position - dog.global_position, delta, 5.0)
		dog.pose = "senta" if foe == null and v < 0.1 else ""
		if act_t < 0.0 and foe == null and not main.talking:
			# parou um tempo: cava alguma coisa
			dog.pose = "cava"
			if Engine.get_process_frames() % 8 == 0:
				main.fx.dust(dog.global_position + dog.global_transform.basis.z * 0.3, 1, 0.4)
			if act_t < -2.6:
				act_t = randf_range(80.0, 200.0)
				_dug()
	dog.wag = 1.0 if gap < 4.0 and foe == null else 0.3
	dog.animate(delta)


func _dug() -> void:
	var r := randf()
	main.fx.debris(dog.global_position, 4, 3.0, 0.4)
	if r < 0.35:
		main._msg("O caramelo desenterrou um osso. Enterrou de novo.", 3.0)
	elif r < 0.7:
		main._msg("O caramelo achou uma moeda antiga: +%d" % (30 + 10 * main.progress.level / 4), 3.0)
		main.fx.sound("moeda")
		main._gain(30 + 10 * main.progress.level / 4)
	else:
		main._msg("O caramelo achou uma chinela. Só o pé esquerdo.", 3.0)
	bark()


func bark() -> void:
	dog.hop = 0.3
	if dog.global_position.distance_to(main.player.global_position) < 30.0:
		main.fx.sound("latido" if randf() < 0.6 else "latido2", 1.05, -9.0)


func pet() -> void:
	var first := not friend()
	main.player.face(dog.global_position - main.player.global_position)
	main.player.gesture("p/carinho")
	dog.wag = 1.0
	main.fx.sound("ganido", 1.0, -10.0)
	if first:
		main.progress.n["cao"] = 1
		main._msg("O caramelo vai com você.\nEle que decidiu.", 4.0)
		main.fx.sound("quest", 1.2, -4.0)
		main.progress.save()


func _face(d: Vector3, delta: float, rate := 6.0) -> void:
	d.y = 0.0
	if d.length() > 0.05:
		dog.rotation.y = lerp_angle(dog.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-rate * delta))


# ---------- galinhas da vila ----------
var falta_hen := 9
func _hens(delta: float) -> void:
	var v: Dictionary = main.safe_now
	var id: String = str(v["id"]) if v.get("kind", "") == "vila" else ("inicio" if main.world.planet == 0 and not main.espaco.on and main.world.to_abs(main.player.global_position).distance_to(main.world.spawn) < 90.0 else "")
	if id != coop:
		coop = id
		for h in hens:
			h[0].queue_free()
		hens.clear()
		falta_hen = 0 if id != "" and main.world.planet in [0, 1, 3] else 9
	# uma por vez: as quatro no mesmo quadro davam um tranco na chegada
	if falta_hen < (4 if main.gfx > 0 else 2) and Engine.get_process_frames() % 6 == 0:
		var c: Vector2 = v["pos"] if v.get("kind", "") == "vila" else main.world.spawn
		var i := falta_hen
		falta_hen += 1
		var b = Bicho.new()
		add_child(b)
		b.build("galinha", [Color(0.96, 0.94, 0.90), Color(0.66, 0.36, 0.20), Color(0.22, 0.20, 0.24), Color(0.90, 0.72, 0.42)][i])
		var h := c + Vector2(cos(i * 1.4 + 0.6), sin(i * 1.4 + 0.6)) * (6.0 + i * 1.3)
		b.global_position = Vector3(h.x - main.world.ox, 0, h.y - main.world.oz)
		hens.append([b, h, h, randf() * 4.0, 0.0])
	for h in hens:
		var b = h[0]
		var here: Vector2 = main.world.to_abs(b.global_position)
		var away: Vector3 = b.global_position - main.player.global_position
		var near := Vector2(away.x, away.z).length()
		h[4] -= delta
		if near < 2.4 and main.player.altitude() < 4.0 and main.player.velocity.length() > 1.0 and h[4] <= 0.0:
			# correu atrás: foge batendo asa e reclamando
			h[4] = 1.6
			h[2] = here + Vector2(away.x, away.z).normalized().rotated(randf_range(-0.6, 0.6)) * 9.0
			main.fx.sound("galinha", randf_range(0.95, 1.25), -9.0)
			main.fx.dust(b.global_position, 2, 0.5)
		var to: Vector2 = h[2] - here
		var run: bool = h[4] > 0.0
		if to.length() > 0.3:
			var s := 5.5 if run else 0.7
			b.global_position += Vector3(to.x, 0, to.y).normalized() * s * delta
			b.rotation.y = lerp_angle(b.rotation.y, atan2(-to.x, -to.y), 1.0 - exp(-9.0 * delta))
			b.pace = 1.0 if run else 0.2
			b.pose = ""
		else:
			b.pace = 0.0
			b.pose = "bica"
			h[3] -= delta
			if h[3] <= 0.0:
				h[3] = randf_range(2.0, 7.0)
				h[2] = h[1] + Vector2(randf_range(-4, 4), randf_range(-4, 4))
		b.global_position.y = main.world.ground(b.global_position.x, b.global_position.z)
		b.animate(delta)


# ---------- bandos no céu ----------
func _flock() -> ArrayMesh:
	if bird_mesh:
		return bird_mesh
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -0.30), Vector3(0.62, 0, 0.10), Vector3(0, 0, 0.16), Vector3(0, 0, -0.30), Vector3(-0.62, 0, 0.10), Vector3(0, 0, 0.16), Vector3(-0.05, 0, 0.1), Vector3(0.05, 0, 0.1), Vector3(0, 0, 0.42)])
	bird_mesh = ArrayMesh.new()
	bird_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return bird_mesh


func _birds(delta: float) -> void:
	var p: Vector3 = main.player.global_position
	var ok: bool = not main.espaco.on and main.world.night < 0.7 and main.world.planet != 4 and p.y < 500.0
	if ok and birds.size() < (3 if main.gfx > 0 else 1):
		var a := randf() * TAU
		var c := p + Vector3(cos(a), 0, sin(a)) * randf_range(70.0, 190.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _flock()
		mm.instance_count = 7 + randi() % 6
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		var mt := ShaderMaterial.new()
		mt.shader = load("res://shaders/passaros.gdshader")
		mt.set_shader_parameter("color", [Color(0.16, 0.16, 0.22), Color(0.95, 0.95, 0.98), Color(0.92, 0.95, 1.0), Color(0.85, 0.30, 0.42), Color(0.1, 0.1, 0.1)][main.world.planet])
		m.material_override = mt
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
		add_child(m)
		for i in mm.instance_count:
			# formação em V
			var row := (i + 1) / 2
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3((1.5 * row) * (1 if i % 2 == 0 else -1), randf_range(-0.3, 0.3), 1.3 * row)))
		birds.append([m, c, randf_range(18.0, 45.0), main.world.ground(c.x, c.z) + randf_range(16.0, 60.0), randf() * TAU, 0.0])
	for b in birds.duplicate():
		var m: Node3D = b[0]
		var c: Vector3 = b[1]
		b[4] += delta * (7.0 + 16.0 * b[5]) / b[2]
		b[5] = maxf(0.0, b[5] - delta * 0.25)
		var at := Vector3(c.x + cos(b[4]) * b[2], b[3] + sin(b[4] * 1.7) * 2.5, c.z + sin(b[4]) * b[2])
		m.global_position = at
		m.rotation = Vector3(0, -b[4] - PI, 0.0)
		m.rotate_object_local(Vector3.BACK, 0.22)
		if at.distance_to(p) < 14.0 and b[5] < 0.1:
			b[5] = 1.0
			b[2] += 14.0
			b[3] += 7.0
			main.fx.sound("passaro", 1.2, -10.0)
		if not ok or c.distance_to(p) > 300.0:
			m.queue_free()
			birds.erase(b)


# ---------- tempo ----------
func _sky(delta: float) -> void:
	turn_t -= delta
	if turn_t <= 0.0:
		want = 0.0 if want > 0.0 else 1.0
		turn_t = randf_range(70.0, 130.0) if want > 0.0 else randf_range(200.0, 420.0)
	var high: bool = main.espaco.on or main.player.global_position.y > 380.0 or main.in_room
	weather = move_toward(weather, 0.0 if main.espaco.on or main.in_room else maxf(want, 0.45 if main.world.frio > 0.5 else 0.0), delta * (0.10 if not main.espaco.on else 1.0))
	# a chuva sai da nuvem: quem está dentro ou acima dela não toma pingo
	var nuv: float = maxf(main.world.spawn_h, 0.0) + main.nuvens.BASE
	var embaixo: float = 1.0 - smoothstep(nuv - 25.0, nuv + 20.0, main.camera.global_position.y)
	var pl: int = main.world.planet
	main.world.frio = move_toward(main.world.frio, main.world.frio_em(main.player.global_position) if not main.world.empty else 0.0, maxf(delta, 0.05) * 1.5)
	if main.world.frio > 0.5:
		pl = 2
	# o mesmo vento que leva a neve bate na roupa, no cabelo e no capuz
	var fora: bool = not main.in_room and main.masmorra == null and not main.espaco.on
	var raj := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.00045) + 0.22 * sin(Time.get_ticks_msec() * 0.0019)
	var forca := (2.6 + 2.8 * raj) if main.world.frio > 0.5 else 2.2 * weather * (0.6 + 0.4 * raj)
	Fighter.brisa = Fighter.brisa.lerp(Vector3(0.886, 0, 0.463) * forca if fora else Vector3.ZERO, 1.0 - exp(-1.6 * delta))
	fall.visible = weather * embaixo > 0.02
	_frio(delta)
	main.world.gray = weather * [0.75, 0.55, 0.5, 0.7, 0.3][pl]
	if not fall.visible:
		return
	if kind != pl:
		kind = pl
		_kind(pl)
	fall.global_position = main.camera.global_position
	fall_m.set_shader_parameter("power", weather * embaixo)
	if pl in [0, 3] and weather > 0.6:
		bolt_t -= delta
		if bolt_t <= 0.0:
			bolt_t = randf_range(14.0, 34.0)
			_thunder()


# vento que varre a neve rente ao chão, e o bafo de quem respira nesse frio
var rasante: MultiMeshInstance3D
var bafo_t := 1.0
func _frio(delta: float) -> void:
	var on: bool = main.world.frio > 0.5 and main.camera.global_position.y - main.world.ground(main.camera.global_position.x, main.camera.global_position.z) < 26.0 and not main.in_room and main.masmorra == null
	if on and rasante == null:
		rasante = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = QuadMesh.new()
		mm.instance_count = 150
		for i in 150:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
		rasante.multimesh = mm
		var q := ShaderMaterial.new()
		q.shader = load("res://shaders/tempo.gdshader")
		for x in [["color", Color(1, 1, 1, 0.42)], ["wind", Vector3(11.5, -1.1, 6.0)], ["size", Vector2(0.022, 1.0)], ["streak", 1.0], ["sway", 0.5]]:
			q.set_shader_parameter(x[0], x[1])
		rasante.material_override = q
		rasante.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rasante.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
		add_child(rasante)
	if rasante:
		rasante.visible = on and main.gfx > 0
		if on:
			rasante.global_position = main.camera.global_position
			# rajada: vem, passa e volta
			rasante.material_override.set_shader_parameter("power", clampf(0.25 + 0.75 * sin(Time.get_ticks_msec() * 0.00045) + weather * 0.3, 0.05, 1.0))
	if not on:
		return
	bafo_t -= delta
	if bafo_t <= 0.0:
		var p = main.player
		bafo_t = 1.3 if p.velocity.length() > 6.0 else 2.7
		for q in [p, main.enemy]:
			if q != null and is_instance_valid(q) and q.model.visible and not q.dead:
				var fr: Vector3 = -q.global_transform.basis.z
				main.fx.bafo(q._bone_at("Head") + fr * 0.17 * q.model.scale.y - Vector3(0, 0.01, 0), fr)


func _kind(pl: int) -> void:
	# chuva de verdade é muito risco fino, e não poucos grossos
	fall.multimesh.visible_instance_count = ([200, 420, 620, 760] if pl in [0, 3] else [200, 420, 420, 420])[main.gfx]
	# cor, vento, tamanho, risco ou floco, balanço
	var k: Array = [
		[Color(0.80, 0.90, 1.0, 0.50), Vector3(2.5, -22.0, 0.6), Vector2(0.012, 0.85), 1.0, 0.0],
		[Color(1.0, 0.80, 0.55, 0.42), Vector3(17.0, -0.7, 4.0), Vector2(0.020, 1.1), 1.0, 0.3],
		[Color(1.0, 1.0, 1.0, 0.95), Vector3(1.3, -2.4, 0.5), Vector2(0.075, 0.075), 0.0, 0.5],
		[Color(0.88, 0.68, 1.0, 0.55), Vector3(1.5, -24.0, -1.0), Vector2(0.011, 0.8), 1.0, 0.0],
		[Color(1.0, 0.50, 0.18, 0.95), Vector3(0.7, 0.8, 0.3), Vector2(0.060, 0.060), 0.0, 0.8],
	][pl]
	var names := ["color", "wind", "size", "streak", "sway"]
	for i in 5:
		fall_m.set_shader_parameter(names[i], k[i])


func _thunder() -> void:
	var e: Environment = main.world.env
	var old := e.background_energy_multiplier
	e.background_energy_multiplier = old * 2.6
	get_tree().create_timer(0.07).timeout.connect(func(): e.background_energy_multiplier = old * 1.1)
	get_tree().create_timer(0.13).timeout.connect(func(): e.background_energy_multiplier = old * 2.0)
	get_tree().create_timer(0.20).timeout.connect(func(): e.background_energy_multiplier = old)
	get_tree().create_timer(randf_range(0.6, 2.0)).timeout.connect(func(): main.fx.sound("trovao", randf_range(0.85, 1.0), -5.0))


# ---------- som de fundo ----------
func _ambient(delta: float, on: bool) -> void:
	var low: bool = on and not main.espaco.on and not main.in_room and main.player.altitude() < 60.0
	var wet: bool = low and weather > 0.25 and main.world.frio < 0.5 and main.world.planet in [0, 3]
	main.fx.loop_sound("chuva", wet)
	if main.agua.lamina:
		main.agua.lamina.chuva = move_toward(main.agua.lamina.chuva, 0.85 if wet else 0.0, 0.02)
	if wet:
		main.fx.loops["chuva"].volume_db = lerpf(-34.0, -15.0, weather)
	var night: bool = low and main.world.night > 0.7 and main.world.planet in [0, 1, 3] and not wet and main.world.frio < 0.5
	main.fx.loop_sound("grilos", night)
	if not low:
		return
	song_t -= delta
	if song_t <= 0.0:
		song_t = randf_range(5.0, 16.0)
		if main.world.night < 0.3 and not wet and main.world.frio < 0.5 and main.world.planet in [0, 3]:
			main.fx.sound("passaro" if randf() < 0.5 else "passaro2", randf_range(0.85, 1.2), randf_range(-19.0, -12.0))
	# galo ao nascer do dia, só perto de vila
	var dawn: bool = main.world.clock > 0.235 and main.world.clock < 0.28
	if dawn and not crowed and coop != "":
		crowed = true
		main.fx.sound("galo", 1.0, -10.0)
	elif not dawn:
		crowed = false
