extends Node3D
# O rastro do pai do Beto: dois sulcos de carroça saindo da vila, e três coisas no caminho.
# Não há seta: quem segue os sulcos encontra tudo, na ordem em que aconteceu.
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
var main
var pontos: Array = []           # em metros do planeta: a saída, as três paradas, o acampamento
var malha: MeshInstance3D
var coisas: Array = []           # {n, em, feito}
var origem := Vector2.ZERO
var passo := 0
const PARADAS := [
	{"t": 0.24, "tipo": "roda", "label": "Olhar"},
	{"t": 0.50, "tipo": "homem", "label": "Soltar"},
	{"t": 0.74, "tipo": "homem", "label": "Soltar"}]


func comeca(main_, de: Vector2, ate: Vector2) -> void:
	main = main_
	var w = main.world
	var d := ate - de
	var lado := Vector2(-d.y, d.x).normalized()
	# a estrada serpenteia um pouco e desvia da água
	var fim := d.normalized() * 30.0
	pontos = []
	var n := int(d.length() / 3.0)
	for i in n + 1:
		var t := float(i) / n
		var p := de.lerp(ate - fim, t) + lado * (sin(t * 9.0) * 11.0 + sin(t * 23.0 + 1.0) * 3.0) * smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.92, 1.0, t))
		pontos.append(p)
	passo = int(main.progress.n.get("rastro", 0))
	_sulcos(w)
	for i in PARADAS.size():
		var p: Vector2 = pontos[int(PARADAS[i]["t"] * n)]
		var c := {"n": null, "em": p + lado * 1.7, "feito": i < passo, "tipo": PARADAS[i]["tipo"]}
		coisas.append(c)


func _y(w, p: Vector2) -> float:
	return w.ground(p.x - w.ox, p.y - w.oz)


func _sulcos(w) -> void:
	origem = Vector2(w.ox, w.oz)
	global_position = Vector3.ZERO
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sd in [-0.62, 0.62]:
		for i in pontos.size() - 1:
			var a: Vector2 = pontos[i]
			var b: Vector2 = pontos[i + 1]
			var ya := _y(w, a)
			var yb := _y(w, b)
			if ya < 0.6 or yb < 0.6:
				continue
			var l := (b - a).normalized()
			var q := Vector2(-l.y, l.x)
			var v: Array = []
			for k in [[a, -0.11], [a, 0.11], [b, 0.11], [b, -0.11]]:
				var p: Vector2 = k[0] + q * (sd + k[1])
				v.append(Vector3(p.x - w.ox, _y(w, p) + 0.055, p.y - w.oz))
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v[k])
	malha = MeshInstance3D.new()
	malha.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.25, 0.15)
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.material_override = m
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(malha)


func _roda(at: Vector3) -> Node3D:
	var o := Node3D.new()
	add_child(o)
	var P = load("res://scripts/palcos.gd").new()
	P.st = SurfaceTool.new()
	P.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var F := Color(0.55, 0.56, 0.60)
	# uma roda de bicicleta pequena, caída de lado, com os raios tortos
	for i in 22:
		var a := TAU * i / 22.0
		P.cx(Vector3(cos(a) * 0.24, 0.05, sin(a) * 0.24), Vector3(0.028, 0.030, 0.074), Color(0.10, 0.10, 0.11), Vector3(0, -a, 0), 0.0)
		P.cx(Vector3(cos(a) * 0.222, 0.05, sin(a) * 0.222), Vector3(0.012, 0.022, 0.068), F, Vector3(0, -a, 0), 0.0)
	for i in 9:
		var a := TAU * i / 9.0 + 0.1 * (i % 3)
		P.cx(Vector3(cos(a) * 0.11, 0.05 + 0.012 * (i % 2), sin(a) * 0.11), Vector3(0.21, 0.005, 0.005), F, Vector3(0, -a, 0), 0.0)
	P.tubo(Vector3(0, 0.05, 0), 0.022, 0.022, 0.06, F, 8)
	# e um saco de lona rasgado
	P.cx(Vector3(0.62, 0.09, 0.2), Vector3(0.52, 0.18, 0.34), Color(0.62, 0.52, 0.36), Vector3(0.05, 0.6, 0.12), 0.05)
	P.cx(Vector3(0.90, 0.06, 0.42), Vector3(0.30, 0.10, 0.22), Color(0.58, 0.48, 0.33), Vector3(0.1, 1.2, -0.1), 0.05)
	var mi := MeshInstance3D.new()
	mi.mesh = P.st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	mi.material_override = m
	o.add_child(mi)
	o.global_position = at
	return o


func _homem(at: Vector3, i: int) -> Node3D:
	# amarrado a uma estaca, sentado na beira da estrada
	var o := Node3D.new()
	add_child(o)
	o.global_position = at
	var P = load("res://scripts/palcos.gd").new()
	P.st = SurfaceTool.new()
	P.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	P.tubo(Vector3(0, 0.65, 0.20), 0.09, 0.075, 1.5, Color(0.42, 0.29, 0.18), 7)
	for y in [0.20, 0.25, 0.30]:
		P.tubo(Vector3(0, y, 0.20), 0.11, 0.11, 0.035, Color(0.72, 0.58, 0.36), 9)
	var mi := MeshInstance3D.new()
	mi.mesh = P.st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	mi.material_override = m
	o.add_child(mi)
	var a = Ator.new()
	o.add_child(a)
	a.build_body()
	var d: Dictionary = Look.DEFAULTS["Humano"].duplicate()
	d.merge([{"hair": 5, "hairc": 18, "beard": 1, "corpo": 1, "build": 1, "face": 3, "skin": 4, "c1": 22, "b1": 40}, {"hair": 0, "hairc": 11, "beard": 3, "corpo": 0, "build": 2, "face": 2, "skin": 2, "c1": 29, "b1": 8}][i % 2], true)
	d.merge({"race": "Humano", "base": 1, "sex": 0, "eyes": 7, "cima": 12, "baixo": 0, "pes": 3, "mood": 0, "luva": 0}, true)
	a.apply_look(Look.full(d))
	a.grounded = true
	a.who = ["Lenhador", "Oleiro"][i % 2]
	a.play("p/calm", 0.7, true, 0.0)
	a.guia = load("res://scripts/corpo.gd").new(a, o)
	a.guia_f = load("res://scripts/surra.gd").atado
	return o


# chamado pelo jogo: monta o que está perto e diz o que o botão faz
func tick() -> void:
	var w = main.world
	if malha and origem != Vector2(w.ox, w.oz):
		malha.position = Vector3(origem.x - w.ox, 0, origem.y - w.oz) - global_position
	var p: Vector2 = w.to_abs(main.player.global_position)
	for i in coisas.size():
		var c: Dictionary = coisas[i]
		var dist: float = p.distance_to(c["em"])
		var at := Vector3(c["em"].x - w.ox, _y(w, c["em"]), c["em"].y - w.oz)
		if dist < 90.0 and c["n"] == null and not (c["feito"] and c["tipo"] == "homem"):
			c["n"] = _roda(at) if c["tipo"] == "roda" else _homem(at, i)
			if c["tipo"] == "homem":
				# de costas para a estaca, olhando a estrada
				var pr: Vector2 = pontos[int(PARADAS[i]["t"] * (pontos.size() - 1))]
				var d: Vector2 = pr - (c["em"] as Vector2)
				c["n"].rotation.y = atan2(-d.x, -d.y)
		elif dist > 130.0 and c["n"] != null:
			c["n"].queue_free()
			c["n"] = null
		if c["n"] != null and is_instance_valid(c["n"]):
			c["n"].global_position = at


func uso() -> Dictionary:
	var p: Vector2 = main.world.to_abs(main.player.global_position)
	for i in coisas.size():
		var c: Dictionary = coisas[i]
		if not c["feito"] and c["n"] != null and p.distance_to(c["em"]) < 3.2:
			var r := {"kind": "rastro", "id": "", "i": i, "label": PARADAS[i]["label"], "node": c["n"]}
			return r
	return {}


# a parada seguinte: é para lá que o painel aponta
func alvo() -> Vector2:
	for i in coisas.size():
		if not coisas[i]["feito"]:
			return coisas[i]["em"]
	return Vector2.INF


func usa(u: Dictionary) -> void:
	var i: int = u["i"]
	var c: Dictionary = coisas[i]
	var pl = main.player
	if c["tipo"] == "roda":
		await main._agir(u, "p/pega", 0.8)
		main.fx.sound("corrente", 1.4, -10.0)
		main._msg("Uma roda de bicicleta. Pequena. O pneu ainda está novo.", 4.5)
	else:
		var a = null
		for q in c["n"].get_children():
			if "who" in q:
				a = q
		main.use_now = {"kind": "rastro", "id": "", "npc": a, "label": ""}
		main.talking = true
		pl.face(c["n"].global_position - pl.global_position)
		main.fx.sound("rasga", 0.8, -4.0)
		await get_tree().create_timer(0.5).timeout
		if i == 1:
			await main._say(a.who, ["Não encosta na minha mão.", "Um grandão, de riso solto. Ele dobra devagar e fica olhando a sua cara.", "Levaram um homem com uma bicicleta desmontada. Para lá."])
			main._msg("Dois dedos quebrados. O anelar e o mindinho.", 4.0)
		else:
			await main._say(a.who, ["Ele pediu para eu chorar. Eu chorei, e ele parou.", "O da bicicleta não chorou. Ele só pedia para voltar para casa."])
			main._msg("Os mesmos dois dedos.", 4.5)
			main.fx.sound("coracao", 0.8, -4.0)
			pl.gesture("p/palmfist")
		main.talking = false
		main.use_now = {}
		main._gain(35)
	c["feito"] = true
	passo = i + 1
	main.progress.n["rastro"] = passo
	main.goal_key = ""
	main.progress.save()
