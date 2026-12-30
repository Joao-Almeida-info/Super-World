extends RefCounted
# PARA ONDE AGORA? Quando a história e os casos não têm nada esperando, o jogo aponta uma coisa que já existe e a pessoa ainda não fez.
# Nunca duas do mesmo tipo seguidas, e nunca obriga: se ela ignora por uns minutos, muda de ideia.
const Jardins = preload("res://scripts/jardins.gd")
const ORDEM := ["lugar", "procurado", "corrida", "espada", "arena", "pedido"]
const CANSA := 420.0
var main
var tipo := ""
var id := ""
var pos := Vector2(INF, INF)
var base := 0.0
var t := 0.0
var perto0 := INF
var nova := false          # arena que ele ainda não venceu


func _init(m) -> void:
	main = m


func livre() -> bool:
	return main.started and not main.testing and not main.espaco.on and main.masmorra == null and main.mode == "jogo" and not main.livre.on and main.goal.is_empty() and main.saga.pending().is_empty() and main.progress.hunt == "" and main.progress.job.is_empty() and main.casos.atual().is_empty() and (main.progress.chapter != 0 or main.world.planet != 0)


# {id, pos} do próximo que falta deste tipo, ou {} se acabou
func _acha(q: String) -> Dictionary:
	var w = main.world
	var pg = main.progress
	match q:
		"lugar":
			var a: Vector2 = w.to_abs(main.player.global_position)
			var falta: Array = w.sitios.filter(func(s): return not pg.n.has("lg_" + str(s["id"])))
			falta.sort_custom(func(x, y): return a.distance_to(x["pos"]) < a.distance_to(y["pos"]))
			if not falta.is_empty():
				return {"id": str(falta[0]["id"]), "pos": falta[0]["pos"], "txt": "Um lugar para parar e olhar: %s" % Jardins.NOMES.get(falta[0]["tipo"], "aqui perto")}
		"procurado":
			if main.aventura.open_planet(w.planet):
				for k in 5:
					var i: int = w.planet * 5 + k
					if not pg.wanted.has(str(i)) and main.aventura.spot(i).x != INF:
						return {"id": str(i), "pos": main.aventura.spot(i), "txt": "Procurado: %s" % main.aventura.WANTED[i][0]}
		"corrida":
			for i in 4:
				if main.corrida.best(i) <= 0.0:
					return {"id": str(i), "pos": main.corrida.start_of(i), "txt": "Argolas no céu: passe por dentro de todas"}
		"espada":
			for e in main.espadas.ORDEM:
				if e != "" and not pg.espadas.has(e) and main.espadas.onde(e).x != INF and main.espadas._falta(e) == "":
					# só o rumo: achar é com a pessoa
					var a: Vector2 = main.espadas.onde(e) + Vector2.from_angle(float(absi(hash(e)) % 628) * 0.01) * 38.0
					return {"id": e, "pos": a, "txt": "Dizem que largaram uma espada por aqui"}
		"arena":
			var a: Dictionary = w.nearest("arena", w.to_abs(main.player.global_position))
			if not a.is_empty():
				return {"id": str(a["id"]), "pos": a["pos"], "txt": "Uma arena aberta: veja quanto você aguenta"}
		"pedido":
			var a: Dictionary = w.nearest("vila", w.to_abs(main.player.global_position), {str(pg.n.get("rumo_vila", "")): true})
			if not a.is_empty():
				return {"id": str(a["id"]), "pos": a["pos"], "txt": "Tem gente pedindo ajuda nesta vila"}
	return {}


func _conta() -> float:
	return float(main.aventura.count({"arena": "rodada", "pedido": "pedidos"}.get(tipo, "x")))


func _feito() -> bool:
	var pg = main.progress
	match tipo:
		"lugar":
			return pg.n.has("lg_" + id)
		"procurado":
			return pg.wanted.has(id)
		"corrida":
			return main.corrida.best(int(id)) > 0.0
		"espada":
			return pg.espadas.has(id)
	if tipo == "arena" and nova and pg.cleared.has(id):
		return true
	return _conta() > base


func _troca() -> void:
	var n: int = int(main.progress.n.get("rumo", 0))
	tipo = ""
	pos = Vector2(INF, INF)
	for k in ORDEM.size():
		var q: String = ORDEM[(n + k) % ORDEM.size()]
		var a := _acha(q)
		if a.is_empty():
			continue
		tipo = q
		id = a["id"]
		pos = a["pos"]
		texto_v = a["txt"]
		main.progress.n["rumo"] = (n + k + 1) % ORDEM.size()
		if q == "pedido":
			main.progress.n["rumo_vila"] = id
		base = _conta()
		nova = q == "arena" and not main.progress.cleared.has(id)
		t = 0.0
		perto0 = INF
		main.fx.sound("pagina", 1.1, -8.0)
		return


var texto_v := ""
func texto() -> String:
	return texto_v if ativo else ""


func alvo() -> Vector2:
	return pos if ativo else Vector2(INF, INF)


var ativo := false
var planeta := -1
func tick(delta: float) -> void:
	ativo = livre()
	if not ativo:
		return
	if planeta != main.world.planet:
		planeta = main.world.planet
		tipo = ""
	if tipo == "" or _feito():
		_troca()
		if tipo == "":
			ativo = false
		return
	if is_instance_valid(main.enemy) or main.talking:
		return
	var d: float = pos.distance_to(main.world.to_abs(main.player.global_position))
	# o procurado aparece quando se chega perto, com cartaz ou sem
	if tipo == "procurado" and d < 400.0:
		main.aventura.hunt(int(id))
		return
	if d < perto0 - 30.0:
		perto0 = d
		t = 0.0
	elif d > 120.0:
		t += delta
	elif d < 60.0:
		t += delta * 2.0       # chegou, deu uma volta e não quis: tudo bem
	if t > CANSA:
		_troca()
