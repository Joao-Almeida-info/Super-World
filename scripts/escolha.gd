extends Control
const Tema = preload("res://scripts/tema.gd")
# Antes de tudo: cena com legenda ou sem. Mostra um exemplo de cada; dá para trocar depois nos Ajustes.
const C = preload("res://scripts/creator.gd")
signal pronto
var main


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.08)
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(PRESET_CENTER)
	v.grow_horizontal = GROW_DIRECTION_BOTH
	v.grow_vertical = GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 26)
	add_child(v)
	_label(v, "Como você quer ver as cenas?", 34, Color(1.0, 0.86, 0.45))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	for i in 2:
		var b := Button.new()
		b.custom_minimum_size = Vector2(420, 236)
		b.focus_mode = FOCUS_NONE
		b.add_theme_stylebox_override("normal", C.style(Tema.FUNDO))
		b.add_theme_stylebox_override("hover", C.style(Tema.FUNDO))
		b.add_theme_stylebox_override("pressed", C.style(Tema.VERM))
		b.pressed.connect(_pick.bind(i))
		h.add_child(b)
		# telinha de cinema em miniatura
		var t := ColorRect.new()
		t.color = Color(0.42, 0.34, 0.40)
		t.position = Vector2(40, 22)
		t.size = Vector2(340, 142)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(t)
		if i == 0:
			var s := Label.new()
			s.text = "O prato já tava quebrado."
			s.add_theme_font_size_override("font_size", 19)
			s.add_theme_color_override("font_outline_color", Color.BLACK)
			s.add_theme_constant_override("outline_size", 6)
			s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			s.position = Vector2(0, 108)
			s.size = Vector2(340, 28)
			t.add_child(s)
		var n := Label.new()
		n.text = ["Com legenda", "Sem legenda"][i]
		n.add_theme_font_size_override("font_size", 26)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.position = Vector2(0, 180)
		n.size = Vector2(420, 40)
		n.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(n)
	_label(v, "Dá para trocar depois em Ajustes", 19, Color(0.70, 0.74, 0.86))


func _label(par: Control, t: String, s: int, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	par.add_child(l)


func _pick(i: int) -> void:
	main.ajustes.v["legenda_cena"] = 1.0 if i == 0 else 0.0
	main.ajustes.save()
	pronto.emit()
	queue_free()


func _process(_d: float) -> void:
	if main.started:
		queue_free()
