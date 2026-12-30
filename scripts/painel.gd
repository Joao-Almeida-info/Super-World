extends Control
const Tema = preload("res://scripts/tema.gd")
# O menu de dentro do jogo: folha de tinta que desce ao lado do herói. O mundo continua rodando atrás.
const C = preload("res://scripts/creator.gd")
const Look = preload("res://scripts/look.gd")
const TINTA := Tema.PAPEL        # a cor da letra
const AMBAR := Tema.VERM
const ABAS := [["equipar", "m_equipar", "Equipar"], ["status", "m_status", "Status"], ["livro", "m_livro", "Livro"], ["mapa", "m_mapa", "Mapa"], ["online", "m_online", "Jogar junto"], ["ajustes", "m_ajustes", "Ajustes"], ["sair", "m_sair", "Sair"]]
# parte do corpo -> [nome, lista]
const PARTES := [["acess", "Rosto"], ["acess2", "Mais um"], ["extra", "Cabeça"], ["pescoco", "Pescoço"], ["acc", "Costas"], ["cinto", "Cinto"], ["luva", "Braços"]]
var main
var t := 0.0             # tempo desde que abriu
var saindo := false
var aba := "equipar"
var parte := "acess"
var bolas: Array = []    # botões redondos da coluna
var caixa: PanelContainer
var corpo: VBoxContainer
var linha: Control
var nome: Label
var varre := 9.0


static func nomes(k: String) -> Array:
	return {"acess": Look.ACESS, "acess2": Look.ACESS, "extra": Look.EXTRAS, "pescoco": Look.PESCOCOS, "acc": Look.ACCS, "cinto": Look.CINTOS, "luva": Look.LUVAS}[k]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and t > 0.4:
			close_it())
	for i in ABAS.size():
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(76, 76)
		b.size = Vector2(76, 76)
		b.icon = load("res://icons/%s.svg" % ABAS[i][1])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(_aba.bind(ABAS[i][0]))
		add_child(b)
		bolas.append(b)
	caixa = PanelContainer.new()
	var sb := Tema.painel(Color(Tema.TINTA, 0.93), 30.0)
	caixa.add_theme_stylebox_override("panel", sb)
	add_child(caixa)
	caixa.anchor_left = 0.545
	caixa.anchor_right = 0.975
	caixa.anchor_top = 0.07
	caixa.anchor_bottom = 0.93
	corpo = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 9)
	caixa.add_child(corpo)
	linha = Control.new()
	linha.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	linha.mouse_filter = MOUSE_FILTER_IGNORE
	linha.draw.connect(_desenha)
	add_child(linha)


# criança não tem capuz, espada nem mapa: tem bolso
var bolso := false
func open_it() -> void:
	bolso = main.masmorra != null and main.masmorra.has_method("so_bolso")
	if bolso and not main.masmorra.so_bolso():
		return
	if main.talking or main.player_dead or main.clash or is_instance_valid(main.enemy):
		main._msg("Agora não: tem briga!", 1.2)
		return
	main.talking = true
	main._free_touch()
	main.hud.visible = false
	t = 0.0
	saindo = false
	visible = true
	main.fx.sound("bipe", 1.7, -8.0)
	# a mão risca o ar e o menu desce atrás dela
	if main.player.grounded and not main.player.flying and not main.agua.swim:
		main.player.gesture("p/menu")
	for i in bolas.size():
		bolas[i].visible = not bolso or i == 0
	_aba("equipar" if bolso else (aba if aba in ["equipar", "ajustes", "online", "status"] else "equipar"), false)


func close_it() -> void:
	if saindo:
		return
	saindo = true
	t = 0.0
	main.fx.sound("bipe", 1.1, -10.0)


func _fecha() -> void:
	visible = false
	saindo = false
	main.talking = false
	main.hud.visible = true
	main.progress.save()


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	varre += delta
	var tela := get_viewport_rect().size
	var x := tela.x * 0.468
	for i in bolas.size():
		# a coluna desce de uma vez, uma bola depois da outra
		var u := clampf((t - 0.035 * i) / 0.22, 0.0, 1.0)
		if saindo:
			u = 1.0 - clampf(t / 0.16, 0.0, 1.0)
		u = 1.0 - pow(1.0 - u, 3.0)
		var passo := minf(92.0, (tela.y - 60.0) / bolas.size())
		var y0 := tela.y * 0.5 - passo * (bolas.size() - 1) * 0.5
		bolas[i].position = Vector2(x - 38.0, lerpf(y0 - 60.0, y0 + passo * i, u) - 38.0)
		bolas[i].modulate.a = u
	var w := clampf((t - 0.16) / 0.20, 0.0, 1.0) if not saindo else 1.0 - clampf(t / 0.14, 0.0, 1.0)
	w = 1.0 - pow(1.0 - w, 3.0)
	caixa.modulate.a = w
	caixa.pivot_offset = Vector2(0, caixa.size.y * 0.5)
	caixa.scale = Vector2(1.0, lerpf(0.02, 1.0, w))
	linha.queue_redraw()
	if saindo and t > 0.18:
		_fecha()


# o fio que liga a bola escolhida ao painel
func _desenha() -> void:
	if saindo or t < 0.3:
		return
	var i := 0
	for q in ABAS.size():
		if ABAS[q][0] == aba:
			i = q
	var b: Button = bolas[i]
	var a: Vector2 = b.position + Vector2(76, 38)
	var x1 := caixa.position.x
	linha.draw_line(a + Vector2(3, 0), Vector2(x1, a.y), Color(AMBAR, 0.9), 3.0, true)
	linha.draw_colored_polygon(PackedVector2Array([Vector2(x1 - 12, a.y - 10), Vector2(x1 + 1, a.y), Vector2(x1 - 12, a.y + 10)]), AMBAR)


func _estilo(b: Button, ligado: bool, redondo := false) -> void:
	for s in ["normal", "hover", "pressed", "disabled"]:
		var lig: bool = ligado or s == "pressed"
		if redondo:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Tema.VERM if lig else Color(Tema.TINTA, 0.88)
			sb.set_corner_radius_all(38)
			sb.set_content_margin_all(18)
			sb.set_border_width_all(3)
			sb.border_color = Tema.OURO if lig else Color(Tema.PAPEL, 0.55)
			b.add_theme_stylebox_override(s, sb)
		elif lig:
			b.add_theme_stylebox_override(s, Tema.lamina(Tema.VERM, 0.12, Tema.OURO))
		else:
			b.add_theme_stylebox_override(s, Tema.lamina(Color(Tema.FUNDO, 0.95 if s != "disabled" else 0.4), 0.12, Color(Tema.OURO, 0.5 if s != "disabled" else 0.0)))
	for s in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(s, Tema.PAPEL)
	b.add_theme_color_override("font_disabled_color", Color(Tema.APAGA, 0.5))
	for s in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		b.add_theme_color_override(s, Tema.PAPEL)


func _l(txt: String, tam: int, cor := TINTA) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _b(txt: String, tam: Vector2, ligado: bool, f: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = tam
	b.mouse_filter = MOUSE_FILTER_PASS
	b.add_theme_font_size_override("font_size", 19)
	b.clip_text = true
	_estilo(b, ligado)
	b.pressed.connect(f)
	return b


func _aba(k: String, som := true) -> void:
	if saindo:
		return
	if som:
		main.fx.sound("bipe", 2.0, -10.0)
	match k:
		"livro", "mapa":
			_fecha()
			if k == "livro":
				main.livro.open_it(0)
			else:
				main._open_map(true)
			return
		"sair":
			_fecha()
			main._to_menu()
			return
	aba = k
	for i in ABAS.size():
		_estilo(bolas[i], ABAS[i][0] == aba, true)
	_enche()


func _enche() -> void:
	for c in corpo.get_children():
		c.queue_free()
	var topo := HBoxContainer.new()
	corpo.add_child(topo)
	nome = _l({"equipar": "Equipar" if not bolso else "Bolso", "online": "Jogar junto", "status": main.creator.hero_name()}.get(aba, "Ajustes"), 27)
	Tema.letra(nome, 31, Tema.PAPEL, "titulo")
	nome.size_flags_horizontal = SIZE_EXPAND_FILL
	topo.add_child(nome)
	topo.add_child(_b("X", Vector2(52, 46), false, close_it))
	if bolso:
		for q in [["Três bolinhas de gude", "Uma lascada. É a que ganha."], ["Um barbante", "Serve para tudo, quando dá certo."], ["Uma moeda", "A Ione deu. Ainda não gastou."]]:
			var c := PanelContainer.new()
			c.add_theme_stylebox_override("panel", Tema.lamina(Color(Tema.FUNDO, 0.95), 0.0, Color(Tema.OURO, 0.5)))
			var cv := VBoxContainer.new()
			c.add_child(cv)
			cv.add_child(Tema.rotulo(q[0], 24, Tema.PAPEL, "titulo"))
			cv.add_child(Tema.rotulo(q[1], 18, Tema.APAGA))
			corpo.add_child(c)
		return
	var risco := ColorRect.new()
	risco.color = Color(TINTA, 0.25)
	risco.custom_minimum_size.y = 2
	corpo.add_child(risco)
	if aba == "equipar":
		_equipar()
	elif aba == "online":
		_online()
	elif aba == "status":
		_status()
	else:
		_ajustes()


func _equipar() -> void:
	var d: Dictionary = main.player.look
	# o capuz tem botão próprio: põe e tira sem procurar
	var cap: int = Look.ACESS.find("Capuz")
	var com: bool = int(d["acess"]) == cap or int(d.get("acess2", 0)) == cap
	var bc := _b("Tirar o capuz" if com else "Pôr o capuz", Vector2(0, 50), com, func(): _capuz(cap, com))
	corpo.add_child(bc)
	var minhas: Array = main.espadas.ORDEM.filter(func(x): return main.espadas.tem(x))
	if minhas.size() > 0:
		var fe := HFlowContainer.new()
		fe.add_theme_constant_override("h_separation", 6)
		fe.add_theme_constant_override("v_separation", 6)
		corpo.add_child(fe)
		for x in minhas:
			fe.add_child(_b(main.espadas.de(x)["nome"], Vector2(215, 46), main.progress.espada == x, func():
				main.espadas.usa_esta(x)
				main.fx.sound("lam_saca", 1.0, -5.0)
				_enche.call_deferred()))
	var fila := HFlowContainer.new()
	fila.add_theme_constant_override("h_separation", 6)
	fila.add_theme_constant_override("v_separation", 6)
	corpo.add_child(fila)
	for p in PARTES:
		fila.add_child(_b(p[1], Vector2(112, 44), p[0] == parte, func():
			parte = p[0]
			main.fx.sound("bipe", 2.2, -12.0)
			_enche.call_deferred()))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(sc)
	var g := GridContainer.new()
	g.columns = 4
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	sc.add_child(g)
	var L := nomes(parte)
	var arq := "res://texturas/minis/%s.webp" % ("acess" if parte == "acess2" else parte)
	var fotos: Texture2D = load(arq) if ResourceLoader.exists(arq) else null
	# o que está vestido vem primeiro, depois o que é dele, e por último o que ainda está com alguém
	var ordem: Array = []
	for i in range(1, L.size()):
		if L[i] == "Capuz":
			continue
		var dono: String = main.aventura.owner_of("acess:%d" % i) if parte.begins_with("acess") else ""
		ordem.append([(0 if int(d.get(parte, 0)) == i else 1) if dono == "" else 2, i, dono])
	ordem.sort()
	for q in ordem:
		var i: int = q[1]
		var dono: String = q[2]
		var tem: bool = int(d.get(parte, 0)) == i
		var b := _b(L[i] if dono == "" else "Com %s" % dono, Vector2(0, 56), tem, func(): _veste(parte, 0 if tem else i))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.disabled = dono != ""
		if fotos != null and dono == "":
			var at := AtlasTexture.new()
			at.atlas = fotos
			at.region = Rect2(i % 8 * 132, i / 8 * 132, 132, 132)
			b.icon = at
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.text = ""
			b.tooltip_text = L[i]
			for q2 in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
				b.add_theme_color_override(q2, Color.WHITE)
		else:
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(0, 112)
		g.add_child(b)


func _status() -> void:
	var p = main.progress
	var F = main.ficha
	corpo.add_child(_l("Nível %d" % p.level, 22, Tema.OURO.darkened(0.15)))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	bar.add_theme_stylebox_override("background", C.style(Color(0.30, 0.26, 0.26), 3))
	bar.add_theme_stylebox_override("fill", C.style(AMBAR, 3))
	bar.max_value = p.need()
	bar.value = p.xp
	corpo.add_child(bar)
	corpo.add_child(_l("%d de %d de experiência.  %s" % [p.xp, p.need(), ("%d ponto%s para usar" % [p.points, "" if p.points == 1 else "s"]) if p.points > 0 else "Sem pontos agora"], 17))
	var now: Dictionary = F.valores()
	for r in F.ROWS:
		var h := HBoxContainer.new()
		h.size_flags_vertical = SIZE_EXPAND_FILL
		h.add_theme_constant_override("separation", 10)
		corpo.add_child(h)
		var c := ColorRect.new()
		c.color = (r[2] as Color).darkened(0.12)
		c.custom_minimum_size = Vector2(5, 0)
		h.add_child(c)
		var a := _l("%s  %d" % [r[1], p.lv[r[0]]], 21)
		a.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(_l(now[r[0]], 21, Color(TINTA, 0.75)))
		var k: String = r[0]
		var b := _b("+", Vector2(64, 44), p.points > 0, func():
			F._add(k)
			_enche.call_deferred())
		b.disabled = p.points <= 0
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(b)


func _capuz(cap: int, com: bool) -> void:
	var d: Dictionary = main.player.look
	if com:
		_veste("acess" if int(d["acess"]) == cap else "acess2", 0)
	else:
		# entra no lugar vazio; com os dois cheios, sai o segundo
		_veste("acess" if int(d["acess"]) == 0 else "acess2", cap)


func _veste(k: String, i: int) -> void:
	var pl = main.player
	var d: Dictionary = pl.look.duplicate()
	d[k] = i
	var v: float = pl.hp
	var s: float = pl.stamina
	pl.set_look(d)
	main.online.trocou_roupa()
	pl.hp = v
	pl.stamina = s
	main.creator.d = d
	Look.save(d)
	varre = 0.0
	main.fx.sound("pano", 1.1, -2.0)
	main.fx.sound("bipe", 2.4, -12.0)
	main.fx.ring(pl.global_position + Vector3(0, 0.15, 0), Color(1.0, 0.82, 0.45, 0.9), 1.6, 0.5)
	main.ajustes.buzz(18)
	_enche.call_deferred()


# ---------- jogar junto: criar sala, digitar o código, e a lista de aliados
var digita := false
var codigo := ""
func _online() -> void:
	var o = main.online
	o.mudou = func():
		if visible and aba == "online" and not saindo:
			_enche.call_deferred()
	if o.estado == "":
		if digita:
			_teclado()
			return
		corpo.add_child(_texto("Um cria a sala e passa o código. O outro digita. Os dois ficam no mesmo mundo."))
		corpo.add_child(_b("Criar sala", Vector2(0, 64), true, func(): o.cria()))
		corpo.add_child(_b("Entrar com código", Vector2(0, 64), false, func():
			digita = true
			codigo = ""
			_enche.call_deferred()))
		if o.aviso != "":
			corpo.add_child(_texto(o.aviso))
		return
	digita = false
	var c := _l("Sala  %s %s" % [o.codigo.left(3), o.codigo.right(3)], 34)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(c)
	if not o.ligado():
		corpo.add_child(_texto(o.aviso))
	elif o.aliados.is_empty():
		corpo.add_child(_texto("Passe esse número para o seu amigo. Ele abre este menu, toca em Entrar com código e digita."))
	for id in o.aliados:
		var al: Dictionary = o.aliados[id]
		var topo := HBoxContainer.new()
		var cor := ColorRect.new()
		cor.color = o.cor(id)
		cor.custom_minimum_size = Vector2(8, 34)
		topo.add_child(cor)
		topo.add_child(_l("  %s   nível %d%s" % [al["nome"], al["nivel"], "" if al.get("eu_v", 0) + al.get("ele_v", 0) == 0 else "     X1: você %d x %d" % [al.get("eu_v", 0), al.get("ele_v", 0)]], 21))
		corpo.add_child(topo)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 7)
		corpo.add_child(fila)
		var ir := _b("Ir até ele", Vector2(0, 54), false, func():
			_fecha()
			o.vai_ate(id))
		var du := _b("Parar o X1" if o.duelo == id else ("Aceitar X1" if o.pedido == id else ("Esperando..." if o.pedi == id else "Chamar pro X1")), Vector2(0, 54), o.pedido == id, func():
			_fecha()
			if o.duelo == id:
				o.larga()
			else:
				o.chama(id))
		for b in [ir, du]:
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			fila.add_child(b)
	corpo.add_child(_b("Sair da sala", Vector2(0, 50), false, func(): o.sai()))


func _texto(s: String) -> Label:
	var l := _l(s, 18, Color(TINTA, 0.8))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _teclado() -> void:
	var v := _l((codigo + "______").left(6).insert(3, " "), 40)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(v)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	corpo.add_child(g)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Voltar", "0", "Apagar"]:
		var b := _b(k, Vector2(0, 56), false, func():
			match k:
				"Voltar": digita = false
				"Apagar": codigo = codigo.left(-1)
				_: codigo = (codigo + k).left(6)
			if codigo.length() == 6:
				digita = false
				main.online.entra(codigo)
			_enche.call_deferred())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(b)


func _ajustes() -> void:
	var a = main.ajustes
	for r in [["Música", "musica", 0.0, 1.0], ["Efeitos", "efeitos", 0.0, 1.0], ["Vozes", "voz", 0.0, 1.0], ["Câmera", "camera", 0.4, 2.0]]:
		var h := HBoxContainer.new()
		var l := _l(r[0], 20)
		l.custom_minimum_size.x = 120
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = r[2]
		s.max_value = r[3]
		s.step = 0.05
		s.value = a.v[r[1]]
		s.custom_minimum_size = Vector2(0, 46)
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		s.value_changed.connect(func(x):
			a.v[r[1]] = x
			a.save()
			main._layout())
		h.add_child(s)
		corpo.add_child(h)
	corpo.add_child(_l("Gráficos", 22))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 7)
	corpo.add_child(fila)
	for i in 4:
		var b := _b(["Baixo", "Médio", "Alto", "Ultra"][i], Vector2(0, 52), not main.pessoal() and main.escolhido == i, func():
			main.set_gfx(i)
			_enche.call_deferred())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		fila.add_child(b)
	corpo.add_child(_l("Quadros por segundo", 22))
	var fq := HBoxContainer.new()
	fq.add_theme_constant_override("separation", 7)
	corpo.add_child(fq)
	for i in 3:
		var b := _b(["30", "60", "Máximo da tela"][i], Vector2(0, 52), main.quadros() == i, func():
			main.poe_quadros(i)
			_enche.call_deferred())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		fq.add_child(b)
	corpo.add_child(_l("O resto dos ajustes fica no menu inicial.", 16, Color(TINTA, 0.65)))


# o herói fica de pé à esquerda, olhando para a frente
func frame(_delta: float) -> bool:
	if not visible:
		return false
	var pl = main.player
	var f: Vector3 = -pl.global_transform.basis.z
	var lado: Vector3 = f.cross(Vector3.UP)
	var k := smoothstep(0.0, 0.35, t) if not saindo else 1.0
	var perto := 1.0 if aba == "equipar" and parte in ["acess", "acess2", "extra", "pescoco"] else 0.0
	foco = lerpf(foco, perto, 1.0 - exp(-6.0 * _delta))
	var alto: float = pl.model.scale.y
	var mid: Vector3 = pl.global_position + Vector3(0, lerpf(1.0, 1.48, foco) * alto, 0)
	var dist := lerpf(4.4, lerpf(3.4, 1.9, foco), k)
	var tras := PI if aba == "equipar" and parte == "acc" else 0.0
	giro = lerp_angle(giro, tras, 1.0 - exp(-5.0 * _delta))
	var dir := f.rotated(Vector3.UP, giro)
	var ld := lado.rotated(Vector3.UP, giro)
	var at: Vector3 = mid + dir * dist + Vector3(0, 0.12, 0)
	at.y = maxf(at.y, main.world.ground(at.x, at.z) + 0.3)
	var c: Camera3D = main.camera
	c.global_position = at
	c.look_at(mid - ld * dist * 0.30, Vector3.UP)
	c.fov = 42.0
	c.h_offset = 0.0
	c.v_offset = 0.0
	return true

var foco := 0.0
var giro := 0.0
