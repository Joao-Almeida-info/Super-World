extends Node
# Monta os lugares perto do jogador e desmonta os distantes.
const Cidade = preload("res://scripts/cidade.gd")
const Npc = preload("res://scripts/npc.gd")
const Story = preload("res://scripts/story.gd")
var main
var live := {}
var tick := 0.0
var meshes := {}
var making := {}      # vila sendo montada em segundo plano: chave -> [tarefa, dados]
var glow_mat := StandardMaterial3D.new()
var fire_mat := ShaderMaterial.new()
var marcos = preload("res://scripts/marcos.gd").new()
const Recantos = preload("res://scripts/recantos.gd")


func _ready() -> void:
	marcos.places = self
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.vertex_color_use_as_albedo = true
	fire_mat.shader = load("res://shaders/fire.gdshader")
	fire_mat.set_shader_parameter("grain", main.world.ground_mat.get_shader_parameter("grain"))


func clear() -> void:
	for k in live:
		live[k].queue_free()
	live.clear()
	povo.clear()
	fase = 0
	quer = {}
	meshes.clear()
	adia_p = -1


# CARREGAMENTO ESCONDIDO: enquanto ele está no menu, conversando ou parado, monta um lugar por vez que ainda não existe.
# Antes cada tipo nascia no meio do voo, e a primeira vez de cada um engasgava o celular
var adia: Array = []
var adia_t := 0.0
var adia_p := -1
# entrando no jogo: o que o menu não deu tempo de montar sai agora, junto com o resto da espera
func termina() -> void:
	var ate := Time.get_ticks_msec() + 2500
	adianta(1.0, true)
	while not adia.is_empty() and Time.get_ticks_msec() < ate:
		adianta(1.0, true)


func adianta(delta: float, folga: bool) -> void:
	var w = main.world
	if adia_p != w.planet:
		adia_p = w.planet
		adia.clear()
		var ja := {}
		for t in ["tronco", "poste", "cerca", "marcok", "banco"] + (Recantos.tem_solto[w.planet] as Array):
			if not ja.has(t):
				ja[t] = true
				for v in 3:
					adia.append(["rec_%s%d" % [t, v], t, v])
		adia.push_front(["vila_extra", "vila", 0])
		for k in ["ruina", "santuario", "arena", "acampamento"]:
			for v in 3:
				adia.append([k + str(v), k, v])
	adia_t -= delta
	if adia.is_empty() or adia_t > 0.0 or not folga:
		return
	adia_t = 0.05
	while not adia.is_empty():
		var q: Array = adia.pop_front()
		if meshes.has(q[0]):
			continue
		if q[0].begins_with("rec_"):
			if not (Recantos.BEIRA.has(q[1]) or (Recantos.tem_solto[w.planet] as Array).has(q[1])):
				continue
			meshes[q[0]] = Recantos.new().faz(q[1], w.planet, q[2], w.data["rock"])
		else:
			meshes[q[0]] = _make(q[1], q[2])
		return


var fase := 0
var quer := {}
# lá do alto e correndo, tronco, espantalho e viajante não aparecem: nascem quando ele desce ou freia
func _alto() -> bool:
	var v: float = main.player.velocity.length()
	return v > 26.0 and main.player.altitude() > 38.0 or v > 90.0


func _procura(i: int) -> void:
	var w = main.world
	var a: Vector2 = w.to_abs(main.player.global_position)
	match i:
		0:
			quer = {}
			marcos.arrive(a)
			if a.distance_to(w.spawn) < 700.0:
				quer["inicio"] = {"kind": "vila", "pos": w.spawn, "h": w.spawn_h, "id": "inicio", "seed": 77 + w.planet, "home": true}
			var c := Vector2i(int(floor(a.x / w.POI)), int(floor(a.y / w.POI)))
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var pl: Dictionary = w.place(c + Vector2i(dx, dz))
					if not pl.is_empty() and a.distance_to(pl["pos"]) < 620.0:
						quer[pl["id"]] = pl
			for m in marcos.wanted(w, a, [1100.0, 1500.0, 1600.0, 1700.0][main.nivel("g_hor")]):
				quer[m["id"]] = m
		1:
			for m in [] if _alto() else Recantos.perto(w, a, [300.0, 400.0, 440.0, 480.0][main.nivel("g_hor")]):
				quer[m["id"]] = m
		2:
			for m in [] if _alto() else Recantos.beira(w, a, [130.0, 190.0, 205.0, 220.0][main.nivel("g_hor")]):
				quer[m["id"]] = m


func update(delta: float) -> void:
	_povoa(delta)
	_limpa_lixo()
	tick -= delta
	if tick > 0.0:
		return
	# saber o que existe em volta também custa: uma pergunta por quadro (na chegada, todas de uma vez)
	if live.is_empty():
		fase = 0
		for i in 3:
			_procura(i)
		fase = 3
	if fase < 3:
		_procura(fase)
		fase += 1
		return
	fase = 0
	tick = 0.4
	marcos.Jardins.luz(main.world)
	var want := quer
	var w = main.world
	var a: Vector2 = w.to_abs(main.player.global_position)
	if not _alto():
		_viajante(w, a, want)
	for k in live.keys():
		if not want.has(k) and live[k].get_meta("pos").distance_to(a) > float(live[k].get_meta("far", 760.0)) * (0.82 if k.begins_with("r") else 1.0):
			_joga_fora(live[k])
			live.erase(k)
	# o mais perto primeiro: quem passa voando não vê coisa brotando na cara
	var fila: Array = []
	for k in want:
		if not live.has(k):
			fila.append([(want[k]["pos"] as Vector2).distance_to(a), k])
	fila.sort_custom(func(x, y): return x[0] < y[0])
	for q in fila:
		var k: String = q[1]
		if want[k]["kind"] == "vila" and not _city_ready(want[k], a):
			continue
		main.lab.nota("lugar " + str(want[k]["kind"]))
		live[k] = _build(want[k])
		tick = 0.06 if k.begins_with("rb") else (0.2 if k.begins_with("r") else 0.4)
		return  # um por vez, para não engasgar


# a primeira vila entra junto com o carregamento; as outras são montadas enquanto você voa até lá
func _city_ready(pl: Dictionary, a: Vector2) -> bool:
	var key: String = "vila" + str(int(pl["seed"]) % 3)
	if meshes.has(key):
		return true
	var w = main.world
	if making.has(key):
		var job: Array = making[key]
		if not WorkerThreadPool.is_task_completed(job[0]):
			return false
		WorkerThreadPool.wait_for_task_completion(job[0])
		making.erase(key)
		if job[2] == w.planet:
			meshes[key] = job[1]["r"]
			return true
	var v: int = int(pl["seed"]) % 3
	var rock: Color = w.data["rock"]
	var planet: int = w.planet
	if a.distance_to(pl["pos"]) < 160.0:
		var agora := {}
		_monta_cidade(agora, planet, v, rock)
		meshes[key] = agora["r"]
		return true
	var box := {}
	making[key] = [WorkerThreadPool.add_task(_monta_cidade.bind(box, planet, v, rock)), box, planet]
	return false


# uma de cada vez: as listas constantes da vila não aguentam duas leituras juntas
static var obra := Mutex.new()
static func _monta_cidade(box: Dictionary, planet: int, v: int, rock: Color) -> void:
	obra.lock()
	box["r"] = Cidade.new().make(planet, v, rock)
	obra.unlock()


func _exit_tree() -> void:
	for k in making:
		WorkerThreadPool.wait_for_task_completion(making[k][0])


# coisa com que dá para interagir mais perto do jogador
func near(p: Vector3) -> Dictionary:
	var best := {}
	var bd := 3.4
	for k in live:
		for it in live[k].get_meta("use"):
			var at: Vector3 = it["node"].global_position
			var d := at.distance_to(p)
			if d < bd + float(it.get("r", 0.0)):
				bd = d
				best = it
	return best


# lugar onde o jogador está (até um raio)
func inside(p: Vector3, r: float) -> Dictionary:
	for k in live:
		if not k.begins_with("r") and live[k].global_position.distance_to(p) < r:
			return live[k].get_meta("data")
	return {}


var porta_guilda := Vector2.INF
func _begin_mesh() -> void:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl = SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl_used = false
	boxes = []
	main.world.rec = null


func _end_mesh(n: Node3D, body: StaticBody3D) -> void:
	var mi := MeshInstance3D.new()
	st.index()
	mi.mesh = st.commit()
	mi.material_override = main.world.prop_mat
	n.add_child(mi)
	if gl_used:
		var g := MeshInstance3D.new()
		g.mesh = gl.commit()
		g.material_override = glow_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(g)
	for b in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1]
		cs.shape = sh
		cs.position = b[0]
		cs.rotation.y = b[2]
		body.add_child(cs)


func _build(pl: Dictionary) -> Node3D:
	if pl["kind"] == "marco":
		return marcos.build(pl)
	if pl["kind"] == "recanto":
		return _recanto(pl)
	if pl["kind"] == "viajante":
		return _anda(pl)
	var w = main.world
	var n := Node3D.new()
	n.position = Vector3(pl["pos"].x - w.ox, pl["h"], pl["pos"].y - w.oz)
	n.set_meta("pos", pl["pos"])
	n.set_meta("data", pl)
	n.set_meta("use", [])
	main.add_child(n)
	var variant: int = pl["seed"] % 3
	var key: String = pl["kind"] + str(variant)
	if not meshes.has(key):
		meshes[key] = _make(pl["kind"], variant)
	var m: Dictionary = meshes[key]
	if m["mesh"] is Array:
		for q in m["mesh"]:
			for i in 2:
				if q[i] == null or q[i].get_surface_count() == 0:
					continue
				var mi := MeshInstance3D.new()
				mi.mesh = q[i]
				mi.material_override = w.prop_mat
				if i == 1:
					mi.visibility_range_end = [48.0, 70.0, 75.0, 80.0][main.nivel("g_hor")]
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(mi)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = m["mesh"]
		mi.material_override = w.prop_mat
		n.add_child(mi)
	if m["glow"]:
		var g := MeshInstance3D.new()
		g.mesh = m["glow"]
		g.material_override = glow_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(g)
	for f in m["fires"]:
		_fire(n, f)
	if not (m.get("trees", []) as Array).is_empty():
		# a praça ganha a árvore mais bonita do planeta
		var sp: int = [2, 3, 3, 2, 1][w.planet]
		for i in m["trees"].size():
			var kind: int = sp if i % 3 != 2 else w.mata.WHERE[w.planet][0]
			if w.trees[kind][0] == null:
				continue
			var tr: Node3D = w.arvore(kind)
			tr.position = m["trees"][i]
			tr.rotation.y = i * 1.7
			tr.scale = Vector3.ONE * (0.95 + 0.12 * (i % 3))
			n.add_child(tr)
	# o corpo sólido e as pessoas entram logo depois, cada um no seu quadro: tudo junto travava o voo
	if live.is_empty() or pl["pos"].distance_to(w.to_abs(main.player.global_position)) < 90.0:
		_corpo(n, m)
	else:
		get_tree().create_timer(0.12, false).timeout.connect(func():
			if is_instance_valid(n) and not n.is_queued_for_deletion():
				_corpo(n, m))
	match pl["kind"]:
		"vila":
			if live.is_empty() or pl["pos"].distance_to(w.to_abs(main.player.global_position)) < 90.0:
				_people(n, pl)
				_extra(n)
			else:
				_people(n, pl, true)
				get_tree().create_timer(0.45, false).timeout.connect(func():
					if is_instance_valid(n) and not n.is_queued_for_deletion():
						_extra(n))
			_use(n, Vector3(0, 0, 21), {"kind": "santuario", "label": "Fonte de ki"})
			if pl.get("home", false) and w.planet == 0:
				main.dia.place_table(n, self)
			_use(n, Vector3(-4.5, 0, 4.9), {"kind": "mural", "label": "Procurados"})
			if pl.get("home", false) and w.planet == 0 and not (m.get("guilda", []) as Array).is_empty():
				var g: Array = m["guilda"]
				_use(n, g[0], {"kind": "guilda", "label": "Entrar"})
				porta_guilda = pl["pos"] + Vector2(g[0].x, g[0].z)
				main.goal_key = ""
		"santuario":
			_use(n, Vector3(0, 0, 2.4), {"kind": "santuario", "label": "Fonte de ki"})
		"arena":
			_use(n, Vector3.ZERO, {"kind": "arena", "label": "Arena sem fim", "id": pl["id"], "r": 4.0})
		"ruina":
			_use(n, Vector3(0, 0, -6), {"kind": "bau", "label": "Abrir baú", "id": pl["id"]})
	return n


func _corpo(n: Node3D, m: Dictionary) -> void:
	var body := StaticBody3D.new()
	n.add_child(body)
	for b in m["boxes"]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1]
		cs.shape = sh
		cs.position = b[0]
		cs.rotation.y = b[2]
		body.add_child(cs)
	for b in m["rocks"]:
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		var pp := PackedVector3Array()
		for a in 7:
			for h in [-0.7, 0.0, 0.7]:
				var rr := sqrt(1.0 - h * h)
				pp.append(b[0] + Vector3(cos(TAU * a / 7.0) * rr, h, sin(TAU * a / 7.0) * rr) * b[1])
		sh.points = pp
		cs.shape = sh
		body.add_child(cs)


# recanto: malha guardada por tipo; cada um virado para um lado
func _recanto(pl: Dictionary) -> Node3D:
	var w = main.world
	var v: int = int(pl["seed"] / 13) % 3
	var key := "rec_%s%d" % [pl["tipo"], v]
	if not meshes.has(key):
		meshes[key] = Recantos.new().faz(pl["tipo"], w.planet, v, w.data["rock"])
	var m: Dictionary = meshes[key]
	var n := Node3D.new()
	n.position = Vector3(pl["pos"].x - w.ox, pl["h"], pl["pos"].y - w.oz)
	n.rotation.y = float(pl.get("yaw", float(pl["seed"] % 628) * 0.01))
	n.set_meta("pos", pl["pos"])
	n.set_meta("data", pl)
	n.set_meta("use", [])
	main.add_child(n)
	for q in [["st", w.prop_mat, 0.0], ["dt", w.prop_mat, [80.0, 120.0, 130.0, 140.0][main.nivel("g_hor")]], ["gl", glow_mat, 0.0]]:
		if m[q[0]] == null or m[q[0]].get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = m[q[0]]
		mi.material_override = q[1]
		if q[2] > 0.0:
			mi.visibility_range_end = q[2]
		if q[0] != "st" and main.gfx < 2:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	for f in m["fires"]:
		_fire(n, f)
	for i in m["trees"].size():
		var kind: int = w.mata.WHERE[w.planet][0]
		if w.trees[kind][0] != null:
			var tr: Node3D = w.arvore(kind)
			tr.position = m["trees"][i]
			tr.scale = Vector3.ONE * 1.15
			n.add_child(tr)
	if not m["boxes"].is_empty():
		var body := StaticBody3D.new()
		n.add_child(body)
		for b in m["boxes"]:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = b[1]
			cs.shape = sh
			cs.position = b[0]
			cs.rotation.y = b[2]
			body.add_child(cs)
	if not Recantos.VER.has(pl["tipo"]):
		n.set_meta("far", 330.0)
		return n
	var ver: Array = Recantos.VER[pl["tipo"]]
	_use(n, Vector3(0, 0, 0.8), {"kind": "recanto", "label": ver[0], "id": pl["id"], "txt": ver[1][int(pl["seed"] / 7) % ver[1].size()], "tipo": pl["tipo"], "r": 1.4})
	return n


# mural e fonte de ki da vila (servem a todas) e a estátua pequena dos Dois do Prato
func _extra(n: Node3D) -> void:
	if not meshes.has("vila_extra"):
		meshes["vila_extra"] = _make("vila", 0)
	var m: Dictionary = meshes["vila_extra"]
	for q in [["mesh", main.world.prop_mat], ["glow", glow_mat]]:
		var mi := MeshInstance3D.new()
		mi.mesh = m[q[0]]
		mi.material_override = q[1]
		n.add_child(mi)
	var body := StaticBody3D.new()
	n.add_child(body)
	for b in m["boxes"]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1]
		cs.shape = sh
		cs.position = b[0]
		cs.rotation.y = b[2]
		body.add_child(cs)


func _use(n: Node3D, at: Vector3, d: Dictionary) -> Node3D:
	var m := Node3D.new()
	m.position = at
	n.add_child(m)
	d["node"] = m
	n.get_meta("use").append(d)
	return m


func _fire(n: Node3D, at: Vector3) -> void:
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 2.3)
	f.mesh = q
	f.material_override = fire_mat
	f.position = at + Vector3(0, 1.0, 0)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(f)


# gente na estrada: um de cada vez, vindo de um lugar e indo para outro
func _viajante(w, a: Vector2, want: Dictionary) -> void:
	for k in live:
		if k.begins_with("rv"):
			if live[k].get_meta("pos").distance_to(a) < 170.0:
				want[k] = live[k].get_meta("data")
			return
	if not main.fight.is_empty() or main.enemy != null:
		return
	for e in w.trilhas(a, 60.0):
		var l: float = e[0].distance_to(e[1])
		var u: Vector2 = (e[1] - e[0]) / l
		var s0: float = (a - e[0]).dot(u)
		var ida := randf() < 0.5
		var s := s0 + (-78.0 if ida else 78.0)
		if s < 30.0 or s > l - 30.0:
			continue
		var p: Vector2 = w.trilha_em(e, s)[0]
		if w.height(p.x, p.y) < 2.8:
			continue
		var id := "rv%d:%d" % [int(p.x), int(p.y)]
		want[id] = {"kind": "viajante", "pos": p, "h": w.height(p.x, p.y), "id": id, "seed": randi() % 100000, "via": e, "s": s, "vai": 1.0 if ida else -1.0}
		return


func _anda(pl: Dictionary) -> Node3D:
	var w = main.world
	var n := Node3D.new()
	n.position = Vector3(pl["pos"].x - w.ox, pl["h"], pl["pos"].y - w.oz)
	n.set_meta("pos", pl["pos"])
	n.set_meta("far", 170.0)
	n.set_meta("data", pl)
	n.set_meta("use", [])
	main.add_child(n)
	var p = Npc.new()
	p.sd = pl["seed"]
	p.home = pl["pos"]
	p.via = pl["via"]
	p.via_s = pl["s"]
	p.via_d = pl["vai"]
	p.devagar = true
	p.who = Story.NAMES[int(pl["seed"]) % Story.NAMES.size()]
	n.add_child(p)
	povo.append([n, pl, 0, p.who, p])      # o corpo agora, a roupa no próximo quadro
	n.get_meta("use").append({"kind": "morador", "label": "Falar com " + p.who, "npc": p, "id": pl["id"], "node": p})
	return n


# morador custa caro (corpo, roupa, rosto). Quatro no mesmo quadro travavam o voo por um terço de segundo.
# Aqui cada um entra em dois tempos, e só quando o jogador está perto o bastante para ver gente
var povo: Array = []
var povo_t := 0.0
func _povoa(delta: float) -> void:
	povo_t -= delta
	if povo_t > 0.0 or povo.is_empty():
		return
	povo_t = 0.10
	var at: Vector3 = main.player.global_position
	var melhor := -1
	# passando a jato por cima ninguém distingue gente: só monta para quem vai chegar
	var bd := 230.0 if main.player.velocity.length() < 70.0 else 70.0
	for i in range(povo.size() - 1, -1, -1):
		var n = povo[i][0]
		if not is_instance_valid(n) or n.is_queued_for_deletion() or n.process_mode == Node.PROCESS_MODE_DISABLED:
			povo.remove_at(i)
			if melhor > i:
				melhor -= 1
			continue
		var d: float = n.global_position.distance_to(at) if povo[i][4] == null else 0.0
		if d < bd:
			bd = d
			melhor = i
	if melhor < 0:
		return
	var q: Array = povo[melhor]
	if q[4] == null:
		main.lab.nota("morador")
		q[4] = _pessoa(q[0], q[1], q[2], q[3], true)
	else:
		if is_instance_valid(q[4]):
			q[4].termina()
			main.elenco.segura(q[4])
		povo.remove_at(melhor)


# o que ficou longe também sai aos poucos: soltar uma vila inteira de uma vez custava um décimo de segundo
var lixo: Array = []
func _joga_fora(n: Node3D) -> void:
	n.visible = false
	n.process_mode = Node.PROCESS_MODE_DISABLED
	lixo.append(n)


func _limpa_lixo() -> void:
	if lixo.is_empty():
		return
	var n = lixo[-1]
	if not is_instance_valid(n):
		lixo.pop_back()
	elif n.get_child_count() > 0:
		n.get_child(n.get_child_count() - 1).free()
	else:
		n.free()
		lixo.pop_back()


func _people(n: Node3D, pl: Dictionary, devagar := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = pl["seed"]
	for i in (4 if main.gfx > 0 else 3):
		var who: String = Story.NAMES[rng.randi() % Story.NAMES.size()]
		if devagar:
			povo.append([n, pl, i, who, null])
		else:
			_pessoa(n, pl, i, who, false)


func _pessoa(n: Node3D, pl: Dictionary, i: int, who: String, devagar: bool):
	var home: bool = pl.get("home", false)
	var spots := [Vector2(3.5, -4), Vector2(-9, 7), Vector2(11, 9), Vector2(-6, -12)]
	var p = Npc.new()
	p.devagar = devagar
	p.sd = pl["seed"] + i * 31
	p.home = pl["pos"] + spots[i]
	p.position = Vector3(spots[i].x, 0, spots[i].y)
	p.who = who
	var d := {"kind": "morador", "label": "Falar com " + p.who, "npc": p, "id": pl["id"]}
	if i == 0:
		p.roam = 0.0
		if home:
			var ch: Dictionary = Story.CH[main.world.planet]
			p.fixed = ch["mlook"]
			p.who = ch["mentor"]
			d = {"kind": "mentor", "label": "Falar com " + p.who, "npc": p, "id": pl["id"]}
		else:
			d = {"kind": "pedido", "label": "Pedido de " + p.who, "npc": p, "id": pl["id"], "pos": pl["pos"], "seed": pl["seed"]}
	n.add_child(p)
	d["node"] = p
	n.get_meta("use").append(d)
	return p


# ---------- construções ----------
var st: SurfaceTool
var gl: SurfaceTool
var gl_used := false
var boxes: Array = []


func _box(tool: SurfaceTool, c: Vector3, s: Vector3, col: Color, yaw := 0.0, tilt := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.LEFT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var q: Array = []
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			q.append(c + b * ((f[0] + f[1] * k[1] + f[2] * k[0]) * s * 0.5))
		for i in [0, 1, 2, 0, 2, 3]:
			tool.set_color(col)
			tool.set_normal(b * f[0])
			tool.set_uv(Vector2(q[i].x + q[i].z, q[i].y) * 0.12)
			tool.add_vertex(q[i])


func _roof(c: Vector3, s: Vector3, col: Color, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var x := s.x * 0.5
	var z := s.z * 0.5
	var p := [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z), Vector3(0, s.y, -z), Vector3(0, s.y, z)]
	for t in [[0, 3, 5], [0, 5, 4], [2, 1, 4], [2, 4, 5], [1, 0, 4], [3, 2, 5]]:
		var n: Vector3 = (p[t[2]] - p[t[0]]).cross(p[t[1]] - p[t[0]]).normalized()
		for i in t:
			st.set_color(col)
			st.set_normal(b * n)
			st.set_uv(Vector2(p[i].x, p[i].z) * 0.2)
			st.add_vertex(c + b * p[i])


func _house(at: Vector3, yaw: float, k: int, wall: Color, roof: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var w := 5.0 + (k % 3) * 1.2
	var d := 6.0 + (k % 2) * 1.6
	var h := 3.1 + (k % 2) * 1.5
	_box(st, at + Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall, yaw)
	_box(st, at + Vector3(0, 0.25, 0), Vector3(w + 0.5, 0.5, d + 0.5), wall.darkened(0.45), yaw)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_box(st, at + b * Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5), Vector3(0.3, h, 0.3), Color(0.42, 0.29, 0.21, 0.8), yaw)
	_roof(at + Vector3(0, h, 0), Vector3(w + 1.5, 2.3, d + 1.4), roof, yaw)
	_box(st, at + b * Vector3(w * 0.25, h + 1.8, -d * 0.2), Vector3(0.7, 2.0, 0.7), wall.darkened(0.3), yaw)
	_box(st, at + b * Vector3(0, 1.1, d * 0.5 + 0.03), Vector3(1.2, 2.2, 0.12), Color(0.38, 0.25, 0.18, 0.8), yaw)
	for sx in [-1, 1]:
		_box(gl, at + b * Vector3(sx * w * 0.3, h * 0.58, d * 0.5 + 0.03), Vector3(0.8, 0.8, 0.08), Color(1.0, 0.84, 0.45), yaw)
	gl_used = true
	boxes.append([at + Vector3(0, h * 0.5, 0), Vector3(w, h, d), yaw])


func _make(kind: String, v: int) -> Dictionary:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl = SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl_used = false
	boxes = []
	main.world.rec = []
	var fires: Array = []
	var w = main.world
	var rock: Color = w.data["rock"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + v
	match kind:
		"vila":
			var roofs := [Color(0.72, 0.27, 0.2), Color(0.22, 0.42, 0.6), Color(0.3, 0.5, 0.32), Color(0.62, 0.42, 0.2)]
			# mural dos procurados, com os cartazes tortos
			var mu := Vector3(-4.5, 0, 6.4)
			for sx in [-1.25, 1.25]:
				_box(st, mu + Vector3(sx, 1.25, 0), Vector3(0.16, 2.5, 0.16), Color(0.42, 0.29, 0.21, 0.8))
			_box(st, mu + Vector3(0, 1.55, 0), Vector3(2.6, 1.5, 0.1), Color(0.55, 0.38, 0.24, 0.8))
			_roof(mu + Vector3(0, 2.45, 0), Vector3(3.2, 0.45, 0.9), roofs[(v + 2) % 4], 0.0)
			for i in 10:
				# dos dois lados da tábua
				var zz := -1.0 if i < 5 else 1.0
				var j := i % 5
				var q := mu + Vector3(-0.95 + 0.47 * j, 1.62 + 0.16 * (j % 2 * 2 - 1), 0.07 * zz)
				_box(st, q, Vector3(0.38, 0.54, 0.03), Color(0.95, 0.88, 0.70), 0.0, [-0.08, 0.05, 0.0, 0.11, -0.04][j])
				_box(st, q + Vector3(0, 0.05, 0.02 * zz), Vector3(0.22, 0.22, 0.02), [Color(0.45, 0.30, 0.22), Color(0.75, 0.52, 0.40), Color(0.30, 0.34, 0.45)][i % 3])
				_box(st, q + Vector3(0, -0.17, 0.02 * zz), Vector3(0.26, 0.05, 0.02), Color(0.7, 0.16, 0.12))
			boxes.append([mu + Vector3(0, 1.2, 0), Vector3(2.8, 2.4, 0.3), 0.0])
			_shrine(Vector3(0, 0, 23.5), 0.55)
		"acampamento":
			var cloth := [Color(0.86, 0.72, 0.52), Color(0.80, 0.48, 0.38), Color(0.62, 0.66, 0.74)]
			var wood := Color(0.62, 0.44, 0.30, 0.8)
			for i in 5:
				var a := TAU * i / 5.0 + 0.3
				_tent(Vector3(sin(a) * 10.5, 0, cos(a) * 10.5), a + PI, cloth[(i + v) % 3], wood)
			# caixas, barris e lenha entre as barracas
			for i in 5:
				var a := TAU * (i + 0.5) / 5.0 + 0.3
				var at := Vector3(sin(a) * 9.0, 0, cos(a) * 9.0)
				if i % 2 == 0:
					_box(st, at + Vector3(0, 0.45, 0), Vector3(0.95, 0.9, 0.95), wood, a)
					_box(st, at + Vector3(0, 0.45, 0), Vector3(1.0, 0.14, 1.0), wood.darkened(0.25), a)
					_box(st, at + Vector3(0.75, 0.32, 0.5), Vector3(0.65, 0.64, 0.65), wood.lightened(0.1), a + 0.5)
				else:
					w_cone_at(at, 0.0, 0.5, 0.36, 0.44, wood, 9)
					w_cone_at(at, 0.5, 1.0, 0.44, 0.36, wood, 9)
					w_cone_at(at, 1.0, 1.01, 0.36, 0.0, wood.darkened(0.2), 9)
					w_cone_at(at + Vector3(0.9, 0, 0.3), 0.0, 0.9, 0.4, 0.34, wood.darkened(0.1), 9)
			# paliçada com a ponta talhada e travessa
			for i in 26:
				var a := TAU * i / 26.0
				if i % 13 in [0, 1]:
					continue
				var at := Vector3(sin(a) * 17.5, 0, cos(a) * 17.5)
				var h := 2.3 + (i * 7 % 5) * 0.12
				w_cone_at(at, -0.2, h, 0.2, 0.18, wood.darkened(0.08 * (i % 3)), 6)
				w_cone_at(at, h, h + 0.45, 0.18, 0.0, wood.lightened(0.18), 6)
				if (i + 1) % 13 != 0:
					var nx := a + TAU / 52.0
					_box(st, Vector3(sin(nx) * 17.4, 1.35, cos(nx) * 17.4), Vector3(4.3, 0.16, 0.12), wood.darkened(0.2), nx)
			# torres de vigia com escada, telhado e bandeira
			for s in [-1, 1]:
				var c := Vector3(s * 12.5, 0, -11)
				for q in 4:
					_box(st, c + Vector3([-1, 1, 1, -1][q], 2.2, [-1, -1, 1, 1][q]), Vector3(0.2, 4.4, 0.2), wood.darkened(0.15))
				_box(st, c + Vector3(0, 2.7, 0), Vector3(2.7, 0.18, 2.7), wood)
				for q in 4:
					_box(st, c + Vector3([0, 1.25, 0, -1.25][q], 3.2, [-1.25, 0, 1.25, 0][q]), Vector3(2.5 if q % 2 == 0 else 0.1, 0.7, 0.1 if q % 2 == 0 else 2.5), wood.lightened(0.08))
				_roof(c + Vector3(0, 4.4, 0), Vector3(3.2, 1.1, 3.2), cloth[(v + 1) % 3], 0.0)
				for q in 6:
					_box(st, c + Vector3(0, 0.35 + q * 0.42, 1.35), Vector3(0.7, 0.08, 0.08), wood.darkened(0.2))
				_box(st, c + Vector3(0, 6.3, 0), Vector3(0.1, 2.0, 0.1), wood.darkened(0.2))
				_box(st, c + Vector3(0.75, 6.8, 0), Vector3(1.4, 0.85, 0.05), Color(0.62, 0.30, 0.78))
			# lampiões
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				var at := Vector3(sin(a) * 5.6, 0, cos(a) * 5.6)
				_box(st, at + Vector3(0, 1.0, 0), Vector3(0.12, 2.0, 0.12), wood.darkened(0.2))
				_box(st, at + Vector3(0, 2.36, 0), Vector3(0.4, 0.08, 0.4), wood.darkened(0.35))
				_box(gl, at + Vector3(0, 2.16, 0), Vector3(0.24, 0.3, 0.24), Color(1.0, 0.78, 0.4))
			gl_used = true
			fires.append(Vector3.ZERO)
			for i in 7:
				w._blob(st, Vector3(sin(i * TAU / 7.0), 0.13, cos(i * TAU / 7.0)) * Vector3(0.95, 1, 0.95), Vector3(0.3, 0.26, 0.3), rock.lightened(0.1), 6, 3)
			for i in 3:
				_box(st, Vector3(sin(i * 2.1) * 2.6, 0.24, cos(i * 2.1) * 2.6), Vector3(1.9, 0.4, 0.42), wood.darkened(0.12), i * 2.1)
		"santuario":
			_shrine(Vector3.ZERO, 1.0)
			for i in 8:
				var a := TAU * i / 8.0
				w._blob(st, Vector3(sin(a) * 8.5, 0.6, cos(a) * 8.5), Vector3(0.5, 1.2 + (i % 2) * 0.8, 0.4), rock.lightened(0.12), 5, 3)
		"ruina":
			var c := rock.lightened(0.24)
			for i in 9:
				var x := -10.0 + i * 2.5
				var h := rng.randf_range(0.8, 5.0)
				_box(st, Vector3(x, h * 0.5, -11), Vector3(2.4, h, 1.0), c.darkened(rng.randf() * 0.12))
				boxes.append([Vector3(x, h * 0.5, -11), Vector3(2.4, h, 1.0), 0.0])
			for i in 5:
				for s in [-1, 1]:
					var h := rng.randf_range(1.2, 6.0)
					w_cone_at(Vector3(s * 7.0, 0, -8 + i * 4.5), 0.0, h, 0.75, 0.65, c, 8)
					boxes.append([Vector3(s * 7.0, h * 0.5, -8 + i * 4.5), Vector3(1.2, h, 1.2), 0.0])
			_box(st, Vector3(2.0, 0.6, 5), Vector3(6.5, 1.1, 1.1), c, 0.5, 0.06)
			_box(st, Vector3(0, 0.12, -1), Vector3(12, 0.24, 18), c.darkened(0.25))
			_box(st, Vector3(0, 0.6, -6.6), Vector3(1.4, 0.8, 0.9), Color(0.5, 0.3, 0.16, 0.8))
			_box(gl, Vector3(0, 0.75, -6.12), Vector3(0.3, 0.3, 0.1), Color(1.0, 0.8, 0.25))
			gl_used = true
		"arena":
			var c := rock.lightened(0.16)
			for i in 14:
				var a := TAU * i / 14.0
				var h := 7.0 if i % 2 == 0 else 3.4
				var at := Vector3(sin(a) * 25.0, 0, cos(a) * 25.0)
				w_cone_at(at, 0.0, h, 1.4, 1.1, c.darkened(0.1 * (i % 2)), 7)
				_box(st, at + Vector3(0, h + 0.3, 0), Vector3(3.0, 0.7, 3.0), c.lightened(0.1), a)
				boxes.append([at + Vector3(0, h * 0.5, 0), Vector3(2.2, h, 2.2), a])
				if i % 2 == 0:
					_box(gl, at + Vector3(0, h + 1.2, 0), Vector3(0.7, 1.1, 0.7), Color(1.0, 0.45, 0.12), a + 0.7)
			gl_used = true
			for i in 24:
				var a := TAU * i / 24.0
				_box(st, Vector3(sin(a) * 19.0, 0.07, cos(a) * 19.0), Vector3(4.4, 0.16, 1.0), c.darkened(0.22), a)
	st.generate_tangents() if false else null
	var rocks: Array = main.world.rec
	main.world.rec = null
	st.index()
	return {"rocks": rocks, "mesh": st.commit(), "glow": gl.commit() if gl_used else null, "boxes": boxes, "fires": fires}


func w_cone_at(at: Vector3, y0: float, y1: float, r0: float, r1: float, col: Color, sides: int) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := [Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(a) * r1, y1, sin(a) * r1), Vector3(cos(b) * r1, y1, sin(b) * r1), Vector3(cos(b) * r0, y0, sin(b) * r0)]
		var m := (a + b) * 0.5
		for t in [0, 2, 1, 0, 3, 2]:
			st.set_color(col)
			st.set_normal(Vector3(cos(m), 0.25, sin(m)).normalized())
			st.set_uv(Vector2(i, p[t].y) * 0.2)
			st.add_vertex(at + p[t])


# barraca de lona: duas águas com barriga, paus cruzados na frente e entrada aberta
func _tent(at: Vector3, yaw: float, col: Color, wood: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var w := 1.9
	var l := 2.3
	var h := 2.5
	var tri := func(p: Array, c: Color):
		var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		if n.y < 0.0:
			n = -n
		for q in p + [p[0], p[2], p[1]]:
			st.set_color(c)
			st.set_normal(b * n)
			st.set_uv(Vector2(q.x, q.z) * 0.3)
			st.add_vertex(at + b * q)
	for s in [-1.0, 1.0]:
		for k in 4:
			var z0 := lerpf(-l, l, k / 4.0)
			var z1 := lerpf(-l, l, (k + 1) / 4.0)
			var c: Color = col if k % 2 == 0 else col.lightened(0.14)
			var top0 := Vector3(0, h - 0.10 * sin(k / 4.0 * PI), z0)
			var top1 := Vector3(0, h - 0.10 * sin((k + 1) / 4.0 * PI), z1)
			var mid0 := Vector3(s * w * 0.46, h * 0.44, z0)
			var mid1 := Vector3(s * w * 0.46, h * 0.44, z1)
			var bot0 := Vector3(s * w, 0, z0)
			var bot1 := Vector3(s * w, 0, z1)
			tri.call([top0, top1, mid1], c)
			tri.call([top0, mid1, mid0], c)
			tri.call([mid0, mid1, bot1], c.darkened(0.06))
			tri.call([mid0, bot1, bot0], c.darkened(0.06))
		# fundo e abas da entrada
		tri.call([Vector3(0, h, -l), Vector3(s * w * 0.46, h * 0.44, -l), Vector3(0, 0, -l)], col.darkened(0.2))
		tri.call([Vector3(s * w * 0.46, h * 0.44, -l), Vector3(s * w, 0, -l), Vector3(0, 0, -l)], col.darkened(0.2))
		tri.call([Vector3(0, h, l), Vector3(s * w * 0.46, h * 0.44, l), Vector3(s * w * 0.62, 0, l + 0.35)], col.darkened(0.12))
		tri.call([Vector3(s * w * 0.46, h * 0.44, l), Vector3(s * w, 0, l), Vector3(s * w * 0.62, 0, l + 0.35)], col.darkened(0.12))
		for z in [-l, l]:
			_box(st, at + b * Vector3(s * w * 0.42, h * 0.56, z + 0.05 * signf(z)), Vector3(0.09, h * 1.28, 0.09), wood.darkened(0.2), yaw, 0.62 * s)
	_box(st, at + b * Vector3(0, h, 0), Vector3(0.1, 0.1, l * 2.3), wood.darkened(0.15), yaw)
	boxes.append([at + Vector3(0, 0.9, 0), Vector3(w * 1.3, 1.8, l * 1.6), yaw])


func _shrine(at: Vector3, k: float) -> void:
	var c: Color = main.world.data["rock"].lightened(0.3)
	w_cone_at(at, 0.0, 0.35, 4.2 * k, 3.9 * k, c.darkened(0.2), 10)
	w_cone_at(at, 0.35, 0.36, 3.9 * k, 0.0, c, 10)
	w_cone_at(at, 0.35, 5.2 * k, 0.95 * k, 0.35 * k, c.lightened(0.1), 4)
	w_cone_at(at, 5.6 * k, 6.5 * k, 0.0, 0.55 * k, c, 4)
	w_cone_at(at, 6.5 * k, 7.9 * k, 0.55 * k, 0.0, c, 4)
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		_box(gl, at + Vector3(sin(a) * 2.9 * k, 0.75, cos(a) * 2.9 * k), Vector3(0.35, 0.8, 0.35) * maxf(k, 0.7), Color(0.45, 0.95, 1.0), a)
	_box(gl, at + Vector3(0, 2.6 * k, 0), Vector3(0.95 * k, 1.5 * k, 0.95 * k), Color(0.4, 0.92, 1.0), PI * 0.25)
	gl_used = true
	boxes.append([at + Vector3(0, 2.0 * k, 0), Vector3(1.4 * k, 4.0 * k, 1.4 * k), 0.0])
