extends Node3D
# Corridas de aros no céu de cada planeta, com medalha e o fantasma da sua melhor volta.
const NAMES := [["Volta do Quarteirão", "Rasante", "Pulo do Gato", "Tobogã"], ["Poeira no Olho", "Chaminé", "Curva do Arrependido", "Ladeira"], ["Geladeira", "Nariz Gelado", "Escorregador", "Avalanche"], ["Cipó", "Samambaia", "Colmeia", "Raiz Forte"], ["Brasa", "Cinza", "Garganta", "Boca do Lobo"]]
const R := 11.0
const N := 14
const FILE := "user://fantasmas.json"
const MEDAL := ["sem medalha", "bronze", "prata", "ouro"]
var main
var at := -1            # percurso montado agora
var planet := -1
var pts: Array = []     # posição absoluta no planeta
var nrm: Array = []
var nodes: Array = []
var goal_len := 0.0
var on := false
var k := 0
var clock := 0.0
var last := Vector3.INF
var mats: Array = []
var mesh := TorusMesh.new()
var tape: Array = []
var ghosts := {}
var ghost: MeshInstance3D
var wait := 0.0


func _ready() -> void:
	mesh.inner_radius = R - 0.8
	mesh.outer_radius = R + 0.8
	mesh.rings = 28
	mesh.ring_segments = 5
	for c in [Color(1.0, 0.80, 0.25, 0.85), Color(0.40, 1.0, 0.58, 1.0), Color(0.5, 0.55, 0.7, 0.25)]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = c
		mats.append(m)
	ghost = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.45
	s.height = 1.7
	s.radial_segments = 12
	s.rings = 6
	ghost.mesh = s
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.7, 0.9, 1.0, 0.45)
	ghost.material_override = gm
	ghost.visible = false
	add_child(ghost)
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			ghosts = d


# o percurso nasce de uma semente: sempre igual em todos os celulares
func course(i: int) -> Array:
	var w = main.world
	var g := RandomNumberGenerator.new()
	g.seed = 900 + w.planet * 40 + i
	var a := deg_to_rad(40.0 + 90.0 * i + w.planet * 17.0)
	var p: Vector2 = w.spawn + Vector2(cos(a), sin(a)) * (230.0 + 520.0 * i)
	var head := a + PI * 0.5
	var out: Array = []
	var prev := 0.0
	for j in N:
		var h: float = maxf(w._raw(p.x, p.y), 0.0)
		# alterna rasante e subida; os últimos percursos sobem e descem mais
		var up: float = 17.0 + g.randf_range(0.0, 24.0 + 34.0 * i) * (1.0 if j % 3 != 1 else 0.2)
		var y := h + up
		if j > 0:
			y = clampf(y, prev - 100.0, prev + 85.0)
		y = maxf(y, h + 15.0)
		prev = y
		out.append(Vector3(p.x, y, p.y))
		head += g.randf_range(-0.6, 0.6) * (0.7 + 0.2 * i)
		p += Vector2(cos(head), sin(head)) * g.randf_range(230.0, 350.0)
	return out


func start_of(i: int) -> Vector2:
	var a := deg_to_rad(40.0 + 90.0 * i + main.world.planet * 17.0)
	return main.world.spawn + Vector2(cos(a), sin(a)) * (230.0 + 520.0 * i)


func key(i: int, pl := -1) -> String:
	return "aro%d_%d" % [main.world.planet if pl < 0 else pl, i]


func best(i: int, pl := -1) -> float:
	return float(main.progress.n.get(key(i, pl), 0.0))


func medal(i: int, pl: int) -> int:
	return int(main.progress.n.get("m" + key(i, pl), 0))


func gold() -> int:
	var n := 0
	for q in main.progress.n:
		n += 1 if str(q).begins_with("maro") and int(main.progress.n[q]) == 3 else 0
	return n


func times() -> Array:
	return [goal_len / 34.0, goal_len / 58.0, goal_len / 84.0]


func _build(i: int) -> void:
	_clear()
	at = i
	planet = main.world.planet
	pts = course(i)
	goal_len = 0.0
	nrm = []
	for j in N:
		var d: Vector3 = (pts[mini(j + 1, N - 1)] - pts[maxi(j - 1, 0)]).normalized()
		nrm.append(d)
		if j > 0:
			goal_len += (pts[j] as Vector3).distance_to(pts[j - 1])
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var x := d.cross(Vector3.UP).normalized()
		m.global_transform = Transform3D(Basis(x, d, x.cross(d)), pts[j] - Vector3(main.world.ox, 0, main.world.oz))
		nodes.append(m)
	_paint()


func _clear() -> void:
	for m in nodes:
		m.queue_free()
	nodes.clear()
	at = -1
	on = false
	ghost.visible = false


func _paint() -> void:
	for j in nodes.size():
		nodes[j].material_override = mats[(1 if j == 0 else 0) if not on else (2 if j < k else (1 if j == k else 0))]
		nodes[j].visible = not on and (j == 0 or j < 4) or on and j >= k - 1 and j < k + 5


func tick(delta: float) -> void:
	if not main.started or main.testing or main.espaco.on or main.in_room or main.world.empty:
		if at >= 0:
			_clear()
		return
	var pl = main.player
	var p := Vector3(pl.global_position.x + main.world.ox, pl.global_position.y + 1.0, pl.global_position.z + main.world.oz)
	if at >= 0 and planet != main.world.planet:
		_clear()
	wait -= delta
	if not on and wait <= 0.0:
		wait = 1.0
		var near := -1
		var bd := 700.0
		for i in 4:
			var d := start_of(i).distance_to(Vector2(p.x, p.z))
			if d < bd:
				bd = d
				near = i
		if near != at:
			_clear()
			if near >= 0:
				_build(near)
	if at < 0 or main.talking:
		last = p
		return
	if last == Vector3.INF or last.distance_to(p) > 90.0:
		last = p
	if not on:
		if pl.flying and _through(0, p):
			_go()
	else:
		clock += delta
		# mãozinha de leve: em alta velocidade o voo puxa para o próximo aro
		var to: Vector3 = pts[k] - p
		var sp: float = pl.velocity.length()
		if sp > 60.0 and to.length() > 25.0 and pl.velocity.normalized().dot(to.normalized()) > 0.7:
			pl.velocity = pl.velocity.normalized().slerp(to.normalized(), 1.0 - exp(-1.5 * delta)) * sp
		if int(clock * 5.0) > tape.size():
			tape.append([snappedf(p.x, 0.1), snappedf(p.y - 1.0, 0.1), snappedf(p.z, 0.1)])
		_ghost()
		if _through(k, p):
			k += 1
			main.fx.sound("sonic", 1.0 + k * 0.05, -2.0)
			main.fx.ring_facing(pl.global_position + Vector3(0, 1, 0), pl.velocity.normalized(), Color(1.0, 0.9, 0.5), 9.0)
			main.ajustes.buzz(20)
			pl.ki = minf(pl.max_ki, pl.ki + 8.0)
			if k >= N:
				_finish()
			_paint()
		elif p.distance_to(pts[k]) > 1100.0 or clock > 260.0 or is_instance_valid(main.enemy):
			on = false
			ghost.visible = false
			main._msg("Você saiu da corrida", 2.0)
			_paint()
	last = p


func _go() -> void:
	on = true
	k = 1
	clock = 0.0
	tape = []
	main.fx.sound("kistart", 1.0, 2.0)
	var b := best(at)
	main._msg("%s!%s" % [NAMES[main.world.planet][at].to_upper(), "" if b <= 0.0 else "   Seu melhor: %.1f s" % b], 2.5)
	_paint()


func _finish() -> void:
	on = false
	ghost.visible = false
	var t := times()
	var m := 0
	for q in 3:
		if clock <= t[q]:
			m = q + 1
	var b := best(at)
	var rec := b <= 0.0 or clock < b
	var had := medal(at, main.world.planet)
	main.progress.n["m" + key(at)] = maxi(m, had)
	if rec:
		main.progress.n[key(at)] = snappedf(clock, 0.01)
		ghosts[key(at)] = tape
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(ghosts))
	main._gain((120 + 60 * at) * maxi(m - had, 0) + (60 if rec else 25))
	var nxt := "" if m == 3 else "\nPara %s: %.1f s" % [MEDAL[m + 1], t[m]]
	main._msg("%.1f s   %s%s%s" % [clock, MEDAL[m].to_upper() if m > 0 else "CHEGOU", "   RECORDE!" if rec and b > 0.0 else "", nxt], 5.0)
	main.fx.sound("vira" if m > had else "rest", 1.0, -2.0)
	if m == 3 and had < 3:
		main.player.yell_t = 0.0
	main.progress.save()


# você contra você: a melhor volta aparece como um vulto
func _ghost() -> void:
	var g: Array = ghosts.get(key(at), [])
	var i := int(clock * 5.0)
	ghost.visible = g.size() > i + 1
	if ghost.visible:
		var a := Vector3(g[i][0], g[i][1], g[i][2])
		var b := Vector3(g[i + 1][0], g[i + 1][1], g[i + 1][2])
		ghost.global_position = a.lerp(b, fposmod(clock * 5.0, 1.0)) + Vector3(-main.world.ox, 0.9, -main.world.oz)
		var d := b - a
		if d.length() > 0.2:
			ghost.look_at(ghost.global_position + d, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
			ghost.rotate_object_local(Vector3.RIGHT, PI * 0.5)


func _through(j: int, p: Vector3) -> bool:
	var a: float = (last - pts[j]).dot(nrm[j])
	var b: float = (p - pts[j]).dot(nrm[j])
	if a * b > 0.0 or absf(a - b) < 0.001:
		return false
	return last.lerp(p, a / (a - b)).distance_to(pts[j]) < R + 3.0


func status() -> String:
	return "" if not on else "\nCORRIDA   aro %d de %d   %.1f s" % [k + 1, N, clock]
