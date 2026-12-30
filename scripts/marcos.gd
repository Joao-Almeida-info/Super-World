extends RefCounted
# Lugares enormes que chamam de longe: estátuas colossais, arcos, ossada, navio encalhado, sino...
# Cada um guarda alguma coisa e tem nome. Ficam numa grade própria, por cima do mapa de sempre.
const CELL := 1000.0
const FAR := 1900.0
const S_PEDRA = preload("res://shaders/pedra.gdshader")
const S_QUEDA = preload("res://shaders/queda.gdshader")
# tipo -> [nomes por planeta]
const KIND := ["prato", "guardiao", "monge", "lutadora", "vigia", "arcos", "ossada", "navio", "sino", "torre", "caida", "circulo", "castelo", "castelo", "castelo"]
const NAMES := {
	"prato": "Os Dois do Prato", "guardiao": "O Guardião Emburrado", "monge": "O Monge que Dormiu", "lutadora": "A Campeã sem Nome",
	"vigia": "O Vigia", "arcos": "As Argolas do Gigante", "ossada": "A Ossada", "navio": "O Navio que Errou o Mar",
	"sino": "O Sino das Seis", "torre": "A Torre que Desistiu", "caida": "A Gigante Caída", "circulo": "A Roda de Pedra", "castelo": "O Castelo das Seis Varandas",
}
const LINE := {
	"prato": "Dizem que os dois brigaram trinta anos. Aí deu fome.",
	"guardiao": "Alguém deixou um guarda-chuva encostado no pé dele.",
	"monge": "Tem um ninho na cabeça. Ninguém tem coragem de tirar.",
	"lutadora": "A placa com o nome dela foi arrancada. Botaram flor no lugar.",
	"vigia": "Ele não olha para o nada. Olha para algum lugar.",
	"arcos": "Dá para passar voando. Dá para bater a cabeça também.",
	"ossada": "O que quer que fosse, era grande e estava com pressa.",
	"navio": "O mar mais perto fica longe. Ninguém toca no assunto.",
	"sino": "Toca sozinho às seis. A vila inteira finge que não ouve.",
	"torre": "Começou reta.",
	"caida": "Ela caiu olhando para o céu.",
	"circulo": "As pedras flutuam. O pessoal daqui já se acostumou.",
	"castelo": "O dono mandou fazer mais um andar cada vez que perdeu uma discussão.",
}
const FIRST := ["prato", "arcos", "monge", "lutadora", "guardiao"]
var places
const Jardins = preload("res://scripts/jardins.gd")
var stone := {}
var trimesh := {}


func pos_of(w, c: Vector2i) -> Vector2:
	var r := absi(hash(Vector3i(c.x * 3 + 1, w.planet * 11 + 5, c.y * 5 + 2)))
	return Vector2((c.x + 0.25) * CELL + float(r % 501) - 250.0, (c.y + 0.75) * CELL + float((r / 501) % 501) - 250.0)


func flat(w, p: Vector2, r: float) -> float:
	if not Jardins.em(w, p.x, p.y, 60.0).is_empty():
		return 500.0       # ali já tem um lago, um templo
	var h: float = w.height(p.x, p.y)
	var m := 0.0
	for k in 6:
		m = maxf(m, absf(w.height(p.x + cos(k * 1.047) * r, p.y + sin(k * 1.047) * r) - h))
	return m


var memo := {}

func at_cell(w, c: Vector2i) -> Dictionary:
	var key := Vector3i(c.x, c.y, w.planet)
	if memo.has(key):
		return memo[key]
	if memo.size() > 600:
		memo.clear()
	var out := {}
	var r := absi(hash(Vector3i(c.y * 7 + 3, w.planet * 13 + 1, c.x * 9 + 4)))
	var p := pos_of(w, c)
	var best := 1e9
	var bp := p
	for k in 7:
		var q := p + Vector2(cos(k * 0.9), sin(k * 0.9)) * k * 28.0
		var f := flat(w, q, 22.0)
		if f < best:
			best = f
			bp = q
	var h: float = w.height(bp.x, bp.y)
	var free: bool = bp.distance_to(w.spawn) > 700.0 and h > 5.0 and h < 220.0 and best < 14.0 and r % 100 < 88
	if free:
		var pc := Vector2i(int(floor(bp.x / w.POI)), int(floor(bp.y / w.POI)))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var o: Dictionary = w.place(pc + Vector2i(dx, dz))
				if not o.is_empty() and bp.distance_to(o["pos"]) < 130.0:
					free = false
	if free:
		out = {"kind": "marco", "tipo": KIND[r % KIND.size()], "pos": bp, "h": h, "id": "m%d:%d:%d" % [w.planet, c.x, c.y], "seed": r, "drop": best}
	memo[key] = out
	return out


# o primeiro de cada planeta fica à vista da vila
func first(w) -> Dictionary:
	var key := Vector3i(99999, 0, w.planet)
	if memo.has(key):
		return memo[key]
	var best := 1e9
	var bp: Vector2 = w.spawn + Vector2(0, -420)
	for k in 24:
		var q: Vector2 = w.spawn + Vector2(cos(k * 0.262), sin(k * 0.262)) * (380.0 + (k % 3) * 60.0)
		var h0: float = w.height(q.x, q.y)
		var f := flat(w, q, 24.0) + absf(h0 - w.spawn_h) * 0.15 + (50.0 if h0 < 5.0 else 0.0)
		if f < best:
			best = f
			bp = q
	var out := {"kind": "marco", "tipo": FIRST[w.planet], "pos": bp, "h": w.height(bp.x, bp.y), "id": "m%d:casa" % w.planet, "seed": 5, "drop": flat(w, bp, 24.0)}
	memo[key] = out
	return out


# e um castelo do outro lado, que dá para ver assim que se levanta voo
func second(w) -> Dictionary:
	var key := Vector3i(99998, 0, w.planet)
	if memo.has(key):
		return memo[key]
	var f0: Vector2 = first(w)["pos"]
	var best := 1e9
	var bp: Vector2 = w.spawn + Vector2(0, 640)
	for k in 30:
		var q: Vector2 = w.spawn + Vector2(cos(k * 0.21), sin(k * 0.21)) * (600.0 + (k % 3) * 70.0)
		if q.distance_to(f0) < 420.0:
			continue
		var h0: float = w.height(q.x, q.y)
		var f := flat(w, q, 30.0) + (60.0 if h0 < 5.0 else 0.0)
		if f < best:
			best = f
			bp = q
	var out := {"kind": "marco", "tipo": "castelo", "pos": bp, "h": w.height(bp.x, bp.y), "id": "m%d:castelo" % w.planet, "seed": 9, "drop": flat(w, bp, 24.0)}
	memo[key] = out
	return out


func wanted(w, a: Vector2, far: float) -> Array:
	var out: Array = []
	var s := second(w)
	if a.distance_to(s["pos"]) < far:
		out.append(s)
	var f := first(w)
	if a.distance_to(f["pos"]) < far:
		out.append(f)
	var c := Vector2i(int(floor(a.x / CELL)), int(floor(a.y / CELL)))
	out.append_array(Jardins.perto(w, a, far))
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var m := at_cell(w, c + Vector2i(dx, dz))
			if not m.is_empty() and a.distance_to(m["pos"]) < far:
				out.append(m)
	return out


# chegou perto pela primeira vez: o lugar diz o nome
func arrive(a: Vector2) -> void:
	var main = places.main
	if not main.started or main.testing or main.talking or main.watching:
		return
	for k in places.live:
		var n: Node3D = places.live[k]
		var d: Dictionary = n.get_meta("data")
		if d["kind"] != "marco" or main.progress.n.has("v_" + d["id"]) or a.distance_to(d["pos"]) > 75.0:
			continue
		main.progress.n["v_" + d["id"]] = 1
		main.aventura.add("marcos")
		main._gain(60 + 25 * main.world.planet)
		main.fx.sound("quest", 0.8, -2.0)
		main._msg("%s\n%s" % [nome(d["tipo"]).to_upper(), LINE.get(d["tipo"], Jardins.FALAS.get(d["tipo"], ""))], 6.0)
		main.progress.save()
		return


func nome(t: String) -> String:
	return NAMES.get(t, Jardins.NOMES.get(t, ""))


func _stone(w) -> ShaderMaterial:
	if not stone.has(w.planet):
		var m := ShaderMaterial.new()
		m.shader = S_PEDRA
		m.set_shader_parameter("grain", w.ground_mat.get_shader_parameter("grain"))
		m.set_shader_parameter("color", (w.data["rock"] as Color).lerp(Color(0.78, 0.75, 0.70), 0.62))
		m.set_shader_parameter("moss", [Color(0.32, 0.50, 0.22), Color(0.78, 0.46, 0.28), Color(0.93, 0.96, 1.0), Color(0.24, 0.52, 0.42), Color(0.42, 0.24, 0.58)][w.planet])
		stone[w.planet] = m
	return stone[w.planet]


func colossus(n: Node3D, who: String, at: Vector3, k: float, yaw: float, turn := Basis()) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://models/estatuas/%s.res" % who)
	mi.material_override = _stone(places.main.world)
	mi.transform = Transform3D(Basis(Vector3.UP, yaw) * turn * Basis().scaled(Vector3.ONE * k), at)
	n.add_child(mi)
	# dá para pousar no ombro, na cabeça e na mão
	var key := "%s:%.1f" % [who, k]
	if not trimesh.has(key):
		var f: PackedVector3Array = mi.mesh.get_faces()
		for i in f.size():
			f[i] *= k
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(f)
		trimesh[key] = s
	var cs := CollisionShape3D.new()
	cs.shape = trimesh[key]
	cs.transform = Transform3D(mi.transform.basis.orthonormalized(), at)
	n.get_node("corpo").add_child(cs)


func _water(n: Node3D, mesh: Mesh, at: Vector3, lying: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = S_QUEDA
	m.set_shader_parameter("grain", places.main.world.ground_mat.get_shader_parameter("grain"))
	m.set_shader_parameter("agua", load("res://texturas/agua_cai.res"))
	m.set_shader_parameter("flat_water", 1.0 if lying else 0.0)
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not lying:
		mi.add_to_group("queda")
	n.add_child(mi)


# pedestal com degraus que desce fundo no chão: serve em ladeira
func _base(at: Vector3, r: float, h: float, col: Color, sides := 8) -> void:
	places.w_cone_at(at, -26.0, h * 0.45, r * 1.25, r * 1.25, col.darkened(0.12), sides)
	places.w_cone_at(at, h * 0.45, h * 0.46, r * 1.25, 0.0, col, sides)
	places.w_cone_at(at, h * 0.45, h, r, r * 0.96, col.lightened(0.05), sides)
	places.w_cone_at(at, h, h + 0.01, r * 0.96, 0.0, col.lightened(0.12), sides)
	places.boxes.append([at + Vector3(0, h * 0.225 - 6.0, 0), Vector3(r * 2.1, h * 0.45 + 12.0, r * 2.1), 0.0])
	places.boxes.append([at + Vector3(0, h * 0.5, 0), Vector3(r * 1.7, h, r * 1.7), 0.0])


# a malha e a colisão do castelo saem uma vez por planeta, junto com o carregamento
func _castelo() -> String:
	var key := "castelo%d" % places.main.world.planet
	if not trimesh.has(key):
		var am: ArrayMesh = places.main.serra.castle()
		trimesh[key] = [am, am.create_trimesh_shape()]
		trimesh[key][1].backface_collision = true
	return key


func build(pl: Dictionary) -> Node3D:
	var main = places.main
	var w = main.world
	var n := Node3D.new()
	n.position = Vector3(pl["pos"].x - w.ox, pl["h"], pl["pos"].y - w.oz)
	n.set_meta("pos", pl["pos"])
	n.set_meta("data", pl)
	n.set_meta("use", [])
	n.set_meta("far", FAR + 200.0)
	main.add_child(n)
	var body := StaticBody3D.new()
	body.name = "corpo"
	n.add_child(body)
	var perto: bool = places.live.is_empty() or pl["pos"].distance_to(w.to_abs(main.player.global_position)) < 160.0
	if pl.has("sitio"):
		var obra := Jardins.new()
		n.set_meta("obra", obra)      # alguém precisa segurar a obra enquanto ela espera: solta, ela sumia na primeira pausa e o lugar ficava vazio
		obra.ergue(self, n, body, pl, not perto)
	else:
		_ergue(n, body, pl, not perto)
	return n


# erguer um marco inteiro num quadro só dava um tranco no voo: visto de longe, ele sobe em pedaços de poucos milésimos
var conta := 0
func _cheio(aos_poucos: bool) -> bool:
	return aos_poucos and Time.get_ticks_usec() - conta > 1200


func _pausa(n: Node3D) -> bool:
	# outra obra pode usar a mesma bancada enquanto esta espera: guarda as ferramentas e pega de volta
	var g := [places.st, places.gl, places.gl_used, places.boxes]
	await places.main.get_tree().process_frame
	if not is_instance_valid(n) or n.is_queued_for_deletion() or not n.is_inside_tree() or n.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	places.st = g[0]
	places.gl = g[1]
	places.gl_used = g[2]
	places.boxes = g[3]
	places.main.world.rec = null
	conta = Time.get_ticks_usec()
	return true


func _ergue(n: Node3D, body: StaticBody3D, pl: Dictionary, aos_poucos: bool) -> void:
	var main = places.main
	var w = main.world
	conta = Time.get_ticks_usec()
	places._begin_mesh()
	var col := Color((w.data["rock"] as Color).lightened(0.22), 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = pl["seed"]
	var yaw := rng.randf() * TAU
	var chest := Vector3(0, 0, 7)
	match pl["tipo"]:
		"prato":
			var k := 27.0
			# as mãos dos dois se encontram embaixo do prato
			for s in [-1.0, 1.0]:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				_base(Vector3(0, 0, s * 19.5), 9.0, 5.0 if s < 0.0 else 8.8, col)
				colossus(n, "prato_ele" if s < 0.0 else "prato_ela", Vector3(0, 5.5 if s < 0.0 else 9.3, s * 19.5), k if s < 0.0 else k * 1.0, PI if s < 0.0 else 0.0)
			places.w_cone_at(Vector3(0, 59.0, 0), 0.0, 3.6, 4.5, 11.0, col.lightened(0.10), 22)
			places.w_cone_at(Vector3(0, 59.0, 0), 3.6, 4.2, 11.0, 11.6, col.lightened(0.18), 22)
			places.boxes.append([Vector3(0, 61.0, 0), Vector3(17, 3.6, 17), 0.0])
			var d := CylinderMesh.new()
			d.top_radius = 10.8
			d.bottom_radius = 10.8
			d.height = 0.1
			_water(n, _disc(10.9), Vector3(0, 62.9, 0), true)
			_water(n, _fall(11.7, 63.0, 0.42), Vector3.ZERO, false)
			_water(n, _disc(15.5), Vector3(0, 0.7, 0), true)
			for i in 26:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				var a := TAU * i / 26.0
				w._blob(places.st, Vector3(sin(a) * 15.6, 0.3, cos(a) * 15.6), Vector3(1.8, 1.0 + (i % 3) * 0.4, 1.7), col.darkened(0.08 * (i % 3)), 6, 3)
			chest = Vector3(13.0, 0.0, 13.0)
		"guardiao", "lutadora", "vigia", "monge":
			var t: String = pl["tipo"]
			var k: float = {"guardiao": 24.0, "lutadora": 25.0, "vigia": 26.0, "monge": 32.0}[t]
			_base(Vector3.ZERO, 11.0 if t != "monge" else 20.0, 5.0, col)
			if t == "vigia":
				# olha para o marco mais perto
				var c := Vector2i(int(floor(pl["pos"].x / CELL)), int(floor(pl["pos"].y / CELL)))
				var bd := 1e9
				for dz in range(-1, 2):
					for dx in range(-1, 2):
						var o := at_cell(w, c + Vector2i(dx, dz))
						if not o.is_empty() and o["id"] != pl["id"] and pl["pos"].distance_to(o["pos"]) < bd:
							bd = pl["pos"].distance_to(o["pos"])
							var v: Vector2 = o["pos"] - pl["pos"]
							yaw = atan2(-v.x, -v.y)
			colossus(n, t, Vector3(0, 5.0 + 0.018 * k, 0), k, yaw)
			for i in 4:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				# tochas no pedestal
				var a := yaw + TAU * (i + 0.5) / 4.0
				var q := Vector3(sin(a), 0, cos(a)) * (13.5 if t != "monge" else 24.0)
				places.w_cone_at(q, -8.0, 4.6, 0.9, 0.7, col, 7)
				places.w_cone_at(q, 4.6, 5.4, 0.7, 1.3, col.lightened(0.1), 7)
				places._box(places.gl, q + Vector3(0, 5.9, 0), Vector3(1.0, 1.2, 1.0), Color(1.0, 0.62, 0.22), 0.7)
			places.gl_used = true
			chest = Vector3(-sin(yaw), 0, -cos(yaw)) * (15.5 if t != "monge" else 27.0)
		"caida":
			colossus(n, "lutadora", Vector3(0, 3.4, 18), 25.0, yaw, Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, 0.25))
			_base(Vector3(-sin(yaw), 0, -cos(yaw)) * -12.0 + Vector3(0, 0, 18), 9.0, 4.0, col)
			chest = Vector3(9, 0, 9)
		"arcos":
			var b := Basis(Vector3.UP, yaw)
			for q in 4:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				var z := (q - 1.5) * 34.0
				var r := 23.0 - q * 2.2
				var gap := 17 if q % 2 == 1 else 99
				for i in 22:
					if _cheio(aos_poucos) and not await _pausa(n):
						return
					if i in [gap, gap + 1]:
						continue
					var a := TAU * i / 22.0
					places._box(places.st, b * Vector3(cos(a) * r, 16.0 + sin(a) * r, z), Vector3(TAU * r / 21.0, 3.4, 4.2), col.darkened(0.07 * (i % 3)), yaw, a + PI * 0.5)
					if i % 3 == 0 or absf(sin(a)) < 0.5:
						places.boxes.append([b * Vector3(cos(a) * r, 16.0 + sin(a) * r, z), Vector3(4.0, 5.0, 4.0), yaw])
				places._box(places.gl, b * Vector3(0, 16.0 + r - 2.4, z), Vector3(1.4, 1.4, 1.4), Color(0.5, 0.95, 1.0), yaw + 0.78)
			places.gl_used = true
			n.set_meta("arcos", [yaw, 34.0])
		"ossada":
			var bone := Color(0.86, 0.82, 0.70, 0.4)
			var b := Basis(Vector3.UP, yaw)
			for i in 15:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				var z := -30.0 + i * 4.2
				var y := 9.0 + sin(i * 0.22) * 5.0 - i * 0.35
				w._blob(places.st, b * Vector3(0, y, z), Vector3(1.7, 1.5, 1.9), bone.darkened(0.06 * (i % 2)), 7, 4)
				places._box(places.st, b * Vector3(0, y + 2.0, z), Vector3(0.7, 2.6, 1.2), bone, yaw)
				if i > 1 and i < 11:
					var rr := 9.5 * sin((i + 0.5) / 12.0 * PI)
					for s in [-1.0, 1.0]:
						var last := Vector3(0, y, z)
						for q in 6:
							var a := (q + 1) / 6.0 * 2.5
							var np := Vector3(s * sin(a) * rr, y - (1.0 - cos(a)) * y * 0.56, z + q * 0.35)
							_limb(b * last, b * np, 0.85 - q * 0.10, bone.darkened(0.04 * (q % 2)))
							last = np
					places.boxes.append([b * Vector3(rr * 0.95, y * 0.4, z), Vector3(1.6, y * 0.8, 1.8), yaw])
					places.boxes.append([b * Vector3(-rr * 0.95, y * 0.4, z), Vector3(1.6, y * 0.8, 1.8), yaw])
			# crânio
			var hc := b * Vector3(0, 6.0, -40.0)
			w._blob(places.st, hc, Vector3(6.4, 5.4, 7.6), bone, 10, 6)
			w._blob(places.st, hc + b * Vector3(0, -2.0, -7.5), Vector3(4.2, 2.8, 6.0), bone.darkened(0.05), 8, 5)
			for s in [-1.0, 1.0]:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				w._blob(places.st, hc + b * Vector3(s * 3.4, 1.2, -5.2), Vector3(1.7, 1.8, 1.6), Color(0.14, 0.11, 0.13), 7, 4)
				_limb(hc + b * Vector3(s * 4.0, 4.0, 1.0), hc + b * Vector3(s * 10.0, 11.0, 5.0), 1.3, bone)
				_limb(hc + b * Vector3(s * 10.0, 11.0, 5.0), hc + b * Vector3(s * 9.0, 17.0, 1.0), 0.8, bone.lightened(0.05))
			for q in 7:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				places._box(places.st, hc + b * Vector3(-3.0 + q, -4.4, -12.0 + absf(q - 3.0) * 0.6), Vector3(0.6, 1.8, 0.6), bone.lightened(0.05), yaw)
			places.boxes.append([hc, Vector3(11, 9, 13), yaw])
			chest = b * Vector3(0, 0, -20)
		"navio":
			var wood := Color(0.46, 0.33, 0.24, 0.8)
			var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, 0.20) * Basis(Vector3.RIGHT, -0.10)
			var last: Array = []
			for i in 13:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				var t := i / 12.0
				var wd := 7.5 * sqrt(maxf(0.0, sin(clampf(t * 0.86 + 0.14, 0.0, 1.0) * PI))) + 0.15
				var keel := 1.0 + pow(absf(t - 0.55) * 2.0, 2.4) * 4.0
				var top := 10.0 + pow(absf(t - 0.5) * 2.0, 2.0) * 4.5
				var z := -26.0 + t * 52.0
				last.append([Vector3(-wd, top, z), Vector3(-wd * 0.86, lerpf(keel, top, 0.45), z), Vector3(0, keel, z), Vector3(wd * 0.86, lerpf(keel, top, 0.45), z), Vector3(wd, top, z)])
			for i in 12:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				for q in 4:
					if _cheio(aos_poucos) and not await _pausa(n):
						return
					# rombo no casco
					if i in [5, 6] and q == 0:
						continue
					_quad(b * last[i][q], b * last[i + 1][q], b * last[i + 1][q + 1], b * last[i][q + 1], wood.darkened(0.10 * ((i + q) % 3)))
				_quad(b * (last[i][0] - Vector3(0, 1.6, 0)), b * (last[i + 1][0] - Vector3(0, 1.6, 0)), b * (last[i + 1][4] - Vector3(0, 1.6, 0)), b * (last[i][4] - Vector3(0, 1.6, 0)), wood.lightened(0.16 if i % 2 == 0 else 0.10))
			for q in 5:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				places.boxes.append([b * Vector3(0, 6.0, -20 + q * 10.0), Vector3(12, 7.0, 10), yaw])
			for q in [[-12.0, 26.0], [6.0, 32.0]]:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				_limb(b * Vector3(0, 8, q[0]), b * Vector3(0, q[1] + 8.0, q[0]), 0.8, wood.lightened(0.08))
				_limb(b * Vector3(-9, q[1] - 2.0, q[0]), b * Vector3(9, q[1] - 2.0, q[0]), 0.45, wood)
				for s in 4:
					if _cheio(aos_poucos) and not await _pausa(n):
						return
					# vela rasgada
					var x0 := -8.0 + s * 4.0
					var lo: float = [9.0, 15.0, 7.0, 13.0][s] + 5.0
					_quad(b * Vector3(x0, q[1] - 2.0, q[0]), b * Vector3(x0 + 3.9, q[1] - 2.0, q[0]), b * Vector3(x0 + 3.6, lo + 3.0, q[0] + 2.2), b * Vector3(x0 + 0.3, lo, q[0] + 2.6), Color(0.88, 0.82, 0.70).darkened(0.06 * s))
			chest = Vector3(-cos(yaw), 0, sin(yaw)) * 13.0
		"sino":
			var red := Color(0.62, 0.23, 0.18, 0.8)
			var b := Basis(Vector3.UP, yaw)
			for s in [-1.0, 1.0]:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				_limb(b * Vector3(s * 13.0, -14.0, 0), b * Vector3(s * 11.2, 30.0, 0), 2.0, red)
				_base(b * Vector3(s * 12.8, 0, 0), 3.4, 2.4, col)
				places.boxes.append([b * Vector3(s * 12.2, 14.0, 0), Vector3(3.2, 32.0, 3.2), yaw])
			places._box(places.st, b * Vector3(0, 24.0, 0), Vector3(27.0, 1.8, 1.8), red, yaw)
			for i in 9:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				var x := -18.0 + i * 4.5
				places._box(places.st, b * Vector3(x, 31.0 + pow(absf(x) / 18.0, 2.4) * 3.2, 0), Vector3(4.9, 2.0, 3.6), Color(0.30, 0.27, 0.30, 0.7), yaw, signf(x) * pow(absf(x) / 18.0, 1.4) * 0.30)
			_bell(Vector3(0, 11.0, 0), Color(0.62, 0.50, 0.24))
			_limb(Vector3(0, 21.0, 0), Vector3(0, 24.0, 0), 0.4, Color(0.2, 0.18, 0.18))
			places.boxes.append([Vector3(0, 15.5, 0), Vector3(7.0, 9.0, 7.0), 0.0])
			places._use(n, Vector3(0, 0, 0), {"kind": "sino", "label": "Tocar o sino", "id": pl["id"], "r": 4.0})
			chest = b * Vector3(0, 0, -11.0)
		"castelo":
			var sr = main.serra
			var key := _castelo()
			var mi := MeshInstance3D.new()
			mi.mesh = trimesh[key][0]
			mi.material_override = sr.mat_wood()
			mi.rotation.y = yaw
			n.add_child(mi)
			var cs := CollisionShape3D.new()
			cs.shape = trimesh[key][1]
			cs.rotation.y = yaw
			body.add_child(cs)
			chest = Vector3(0, sr.castle_top(), 0)
		"torre":
			var c := Vector3.ZERO
			var brick := Color(0.74, 0.66, 0.55, 0.6)
			for i in 11:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				var r := 7.0 - i * 0.32
				var o := Vector3(pow(i / 10.0, 1.8) * 13.0, 0, 0)
				places.w_cone_at(Basis(Vector3.UP, yaw) * o, -20.0 if i == 0 else i * 5.0, (i + 1) * 5.0 - 0.6, r, r - 0.2, brick.darkened(0.06 * (i % 2)), 12)
				places.w_cone_at(Basis(Vector3.UP, yaw) * o, (i + 1) * 5.0 - 0.6, (i + 1) * 5.0, r + 0.8, r + 0.8, brick.lightened(0.10), 12)
				places.boxes.append([Basis(Vector3.UP, yaw) * o + Vector3(0, i * 5.0 + 2.5, 0), Vector3(r * 1.7, 5.0, r * 1.7), yaw])
				c = Basis(Vector3.UP, yaw) * o + Vector3(0, (i + 1) * 5.0, 0)
				for q in 5:
					if _cheio(aos_poucos) and not await _pausa(n):
						return
					var a := TAU * q / 5.0 + i
					places._box(places.gl if (q + i) % 3 == 0 else places.st, Basis(Vector3.UP, yaw) * o + Vector3(sin(a) * (r - 0.15), i * 5.0 + 2.4, cos(a) * (r - 0.15)), Vector3(1.1, 1.8, 0.5), Color(1.0, 0.80, 0.42) if (q + i) % 3 == 0 else Color(0.20, 0.17, 0.20), a)
			places.gl_used = true
			places.w_cone_at(c, 0.0, 0.02, 4.4, 0.0, brick.lightened(0.15), 12)
			chest = c + Vector3(0, 0.1, 0)
		"circulo":
			for i in 11:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				var a := TAU * i / 11.0
				var h := 9.0 + (i * 5 % 4) * 2.4
				w._blob(places.st, Vector3(sin(a) * 20.0, h * 0.4, cos(a) * 20.0), Vector3(2.4, h * 0.62, 1.8), col.darkened(0.06 * (i % 3)), 6, 4)
				places.boxes.append([Vector3(sin(a) * 20.0, h * 0.4, cos(a) * 20.0), Vector3(3.6, h, 2.8), a])
				if i % 2 == 0:
					places._box(places.gl, Vector3(sin(a) * 18.4, 4.0, cos(a) * 18.4), Vector3(0.5, 2.2, 0.3), Color(0.55, 0.95, 1.0), a)
			for i in 9:
				if _cheio(aos_poucos) and not await _pausa(n):
					return
				# as que flutuam
				var a := i * 2.4
				w._blob(places.st, Vector3(sin(a) * (4.0 + i * 0.7), 9.0 + i * 3.4, cos(a) * (4.0 + i * 0.7)), Vector3(2.6 - i * 0.12, 1.5, 2.2), col.lightened(0.06 * (i % 3)), 7, 4)
				places.boxes.append([Vector3(sin(a) * (4.0 + i * 0.7), 9.0 + i * 3.4, cos(a) * (4.0 + i * 0.7)), Vector3(3.6, 2.2, 3.2), a])
			places.gl_used = true
	# o que ele guarda
	places._box(places.st, chest + Vector3(0, 0.42, 0), Vector3(1.4, 0.8, 0.9), Color(0.5, 0.33, 0.2, 0.8), yaw)
	places._box(places.st, chest + Vector3(0, 0.42, 0), Vector3(1.46, 0.16, 0.96), Color(0.86, 0.66, 0.22), yaw)
	places._use(n, chest, {"kind": "bau", "label": "Abrir baú", "id": pl["id"]})
	if aos_poucos and not await _pausa(n):
		return
	places._end_mesh(n, body)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var st: SurfaceTool = places.st
	var n := (c - a).cross(b - a).normalized()
	for side in 2:
		for q in ([a, b, c, a, c, d] if side == 0 else [a, c, b, a, d, c]):
			st.set_color(col)
			st.set_normal(n if side == 0 else -n)
			st.set_uv(Vector2(q.x + q.z, q.y) * 0.1)
			st.add_vertex(q)


func _limb(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var st: SurfaceTool = places.st
	var d := (b - a).normalized()
	var x := d.cross(Vector3(0.1, 0.2, 1.0)).normalized()
	var y := d.cross(x)
	for i in 6:
		var p := (x * cos(TAU * i / 6.0) + y * sin(TAU * i / 6.0))
		var q := (x * cos(TAU * (i + 1) / 6.0) + y * sin(TAU * (i + 1) / 6.0))
		var v := [a + p * r, b + p * r * 0.86, b + q * r * 0.86, a + p * r, b + q * r * 0.86, a + q * r]
		var n := (p + q).normalized()
		var flip: bool = (v[1] - v[0]).cross(v[2] - v[0]).dot(n) > 0.0
		for t in ([0, 1, 2, 3, 4, 5] if not flip else [0, 2, 1, 3, 5, 4]):
			st.set_color(col)
			st.set_normal(n)
			st.set_uv(Vector2(i * 0.3, v[t].y * 0.1))
			st.add_vertex(v[t])


func _bell(at: Vector3, col: Color) -> void:
	var prof := [[3.6, 0.0], [3.3, 1.2], [2.9, 4.5], [2.5, 7.4], [1.6, 9.2], [0.3, 10.0]]
	for i in prof.size() - 1:
		places.w_cone_at(at, prof[i][1], prof[i + 1][1], prof[i][0], prof[i + 1][0], col.lightened(0.05 * (i % 2)), 16)
	places.w_cone_at(at, 1.1, 1.7, 3.45, 3.45, col.lightened(0.2), 16)


func _disc(r: float) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 28:
		for q in [Vector2.ZERO, Vector2(cos(TAU * i / 28.0), sin(TAU * i / 28.0)), Vector2(cos(TAU * (i + 1) / 28.0), sin(TAU * (i + 1) / 28.0))]:
			s.set_uv(q * 0.5 + Vector2(0.5, 0.5))
			s.set_normal(Vector3.UP)
			s.add_vertex(Vector3(q.x * r, 0, q.y * r))
	s.index()
	return s.commit()


# cortina d'água dos dois lados do prato (deixa livre onde estão os gigantes)
func _fall(r: float, h: float, wide: float) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [0.0, PI]:
		for i in 10:
			for j in 6:
				var v := []
				for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
					var a: float = side + lerpf(-wide * PI * 0.5, wide * PI * 0.5, (i + q[0]) / 10.0)
					var t: float = (j + q[1]) / 6.0
					s.set_uv(Vector2((i + q[0]) / 10.0, t))
					s.set_normal(Vector3(cos(a), 0, sin(a)))
					var rr := r + t * (1.0 - t) * 5.0 + t * 1.5
					s.add_vertex(Vector3(cos(a) * rr, h * (1.0 - t), sin(a) * rr))
	s.index()
	return s.commit()
