extends SceneTree
# O QUE ATRAVESSA O QUÊ. Não confia em foto: joga de verdade com cada espada e, em todo quadro, procura reta de dentro da
# bainha, da lâmina e da perna furando a malha do pano. Diz quantos quadros furaram em cada movimento.
# ROUPA=manto (padrão), capa ou ombro. ESPADAS=geada,nanquim... (vazio: todas). FILME=pasta guarda fotos de cada movimento (sem --headless).
# XDG_DATA_HOME=$(mktemp -d) godot --headless --fixed-fps 30 --path . -s tools/atravessa.gd
const MOVE := [["parado", 50], ["vira", 30], ["anda", 60], ["corre", 60], ["freia", 30], ["pula", 45], ["saca", 30], ["guarda_alta", 40], ["anda_armado", 50], ["corre_armado", 50], ["corta", 90], ["guarda", 30], ["senta", 50], ["voa", 90]]
var main
var f := 0
var lista: Array = []
var qual := -1
var m := 0
var t := 0
var soma := {}
var total := {}
var pior := {}
var cam: Camera3D
var fatias := {}
var onde := {}


class Ultimo extends Node:
	var faz: Callable
	func _process(_d: float) -> void:
		faz.call()


func _cr(x: float) -> Array:
	return [(-x + 2 * x * x - x * x * x) * 0.5, (2 - 5 * x * x + 3 * x * x * x) * 0.5, (x + 4 * x * x - 3 * x * x * x) * 0.5, (x * x * x - x * x) * 0.5]


# a mesma superfície que a placa de vídeo desenha, em triângulos
func _pano(x, y0: float) -> Array:
	var gw: int = x.gw
	var gh: int = x.gh
	var nx := (gw - 1) * 3
	var ny := (gh - 1) * 3
	var P := []
	for b in ny + 1:
		var fy := maxf(y0, float(b) / 3.0)
		var j := mini(int(fy), gh - 2)
		var wy := _cr(fy - j)
		for a in nx + 1:
			var fx := float(a) / 3.0
			var i := mini(int(fx), gw - 2)
			var wx := _cr(fx - i)
			var p := Vector3.ZERO
			for v in 4:
				for u in 4:
					p += x.q[clampi(j + v - 1, 0, gh - 1) * gw + clampi(i + u - 1, 0, gw - 1)] * (wx[u] * wy[v])
			P.append(p)
	return [P, nx + 1, ny + 1]


func _fura(S: Array, a: Vector3, b: Vector3) -> bool:
	var P: Array = S[0]
	var n: int = S[1]
	var c := (a + b) * 0.5
	var r := a.distance_to(b) * 0.5 + 0.16
	for y in S[2] - 1:
		for x in n - 1:
			var k: int = y * n + x
			if (P[k] as Vector3).distance_squared_to(c) > r * r:
				continue
			if Geometry3D.segment_intersects_triangle(a, b, P[k], P[k + 1], P[k + n]) != null or Geometry3D.segment_intersects_triangle(a, b, P[k + 1], P[k + n + 1], P[k + n]) != null:
				return true
	return false


# uma peça comprida vira fatias ao longo de z: o meio e a largura de cada uma
func _fatia(no: Node3D) -> Array:
	var id := no.get_instance_id()
	if fatias.has(id):
		return fatias[id]
	var V := PackedVector3Array()
	for mi in [no] + no.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D and mi.mesh:
			var X: Transform3D = no.global_transform.affine_inverse() * mi.global_transform if mi != no else Transform3D()
			for s in mi.mesh.get_surface_count():
				for v in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					V.append(X * v)
	var lo := INF
	var hi := -INF
	for v in V:
		lo = minf(lo, v.z)
		hi = maxf(hi, v.z)
	var r := []
	for i in 13:
		var z := lerpf(lo, hi, i / 12.0)
		var bb := AABB()
		var ha := false
		for v in V:
			if absf(v.z - z) < (hi - lo) / 22.0:
				bb = bb.expand(v) if ha else AABB(v, Vector3.ZERO)
				ha = true
		if ha:
			var ce := bb.get_center()
			ce.z = z
			r.append([ce, bb.size * 0.5])
	fatias[id] = r
	return r


func _peca(S: Array, no: Node3D, o: Vector3) -> int:
	var l := _fatia(no)
	var n := 0
	for i in l.size() - 1:
		for q in [Vector2.ZERO, Vector2(0.9, 0), Vector2(-0.9, 0), Vector2(0, 0.9), Vector2(0, -0.9)]:
			var a: Vector3 = no.global_transform * (l[i][0] + Vector3(l[i][1].x * q.x, l[i][1].y * q.y, 0)) - o
			var b: Vector3 = no.global_transform * (l[i + 1][0] + Vector3(l[i + 1][1].x * q.x, l[i + 1][1].y * q.y, 0)) - o
			if _fura(S, a, b):
				n += 1
				onde[i] = onde.get(i, 0) + 1
				break
	return n


func _conta(k: String, sim: int) -> void:
	total[k] = total.get(k, 0) + 1
	if sim > 0:
		soma[k] = soma.get(k, 0) + 1
		var c := k.get_slice("|", 0)
		if sim > pior.get(c, [0])[0]:
			pior[c] = [sim, k]
			pass


# FILME=pasta: a câmera segue de lado, de trás e de frente, e guarda um quadro a cada seis
func _filma(nome: String) -> void:
	var P = main.player
	for c in main.get_children():
		if c is CanvasLayer:
			c.visible = false
	var B: Basis = P.global_transform.basis.orthonormalized()
	var ce: Vector3 = P.global_position + Vector3(0, 0.95, 0)
	var de: Vector3 = [Vector3(-3.4, 0.5, 1.2), Vector3(-0.8, 0.6, 3.5), Vector3(-2.2, 0.4, -2.8)][(t / 6) % 3]
	cam.look_at_from_position(ce + B * de, ce)
	cam.make_current()
	guarda = "%s/%s_%s_%03d.png" % [OS.get_environment("FILME"), lista[qual], nome, t]      # a foto sai no quadro que vem, do jeito que foi desenhado


var guarda := ""
func _process(_d: float) -> bool:
	f += 1
	if guarda != "":
		root.get_texture().get_image().save_png(guarda)
		guarda = ""
	if f == 1:
		var fl := FileAccess.open("user://progresso.json", FileAccess.WRITE)
		fl.store_string(JSON.stringify({"level": 40, "chapter": 0, "step": 3, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}}))
		fl.close()
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
		var o := Ultimo.new()
		o.process_priority = 9999
		o.faz = _mede
		root.add_child(o)
		return false
	if f == 20:
		main.intro.stop()
		main._begin(false)
		main.testing = false
	if f < 60:
		return false
	var P = main.player
	main.fight_wait = 99.0
	main.world.clock = 0.42
	P.stamina = P.max_stamina
	P.ki = P.max_ki
	if f == 60:
		var K = load("res://scripts/look.gd")
		var d: Dictionary = K.full(K.preset("Humano"))
		match OS.get_environment("ROUPA"):
			"capa": d["acc"] = K.ACCS.find("Capa curta")
			"ombro": d["acc"] = K.ACCS.find("Manto de um ombro")
			_: d["acess"] = K.ACESS.find("Capuz")
		if OS.get_environment("BAIXO") != "":
			d["base"] = 1
			d["auto"] = 0
			d["baixo"] = int(OS.get_environment("BAIXO"))
		P.set_look(d)
		main.travel(main.world.spawn + Vector2(-90, -60))
		lista = Array(OS.get_environment("ESPADAS").split(",")) if OS.get_environment("ESPADAS") != "" else load("res://scripts/espadas.gd").L.keys()
		main.progress.espadas = lista.duplicate()
		cam = Camera3D.new()
		cam.fov = 42
		root.add_child(cam)
		return false
	if f < 90:
		return false
	if qual < 0 or m >= MOVE.size():
		qual += 1
		m = 0
		t = 0
		if qual >= lista.size():
			_fim()
			return true
		P.armado = false
		P.flying = false
		P.action = ""
		main.progress.n["lamina"] = 0
		main.progress.espada = lista[qual]
		if P.prancha == null:
			P._ganha_espada()
		P.prancha.veste(lista[qual])
		P.prancha.longe = false
	var nome: String = MOVE[m][0]
	if t == 0:
		main.joy_vec = {"anda": Vector2(0, -0.45), "vira": Vector2(0.3, 0.35), "corre": Vector2(0, -1), "anda_armado": Vector2(0.2, -0.45), "corre_armado": Vector2(0, -1)}.get(nome, Vector2.ZERO)
		match nome:
			"pula": P.on_button("jump")
			"saca", "guarda":
				main.progress.n["lamina"] = 0 if nome == "saca" else 1
				P.armado = nome == "saca"
				main.progress.n["lamina"] = 1 if nome == "saca" else 0
				P.play(P.lam_nome(nome), 1.0, true, 0.08)
			"senta": P.play("p/senta", 1.0, true, 0.3)
			"voa":
				P.play("p/idle", 1.0, true, 0.1)
				P.on_button("fly")
	if nome == "senta":
		P.play("p/senta", 1.0, false, 0.3)
	if nome == "corta" and t % 11 == 0:
		P.on_button("atk")
	t += 1
	if t >= MOVE[m][1]:
		t = 0
		m += 1
	return false


# na hora de desenhar: o corpo, o pano e a espada já chegaram no lugar deste quadro
func _mede() -> void:
	if f < 90 or qual < 0 or qual >= lista.size() or m >= MOVE.size():
		return
	var P = main.player
	var nome: String = MOVE[m][0]
	if OS.get_environment("FILME") != "" and t % 6 == 5:
		_filma(nome)
	if t > 8 or nome in ["saca", "guarda", "corta"]:
		var o: Vector3 = P.global_position
		for x in P.panos:
			if OS.get_environment("DENOVO") != "":
				x._separa()
			var S := _pano(x, 0.7)
			var c := 0
			for q in P.prancha.casas:
				c += _peca(S, q, o)
			_conta("%s|%s|bainha" % [lista[qual], nome], c)
			var e := 0
			if P.prancha.visible and P.prancha.k <= 0.0:
				for q in [P.prancha.corpo_e, P.prancha.par]:
					if q:
						e += _peca(S, q, o)
			_conta("%s|%s|espada" % [lista[qual], nome], e)
			var l := 0
			for sd in ["l", "r"]:
				var q := [P.bone_at("thigh_" + sd) - o, P.bone_at("calf_" + sd) - o, P.bone_at("foot_" + sd) - o, P.bone_at("ball_" + sd) - o]
				for i in 3:
					if _fura(S, q[i], q[i + 1]):
						l += 1
						var z: Vector3 = P.global_transform.basis.inverse() * ((q[i] + q[i + 1]) * 0.5)
						var ch := "%s %s" % [["coxa", "canela", "pe"][i], "frente" if z.z < 0.0 else "tras"]
						onde[ch] = onde.get(ch, 0) + 1
			_conta("%s|%s|perna" % [lista[qual], nome], l)
			var b2 := 0
			if x.has_method("molde") and x.abre < 0.1:
				for sd in ["l", "r"]:
					var pu: Vector3 = P.bone_at("hand_" + sd) - o
					var co: Vector3 = P.bone_at("lowerarm_" + sd) - o
					b2 += int(_fura(S, co, pu + (pu - co) * 0.45))
			_conta("%s|%s|braco" % [lista[qual], nome], b2)


func _fim() -> void:
	for x in main.player.panos:
		if x.chest or x.has_method("molde"):
			var t0 := Time.get_ticks_usec()
			for i in 200:
				x._aparta(main.player.manto_coisas(1.0), x.has_method("molde"))
			print("# custo de separar: %d us" % ((Time.get_ticks_usec() - t0) / 200))
	var ruins := 0
	for e in lista:
		var linha := ""
		for q in MOVE:
			for p in ["bainha", "espada", "perna", "braco"]:
				var k := "%s|%s|%s" % [e, q[0], p]
				if soma.get(k, 0) > 0:
					linha += "  %s %s %d/%d" % [q[0], p, soma[k], total[k]]
					ruins += soma[k]
		print("# %-8s%s" % [e if e != "" else "vento", linha if linha != "" else "  limpo"])
	print("# fatia que fura (0 cabo, 12 ponta): ", onde)
	print("# QUADROS FURADOS: %d de %d medidas" % [ruins, total.values().reduce(func(a, b): return a + b, 0)])
