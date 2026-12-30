extends Control
# Criação de personagem: heróis prontos ou montagem peça por peça.
const Look = preload("res://scripts/look.gd")
signal done
var main
var d := {}
var values := {}
var pages: Array = []
var tab_btns: Array = []
var info: Label
var spin := 0.0
var hero_i := -1
var name_e: LineEdit
# cada linha: chave, título, tipo
# e = escolhe na seta, c = cor, a = ajuste de 0 a 10; com N só no estilo novo, com V só no clássico
const TABS := [
	["HERÓI", [["hero", "Herói pronto", "e"], ["race", "Raça", "e"], ["voice", "Voz", "e"], ["tom", "Tom da voz", "aN"]]],
	["CORPO", [["corpo", "Tipo de corpo", "e"], ["build", "Músculos", "e"], ["b_o", "Ombros", "aN"], ["b_b", "Braços", "aN"], ["b_p", "Peito", "aN"], ["b_c", "Cintura", "aN"], ["b_n", "Pernas", "aN"], ["b_m", "Mãos", "aN"], ["cabeca", "Tamanho da cabeça", "eN"], ["skin", "Pele", "c"]]],
	["ROSTO", [["rosto", "Traço", "eN"], ["face", "Formato", "e"], ["mood", "Jeito", "e"], ["nose", "Nariz", "e"], ["mouth", "Boca", "e"], ["orelha", "Orelha", "eN"], ["r_b", "Bochecha", "aN"], ["r_m", "Maxilar", "aN"], ["r_q", "Queixo", "aN"], ["r_l", "Largura", "aN"], ["n_l", "Nariz largo", "aN"], ["n_c", "Nariz comprido", "aN"], ["n_p", "Nariz para fora", "aN"], ["b_l", "Boca larga", "aN"], ["b_a", "Altura da boca", "aN"]]],
	["OLHOS", [["eyes", "Olhos", "e"], ["pupila", "Pupila", "eN"], ["iris", "Cor", "c"], ["iris2", "Olho esquerdo", "c"], ["brows", "Sobrancelha", "e"], ["sobcor", "Cor da sobrancelha", "cN"], ["o_l", "Largura", "aN"], ["o_a", "Abertura", "aN"], ["o_g", "Inclinação", "aN"], ["o_d", "Distância", "aN"], ["o_y", "Altura", "aN"], ["s_g", "Sobrancelha grossa", "aN"], ["s_a", "Sobrancelha alta", "aN"], ["s_i", "Sobrancelha brava", "aN"]]],
	["MARCAS", [["marks", "Cicatriz e marca", "e"], ["beard", "Barba", "e"], ["batom", "Batom", "cN"], ["sombra", "Sombra do olho", "cN"]]],
	["TATUAGEM", []],
	["CABELO", [["hair", "Penteado", "e"], ["hairc", "Cor", "c"], ["tipc", "Pontas", "c"], ["mechas", "Mechas", "cN"]]],
	["ROUPA", [["conj", "Conjunto pronto", "eN"], ["paleta", "Cores prontas", "eN"], ["cut", "Modelo", "eV"], ["cima", "De cima", "eN"], ["est", "Estampa", "eN"], ["c1", "Cor principal", "c"], ["c2", "Segunda cor", "c"], ["c3", "Detalhes", "c"], ["aba", "Casaco", "eN"], ["baixo", "De baixo", "eN"], ["est2", "Estampa", "eN"], ["b1", "Cor de baixo", "cN"], ["b2", "Segunda cor", "cN"], ["pes", "Nos pés", "eN"], ["s1", "Cor do calçado", "cN"]]],
	["EMBLEMA", []],
	["ENFEITE", [["extra", "Na cabeça", "e"], ["acess", "Chapéu e rosto", "e"], ["acess2", "E mais um", "eN"], ["acc", "Nas costas", "e"], ["pescoco", "Pescoço", "eN"], ["cinto", "Cinto", "eN"], ["faixa", "Pontas da faixa", "eN"], ["luva", "Braços", "eN"], ["luvac", "Cor dos braços", "cN"], ["tail", "Rabo", "e"]]],
	["PODER", [["aura", "Cor da aura", "e"], ["aura2", "Segunda cor", "e"], ["aurat", "Tipo de aura", "e"], ["luta", "Estilo de luta", "e"], ["voo", "Jeito de voar", "e"], ["queda", "Queda livre", "e"], ["parado", "Pose parada", "e"], ["festa", "Comemoração", "e"]]],
	["MEUS", []],
]
const SEM_COR := {"tipc": "Iguais", "mechas": "Sem mechas", "sobcor": "Do cabelo", "iris2": "Igual", "b1": "Igual", "b2": "Igual", "s1": "Igual", "luvac": "Igual"}
var linhas_n: Array = []     # [linha, tipo]
var amostras := {}           # chave -> botões de cor
var conj_i := -1
var pal_i := -1
var mix: PanelContainer      # misturador de cor
var mix_k := ""
var mix_s: Array = []
var mix_v: ColorRect
var guarda: Array = []
var vagas: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	d = Look.load_saved()
	_fixa()
	info = Label.new()
	info.add_theme_font_size_override("font_size", 23)
	info.add_theme_constant_override("outline_size", 9)
	info.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.1))
	info.position = Vector2(36, 24)
	add_child(info)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.14, 0.9)
	sb.border_color = Color(1.0, 0.75, 0.25)
	sb.border_width_left = 3
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	panel.offset_left = -530
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var tabs := GridContainer.new()
	tabs.columns = 6
	tabs.add_theme_constant_override("h_separation", 5)
	tabs.add_theme_constant_override("v_separation", 6)
	box.add_child(tabs)
	for i in TABS.size():
		var b := btn(TABS[i][0], Vector2(79, 50), _tab.bind(i))
		b.add_theme_font_size_override("font_size", 14 if t_grande(TABS[i][0]) else 16)
		tab_btns.append(b)
		tabs.add_child(b)
	for t in TABS:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.size_flags_vertical = SIZE_EXPAND_FILL
		sc.scroll_deadzone = 14
		box.add_child(sc)
		pages.append(sc)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 9)
		page.size_flags_horizontal = SIZE_EXPAND_FILL
		page.mouse_filter = MOUSE_FILTER_PASS
		sc.add_child(page)
		if t[0] == "HERÓI":
			_sex_row(page)
			_name_row(page)
		if t[0] == "CORPO":
			_sex_row(page)
			_slider(page, "alt", "Altura", 140, 210)
			_slider(page, "peso", "Peso", 40, 180)
		if t[0] == "MEUS":
			_guarda_page(page)
		if t[0] == "TATUAGEM":
			_tinta_page(page, "t", Look.TATUS)
		if t[0] == "EMBLEMA":
			_tinta_page(page, "e", Look.EMBS)
		for r in t[1]:
			var tipo: String = r[2]
			var linha: Control
			if tipo[0] == "e":
				linha = _escolhe(r[0], r[1])
			elif tipo[0] == "c":
				linha = _cores(r[0], r[1])
			else:
				linha = _slider(page, r[0], r[1], 0, 10)
			if linha.get_parent() == null:
				page.add_child(linha)
			linhas_n.append([linha, tipo.substr(1)])
			if main and main.devagar and Time.get_ticks_usec() - relogio > 2500:      # na abertura, um punhado de botões por quadro
				await get_tree().process_frame
				relogio = Time.get_ticks_usec()
		if t[0] in ["ROSTO", "OLHOS"]:
			var z := btn("Zerar ajustes", Vector2(486, 54), func():
				for k in Look.AJUSTE:
					if (k[0] in ["o", "s"]) == (t[0] == "OLHOS"):
						d[k] = 5
				_refresh(true))
			page.add_child(z)
			linhas_n.append([z, "N"])
	var end := VBoxContainer.new()
	end.add_theme_constant_override("separation", 6)
	var tres := HBoxContainer.new()
	tres.add_theme_constant_override("separation", 6)
	end.add_child(tres)
	tres.add_child(btn("SORTEAR TUDO", Vector2(158, 50), func():
		_swap(Look.random())
		for k in ["acess", "acess2", "aura", "aura2"]:
			while _owner(k) != "":
				d[k] = randi() % int(Look.TINTA.get(k, Look.SIZES.get(k, 1)))
		hero_i = -1
		_refresh(true)))
	tres.add_child(btn("SÓ ESTA ABA", Vector2(158, 50), _sorteia_aba))
	tres.add_child(btn("DESFAZER", Vector2(158, 50), _desfaz))
	for q in tres.get_children():
		q.add_theme_font_size_override("font_size", 17)
	var ok := btn("PRONTO", Vector2(486, 58), func():
		main.player.mostra_costas(false)
		done.emit())
	ok.add_theme_font_size_override("font_size", 28)
	ok.add_theme_stylebox_override("normal", style(Color(0.93, 0.45, 0.1)))
	end.add_child(ok)
	box.add_child(end)
	_mix_painel()
	_tab(0)
	_refresh(false)
	montada = true


static func t_grande(t: String) -> bool:
	return t.length() > 6


# volta um passo: cada mexida (ou arrastada de barra) é um passo
var antes: Array = []
var agora := {}
var antes_t := 0
func _anota() -> void:
	if not agora.is_empty() and agora.hash() != d.hash():
		var t := Time.get_ticks_msec()
		if t - antes_t > 450:
			antes.append(agora)
			if antes.size() > 60:
				antes.pop_front()
		antes_t = t
	agora = d.duplicate()


func _desfaz() -> void:
	if antes.is_empty():
		return
	d = antes.pop_back()
	agora = d.duplicate()
	hero_i = -1
	conj_i = -1
	pal_i = -1
	_refresh(true)


var aba := 0
func _sorteia_aba() -> void:
	var t: Array = TABS[aba]
	if t[0] == "MEUS":
		return
	if t[0] == "HERÓI":
		_step("hero", 1 + randi() % (Look.HEROES.size() - 1))
		return
	if t[0] in ["TATUAGEM", "EMBLEMA"]:
		var q: String = "t" if t[0] == "TATUAGEM" else "e"
		var p: String = q + str(vez[q])
		d[p] = 1 + randi() % 64 if q == "t" else [1 + randi() % 8, 9 + randi() % 40, 9 + randi() % 48][vez[q] - 1]
		d[p + "c"] = randi() % 41
		d.erase(p + "c_x")
		d[p + "t"] = 3 + randi() % 5 if q == "t" else [7, 5, 3][vez[q] - 1]
		if q == "t":
			d["t%dl" % vez[q]] = randi() % 15
		elif int(d["el"]) == 0:
			d["el"] = 1 + randi() % 5
	for r in t[1]:
		var k: String = r[0]
		if r[2][0] == "a":
			d[k] = clampi(5 + int(randfn(0.0, 2.2)), 0, 10)
		elif k in ["conj", "paleta"]:
			continue
		elif r[2][0] == "c":
			d.erase(k + "_x")
			d[k] = randi() % int(Look.SIZES[k])
		elif k != "cut":
			d[k] = randi() % (int(Look.TINTA[k]) if Look.TINTA.has(k) else _total(k))
			while _owner(k) != "" or k == "hair" and Look.HAIRS[d[k]] in Look.SO_ANTIGO:
				d[k] = randi() % (int(Look.TINTA[k]) if Look.TINTA.has(k) else _total(k))
	if d["sex"] == 1:
		d["beard"] = 0
		if d["cima"] == 0:
			d["cima"] = 17
	hero_i = -1
	_refresh(true)


# ---------------------------------------------------------------- TATUAGEM E EMBLEMA: desenho por desenho, em camadas
var vez := {"t": 1, "e": 1}       # qual das vagas está sendo mexida
var tin := {}                      # peças da tela de cada aba
func _tinta_page(page: VBoxContainer, q: String, n: int) -> void:
	var w := {"vagas": [], "cores": []}
	tin[q] = w
	var l := Label.new()
	l.text = "Até 5 no corpo: desenho, lugar, cor, tamanho e giro." if q == "t" else "Monte em camadas: a 1 é o fundo, a 3 fica por cima."
	l.add_theme_font_size_override("font_size", 18)
	page.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	page.add_child(row)
	for i in n:
		var b := btn(str(i + 1) if q == "t" else "CAMADA %d" % (i + 1), Vector2((486 - 6 * (n - 1)) / float(n), 54), func():
			vez[q] = i + 1
			_mira_tinta(q)
			_refresh(false))
		w["vagas"].append(b)
		row.add_child(b)
	if q == "e":
		page.add_child(_seta_tinta(w, "Onde", func(by):
			d["el"] = posmod(int(d["el"]) + by, Look.EMBLUG.size())))
	else:
		page.add_child(_seta_tinta(w, "Onde", func(by):
			var k: String = "t%dl" % vez["t"]
			d[k] = posmod(int(d[k]) + by, Look.LUGARES.size())))
	var nn := Label.new()
	nn.add_theme_font_size_override("font_size", 20)
	nn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	page.add_child(nn)
	w["nome"] = nn
	# a prancha inteira é uma imagem só: o toque diz qual desenho foi
	var pr := TextureRect.new()
	pr.texture = load("res://texturas/tinta.png")
	pr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pr.custom_minimum_size = Vector2(480, 480)
	pr.mouse_filter = MOUSE_FILTER_PASS
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = """shader_type canvas_item;
uniform float qual = -1.0;
void fragment() {
	vec2 g = UV * 8.0; vec2 c = floor(g); vec2 f = fract(g);
	float m = smoothstep(0.42, 0.56, texture(TEXTURE, UV).r);
	bool on = abs(c.y * 8.0 + c.x - qual) < 0.5;
	float bd = step(0.47, max(abs(f.x - 0.5), abs(f.y - 0.5)));
	vec3 fundo = on ? vec3(0.85, 0.42, 0.12) : vec3(0.10, 0.13, 0.25);
	COLOR = vec4(mix(mix(fundo, vec3(0.97), m), vec3(0.05, 0.07, 0.14), bd), 1.0);
}"""
	pr.material = sm
	w["mat"] = sm
	var toque := [Vector2.ZERO]
	pr.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				toque[0] = e.global_position
			elif toque[0].distance_to(e.global_position) < 14.0:
				var c := Vector2i(e.position / (pr.size / 8.0))
				var id := clampi(c.y, 0, 7) * 8 + clampi(c.x, 0, 7) + 1
				var k: String = q + str(vez[q])
				d[k] = 0 if int(d[k]) == id else id
				if q == "e" and int(d["el"]) == 0:
					d["el"] = 2
				_mira_tinta(q)
				hero_i = -1
				_refresh(true))
	page.add_child(pr)
	page.add_child(btn("TIRAR ESTE", Vector2(486, 50), func():
		d[q + str(vez[q])] = 0
		_refresh(true)))
	for z in [["Tamanho", "t", 10], ["Giro", "g", 24]]:
		var ba := _barra(z[0], 0, z[2], func(v):
			_mira_tinta(q)
			d[q + str(vez[q]) + z[1]] = int(v)
			_refresh(true))
		w[z[1]] = ba
		page.add_child(ba[0])
	var top := HBoxContainer.new()
	var lc := Label.new()
	lc.text = "Cor"
	lc.custom_minimum_size.x = 350
	lc.add_theme_font_size_override("font_size", 20)
	top.add_child(lc)
	top.add_child(btn("Misturar", Vector2(130, 44), func(): _mix_abre(q + str(vez[q]) + "c")))
	page.add_child(top)
	var g := HFlowContainer.new()
	g.mouse_filter = MOUSE_FILTER_PASS
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	page.add_child(g)
	for i in Look.CLOTH.size() + 1:
		var b := btn("–" if i == 0 else "", Vector2(44, 44), func():
			var k: String = q + str(vez[q]) + "c"
			d.erase(k + "_x")
			d[k] = i
			_refresh(true))
		w["cores"].append(b)
		g.add_child(b)


func _seta_tinta(w: Dictionary, t: String, muda: Callable) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_PASS
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = 90
	l.add_theme_font_size_override("font_size", 20)
	row.add_child(l)
	var v := Label.new()
	v.custom_minimum_size.x = 256
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", 19)
	v.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	var q: String = "t" if w == tin.get("t") else "e"
	for by in [-1, 1]:
		if by == 1:
			row.add_child(v)
		row.add_child(btn("<" if by < 0 else ">", Vector2(62, 58), func():
			muda.call(by)
			_mira_tinta(q)
			hero_i = -1
			_refresh(true)))
	w["onde"] = v
	return row


# a câmera vai até o lugar do desenho
const MIRA := [[1.34, 1.7, -0.15], [1.34, 1.7, 0.15], [1.32, 1.8, 0.0], [1.12, 1.8, 0.0], [1.28, 2.0, 3.14], [1.10, 1.8, 3.14], [1.32, 1.6, -1.2], [1.32, 1.6, 1.2], [1.22, 1.6, -1.3], [1.22, 1.6, 1.3], [1.0, 1.6, -1.2], [1.0, 1.6, 1.2], [1.5, 1.4, 3.14], [0.36, 1.9, -0.25], [0.36, 1.9, 0.25]]
func _mira_tinta(q: String) -> void:
	var f: Array = MIRA[int(d["t%dl" % vez["t"]])] if q == "t" else MIRA[[2, 0, 2, 4, 6, 2][int(d["el"])]]
	if f != focus:
		focus = f
		spin = f[2]


func _tinta_refaz() -> void:
	var de_costas: bool = visible and TABS[aba][0] in ["TATUAGEM", "EMBLEMA"] and absf(focus[2]) > 2.5
	main.player.mostra_costas.call_deferred(de_costas)
	for q in tin:
		var w: Dictionary = tin[q]
		var k: String = q + str(vez[q])
		for i in w["vagas"].size():
			var cheia: bool = int(d[q + str(i + 1)]) > 0
			w["vagas"][i].add_theme_stylebox_override("normal", style(Color(0.85, 0.42, 0.12) if i + 1 == vez[q] else (Color(0.26, 0.34, 0.62) if cheia else Color(0.16, 0.2, 0.36))))
		w["onde"].text = Look.LUGARES[int(d[k + "l"])] if q == "t" else Look.EMBLUG[int(d["el"])]
		w["nome"].text = "Desenho: " + (Look.DESENHOS[int(d[k]) - 1] if int(d[k]) > 0 else "nenhum")
		w["mat"].set_shader_parameter("qual", float(int(d[k]) - 1))
		(w["t"][1] as HSlider).set_value_no_signal(int(d[k + "t"]))
		w["t"][2].text = "%+d" % (int(d[k + "t"]) - 5) if int(d[k + "t"]) != 5 else "0"
		(w["g"][1] as HSlider).set_value_no_signal(int(d[k + "g"]))
		w["g"][2].text = "%d°" % ((int(d[k + "g"]) - 12) * 15)
		for i in w["cores"].size():
			var sel: bool = not d.has(k + "c_x") and int(d[k + "c"]) == i
			var am: Button = w["cores"][i]
			if am.get_meta("sel", 2) != int(sel):
				am.set_meta("sel", int(sel))
				var st := style(Color(0.16, 0.2, 0.36) if i == 0 else Look.CLOTH[i - 1], 22)
				st.set_border_width_all(4 if sel else 1)
				st.border_color = Color(1.0, 0.85, 0.4) if sel else Color(1, 1, 1, 0.25)
				for e in ["normal", "hover"]:
					am.add_theme_stylebox_override(e, st)


var montada := false
var relogio := 0


# visual que veio só com a roupa antiga ganha a nova de vez, para poder mexer peça por peça
func _fixa() -> void:
	if d.has("auto"):
		Look.traje(d)


func _escolhe(k: String, t: String) -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_PASS
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = 158
	l.add_theme_font_size_override("font_size", 20 if t.length() < 15 else 18)
	row.add_child(l)
	row.add_child(btn("<", Vector2(62, 58), _step.bind(k, -1)))
	var v := Label.new()
	v.custom_minimum_size.x = 188
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.clip_text = true
	v.add_theme_font_size_override("font_size", 19)
	v.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	row.add_child(v)
	values[k] = v
	row.add_child(btn(">", Vector2(62, 58), _step.bind(k, 1)))
	return row


# cor: toca na amostra; "Misturar" abre a cor livre
func _cores(k: String, t: String) -> Control:
	var col := VBoxContainer.new()
	col.mouse_filter = MOUSE_FILTER_PASS
	col.add_theme_constant_override("separation", 4)
	var top := HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_PASS
	col.add_child(top)
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = 190
	l.add_theme_font_size_override("font_size", 20)
	top.add_child(l)
	var v := Label.new()
	v.custom_minimum_size.x = 160
	v.add_theme_font_size_override("font_size", 19)
	v.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	top.add_child(v)
	values[k] = v
	var mb := btn("Misturar", Vector2(124, 44), _mix_abre.bind(k))
	mb.add_theme_font_size_override("font_size", 17)
	top.add_child(mb)
	var g := HFlowContainer.new()
	g.mouse_filter = MOUSE_FILTER_PASS
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	col.add_child(g)
	amostras[k] = []
	var vazio: bool = SEM_COR.has(k)
	var lista: Array = Look.lista(k)
	if Look.CORES[k] == 7:       # batom e sombra: o primeiro da lista já é "nenhum"
		vazio = true
		lista = lista.slice(1)
	for i in lista.size() + (1 if vazio else 0):
		var b := btn("", Vector2(44, 44), _pinta.bind(k, i))
		var c: Color = Color(0.16, 0.2, 0.36) if vazio and i == 0 else lista[i - (1 if vazio else 0)]
		if vazio and i == 0:
			b.text = "–"
		amostras[k].append([b, c])
		g.add_child(b)
	return col


func _pinta(k: String, i: int) -> void:
	_aim(k)
	d.erase(k + "_x")
	d[k] = i
	hero_i = -1
	pal_i = -1
	_refresh(true)


func _mix_painel() -> void:
	mix = PanelContainer.new()
	var sb := style(Color(0.05, 0.07, 0.14, 0.97), 14)
	sb.set_content_margin_all(16)
	sb.border_color = Color(1.0, 0.75, 0.25)
	sb.set_border_width_all(2)
	mix.add_theme_stylebox_override("panel", sb)
	add_child(mix)
	mix.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	mix.offset_left = 30
	mix.offset_right = 470
	mix.offset_top = -330
	mix.offset_bottom = -24
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 8)
	mix.add_child(b)
	mix_v = ColorRect.new()
	mix_v.custom_minimum_size = Vector2(0, 40)
	b.add_child(mix_v)
	for i in 3:
		var r := _barra(["Tom", "Força", "Luz"][i], 0, 100, func(_v): _mix_muda())
		b.add_child(r[0])
		mix_s.append(r[1])
	b.add_child(btn("FECHAR", Vector2(0, 54), func(): mix.visible = false))
	mix.visible = false


func _mix_abre(k: String) -> void:
	_aim(k)
	mix_k = k
	var c := Look.cor(d, k, Color(0.6, 0.3, 0.3))
	for i in 3:
		(mix_s[i] as HSlider).set_value_no_signal([c.h, c.s, c.v][i] * 100.0)
	mix_v.color = c
	mix.visible = true


func _mix_muda() -> void:
	var c := Color.from_hsv(minf(mix_s[0].value / 100.0, 0.999), mix_s[1].value / 100.0, 0.04 + 0.96 * mix_s[2].value / 100.0)
	mix_v.color = c
	d[mix_k + "_x"] = c.to_html(false)
	hero_i = -1
	_refresh(true)


# guarda-roupa: 8 vagas para guardar o visual inteiro
func _guarda_page(page: VBoxContainer) -> void:
	guarda = Look.guardados()
	var l := Label.new()
	l.text = "Guarde o visual inteiro e troque quando quiser."
	l.add_theme_font_size_override("font_size", 19)
	page.add_child(l)
	for i in 8:
		var row := HBoxContainer.new()
		row.mouse_filter = MOUSE_FILTER_PASS
		row.add_theme_constant_override("separation", 8)
		var a := btn("", Vector2(320, 60), func():
			if guarda[i].is_empty():
				return
			_swap(guarda[i].duplicate())
			_fixa()
			hero_i = -1
			_refresh(true))
		row.add_child(a)
		row.add_child(btn("GUARDAR", Vector2(158, 60), func():
			guarda[i] = d.duplicate()
			Look.guarda(guarda)
			_vagas()))
		vagas.append(a)
		page.add_child(row)
	_vagas()


func _vagas() -> void:
	for i in vagas.size():
		var g: Dictionary = guarda[i]
		vagas[i].text = "%d. Vazio" % (i + 1) if g.is_empty() else "%d. %s, %s" % [i + 1, Look.HAIRS[int(g["hair"])], Look.CIMAS[int(g["cima"])] if int(g["base"]) == 1 else Look.CUTS[int(g["cut"])]]
		vagas[i].modulate.a = 0.55 if g.is_empty() else 1.0


# masculino ou feminino: a primeira escolha
var sex_b: Array = []

func _sex_row(page: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	for i in 2:
		var b := btn(["MASCULINO", "FEMININO"][i], Vector2(243, 70), _sex.bind(i))
		b.add_theme_font_size_override("font_size", 24)
		row.add_child(b)
		sex_b.append([b, i])


func _sex(i: int) -> void:
	_aim("sex")
	if d["sex"] != i:
		d["sex"] = i
		d["voice"] = 2 if i == 1 else 1
		if i == 1:
			d["beard"] = 0
		hero_i = -1
		_refresh(true)
		main.player.pose_preview("sex")


# barra de arrastar com o valor em cima
var bars := {}
var knob: GradientTexture2D

func _slider(page: VBoxContainer, k: String, t: String, from: int, to: int) -> Control:
	var r := _barra(t, from, to, func(v):
		_aim(k)
		d[k] = int(v)
		hero_i = -1
		_refresh(true))
	page.add_child(r[0])
	bars[k] = [r[1], r[2]]
	return r[0]


func _barra(t: String, from: int, to: int, muda: Callable) -> Array:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_PASS
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = 76 if t.length() < 8 else 172
	l.add_theme_font_size_override("font_size", 20 if t.length() < 15 else 17)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = 1
	s.custom_minimum_size = Vector2(290 if t.length() < 8 else 236, 58)
	s.focus_mode = FOCUS_NONE
	s.scrollable = false
	if knob == null:
		knob = GradientTexture2D.new()
		knob.width = 44
		knob.height = 44
		knob.fill = GradientTexture2D.FILL_RADIAL
		knob.fill_from = Vector2(0.5, 0.5)
		knob.fill_to = Vector2(0.5, 0.0)
		knob.gradient = Gradient.new()
		knob.gradient.offsets = PackedFloat32Array([0.0, 0.86, 0.96])
		knob.gradient.colors = PackedColorArray([Color(1.0, 0.75, 0.3), Color(0.95, 0.55, 0.15), Color(0.95, 0.55, 0.15, 0.0)])
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(n, knob)
	s.add_theme_stylebox_override("slider", style(Color(0.16, 0.2, 0.36), 6))
	s.add_theme_stylebox_override("grabber_area", style(Color(0.93, 0.45, 0.1), 6))
	s.add_theme_stylebox_override("grabber_area_highlight", style(Color(0.93, 0.45, 0.1), 6))
	s.value_changed.connect(muda)
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size.x = 92 if t.length() < 8 else 40
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_theme_font_size_override("font_size", 21)
	v.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	row.add_child(v)
	return [row, s, v]


# nome escolhido pelo jogador
func _name_row(page: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	page.add_child(row)
	var l := Label.new()
	l.text = "Nome"
	l.custom_minimum_size.x = 66
	l.add_theme_font_size_override("font_size", 20)
	row.add_child(l)
	name_e = LineEdit.new()
	name_e.max_length = 14
	name_e.placeholder_text = "Toque e escreva"
	name_e.custom_minimum_size = Vector2(420, 58)
	name_e.add_theme_font_size_override("font_size", 22)
	name_e.text = str(d.get("name", ""))
	name_e.text_changed.connect(func(t):
		d["name"] = t.strip_edges()
		d["typed"] = true
		Look.save(d))
	name_e.text_submitted.connect(func(_t): name_e.release_focus())
	row.add_child(name_e)


func hero_name() -> String:
	var n := str(d.get("name", "")).strip_edges()
	return n if n != "" else "Faísca"


static func style(c: Color, r := 9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(6)
	return s


static func btn(t: String, size_min: Vector2, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = size_min
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_stylebox_override("normal", style(Color(0.16, 0.2, 0.36)))
	b.add_theme_stylebox_override("hover", style(Color(0.16, 0.2, 0.36)))
	b.add_theme_stylebox_override("pressed", style(Color(0.95, 0.6, 0.2)))
	b.pressed.connect(f)
	return b


# onde a câmera olha em cada parte: altura, distância, giro
const FACE_CAM := [1.655, 1.05, 0.0]
const FOCUS := {"face": [1.645, 1.08, 0.45], "mood": FACE_CAM, "eyes": FACE_CAM, "iris": FACE_CAM, "brows": FACE_CAM, "nose": [1.655, 1.05, 0.35], "mouth": FACE_CAM, "marks": FACE_CAM, "beard": [1.64, 1.1, 0.25], "hair": [1.62, 1.35, 0.45], "hairc": [1.62, 1.35, 0.45], "tipc": [1.62, 1.35, 0.45], "extra": [1.66, 1.35, 0.3], "acc": [1.3, 2.4, 2.7], "acess": [1.60, 1.25, 0.4], "acess2": [1.60, 1.25, 0.4], "b_o": [1.25, 2.3, 0.3], "b_b": [1.2, 2.3, 0.6], "b_p": [1.28, 1.9, 0.5], "b_c": [1.1, 2.1, 0.5], "b_n": [0.6, 2.6, 0.4], "b_m": [0.95, 1.8, 0.4], "iris2": FACE_CAM, "tail": [0.95, 3.0, 2.4], "rosto": FACE_CAM, "cabeca": FACE_CAM, "pupila": [1.655, 1.05, 0.0], "sobcor": FACE_CAM, "batom": FACE_CAM, "sombra": FACE_CAM, "orelha": [1.65, 1.08, 0.9], "mechas": [1.62, 1.35, 0.45], "pescoco": [1.45, 1.5, 0.2], "r_b": [1.645, 1.08, 0.35], "r_m": [1.645, 1.08, 0.35], "r_q": [1.645, 1.08, 0.35], "r_l": FACE_CAM, "n_l": FACE_CAM, "n_c": [1.655, 1.05, 0.5], "n_p": [1.655, 1.05, 0.9], "b_l": FACE_CAM, "b_a": FACE_CAM, "o_l": FACE_CAM, "o_a": FACE_CAM, "o_g": FACE_CAM, "o_d": FACE_CAM, "o_y": FACE_CAM, "s_g": FACE_CAM, "s_a": FACE_CAM, "s_i": FACE_CAM}
var focus := [1.12, 3.1, 0.0]


func _aim(k: String) -> void:
	var f: Array = FOCUS.get(k, [1.12, 3.1, 0.0])
	if f != focus:
		focus = f
		spin = f[2]


func _tab(i: int) -> void:
	aba = i
	if TABS[i][0] in ["TATUAGEM", "EMBLEMA"]:
		_mira_tinta("t" if TABS[i][0] == "TATUAGEM" else "e")
	else:
		_aim(TABS[i][1][0][0] if TABS[i][1].size() > 0 else "hero")
	if montada:
		_tinta_refaz()
	if mix != null:
		mix.visible = false
	for k in pages.size():
		pages[k].visible = k == i
		tab_btns[k].add_theme_stylebox_override("normal", style(Color(0.85, 0.42, 0.12) if k == i else Color(0.16, 0.2, 0.36)))


# troca a aparência sem perder o nome
func _swap(n: Dictionary) -> void:
	if d.has("nasceu"):
		n["race"] = d["nasceu"]      # herói pronto empresta a cara, não o sangue
	for k in ["name", "typed", "nasceu", "sorte"]:
		if d.has(k):
			n[k] = d[k]
	d = n


var locked := ""

func _owner(k: String) -> String:
	if k == "acess":
		return main.aventura.owner_of("acess:%d" % int(d[k]))
	if k == "acess2" and int(d[k]) > 0:
		return main.aventura.owner_of("acess:%d" % int(d[k]))
	if k == "aura" or k == "aura2" and int(d[k]) > 0:
		return main.aventura.owner_of("aura:%d" % (int(d[k]) - (1 if k == "aura2" else 0)))
	return ""


const ANTIGOS := 23      # penteados que existem no estilo clássico
func _total(k: String) -> int:
	if k == "hair" and int(d["base"]) == 0:
		return ANTIGOS
	if Look.TINTA.has(k):
		return int(Look.TINTA[k])
	if k == "rosto":
		return 3 if d["sex"] == 1 else 2
	return int(Look.SIZES[k])


func _step(k: String, by: int) -> void:
	_aim(k)
	locked = ""
	if k == "hero":
		hero_i = posmod(hero_i + by, Look.HEROES.size()) if hero_i >= 0 else (0 if by > 0 else Look.HEROES.size() - 1)
		_swap(Look.hero(hero_i))
		if not d.get("typed", false):
			d["name"] = Look.HEROES[hero_i]["name"]
			name_e.text = d["name"]
	elif k == "tail":
		if d["race"] != "Áureo":
			locked = "Só Hikarijin tem rabo"
		else:
			d["tail"] = [0, 1, 5][posmod([0, 1, 5].find(Look.rabo(d)) + by, 3)]
	elif k == "race" and d.has("nasceu") and int(d.get("sorte", 0)) < 3:
		nasce()
		return
	elif k == "race" and d.has("nasceu"):
		locked = "Raça é de nascença: não se troca"
	elif k == "race":
		_swap(Look.preset(Look.RACES[posmod(Look.RACES.find(d["race"]) + by, Look.RACES.size())]))
		hero_i = -1
	elif k == "conj":
		conj_i = posmod(conj_i + by, Look.CONJUNTOS.size()) if conj_i >= 0 else (0 if by > 0 else Look.CONJUNTOS.size() - 1)
		pal_i = -1
		hero_i = -1
		Look.conjunto(d, conj_i)
	elif k == "paleta":
		pal_i = posmod(pal_i + by, Look.PALETAS.size()) if pal_i >= 0 else (0 if by > 0 else Look.PALETAS.size() - 1)
		hero_i = -1
		for q in ["c1", "c2", "c3", "b1", "b2", "s1"]:
			d.erase(q + "_x")
		Look.pinta(d, pal_i)
	else:
		if k in ["corpo", "build"]:
			d["peso"] = 0       # corpo novo, peso natural dele
		d[k] = posmod(int(d[k]) + by, _total(k))
		while k == "hair" and int(d["base"]) == 1 and Look.HAIRS[d[k]] in Look.SO_ANTIGO:
			d[k] = posmod(int(d[k]) + by, _total(k))
		if k == "cima" and d["cima"] == 0 and d["sex"] == 1:
			d["cima"] = 17 if by < 0 else 1
		if k in ["cima", "baixo", "est", "est2", "pes", "aba", "cinto", "luva", "pescoco"]:
			conj_i = -1
		# o que é prêmio de procurado só aparece depois de ganho
		while _owner(k) != "":
			locked = "Prenda %s para liberar mais" % _owner(k)
			d[k] = posmod(int(d[k]) + by, _total(k))
	_fixa()
	_refresh(true)
	main.player.pose_preview({"conj": "cut", "cima": "cut", "baixo": "cut", "est": "cut", "paleta": "c1", "base": "race"}.get(k, k))
	if k == "voice":
		main.fx.voice("voz_golpe3", main.player.tone)


# a raça é sorteada, em até três nascimentos. Quem já existia continua como era, se quiser
var parto: Control
func nasce(novo := false) -> void:
	if parto != null and is_instance_valid(parto):
		return
	parto = load("res://scripts/nascer.gd").new()
	parto.main = main
	parto.usadas = int(d.get("sorte", 0))
	parto.atual = "" if novo else str(d["race"])
	parto.ja = [] if novo else [str(d["race"])]
	add_child(parto)
	parto.pronto.connect(func(r: String):
		var usou: int = parto.usadas
		if r != d["race"] or novo:
			d.erase("nasceu")
			_swap(Look.preset(r))
			hero_i = -1
		d["nasceu"] = r
		d["sorte"] = usou
		_fixa()
		_refresh(true)
		main.player.pose_preview("race"))


func _refresh(apply: bool) -> void:
	for q in sex_b:
		q[0].add_theme_stylebox_override("normal", style(Color(0.85, 0.42, 0.12) if d["sex"] == q[1] else Color(0.16, 0.2, 0.36)))
	var h := Look.cm(d)
	(bars["alt"][0] as HSlider).set_value_no_signal(h)
	bars["alt"][1].text = "%d,%02d m" % [h / 100, h % 100]
	(bars["peso"][0] as HSlider).set_value_no_signal(Look.kg(d))
	bars["peso"][1].text = "%d kg" % Look.kg(d)
	for k in Look.AJUSTE + Look.MEDIDA:
		(bars[k][0] as HSlider).set_value_no_signal(int(d[k]))
		bars[k][1].text = "%+d" % (int(d[k]) - 5) if int(d[k]) != 5 else "0"
	var names := {"rosto": Look.ROSTOS + Look.ROSTOS, "cabeca": Look.CABECAS, "orelha": Look.ORELHAS, "pupila": Look.PUPILAS, "cima": Look.CIMAS, "baixo": Look.BAIXOS, "pes": Look.PESN, "pescoco": Look.PESCOCOS, "est": Look.ESTAMPAS, "est2": Look.ESTAMPAS, "aba": Look.ABAS, "luva": Look.LUVAS, "cinto": Look.CINTOS, "faixa": Look.SIMNAO, "face": Look.FACES, "build": Look.BUILDS, "voice": Look.VOICES, "aura": Look.AURA_NAMES, "aura2": ["Igual"] + Look.AURA_NAMES, "aurat": Look.AURA_KINDS, "acess": Look.ACESS, "corpo": Look.BODIES, "luta": Look.FIGHTS, "parado": Look.STANDS, "voo": Look.FLIGHTS, "queda": Look.QUEDAS, "festa": Look.CHEERS, "eyes": Look.EYES, "brows": Look.BROWS, "nose": Look.NOSES, "mouth": Look.MOUTHS, "mood": Look.MOODS, "marks": Look.MARKS, "beard": Look.BEARDS, "hair": Look.HAIRS, "cut": Look.CUTS, "acc": Look.ACCS, "extra": Look.EXTRAS, "tail": Look.TAILS}
	for k in names:
		values[k].text = names[k][d[k]]
	values["acess2"].text = Look.ACESS[int(d["acess2"])]
	_tinta_refaz()
	values["conj"].text = Look.CONJUNTOS[conj_i]["n"] if conj_i >= 0 else "Do seu jeito"
	values["paleta"].text = "Combinação %d" % (pal_i + 1) if pal_i >= 0 else "Do seu jeito"
	var cn := {"skin": Look.SKINN, "hairc": Look.HAIRCN, "iris": Look.IRISN, "tipc": Look.HAIRCN, "mechas": Look.HAIRCN, "sobcor": Look.HAIRCN, "iris2": Look.IRISN, "batom": Look.BATOMN, "sombra": Look.BATOMN}
	for k in amostras:
		var livre: bool = d.has(k + "_x")
		var li: Array = cn.get(k, Look.CLOTHN)
		if SEM_COR.has(k):
			li = [SEM_COR[k]] + li
		values[k].text = "Sua mistura" if livre else li[int(d[k])]
		for i in amostras[k].size():
			var sel: bool = not livre and int(d[k]) == i
			var am: Array = amostras[k][i]
			if am.size() < 3:
				am.append(null)
			if am[2] != sel:
				am[2] = sel
				var st := style(am[1], 22)
				st.set_border_width_all(4 if sel else 1)
				st.border_color = Color(1.0, 0.85, 0.4) if sel else Color(1, 1, 1, 0.25)
				for q in ["normal", "hover"]:
					am[0].add_theme_stylebox_override(q, st)
	for q in linhas_n:
		q[0].visible = q[1] == "" or (q[1] == "N") == (int(d["base"]) == 1)
	values["race"].text = Look.RACE_NAME[d["race"]]
	values["hero"].text = Look.HEROES[hero_i]["name"] if hero_i >= 0 else "Personalizado"
	info.text = "%s: %s\n%s" % [Look.RACE_NAME[d["race"]], Look.RACE_INFO[d["race"]], Look.HEROES[hero_i]["bio"] if hero_i >= 0 else (locked if locked != "" else "Arraste para girar")]
	_anota()
	if apply:
		main.player.set_look(d)
		Look.save(d)


func _input(e: InputEvent) -> void:
	if visible and e is InputEventScreenDrag and e.position.x < size.x - 530.0:
		spin += e.relative.x * 0.01
