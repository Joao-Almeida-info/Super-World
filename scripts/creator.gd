extends Control
# Menu de criação de personagem, com o boneco ao vivo na esquerda.

const Look = preload("res://scripts/look.gd")
const Planets = preload("res://scripts/planets.gd")
signal play_pressed
signal test_pressed

var main
var d := {}
var values := {}
var info: Label
var ver: Label
var http: HTTPRequest
var spin := 0.0
const TABS := [
	["CORPO", [["race", "Raça"], ["build", "Porte"], ["skin", "Pele"], ["eyes", "Olhos"], ["iris", "Cor dos olhos"], ["marks", "Marcas"], ["extra", "Cabeça"], ["tail", "Rabo"]]],
	["ESTILO", [["hair", "Cabelo"], ["hairc", "Cor do cabelo"], ["suit", "Uniforme"], ["scarf", "Cachecol"], ["aura", "Aura"], ["planet", "Planeta"], ["gfx", "Gráficos"], ["save", "História"]]],
]
const HAIRC := ["Preto", "Castanho", "Loiro", "Prata", "Vermelho", "Azul", "Turquesa", "Rosa", "Verde", "Roxo", "Laranja", "Cinza"]
const SKIN := ["Clara", "Bege", "Morena", "Parda", "Marrom", "Negra", "Azul", "Verde-água", "Lilás", "Vermelha", "Pedra", "Branca"]
const IRISN := ["Castanho", "Azul", "Verde", "Dourado", "Vermelho", "Violeta", "Ciano", "Preto"]
const AURA := ["Dourada", "Azul", "Vermelha", "Verde", "Roxa"]
var pages: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	d = Look.load_saved()
	var title := Label.new()
	title.text = "SUPER WORLD"
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.12))
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	title.position = Vector2(36, 18)
	add_child(title)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 22)
	info.add_theme_constant_override("outline_size", 9)
	info.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.12))
	info.position = Vector2(38, 80)
	add_child(info)

	var panel := PanelContainer.new()
	panel.name = "P"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.16, 0.88)
	sb.border_color = Color(1.0, 0.75, 0.25)
	sb.border_width_left = 4
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	panel.offset_left = -500
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	box.add_child(tabs)
	for i in 2:
		tabs.add_child(_btn(TABS[i][0], Vector2(150, 54), _tab.bind(i)))
	tabs.add_child(_btn("SORTEAR", Vector2(150, 54), func():
		d = Look.random()
		_refresh(true)))
	for t in TABS:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 8)
		page.size_flags_vertical = SIZE_EXPAND_FILL
		box.add_child(page)
		pages.append(page)
		for r in t[1]:
			var row := HBoxContainer.new()
			var l := Label.new()
			l.text = r[1]
			l.custom_minimum_size.x = 145
			l.add_theme_font_size_override("font_size", 20)
			row.add_child(l)
			row.add_child(_btn("<", Vector2(64, 52), _step.bind(r[0], -1)))
			var v := Label.new()
			v.custom_minimum_size.x = 182
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_theme_font_size_override("font_size", 19)
			row.add_child(v)
			values[r[0]] = v
			row.add_child(_btn(">", Vector2(64, 52), _step.bind(r[0], 1)))
			page.add_child(row)
	_tab(0)
	var end := HBoxContainer.new()
	end.add_theme_constant_override("separation", 10)
	end.add_child(_btn("Teste de\ndesempenho", Vector2(150, 74), func(): test_pressed.emit()))
	var go := _btn("JOGAR", Vector2(300, 74), func(): play_pressed.emit())
	go.add_theme_font_size_override("font_size", 32)
	go.add_theme_stylebox_override("normal", _box(Color(0.95, 0.45, 0.1)))
	end.add_child(go)
	box.add_child(end)
	# versão em uso e aviso de atualização
	ver = Label.new()
	ver.add_theme_font_size_override("font_size", 18)
	ver.add_theme_constant_override("outline_size", 7)
	ver.add_theme_color_override("font_outline_color", Color(0.06, 0.05, 0.12))
	add_child(ver)
	ver.position = Vector2(38, 146)
	ver.text = "Versão " + str(Engine.get_meta("sw_version", "de teste"))
	if Engine.has_meta("sw_build") and not OS.has_feature("web"):
		_mark_ok()
		http = HTTPRequest.new()
		http.timeout = 8.0
		add_child(http)
		http.request_completed.connect(_on_version)
		var t := Timer.new()
		t.wait_time = 60.0
		t.autostart = true
		t.timeout.connect(_check)
		add_child(t)
	_refresh(false)


# o menu abriu sem erro: a atualização instalada está boa
func _mark_ok() -> void:
	const INFO := "user://atualizacao.json"
	if not FileAccess.file_exists(INFO):
		return
	var u = JSON.parse_string(FileAccess.get_file_as_string(INFO))
	if u is Dictionary and u.has("build"):
		u["ok"] = true
		var f := FileAccess.open(INFO, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(u))


# com o menu aberto, confere de minuto em minuto se saiu versão nova
func _check() -> void:
	if visible:
		http.request(str(Engine.get_meta("sw_base")) + "versao.json?t=%d" % int(Time.get_unix_time_from_system()))


func _on_version(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200:
		return
	var v = JSON.parse_string(body.get_string_from_utf8())
	if v is Dictionary and int(v.get("build", 0)) > int(Engine.get_meta("sw_build")):
		ver.text = "Versão %s disponível: feche o jogo e abra de novo" % str(v.get("name", ""))
		ver.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))


func _box(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(10)
	return s


func _btn(t: String, size_min: Vector2, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = size_min
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", _box(Color(0.2, 0.24, 0.42)))
	b.add_theme_stylebox_override("hover", _box(Color(0.2, 0.24, 0.42)))
	b.add_theme_stylebox_override("pressed", _box(Color(0.95, 0.6, 0.2)))
	b.pressed.connect(f)
	return b


func _tab(i: int) -> void:
	for k in pages.size():
		pages[k].visible = k == i


func _step(k: String, by: int) -> void:
	if k == "race":
		d = Look.preset(Look.RACES[posmod(Look.RACES.find(d["race"]) + by, Look.RACES.size())])
	elif k == "planet":
		main.change_planet(posmod(main.world.planet + by, 5))
	elif k == "save":
		if values["save"].text == "Toque de novo":
			main.progress.reset()
			main.goal_key = ""
			values["save"].text = "Do começo"
		else:
			values["save"].text = "Toque de novo"
		return
	elif k == "gfx":
		main.set_gfx(posmod(main.gfx + by, 3))
	else:
		d[k] = posmod(int(d[k]) + by, int(Look.SIZES[k]))
	_refresh(true)


func _refresh(apply: bool) -> void:
	values["race"].text = d["race"]
	values["build"].text = Look.BUILDS[d["build"]]
	values["iris"].text = IRISN[d["iris"]]
	values["marks"].text = Look.MARKS[d["marks"]]
	values["extra"].text = Look.EXTRAS[d["extra"]]
	values["hair"].text = Look.HAIRS[d["hair"]]
	values["hairc"].text = HAIRC[d["hairc"]]
	values["skin"].text = SKIN[d["skin"]]
	values["eyes"].text = Look.EYES[d["eyes"]]
	values["suit"].text = Look.SUIT_NAMES[d["suit"]]
	values["tail"].text = Look.TAILS[d["tail"]]
	values["scarf"].text = "Com" if d["scarf"] == 1 else "Sem"
	values["aura"].text = AURA[d["aura"]]
	values["planet"].text = Planets.LIST[main.world.planet]["name"]
	values["gfx"].text = ["Baixo", "Médio", "Alto"][main.gfx]
	values["save"].text = "Capítulo %d" % (main.progress.chapter + 1) if main.progress.ended == "" else "Concluída"
	info.text = d["race"] + ": " + Look.RACE_INFO[d["race"]] + "\nArraste para girar o personagem"
	if apply:
		main.player.set_look(d)
		Look.save(d)


func _input(e: InputEvent) -> void:
	if visible and e is InputEventScreenDrag and e.position.x < size.x - 500.0:
		spin += e.relative.x * 0.01
