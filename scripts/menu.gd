extends Control
# Menu principal, ajustes, controles e créditos.
const C = preload("res://scripts/creator.gd")
var main
var logo: Control
var side: VBoxContainer
var page: PanelContainer
var body: VBoxContainer
var ver: Label
var http: HTTPRequest
var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var grad := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.03, 0.09, 0.86))
	g.set_color(1, Color(0.02, 0.03, 0.09, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 128
	gt.height = 8
	grad.texture = gt
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grad.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(grad)
	grad.anchor_right = 0.62
	grad.anchor_bottom = 1.0
	logo = preload("res://scripts/logo.gd").new()
	logo.position = Vector2(54, 30)
	logo.size = Vector2(560, 150)
	add_child(logo)
	side = VBoxContainer.new()
	side.position = Vector2(58, 208)
	side.add_theme_constant_override("separation", 10)
	add_child(side)
	for b in [["CONTINUAR", _play], ["PERSONAGEM", func(): main.show_creator()], ["TREINO LIVRE", func(): main.treina_livre()], ["AJUSTES", _settings], ["CONTROLES", _controls], ["CENAS", _scenes], ["CRÉDITOS", _credits]]:
		var n := C.btn(b[0], Vector2(330, 62), b[1])
		n.alignment = HORIZONTAL_ALIGNMENT_LEFT
		n.add_theme_font_size_override("font_size", 25)
		var s := C.style(Color(0.08, 0.1, 0.2, 0.75), 4)
		s.border_color = Color(1.0, 0.72, 0.2)
		s.border_width_left = 6
		s.content_margin_left = 22
		n.add_theme_stylebox_override("normal", s)
		n.add_theme_stylebox_override("hover", s)
		side.add_child(n)
	side.get_child(0).add_theme_stylebox_override("normal", _hot())
	side.get_child(0).add_theme_stylebox_override("hover", _hot())
	page = PanelContainer.new()
	var sb := C.style(Color(0.05, 0.07, 0.14, 0.94), 12)
	sb.set_content_margin_all(22)
	page.add_theme_stylebox_override("panel", sb)
	page.visible = false
	add_child(page)
	page.anchor_left = 0.36
	page.anchor_right = 0.97
	page.anchor_top = 0.05
	page.anchor_bottom = 0.95
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	page.add_child(v)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	body = VBoxContainer.new()
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	sc.add_child(body)
	v.add_child(C.btn("VOLTAR", Vector2(220, 58), func():
		page.visible = false
		side.visible = true))
	ver = _text("Versão " + str(Engine.get_meta("sw_version", "de teste")), 17)
	add_child(ver)
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 60
	ver.offset_top = -40
	_updates()


func _hot() -> StyleBoxFlat:
	var s := C.style(Color(0.93, 0.43, 0.08, 0.95), 4)
	s.border_color = Color(1.0, 0.86, 0.4)
	s.border_width_left = 6
	s.content_margin_left = 22
	return s


func _text(t_: String, px: int, c := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t_
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.1))
	return l


var note_l: Label

func refresh() -> void:
	var p = main.progress
	var fresh: bool = p.chapter == 0 and p.step == 0 and p.xp == 0 and p.level == 1
	side.get_child(0).text = "COMEÇAR" if fresh else "CONTINUAR"
	page.visible = false
	side.visible = true
	if main.diario.last != "" and note_l == null:
		note_l = _text(main.diario.last + "\nSe puder, mande um print disto.", 15)
		note_l.modulate = Color(1.0, 0.85, 0.5)
		note_l.position = Vector2(300, 12)
		add_child(note_l)


func _play() -> void:
	main._begin(false)


func _open(title: String) -> void:
	for c in body.get_children():
		c.queue_free()
	body.add_child(_text(title, 32, Color(1.0, 0.82, 0.3)))
	page.visible = true
	side.visible = false


func _settings() -> void:
	_open("AJUSTES")
	var a = main.ajustes
	for r in [["Música", "musica", 0.0, 1.0], ["Efeitos", "efeitos", 0.0, 1.0], ["Vozes", "voz", 0.0, 1.0], ["Sensibilidade da câmera", "camera", 0.4, 2.0], ["Tamanho dos botões", "botoes", 0.8, 1.3]]:
		var row := HBoxContainer.new()
		var l := _text(r[0], 21)
		l.custom_minimum_size.x = 290
		row.add_child(l)
		var s := HSlider.new()
		s.min_value = r[2]
		s.max_value = r[3]
		s.step = 0.05
		s.value = a.v[r[1]]
		s.custom_minimum_size = Vector2(300, 46)
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		s.value_changed.connect(func(x):
			a.v[r[1]] = x
			a.save()
			main._layout())
		if r[1] in ["efeitos", "voz"]:
			s.drag_ended.connect(func(_x): main.fx.sound("hit") if r[1] == "efeitos" else main.fx.voice("voz_golpe3", main.player.tone))
		row.add_child(s)
		body.add_child(row)
	_choice("Gráficos", ["Baixo", "Médio", "Alto", "Anime", "Personalizado"], 4 if main.pessoal() else main.escolhido, func(i):
		if i < 4:
			main.set_gfx(i)
		else:
			_pessoal.call_deferred())
	_choice("Gráfico adaptável", ["Desligado", "Ligado"], int(a.v["adapta"]), func(i):
		_opt("adapta", i)
		main.set_gfx(main.escolhido))
	_choice("Legenda nas cenas", ["Não", "Sim"], int(maxf(a.v["legenda_cena"], 0.0)), func(i): _opt("legenda_cena", i))
	_choice("Nome nos botões", ["Não", "Sim"], int(a.v["legendas"]), func(i): _opt("legendas", i))
	if a.can_buzz():
		_choice("Vibração", ["Não", "Sim"], int(a.v["vibrar"]), func(i): _opt("vibrar", i))
	_choice("Laboratório", ["Desligado", "Ligado"], int(a.v["lab"]), func(i): _opt("lab", i))
	_choice("Mostrar FPS", ["Não", "Sim"], int(a.v["fps"]), func(i): _opt("fps", i))
	var gr := HBoxContainer.new()
	gr.add_theme_constant_override("separation", 12)
	var gl := _text("Gravar enquanto jogo", 21)
	gl.custom_minimum_size.x = 290
	gr.add_child(gl)
	for q in [2, 5, 10]:
		gr.add_child(C.btn("%d minutos" % q, Vector2(170, 58), func():
			main._begin(false)
			main.lab.grava(q)))
	body.add_child(gr)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var curto := HBoxContainer.new()
	curto.add_child(C.btn("Raio-X curto (1 minuto)", Vector2(330, 58), func():
		main._begin(false)
		main.lab.raio_curto()))
	body.add_child(curto)
	row.add_child(C.btn("Raio-X (6 minutos)", Vector2(250, 58), func():
		main._begin(false)
		main.lab.raio_x()))
	row.add_child(C.btn("Teste de desempenho", Vector2(270, 58), func(): main._begin(true)))
	var b := C.btn("Recomeçar história", Vector2(270, 58), func(): pass)
	b.pressed.connect(func():
		if b.text.begins_with("Toque"):
			main.progress.reset()
			main.goal_key = ""
			b.text = "História recomeçada"
		elif b.text.begins_with("Reco"):
			b.text = "Toque de novo: apaga tudo")
	row.add_child(b)
	body.add_child(row)


# GRÁFICO PERSONALIZADO: cada linha é uma parte; o peso vem do que o Raio-X mediu num celular simples
const LINHAS := [
	["Resolução", "g_res", ["50%", "62%", "75%", "88%", "100%"], "muito pesada"],
	["Horizonte", "g_hor", ["Perto", "Médio", "Longe", "Máximo"], "média"],
	["Sombra", "g_som", ["Sem", "Perto", "Tudo"], "pesada"],
	["Árvores", "g_arv", ["Leves", "Médias", "Cheias", "Todas"], "pesada"],
	["Capim", "g_cap", ["Sem", "Ralo", "Médio", "Cheio", "Denso"], "média"],
	["Nuvens", "g_nuv", ["Leves", "Médias", "Cheias", "Máximo"], "pesada"],
	["Bordas lisas", "g_bor", ["Não", "Sim"], "pesada"],
	["Detalhe das pinturas", "g_det", ["Simples", "Cheio"], "média"],
	["Água", "g_mar", ["Simples", "Cheia"], "leve"],
	["Limite de FPS", "g_fps", ["30", "60", "Da tela"], ""]]
func _pessoal() -> void:
	var a = main.ajustes
	if not main.pessoal():
		# começa igual ao modo que estava ligado, e dali se mexe
		for k in main.PRONTOS:
			a.v[k] = float(main.PRONTOS[k][main.escolhido])
		a.v["pessoal"] = 1.0
		a.save()
		main.aplica_pessoal()
	_open("GRÁFICO PERSONALIZADO")
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	topo.add_child(C.btn("Voltar", Vector2(130, 50), func(): _settings.call_deferred()))
	topo.add_child(_text("Copiar de:", 20))
	for i in 4:
		topo.add_child(C.btn(["Baixo", "Médio", "Alto", "Anime"][i], Vector2(104, 50), func():
			for k in main.PRONTOS:
				a.v[k] = float(main.PRONTOS[k][i])
			a.save()
			main.aplica_pessoal()
			_pessoal.call_deferred()))
	var vivo := _text("", 24, Color(0.55, 1.0, 0.6))
	topo.add_child(vivo)
	var rel := Timer.new()
	rel.wait_time = 0.5
	rel.autostart = true
	rel.timeout.connect(func(): vivo.text = "%d FPS" % Engine.get_frames_per_second())
	topo.add_child(rel)
	body.add_child(topo)
	for r in LINHAS:
		_choice(r[0] + ("" if r[3] == "" else "  (%s)" % r[3]), r[2], int(a.v[r[1]]), func(i):
			a.v[r[1]] = float(i)
			a.save()
			if r[1] == "g_fps":
				main._trava()
			else:
				main.aplica_pessoal())


func _opt(k: String, i: int) -> void:
	main.ajustes.v[k] = float(i)
	main.ajustes.save()
	main._layout()


func _choice(title: String, names: Array, now: int, f: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := _text(title, 21)
	l.custom_minimum_size.x = 282
	row.add_child(l)
	var bs: Array = []
	for i in names.size():
		var b := C.btn(names[i], Vector2(128 if names.size() < 5 else 112, 50), func(): pass)
		b.pressed.connect(func():
			f.call(i)
			for k in bs.size():
				bs[k].add_theme_stylebox_override("normal", C.style(Color(0.85, 0.42, 0.12) if k == i else Color(0.16, 0.2, 0.36))))
		b.add_theme_stylebox_override("normal", C.style(Color(0.85, 0.42, 0.12) if i == now else Color(0.16, 0.2, 0.36)))
		bs.append(b)
		row.add_child(b)
	body.add_child(row)


func _controls() -> void:
	_open("CONTROLES")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	body.add_child(g)
	for r in [["atk", "Atacar: toque em sequência. De longe, com mira travada, investe"], ["dodge", "Esquiva: aponte o lado. No meio dela nada acerta"], ["blk", "Bloquear golpes amarelos. Voando sem inimigo, desce"], ["pulo", "Pular. Voando, sobe"], ["ki", "Segure para carregar. Cheio, continue: entra em Ímpeto"], ["blast", "Rajada: esfera de ki"], ["beam", "Onda: responda ao brilho roxo para o choque"], ["tp", "Teleporte: aparece atrás do inimigo"], ["fly", "Voar e pousar. Direcional todo à frente liga o turbo"], ["caca", "Caça: aparece voando. Ganha um segundo analógico: esquerdo acelera e gira, direito aponta. Parafuso, looping, de cabeça para baixo"], ["lock", "Travar ou soltar a mira"], ["heal", "Bolinho: recupera a vida. Enche nas fontes de ki"], ["use", "Falar, descansar, abrir"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var i := TextureRect.new()
		i.texture = load("res://icons/%s.svg" % r[0])
		i.custom_minimum_size = Vector2(50, 50)
		i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.add_child(i)
		var l := _text(r[1], 17)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(275, 0)
		h.add_child(l)
		g.add_child(h)


# rever a história: cada cena toca do começo e volta para cá
const SCENES := [
	["O formulário", 0, "intro"], ["Senha 42", 0, "pre"], ["As moedas do Beto", 0, "x:beto"], ["O telão", 0, "depois"], ["Cebolinha", 0, "end"],
	["O terceiro prato", 1, "x:jantar1"], ["Que panela?", 1, "intro"], ["Gosto de corrida", 1, "x:sopa"], ["A câmara de gravidade", 1, "GRAV"], ["Lugar guardado", 1, "x:ingresso"], ["A mais rápida", 1, "pre"], ["A de visor", 1, "depois"], ["Trinta anos empurrando", 1, "end"],
	["O menino da foto", 2, "x:jantar2"], ["O plano de 37 passos", 2, "intro"], ["A nave", 2, "x:nave"], ["Zzz... vó", 2, "pre"], ["A história da vó", 2, "depois"], ["A etiqueta", 2, "end"],
	["Passo trinta e seis", 3, "x:traicao"], ["Amanhã eu te conto", 3, "x:jantar3"], ["Ventou forte", 3, "intro"], ["A maçaneta", 3, "x:mao"], ["Segura isso aqui", 3, "pre"], ["O prato coberto (forma 1)", 3, "end"],
	["Repetiram", 4, "intro"], ["O café do Barão", 4, "x:cafe"], ["A Nox", 4, "camp"], ["O troco", 4, "x:troco"], ["Comprei fiado", 4, "pre"], ["Ódio (forma 2)", 4, "ODIO"], ["O FINAL", 4, "end"], ["Um ano depois", 4, "EPILOGO"],
]

var at_scene := -1       # última cena vista
var run_all := false

func _watch(i: int) -> void:
	at_scene = i
	main.watch(SCENES[i][1], SCENES[i][2])


# acabou uma cena: segue para a próxima, ou volta à lista
func scene_done() -> void:
	if run_all and at_scene + 1 < SCENES.size():
		_watch(at_scene + 1)
		return
	run_all = false
	_scenes()


func _scenes() -> void:
	_open("CENAS")
	var all := C.btn("ASSISTIR TUDO EM ORDEM" if at_scene < 0 or at_scene + 1 >= SCENES.size() else "CONTINUAR DA CENA %d" % (at_scene + 2), Vector2(610, 60), func():
		run_all = true
		_watch(0 if at_scene + 1 >= SCENES.size() else at_scene + 1))
	all.add_theme_stylebox_override("normal", _hot())
	body.add_child(all)
	body.add_child(C.btn("ABERTURA", Vector2(300, 56), func(): main.play_intro()))
	var warn := _text("Contém a história inteira, inclusive o final.", 17, Color(1.0, 0.75, 0.6))
	body.add_child(warn)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	body.add_child(g)
	for i in SCENES.size():
		var r: Array = SCENES[i]
		if i == 0 or SCENES[i - 1][1] != r[1]:
			while g.get_child_count() % 2 == 1:
				g.add_child(Control.new())
			var tl := _text("CAPÍTULO %d" % (r[1] + 1), 18, Color(1.0, 0.82, 0.3))
			g.add_child(tl)
			g.add_child(Control.new())
		var b := C.btn("%s%d. %s" % ["✓ " if i <= at_scene else "", i + 1, r[0]], Vector2(300, 56), func(): _watch(i))
		b.add_theme_font_size_override("font_size", 18)
		g.add_child(b)


func _credits() -> void:
	_open("CRÉDITOS")
	var l := _text("Criação e direção: João Almeida\n\nHistória, letra da abertura, personagens, efeitos, ícones e mundos: originais do Super World\nMúsicas e canto: feitos com ElevenLabs\n\n\"Monkeys Spinning Monkeys\" Kevin MacLeod (incompetech.com)\nLicensed under Creative Commons: By Attribution 4.0\nhttps://creativecommons.org/licenses/by/4.0/ (trecho editado)\n\n\"Wet Cough\" unfa (freesound.org), CC BY 3.0 (trecho)\nOutros sons: Freesound, rubberduck, Warfork (CC0)\n\nModelos de amostra que serviram de base aos personagens: VRoid Studio, pixiv (CC0)\nCorpo base e parte das animações: Quaternius (CC0)\nMotor: Godot Engine (licença MIT)\n\nFeito inteiro pelo celular.", 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(l)


# ---------- atualização ----------
func _updates() -> void:
	if not Engine.has_meta("sw_build") or OS.has_feature("web"):
		return
	const INFO := "user://atualizacao.json"
	if FileAccess.file_exists(INFO):
		var u = JSON.parse_string(FileAccess.get_file_as_string(INFO))
		if u is Dictionary and u.has("build"):
			u["ok"] = true  # o menu abriu: esta versão está boa
			var f := FileAccess.open(INFO, FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify(u))
	http = HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(_r, code, _h, b):
		var v = JSON.parse_string(b.get_string_from_utf8()) if code == 200 else null
		if v is Dictionary and int(v.get("build", 0)) > int(Engine.get_meta("sw_build")):
			ver.text = "Versão %s disponível: feche o jogo e abra de novo" % str(v.get("name", ""))
			ver.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3)))
	var tm := Timer.new()
	tm.wait_time = 60.0
	tm.autostart = true
	tm.timeout.connect(func():
		if visible:
			http.request(str(Engine.get_meta("sw_base")) + "versao.json?t=%d" % int(Time.get_unix_time_from_system())))
	add_child(tm)
