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
const TABS := [
	["HERÓI", [["hero", "Herói pronto"], ["race", "Raça"], ["voice", "Voz"]]],
	["CORPO", [["corpo", "Tipo de corpo"], ["build", "Músculos"], ["skin", "Pele"], ["face", "Formato do rosto"]]],
	["ROSTO", [["mood", "Jeito"], ["eyes", "Olhos"], ["iris", "Cor dos olhos"], ["iris2", "Olho esquerdo"], ["brows", "Sobrancelha"], ["nose", "Nariz"], ["mouth", "Boca"], ["marks", "Cicatriz e marca"]]],
	["CABELO", [["hair", "Penteado"], ["hairc", "Cor"], ["tipc", "Pontas"], ["beard", "Barba"], ["extra", "Na cabeça"]]],
	["ROUPA", [["cut", "Modelo"], ["c1", "Cor principal"], ["c2", "Cor secundária"], ["c3", "Detalhes"], ["acc", "Acessório"], ["acess", "Enfeite"], ["tail", "Rabo"]]],
	["LUTA", [["aura", "Cor da aura"], ["aura2", "Segunda cor"], ["aurat", "Tipo de aura"], ["luta", "Estilo de luta"], ["voo", "Jeito de voar"], ["parado", "Pose parada"], ["festa", "Comemoração"]]],
]
const HAIRC := ["Preto", "Castanho", "Loiro", "Prata", "Vermelho", "Azul", "Turquesa", "Rosa", "Verde", "Roxo", "Laranja", "Cinza", "Platina", "Vinho", "Marinho", "Menta", "Lavanda", "Limão"]
const SKIN := ["Clara", "Bege", "Morena", "Parda", "Marrom", "Negra", "Azul", "Verde-água", "Lilás", "Vermelha", "Pedra", "Branca"]
const IRISN := ["Castanho", "Azul", "Verde", "Dourado", "Vermelho", "Violeta", "Ciano", "Preto", "Rosa", "Laranja", "Prata", "Limão"]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	d = Look.load_saved()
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
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	panel.offset_left = -530
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for i in TABS.size():
		var b := btn(TABS[i][0], Vector2(77, 54), _tab.bind(i))
		b.add_theme_font_size_override("font_size", 16)
		tab_btns.append(b)
		tabs.add_child(b)
	for t in TABS:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 9)
		page.size_flags_vertical = SIZE_EXPAND_FILL
		box.add_child(page)
		pages.append(page)
		if t[0] == "HERÓI":
			_sex_row(page)
			_name_row(page)
		if t[0] == "CORPO":
			_sex_row(page)
			_slider(page, "alt", "Altura", 140, 210)
			_slider(page, "peso", "Peso", 40, 180)
		for r in t[1]:
			var row := HBoxContainer.new()
			var l := Label.new()
			l.text = r[1]
			l.custom_minimum_size.x = 158
			l.add_theme_font_size_override("font_size", 20)
			row.add_child(l)
			row.add_child(btn("<", Vector2(62, 58), _step.bind(r[0], -1)))
			var v := Label.new()
			v.custom_minimum_size.x = 196
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_theme_font_size_override("font_size", 20)
			v.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
			row.add_child(v)
			values[r[0]] = v
			row.add_child(btn(">", Vector2(62, 58), _step.bind(r[0], 1)))
			page.add_child(row)
	var end := HBoxContainer.new()
	end.add_theme_constant_override("separation", 10)
	end.add_child(btn("SORTEAR", Vector2(170, 66), func():
		_swap(Look.random())
		for k in ["acess", "aura", "aura2"]:
			while _owner(k) != "":
				d[k] = randi() % int(Look.SIZES[k])
		hero_i = -1
		_refresh(true)))
	var ok := btn("PRONTO", Vector2(316, 66), func(): done.emit())
	ok.add_theme_font_size_override("font_size", 28)
	ok.add_theme_stylebox_override("normal", style(Color(0.93, 0.45, 0.1)))
	end.add_child(ok)
	box.add_child(end)
	_tab(0)
	_refresh(false)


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

func _slider(page: VBoxContainer, k: String, t: String, from: int, to: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	page.add_child(row)
	var l := Label.new()
	l.text = t
	l.custom_minimum_size.x = 76
	l.add_theme_font_size_override("font_size", 20)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = from
	s.max_value = to
	s.step = 1
	s.custom_minimum_size = Vector2(300, 58)
	s.focus_mode = FOCUS_NONE
	var knob := GradientTexture2D.new()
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
	var bar := style(Color(0.16, 0.2, 0.36), 6)
	s.add_theme_stylebox_override("slider", bar)
	s.add_theme_stylebox_override("grabber_area", style(Color(0.93, 0.45, 0.1), 6))
	s.add_theme_stylebox_override("grabber_area_highlight", style(Color(0.93, 0.45, 0.1), 6))
	s.value_changed.connect(func(v):
		_aim(k)
		# mudar a altura leva o peso junto, até você mexer no peso
		d[k] = int(v)
		hero_i = -1
		_refresh(true))
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size.x = 92
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_theme_font_size_override("font_size", 21)
	v.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
	row.add_child(v)
	bars[k] = [s, v]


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
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_stylebox_override("normal", style(Color(0.16, 0.2, 0.36)))
	b.add_theme_stylebox_override("hover", style(Color(0.16, 0.2, 0.36)))
	b.add_theme_stylebox_override("pressed", style(Color(0.95, 0.6, 0.2)))
	b.pressed.connect(f)
	return b


# onde a câmera olha em cada parte: altura, distância, giro
const FACE_CAM := [1.655, 1.05, 0.0]
const FOCUS := {"face": [1.645, 1.08, 0.45], "mood": FACE_CAM, "eyes": FACE_CAM, "iris": FACE_CAM, "brows": FACE_CAM, "nose": [1.655, 1.05, 0.35], "mouth": FACE_CAM, "marks": FACE_CAM, "beard": [1.64, 1.1, 0.25], "hair": [1.62, 1.35, 0.45], "hairc": [1.62, 1.35, 0.45], "tipc": [1.62, 1.35, 0.45], "extra": [1.66, 1.35, 0.3], "acc": [1.3, 2.1, 0.35], "acess": [1.60, 1.25, 0.4], "iris2": FACE_CAM, "tail": [0.95, 3.0, 2.4]}
var focus := [1.12, 3.1, 0.0]


func _aim(k: String) -> void:
	var f: Array = FOCUS.get(k, [1.12, 3.1, 0.0])
	if f != focus:
		focus = f
		spin = f[2]


func _tab(i: int) -> void:
	_aim(TABS[i][1][0][0])
	for k in pages.size():
		pages[k].visible = k == i
		tab_btns[k].add_theme_stylebox_override("normal", style(Color(0.85, 0.42, 0.12) if k == i else Color(0.16, 0.2, 0.36)))


# troca a aparência sem perder o nome
func _swap(n: Dictionary) -> void:
	for k in ["name", "typed"]:
		if d.has(k):
			n[k] = d[k]
	d = n


var locked := ""

func _owner(k: String) -> String:
	if k == "acess":
		return main.aventura.owner_of("acess:%d" % int(d[k]))
	if k == "aura" or k == "aura2" and int(d[k]) > 0:
		return main.aventura.owner_of("aura:%d" % (int(d[k]) - (1 if k == "aura2" else 0)))
	return ""


func _step(k: String, by: int) -> void:
	_aim(k)
	locked = ""
	if k == "hero":
		hero_i = posmod(hero_i + by, Look.HEROES.size()) if hero_i >= 0 else (0 if by > 0 else Look.HEROES.size() - 1)
		_swap(Look.hero(hero_i))
		if not d.get("typed", false):
			d["name"] = Look.HEROES[hero_i]["name"]
			name_e.text = d["name"]
	elif k == "race":
		_swap(Look.preset(Look.RACES[posmod(Look.RACES.find(d["race"]) + by, Look.RACES.size())]))
		hero_i = -1
	else:
		if k in ["corpo", "build"]:
			d["peso"] = 0       # corpo novo, peso natural dele
		d[k] = posmod(int(d[k]) + by, int(Look.SIZES[k]))
		# o que é prêmio de procurado só aparece depois de ganho
		while _owner(k) != "":
			locked = "Prenda %s para liberar mais" % _owner(k)
			d[k] = posmod(int(d[k]) + by, int(Look.SIZES[k]))
	_refresh(true)
	main.player.pose_preview(k)
	if k == "voice":
		main.fx.voice("voz_golpe3", main.player.tone)


func _refresh(apply: bool) -> void:
	for q in sex_b:
		q[0].add_theme_stylebox_override("normal", style(Color(0.85, 0.42, 0.12) if d["sex"] == q[1] else Color(0.16, 0.2, 0.36)))
	var h := Look.cm(d)
	(bars["alt"][0] as HSlider).set_value_no_signal(h)
	bars["alt"][1].text = "%d,%02d m" % [h / 100, h % 100]
	(bars["peso"][0] as HSlider).set_value_no_signal(Look.kg(d))
	bars["peso"][1].text = "%d kg" % Look.kg(d)
	var names := {"face": Look.FACES, "build": Look.BUILDS, "skin": SKIN, "voice": Look.VOICES, "aura": Look.AURA_NAMES, "aura2": ["Igual"] + Look.AURA_NAMES, "aurat": Look.AURA_KINDS, "acess": Look.ACESS, "corpo": Look.BODIES, "luta": Look.FIGHTS, "parado": Look.STANDS, "voo": Look.FLIGHTS, "festa": Look.CHEERS, "iris2": ["Igual"] + IRISN, "eyes": Look.EYES, "brows": Look.BROWS, "nose": Look.NOSES, "mouth": Look.MOUTHS, "mood": Look.MOODS, "iris": IRISN, "marks": Look.MARKS, "beard": Look.BEARDS, "hair": Look.HAIRS, "hairc": HAIRC, "tipc": ["Iguais"] + HAIRC, "cut": Look.CUTS, "c1": Look.CLOTHN, "c2": Look.CLOTHN, "c3": Look.CLOTHN, "acc": Look.ACCS, "extra": Look.EXTRAS, "tail": Look.TAILS}
	for k in names:
		values[k].text = names[k][d[k]]
	values["race"].text = Look.RACE_NAME[d["race"]]
	values["hero"].text = Look.HEROES[hero_i]["name"] if hero_i >= 0 else "Personalizado"
	info.text = "%s: %s\n%s" % [Look.RACE_NAME[d["race"]], Look.RACE_INFO[d["race"]], Look.HEROES[hero_i]["bio"] if hero_i >= 0 else (locked if locked != "" else "Arraste para girar")]
	if apply:
		main.player.set_look(d)
		Look.save(d)


func _input(e: InputEvent) -> void:
	if visible and e is InputEventScreenDrag and e.position.x < size.x - 530.0:
		spin += e.relative.x * 0.01
