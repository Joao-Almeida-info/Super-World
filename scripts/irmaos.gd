extends Node
# OS SETE. De noite, de capuz, às vezes há uma fogueira acesa. Pode sentar: não tem luta nem missão, só conversa.
# E no alto da Serra Branca há sete pedras em roda. Quem chega de rosto aberto só acha as pedras.
const Look = preload("res://scripts/look.gd")
const Casos = preload("res://scripts/casos.gd")
var main
const QUEM := {
	"Medo": {"race": "Ferino", "over": {"build": 0, "height": 0, "corpo": 2}, "style": "trovao"},
	"Raiva": {"race": "Rochoso", "over": {"build": 3, "height": 2}, "style": "muralha"},
	"Tristeza": {"race": "Abissal", "over": {"build": 1, "sex": 1, "corpo": 1}, "style": "atirador"},
	"Alegria": {"race": "Áureo", "over": {"build": 1, "sex": 1, "corpo": 1}, "style": "piao"},
	"Culpa": {"race": "Autômato", "over": {"build": 2}, "style": "fera"},
	"Saudade": {"race": "Astral", "over": {"build": 0, "height": 2}, "style": "mestre"},
}
const ORDEM := ["Medo", "Alegria", "Culpa", "Tristeza", "Raiva", "Saudade"]
# conversas de fogueira: quem está, e o que se fala. Ninguém explica nada
const FOGO := [
	[["Medo", "Raiva", "Alegria"], ["[Raiva]Tá na mesa.", "[Alegria]Não tem mesa.", "[Raiva]Então tá no chão.", "[Alegria]<olha>Senta aí, ô de capuz torto. Tem batata.", "@Eu não pedi.", "[Raiva]Ninguém pediu. Come."]],
	[["Raiva", "Culpa", "Medo"], ["[Raiva]Essa mão tá aberta de novo.", "[Culpa]Eu bati numa porta.", "[Raiva]A porta tinha dente?", "[Culpa]<baixa>Tinha.", "[Raiva]Dá aqui. E você, de pé, segura o lampião. Mais alto. Isso.", "@Você faz isso toda noite?", "[Raiva]Faço. Cambada de porta com dente."]],
	[["Alegria", "Tristeza", "Medo"], ["[Alegria]Aposto que eu faço a Tristeza rir.", "[Tristeza]Você tenta desde os seis anos.", "[Alegria]Dessa vez eu ensaiei. O que o tomate falou para...", "[Tristeza]Que a gente vai virar molho.", "[Alegria]<susto>Você sabia o final!", "[Tristeza]Eu sempre sei o final.", "#silencio", "[Medo]Eu achei graça.", "[Alegria]<riso>VIU?"]],
	[["Medo", "Raiva", "Saudade"], ["[Saudade]Ele dormiu.", "[Raiva]Dormiu nada. Tá de olho fechado.", "[Saudade]No meio da roda, de novo.", "[Raiva]Foi por acaso.", "@Todo dia é por acaso?", "[Raiva]Todo dia. E se você acordar ele, eu te enterro."]],
	[["Culpa", "Saudade"], ["[Saudade]Você põe um prato a mais.", "[Culpa]Contei errado.", "[Saudade]Você conta errado toda noite.", "@É de quem?", "[Culpa]De um que não gostava de batata.", "[Saudade]<olha>Ele gostava. Só queria que alguém insistisse."]],
	[["Tristeza", "Alegria", "Raiva"], ["[Tristeza]Vai chover.", "[Alegria]O céu tá limpo!", "[Tristeza]Eu sei.", "[Raiva]Quem trouxe a lona?", "[Alegria]Eu não trouxe porque o céu tá limpo.", "@Tá pingando.", "[Raiva]Cabe um embaixo do meu braço. Dois, se ninguém respirar."]],
	[["Medo", "Culpa", "Alegria"], ["[Medo]Eu escutei você chegando faz uma hora.", "@Eu ando sem barulho.", "[Medo]Anda. Mas os grilos param.", "[Alegria]Ele também escuta quando a sopa vai derramar.", "[Medo]Vai derramar.", "[Culpa]<susto>A sopa!"]],
	[["Saudade", "Raiva", "Tristeza", "Medo"], ["[Saudade]Quem te ensinou a dobrar a barra do casaco desse jeito?", "@A mestra.", "#silencio", "[Raiva]Dobra bem dobrado.", "[Saudade]<olha>Ela ainda queima a ponta do dedo no fogão?", "@Queima.", "[Tristeza]Que bom.", "@Vocês conhecem ela?", "[Raiva]Come, que esfria."]],
	[["Alegria", "Medo", "Raiva", "Culpa"], ["[Alegria]Vamos brincar. Cada um fala uma coisa boa de hoje.", "[Medo]Ninguém me achou.", "[Culpa]Eu consertei uma cerca.", "[Raiva]Eu não quebrei a cerca.", "[Alegria]E você, capuz torto?", "@...", "[Alegria]Não precisa ser grande.", "@A batata tava boa.", "[Raiva]<riso>Tava crua."]],
	[["Medo", "Raiva", "Tristeza", "Alegria", "Culpa", "Saudade"], ["#silencio", "[Saudade]Hoje vieram todos.", "[Alegria]Quase todos.", "[Raiva]Deixa a pedra. Ele sabe onde fica.", "@Alguém senta aí?", "[Culpa]Já sentou.", "[Medo]<olha>Você pode ficar até o fogo apagar.", "@E depois?", "[Tristeza]Depois amanhece. Acontece todo dia."]],
]
const DUELO := {
	"Medo": [["Eu vou desviar. Desculpa. É mais forte que eu."], ["<baixa>Você me acertou. Eu vi vindo e fiquei.", "Coragem é isso, né? Ver vindo e ficar."], "O corpo escuta antes de pensar: esquiva custa menos"],
	"Alegria": [["<abre>Dança comigo! Se cair, a gente fala que foi passo!"], ["<riso>Ai! Pisou no meu pé!", "Tá vendo essa coisa que subiu no canto da tua boca? Deixa subir."], "O fôlego volta mais depressa"],
	"Culpa": [["Eu luto com um braço só. Não pergunta."], ["Cada um que eu acertei doeu aqui também.", "<olha>Você não precisa carregar assim. Eu também não. Me lembra disso depois."], "O golpe que você leva pesa menos"],
	"Tristeza": [["Perto de mim todo mundo cansa. Não é você."], ["Você não tentou me alegrar.", "@Não.", "Obrigada. Senta aqui um pouco."], "Mais fôlego: quem para de fugir do peso aguenta mais"],
	"Raiva": [["Bate. Eu guardo tudo e devolvo de uma vez."], ["Guardei quarenta anos nesse braço. Você gastou tudo numa noite.", "<olha>Raiva não é gritar. É saber o que você não vai deixar acontecer de novo."], "Seus golpes ficam mais pesados"],
	"Saudade": [["Eles vêm comigo. Se você vir alguém que conhece, cumprimenta."], ["Eu não trago ninguém de volta. Eu só ando junto.", "Tem um atrás de você, sabia? De bota velha. Ele tá rindo."], "Mais vida: tem gente andando com você"],
}
const Miragem = preload("res://scripts/miragem.gd")
var sombra := ShaderMaterial.new()
var sombra_k := 0.0
var foram := false
var no: Node3D               # a fogueira
var onde := Vector2(INF, INF)
var gente: Array = []
var quais: Array = []
var t := 0.0
var procura := 20.0
var era_noite := false
var roda_no: Node3D
var roda_p := Vector2(INF, INF)
var roda_g: Array = []
var luta := ""
var luz: OmniLight3D
var guarda := 0.0
var hp_era := 0.0
var eu_era := 0.0
var eco_t := 3.0
var dmg_base := 0.0


func capuz() -> bool:
	var d: Dictionary = main.player.look
	var c: int = Look.ACESS.find("Capuz")
	return int(d.get("acess", 0)) == c or int(d.get("acess2", 0)) == c


func venceu_de(q: String) -> bool:
	return main.progress.n.has("irm_" + q)


static func look_de(q: String) -> Dictionary:
	var e: Dictionary = QUEM[q]
	var d := Look.preset(e["race"])
	for k in ["acc", "marks", "aba", "est", "est2", "faixa", "acess2"]:
		d[k] = 0
	for k in Look.CORES:
		d.erase(k + "_x")
	d.merge(e["over"], true)
	d["acess"] = Look.ACESS.find("Capuz")
	d["base"] = 1
	d["cut"] = 0
	d.erase("auto")
	d.merge({"cima": 11, "baixo": 0, "c1": 37, "c2": 37, "c3": 37, "b1": 38, "b2": 38, "s1": 38, "mood": 4 if q != "Alegria" else 0}, true)
	return Look.full(d)


func tick(delta: float) -> void:
	t += delta
	if luta != "":
		_briga(delta)
	if not main.started or main.testing or main.espaco.on or main.masmorra != null or main.in_room or main.world.planet != 0:
		_apaga()
		_desfaz_roda()
		return
	if main.talking or main.player_dead:
		return
	var noite: bool = main.world.night > 0.6
	if era_noite and main.world.night < 0.3:
		main.progress.n["noites"] = int(main.progress.n.get("noites", 0)) + 1
		era_noite = false
	elif noite:
		era_noite = true
	var a: Vector2 = main.world.to_abs(main.player.global_position)
	_roda(a, noite)
	# ---- fogueira
	if no:
		Casos.alinha(main.world, no, onde)
		for g in gente:
			Casos.alinha(main.world, g, g.home)
		var d: float = a.distance_to(onde)
		if not noite or d > 900.0:
			_apaga()
			return
		if luz:
			luz.light_energy = 1.5 + 0.35 * sin(t * 9.0) + 0.2 * sin(t * 23.0)
		if d < 120.0 and gente.is_empty() and (capuz() or not foram):
			_chega_gente()
		if not capuz() and not gente.is_empty():
			# de rosto aberto eles são só vulto em volta do fogo. Chegou perto, não tem ninguém
			for g in gente:
				Miragem.veste(g, sombra)
			sombra_k = move_toward(sombra_k, 0.8 if d > 46.0 and not foram else 0.0, delta * (0.8 if d > 46.0 else 1.4))
			sombra.set_shader_parameter("forca", sombra_k)
			sombra.set_shader_parameter("noite", 1.0)
			if d < 46.0:
				foram = true
			if foram and sombra_k <= 0.0:
				for g in gente:
					g.queue_free()
				gente.clear()
		if d < 60.0 and not capuz() and not main.progress.n.has("fog_dica"):
			main.progress.n["fog_dica"] = 1
			main._msg("Uma fogueira acesa e ninguém em volta. Tem cheiro de batata.", 4.0)
		return
	if not noite or not main.fight.is_empty() or is_instance_valid(main.enemy):
		return
	procura -= delta
	if procura > 0.0 or main.progress.chapter == 0 and main.progress.step < 1:
		return
	procura = 25.0
	if int(main.progress.n.get("fog_dia", -1)) == int(main.progress.n.get("noites", 0)):
		return
	_acende(a)


# longe o bastante para ser um ponto de luz, perto o bastante para dar vontade de ir ver
func _acende(a: Vector2) -> void:
	var w = main.world
	for i in 24:
		var p := a + Vector2.from_angle(randf() * TAU) * randf_range(170.0, 330.0)
		var h: float = w.height(p.x, p.y)
		if h < 6.0 or h > 150.0 or p.distance_to(w.spawn) < 260.0 or not main.places.inside(Vector3(p.x - w.ox, h, p.y - w.oz), 80.0).is_empty():
			continue
		var pior := 0.0
		for q in 6:
			pior = maxf(pior, absf(w.height(p.x + cos(q * 1.05) * 5.0, p.y + sin(q * 1.05) * 5.0) - h))
		if pior > 1.1 or w.gelo0.x != INF and p.distance_to(w.gelo0) < w.LAGO_R + 20.0:
			continue
		onde = p
		foram = capuz()
		sombra_k = 0.0
		sombra.shader = Miragem.SOMBRA
		no = _fogo(p)
		return


func _fogo(p: Vector2) -> Node3D:
	var w = main.world
	var n := Node3D.new()
	main.add_child(n)
	var x: float = p.x - w.ox
	var z: float = p.y - w.oz
	n.global_position = Vector3(x, w.ground(x, z), z)
	var O = preload("res://scripts/objetos.gd")
	for i in 5:
		var a := TAU * i / 5.0
		var l := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.055
		c.bottom_radius = 0.075
		c.height = 0.85
		c.radial_segments = 7
		l.mesh = c
		l.material_override = main.player._plain(Color(0.24, 0.15, 0.10), 0.0, false, 0.0)
		l.position = Vector3(cos(a) * 0.20, 0.24, sin(a) * 0.20)
		l.rotation = Vector3(sin(a) * 0.95, 0, -cos(a) * 0.95) * -1.0
		n.add_child(l)
	main.places._fire(n, Vector3(0, -0.36, 0))
	(n.get_child(n.get_child_count() - 1) as Node3D).scale = Vector3(0.62, 0.55, 0.62)
	luz = OmniLight3D.new()
	luz.light_color = Color(1.0, 0.62, 0.28)
	luz.omni_range = 13.0
	luz.position = Vector3(0, 1.1, 0)
	luz.shadow_enabled = false
	luz.add_to_group("lampada")
	n.add_child(luz)
	return n


func _chega_gente() -> void:
	var i: int = int(main.progress.n.get("fog", 0)) % FOGO.size()
	quais = FOGO[i][0]
	var w = main.world
	for k in quais.size():
		# a roda tem lugar para sete e mais um: o seu fica aberto, e um fica vazio
		var a := TAU * (k + 1) / float(quais.size() + 2)
		var q := onde + Vector2(sin(a), cos(a)) * 2.3
		var g: Node3D = main.saga.make({"who": quais[k], "look": look_de(quais[k]), "ch": 0}, q)
		g.fixo = "p/deita" if quais[k] == "Medo" and i == 3 else "p/senta"
		var fr := Vector3(onde.x - w.ox, g.global_position.y, onde.y - w.oz) - g.global_position
		g.face(fr)
		gente.append(g)


func _apaga() -> void:
	for g in gente:
		if is_instance_valid(g):
			g.queue_free()
	gente.clear()
	if no:
		no.queue_free()
		no = null
		luz = null
	onde = Vector2(INF, INF)


func _npc(q: String):
	for g in gente + roda_g:
		if is_instance_valid(g) and g.who == q:
			return g
	return null


func usa() -> Dictionary:
	var p: Vector3 = main.player.global_position
	if no and not gente.is_empty() and capuz() and p.distance_to(no.global_position) < 4.2:
		return {"kind": "fogueira", "id": "", "label": "Sentar", "npc": gente[0]}
	if roda_no and not roda_g.is_empty() and p.distance_to(roda_no.global_position) < 7.0 and luta == "":
		return {"kind": "roda", "id": "", "label": "Entrar na roda", "npc": roda_g[0]}
	return {}


func senta() -> void:
	var i: int = int(main.progress.n.get("fog", 0)) % FOGO.size()
	main.talking = true
	main._free_touch()
	main.player.face(no.global_position - main.player.global_position)
	main.use_now = {"kind": "fogueira", "id": "", "label": ""}
	main.player.gesture("p/senta")
	await get_tree().create_timer(1.1).timeout
	await main._say(FOGO[i][0][0], FOGO[i][1])
	var pl = main.player
	pl.hp = pl.max_hp
	pl.stamina = pl.max_stamina
	pl.ki = pl.max_ki
	main.progress.n["fog"] = int(main.progress.n.get("fog", 0)) + 1
	main.progress.n["fog_dia"] = int(main.progress.n.get("noites", 0))
	main._gain(60)
	main.fx.sound("fire", 1.0, -14.0)
	main.progress.save()
	# amanhã não tem ninguém aqui: só o carvão
	await main.veil(Color.BLACK, 0.8)
	_apaga()
	main.lift(1.2)
	if int(main.progress.n["fog"]) == 3:
		main._msg("Sete pedras em roda, no alto da serra de neve. Um deles falou disso enquanto você cochilava.", 6.0)


# ---------------------------------------------------------------- a roda de pedra
func _acha_roda() -> void:
	var w = main.world
	if roda_p.x != INF or w.gelo0.x == INF:
		return
	var nota := -INF
	for i in 160:
		var p: Vector2 = w.gelo0 + Vector2.from_angle(i * 2.39996) * (500.0 + float(i % 20) * 90.0)
		var h: float = w.height(p.x, p.y)
		var pior := 0.0
		for q in 8:
			pior = maxf(pior, absf(w.height(p.x + cos(q * 0.785) * 7.0, p.y + sin(q * 0.785) * 7.0) - h))
		var n := minf(h, 230.0) - pior * 60.0
		if n > nota:
			nota = n
			roda_p = p


func _roda(a: Vector2, noite: bool) -> void:
	_acha_roda()
	if roda_p.x == INF:
		return
	var d := a.distance_to(roda_p)
	if d > 420.0:
		_desfaz_roda()
		return
	var w = main.world
	if roda_no == null:
		roda_no = Node3D.new()
		main.add_child(roda_no)
		roda_no.global_position = Vector3(roda_p.x - w.ox, w.ground(roda_p.x - w.ox, roda_p.y - w.oz), roda_p.y - w.oz)
		for i in 7:
			var an := TAU * i / 7.0
			var m := MeshInstance3D.new()
			m.mesh = w.prop_mesh[1]
			m.material_override = w.prop_mat
			roda_no.add_child(m)
			var q := roda_no.global_position + Vector3(sin(an), 0, cos(an)) * 5.2
			m.global_position = Vector3(q.x, w.ground(q.x, q.z) - 0.15, q.z)
			m.rotation.y = an * 3.1
			m.scale = Vector3(0.62, 0.55, 0.62)
	Casos.alinha(w, roda_no, roda_p)
	for g in roda_g:
		Casos.alinha(w, g, g.home)
	if luta != "":
		return
	if noite and capuz() and d < 60.0 and roda_g.is_empty():
		for i in 6:
			var an := TAU * i / 7.0
			var g: Node3D = main.saga.make({"who": ORDEM[i], "look": look_de(ORDEM[i]), "ch": 0}, roda_p + Vector2(sin(an), cos(an)) * 4.1)
			g.habit = "p/fold" if ORDEM[i] != "Alegria" else "p/hip"
			g.face(roda_no.global_position - g.global_position)
			roda_g.append(g)
	elif (not noite or not capuz() or d > 90.0) and not roda_g.is_empty():
		for g in roda_g:
			if is_instance_valid(g):
				main.fx.ink(g.global_position, Color(0.1, 0.1, 0.16))
				g.queue_free()
		roda_g.clear()


func _desfaz_roda() -> void:
	for g in roda_g:
		if is_instance_valid(g):
			g.queue_free()
	roda_g.clear()
	if roda_no:
		roda_no.queue_free()
		roda_no = null


func entra_na_roda() -> void:
	var falta: Array = ORDEM.filter(func(q): return not venceu_de(q))
	if not main.progress.n.has("roda"):
		main.progress.n["roda"] = 1
		await main._say("Medo", ["[Medo]O menino está ouvindo.", "[Raiva]Deixa. Ele já devia ter chegado aqui."])
		var v := int(main.progress.n.get("vultos", 0))
		if v > 0:
			await main._say("Medo", ["[Medo]Você virou a cabeça %d %s. Eu contei." % [v, "vez" if v == 1 else "vezes"], "@Eram vocês.", "[Raiva]A gente nunca disse que não era."])
	if falta.is_empty():
		await main._say("Saudade", ["[Saudade]Já levou o que a gente tinha.", "[Alegria]Menos a minha piada do tomate!", "[Raiva]Fica até o fogo apagar."])
		return
	main.talking = true
	var ops: Array = falta.slice(0, 3)
	var c: int = await main.talk.ask("A roda", "Quem levanta?", ops + ["Hoje não"])
	main.talking = false
	if c >= ops.size():
		return
	var q: String = ops[c]
	var pl = main.player
	pl.hp = pl.max_hp
	main.fight = {"id": "", "kind": "irmao", "left": 0, "at": roda_p}
	main.fight_wait = 99.0
	pl.flying = false
	for g in roda_g:
		if is_instance_valid(g) and g.who == q:
			roda_g.erase(g)
			g.queue_free()
			break
	luta = q
	guarda = 0.0
	eco_t = 3.0
	main._spawn_enemy({"name": q, "look": look_de(q), "hp": 3.6, "beat": 24.0, "style": QUEM[q]["style"], "size": 1.0, "wanted": true})
	hp_era = main.enemy.hp
	eu_era = pl.hp
	dmg_base = main.enemy.dmg
	await main._say(q, DUELO[q][0])
	if is_instance_valid(main.enemy):
		main.enemy.cooldown = 0.5
		main.locked = true


# cada um luta com a emoção que dominou
func _briga(delta: float) -> void:
	var e = main.enemy
	var pl = main.player
	if not is_instance_valid(e) or main.fight.get("kind", "") != "irmao":
		if main.fight.is_empty() and not main.talking:
			luta = ""
		return
	if main.talking or e.dead:
		return
	var levou := maxf(hp_era - e.hp, 0.0)
	var levei := maxf(eu_era - pl.hp, 0.0)
	hp_era = e.hp
	eu_era = pl.hp
	eco_t -= delta
	match luta:
		"Medo":
			# desvia antes: só fica parado quem ele não viu armar
			if pl.action == "atk" and pl.t < pl.arm_at and e.state in ["chase", "windup", "strafe"] and eco_t <= 0.0:
				e.plan = "lado"
				e.plan_t = 0.4
				eco_t = 1.3
		"Raiva":
			guarda += levou
			if guarda > e.max_hp * 0.16 and eco_t <= 0.0:
				e.dmg = dmg_base * 2.4
				main._msg("Ele guardou tudo. Vai devolver.", 1.6)
				main.fx.ring(e.global_position, Color(1.0, 0.25, 0.12), 3.0, 0.7)
				guarda = 0.0
				eco_t = 9.0
			elif levei > dmg_base * 1.5 or eco_t < 4.0:
				e.dmg = dmg_base
		"Tristeza":
			main.vida.weather = move_toward(main.vida.weather, 1.0, delta * 0.5)
			if e.global_position.distance_to(pl.global_position) < 8.0:
				pl.stamina = maxf(0.0, pl.stamina - 17.0 * delta)
		"Alegria":
			if levei > 0.0 and eco_t <= 0.0:
				eco_t = 5.0
				main.fx.ring(e.global_position + Vector3(0, 0.1, 0), Color(1.0, 0.86, 0.35), 2.2, 0.6)
				main.bark(["[Alegria]" + ["E um, e dois!", "Olha o passo!", "Roda, roda!"][randi() % 3]])
		"Culpa":
			if levei > 0.0:
				e.hp = maxf(1.0, e.hp - levei * 1.6)
				hp_era = e.hp
				main.fx.dust(e.global_position + Vector3(0, 1.2, 0), 2, 0.8, Color(0.95, 0.97, 1.0, 0.4))
		"Saudade":
			if eco_t <= 0.0:
				# um vulto que já se foi levanta do lado e bate junto
				eco_t = 5.5
				var a := randf() * TAU
				var p: Vector3 = pl.global_position + Vector3(cos(a), 0, sin(a)) * 7.0
				p.y = main.world.ground(p.x, p.z) + 1.2
				main.fx.flash(p, Color(0.7, 0.75, 1.0), 1.6)
				main.fx.ink(p - Vector3(0, 1.0, 0), Color(0.65, 0.7, 1.0))
				await get_tree().create_timer(0.55).timeout
				if is_instance_valid(e) and not e.dead and luta != "":
					main.spawn_blast(p, (pl.global_position + Vector3(0, 1.1, 0) - p).normalized(), e.dmg * 0.8, false)


func venceu() -> void:
	var q := luta
	luta = ""
	if q == "":
		return
	await main._say(q, DUELO[q][1])
	main.progress.n["irm_" + q] = 1
	main.player.stats()
	main._gain(900)
	main.fx.sound("an_brilho", 0.8, -2.0)
	main._msg("%s\n%s" % [q.to_upper(), DUELO[q][2]], 6.0)
	main.progress.save()
	for g in roda_g:
		if is_instance_valid(g):
			g.queue_free()
	roda_g.clear()
