extends Node3D
# AS OUTRAS ESPADAS. Cada uma ficou num lugar por um motivo, e cada lugar pede uma coisa diferente de quem quer levar.
# dano, arma (rapidez), ki (preço do corte), folego (cansaço por golpe)
const L := {
	"": {"nome": "Espada do vento", "diz": "A que atende quando ele chama.", "cor": [Color(0.62, 0.68, 0.76), Color(0.78, 0.55, 0.22), Color(0.22, 0.13, 0.10)], "luz": Color(0.62, 0.90, 1.0), "larg": 1.0, "curva": 0.0, "dano": 1.0, "arma": 1.0, "ki": 12.0, "folego": 1.0},
	"geada": {"nome": "Geada", "diz": "Ficou no fundo do lago desde o inverno em que a água fechou.", "cor": [Color(0.70, 0.88, 0.96), Color(0.86, 0.90, 0.95), Color(0.20, 0.30, 0.46)], "luz": Color(0.70, 0.96, 1.0), "larg": 0.92, "curva": 0.0, "dano": 1.08, "arma": 0.98, "ki": 8.0, "folego": 1.0, "tam": 1.0},
	"folha": {"nome": "Folha", "diz": "Leve. O bambuzal cresceu em volta dela e nunca encostou.", "cor": [Color(0.72, 0.80, 0.68), Color(0.36, 0.52, 0.26), Color(0.30, 0.36, 0.18)], "luz": Color(0.70, 1.0, 0.55), "larg": 0.66, "curva": 0.085, "dano": 0.88, "arma": 1.20, "ki": 12.0, "folego": 0.75, "tam": 0.66},
	"mare": {"nome": "Maré", "diz": "Enferrujou de um lado só. Do outro ainda dá para se ver.", "cor": [Color(0.46, 0.66, 0.74), Color(0.52, 0.36, 0.26), Color(0.16, 0.24, 0.30)], "luz": Color(0.35, 0.85, 0.90), "larg": 0.88, "curva": 0.055, "dano": 1.0, "arma": 1.06, "ki": 11.0, "folego": 0.60, "tam": 0.98},
	"sino": {"nome": "Bronze do templo", "diz": "Fundida com o sino velho. Quando corta, ainda toca.", "cor": [Color(0.78, 0.62, 0.36), Color(0.46, 0.32, 0.20), Color(0.40, 0.12, 0.10)], "luz": Color(1.0, 0.82, 0.42), "larg": 1.10, "curva": 0.0, "dano": 1.12, "arma": 0.95, "ki": 11.0, "folego": 1.0, "tam": 0.98},
	"bigorna": {"nome": "Bigorna", "diz": "Alguém subiu a montanha inteira para largar esse peso.", "cor": [Color(0.34, 0.35, 0.40), Color(0.24, 0.22, 0.24), Color(0.30, 0.20, 0.14)], "luz": Color(1.0, 0.55, 0.28), "larg": 1.62, "curva": 0.0, "dano": 1.34, "arma": 0.80, "ki": 14.0, "folego": 1.35, "tam": 1.08},
	"brasa": {"nome": "Brasa", "diz": "Nunca esfriou. O cabo é a única parte que dá para segurar.", "cor": [Color(0.42, 0.24, 0.22), Color(0.70, 0.34, 0.14), Color(0.16, 0.12, 0.12)], "luz": Color(1.0, 0.42, 0.10), "larg": 1.05, "curva": 0.04, "dano": 1.18, "arma": 1.0, "ki": 12.0, "folego": 1.10, "tam": 0.98},
	"nanquim": {"nome": "Nanquim", "diz": "Preta até no sol. O corte chega antes do barulho.", "cor": [Color(0.055, 0.055, 0.075), Color(0.44, 0.33, 0.18), Color(0.50, 0.07, 0.07)], "luz": Color(1.0, 0.24, 0.18), "larg": 0.84, "curva": 0.125, "dano": 1.45, "arma": 1.0, "ki": 14.0, "folego": 1.0, "pesada": true, "tam": 1.16},
}
# a história de cada uma, aprovada pelo João em 31/12/2026, palavra por palavra. Não mude sem ele. A da Geada é ideia dele.
const HISTORIA := {
	"": "Ela lutou com aquela espada a vida toda, e bastava chamar pelo nome que a espada vinha.\n\nFicou velha e começou a esquecer. Primeiro foi o caminho do poço. Depois o marido, que todo dia se apresentava de novo. Depois o nome dela mesma.\n\nAmarraram uma fita no cabo, para ela achar a espada dentro de casa. Ela esqueceu para que servia a fita.\n\nUma tarde foi para o quintal e quis chamar a espada. O nome não veio. Chamou por outro. Chamou pelo nome do marido, pelo nome de um cachorro que teve quando era menina.\n\nA espada veio em todos.",
	"geada": "Ele sempre dizia que um dia ia ver a neve. Morreu antes, e só deixou a espada.\n\nEla amarrou a espada nas costas e saiu andando. A lâmina era grande demais para ela e batia na perna a cada passo. Passou por vila, deserto e guerra. Ofereceram dinheiro, ofereceram ajuda para carregar. Ela não deixou ninguém pôr a mão.\n\nLevou anos para chegar na serra. Nevava. Ela andou até o meio do lago gelado, onde dava para ver tudo branco em volta, virou de costas e ficou parada um tempo, para ele ver também.\n\nO gelo abriu.\n\nA espada puxava para o fundo. Era só soltar a correia. Ela segurou com as duas mãos.\n\nDe noite o lago se fechou, e nunca mais abriu.",
	"folha": "Cortaram a mão direita dele no meio de uma luta, com a espada ainda nela. A ferida fechou. A mão, não. De noite ela doía, apertada, segurando um cabo que não estava mais lá.\n\nEle foi ao ferreiro e pediu duas espadas iguais. O ferreiro olhou para a manga vazia e não perguntou nada.\n\nNaquela noite ele dormiu com a segunda do lado direito. A dor parou.\n\nFoi morar no bambuzal e aprendeu tudo de novo com a esquerda. Quando treinava, fincava a outra no chão, do lado direito, no lugar dela.\n\nEncontraram as duas muito tempo depois. O cabo da esquerda estava gasto de tanto uso.\n\nO da direita também.",
	"mare": "O pescador limpava só o lado que o filho via.",
	"sino": "Na guerra, levaram o sino para derreter e fazer espada. O monge pediu para ir junto. Nunca tinha lutado. Deram a ele a lâmina que saiu do sino, e ele foi para a frente com os outros.\n\nBatia com o cabo. Batia de chapa. A espada tocava, e o homem caía desmaiado, mas vivo.\n\nVoltou anos depois, sem um braço. Pendurou a espada onde ficava o sino. De tarde, quando venta, ela toca.",
	"bigorna": "O ferreiro batia nela todo dia. Quando ele morreu, o filho subiu a montanha com ela nas costas.",
	"brasa": "No começo, acendiam a fogueira dos mortos com o que tivesse. Numa noite de chuva a lenha não pegava. Ele deixou a espada no fogo da cozinha até ficar vermelha e encostou na palha. Pegou.\n\nDepois disso, sempre chamavam ele.\n\nEle dizia o nome, encostava a lâmina e ficava até o fim. No primeiro mês, a espada esfriava antes de o sol nascer. No inverno já não dava tempo, porque tinha outra fogueira para acender.\n\nA guerra acabou, e ele voltou para casa andando, com ela na mão. Nenhuma bainha aguentava.\n\nNa estrada, uma moça perguntou por um deles. Ele tentou falar e não conseguiu. Virou a espada e deu o cabo para ela segurar.\n\nAinda estava quente.",
	"nanquim": "Todo ano, no mesmo dia, o pintor desenhava a mulher dele. Quando ela morreu, ele não conseguiu desenhar mais nada. Derramou no aço toda a tinta que tinha e fez a bainha da cor do vestido dela. Depois subiu a serra e deixou a espada onde não havia nada para desenhar.",
}
# o que falta para a pessoa levar, dito do jeito que ela sentiria
const ORDEM := ["", "folha", "mare", "sino", "geada", "bigorna", "brasa", "nanquim"]
var main
var perto := ""
var no: Node3D
var espera := 0.0
var racha_n := 0             # pancadas no gelo em cima da Geada
var sobe := 0.0


static func de(id: String) -> Dictionary:
	return L.get(id, L[""])


# onde cada uma está (no planeta). INF: não é deste mundo
func onde(id: String) -> Vector2:
	var w = main.world
	if id == "geada" and w.planet == 0 and w.gelo0.x != INF:
		return w.gelo0 + Vector2(18, -12)
	if id == "nanquim":
		return _pico() if w.planet == 0 and w.gelo0.x != INF else Vector2(INF, INF)
	if id == "bigorna" and w.planet == 0:
		return w.fuji0
	if id == "brasa" and w.planet == 1:
		return w.fuji0
	if w.planet == 0:
		var t: String = {"folha": "bambuzal", "mare": "lago", "sino": "templo"}.get(id, "")
		for s in w.sitios:
			if s["tipo"] == t:
				return s["pos"] + {"folha": Vector2(3.0, 2.0), "mare": Vector2(2.2, 1.6), "sino": Vector2(9.0, 9.0)}[id]
	return Vector2(INF, INF)


func tem(id: String) -> bool:
	return id == "" and main.player.race == "Humano" or main.progress.espadas.has(id) or emprestada and id == "nanquim"


# no treino livre dá para sentir o peso dela antes de merecer
var emprestada := false
var era := ""
func empresta(sim: bool) -> void:
	if sim == emprestada:
		return
	var pl = main.player
	if sim:
		era = main.progress.espada
	emprestada = sim
	main.progress.espada = "nanquim" if sim else era
	main.progress.n["lamina"] = 1 if sim else int(main.progress.n.get("lamina", 0))
	if pl.prancha == null:
		pl._ganha_espada()
	pl.prancha.veste(main.progress.espada)
	if sim:
		pl.prancha.longe = false      # já entra nas costas, sem esperar o primeiro voo
	if not sim and not pl.tem_espada():
		pl.armado = false
		main.progress.n["lamina"] = 0
		pl.prancha.queue_free()
		pl.prancha = null


# o ponto mais alto da Serra Branca
var pico := {}
func _pico() -> Vector2:
	var w = main.world
	if not pico.has(w.gelo0):
		# sobe a encosta a partir de cada ponto até não ter mais para onde subir; fica com o topo mais alto em que dá para ficar de pé
		var m := -INF
		var em := Vector2(INF, INF)
		var alt := func(q: Vector2) -> float: return w._raw(q.x, q.y) if w.neve(q.x, q.y) > 0.75 else -INF
		var cand := []
		for k in 420:
			var q: Vector2 = w.gelo0 + Vector2.from_angle(k * 2.39996) * (1500.0 * sqrt(k / 420.0))
			cand.append([alt.call(q), q])
		cand.sort_custom(func(a, b): return a[0] > b[0])
		for c in cand.slice(0, 14):
			var q: Vector2 = c[1]
			var h: float = c[0]
			var passo := 32.0
			while passo > 0.7 and h > -INF:
				var subiu := false
				for a in 8:
					var q2: Vector2 = q + Vector2.from_angle(a * PI / 4.0) * passo
					var h2: float = alt.call(q2)
					if h2 > h:
						h = h2
						q = q2
						subiu = true
				if not subiu:
					passo *= 0.5
			var cai := 0.0
			for a in 8:
				cai = maxf(cai, h - float(alt.call(q + Vector2.from_angle(a * PI / 4.0) * 2.5)))
			if h - cai * 12.0 > m:
				m = h - cai * 12.0
				em = q
		pico[w.gelo0] = em
	return pico[w.gelo0]


func _process(delta: float) -> void:
	espera -= delta
	if espera <= 0.0:
		espera = 0.6
		_procura()
	if no and is_instance_valid(no):
		var a: Vector2 = onde(perto)
		var w = main.world
		var x: float = a.x - w.ox
		var z: float = a.y - w.oz
		no.global_position = Vector3(x, w.ground(x, z), z)
		var luz: OmniLight3D = no.get_child(1)
		luz.light_energy = 0.30 + 0.16 * sin(Time.get_ticks_msec() * 0.0022)
		if perto == "geada":
			# presa debaixo do gelo; quando ele quebra, ela sobe
			sobe = move_toward(sobe, 1.0 if racha_n >= 3 else 0.0, delta * 0.7)
			no.get_child(0).position.y = lerpf(-1.55, 0.62, sobe * sobe * (3.0 - 2.0 * sobe))


func _procura() -> void:
	var w = main.world
	var achou := ""
	if main.started and not main.espaco.on and main.masmorra == null and not w.empty:
		var p: Vector2 = w.to_abs(main.player.global_position)
		for id in ORDEM:
			if id != "" and not main.progress.espadas.has(id) and p.distance_to(onde(id)) < 140.0:
				achou = id
				break
	if achou == perto and (no != null) == (achou != ""):
		return
	if no:
		no.queue_free()
		no = null
	perto = achou
	racha_n = 0
	sobe = 0.0
	if achou == "":
		return
	no = Node3D.new()
	add_child(no)
	var e: Node3D = load("res://scripts/prancha.gd").modelo(achou, main.player)
	e.rotation = Vector3(PI * 0.5, 0.5, 0) if achou != "sino" else Vector3(0, 0.7, PI * 0.5)
	e.scale = Vector3.ONE * 0.78
	e.position = Vector3(0, 0.62 if achou != "sino" else 0.55, 0)
	no.add_child(e)
	var l := OmniLight3D.new()
	l.light_color = de(achou)["luz"]
	l.omni_range = 5.0
	l.position = Vector3(0, 0.9, 0)
	l.shadow_enabled = false
	l.add_to_group("lampada")
	no.add_child(l)


# pancada no gelo: perto dela, cada uma conta
func racha(em: Vector3) -> void:
	if perto == "geada" and no and em.distance_to(no.global_position) < 6.0 and racha_n < 3:
		racha_n += 1
		main._msg(["O gelo cedeu um pouco.", "Falta pouco.", "O gelo abriu!"][racha_n - 1], 1.8)
		if racha_n == 3:
			main.fx.lascas(no.global_position, 22, Color(0.75, 0.92, 1.0))
			main.fx.shake(0.4)
			main.fx.sound("boom", 1.4, -4.0)


# aparece no botão de usar
func usa() -> Dictionary:
	if perto == "" or no == null or main.player.global_position.distance_to(no.global_position) > 3.0:
		return {}
	if perto == "geada" and sobe < 0.95:
		return {}
	return {"kind": "espada", "id": perto, "label": "Pegar espada", "node": no}


# cada lugar pede uma coisa
func _falta(id: String) -> String:
	var pg = main.progress
	match id:
		"sino":
			if int(pg.n.get("recantos", 0)) < 5:
				return "Está oferecida ao templo. Quem passa correndo não leva: pare e olhe %d lugares pelo caminho." % (5 - int(pg.n.get("recantos", 0)))
		"bigorna":
			if int(pg.lv["forca"]) < 6:
				return "Não sai do lugar. Os braços ainda não dão conta (Força 6)."
		"brasa":
			if int(pg.lv["defesa"]) < 6:
				return "Queima a mão antes de fechar. O corpo ainda não aguenta (Defesa 6)."
		"nanquim":
			if main.progress.espadas.size() < 4:
				var q: int = main.progress.espadas.size()
				return "Pesa como se não quisesse ir. Ela pede mão que já conhece espada: ache mais %d das outras." % (4 - q)
			if int(pg.lv["forca"]) < 10:
				return "Ela sai do chão e volta sozinha. Falta braço (Força 10)."
	return ""


func pega(u: Dictionary) -> void:
	var id: String = u["id"]
	var pl = main.player
	await main._agir(u, "p/pega", 0.7)
	var f := _falta(id)
	if f != "":
		main.fx.sound("lam_toque", 0.6, -10.0)
		main._msg(f, 4.5)
		return
	var e: Dictionary = de(id)
	main.fx.sound("lam_saca", 0.8, 2.0)
	main.fx.sound("lam_toque", 1.0, -2.0)
	main.fx.flash(no.global_position + Vector3(0, 1, 0), e["luz"], 2.6)
	main.fx.ring(no.global_position + Vector3(0, 0.1, 0), e["luz"], 3.0, 0.8)
	main.ajustes.buzz(60)
	main.progress.espadas.append(id)
	no.queue_free()
	no = null
	perto = ""
	usa_esta(id)
	main.progress.n["lamina"] = 1
	main.progress.save()
	pl.armado = true
	pl.arm_t = 0.0
	pl.start_action("saca", 0.44)
	pl.play(pl.lam_nome("saca"), 1.0, true, 0.1)
	main._gain(120)
	main._msg("%s\n%s\nA história dela está no Livro." % [String(e["nome"]).to_upper(), e["diz"]], 6.0)


func usa_esta(id: String) -> void:
	main.progress.espada = id
	main.progress.save()
	var pl = main.player
	if pl.prancha == null and tem(id):
		pl._ganha_espada()
	if pl.prancha:
		pl.prancha.veste(id)


# atalho do João para testar: todas de uma vez (sete toques na versão, em Ajustes). Só acrescenta, nunca tira nada
func todas() -> void:
	for id in ORDEM:
		if id != "" and not main.progress.espadas.has(id):
			main.progress.espadas.append(id)
	main.progress.n["lamina"] = 1
	if no:
		no.queue_free()
		no = null
	perto = ""
	usa_esta("nanquim")
