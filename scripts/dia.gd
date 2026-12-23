extends RefCounted
# Prato do Dia: um prato, uma conversa curta e um pedido diferente a cada dia de verdade.
# Quem falta não perde nada: a conversa espera, e a Ione só pergunta se você comeu.
var main

const FOOD := ["Arroz, feijão e uma conversa", "Sopa de ontem", "Macarrão com o que tinha", "Moqueca sem peixe (fugiu)", "Farofa com um pouco de carne perdida", "Cuscuz com ovo e outro ovo", "Bolinho de chuva, num dia de sol", "Feijão tropeiro que não tropeçou", "Escondidinho (ainda não achei a carne)", "Baião de dois, porções para três", "Canjica com canela demais", "Pirão que ficou em pé sozinho"]

# [falas]; a pessoa que fala é a Ione
const TALK := [
	["<cintura>Come devagar.", "<oferece>@Por quê?", "Porque se acabar logo você vai embora."],
	["<aponta>Essa cadeira tá balançando.", "@Quer que eu conserte?", "<nega>Não. Assim ninguém demora."],
	["<conta>Botei três ovos.", "@Só tem dois aqui.", "<lado>Eu sou cozinheira, não sou mágica. Um caiu."],
	["<olha>Você tá com cara de quem apanhou.", "<coca>@Eu ganhei!", "Do quê, de uma escada?"],
	["<pensa>Sonhei que o prato falava.", "@E o que ele falou?", "<ombros>'Aí vem ele.'"],
	["<abre>Hoje tem sobremesa!", "<abre>@O quê?!", "Laranja.", "@...Laranja é fruta.", "<cintura>E você queria o quê, um violino?"],
	["<inclina>O seu Ariovaldo mandou carta.", "<peito>@Ele me perdoou?", "Ele pediu o endereço certinho daqui. Para nunca passar perto."],
	["<braços>Tá salgado?", "<nega>@Não, tá bom!", "<olha>Eu esqueci o sal.", "@...Eu achei que era o tempero secreto."],
	["<aponta>Mastiga.", "@Eu tô mastigando.", "Isso aí é engolir com barulho."],
	["<conta>No meu tempo a gente lutava descalço.", "@Eu luto descalço.", "<nada>...Então pelo menos lava o pé."],
	["<lado>Hoje passou um moço aqui, pediu um prato e não tinha dinheiro.", "@E a senhora fez o quê?", "<ombros>Cobrei de você.", "<susto>@DE MIM?!"],
	["<peito>Sabia que comida esfria mais rápido quando a pessoa tá sozinha?", "<pensa>@Isso é verdade?", "Não. Mas senta aqui."],
	["<olha>O que é isso na sua testa?", "<testa>@Onde?!", "Nada. Era para você parar de mexer no galo."],
	["<cintura>Guardei a parte de baixo da panela para você.", "@A queimada?", "<nega>A crocante."],
	["<triste>A galinha fugiu de novo.", "@Quer que eu pegue?", "Deixa. Ela sempre volta na hora do jantar.", "<cutuca>Igual a uns e outros."],
	["<explica>Botei coentro.", "<recua>@Eu odeio coentro!", "Eu sei. Por isso eu piquei bem pequenininho.", "@...Tava ótimo até agora há pouco."],
	["<ombros>Quebrei um prato hoje.", "<abre>@A SENHORA?!", "%ele:caderno", "Já anotei no seu nome."],
	["<inclina>Tão falando que você lutou com uma montanha.", "@Era um morro.", "E quem ganhou?", "<coca>@...Empatou."],
	["<braços>Repete.", "@O quê?", "O prato. Repete.", "@Eu já repeti.", "Então faz um terceiro. Homem magro cai da nave."],
	["<olha>Você tá quieto.", "@Tava pensando.", "<susto>Quer uma água?!"],
	["<peito>Quando eu era nova eu também saía por aí.", "@E por que parou?", "<lado>Alguém tinha que ficar com a luz acesa.", "#silencio", "@...", "Come. Tá esfriando."],
]
# [chave do contador, quanto, texto]
const ORDER := [
	["vitorias", 4, "Vence 4 brigas. Tem gente cobrando até sombra."],
	["vento_dia", 500, "Junta 500 de rasante voando pertinho das coisas. O varal precisa de vento."],
	["km", 15, "Voa 15 quilômetros. Vê se acha a minha galinha."],
	["marcos", 1, "Acha um lugar do mapa que você nunca viu e me conta como é."],
	["baus", 1, "Abre um baú. Se tiver colher, é minha."],
	["pedidos", 1, "Ajuda uma pessoa da vila. Qualquer uma. Menos o que canta."],
	["vitorias", 7, "Vence 7 brigas. Hoje eles vieram com recibo novo."],
	["vento_dia", 1200, "Junta 1200 de rasante. E desvia do moinho, que ele é velho."],
]


func today() -> int:
	var d := Time.get_date_dict_from_system()
	return int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])


func fresh() -> bool:
	return int(main.progress.n.get("dia", 0)) != today()


func home() -> bool:
	return main.world.planet == 0 and not (main.progress.chapter == 4 and main.progress.ended == "")


# mesinha com o prato, do lado da barraca
func place_table(n: Node3D, places) -> void:
	var t := Node3D.new()
	t.position = Vector3(7.4, 0, -1.6)
	n.add_child(t)
	var O = main.Objetos
	var wood := Color(0.55, 0.36, 0.22)
	O._box(t, Vector3(0, 0.74, 0), Vector3(1.15, 0.07, 0.85), wood.lightened(0.15))
	for x in [-0.48, 0.48]:
		for z in [-0.34, 0.34]:
			O._box(t, Vector3(x, 0.36, z), Vector3(0.08, 0.72, 0.08), wood)
	var p: Node3D = O.make("prato")
	p.position = Vector3(0, 0.80, 0)
	t.add_child(p)
	p.set_meta("prato_do_dia", true)
	O._tube(t, Vector3(0.36, 0.84, 0.16), 0.04, 0.045, 0.12, Color(0.75, 0.88, 0.95))
	O._box(t, Vector3(0, 0.25, 0.85), Vector3(0.45, 0.06, 0.4), wood.lightened(0.1))
	for x in [-0.17, 0.17]:
		O._box(t, Vector3(x, 0.12, 0.85), Vector3(0.06, 0.24, 0.34), wood)
	places._use(n, Vector3(7.4, 0, -0.6), {"kind": "dia", "label": "Prato do Dia"})


func order() -> Array:
	return ORDER[int(main.progress.n.get("dia_tar", 0)) % ORDER.size()]


func left() -> int:
	var o := order()
	return maxi(0, int(o[1]) - int(main.aventura.count(o[0]) - float(main.progress.n.get("dia_base", 0))))


func use() -> void:
	var pr = main.progress
	if not home():
		await main._say("", ["A mesa está posta. O prato está vazio."])
		return
	if fresh():
		var k := int(pr.n.get("dia_tot", 0))
		pr.n["dia"] = today()
		pr.n["dia_tot"] = k + 1
		pr.n["dia_tar"] = k
		pr.n["dia_ok"] = 0
		var o := order()
		pr.n["dia_base"] = main.aventura.count(o[0])
		main.player.hp = main.player.max_hp
		main.player.ki = main.player.max_ki
		main.player.stamina = main.player.max_stamina
		var said: Array = ["%eu:prato", "<oferece>Hoje é: " + FOOD[k % FOOD.size()].to_lower() + "."]
		said.append_array(TALK[k % TALK.size()])
		said.append_array(["%eu:", "<aponta>E já que você tá de barriga cheia: " + o[2]])
		await main._say("Mestra Ione", said)
		main._gain(60 + 12 * pr.level)
		main._msg("PRATO DO DIA %d\nVida e ki cheios. Pedido: %s" % [k + 1, o[2]], 6.0)
		pr.save()
	elif int(pr.n.get("dia_ok", 0)) == 1:
		await main._say("Mestra Ione", [["<ombros>Por hoje acabou. Amanhã tem.", "@E se eu tiver fome mais tarde?", "Aí você chega mais tarde."], ["<cintura>Já lavei a panela.", "@Mas eu só passei para dar oi.", "<nada>...Oi."]][randi() % 2])
	elif left() <= 0:
		pr.n["dia_ok"] = 1
		main.aventura.add("dia_feitos")
		var t := int(main.aventura.count("dia_feitos"))
		var prize: int = 150 + 45 * pr.level
		await main._say("Mestra Ione", ["%ele:caderno", "<olha>Feito, é?", "<abre>@Feito!", "<conta>Então eu risco um prato. Faltam %d." % maxi(0, 2314 - t), "<ombros>@Nesse ritmo eu acabo de pagar em...", "Come primeiro. Faz conta depois."])
		main._gain(prize)
		main.fx.sound("quest", 1.0, -2.0)
		main._msg("Um prato a menos na conta! (%d pagos)\n+%d de experiência" % [t, prize], 5.0)
		pr.save()
	else:
		await main._say("Mestra Ione", ["<cintura>E o que eu te pedi?", "<coca>@Tô indo, tô indo...", order()[2]])


# aviso discreto, uma vez por entrada no jogo
var told := false

func tick() -> void:
	if told or not main.started or main.testing or main.talking or main.progress.step == 0 and main.progress.chapter == 0:
		return
	told = true
	if fresh() and home():
		main._msg("Tem prato novo na mesa da barraca.", 5.0)
