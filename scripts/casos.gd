extends Node
# CASOS DA GUILDA: gente com um problema de verdade, um de cada vez. Cada caso tem começo, meio e fim, e muda alguma coisa em alguém.
# passo: fala (com quem, onde), acha (coisas no chão), luta (bandidos ou uma pessoa), fica (parado, ouvindo), noite (só depois que escurece)
const Look = preload("res://scripts/look.gd")
const Objetos = preload("res://scripts/objetos.gd")
var main

const CASOS := [
	{"id": "sanfona", "nome": "A sanfona do seu Nonato", "quem": "Seu Nonato", "look": {"corpo": 5, "face": 4, "hair": 7, "hairc": 3, "beard": 3, "c1": 11, "cut": 1}, "onde": ["lago", 26.0, 0.6],
		"abre": ["<olha>Você é o da guilda.", "@Sou.", "%ele:moedas", "<oferece>Toma, adiantado. Eu sei como você é.", "@O que sumiu?", "Três botões da minha sanfona. O vento levou para o lado dos bambus.", "<triste>Sem eles ela só sabe tocar metade da música."],
		"passos": [
			{"t": "acha", "n": 3, "coisa": Color(0.95, 0.90, 0.78), "onde": ["bambuzal", 0.0, 0.0], "raio": 22.0, "txt": "Ache os três botões no bambuzal", "nome": "Botão"},
			{"t": "fala", "txt": "Leve os botões ao seu Nonato", "falas": ["<olha>Deixa eu ver. Um, dois, três.", "@Falta algum?", "Falta a minha mulher para dançar. Mas isso não é serviço seu.", "Volta de noite, que eu toco para você."]},
			{"t": "fica", "noite": true, "seg": 14.0, "txt": "Volte à noite e escute", "msg": "Ele toca devagar. A mesma música, inteira."}],
		"fim": ["Ela errava esse pedaço toda vez.", "@Que pedaço?", "<riso>O do meio. Pisava no meu pé e ria.", "<olha>Obrigado, viu. Fazia tempo que eu não chegava no fim."], "xp": 260, "obj": "sanfona"},
	{"id": "ovo", "nome": "Um ovo por dia", "quem": "Dona Zefa", "look": {"sex": 1, "corpo": 4, "hair": 10, "hairc": 11, "c1": 24}, "onde": ["vila", 58.0, 2.1],
		"abre": ["Some um ovo por dia. Um. Quem rouba um ovo só?", "@Raposa leva a galinha.", "Pois é. E deixa a porteira fechada.", "%ele:moedas", "<oferece>Fica aqui hoje de noite e vê quem é."],
		"passos": [
			{"t": "fica", "noite": true, "seg": 16.0, "txt": "Vigie o galinheiro à noite, sem se mexer", "msg": "Um barulhinho na cerca. Alguém pequeno."},
			{"t": "fala", "quem": "Quico", "look": {"kid": 1, "corpo": 2, "hair": 2, "hairc": 1, "c1": 8, "skin": 3}, "onde": ["vila", 63.0, 2.2], "txt": "Fale com quem estava na cerca", "falas": ["<susto>Não bate.", "@Eu não bato.", "É para o meu irmão. Ele tá doente, e ovo tem força.", "@Por que não pediu?", "<baixa>Pedir ela ia dar. Aí ela ia saber que a gente não tem."],
				"pergunta": "O que você diz para a Dona Zefa?", "op": [["Contar que foi o menino", ["@Eu vou contar.", "<triste>...Tá bom."], "contou"], ["Dizer que foi uma raposa", ["@Foi uma raposa.", "Raposa não abre porteira.", "@Essa abre."], "raposa"]]}],
		"fim_op": {"contou": ["O Quico? O pequeno?", "<baixa>Mais eu dou três por dia para o cachorro comer casca.", "Leva essa cesta para mim. Diz que sobrou."], "raposa": ["Raposa.", "@Raposa.", "<olha>E essa raposa, tá precisando de quantos ovos?", "@Dois. Tem um irmão.", "<riso>Então eu esqueço a porteira aberta."]}, "xp": 280},
	{"id": "manta", "nome": "Encomenda para a neve", "quem": "Dona Marta", "look": {"sex": 1, "corpo": 5, "face": 4, "hair": 9, "hairc": 3, "c1": 30, "acess": 1}, "onde": ["vila", 72.0, 4.0],
		"abre": ["Você vai longe, né?", "@Vou aonde pagam.", "%ele:moedas", "<oferece>Então leva essa manta para a Selka, na Serra Branca. É a moça que guarda o lago.", "@Ela pediu?", "Não. Ela nunca pede. Por isso que eu mando."],
		"passos": [
			{"t": "fala", "quem": "Selka", "heroi": "Selka", "onde": ["gelo", 104.0, 0.9], "txt": "Leve a manta para a Selka, no lago congelado", "falas": ["Você está pisando torto. O gelo é fino desse lado.", "@Trouxe isso. É da Dona Marta.", "<olha>...", "Ela ainda acha que eu passo frio.", "@Passa?", "<baixa>Agora não.", "Já que veio: tem uma coisa acesa debaixo do gelo, no meio do lago. Eu guardo ela tem nove anos.", "@O que é?", "Nunca bati para ver. Você tem cara de quem bate."]}],
		"volta": true, "fim": ["Ela pegou?", "@Pegou.", "Falou alguma coisa?", "@Falou que agora não passa frio.", "<riso>Aquela ali não fala isso nem dormindo.", "<olha>Obrigada por não inventar."], "xp": 420},
	{"id": "placas", "nome": "O vigia que não dorme", "quem": "Cabo Elias", "look": {"corpo": 1, "build": 1, "hair": 15, "hairc": 1, "beard": 2, "c1": 6, "acess": 3}, "onde": ["templo", 60.0, 5.2],
		"abre": ["Senha.", "@Eu sou da guilda.", "<olha>...Serve.", "O meu esquadrão saiu para a ruína e ficou de voltar no jantar. Eu fiquei na guarda.", "@Quando foi isso?", "Hoje.", "@A sua barba não é de hoje.", "<baixa>Vai lá ver se eles precisam de alguma coisa. Por favor."],
		"passos": [
			{"t": "luta", "n": 3, "onde": ["ruina", 0.0, 0.0], "txt": "Vá até a ruína"},
			{"t": "acha", "n": 3, "coisa": Color(0.72, 0.74, 0.80), "onde": ["ruina", 0.0, 0.0], "raio": 13.0, "txt": "Procure sinal do esquadrão na ruína", "nome": "Plaquinha", "achou": ["Sargento Moura.", "Dário. Tem um coração riscado atrás.", "Bento. Está com o cadarço amarrado nela."]},
			{"t": "fala", "txt": "Volte até o Cabo Elias", "falas": ["Eles vêm?"], "pergunta": "Eles vêm?", "op": [["Entregar as plaquinhas", ["%eu:moedas", "@Não.", "#silencio", "...", "O Bento amarrava tudo com cadarço. Até a marmita."], "verdade"], ["Dizer que estão a caminho", ["@Tão vindo.", "<olha>Você demorou para responder.", "@Demorei.", "<baixa>Então deixa eu ficar mais um pouco."], "mentira"]]}],
		"fim_op": {"verdade": ["Eu posso sair da guarda, então.", "@Pode.", "<triste>Faz onze anos que ninguém me falava isso."], "mentira": ["Se passar por lá de novo, avisa que o jantar esfriou.", "@Aviso.", "<olha>Eu sei, viu. Eu só não consigo ser o que vai dormir."]}, "xp": 460},
	{"id": "peso", "nome": "O preço do ferreiro", "quem": "Seu Ariovaldo", "look": {"corpo": 3, "build": 3, "hair": 0, "beard": 4, "hairc": 11, "c1": 13}, "onde": ["vila", 66.0, 3.2],
		"abre": ["Você cobra caro.", "@O senhor sempre fala isso.", "E sempre chamo. Tem três homens querendo a minha forja. Dizem que é dívida.", "@É?", "Era do meu pai. Eu já paguei duas vezes."],
		"passos": [
			{"t": "luta", "n": 3, "onde": ["vila", 210.0, 3.2], "txt": "Espere os cobradores na estrada"},
			{"t": "fala", "txt": "Volte à forja", "falas": ["Foram?", "@Foram. Deixaram o papel.", "%eu:recibo", "<olha>Olha só. Assinado por mim, com quinze anos.", "@O senhor sabia o que era?", "Sabia nada. Eu queria que o meu pai parasse de chorar."]}],
		"fim": ["Eu fiz uma espada, uma vez, para matar quem escreveu isso.", "@Matou?", "Subi a montanha grande com ela nas costas. Lá em cima eu olhei para baixo e não achei mais o caminho da raiva.", "Larguei no buraco do topo. Se um dia você tiver braço para aquilo, é sua."], "xp": 440},
	{"id": "flor", "nome": "A flor de quem?", "quem": "Iara-7", "heroi": "Iara-7", "onde": ["encosta", 64.0, 1.4],
		"abre": ["Bom dia. Você sabe de quem é esta flor?", "@Não.", "Eu acordei com ela na mão. A oficina estava vazia. Faz dois anos, quatro meses e nove dias.", "@A flor não murchou.", "<olha>Eu troco a água. Não é o certo?", "%ele:moedas", "<oferece>Descubra quem me deu, por favor."],
		"passos": [
			{"t": "acha", "n": 4, "coisa": Color(0.90, 0.66, 0.30), "onde": ["ruina2", 0.0, 0.0], "raio": 14.0, "txt": "Procure a oficina onde ela acordou", "nome": "Peça", "achou": ["Uma engrenagem. Pequena, lixada à mão.", "Um bilhete molhado. Dá para ler: 'se eu não chegar a tempo'.", "Uma cadeira virada para a bancada. O assento está gasto.", "Um vaso. Vazio, com terra."]},
			{"t": "fala", "txt": "Conte para a Iara-7", "falas": ["Você achou a pessoa?", "@Achei a cadeira.", "Uma cadeira não dá flor.", "@Quem fez você sentava nela. Muito tempo. Ele estava doente e sabia.", "<olha>Então ele me deu a flor e foi embora?", "@Ele queria que você acordasse com alguma coisa na mão."]}],
		"fim": ["Eu tenho um vazamento.", "@Onde?", "<baixa>No olho. Não consta no manual.", "#silencio", "Vou plantar. Se eu ficar segurando, ela não cresce.", "Obrigada. Você devia trocar a sua água também."], "xp": 480},
	{"id": "tiburcio", "nome": "A última luta de Tibúrcio", "quem": "Tibúrcio", "look": {"corpo": 5, "face": 4, "build": 2, "hair": 21, "hairc": 3, "beard": 3, "c1": 1}, "onde": ["encosta", 90.0, 4.4],
		"abre": ["Moço. Você bate em velho?", "@Só se pagarem.", "%ele:moedas", "<riso>Eu pago!", "Eu fui campeão quarenta anos atrás. Hoje todo mundo segura o soco comigo. Até a minha neta.", "@O senhor quer que eu bata.", "Quero que não segure."],
		"passos": [{"t": "luta", "chefe": {"name": "Tibúrcio", "hp": 1.5, "beat": 14.0, "style": "mestre", "size": 1.0}, "onde": ["encosta", 90.0, 4.4], "txt": "Lute com o Tibúrcio, sem segurar", "falas": ["Vem inteiro, hein!"]}],
		"fim": ["<riso>Ai. AI! Doeu!", "@Doeu.", "Doeu mesmo!", "<olha>Fazia tempo que eu não era alguém para derrubar.", "Se a minha neta perguntar, eu caí da escada.", "@Ela vai acreditar?", "Não. Ela vai ficar com inveja."], "xp": 520},
	{"id": "estrada", "nome": "O caminho da escola", "quem": "Professora Celina", "look": {"sex": 1, "corpo": 1, "hair": 25, "hairc": 0, "c1": 17, "acess": 1}, "onde": ["vila", 80.0, 5.4],
		"abre": ["Tenho onze alunos. Hoje vieram quatro.", "@Doença?", "Medo. Tem gente parada na estrada de cima, contando criança.", "%ele:moedas", "<oferece>É o dinheiro do giz. A gente escreve no chão até o mês que vem."],
		"passos": [
			{"t": "luta", "n": 4, "onde": ["vila", 420.0, 5.4], "txt": "Limpe a estrada de cima"},
			{"t": "fala", "txt": "Avise a professora", "falas": ["Pode passar?", "@Pode.", "<olha>Você sabe ler?", "@Sei.", "Quem te ensinou?", "@A mestra. Com receita de bolo."]}],
		"fim": ["%eu:moedas", "<oferece>@Pega de volta. É o do giz.", "Você não trabalha de graça. Todo mundo diz.", "@Não é de graça. Põe o meu nome na chamada.", "<riso>Você ia faltar todo dia.", "@Ia."], "xp": 460},
]

var no: Node3D                # quem está no lugar agora
var no_id := ""
var coisas: Array = []
var fica_t := 0.0
var t := 0.0
var tocando := false
var perto_msg := ""


func _p() -> Dictionary:
	return main.progress.n


func feito(id: String) -> bool:
	return _p().has("caso_" + id)


# o caso em andamento, ou o próximo que alguém quer contar
func atual() -> Dictionary:
	if main.world.planet != 0 or main.progress.step == 0 and main.progress.chapter == 0:
		return {}
	var em: String = str(_p().get("caso_em", ""))
	for c in CASOS:
		if c["id"] == em:
			return c
	for c in CASOS:
		if not feito(c["id"]):
			return c
	return {}


func aberto() -> bool:
	return str(_p().get("caso_em", "")) != ""


func _passo() -> int:
	return int(_p().get("caso_passo", 0))


func _etapa(c: Dictionary) -> Dictionary:
	var l: Array = c["passos"]
	return l[_passo()] if aberto() and _passo() < l.size() else {}


# ---------------------------------------------------------------- lugares
var lugar_memo := {}
func lugar(q: Array) -> Vector2:
	var k := str(q)
	if lugar_memo.has(k):
		return lugar_memo[k]
	var w = main.world
	var base: Vector2 = w.spawn
	match q[0]:
		"gelo":
			base = w.gelo0
		"ruina", "ruina2":
			var a: Dictionary = w.nearest("ruina", w.spawn)
			if q[0] == "ruina2" and not a.is_empty():
				a = w.nearest("ruina", w.spawn, {a["id"]: true})
			if not a.is_empty():
				base = a["pos"]
		"vila":
			pass
		_:
			for s in w.sitios:
				if s["tipo"] == q[0]:
					base = s["pos"]
	var p := base + Vector2.from_angle(float(q[2])) * float(q[1])
	if float(q[1]) > 0.0:
		# um chão bom perto dali: seco, sem barranco
		for i in 30:
			var c := base + Vector2.from_angle(float(q[2]) + i * 0.45 * (1.0 if i % 2 else -1.0)) * (float(q[1]) + (i / 6) * 9.0)
			var h: float = w.height(c.x, c.y)
			if h > 4.0 and absf(w.height(c.x + 4.0, c.y) - h) < 1.6 and absf(w.height(c.x, c.y + 4.0) - h) < 1.6 and not w.is_water(c.x - w.ox, c.y - w.oz):
				p = c
				break
	lugar_memo[k] = p
	return p


func _onde(c: Dictionary) -> Vector2:
	var e := _etapa(c)
	return lugar(e["onde"]) if e.has("onde") else lugar(c["onde"])


func alvo() -> Vector2:
	var c := atual()
	return Vector2(INF, INF) if c.is_empty() else _onde(c)


func texto() -> String:
	var c := atual()
	if c.is_empty():
		return ""
	if not aberto():
		return "%s quer falar com você" % c["quem"]
	var e := _etapa(c)
	if e.is_empty():
		return "Fale com %s" % c["quem"]
	var tx: String = e["txt"]
	if e["t"] == "acha":
		tx += "  %d/%d" % [int(e["n"]) - _restam(e), int(e["n"])]
	if e.get("noite", false) and main.world.night < 0.55:
		tx += "  (de noite)"
	return tx


func _restam(e: Dictionary) -> int:
	return int(e["n"]) - int(_p().get("caso_achou", 0))


# ---------------------------------------------------------------- a cada instante
func tick(delta: float) -> void:
	t -= delta
	if not main.started or main.testing or main.espaco.on or main.masmorra != null or main.in_room:
		_solta()
		return
	var c := atual()
	if c.is_empty():
		_solta()
		return
	var e := _etapa(c)
	var p := _onde(c)
	var d: float = p.distance_to(main.world.to_abs(main.player.global_position))
	var tipo: String = e.get("t", "fala")
	# gente
	var quer := ""
	if d < 150.0 and tipo in ["fala", "fica"] or d < 150.0 and tipo == "luta" and e.has("chefe"):
		quer = "%s:%d" % [c["id"], _passo()]
	if quer != no_id and not main.talking:
		_solta()
		if quer != "":
			var q := e if e.has("quem") else c
			no = main.saga.make({"who": q["quem"], "look": _look(q), "ch": 0}, p)
			no_id = quer
	alinha(main.world, no, p)
	for x in coisas:
		alinha(main.world, x[0], x[2])
	if main.talking or main.player_dead:
		return
	match tipo:
		"acha":
			if d < 120.0:
				_poe(e, p)
				_cata(e)
			elif not coisas.is_empty():
				_limpa()
		"luta":
			if d < 26.0 and main.fight.is_empty() and not is_instance_valid(main.enemy) and main.player.altitude() < 20.0:
				_luta(c, e, p)
		"fica":
			if d < 7.0 and main.player.grounded and not main.player.flying and main.player.velocity.length() < 0.4 and not (e.get("noite", false) and main.world.night < 0.55):
				if fica_t == 0.0:
					main._msg("Fique parado e espere", 2.0)
				fica_t += delta
				if c.get("obj", "") == "sanfona" and not tocando:
					tocando = true
					main.fx.sound("sanfona", 1.0, -4.0)
				if fica_t >= float(e["seg"]):
					fica_t = 0.0
					main._msg(e["msg"], 4.0)
					_anda(c)
			else:
				fica_t = 0.0
				tocando = false


# viagem pelo mapa troca a origem do mundo: quem já estava em pé volta para o lugar dele
static func alinha(w, n, p: Vector2) -> void:
	if n == null or not is_instance_valid(n):
		return
	var x: float = p.x - w.ox
	var z: float = p.y - w.oz
	if absf(n.global_position.x - x) > 3.0 or absf(n.global_position.z - z) > 3.0:
		n.global_position = Vector3(x, w.ground(x, z), z)


func _look(q: Dictionary) -> Dictionary:
	if q.has("heroi"):
		for h in Look.HEROES:
			if h["name"] == q["heroi"]:
				var x: Dictionary = h.duplicate()
				x.erase("name")
				x.erase("bio")
				return x
	return q["look"]


func _solta() -> void:
	if is_instance_valid(no):
		no.queue_free()
	no = null
	no_id = ""
	_limpa()


func _limpa() -> void:
	for x in coisas:
		if is_instance_valid(x[0]):
			x[0].queue_free()
	coisas.clear()


# coisas pequenas no chão: um brilho curto, de vez em quando, para o olho achar
func _poe(e: Dictionary, p: Vector2) -> void:
	if not coisas.is_empty() or _restam(e) <= 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(e["txt"]))
	for i in int(e["n"]):
		var a := TAU * i / float(e["n"]) + r.randf() * 0.9
		var q := p + Vector2.from_angle(a) * float(e["raio"]) * r.randf_range(0.45, 1.0)
		if i < int(_p().get("caso_achou", 0)):
			continue
		var m := MeshInstance3D.new()
		var b := CylinderMesh.new()
		b.top_radius = 0.10
		b.bottom_radius = 0.10
		b.height = 0.035
		b.radial_segments = 14
		m.mesh = b
		m.material_override = main.player._plain(e["coisa"], 0.0, false, 0.0)
		main.add_child(m)
		var x: float = q.x - main.world.ox
		var z: float = q.y - main.world.oz
		m.global_position = Vector3(x, main.world.ground(x, z) + 0.05, z)
		m.rotation = Vector3(0.25, r.randf() * TAU, 0.15)
		coisas.append([m, r.randf() * 2.0, q])


func _cata(e: Dictionary) -> void:
	var pp: Vector3 = main.player.global_position
	for x in coisas:
		if not is_instance_valid(x[0]):
			continue
		x[1] -= get_process_delta_time()
		if x[1] <= 0.0:
			x[1] = 1.7
			main.fx._card(main.fx.S_STAR, x[0].global_position + Vector3(0, 0.15, 0), 0.10, 2.0, 0.4, Color(1, 1, 0.85, 0.9))
		if x[0].global_position.distance_to(pp) < 1.7 and main.player.grounded:
			x[0].queue_free()
			coisas.erase(x)
			var n := int(_p().get("caso_achou", 0))
			_p()["caso_achou"] = n + 1
			main.fx.sound("moeda", 1.1, -5.0)
			main.ajustes.buzz(18)
			var l: Array = e.get("achou", [])
			main._msg(l[n] if n < l.size() else "%s: %d de %d" % [e["nome"], n + 1, int(e["n"])], 3.6 if n < l.size() else 1.6)
			if _restam(e) <= 0:
				_limpa()
				_anda(atual())
			return


func _luta(c: Dictionary, e: Dictionary, p: Vector2) -> void:
	if e.has("chefe"):
		var b: Dictionary = e["chefe"].duplicate()
		b["look"] = main.saga._look({"look": _look(c), "ch": 0})
		b["wanted"] = true
		main.talking = true
		main.fight = {"id": "", "kind": "caso", "left": 0, "at": p}
		main.fight_wait = 99.0
		main.player.flying = false
		_solta()
		main._spawn_enemy(b)
		await main._say(c["quem"], e["falas"])
		if is_instance_valid(main.enemy):
			main.enemy.cooldown = 0.6
			main.locked = true
	else:
		main.fight = {"id": "", "kind": "caso", "left": int(e["n"]), "at": p}
		main.fight_wait = 0.5


# chamado quando a luta do caso acaba
func venceu() -> void:
	main.fx.sound("quest")
	_anda(atual())


func _anda(_c: Dictionary) -> void:
	_p()["caso_passo"] = _passo() + 1
	_p()["caso_achou"] = 0
	main.goal_key = ""
	main.fx.sound("bipe", 1.6, -8.0)
	main.progress.save()


func usa() -> Dictionary:
	if not is_instance_valid(no) or main.player.global_position.distance_to(no.global_position) > 3.2:
		return {}
	var e := _etapa(atual())
	if e.get("t", "") == "fica" and e.get("noite", false) and main.world.night < 0.55:
		return {"kind": "caso_noite", "id": no_id, "label": "Esperar a noite", "npc": no}
	if e.get("t", "fala") != "fala":
		return {}
	return {"kind": "caso", "id": no_id, "label": "Conversar", "npc": no}


# senta do lado e deixa a tarde passar: ninguém precisa ficar quinze minutos olhando para o céu
func espera_noite() -> void:
	var pl = main.player
	var w = main.world
	main.talking = true
	main._free_touch()
	pl.gesture("p/senta")
	main._msg("A tarde passa.", 4.0)
	var de: float = w.clock
	var falta := fposmod(0.785 - de, 1.0)
	var k := 0.0
	while k < 1.0:
		await get_tree().process_frame
		if not is_instance_valid(pl) or pl.dead or not main.started:
			break
		k = minf(1.0, k + get_process_delta_time() / 5.0)
		w.clock = fposmod(de + falta * smoothstep(0.0, 1.0, k), 1.0)
	main.talking = false
	main.progress.save()


func conversa() -> void:
	var c := atual()
	if c.is_empty():
		return
	# toque repetido bem na hora em que o passo muda: não há mais o que conversar aqui
	if aberto() and not _etapa(c).is_empty() and _etapa(c).get("t", "fala") != "fala":
		return
	if not aberto():
		await main._say(c["quem"], c["abre"])
		_p()["caso_em"] = c["id"]
		_p()["caso_passo"] = 0
		_p()["caso_achou"] = 0
		main._msg("CASO: %s" % c["nome"], 3.0)
		main.fx.sound("pagina", 1.0, -4.0)
		main.progress.save()
		return
	var e := _etapa(c)
	if not e.is_empty():
		var q: String = e.get("quem", c["quem"])
		if e.has("op"):
			var antes: Array = e["falas"]
			if not antes.is_empty():
				await main._say(q, antes)
			main.talking = true
			var i: int = await main.talk.ask(q, e["pergunta"], e["op"].map(func(x): return x[0]))
			main.talking = false
			await main._say(q, e["op"][i][1])
			_p()["caso_op_" + c["id"]] = i + 1
		else:
			await main._say(q, e["falas"])
		_anda(c)
		# o último passo já é com quem pediu: a conversa termina ali mesmo
		if _etapa(c).is_empty() and q == c["quem"]:
			await _fecha(c)
		return
	await _fecha(c)


func _fecha(c: Dictionary) -> void:
	var fim: Array = c.get("fim", [])
	if c.has("fim_op"):
		for x in c["passos"]:
			if x.has("op"):
				fim = c["fim_op"][x["op"][maxi(int(_p().get("caso_op_" + c["id"], 1)) - 1, 0)][2]]
	await main._say(c["quem"], fim)
	_p()["caso_" + c["id"]] = 1
	_p()["caso_em"] = ""
	_p()["caso_passo"] = 0
	_p()["casos"] = int(_p().get("casos", 0)) + 1
	main.progress.honor += 4
	main._gain(int(c["xp"]))
	main._msg("CASO FECHADO: %s   +%d" % [c["nome"], int(c["xp"])], 4.0)
	main.fx.sound("quest")
	main.goal_key = ""
	main.progress.save()
