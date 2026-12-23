extends Node
# O que fazer além da história: procurados, arena sem fim e títulos.
const Look = preload("res://scripts/look.gd")
var main
var n_title := 0.0
var round_n := 0
var last := Vector3.INF

# nome, o que fez, jeito de lutar, primeira fala, última fala, prêmio, aparência
const WANTED := [
	["Juca Fiado", "Deve em todas as vilas. Paga em promessa.", "trovao", ["Amanhã! Amanhã eu pago!"], ["...Depois de amanhã."], "acess:3", {"corpo": 1, "build": 0, "hair": 13, "hairc": 1, "face": 3, "mood": 3, "cut": 1, "c1": 8, "c2": 7, "skin": 2}],
	["Dona Nena", "Bateu num guarda com a sacola. O guarda pediu desculpa.", "muralha", ["%ele:sacola", "Segura a minha sacola, {meu filho|minha filha}."], ["Meu ovo tava aí dentro."], "acess:6", {"corpo": 4, "sex": 1, "build": 2, "height": 0, "hair": 10, "hairc": 3, "face": 4, "mood": 2, "cut": 6, "c1": 9, "c2": 3, "skin": 1}],
	["Toninho Meia-Noite", "Toca corneta de madrugada. Toda madrugada.", "atirador", ["%ele:corneta", "Só mais uma! É curtinha!"], ["...Ninguém respeita artista."], "acess:8", {"corpo": 2, "build": 1, "hair": 9, "hairc": 0, "beard": 4, "eyes": 7, "mood": 1, "cut": 7, "c1": 4, "c2": 8, "skin": 3}],
	["Bigode", "Roubou um poste. Ninguém sabe como.", "muralha", ["Que poste?"], ["...Tá no quintal."], "aura:5", {"corpo": 3, "build": 3, "height": 2, "hair": 7, "beard": 4, "hairc": 1, "face": 2, "mood": 0, "cut": 2, "c1": 1, "c2": 6, "skin": 2}],
	["Rita Pedágio", "Fechou a ponte e cobra para passar. A ponte não é dela.", "fera", ["Ida e volta sai mais barato."], ["Passa. PASSA!"], "tit:Passe Livre", {"sex": 1, "build": 1, "hair": 3, "hairc": 4, "eyes": 8, "mood": 5, "cut": 3, "c1": 12, "c2": 1, "skin": 3}],
	["Zeca Curva", "Corre nas dunas sem carteira. E sem freio.", "trovao", ["Freio é para quem tem medo!"], ["...Cadê o freio?"], "acess:1", {"corpo": 1, "build": 0, "hair": 2, "hairc": 10, "eyes": 1, "mood": 5, "cut": 4, "c1": 9, "c2": 6, "skin": 1}],
	["Miragem", "Vende água no deserto. Não é água.", "atirador", ["%ele:garrafa", "%foco", "É artesanal."], ["...Não bebe, não."], "acess:9", {"corpo": 1, "sex": 1, "build": 0, "height": 2, "hair": 4, "hairc": 6, "eyes": 6, "mood": 4, "cut": 6, "c1": 10, "c2": 3, "skin": 4}],
	["Cida Areia", "Enterrou o marido na areia até o pescoço. Ele está bem. Ela que não solta.", "fera", ["Ele falou da minha comida."], ["Tá. Eu desenterro."], "aura:6", {"corpo": 4, "sex": 1, "build": 2, "hair": 11, "hairc": 0, "eyes": 5, "mood": 2, "face": 1, "cut": 7, "c1": 1, "c2": 12, "skin": 4}],
	["O Calado", "Não disse o nome. Nem o que fez.", "mestre", ["..."], ["..."], "acess:4", {"build": 1, "height": 2, "hair": 21, "hairc": 0, "eyes": 5, "mood": 4, "cut": 6, "c1": 6, "c2": 6, "c3": 11, "skin": 0, "marks": 1}],
	["Kleber", "Já foi preso onze vezes. Fez amizade.", "piao", ["De novo? Deixa eu pegar a escova de dente."], ["A minha cela tá livre?"], "tit:Amigo do Kleber", {"build": 2, "hair": 0, "hairc": 2, "beard": 1, "mood": 3, "face": 5, "cut": 7, "c1": 10, "c2": 2, "skin": 1}],
	["Duda Degrau", "Rouba um degrau de cada escada. Só um.", "piao", ["Cuidado onde pisa."], ["O da tua casa eu devolvo."], "acess:10", {"corpo": 2, "sex": 1, "build": 0, "height": 0, "hair": 14, "hairc": 8, "mood": 5, "cut": 1, "c1": 13, "c2": 4, "skin": 0}],
	["Frei Murro", "Conta os pecados dos outros na praça. Com nome.", "muralha", ["Eu sei o que você fez na terça."], ["Quarta foi pior."], "acess:2", {"build": 3, "hair": 7, "beard": 3, "hairc": 11, "face": 2, "mood": 0, "cut": 6, "c1": 7, "c2": 12, "skin": 3}],
	["Selma da Rifa", "Ganhou a rifa nove vezes. A rifa era dela.", "atirador", ["%ele:rifa", "%foco", "Quer um número?"], ["Fica com o peru..."], "aura:7", {"corpo": 4, "sex": 1, "build": 1, "hair": 9, "hairc": 7, "mood": 1, "face": 5, "cut": 3, "c1": 8, "c2": 9, "skin": 1}],
	["Gelsão", "Come de graça em casamento. Já saiu casado de um.", "fera", ["Sou primo do noivo."], ["...Da noiva?"], "tit:Primo do Noivo", {"corpo": 3, "build": 3, "height": 2, "hair": 0, "hairc": 0, "mood": 3, "face": 1, "beard": 1, "cut": 7, "c1": 3, "c2": 6, "skin": 2}],
	["Nina Vulto", "Ninguém nunca viu. Só some a sobremesa.", "trovao", ["%ele:colher", "(Ela esconde a colher.)"], ["...Era de coco."], "acess:7", {"corpo": 1, "sex": 1, "build": 0, "hair": 8, "hairc": 3, "eyes": 3, "mood": 6, "cut": 4, "c1": 6, "c2": 9, "skin": 0}],
	["Tião Enxada", "Muda a cerca um palmo por noite. Já está na outra vila.", "muralha", ["%ele:enxada", "Sempre foi aqui."], ["Devolvo. Um palmo por noite."], "acess:5", {"corpo": 3, "build": 2, "hair": 15, "hairc": 1, "beard": 3, "face": 4, "mood": 2, "cut": 2, "c1": 5, "c2": 7, "skin": 4}],
	["Pipoco", "Solta rojão em velório.", "atirador", ["%ele:rojao", "Ele ia gostar!"], ["...Ele não gostou."], "aura:8", {"corpo": 2, "build": 1, "height": 0, "hair": 22, "hairc": 10, "eyes": 3, "mood": 5, "cut": 1, "c1": 9, "c2": 8, "skin": 2}],
	["Madame Cipó", "Lê a mão e devolve sem os anéis.", "piao", ["Vejo uma surra no seu futuro."], ["...Era no meu."], "acess:11", {"corpo": 1, "sex": 1, "build": 1, "height": 2, "hair": 17, "hairc": 9, "eyes": 6, "mood": 1, "face": 3, "cut": 6, "c1": 4, "c2": 8, "skin": 7}],
	["Ramiro Coice", "Perdeu uma aposta há quatorze anos. Ainda não aceitou.", "fera", ["Melhor de três!"], ["Melhor de cinco..."], "tit:Melhor de Cinco", {"build": 2, "hair": 18, "hairc": 1, "eyes": 4, "mood": 7, "cut": 5, "c2": 7, "skin": 3, "marks": 2}],
	["Dália Ligeira", "Deu três voltas no planeta fugindo. Ninguém estava atrás.", "trovao", ["Quem te contou?!"], ["Ai, que alívio. Minha perna tá doendo."], "aura:9", {"corpo": 2, "sex": 1, "build": 0, "hair": 5, "hairc": 4, "eyes": 3, "mood": 6, "cut": 4, "c1": 3, "c2": 1, "skin": 1}],
	["Capitão Ferro", "Cobrou a vila até não sobrar telha.", "muralha", ["Ordem é ordem."], ["...Ninguém me obrigou."], "acess:12", {"build": 3, "height": 2, "hair": 15, "hairc": 11, "beard": 2, "eyes": 5, "mood": 4, "face": 2, "cut": 3, "c1": 6, "c2": 1, "skin": 1, "marks": 1}],
	["Sete Facas", "Deixou a irmã para trás para subir de posto.", "piao", ["Não fala dela."], ["Ela... ainda mora lá?"], "aura:10", {"sex": 1, "build": 1, "hair": 19, "hairc": 0, "eyes": 1, "mood": 2, "face": 6, "cut": 4, "c1": 1, "c2": 6, "skin": 2, "marks": 8}],
	["Olho Branco", "Nunca errou um tiro. Nunca olhou em quem.", "atirador", ["Fica parado. É rápido."], ["Você... tem rosto."], "tit:Alvo Difícil", {"corpo": 1, "build": 0, "height": 2, "hair": 4, "hairc": 3, "eyes": 9, "iris": 6, "mood": 4, "face": 3, "cut": 7, "c1": 6, "c2": 11, "skin": 0}],
	["Velho Quirino", "Ensinou metade dos guardas de Vorath a bater. Quer perder antes de morrer.", "mestre", ["Vem sem pena."], ["Obrigado, {menino|menina}."], "aura:11", {"corpo": 5, "build": 1, "hair": 21, "hairc": 3, "beard": 3, "face": 4, "eyes": 7, "mood": 0, "cut": 6, "c1": 11, "c2": 6, "skin": 1}],
	["A Sombra", "Tem o seu rosto.", "mestre", ["(Ninguém responde.)"], ["(Não tinha ninguém ali.)"], "tit:Sem Sombra", {}],
]
const STARS := [1.5, 1.7, 1.9, 2.1, 2.4]
const STYLE_NAME := {"trovao": "Some e aparece", "muralha": "Não recua", "atirador": "Briga de longe", "piao": "Gira e esquiva", "fera": "Só sabe atacar", "mestre": "Faz de tudo"}

# título, como ganhar, contador, quanto, experiência
const TITLES := [
	["Esquentadinho", "Vença 5 brigas", "vitorias", 5, 80],
	["Briga por Esporte", "Vença 40 brigas", "vitorias", 40, 300],
	["Pesadelo de Capanga", "Vença 200 brigas", "vitorias", 200, 1200],
	["Tanque de Guerra", "Vença 600 brigas", "vitorias", 600, 3000],
	["Levanta e Vai", "Leve 5 nocautes", "nocautes", 5, 100],
	["Amigo do Chão", "Leve 25 nocautes", "nocautes", 25, 500],
	["Pé Fora do Chão", "Voe 50 km", "km", 50, 150],
	["Vento Solto", "Voe 500 km", "km", 500, 900],
	["Cadê o Chão?", "Voe 3.000 km", "km", 3000, 3000],
	["Pega Se Puder", "Ganhe 3 medalhas de ouro nas corridas", "ouros", 3, 300],
	["Ninguém Alcança", "Ganhe 20 medalhas de ouro nas corridas", "ouros", 20, 5000],
	["Queixo de Ferro", "Vença 5 choques de onda", "choques", 5, 200],
	["Onda por Cima", "Vença 40 choques de onda", "choques", 40, 1000],
	["Caçador", "Pegue 3 procurados", "presos", 3, 250],
	["Terror do Mural", "Pegue 12 procurados", "presos", 12, 1000],
	["Acabou o Mural", "Pegue os 25 procurados", "presos", 25, 4000],
	["Nariz de Ruína", "Abra 5 baús", "baus", 5, 200],
	["Já Vi Esse Baú", "Abra 30 baús", "baus", 30, 1200],
	["Pau para Toda Obra", "Cumpra 5 pedidos", "pedidos", 5, 200],
	["Quebra-Galho", "Cumpra 25 pedidos", "pedidos", 25, 1200],
	["Dono do Ringue", "Chegue à rodada 5 da arena sem fim", "rodada", 5, 250],
	["Ninguém Me Tira", "Chegue à rodada 15 da arena sem fim", "rodada", 15, 1200],
	["Mora na Arena", "Chegue à rodada 30 da arena sem fim", "rodada", 30, 4000],
	["Turista", "Ache 5 coisas no espaço", "achados", 5, 250],
	["Já Fui Lá", "Ache 16 coisas no espaço", "achados", 16, 1800],
	["Peso Morto", "Faça 5 treinos na câmara", "treinos", 5, 250],
	["Trezentas Vezes", "Faça 40 treinos na câmara", "treinos", 40, 2000],
	["Pele de Vento", "Junte 1000 num rasante só", "vento", 1000, 400],
	["Tirou Tinta", "Junte 4000 num rasante só", "vento", 4000, 1800],
	["De Casa", "Coma 7 Pratos do Dia", "dia_tot", 7, 600],
	["Já Tem Cadeira", "Coma 30 Pratos do Dia", "dia_tot", 30, 3000],
	["Curioso", "Ache 10 lugares do mapa", "marcos", 10, 500],
	["Pé no Mundo", "Ache 40 lugares do mapa", "marcos", 40, 2500],
	["Pé de Valsa", "Dance em 5 vilas", "danca", 5, 150],
	["Gente Boa", "Ajude 4 rivais a levantar", "poupados", 4, 600],
	["Cabelo em Pé", "Desperte a primeira forma", "formas", 1, 300],
]


func count(k: String) -> int:
	var p = main.progress
	match k:
		"presos":
			return p.wanted.size()
		"achados":
			var n := 0
			for q in p.found:
				n += 1 if float(p.found[q]) == 1.0 else 0
			return n
		"treinos":
			var n := 0
			for q in p.gym:
				n += int(p.gym[q])
			return n
		"poupados":
			return p.spared.size()
		"ouros":
			return main.corrida.gold()
		"formas":
			return main.forms()
	return int(p.n.get(k, 0))


func add(k: String, v := 1.0) -> void:
	main.progress.n[k] = float(main.progress.n.get(k, 0)) + v


func best(k: String, v: float) -> bool:
	if v <= float(main.progress.n.get(k, 0)):
		return false
	main.progress.n[k] = v
	return true


# prêmios: "acess:3" ou "aura:6" liberam no criador; "tit:X" vira título
func has(prize: String) -> bool:
	for k in main.progress.wanted:
		if WANTED[int(k)][5] == prize:
			return true
	return false


# de quem é o prêmio que falta ("" se já pode usar)
func owner_of(prize: String) -> String:
	for i in WANTED.size():
		if WANTED[i][5] == prize:
			return "" if main.progress.wanted.has(str(i)) else str(WANTED[i][0])
	return ""


func tick(delta: float) -> void:
	if not main.started or main.testing or main.talking or main.player_dead:
		last = Vector3.INF
		return
	var pl = main.player
	if pl.flying:
		add("km", pl.velocity.length() * delta / 1000.0)
	n_title -= delta
	if n_title > 0.0:
		return
	n_title = 1.5
	if is_instance_valid(main.enemy) or not main.fight.is_empty():
		return
	for t in TITLES:
		if not main.progress.titles.has(t[0]) and count(t[2]) >= t[3]:
			_give(t[0], t[4])
			n_title = 5.0
			return


func _give(name_: String, xp: int) -> void:
	main.progress.titles.append(name_)
	if main.progress.title == "":
		main.progress.title = name_
	main.fx.sound("vira", 1.1, -3.0)
	main._gain(xp)
	main._msg("TÍTULO NOVO: %s   +%d" % [name_, xp], 4.0)
	main.progress.save()


# ---------- procurados ----------
var spots := {}

# sempre o mesmo lugar para cada um: terra firme, longe do começo e cada vez mais distante
func spot(i: int) -> Vector2:
	var w = main.world
	if i / 5 != w.planet:
		return Vector2(INF, INF)
	if spots.has(i):
		return spots[i]
	for k in 60:
		var a := deg_to_rad((i % 5) * 72.0 + w.planet * 31.0 + k * 29.0)
		var p: Vector2 = w.spawn + Vector2(cos(a), sin(a)) * (1400.0 + (i % 5) * 1100.0 + k * 140.0)
		var h: float = w._raw(p.x, p.y)
		var flat: float = maxf(absf(w._raw(p.x + 14, p.y) - h), absf(w._raw(p.x, p.y + 14) - h))
		if h > 6.0 and h < 120.0 and flat < 5.0:
			spots[i] = p
			return p
	return Vector2(INF, INF)


func open_planet(k: int) -> bool:
	return main.progress.ended != "" or k <= main.progress.chapter


func hunt(i: int) -> void:
	main.progress.hunt = str(i)
	main.progress.save()
	var p := spot(i)
	if p.x == INF:
		main._msg("%s está em %s. Viaje até lá." % [WANTED[i][0], main.World.Planets.LIST[i / 5]["name"]], 4.0)
	else:
		main.bigmap.target = p
		main._msg("%s foi visto perto daqui. Marquei no mapa." % WANTED[i][0], 3.5)


func hunt_text() -> String:
	if main.progress.hunt == "":
		return ""
	var i := int(main.progress.hunt)
	var p := spot(i)
	if p.x == INF:
		return "Procurado: %s, em %s" % [WANTED[i][0], main.World.Planets.LIST[i / 5]["name"]]
	var d: float = p.distance_to(main.world.to_abs(main.player.global_position))
	return "Procurado: %s  -  %s" % [WANTED[i][0], "%d m" % int(d) if d < 1000.0 else "%.1f km" % (d / 1000.0)]


# chegou perto: ele aparece
func meet() -> bool:
	if main.progress.hunt == "" or main.espaco.on or main.in_room:
		return false
	var i := int(main.progress.hunt)
	var p := spot(i)
	if p.x == INF or p.distance_to(main.world.to_abs(main.player.global_position)) > 38.0 or main.player.altitude() > 45.0:
		return false
	_face_off(i, p)
	return true


func look_of(i: int) -> Dictionary:
	var over: Dictionary = WANTED[i][6]
	if over.is_empty():
		# a sombra copia você, só que apagada
		var c: Dictionary = main.player.look.duplicate()
		for k in ["c1", "c2", "c3"]:
			c[k] = 6
		c["skin"] = 5
		c["hairc"] = 0
		c["tipc"] = 0
		c["iris"] = 4
		c["mood"] = 4
		c["eyes"] = 2
		return c
	var d: Dictionary = Look.preset("Humano" if over.get("skin", 0) < 6 else "Abissal")
	d["extra"] = 0
	d["tail"] = 0
	d["race"] = "Humano"
	d["marks"] = 0
	d.merge(over, true)
	var pr: String = WANTED[i][5]
	if pr.begins_with("acess:"):
		d["acess"] = int(pr.get_slice(":", 1))
	return Look.full(d)


func _face_off(i: int, p: Vector2) -> void:
	var q: Array = WANTED[i]
	main.fight = {"id": "", "kind": "procurado", "left": 0, "at": p, "who": i}
	main.fight_wait = 99.0
	main.player.flying = false
	var k: int = i / 5
	main._spawn_enemy({"name": q[0], "look": look_of(i), "hp": STARS[i % 5], "beat": 14.0 + 4.0 * (i % 5), "style": q[2], "size": 1.0 if k < 4 else 1.08, "wanted": true})
	await main._say(q[0], q[3])
	if is_instance_valid(main.enemy):
		main.enemy.cooldown = 0.6
		main.locked = true
	main.fx.voice("voz_impeto", 0.9)


func caught(i: int) -> void:
	var q: Array = WANTED[i]
	main.progress.wanted[str(i)] = 1
	main.progress.hunt = ""
	main.progress.honor += 4
	main.bigmap.target = Vector2(INF, INF)
	await main._say("" if i == 24 else q[0], q[4])
	main._gain(180 + 70 * (i % 5) + 160 * (i / 5))
	main.fx.sound("quest")
	var pr: String = q[5]
	if pr.begins_with("tit:"):
		_give(pr.substr(4), 100)
	else:
		var what: String = Look.ACESS[int(pr.get_slice(":", 1))] if pr.begins_with("acess:") else "aura " + Look.AURA_NAMES[int(pr.get_slice(":", 1))].to_lower()
		main._msg("%s, preso!\nLiberou no criador: %s" % [q[0], what], 5.0)
	main.progress.save()


# ---------- arena sem fim ----------
func arena(pl: Dictionary) -> void:
	main.talking = true
	main._free_touch()
	var c: int = await main.talk.ask("Arena sem fim", "Um atrás do outro, cada vez mais forte. Entre as rodadas dá para respirar um pouco. Seu recorde: rodada %d." % count("rodada"), ["Pode mandar!", "Hoje não"])
	main.talking = false
	if c != 0:
		return
	round_n = 0
	main.fight = {"id": "", "kind": "torre", "left": 1, "at": pl["pos"]}
	main.fight_wait = 0.8


func next_round() -> void:
	round_n += 1
	var here: Vector2 = main.world.to_abs(main.player.global_position)
	if here.distance_to(main.fight["at"]) > 70.0:
		main.fight = {}
		main._msg("Você saiu da arena na rodada %d" % round_n, 3.0)
		return
	var pl = main.player
	if round_n > 1:
		pl.hp = minf(pl.max_hp, pl.hp + pl.max_hp * 0.2)
		pl.stamina = pl.max_stamina
		main._gain(16 + 7 * round_n)
		main.fx.ring(pl.global_position + Vector3(0, 0.3, 0), Color(0.5, 1.0, 0.6, 0.9), 2.4)
	var rec := best("rodada", round_n)
	var st: Array = ["trovao", "muralha", "atirador", "piao", "fera"]
	if round_n % 5 == 0:
		# a cada cinco, volta alguém que você já conhece
		var ids: Array = main.progress.wanted.keys()
		if round_n % 10 == 0:
			# e a cada dez, um chefe da história que já conhece a sua cara
			var top: int = 4 if main.progress.ended != "" else main.progress.chapter - 1
			if top >= 0:
				var k := mini(randi() % (top + 1), 3)
				var ch: Dictionary = main.Story.CH[k]
				main._spawn_enemy({"name": ch["boss"], "look": ch["look"], "hp": 2.0 + 0.05 * round_n, "beat": 20.0, "style": ["muralha", "trovao", "piao", "fera"][k]})
				main.fight["left"] = 1
				main._msg("RODADA %d\n%s veio cobrar" % [round_n, str(ch["boss"]).get_slice(",", 0)], 2.5)
				return
		var i: int = int(ids[randi() % ids.size()]) if not ids.is_empty() else -1
		main._spawn_enemy({"name": WANTED[i][0] if i >= 0 else "Campeão da Casa", "look": look_of(i) if i >= 0 else Look.random(), "hp": 1.5 + 0.05 * round_n, "beat": 10.0, "style": WANTED[i][2] if i >= 0 else st[round_n / 5 % 5], "size": 1.05})
	else:
		main._spawn_enemy()
		var e = main.enemy
		e.style = st[(round_n + randi()) % 5] if round_n > 2 else ""
		e.sty = e.STYLES[e.style]
		e.max_hp *= 0.65 + 0.07 * round_n
		e.hp = e.max_hp
		e.dmg *= 0.8 + 0.035 * round_n
	main.fight["left"] = 1
	main._msg("RODADA %d%s" % [round_n, "   RECORDE!" if rec and round_n > 1 else ""], 1.6)
