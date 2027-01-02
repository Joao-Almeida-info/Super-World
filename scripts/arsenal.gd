extends RefCounted
# ARSENAL: espadas, poderes e transformações. Pedido do João: bater o olho e já saber.
# Uma foto por coisa; tocou, está em uso. O que está em uso tem aro laranja e selo. O que falta é vulto, com uma linha dizendo com quem está.
# Embaixo, só do escolhido: nome, o que faz e três medidas em pontinhos. Na ponta direita, ele grande (transformação aparece no seu corpo).
const Tema = preload("res://scripts/tema.gd")
const Dons = preload("res://scripts/dons.gd")
const TINTA := Color(0.17, 0.19, 0.24)
const AMBAR := Color(0.98, 0.58, 0.07)
const PARTES := [["espadas", "Espadas", "espada"], ["poderes", "Poderes", "beam"], ["formas", "Transformações", "forma"]]


static func _lista(pn) -> Array:
	return pn.main.espadas.ORDEM.filter(func(x): return x != "" or pn.main.espadas.tem("")) if pn.ars == "espadas" else Dons.ORDEM_P if pn.ars == "poderes" else Dons.ORDEM_F


static func _tem(pn, id: String) -> bool:
	return pn.main.espadas.tem(id) if pn.ars == "espadas" else pn.main.dons.tem(id)


static func _uso(pn) -> String:
	var pg = pn.main.progress
	return pg.espada if pn.ars == "espadas" else pg.poder if pn.ars == "poderes" else pg.forma


static func _dados(pn, id: String) -> Dictionary:
	if pn.ars == "espadas":
		var e: Dictionary = pn.main.espadas.de(id)
		return {"nome": e["nome"], "diz": e["diz"], "cor": (e["luz"] as Color).darkened(0.22), "foto": "esp_" + (id if id != "" else "vento"),
			"m": [["Força", roundi(remap(e["dano"], 0.85, 1.45, 1, 5))], ["Rapidez", roundi(remap(e["arma"], 0.80, 1.20, 1, 5))], ["Poupa ki", roundi(remap(e["ki"], 14.0, 8.0, 1, 5))]]}
	var d: Dictionary = Dons.de(id)
	var m: Array
	if pn.ars == "poderes":
		m = [["Força", d["forca"]], ["Área", d["area"]], ["Rapidez", d["pressa"]]]
	else:
		m = [["Força", roundi(remap(d["forca"], 1.35, 2.4, 1, 5))], ["Rapidez", roundi(remap(d["veloz"], 1.0, 1.4, 1, 5))], ["Resistência", roundi(remap(d["casca"], 1.0, 0.65, 1, 5))]]
	return {"nome": d["nome"], "diz": d["diz"], "cor": Dons.GRAU[int(d["grau"])], "foto": id, "m": m, "grau": int(d["grau"])}


static func enche(pn) -> void:
	var corpo: VBoxContainer = pn.corpo
	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 7)
	for q in PARTES:
		var b: Button = pn._b(q[1], Vector2(0, 54), pn.ars == q[0], func():
			pn.ars = q[0]
			pn.ars_sel = "?"
			pn.main.fx.sound("bipe", 2.2, -12.0)
			pn._enche.call_deferred())
		b.icon = load("res://icons/%s.svg" % q[2])
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.5 if q[0] == "formas" else 1.0
		abas.add_child(b)
	var sai: Button = pn._b("X", Vector2(52, 54), false, pn.close_it)
	abas.add_child(sai)
	corpo.add_child(abas)
	var ids := _lista(pn)
	var uso := _uso(pn)
	if pn.ars_sel == "?" or not ids.has(pn.ars_sel):
		pn.ars_sel = uso if ids.has(uso) and _tem(pn, uso) else ids[0]
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	corpo.add_child(g)
	var alto := 112.0 if ids.size() > 6 else 172.0
	for id in ids:
		g.add_child(_carta(pn, id, alto, id == uso and _tem(pn, id)))
	var folga := Control.new()
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(folga)
	_embaixo(pn, pn.ars_sel)
	_grande(pn)


static func _chapa(c: Color, aro: Color, larg: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(6)
	s.set_border_width_all(larg)
	s.border_color = aro
	s.anti_aliasing = true
	return s


static func _carta(pn, id: String, alto: float, em_uso: bool) -> Button:
	var d := _dados(pn, id)
	var tem := _tem(pn, id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(178, alto)
	b.clip_contents = true
	var fundo := Color.WHITE.lerp(d["cor"], 0.24) if tem else Color(0.80, 0.83, 0.87)
	var aro := AMBAR if em_uso else (TINTA if pn.ars_sel == id else Color.WHITE)
	for s in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(s, _chapa(fundo if s != "pressed" else fundo.darkened(0.08), aro, 4 if em_uso else 2))
	var f := TextureRect.new()
	var arq := "res://texturas/arsenal/%s.webp" % d["foto"]
	f.texture = load(arq) if ResourceLoader.exists(arq) else null
	if not tem and pn.ars != "espadas":
		# foto apagada vira borrão: o que falta mostra só o desenho
		f.texture = load("res://icons/%s.svg" % ("forma" if pn.ars == "formas" else "beam" if id == "onda" else "pod_" + id))
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if pn.ars == "espadas" or not tem else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	if pn.ars == "espadas":
		f.offset_bottom = -24.0
	elif not tem:
		f.offset_top = 34.0
		f.offset_bottom = -58.0
	f.modulate = Color.WHITE if tem else Color(0.10, 0.11, 0.15, 0.34) if pn.ars == "espadas" else Color(1, 1, 1, 0.85)
	b.add_child(f)
	# a tarja do nome: a cor diz a raridade
	var t := Label.new()
	t.text = d["nome"] if tem else "?"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Tema.letra(t, 18, Color.WHITE)
	var ts := StyleBoxFlat.new()
	ts.bg_color = d["cor"].darkened(0.18) if tem else Color(0.46, 0.50, 0.57)
	ts.corner_radius_bottom_left = 4
	ts.corner_radius_bottom_right = 4
	t.add_theme_stylebox_override("normal", ts)
	t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	t.offset_top = -28.0
	t.offset_left = 4.0
	t.offset_right = -4.0
	t.offset_bottom = -4.0
	b.add_child(t)
	if em_uso:
		var u := Label.new()
		u.text = "Em uso"
		Tema.letra(u, 15, Color.WHITE)
		var us := StyleBoxFlat.new()
		us.bg_color = AMBAR
		us.corner_radius_bottom_right = 6
		us.content_margin_left = 8
		us.content_margin_right = 8
		u.add_theme_stylebox_override("normal", us)
		u.mouse_filter = Control.MOUSE_FILTER_IGNORE
		u.position = Vector2(3, 3)
		b.add_child(u)
	b.pressed.connect(func():
		pn.ars_sel = id
		if tem:
			if pn.ars == "espadas":
				pn.main.espadas.usa_esta(id)
				pn.main.fx.sound("lam_saca", 1.0, -5.0)
			else:
				pn.main.dons.usa(id)
				pn.main.fx.sound("kistart", 1.5, -9.0)
		else:
			pn.main.fx.sound("lam_toque", 0.6, -12.0)
		pn._enche.call_deferred())
	return b


static func _embaixo(pn, id: String) -> void:
	var d := _dados(pn, id)
	var tem := _tem(pn, id)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.custom_minimum_size.y = 128
	pn.corpo.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 1)
	h.add_child(v)
	var n: Label = pn._l(d["nome"] if tem else "Ainda não é seu", 30)
	Tema.letra(n, 32, TINTA, "titulo")
	v.add_child(n)
	if tem and d.has("grau"):
		v.add_child(pn._l(Dons.GRAU_N[d["grau"]], 17, (d["cor"] as Color).darkened(0.12)))
	var t: Label = pn._l(d["diz"] if tem else ("Está em algum lugar do mundo, esperando." if pn.ars == "espadas" else "Um chefe tem. Derrube e pegue a luz que fica."), 18, Color(TINTA, 0.82))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if not tem:
		return
	var m := VBoxContainer.new()
	m.custom_minimum_size.x = 210
	m.alignment = BoxContainer.ALIGNMENT_CENTER
	m.add_theme_constant_override("separation", 5)
	h.add_child(m)
	for q in d["m"]:
		var l: Label = pn._l(q[0], 16, Color(TINTA, 0.8))
		l.add_theme_constant_override("line_spacing", 0)
		m.add_child(l)
		var fi := HBoxContainer.new()
		fi.add_theme_constant_override("separation", 4)
		m.add_child(fi)
		for i in 5:
			var c := ColorRect.new()
			c.custom_minimum_size = Vector2(38, 9)
			c.color = AMBAR if i < clampi(q[1], 1, 5) else Color(0.80, 0.83, 0.88)
			fi.add_child(c)


# a ponta direita: a coisa grande. Transformação é o espelho, com o corpo dele mudado
static func _grande(pn) -> void:
	if pn.ars == "formas":
		pn.esp.texture = pn.holo.espelho.get_texture() if pn.holo.espelho else null
		pn.esp.modulate = Color.WHITE
		pn.main.player.formas.prova(pn.ars_sel if _tem(pn, pn.ars_sel) else "")
		return
	pn.main.player.formas.prova("")
	var d := _dados(pn, pn.ars_sel)
	var arq := "res://texturas/arsenal/g_%s.webp" % d["foto"]
	pn.esp.texture = load(arq) if ResourceLoader.exists(arq) and (pn.ars == "espadas" or _tem(pn, pn.ars_sel)) else null
	pn.esp.modulate = Color.WHITE if _tem(pn, pn.ars_sel) else Color(0.10, 0.11, 0.15, 0.34)
