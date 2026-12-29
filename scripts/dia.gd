extends RefCounted
# Prato do Dia: um prato, uma conversa curta e um pedido diferente a cada dia de verdade.
# Quem falta não perde nada: a conversa espera, e a Ione só pergunta se você comeu.
var main

const FOOD := ["Arroz, feijão e uma conversa", "Sopa de ontem", "Macarrão com o que tinha", "Moqueca sem peixe (fugiu)", "Farofa com um pouco de carne perdida", "Cuscuz com ovo e outro ovo", "Bolinho de chuva, num dia de sol", "Feijão tropeiro que não tropeçou", "Escondidinho (ainda não achei a carne)", "Baião de dois, porções para três", "Canjica com canela demais", "Pirão que ficou em pé sozinho"]

# [falas]; a pessoa que fala é a Ione
const TALK := [
	["Come.", "@Tô comendo.", "Devagar."],
	["Essa mão.", "@Que mão?", "Põe na água quente depois."],
	["Você dormiu?", "@Dormi.", "Eu ouvi você andando até tarde."],
	["Botei dois ovos.", "@Só tem um no seu.", "Eu não tô com fome."],
	["O Ariovaldo passou aqui. Disse que você cobrou caro.", "@Cobrei.", "Eu falei que era para cobrar mais."],
	["Fecha a janela. Tá entrando frio.", "@Tá fechada.", "Então põe um casaco."],
	["Quem te ensinou a comer com o cotovelo na mesa?", "@Ninguém.", "Tira."],
	["Tem alguém no mural que você conhece?", "@Não.", "Então escolhe esse."],
]
# [chave do contador, quanto, texto]
const ORDER := [
	["vitorias", 4, "Vence 4 brigas. Tem bandido demais na estrada."],
	["vento_dia", 500, "Junta 500 de rasante, voando perto das coisas. Quem voa alto não vê nada."],
	["km", 15, "Voa 15 quilômetros. Vê se a estrada tá limpa."],
	["marcos", 1, "Acha um lugar do mapa que você nunca viu e me conta como é."],
	["baus", 1, "Abre um baú. Alguém deixou aquilo para trás, não adianta apodrecer."],
	["pedidos", 1, "Ajuda uma pessoa da vila. Qualquer uma."],
	["vitorias", 7, "Vence 7 brigas. Hoje eles vieram em mais gente."],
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
	O.funde(t)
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
		said.append_array(["%eu:", "E antes de sair: " + o[2]])
		await main._say("Mestra Ione", said)
		main._gain(60 + 12 * pr.level)
		main._msg("PRATO DO DIA %d\nVida e ki cheios. Pedido: %s" % [k + 1, o[2]], 6.0)
		pr.save()
	elif int(pr.n.get("dia_ok", 0)) == 1:
		await main._say("Mestra Ione", [["Por hoje acabou. Amanhã tem."], ["Já lavei a panela.", "@Eu só passei.", "...Então passa de novo amanhã."]][randi() % 2])
	elif left() <= 0:
		pr.n["dia_ok"] = 1
		main.aventura.add("dia_feitos")
		var t := int(main.aventura.count("dia_feitos"))
		var prize: int = 150 + 45 * pr.level
		await main._say("Mestra Ione", ["Fez?", "@Fiz.", "Tá bom. Senta."])
		main._gain(prize)
		main.fx.sound("quest", 1.0, -2.0)
		main._msg("Pedido da Ione cumprido! (%d até hoje)\n+%d de experiência" % [t, prize], 5.0)
		pr.save()
	else:
		await main._say("Mestra Ione", ["E o que eu te pedi?", order()[2]])


# aviso discreto, uma vez por entrada no jogo
var told := false

func tick() -> void:
	if told or not main.started or main.testing or main.talking or main.progress.step == 0 and main.progress.chapter == 0:
		return
	told = true
	if fresh() and home():
		main._msg("Tem prato novo na mesa da barraca.", 5.0)
