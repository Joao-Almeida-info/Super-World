extends SceneTree
# TRANSFORMAÇÕES, PODERES E O QUE O CHEFE SOLTA. XDG_DATA_HOME vazio. A última linha tem que dizer 0 ruins
var main
var f := 0
var ok := 0
var ruins := 0
var passos: Array = []
var i := -1
var c := 0
var g := {}
func prova(n: String, certo: bool) -> void:
	if certo: ok += 1
	else:
		ruins += 1
		print("# FALHOU ", n)
func save(d: Dictionary) -> void:
	var fl := FileAccess.open("user://progresso.json", FileAccess.WRITE)
	fl.store_string(JSON.stringify(d))
	fl.close()
func limpo(n: String) -> void:
	var P = main.player
	prova(n + ": corpo solto", P.action == "")
	prova(n + ": câmera de volta", main.camera.current)
	prova(n + ": botões de volta", main.hud.modulate.a > 0.9)
	prova(n + ": cena fechou", not P.formas.cena())
func _process(_d: float) -> bool:
	f += 1
	if f == 1:
		var Pg = load("res://scripts/progress.gd")
		var D = load("res://scripts/dons.gd")
		for q in [[{"chapter": 0}, [], ""], [{"chapter": 1}, ["quente"], "quente"], [{"chapter": 4}, ["quente", "primeira"], "primeira"], [{"chapter": 4, "ended": "x"}, ["quente", "primeira", "segunda"], "segunda"]]:
			save((q[0] as Dictionary).merged({"level": 12, "cleared": {}, "n": {"hist2": 1, "hist3": 1}}))
			var p = Pg.new()
			p.load_file()
			D.herda(p, 2 if p.ended != "" else 1 if p.chapter >= 4 else 0)
			prova("jogo antigo %s herda %s" % [q[0], q[1]], p.dons == q[1] and p.forma == q[2] and p.poder == "onda" and p.level == 12)
		save({"level": 40, "chapter": 0, "step": 3, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}, "forma": "presenca", "poder": "sumiu", "solto": "chuva"})
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
		return false
	if f == 20:
		main.intro.stop()
		main._begin(false)
		main.testing = false
		prova("forma que não é dele não vale", main.progress.forma == "")
		prova("poder que não existe vira Onda", main.progress.poder == "onda")
		prova("luz deixada no chão não se perde", main.progress.dons.has("chuva"))
		main.progress.dons = []
	if f == 60: main.travel(main.world.spawn + Vector2(-90, -60))
	if f < 130: return false
	var P = main.player
	main.fight_wait = 99.0
	P.hp = P.max_hp
	P.raiva.espera = 99.0
	if i < 0:
		passos = ["chefe", "recolhe"]
		for x in main.Dons.ORDEM_F: passos.append("f:" + x)
		passos += ["pula", "voando", "sem_ki", "morre"]
		for x in main.Dons.ORDEM_P: passos.append("p:" + x)
		passos += ["raca", "ki", "fim"]
		i = 0
	var q: String = passos[i]
	var fim := false
	if q == "chefe":
		if c == 0:
			prova("sem forma, sem botão", not main.buttons["forma"].visible)
			main.fight = {"id": "", "kind": "arena", "left": 0, "at": main.world.to_abs(P.global_position)}
			main._spawn_enemy({"name": "Prova", "look": main.Story.CH[0]["look"], "hp": 0.01, "beat": 0.0})
			main.enemy.global_position = P.global_position - P.global_transform.basis.z * 3.0
		if c > 5 and is_instance_valid(main.enemy) and not main.enemy.dead:
			main.enemy.song_t = 999.0
			main.enemy.hp = 1.0
			main.enemy._set_state("stagger")
			main.enemy.take_damage(99999.0, true)
		if c == 60:
			prova("chefe caiu e soltou a primeira da fila", main.progress.solto == "quente" and main.dons.no != null)
			fim = true
	elif q == "recolhe":
		if c == 1: P.global_position = main.dons.no.global_position + Vector3(1.5, -1.0, 0) if main.dons.no else P.global_position
		if c == 120:
			prova("recolheu e já entrou em uso", main.progress.dons == ["quente"] and main.progress.forma == "quente" and main.progress.solto == "")
			prova("botão apareceu", main.buttons["forma"].visible)
			main.dons.caiu("Prova", 2.0, P.global_position)
			main.dons.tudo()
			prova("atalho dá tudo", main.progress.dons.size() == 9)
			if main.dons.no: main.dons._recolhe()
			prova("nada repetido", main.progress.dons.size() == 9)
			fim = true
	elif q.begins_with("f:"):
		var id := q.substr(2)
		if c == 0:
			P.action = ""
			P.ki = P.max_ki
			P.formas.fraco = 0.0
			main.dons.usa(id)
			if not is_instance_valid(main.enemy):
				main._spawn_enemy()
			main.enemy.global_position = P.global_position - P.global_transform.basis.z * 3.0
			g["d"] = P.power()
			P.on_button("forma")
			if not P.formas.cena(): print("# por que não: ", [P.action, P.ki, P.max_ki, P.falling, P.dead, P.raiva.on(), main.clash, main.progress.forma, P.formas.id, P.flying])
			prova(id + " começou", P.formas.cena() and P.action == "forma")
		if P.formas.cena():
			P.on_button("atk")
			if P.formas.grau() < 5 and c > 3 and not P.grito_n.begins_with("grito_forma"): g["mudo"] = 1
		if c > 5 and not P.formas.cena() and not g.has("t"):
			g["t"] = c
			limpo(id)
			prova(id + " com a voz dela", not g.has("mudo"))
			prova(id + " ligada", P.formas.id == id)
			prova(id + " bate mais forte", P.power() > float(g["d"]) * 1.2)
			prova(id + " demora o que promete", absf(c / 60.0 - load("res://scripts/formas_poses.gd").FIM[P.formas.grau()]) < 0.9)
			g["ki"] = P.ki
		if g.has("t") and c == int(g["t"]) + 90:
			prova(id + " gasta ki", P.ki < float(g["ki"]) - 1.0)
			P.formas.volta(false)
			prova(id + " volta ao normal", P.form == 0 and not P.formas.on() and absf(P.power() - float(g["d"])) < 0.3)
			fim = true
		if c > 900:
			prova(id + " travou", false)
			fim = true
	elif q == "pula":
		if c == 0:
			P.action = ""
			main.dons.usa("presenca")
			P.ki = P.max_ki
			P.on_button("forma")
		if c == 60: P.on_button("forma")
		if c == 290:
			limpo("adiantar")
			prova("adiantar encurta", P.formas.id == "presenca")
			P.formas.volta(false)
			fim = true
	elif q == "voando":
		if c == 0:
			if is_instance_valid(main.enemy): main._remove_enemy()
			P.action = ""
			main.dons.usa("segunda")
			P.toggle_fly()
		if c == 90:
			P.ki = P.max_ki
			P.action = ""
			g["y"] = P.global_position.y
			P.on_button("forma")
			prova("transforma no ar", P.formas.cena())
		if c == 300: prova("não cai nem some no meio", absf(P.global_position.y - float(g.get("y", 0.0))) < 3.0)
		if c == 520:
			limpo("no ar")
			P.formas.volta(false)
			P.flying = false
			P.global_position.y = main.world.ground(P.global_position.x, P.global_position.z)
			fim = true
	elif q == "sem_ki":
		if c == 0:
			P.action = ""
			P.ki = P.max_ki * 0.2
			P.on_button("forma")
			prova("sem ki não começa", not P.formas.cena())
			main.dons.usa("trovoada")
			P.ki = P.max_ki
			P.on_button("forma")
		if c == 330: P.ki = 0.5
		if c == 345:
			prova("acabou o ki, acabou a forma", not P.formas.on() and P.form == 0)
			prova("fica fraco um tempo", P.power() < 1.0 + P.dmg_bonus)
		if c == 760:
			prova("o cansaço passa", P.formas.fraco <= 0.0)
			fim = true
	elif q == "morre":
		if c == 0:
			P.action = ""
			main.dons.usa("presenca")
			P.ki = P.max_ki
			P.on_button("forma")
		if c == 130:
			P.revive()
			prova("reviver limpa a cena", not P.formas.cena() and main.world.escuro == 0.0)
		if c == 135:
			limpo("morte")
			prova("música destravada", not main.ajustes.calada and not P.formas.som.playing)
			fim = true
	elif q.begins_with("p:"):
		var id := q.substr(2)
		if c == 0:
			P.action = ""
			P.ki = P.max_ki
			main.dons.usa(id)
			prova(id + " no botão", main.buttons["beam"].icon == main.icone_poder[id])
			if is_instance_valid(main.enemy): main._remove_enemy()
			main._spawn_enemy()
			main.locked = true
		if c < 40 and is_instance_valid(main.enemy):
			main.enemy.global_position = P.global_position - P.global_transform.basis.z * (2.5 if id == "pulso" else 7.0)
			main.enemy.state = "recover"
			main.enemy.t = 0.0
		if c == 10:
			g["hp"] = main.enemy.hp
			g["ki"] = P.ki
			P.on_button("beam")
		if c == 12: prova(id + " cobra o ki", absf(float(g["ki"]) - P.ki - float(main.Dons.PODERES[id]["ki"])) < 3.0)
		if c == 200:
			prova(id + " machuca", not is_instance_valid(main.enemy) or main.enemy.hp < float(g["hp"]))
			prova(id + " devolve o corpo", P.action in ["", "hurt"])
			fim = true
	elif q == "raca":
		if c == 0:
			P.action = ""
			g["n"] = [main.progress.level, main.progress.dons.size(), P.look["hair"], P.look["face"] if P.look.has("face") else 0]
			P.troca_raca("Áureo")
			prova("vira Hikarijin com rabo", P.race == "Áureo" and load("res://scripts/look.gd").rabo(P.look) == 1 and P.tails.size() > 0)
			prova("guarda a raça", load("res://scripts/look.gd").load_saved()["race"] == "Áureo")
			prova("não perde nada", g["n"] == [main.progress.level, main.progress.dons.size(), P.look["hair"], P.look["face"] if P.look.has("face") else 0])
			P.toggle_fly()
		if c == 90: prova("Hikarijin voa", P.flying)
		if c == 95: P.troca_raca("Rochoso")
		if c == 100: P.toggle_fly()
		if c == 190:
			prova("troca voando não quebra", P.race == "Rochoso")
			P.troca_raca("Humano")
			P.flying = false
			P.global_position.y = main.world.ground(P.global_position.x, P.global_position.z)
			prova("humano sem rabo", P.tails.size() == 0)
			fim = true
	elif q == "ki":
		if c == 0:
			P.action = ""
			P.formas.fraco = 0.0
			P.ki = 0.0
			if is_instance_valid(main.enemy): main._remove_enemy()
		if c >= 20 and c < 140: main.btn["ki"] = true
		if c == 80:
			prova("grito do ki de boca aberta", P.grito_n == "grito_ki" and P.goela.playing and P.feel == "berro")
		if c == 140: main.btn["ki"] = false
		if c == 160: prova("soltou, grita de novo", P.grito_n == "grito_solta")
		if c == 440:
			fim = true
	else:
		main.progress.save()
		var p2 = load("res://scripts/progress.gd").new()
		p2.load_file()
		prova("guarda e lê de volta", p2.dons.size() == 9 and p2.forma == "presenca" and p2.poder == "nascente")
		p2.reset()
		prova("começar de novo zera", p2.dons == [] and p2.forma == "" and p2.poder == "onda")
		print("# TOTAL %d provas ok, %d ruins" % [ok, ruins])
		return true
	c += 1
	if fim:
		i += 1
		c = 0
		g = {}
	return false
