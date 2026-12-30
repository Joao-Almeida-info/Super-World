extends Node3D
# O FILME DO MUNDO: o que todo mundo sabe, contado em desenho a tinta, antes de o jogador virar criança.
# Ninguém tem nome aqui. O que ainda é segredo aparece só como sombra.
signal acabou
const Look = preload("res://scripts/look.gd")
const Ator = preload("res://scripts/ator.gd")
const Palcos = preload("res://scripts/mundo_palcos.gd")
const Prancha = preload("res://scripts/prancha.gd")
const Capitulo = preload("res://scripts/capitulo1.gd")
const FIM := 97.05
# [começa, cenário, câmera de, até, olha de, até, abertura, quanto a tinta demora para entrar]
const CENAS := [
	[0.0, "vila", Vector3(0, 2.6, 30), Vector3(0, 2.2, 23), Vector3(0, 1.2, -12), Vector3(0.6, 1.6, -14), 40.0, 2.6],
	[7.55, "mundos", Vector3(-3.0, 0.4, 17), Vector3(1.5, 0.0, 15.5), Vector3(-1.0, 0, 0), Vector3(1.0, 0, 0), 42.0, 1.4],
	[13.9, "sente", Vector3(0.6, 1.10, 2.7), Vector3(0.3, 1.16, 2.0), Vector3(0, 1.20, 0), Vector3(0, 1.26, 0), 34.0, 0.9],
	[20.7, "povos", Vector3(0, 0.35, 6.4), Vector3(0, 0.4, 5.8), Vector3(0, 1.0, 0), Vector3(0, 1.05, 0), 40.0, 0.7],
	[23.3, "pedra", Vector3(1.3, 0.75, 2.7), Vector3(0.95, 0.85, 2.3), Vector3(0, 1.15, 0), Vector3(0, 1.2, 0), 42.0, 0.28],
	[24.98, "pernas", Vector3(-3.4, 0.45, 3.3), Vector3(-3.1, 0.5, 3.0), Vector3(-0.6, 0.85, 0), Vector3(0.7, 0.85, 0), 44.0, 0.24],
	[26.5, "lamina", Vector3(1.6, 0.8, 3.3), Vector3(1.3, 0.9, 2.9), Vector3(0, 1.25, 0), Vector3(0, 1.3, 0), 42.0, 0.24],
	[28.6, "medo", Vector3(0.4, 1.7, 8.8), Vector3(0.2, 1.4, 7.2), Vector3(0, 1.0, 0), Vector3(0, 0.9, 0), 42.0, 1.5],
	[33.95, "chao", Vector3(0.2, 1.4, 7.2), Vector3(0, 1.2, 5.6), Vector3(0, 0.6, 0), Vector3(0, 0.9, -1.5), 42.0, 0.05],
	[39.3, "ninho", Vector3(0, 0.9, 4.6), Vector3(0, 1.15, 1.7), Vector3(0, 1.15, -2), Vector3(0, 1.3, -2.4), 46.0, 0.5],
	[42.2, "guilda", Vector3(2.2, 1.7, 4.6), Vector3(0.9, 1.6, 3.4), Vector3(-1.6, 1.3, -2.0), Vector3(-1.4, 1.4, -2.4), 48.0, 0.9],
	[45.1, "cinco", Vector3(0, -0.75, 12.0), Vector3(0, -0.65, 10.6), Vector3(0, 1.45, 0), Vector3(0, 1.35, 0), 40.0, 0.9],
	[52.7, "vila2", Vector3(3.5, 1.4, 15), Vector3(2.4, 1.7, 12), Vector3(0.5, 0.4, -12), Vector3(0.6, 1.4, -14), 44.0, 0.8],
	[60.3, "voltam", Vector3(0, -0.75, 12.6), Vector3(0, -0.70, 11.6), Vector3(0, 1.45, 0), Vector3(0, 1.40, 0), 40.0, 1.9],
	[67.1, "portao", Vector3(1.6, 0.9, 25), Vector3(0.4, 1.1, 21), Vector3(0, 7.5, 0), Vector3(0, 6.2, 0), 50.0, 0.7],
	[69.95, "estrada", Vector3(0.9, 0.9, 6.0), Vector3(0.6, 0.95, 5.0), Vector3(0, 1.2, -8), Vector3(0, 1.1, -3), 40.0, 0.9],
	[73.12, "some", Vector3(0.9, 0.42, 2.0), Vector3(0.75, 0.38, 1.75), Vector3(-0.1, 0.16, -0.6), Vector3(-0.1, 0.16, -0.6), 40.0, 0.10],
	[74.62, "procura", Vector3(-0.5, 0.5, 2.7), Vector3(-0.4, 0.55, 2.3), Vector3(0.1, 0.8, -1.5), Vector3(0.1, 0.8, -1.5), 46.0, 0.35],
	[76.12, "duas", Vector3(0.9, 0.42, 2.0), Vector3(0.95, 0.46, 2.15), Vector3(0.05, 0.16, -0.6), Vector3(0.05, 0.16, -0.6), 42.0, 0.05],
	[77.75, "casa", Vector3(2.9, 1.75, 3.9), Vector3(1.4, 1.65, 3.5), Vector3(-0.2, 0.95, -0.4), Vector3(-0.6, 0.95, -0.3), 44.0, 1.3],
	[85.75, "menor", Vector3(-0.95, 0.98, 0.62), Vector3(-1.42, 0.93, 0.27), Vector3(-2.3, 0.88, -0.1), Vector3(-2.33, 0.94, -0.1), 34.0, 0.7],
	[91.57, "fim", Vector3.ZERO, Vector3.ZERO, Vector3.FORWARD, Vector3.FORWARD, 40.0, 0.0],
]
const FALAS := [
	[1.6, 5.4, "Há vinte anos, uma vila de Umbra parou de responder."],
	[7.65, 13.0, "São cinco mundos, e em todos as pessoas sentem demais."],
	[14.1, 17.9, "Quando alguém sente muito forte, sobra uma força no corpo."], [18.4, 20.4, "Deram a ela o nome de ki."],
	[20.85, 23.1, "Cada povo guardou o ki de um jeito:"], [23.35, 27.8, "uns na pedra da pele, outros nas pernas, outros na espada."],
	[28.85, 32.2, "O medo também deixa força, e essa não some."], [32.5, 35.95, "Onde muita gente teve medo junto, ela fica no chão."],
	[36.3, 39.0, "As feras sentem o cheiro e fazem ninho."], [39.4, 41.4, "É assim que nasce uma masmorra."],
	[42.4, 44.95, "Para entrar nelas, criaram as guildas."], [45.2, 48.4, "Para o que as guildas não davam conta, havia um esquadrão."],
	[48.6, 52.2, "Eram cinco guerreiros, e sempre voltavam os cinco."], [53.0, 54.4, "O esquadrão foi ver."],
	[60.7, 63.3, "Dessa vez, não voltaram os cinco."], [63.6, 66.2, "Quem voltou não contou o que viu."],
	[67.5, 69.35, "Umbra fechou os portões."], [69.6, 73.0, "Depois disso, gente começou a sumir nas estradas."],
	[73.2, 74.45, "Primeiro os fracos."], [74.65, 77.2, "Depois quem ia procurar por eles."],
	[78.05, 82.3, "Numa vila de Terranova mora uma mulher que não fala desse assunto."], [82.55, 85.4, "Ela cria as crianças que ninguém veio buscar."],
	[86.1, 88.1, "O menor chegou sem chorar."], [88.4, 89.9, "Até hoje não chorou."],
]
const CLAROES := [[54.65, Color(1.0, 0.62, 0.20)], [55.55, Color(0.35, 0.65, 1.0)], [56.2, Color(1.0, 0.85, 0.30)], [56.95, Color(0.70, 0.35, 1.0)], [57.6, Color(1.0, 0.45, 0.15)], [59.05, Color(1.0, 0.10, 0.06)]]
var main
var on := false
var t := 0.0
var cena := -1
var pronto := false
var fila: Array = []
var A := {}
var S := {}                  # cenário -> [nó, fábrica]
var X := {}                  # lugar de cada cenário no palco
var cam: Camera3D
var folha := ShaderMaterial.new()
var ceu := ShaderMaterial.new()
var bola: MeshInstance3D
var luzes: Array = []
var claro := 0.0
var claro_c := Color.WHITE
var treme := 0.0
var camada: CanvasLayer
var leg: Label
var dica: Label
var logo
var voz := AudioStreamPlayer.new()
var som := AudioStreamPlayer.new()
var escondidos: Array = []
var antes := {}
var feito := {}


func _ready() -> void:
	process_priority = 900


func roda(m, joao: Dictionary) -> void:
	main = m
	global_position = Vector3(main.player.global_position.x, 2600.0, main.player.global_position.z)
	for c in [main.player, main.hud, main.marker, main.vida]:
		if c.visible:
			escondidos.append(c)
			c.visible = false
	main.ajustes.calada = true
	main.ajustes.music("", 0.3)
	main.fx.lugar({})
	var e: Environment = main.world.env
	antes = {"modo": e.background_mode, "cor": e.background_color, "nevoa": e.fog_enabled, "relogio": main.world.clock}
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	e.fog_enabled = false
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	folha.shader = load("res://shaders/desenho.gdshader")
	folha.render_priority = 127
	folha.set_shader_parameter("pinta", 0.0)
	var tela := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	tela.mesh = q
	tela.material_override = folha
	tela.extra_cull_margin = 16000.0
	tela.position.z = -1.0
	cam.add_child(tela)
	bola = MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 400.0
	b.height = 800.0
	bola.mesh = b
	ceu.shader = load("res://shaders/ceu_filme.gdshader")
	bola.material_override = ceu
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bola)
	camada = CanvasLayer.new()
	camada.layer = 46
	add_child(camada)
	leg = Label.new()
	leg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	leg.add_theme_font_size_override("font_size", 27)
	leg.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	leg.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.05))
	leg.add_theme_constant_override("outline_size", 10)
	camada.add_child(leg)
	leg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	leg.offset_top = -84
	leg.offset_bottom = -34
	dica = Label.new()
	dica.text = "Toque duas vezes para pular"
	dica.add_theme_font_size_override("font_size", 18)
	dica.add_theme_color_override("font_outline_color", Color.BLACK)
	dica.add_theme_constant_override("outline_size", 6)
	camada.add_child(dica)
	dica.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dica.position += Vector2(-270, 14)
	dica.modulate.a = 0.0
	logo = preload("res://scripts/logo.gd").new()
	logo.size = Vector2(560, 150)
	logo.visible = false
	camada.add_child(logo)
	voz.stream = load("res://sounds/narra_mundo.ogg")
	voz.bus = "Voz"
	som.stream = load("res://music/mundo.ogg")
	som.bus = "Musica"
	add_child(voz)
	add_child(som)
	for i in ["vila", "mundos", "vazio", "ninho", "guilda", "crista", "portao", "estrada", "mesa_cheia"].size():
		X[["vila", "mundos", "vazio", "ninho", "guilda", "crista", "portao", "estrada", "mesa_cheia"][i]] = Vector3(i * 260.0, 0, 0)
	_elenco(joao)
	on = true


func _elenco(joao: Dictionary) -> void:
	var CH: Array = main.Story.CH
	fila = []
	for i in 4:
		var d: Dictionary
		d = Look.random()
		d.merge({"extra": 0, "acc": 0, "acess": 0, "acess2": 0, "marks": 0}, true)
		fila.append(["g%d" % i, d])
	fila.append(["sente", Look.preset("Humano").merged({"sex": 1, "voice": 2, "hair": 23, "hairc": 1, "c1": 6, "c2": 7}, true)])
	fila.append(["pedra", Look.preset("Rochoso").merged({"acc": 0}, true)])
	fila.append(["pernas", Look.preset("Ferino")])
	fila.append(["lamina", Look.preset("Humano").merged({"hair": 13, "c1": 8, "c2": 9, "build": 1}, true)])
	fila.append(["e0", (CH[1]["mlook"] as Dictionary).merged({"beard": 0}, true)])
	fila.append(["e1", CH[3]["mlook"]])
	fila.append(["e2", (CH[0]["mlook"] as Dictionary).merged({"alt": 172}, true)])
	fila.append(["e3", Look.preset("Humano").merged({"build": 2, "height": 2, "hair": 3, "acc": 0, "tail": 0}, true)])
	fila.append(["e4", (CH[4]["look"] as Dictionary).merged({"acc": 0}, true)])
	fila.append(["ione", CH[0]["mlook"]])
	fila.append(["menor", Capitulo._menor(joao)])
	fila.append(["k0", main.saga._look({"look": Capitulo.CAIO_MENINO, "ch": 0})])
	var i := 1
	for r in ["Ferino", "Rochoso", "Abissal", "Áureo", "Autômato", "Astral"]:
		fila.append(["k%d" % i, Look.preset(r).merged({"kid": 1, "alt": [132, 146, 136, 138, 140, 134][i - 1], "build": 0, "beard": 0, "acc": 0, "marks": 0, "corpo": 2 if r != "Rochoso" else 0}, true)])
		i += 1


func _monta_um() -> void:
	if not fila.is_empty():
		var x: Array = fila.pop_front()
		var a = Ator.new()
		add_child(a)
		a.build_body()
		var base: Dictionary = Look.DEFAULTS[x[1].get("race", "Humano")].duplicate()
		base.merge(x[1], true)
		a.apply_look(Look.full(base))
		a.world_ref = self      # o pé procura o chão do desenho, não o do planeta lá embaixo
		a.on(false)
		A[x[0]] = a
		return
	for nome in X:
		if not S.has(nome):
			var no := Node3D.new()
			add_child(no)
			no.position = X[nome]
			var P = Palcos.new()
			if nome == "mundos":
				_mundos(no)
			else:
				P.ergue({"vila": "vila_umbra"}.get(nome, nome), no)
			for m in no.find_children("*", "MeshInstance3D", true, false):
				if m.material_override is StandardMaterial3D:
					m.material_override.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT      # chão visto de raspão não escurece
			no.visible = false
			S[nome] = [no, P]
			return
	# as duas lanternas
	for k in 2:
		var l := Node3D.new()
		add_child(l)
		var P2 = Palcos.new()
		P2._faz("vazio_nada", l)
		luzes.append(l)
	pronto = true


func _mundos(no: Node3D) -> void:
	var cores := [Color(0.30, 0.62, 0.80), Color(0.85, 0.40, 0.22), Color(0.80, 0.92, 1.0), Color(0.40, 0.72, 0.55), Color(0.30, 0.22, 0.34)]
	for i in 5:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = [1.7, 1.35, 1.25, 1.5, 1.6][i]
		s.height = s.radius * 2.0
		m.mesh = s
		var k := ShaderMaterial.new()
		k.shader = load("res://shaders/planeta.gdshader")
		k.set_shader_parameter("base", cores[i])
		k.set_shader_parameter("seed", 3.0 + i * 5.7)
		m.material_override = k
		m.position = Vector3(-7.6 + i * 3.8, [0.5, -1.0, 0.9, -0.7, 0.4][i], [0.0, 1.6, -1.8, 1.0, -0.8][i])
		no.add_child(m)


# a altura do chão desenhado debaixo do pé
func _pisa(set_: String, p: Vector3) -> float:
	return S[set_][1].altura(p.x - X[set_].x, p.z - X[set_].z) + 0.015


func ground(x: float, z: float) -> float:
	var p := Vector3(x, 0, z) - global_position
	for n in S:
		if S[n][0].visible:
			return global_position.y + (_pisa(n, p) if n in ["vila", "crista"] else 0.0)
	return global_position.y


func normal(_x: float, _z: float) -> Vector3:
	return Vector3.UP


# ---------------------------------------------------------------- atores
func poe(n: String, set_: String, at: Vector3, yaw: float, anim: String, ritmo := 1.0, seek := 0.0):
	var a = A[n]
	a.on(true)
	a.position = X[set_] + at
	a.rotation = Vector3(0, yaw + PI, 0)      # 0 olha para a câmera
	a.velocity = Vector3.ZERO
	a.reach.clear()
	a.gaze = Vector3.INF
	a.feel = ""
	a.grounded = true
	a.play(anim, ritmo, true, 0.0)
	a.anim.seek(seek, true)
	return a


func tira() -> void:
	for n in A:
		A[n].on(false)


func _palco(nome: String) -> void:
	for n in S:
		S[n][0].visible = n == nome
	bola.position = X[nome]


func _ceu(alto: Color, meio: Color, chao: Color, sol := 0.0, sc := Color.WHITE, sd := Vector3(0, 0.05, -1), est := 0.0) -> void:
	for q in [["alto", alto], ["meio", meio], ["chao", chao], ["sol", sol], ["sol_c", sc], ["sol_d", sd], ["estrelas", est], ["montes", 0.0 if cena == 1 else 1.0]]:
		ceu.set_shader_parameter(q[0], q[1])


var sol_d := Vector3(-0.4, -0.7, -0.5)
var sol_c := Color.WHITE
var sol_e := 1.0
func _sol(d: Vector3, c: Color, e: float) -> void:
	sol_d = d
	sol_c = c
	sol_e = e


func _entra(i: int) -> void:
	tira()
	for l in luzes:
		l.visible = false
	claro = 0.0
	folha.set_shader_parameter("claro", 1.0)
	folha.set_shader_parameter("noite", 0.0)
	folha.set_shader_parameter("rumo", [Vector2(1, 0.25), Vector2(-1, 0.3), Vector2(0.3, 1), Vector2(1, -0.5)][i % 4])
	var P: Array = [Color(0.16, 0.14, 0.20), Color(0.42, 0.34, 0.36), Color(0.10, 0.09, 0.11)]
	match str(CENAS[i][1]):
		"vila", "vila2":
			_palco("vila")
			_ceu(Color(0.20, 0.17, 0.25), Color(0.62, 0.40, 0.33), Color(0.08, 0.07, 0.09), 0.0)
			_sol(Vector3(0.5, -0.5, -0.4), Color(0.75, 0.72, 0.95), 0.34)
			folha.set_shader_parameter("noite", 0.45)
			for j in S["vila"][1].janelas.size():
				S["vila"][1].janelas[j].visible = str(CENAS[i][1]) == "vila"
			if str(CENAS[i][1]) == "vila2":
				for k in 5:
					poe("e%d" % k, "vila", Vector3([-0.75, 1.35, 0.35, -0.5, 1.5][k], 0, 5.4 + [0.2, -0.1, -1.3, 1.5, 1.7][k]), PI, "c/anda", 0.92, k * 0.31)
		"mundos":
			_palco("mundos")
			_ceu(Color(0.50, 0.44, 0.36), Color(0.72, 0.64, 0.50), Color(0.50, 0.44, 0.36), 0.0)
			_sol(Vector3(-0.8, -0.45, -0.5), Color(1, 0.95, 0.85), 1.1)
		"sente":
			_palco("vazio")
			_ceu(P[0], Color(0.60, 0.52, 0.44), P[2])
			_sol(Vector3(-0.8, -0.5, -0.35), Color(1, 0.92, 0.80), 0.95)
			var a = poe("sente", "vazio", Vector3.ZERO, 0.0, "p/a_peito", 0.45)
			a.feel = "rage"
			a.gaze = global_position + X["vazio"] + Vector3(0.1, 0.6, 2.0)
		"povos":
			_palco("vazio")
			_ceu(Color(0.62, 0.54, 0.42), Color(0.88, 0.76, 0.56), Color(0.24, 0.20, 0.18), 0.0)
			_sol(Vector3(0.3, -0.5, 0.8), Color(1, 0.9, 0.75), 0.25)
			poe("pedra", "vazio", Vector3(-2.3, 0, 0), 0.35, "p/fold", 0.8)
			poe("pernas", "vazio", Vector3(0, 0, 0.4), 0.0, "p/calm", 0.9)
			poe("lamina", "vazio", Vector3(2.2, 0, 0), -0.35, "p/lam_idle", 0.8)
		"pedra":
			_palco("vazio")
			_ceu(Color(0.30, 0.25, 0.22), Color(0.85, 0.70, 0.48), P[2])
			_sol(Vector3(-0.7, -0.6, -0.4), Color(1, 0.90, 0.75), 1.15)
			poe("pedra", "vazio", Vector3.ZERO, 0.45, "p/cross", 0.55, 0.0).feel = "rage"
		"pernas":
			_palco("vazio")
			_ceu(Color(0.62, 0.54, 0.42), Color(0.90, 0.78, 0.58), P[2])
			_sol(Vector3(0.4, -0.6, -0.6), Color(1, 0.92, 0.80), 1.05)
			poe("pernas", "vazio", Vector3(-2.6, 0, 0), PI * 0.5, "p/fuga", 1.15).feel = "effort"
		"lamina":
			_palco("vazio")
			_ceu(Color(0.24, 0.22, 0.26), Color(0.74, 0.66, 0.58), P[2])
			_sol(Vector3(0.7, -0.5, -0.45), Color(1, 0.95, 0.88), 1.15)
			poe("lamina", "vazio", Vector3.ZERO, -0.5, "p/lam_1", 0.62, 0.02).feel = "focus"
		"medo", "chao":
			_palco("ninho")
			_ceu(Color(0.16, 0.14, 0.20), Color(0.52, 0.42, 0.40), Color(0.10, 0.09, 0.10))
			_sol(Vector3(0.2, -0.75, -0.4), Color(0.85, 0.85, 1.0), 0.62)
			folha.set_shader_parameter("noite", 0.35)
			if str(CENAS[i][1]) == "medo":
				for k in 4:
					var a = poe("g%d" % k, "ninho", Vector3([-0.95, -0.30, 0.38, 1.0][k], 0, [2.75, 3.15, 2.6, 3.1][k]), [2.6, 0.3, -0.5, -2.4][k], ["p/colo", "p/a_recua", "p/a_susto", "p/senta"][k] if k != 0 else "p/a_testa", 0.5, 0.35)
					a.feel = "hurt"
		"ninho":
			_palco("ninho")
			_ceu(Color(0.10, 0.09, 0.14), Color(0.34, 0.26, 0.28), Color(0.07, 0.06, 0.07))
			_sol(Vector3(0.2, -0.75, -0.4), Color(0.8, 0.8, 1.0), 0.45)
			folha.set_shader_parameter("noite", 0.75)
		"guilda":
			_palco("guilda")
			_ceu(P[0], P[1], P[2])
			_sol(Vector3(-0.35, -0.8, -0.5), Color(1, 0.86, 0.68), 0.85)
			poe("pedra", "guilda", Vector3(-1.9, 0, -2.0), PI, "g/g_espera", 0.9)
			poe("g1", "guilda", Vector3(-0.7, 0, -1.8), PI - 0.5, "p/a_aponta", 0.6)
			poe("lamina", "guilda", Vector3(1.6, 0, -1.2), -1.2, "g/g_fala2", 1.0)
			poe("pernas", "guilda", Vector3(2.0, 0, 0.6), 2.2, "g/g_fala4", 1.0)
			poe("g2", "guilda", Vector3(-3.05, 0, -0.9), -PI * 0.5, "Sitting_Idle_Loop", 0.9)
			poe("g3", "guilda", Vector3(-5.15, 0, -0.9), PI * 0.5, "Sitting_Idle_Loop", 0.8, 1.0)
		"cinco":
			_palco("crista")
			_ceu(Color(0.58, 0.46, 0.34), Color(0.95, 0.72, 0.40), Color(0.14, 0.11, 0.10), 0.85, Color(1.0, 0.42, 0.14), Vector3(0.0, 0.16, -1.0))
			_sol(Vector3(0, -0.2, 1.0), Color(1, 0.7, 0.5), 0.02)
			for k in 5:
				poe("e%d" % k, "crista", Vector3([-8.6, -7.1, -5.6, -4.0, -2.3][k], 0, 0.0), PI * 0.5, "c/anda", 0.95, k * 0.27)
		"voltam":
			_palco("crista")
			_ceu(Color(0.60, 0.57, 0.54), Color(0.86, 0.82, 0.74), Color(0.16, 0.14, 0.14), 0.0)
			_sol(Vector3(0, -0.2, 1.0), Color(0.8, 0.85, 1.0), 0.02)
			# a volta: a mesma fila, com dois buracos
			for k in [0, 1, 2]:
				poe("e%d" % k, "crista", Vector3([3.1, 6.6, 8.1][k], 0, 0.0), -PI * 0.5, "c/calma", 0.72, k * 0.4)
		"portao":
			_palco("portao")
			_ceu(Color(0.10, 0.06, 0.09), Color(0.80, 0.18, 0.08), Color(0.10, 0.06, 0.07), 0.55, Color(1.0, 0.25, 0.08), Vector3(0.0, 0.10, -1.0))
			_sol(Vector3(0.4, -0.6, -0.5), Color(0.75, 0.72, 0.9), 0.55)
			folha.set_shader_parameter("noite", 0.55)
		"estrada", "some", "procura", "duas":
			_palco("estrada")
			_ceu(Color(0.22, 0.22, 0.30), Color(0.58, 0.55, 0.56), Color(0.12, 0.12, 0.13))
			_sol(Vector3(0.3, -0.7, -0.4), Color(0.80, 0.85, 1.0), 0.46)
			folha.set_shader_parameter("noite", 0.5)
			luzes[0].visible = true
			if str(CENAS[i][1]) == "estrada":
				poe("g0", "estrada", Vector3(0, 0, -9.5), 0.0, "c/calma", 1.05).gaze = Vector3.INF
			else:
				_lanterna(0, X["estrada"] + Vector3(-0.18, 0.02, -0.6), 1.35)
			if str(CENAS[i][1]) == "procura":
				poe("g3", "estrada", Vector3(0.35, 0, -3.2), 0.1, "c/calma", 0.9, 0.3)
				luzes[1].visible = true
			if str(CENAS[i][1]) == "duas":
				luzes[1].visible = true
				_lanterna(1, X["estrada"] + Vector3(0.30, 0.02, -0.85), -1.2)
		"casa", "menor":
			_palco("mesa_cheia")
			_ceu(P[0], P[1], P[2])
			_sol(Vector3(-0.35, -0.8, -0.42), Color(1.0, 0.86, 0.68), 0.95)
			var io = poe("ione", "mesa_cheia", Vector3(1.55, 0, -0.55), -PI * 0.5, "p/calm", 0.8)
			io.gaze = global_position + X["mesa_cheia"] + Vector3(0.6, 0.7, 0.0)
			for k in 7:
				var x: float = [0.70, -1.62, -0.85, -0.08, -1.62, -0.85, -0.08][k]
				var fundo: bool = k < 4
				var a = poe("k%d" % k, "mesa_cheia", Vector3(x, 0, -0.92 if fundo else 0.74), 0.0 if fundo else PI, "Sitting_Idle_Loop", 0.8 + 0.07 * k, k * 0.37)
				a.gaze = global_position + X["mesa_cheia"] + Vector3(x + [0.6, 0.5, -0.5, 0.7, 0.8, -0.6, 0.4][k], 0.95, 0.0)
			var m = poe("menor", "mesa_cheia", Vector3(-2.35, 0, -0.1), PI * 0.5, "Sitting_Idle_Loop", 0.5)
			m.gaze = global_position + X["mesa_cheia"] + Vector3(-1.2, 0.86 if str(CENAS[i][1]) != "menor" else 0.98, 0.1)
		"fim":
			for n in S:
				S[n][0].visible = false
			logo.visible = true


func _lanterna(k: int, at: Vector3, tomba := 0.0) -> void:
	luzes[k].position = at
	luzes[k].rotation = Vector3(0, 0.4 * k, tomba)


func _uma(id: String, quando: float) -> bool:
	if t < quando or feito.has(id):
		return false
	feito[id] = true
	return true


func _process(delta: float) -> void:
	if not on:
		return
	if not pronto:
		_monta_um()
		if pronto:
			voz.play()
			som.play()
		return
	main.hud.visible = false
	t += delta
	if voz.playing or som.playing:
		var p := som if som.playing else voz
		var a: float = p.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if absf(a - t) > 0.10 and a > 0.2:
			t = a
	var i := 0
	while i < CENAS.size() - 1 and t >= CENAS[i + 1][0]:
		i += 1
	if i != cena:
		cena = i
		_entra(i)
	var c: Array = CENAS[i]
	var u: float = t - c[0]
	var dur: float = (CENAS[i + 1][0] if i + 1 < CENAS.size() else FIM) - c[0]
	_cena(str(c[1]), u, dur, delta)
	# câmera: anda o tempo todo, devagar, e treme só no tambor
	var k := clampf(u / dur, 0.0, 1.0)
	var s := lerpf(k, smoothstep(0.0, 1.0, k), 0.5)
	var o: Vector3 = X.get({"vila2": "vila", "sente": "vazio", "povos": "vazio", "pedra": "vazio", "pernas": "vazio", "lamina": "vazio", "medo": "ninho", "chao": "ninho", "cinco": "crista", "voltam": "crista", "some": "estrada", "procura": "estrada", "duas": "estrada", "casa": "mesa_cheia", "menor": "mesa_cheia"}.get(c[1], c[1]), Vector3.ZERO)
	treme = move_toward(treme, 0.0, delta * 1.6)
	cam.fov = c[6]
	cam.position = o + (c[2] as Vector3).lerp(c[3], s)
	cam.look_at(global_position + o + (c[4] as Vector3).lerp(c[5], s))
	cam.h_offset = randf_range(-1, 1) * treme * 0.05
	cam.v_offset = randf_range(-1, 1) * treme * 0.05
	main.world.sun.global_transform.basis = Basis.looking_at(sol_d.normalized(), Vector3.UP)
	main.world.sun.light_color = sol_c
	main.world.sun.light_energy = sol_e
	# a tinta
	folha.set_shader_parameter("passo", floorf(t * 7.0))
	folha.set_shader_parameter("pinta", clampf(u / maxf(c[7], 0.01), 0.0, 1.0) if c[1] != "fim" else 0.0)
	var ap := 0.0
	ap = maxf(ap, smoothstep(7.0, 7.45, t) * (1.0 - smoothstep(7.55, 7.75, t)))
	ap = maxf(ap, smoothstep(40.9, 41.9, t) * (1.0 - smoothstep(42.2, 42.5, t)))
	ap = maxf(ap, smoothstep(59.25, 60.1, t) * (1.0 - smoothstep(60.3, 60.9, t)))
	ap = maxf(ap, smoothstep(76.9, 77.6, t) * (1.0 - smoothstep(77.75, 78.2, t)))
	ap = maxf(ap, smoothstep(90.1, 91.5, t))
	folha.set_shader_parameter("apaga", ap)
	# legenda
	var txt := ""
	for q in FALAS:
		if t >= q[0] and t < q[1]:
			txt = q[2]
	leg.text = txt
	dica.modulate.a = clampf(1.0 - absf(t - 3.0) / 2.0, 0.0, 0.7) if toque_t <= 0.0 else 0.9
	toque_t = maxf(0.0, toque_t - delta)
	if t >= FIM:
		para()


func _cena(n: String, u: float, dur: float, delta: float) -> void:
	if n in ["casa", "menor"]:
		# banco é de adulto: a criança sobe nele e o pé não chega no chão
		for k in ["k0", "k1", "k2", "k3", "k4", "k5", "k6", "menor"]:
			var sk: Skeleton3D = A[k].skeleton
			var q: float = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis"))).origin.y - global_position.y
			A[k].position.y += clampf(0.53 - q, -0.6, 0.6)
	match n:
		"vila":
			# uma janela por vez, no estalo da madeira
			var J: Array = S["vila"][1].janelas
			var ap := [5.15, 5.45, 5.7, 5.95, 6.12, 6.3, 6.5]
			for j in J.size():
				var q: float = ap[j * ap.size() / J.size()] + 0.05 * (j % 4) if j < J.size() - 1 else 7.0
				J[j].visible = t < q
			if _uma("sino", 7.0):
				treme = 1.0
		"vila2":
			for k in 5:
				var a = A["e%d" % k]
				a.position.z -= delta * 1.32
				a.position.y = _pisa("vila", a.position)
			for q in CLAROES:
				if _uma("cl%s" % q[0], q[0]):
					claro = 1.0
					claro_c = q[1]
					treme = 0.8 if q[0] < 59.0 else 2.2
			claro = move_toward(claro, 0.0, delta * (2.6 if t < 59.0 else 0.8))
			var b := claro * claro
			_ceu(Color(0.20, 0.17, 0.25).lerp(claro_c, b * 0.35), Color(0.50, 0.32, 0.30).lerp(claro_c * 1.25, b), Color(0.08, 0.07, 0.09), b * 1.5, claro_c, Vector3([0.1, -0.25, 0.3, 0.0, -0.1, 0.05][mini(int((t - 54.0) / 1.0), 5) if t > 54.0 else 0], 0.06, -1.0))
		"sente":
			var a = A["sente"]
			if _uma("ki", 17.0):
				a.set_aura(true, Color(1.0, 0.40, 0.12), 0.9)
				treme = 0.5
			if t > 16.9:
				# o que sobra no corpo acende o papel atrás dela
				var b := smoothstep(16.9, 18.4, t) * (0.92 + 0.08 * sin(t * 7.0))
				_ceu(Color(0.16, 0.14, 0.20), Color(0.60, 0.52, 0.44), Color(0.10, 0.09, 0.11), b * 1.25, Color(1.0, 0.40, 0.10), Vector3(-0.12, 0.06, -1.0))
				a.position.y = 0.04 * sin(u * 2.0) + 0.02
			S["vazio"][0].position = X["vazio"]
		"pedra":
			if _uma("soco", 23.72):
				treme = 1.2
		"pernas":
			A["pernas"].position.x += delta * 4.2
		"chao":
			# foram embora. O que sentiram ficou
			if _uma("fumo", 33.95):
				_fumaca()
		"ninho":
			if _uma("olhos", 39.35):
				_olhos()
		"cinco", "voltam":
			for q in (["e0", "e1", "e2", "e3", "e4"] if n == "cinco" else ["e0", "e1", "e2"]):
				A[q].position.x += delta * (1.34 if n == "cinco" else -0.86)
				A[q].position.y = _pisa("crista", A[q].position)
			if n == "cinco":
				A["sente"].set_aura(false)
		"portao":
			var f: Array = S["portao"][1].folhas
			var k := clampf((t - 67.45) / 1.92, 0.0, 1.0)
			var v := 6.4 * (1.0 - k * k * (1.6 - 0.6 * k))
			f[0].position.x = -v
			f[1].position.x = v
			if _uma("bate", 69.36):
				treme = 2.0
				ceu.set_shader_parameter("sol", 0.0)
		"estrada":
			var a = A["g0"]
			a.position.z += delta * 1.45
			_lanterna(0, a.position + Vector3(-0.32, 0.72 + 0.02 * sin(t * 6.0), 0.16), 0.10 * sin(t * 3.0))
		"some", "duas":
			for k in luzes.size():
				luzes[k].rotation.x = 0.05 * sin(u * 5.0) * exp(-u * 1.4)
		"procura":
			var a = A["g3"]
			a.position.z += delta * 0.95
			_lanterna(1, a.position + Vector3(0.32, 0.72, 0.18), 0.10 * sin(t * 3.0))
		"fim":
			var z := 1.35 + 1.4 * pow(1.0 - clampf(u * 3.4 - 0.9, 0.0, 1.0), 2.0)
			logo.k = clampf(u * 2.6 - 0.7, 0.0, 1.0)
			logo.visible = u > 0.33
			logo.scale = Vector2(z, z)
			var tela := get_viewport().get_visible_rect().size
			logo.position = Vector2(tela.x * 0.5 - 232.0 * z, tela.y * 0.48 - 75.0 * z)
			camada.offset = Vector2.ZERO
			logo.modulate.a = 1.0 - smoothstep(FIM - 1.2, FIM - 0.2, t)


# o que sobrou do medo: vermelho rente ao chão, entrando pelas frestas da pedra
var no_medo: Node3D
func _fumaca() -> void:
	no_medo = Node3D.new()
	S["ninho"][0].add_child(no_medo)
	var k := StandardMaterial3D.new()
	k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.albedo_color = Color(0.98, 0.10, 0.06)
	# fios finos, saindo de onde cada um estava e entrando no escuro. Não é sangue: é cheiro
	for i in 64:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 6
		s.rings = 6
		m.mesh = s
		m.material_override = k
		var g := i % 4
		var de := Vector3([-0.95, -0.30, 0.38, 1.0][g] + 0.10 * sin(i * 2.4), 0.10 + 0.05 * (i % 5), [2.75, 3.15, 2.6, 3.1][g] + 0.15 * cos(i * 1.7))
		var fim := Vector3(0.45 * sin(i * 1.3), 0.7 + 0.6 * fposmod(i * 0.37, 1.0), -2.3)
		m.position = de
		no_medo.add_child(m)
		var fase := i * 0.055
		m.scale = Vector3.ONE * 0.0001
		var tw := m.create_tween()
		tw.tween_interval(fase)
		tw.tween_method(func(u: float):
			var onda := Vector3(0.16 * sin(u * 7.0 + i), 0.12 * sin(u * 5.0 + i * 0.7), 0) * sin(u * PI)
			var u2 := minf(u + 0.02, 1.0)
			var onda2 := Vector3(0.16 * sin(u2 * 7.0 + i), 0.12 * sin(u2 * 5.0 + i * 0.7), 0) * sin(u2 * PI)
			m.position = de.lerp(fim, u) + onda
			var d := de.lerp(fim, u2) + onda2 - m.position
			var e := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.94, 1.0, u))
			if d.length() > 0.0001:
				m.basis = Basis.looking_at(d.normalized(), Vector3.UP) * Basis.from_scale(Vector3(0.019 * e + 0.0001, 0.019 * e + 0.0001, 0.36 * e + 0.0001))
		, 0.0, 1.0, 3.2)


func _olhos() -> void:
	if no_medo:
		no_medo.queue_free()
		no_medo = null
	for q in [[Vector3(-0.42, 1.55, -1.93), 0.0], [Vector3(0.45, 1.05, -1.93), 0.45], [Vector3(-0.72, 0.62, -1.93), 0.75], [Vector3(0.30, 1.92, -1.93), 0.95], [Vector3(0.80, 0.50, -1.93), 1.15]]:
		for sd in [-1.0, 1.0]:
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.05
			s.height = 0.10
			m.mesh = s
			var k := StandardMaterial3D.new()
			k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			k.albedo_color = Color(1.0, 0.16, 0.08)
			m.material_override = k
			m.position = q[0] + Vector3(sd * 0.11, 0, 0)
			m.rotation.z = sd * 0.45
			m.scale = Vector3(1.5, 0.01, 0.3)
			S["ninho"][0].add_child(m)
			var tw := m.create_tween()
			tw.tween_property(m, "scale:y", 0.62, 0.16).set_delay(q[1])


var toque_t := 0.0
func _input(e: InputEvent) -> void:
	if not on or not (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventJoypadButton) or not e.pressed or not pronto:
		return
	get_viewport().set_input_as_handled()
	if toque_t > 0.0 and toque_t < 1.15:
		para()
	elif toque_t <= 0.0:
		toque_t = 1.3


func para() -> void:
	if not on:
		return
	on = false
	voz.stop()
	som.stop()
	main.ajustes.calada = false
	var e: Environment = main.world.env
	e.background_mode = antes["modo"]
	e.background_color = antes["cor"]
	e.fog_enabled = antes["nevoa"]
	main.world.clock = antes["relogio"]
	main.world.advance(0.0)
	for c in escondidos:
		c.visible = true
	main.camera.current = true
	acabou.emit()
	queue_free()
