extends Control
const Tema = preload("res://scripts/tema.gd")
# Livro do herói: procurados, títulos e números da viagem.
const C = preload("res://scripts/creator.gd")
const A = preload("res://scripts/aventura.gd")
const TABS := ["PROCURADOS", "TÍTULOS", "NÚMEROS", "CORRIDAS", "ESPADAS"]
var main
var tab := 0
var page := 0
var tab_b: Array = []
var body: VBoxContainer
var rolo: ScrollContainer = null      # a página de texto que rola
var head: Label
var prev: Button
var next: Button
var folha = null         # o menu (painel.gd), quando o livro mora na segunda folha de luz. Sem ele, é o papel do mural


func _bt(txt: String, tam: Vector2, f: Callable) -> Button:
	return C.btn(txt, tam, f) if folha == null else folha._b(txt.capitalize() if txt.length() > 1 else txt, tam, false, f)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = folha != null
	if folha != null:
		mouse_filter = MOUSE_FILTER_IGNORE
	var shade := ColorRect.new()
	shade.visible = folha == null
	shade.color = Color(0.02, 0.03, 0.08, 0.72)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(shade)
	var panel := PanelContainer.new()
	var sb := Tema.painel(Color(0.93, 0.86, 0.70, 0.98), 30.0)
	panel.add_theme_stylebox_override("panel", sb if folha == null else folha.vidro())
	add_child(panel)
	panel.anchor_left = 0.10 if folha == null else 0.012
	panel.anchor_right = 1.0 - panel.anchor_left
	panel.anchor_top = 0.025
	panel.anchor_bottom = 0.975
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	for i in TABS.size():
		var b := _bt(TABS[i], Vector2(152 if folha == null else 158, 54), func():
			page = _here() if i in [0, 3] else 0
			tab = i
			fill())
		tab_b.append(b)
		top.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_bt("FECHAR", Vector2(150, 54), close_it) if folha == null else _bt("X", Vector2(52, 46), close_it))
	var nav := HBoxContainer.new()
	v.add_child(nav)
	prev = _bt("<", Vector2(84, 48), func():
		page -= 1
		fill())
	nav.add_child(prev)
	head = _l(24, Color(0.40, 0.14, 0.08))
	head.size_flags_horizontal = SIZE_EXPAND_FILL
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav.add_child(head)
	next = _bt(">", Vector2(84, 48), func():
		page += 1
		fill())
	nav.add_child(next)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(body)


func _l(px: int, c: Color) -> Label:
	var l := Label.new()
	if folha != null:
		c = Color(folha.TINTA, 0.72 if px <= 18 else 1.0)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


func _here() -> int:
	return clampi(main.world.planet, 0, 4)


func open_it(t := 0) -> void:
	if is_instance_valid(main.enemy) or main.player_dead or main.clash:
		main._msg("Agora não: tem briga!", 1.2)
		return
	tab = t
	page = _here() if t == 0 else 0
	main.talking = true
	main._free_touch()
	visible = true
	fill()


func close_it() -> void:
	if folha != null:
		folha.fecha_segunda()
		return
	visible = false
	main.talking = false
	main.progress.save()


func _row(big: String, small: String, side: String, act: Callable, col := Color(0.86, 0.77, 0.58)) -> void:
	var p := PanelContainer.new()
	if folha != null:
		# preso apaga; título em uso acende
		col = Color(0.86, 0.88, 0.91, 0.75) if side == "PRESO" else (Color(1.0, 0.90, 0.72, 0.97) if side == "EM USO" or side == "ATRÁS DELE" else Color(1, 1, 1, 0.94))
	var sb := C.style(col, 6)
	sb.set_content_margin_all(7)
	sb.content_margin_left = 16
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_child(p)
	var h := HBoxContainer.new()
	p.add_child(h)
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", 0)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	var a := _l(23, Color(0.20, 0.10, 0.06))
	a.text = big
	t.add_child(a)
	if small != "":
		var b := _l(18, Color(0.36, 0.24, 0.16))
		b.text = small
		b.clip_text = folha == null
		if folha != null:
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.add_child(b)
	if act.is_valid():
		var bs := _bt(side, Vector2(160, 52), act)
		if folha != null:
			bs.size_flags_vertical = SIZE_SHRINK_CENTER
			folha._estilo(bs, true)
		h.add_child(bs)
	elif side != "":
		var s := _l(21, Color(0.55, 0.16, 0.10))
		s.text = side
		s.custom_minimum_size.x = 160
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(s)


func fill() -> void:
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	for i in TABS.size():
		if folha != null:
			folha._estilo(tab_b[i], i == tab)
			continue
		tab_b[i].add_theme_stylebox_override("normal", C.style(Tema.VERM if i == tab else Tema.FUNDO))
	var av = main.aventura
	var pr = main.progress
	var pages := 1
	match tab:
		0:
			pages = 5
			page = clampi(page, 0, 4)
			head.text = "%s     %d de 25 presos" % [main.World.Planets.LIST[page]["name"], pr.wanted.size()]
			for q in 5:
				var i := page * 5 + q
				var w: Array = A.WANTED[i]
				if not av.open_planet(page):
					_row("???", "", "", Callable())
				elif pr.wanted.has(str(i)):
					_row(w[0], w[1], "PRESO", Callable(), Color(0.74, 0.69, 0.58))
				else:
					_row("%s   %s" % [w[0], "★".repeat(q + 1)], "%s  %s." % [w[1], A.STYLE_NAME[w[2]]], "ATRÁS DELE" if pr.hunt == str(i) else "CAÇAR", Callable() if pr.hunt == str(i) else func():
						if folha == null:
							close_it()
						av.hunt(i)
						if folha != null:
							folha.marcou(av.spot(i)))
		1:
			var all: Array = A.TITLES.duplicate()
			for w in A.WANTED:
				if str(w[5]).begins_with("tit:"):
					all.append([str(w[5]).substr(4), "Prenda %s" % (w[0] if av.open_planet(A.WANTED.find(w) / 5) else "alguém que você ainda não viu"), "", 0, 0])
			pages = ceili(all.size() / 6.0)
			page = clampi(page, 0, pages - 1)
			head.text = "%d de %d títulos" % [pr.titles.size(), all.size()]
			for i in range(page * 6, mini(page * 6 + 6, all.size())):
				var t: Array = all[i]
				if pr.titles.has(t[0]):
					var on: bool = pr.title == t[0]
					_row(t[0], t[1], "EM USO" if on else "USAR", Callable() if on else func():
						pr.title = t[0]
						fill(), Color(0.95, 0.80, 0.45))
				else:
					var now: int = 0 if t[2] == "" else mini(av.count(t[2]), t[3])
					_row(t[0], t[1], "" if t[2] == "" else "%d / %d" % [now, t[3]], Callable())
		3:
			pages = 5
			page = clampi(page, 0, 4)
			head.text = "%s     %d de 20 medalhas de ouro" % [main.World.Planets.LIST[page]["name"], main.corrida.gold()]
			for i in 4:
				var b: float = main.corrida.best(i, page)
				var here: bool = page == main.world.planet
				_row(main.corrida.NAMES[page][i], "Ainda não correu" if b <= 0.0 else "Melhor volta: %.1f s   %s" % [b, main.corrida.MEDAL[main.corrida.medal(i, page)]], "MARCAR" if here else "", (func():
					if folha == null:
						close_it()
					main.bigmap.target = main.corrida.start_of(i)
					if folha != null:
						folha.marcou(main.bigmap.target)
					main._msg("Largada marcada no mapa. É o aro verde.", 3.5)) if here else Callable())
		4:
			# uma espada por página. A que ele não achou não conta nem o nome
			var es = main.espadas
			pages = es.ORDEM.size()
			page = clampi(page, 0, pages - 1)
			var id: String = es.ORDEM[page]
			var tem: bool = es.tem(id)
			head.text = String(es.de(id)["nome"]) if tem else "???"
			var sc := ScrollContainer.new()
			sc.size_flags_vertical = SIZE_EXPAND_FILL
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			body.add_child(sc)
			rolo = sc
			var mg := MarginContainer.new()
			mg.size_flags_horizontal = SIZE_EXPAND_FILL
			for lado in ["left", "right"]:
				mg.add_theme_constant_override("margin_" + lado, 46)
			sc.add_child(mg)
			var tx := _l(24, Color(0.24, 0.13, 0.08))
			tx.text = es.HISTORIA[id] if tem else "Você ainda não achou esta espada."
			tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tx.size_flags_horizontal = SIZE_EXPAND_FILL
			mg.add_child(tx)
		2:
			head.text = "%s, %s" % [main.creator.hero_name(), pr.title if pr.title != "" else pr.honor_name()]
			var mi := int(av.main.progress.n.get("tempo", 0.0)) / 60
			var g := [["Tempo de jogo", "%d h %02d min" % [mi / 60, mi % 60]], ["Nível", "%d" % pr.level], ["Brigas vencidas", "%d" % av.count("vitorias")], ["Nocautes levados", "%d" % av.count("nocautes")], ["Quilômetros voados", "%d km" % av.count("km")], ["Choques de onda vencidos", "%d" % av.count("choques")], ["Pratos do Dia", "%d" % av.count("dia_tot")], ["Recorde de rasante", "%d" % av.count("vento")], ["Lugares achados", "%d" % av.count("marcos")], ["Baús abertos", "%d" % av.count("baus")], ["Pedidos cumpridos", "%d" % av.count("pedidos")], ["Achados no espaço", "%d de 16" % av.count("achados")], ["Treinos na câmara", "%d" % av.count("treinos")], ["Arena sem fim", "rodada %d" % av.count("rodada")]]
			var gr := GridContainer.new()
			gr.columns = 2
			gr.size_flags_vertical = SIZE_EXPAND_FILL
			gr.add_theme_constant_override("h_separation", 40)
			gr.add_theme_constant_override("v_separation", 1)
			body.add_child(gr)
			for x in g:
				var a := _l(21, Color(0.30, 0.18, 0.10))
				a.text = x[0]
				a.custom_minimum_size.x = 420 if folha == null else 520
				gr.add_child(a)
				var b := _l(22, Color(0.55, 0.16, 0.10))
				b.text = x[1]
				gr.add_child(b)
	prev.disabled = page <= 0
	next.disabled = page >= pages - 1
	prev.visible = pages > 1
	next.visible = pages > 1
