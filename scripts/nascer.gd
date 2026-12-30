extends Control
const Tema = preload("res://scripts/tema.gd")
# DE ONDE VOCÊ VEM: ninguém escolhe a raça em que nasce. Três nascimentos no máximo; rara é diferente, não é mais forte.
const C = preload("res://scripts/creator.gd")
const Look = preload("res://scripts/look.gd")
signal pronto(raca: String)
const CHANCE := {"Humano": 24, "Ferino": 20, "Rochoso": 18, "Áureo": 10, "Cristalino": 10, "Abissal": 10, "Astral": 4, "Autômato": 4}
const GRAU := {"Humano": 0, "Ferino": 0, "Rochoso": 0, "Áureo": 1, "Cristalino": 1, "Abissal": 1, "Astral": 2, "Autômato": 2}
const GRAU_N := ["Comum", "Incomum", "Rara"]
const GRAU_C := [Color(0.72, 0.80, 0.92), Color(0.42, 0.86, 0.72), Color(1.0, 0.78, 0.34)]
const VOO := {
	"Humano": "Não voa sozinho: a espada carrega.", "Ferino": "Corre no ar em quatro patas.", "Rochoso": "Arranca um pedaço do chão e fica em cima.",
	"Áureo": "Voa com o próprio ki. Rápido em linha reta, gasta mais.", "Cristalino": "Abre asas de gelo. Plana longe, racha no calor.",
	"Abissal": "Nada no ar. Na chuva e em cima da água, voa mais.", "Astral": "Senta no ar e pula pedaços do caminho.",
	"Autômato": "Jato nas costas e nos pés. Esquenta e solta vapor.",
}
var main
var atual := ""           # quem já tinha raça pode ficar com ela
var usadas := 0
var saiu := ""
var ja: Array = []
var rolando := 0.0
var prox := 0.0
var mostra := ""
var nome: Label
var grau: Label
var texto: Label
var b1: Button
var b2: Button
var b3: Button
var caixa: Panel


static func sorteia(fora: Array) -> String:
	var tot := 0
	for r in CHANCE:
		if not r in fora:
			tot += int(CHANCE[r])
	var x := randi() % maxi(tot, 1)
	for r in CHANCE:
		if r in fora:
			continue
		x -= int(CHANCE[r])
		if x < 0:
			return r
	return "Humano"


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	caixa = Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(Tema.TINTA, 0.93)
	s.set_corner_radius_all(14)
	s.border_width_left = 5
	caixa.add_theme_stylebox_override("panel", s)
	caixa.set_anchors_preset(PRESET_CENTER_RIGHT)
	caixa.offset_left = -548
	caixa.offset_right = -18
	caixa.offset_top = -330
	caixa.offset_bottom = 330
	add_child(caixa)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 30)
	v.add_theme_constant_override("separation", 14)
	caixa.add_child(v)
	_l(v, "Ninguém escolhe onde nasce", 27, Color(1.0, 0.90, 0.66))
	_l(v, "O mundo sorteia a sua raça. Rara é diferente, não é mais forte.", 19, Color(0.78, 0.84, 0.95))
	grau = _l(v, " ", 22, Color.WHITE)
	nome = _l(v, "?", 54, Color.WHITE)
	texto = _l(v, " ", 21, Color(0.90, 0.93, 1.0))
	texto.custom_minimum_size.y = 128
	b1 = C.btn("NASCER", Vector2(0, 74), _nasce)
	b1.add_theme_font_size_override("font_size", 25)
	b1.add_theme_stylebox_override("normal", C.style(Tema.VERM))
	v.add_child(b1)
	b2 = C.btn("Ficar com esta", Vector2(0, 66), func(): _fecha(saiu))
	b2.add_theme_font_size_override("font_size", 22)
	v.add_child(b2)
	b3 = C.btn("Continuar como estou", Vector2(0, 58), func(): _fecha(atual))
	v.add_child(b3)
	_arruma()


func _l(v: Control, t: String, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(l)
	return l


func _arruma() -> void:
	var rest := 3 - usadas
	b1.visible = rest > 0 and rolando <= 0.0
	b1.text = "NASCER" if saiu == "" and usadas == 0 else "Nascer de novo (%d)" % rest
	b2.visible = saiu != "" and rolando <= 0.0
	b2.text = "Ficar com esta"
	b3.visible = atual != "" and rolando <= 0.0 and saiu != atual
	if saiu == "" and atual != "":
		_mostra(atual)
		grau.text = "Você é"


func _mostra(r: String) -> void:
	mostra = r
	nome.text = Look.RACE_NAME[r]
	var g: int = GRAU[r]
	grau.text = GRAU_N[g]
	grau.add_theme_color_override("font_color", GRAU_C[g])
	nome.add_theme_color_override("font_color", GRAU_C[g])
	(caixa.get_theme_stylebox("panel") as StyleBoxFlat).border_color = GRAU_C[g]
	texto.text = "%s\n%s" % [Look.RACE_INFO[r], VOO[r]]


func _nasce() -> void:
	if usadas >= 3 or rolando > 0.0:
		return
	usadas += 1
	saiu = sorteia(ja)
	ja.append(saiu)
	rolando = 2.3
	prox = 0.0
	texto.text = " "
	_arruma()


func _process(delta: float) -> void:
	if rolando <= 0.0:
		return
	rolando -= delta
	prox -= delta
	if rolando <= 0.0:
		_mostra(saiu)
		var g: int = GRAU[saiu]
		main.player.set_look(Look.preset(saiu))
		main.fx.sound("kistart" if g == 0 else "an_brilho", 1.0 - 0.08 * g, -2.0)
		main.fx.ring(main.player.global_position + Vector3(0, 0.1, 0), GRAU_C[g], 2.0 + g, 0.8)
		main.player.pose_preview("aura")
		main.ajustes.buzz(25 + g * 25)
		_arruma()
		return
	if prox <= 0.0:
		# a roda perde força: cada nome demora mais que o anterior
		prox = lerpf(0.34, 0.05, clampf(rolando / 2.0, 0.0, 1.0))
		var l: Array = Look.RACES.filter(func(x): return x != mostra)
		mostra = l[randi() % l.size()]
		nome.text = Look.RACE_NAME[mostra]
		nome.add_theme_color_override("font_color", Color(0.75, 0.80, 0.92))
		grau.text = " "
		main.fx.sound("bipe", 0.9 + randf() * 0.2, -14.0)


func _fecha(r: String) -> void:
	pronto.emit(r)
	queue_free()
