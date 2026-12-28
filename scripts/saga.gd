extends Node
# O miolo da história: jantares, bilhetes e gente que aparece no caminho entre um capítulo e outro.
# ch/step = quando acontece; pl = planeta (se for outro); mentor = é com o mentor dali;
# tipo "bilhete" abre sozinho ao chegar; "luta" = quantos Cobradores depois da conversa
const Look = preload("res://scripts/look.gd")
var main
var npc: Node3D = null
var npc_id := ""
var idle := 0.0

const X := []      # as cenas do meio do caminho da história nova entram aqui, capítulo a capítulo


func done(id: String) -> bool:
	return main.progress.n.has("s_" + id)


# a próxima cena que falta neste ponto da história
func pending() -> Dictionary:
	var p = main.progress
	if p.ended != "" or not main.started or main.testing:
		return {}
	for x in X:
		if x["ch"] == p.chapter and x["step"] == p.step and not x.has("tipo") and not done(x["id"]):
			return x
	return {}


func planet_of(x: Dictionary) -> int:
	return int(x.get("pl", x["ch"]))


var spots := {}

func spot(x: Dictionary) -> Vector2:
	var w = main.world
	if x.has("mentor"):
		return w.spawn + Vector2(3.5, -4)
	if spots.has(x["id"]):
		return spots[x["id"]]
	for k in 40:
		var a := deg_to_rad(float(x["ang"]) + k * 23.0)
		var p: Vector2 = w.spawn + Vector2(cos(a), sin(a)) * (float(x["dist"]) + k * 25.0)
		var h: float = w._raw(p.x, p.y)
		if h > 4.0 and h < 130.0 and absf(w._raw(p.x + 7, p.y) - h) < 2.0 and absf(w._raw(p.x, p.y + 7) - h) < 2.0:
			spots[x["id"]] = p
			return p
	return w.spawn + Vector2(30, 30)


func goal() -> Dictionary:
	var x := pending()
	if x.is_empty() or planet_of(x) != main.world.planet:
		return {}
	return {"pos": spot(x), "id": "saga_" + x["id"]}


func goal_text() -> String:
	var x := pending()
	if x.is_empty():
		return ""
	if planet_of(x) != main.world.planet:
		return "%s, em %s: suba voando até o espaço, ou abra o mapa" % [x["goal"], main.World.Planets.LIST[planet_of(x)]["name"]]
	return x["goal"]


func _look(x: Dictionary) -> Dictionary:
	var d: Dictionary
	if x.has("look"):
		d = Look.preset("Humano")
		d["marks"] = 0
		d["tail"] = 0
		d["extra"] = 0
		d["beard"] = 0
		d["race"] = "Humano"
		d.merge(x["look"], true)
		return Look.full(d)
	return main.Story.CH[planet_of(x)]["mlook"]


func make(x: Dictionary, at: Vector2) -> Node3D:
	var g := CharacterBody3D.new()
	g.set_script(load("res://scripts/npc.gd"))
	g.who = x["who"]
	g.fixed = _look(x)
	g.roam = 0.0
	g.sd = 7
	g.home = at
	main.places.add_child(g)
	var w = main.world
	g.global_position = Vector3(at.x - w.ox, 0, at.y - w.oz)
	g.global_position.y = w.ground(g.global_position.x, g.global_position.z)
	g.set_meta("cena", true)
	return g


func _drop() -> void:
	if is_instance_valid(npc):
		npc.queue_free()
	npc = null
	npc_id = ""


func tick(delta: float) -> void:
	if not main.started or main.testing:
		_drop()
		return
	main.progress.n["tempo"] = float(main.progress.n.get("tempo", 0.0)) + delta
	if main.talking or main.player_dead:
		return
	_house()
	var x := pending()
	if x.is_empty() or x.has("mentor") or planet_of(x) != main.world.planet or main.espaco.on:
		if npc_id != "" and not (main.fight.get("kind", "") == "saga"):
			_drop()
		_note(delta)
		return
	if npc_id != x["id"]:
		_drop()
	var p := spot(x)
	var d: float = p.distance_to(main.world.to_abs(main.player.global_position))
	if d < 170.0 and not is_instance_valid(npc):
		npc = make(x, p)
		npc_id = x["id"]
	elif d > 230.0 and is_instance_valid(npc) and main.fight.is_empty():
		_drop()
	_note(delta)


# depois que levam a Ione, a barraca fica vazia mesmo
func _house() -> void:
	var p = main.progress
	var gone: bool = p.chapter == 4 and p.ended == "" and main.world.planet == 0
	for pl in main.places.live.values():
		for u in pl.get_meta("use"):
			if u.get("kind", "") == "mentor" and is_instance_valid(u.get("npc")):
				if main.world.planet == 0:
					u["npc"].visible = not gone


# bilhete da marmita: abre quando você põe o pé no planeta
func _note(delta: float) -> void:
	var p = main.progress
	if p.ended != "" or p.step != 0 or p.chapter != main.world.planet or main.espaco.on or not main.player.grounded or is_instance_valid(main.enemy) or not main.fight.is_empty():
		idle = 0.0
		return
	idle += delta
	if idle < 2.5:
		return
	for x in X:
		if x.get("tipo", "") == "bilhete" and x["ch"] == p.chapter and not done(x["id"]):
			_mark(x)
			idle = 0.0
			await main._say("", x["lines"])
			return


func use() -> Dictionary:
	if is_instance_valid(npc) and main.player.altitude() < 4.0 and main.fight.is_empty() and npc.global_position.distance_to(main.player.global_position) < 3.4:
		return {"kind": "saga", "id": "", "npc": npc, "label": "Falar com " + str(npc.who).get_slice(" ", 1 if str(npc.who).begins_with("Dona") else 0)}
	return {}


func _mark(x: Dictionary) -> void:
	main.progress.n["s_" + x["id"]] = 1
	main.goal_key = ""
	main.progress.save()


func talk() -> void:
	var x := pending()
	if x.is_empty():
		return
	await main._say(x["who"], x["lines"])
	if x.has("luta"):
		main._msg("CERCARAM VOCÊ!", 2.0)
		main.fight = {"id": "", "kind": "saga", "left": x["luta"], "at": main.world.to_abs(main.player.global_position)}
		main.fight_wait = 0.4
		return
	_end(x)


# venceu a luta da cena: a conversa continua de onde parou
func won() -> void:
	var x := pending()
	if not x.has("depois"):
		return
	main.talking = true
	if not is_instance_valid(npc):
		var pp: Vector3 = main.player.global_position - main.player.global_transform.basis.z * 2.4
		npc = make(x, main.world.to_abs(pp))
		npc_id = x["id"]
	else:
		var f: Vector3 = main.player.global_position - main.player.global_transform.basis.z * 2.4
		f.y = main.world.ground(f.x, f.z)
		npc.global_position = f
		npc.home = main.world.to_abs(f)
	await get_tree().create_timer(0.3).timeout
	main.use_now = {"kind": "saga", "id": "", "npc": npc, "label": ""}
	await main._say(x["who"], x["depois"])
	_end(x)


func _end(x: Dictionary) -> void:
	_mark(x)
	main._gain(110 + 70 * int(x["ch"]))
	main.fx.sound("quest", 1.0, -6.0)
	main.progress.save()


# o mentor tem outra coisa para dizer antes da missão?
func mentor(who: String) -> bool:
	var x := pending()
	if x.is_empty() or not x.has("mentor") or x["who"] != who or planet_of(x) != main.world.planet:
		return false
	await main._say(who, x["lines"])
	_end(x)
	return true


func find(id: String) -> Dictionary:
	for x in X:
		if x["id"] == id:
			return x
	return {}
