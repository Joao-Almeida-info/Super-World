extends Node
# O miolo da história: jantares, bilhetes e gente que aparece no caminho entre um capítulo e outro.
# ch/step = quando acontece; pl = planeta (se for outro); mentor = é com o mentor dali;
# tipo "bilhete" abre sozinho ao chegar; "luta" = quantos Cobradores depois da conversa
const Look = preload("res://scripts/look.gd")
var main
var npc: Node3D = null
var npc_id := ""
var idle := 0.0

const X := [
	{"id": "beto", "ch": 0, "step": 1, "who": "Beto", "goal": "Um menino quer falar com você na estrada", "ang": 60, "dist": 330,
		"look": {"kid": 1, "build": 0, "corpo": 2, "hair": 0, "hairc": 1, "face": 5, "eyes": 3, "cut": 0, "c1": 10, "c2": 7, "c3": 3, "skin": 3, "acess": 14},
		"lines": ["<olha>Você que é o cara que vai lutar com o Brann?", "<cintura>@Eu mesmo.", "<inclina>...Não tinha outro?", "<susto>@Ei!", "%ele:moedas", "%foco", "Eu apostei tudo que eu tenho em você. Três moedas.", "<peito>@Você apostou que eu ganho?", "<nega>Que você aguenta um minuto.", "<grita>@UM MINUTO?!", "<ombros>Pagava melhor.", "<pensa>@E para que é que você quer dinheiro?", "#silencio", "<triste>Os Cobradores levaram a bicicleta do meu pai. Ele entregava pão nela.", "Agora ele fica olhando para o lugar onde ela ficava.", "@...Como que ela é?", "<conta>Vermelha. Tem um adesivo de sapo.", "<peito>@Então muda a aposta. Bota tudo que eu ganho.", "<recua>Moço, eu tenho oito anos. Eu não sou burro."]},
	{"id": "jantar1", "ch": 1, "step": 0, "pl": 0, "who": "Mestra Ione", "mentor": true, "goal": "Janta com a Mestra Ione antes de viajar",
		"lines": ["<cintura>Aonde você pensa que vai?", "<ombros>@Para Rubra! A senhora acabou de me expulsar!", "<grita|recua>SEM JANTAR?!", "<coca>@...", "<aponta>Senta.", "#louca", "@A senhora pôs um prato a mais.", "É para a visita.", "@Que visita?", "Se eu soubesse não era visita, era compromisso.", "@Mas a senhora põe TODO DIA!", "E você acha que visita avisa?", "#fase1", "@Sabe o que eu reparei? A senhora nunca me chama pelo nome.", "Chamo, sim.", "@De quê?", "De {moleque|moleca}.", "@Isso não é nome, mestra!", "Era o nome do meu gato.", "@A senhora tinha um gato? Cadê ele?", "#silencio", "Saiu para dar uma volta.", "@...", "@Eu volto, tá? É só uma copa.", "#fase2", "Seca direito esse prato.", "@Esse já tá seco.", "Então seca de novo.", "#fase3", "#", "%ele:marmita", "<oferece>Leva. Tem um bilhete na tampa. Não é para ler agora.", "<pensa>@E se eu ler só o comec-", "<grita|recua>NÃO É PARA LER AGORA!"]},
	{"id": "bilhete1", "ch": 1, "step": 0, "tipo": "bilhete", "lines": ["%eu:bilhete=Se o Tavo cozinhar,\nfinge que come.:le", "%foco", "@'Se o Tavo cozinhar, finge que come.'"]},
	{"id": "sopa", "ch": 1, "step": 1, "who": "Tavo", "mentor": true, "goal": "O Tavo quer que você prove uma coisa",
		"lines": ["#graca", "%ele:prato", "<oferece+perto>Prova. Fui eu que fiz.", "%eu:colher", "<sim>@...Hum.", "%eu:", "<inclina>E aí?", "<pensa>@Tem gosto de... corrida.", "<abre>É de peixe!", "@Dá para sentir que ele correu.", "<peito>Correu nada, foi quase. Eu alcancei ele na curva.", "<olha>@O senhor correu atrás de um PEIXE?", "<joelho>...Devagar. Por causa do joelho."]},
	{"id": "ingresso", "ch": 1, "step": 2, "who": "Dona Lurdes", "goal": "Tem alguém na pista velha", "ang": 200, "dist": 620,
		"look": {"sex": 1, "corpo": 5, "hair": 10, "hairc": 3, "face": 4, "eyes": 7, "cut": 6, "c1": 8, "c2": 3, "skin": 4, "acess": 5},
		"lines": ["%ele:ingresso", "<oferece>Ingresso?", "<olha>@Tem corrida hoje?", "<nega>Não.", "@Amanhã?", "Também não.", "<pensa>@...E quando foi a última?", "Vai fazer trinta anos. Choveu bem na hora da largada.", "<susto>@E a senhora continua vendendo ingresso?!", "<abre>Claro! Vai que lota.", "<ombros>@Então me vê um.", "<nega>Esgotado.", "<olha>@Mas não tem ning-", "%foco", "Só tem esse, e tá reservado.", "@...'Tavo'.", "Ele saiu para buscar um guarda-chuva. Falou 'já volto'.", "#silencio", "<aponta>@Dona Lurdes... ele mora ali. Dá para ver a casa dele daqui.", "<lado>Dá. Ele acende a luz às seis.", "<triste>Vai ver ainda tá procurando o guarda-chuva."]},
	{"id": "jantar2", "ch": 2, "step": 0, "pl": 0, "who": "Mestra Ione", "mentor": true, "goal": "Volta para jantar com a Mestra Ione",
		"lines": ["<cintura>E a minha panela?", "@Que panela?", "<braços>...", "@O Tavo mandou eu falar isso.", "<aponta>Senta.", "#louca", "#fase7", "@Quem é o menino da foto?", "Cliente.", "#fase1", "@Com uma luva desse tamanho?", "Cliente pequeno.", "#silencio", "Foi a primeira luta dele. Perdeu e riu.", "#fase1", "@E a senhora?", "...", "Eu não ri.", "#fase2", "@...", "@Seca direito esse prato, mestra.", "...{Moleque|Moleca}.", "@E se eu perder?", "Perdeu, vem para casa. Come primeiro. O resto a gente vê.", "#fase3", "#"]},
	{"id": "bilhete2", "ch": 2, "step": 0, "tipo": "bilhete", "lines": ["%eu:bilhete=Leva casaco.:le", "%foco", "@'Leva casaco.'", "%eu:", "@...Podia ter mandado o casaco."]},
	{"id": "nave", "ch": 2, "step": 2, "who": "Mirel", "mentor": true, "goal": "A Mirel quer te mostrar a nave",
		"lines": ["<abre>Ela só precisa de uma asa! Aí ela voa!", "@Só uma?", "<conta>Uma asa, o motor, o chão...", "@O chão?", "<ombros>Dá para ver a neve por dentro.", "@E por que você quer tanto sair daqui?", "#silencio", "<lado>Todo mundo que eu conheço passou por aqui. Ninguém ficou.", "@...", "<abre>Mas ó, a buzina funciona!", "@Buzina ela.", "<triste>...Era a asa que segurava a buzina."]},
	{"id": "traicao", "ch": 3, "step": 0, "pl": 2, "who": "Mirel", "goal": "A Mirel marcou um encontro longe da vila", "ang": 130, "dist": 480, "luta": 4,
		"lines": ["<olha>Passo trinta e seis!", "@Já? A gente pulou uns vinte.", "<aponta>Esse é rápido. Fica parado bem aí.", "@Aqui?", "Mais para a esquerda.", "@Assim?", "#silencio", "<costas>...Desculpa."],
		"depois": ["#silencio", "<triste+costas>...", "@Por quanto?", "Uma asa. Da nave.", "@...", "@Esse era o passo trinta e seis?", "<frente+triste>Era. O trinta e sete é pedir desculpa. Eu nunca cheguei nesse.", "@Cadê a asa?", "<aponta>Joguei na cabeça de um deles.", "@A nave não voa sem asa.", "<triste>Eu sei.", "<oferece+perto>@Passo trinta e oito.", "<susto>Não tem trinta e oito.", "@Agora tem. Me ajuda a levantar.", "@...", "<ombros>@Eu já tô de pé. Mas ajuda."]},
	{"id": "jantar3", "ch": 3, "step": 0, "pl": 0, "who": "Mestra Ione", "mentor": true, "goal": "Janta em casa antes de Viridia",
		"lines": ["<perto>Tá {magro|magra}.", "@Eu fui de queijo.", "<aponta>Senta.", "#louca", "@A Mirel me vendeu.", "E você?", "@Chamei ela para ir com a gente.", "...Hm.", "#fase1", "@Fiz errado?", "Seca o prato.", "#fase2", "@Mestra... eu só vou fechar o olho um minu-", "#ninar", "#fase4", "...", "Dormiu em pé.", "#fase5", "Amanhã eu te conto uma coisa.", "#silencio", "Amanhã.", "#fase6", "#"]},
	{"id": "bilhete3", "ch": 3, "step": 0, "tipo": "bilhete", "lines": ["#silencio", "%eu:bilhete=Devagar com\nesse coração.:le", "%foco", "@'Devagar com esse coração.'", "%eu:", "@..."]},
	{"id": "mao", "ch": 3, "step": 2, "who": "Luma", "mentor": true, "goal": "A Luma ficou para trás. Vai ver se está tudo bem",
		"lines": ["<costas>Já vou! Só tô vendo a... a grama.", "@Você é forte assim desde quando?", "<frente+nega>Eu não sou forte.", "@Luma. Você tá segurando uma maçaneta.", "%ele:macaneta", "%foco", "...", "@Cadê a porta?", "<coca>Voou.", "#silencio", "<triste>Eu tinha uma amiga. A gente brincava de apertar a mão, para ver quem soltava primeiro.", "@Quem soltou?", "<lado>Eu apertei.", "@...Doeu?", "Ela disse que não. Usa luva até hoje.", "@Por isso é sempre o vento.", "<peito>O vento não machuca ninguém de propósito."]},
	{"id": "cafe", "ch": 4, "step": 1, "who": "Dona Cema", "goal": "Uma senhora está te chamando, perto da vila", "ang": 25, "dist": 300,
		"look": {"sex": 1, "corpo": 4, "hair": 9, "hairc": 11, "face": 5, "eyes": 0, "cut": 7, "c1": 10, "c2": 4, "skin": 7, "acess": 6},
		"lines": ["%ele:cafe", "<cintura>Você é quem vai bater no Barão?", "<coca>@Sou.", "Bate depois do café. É a hora que eu levo.", "@A senhora leva café para o Barão?", "Toda noite. Ele fica lá empurrando aquela porta.", "@Há trinta anos.", "<conta>Trinta anos de café.", "@E o que tem do outro lado?", "Ninguém sabe. Ele fala que é um lugar onde ninguém perde.", "#silencio", "@...E ele gosta do café?", "<ombros>Toma tudo. Mas reclama que falta gengibre."]},
	{"id": "troco", "ch": 4, "step": 3, "who": "Beto", "goal": "Alguém conhecido veio de longe te ver", "ang": 310, "dist": 260,
		"look": {"kid": 1, "build": 0, "corpo": 2, "hair": 0, "hairc": 1, "face": 5, "eyes": 3, "cut": 0, "c1": 10, "c2": 7, "c3": 3, "skin": 3, "acess": 14},
		"lines": ["<abre>EI! MOÇO DO UM MINUTO!", "<susto>@Beto?! Como é que você veio parar em Umbra?", "<lado>De carona. Com uma moça numa nave sem asa. Não quero falar disso.", "<cintura>@E a bicicleta?", "<abre>Voltou! Meu pai já caiu duas vezes, de tão feliz.", "%ele:moedas", "%foco", "Eu vim apostar em você de novo.", "<ri>@Que eu aguento um minuto?", "<nega>Que você volta.", "#silencio", "@...E quanto tá pagando?", "Nada. Ninguém quis apostar contra.", "@...", "<oferece+perto>Guarda para mim. É tudo que eu tenho.", "<triste>@Beto, eu não sei se eu-", "<peito>Então. Agora você tem que vir me devolver."]},
]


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
