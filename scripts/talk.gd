extends Control
# Caixa de diálogo: toque para avançar; pode terminar com escolhas.
signal advanced
signal chosen(i: int)
var box: PanelContainer
var name_l: Label
var text_l: Label
var opts: VBoxContainer
var full := ""
var shown := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.13, 0.93)
	sb.border_color = Color(1.0, 0.75, 0.25)
	sb.border_width_top = 4
	sb.set_content_margin_all(20)
	sb.set_corner_radius_all(12)
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	box.anchor_left = 0.12
	box.anchor_right = 0.88
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_bottom = -22
	box.offset_top = -170
	box.grow_vertical = GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	name_l = Label.new()
	name_l.add_theme_font_size_override("font_size", 24)
	name_l.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	v.add_child(name_l)
	text_l = Label.new()
	text_l.add_theme_font_size_override("font_size", 24)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.custom_minimum_size.y = 72
	v.add_child(text_l)
	opts = VBoxContainer.new()
	opts.add_theme_constant_override("separation", 7)
	v.add_child(opts)


func _put(who: String, t: String) -> void:
	for c in opts.get_children():
		c.queue_free()
	name_l.text = who
	name_l.visible = who != ""
	full = t
	text_l.text = t
	shown = 0.0
	text_l.visible_ratio = 0.0
	visible = true


func _process(delta: float) -> void:
	if visible and text_l.visible_ratio < 1.0:
		shown += delta * 55.0
		text_l.visible_ratio = clampf(shown / maxf(1.0, full.length()), 0.0, 1.0)


func say(who: String, lines: Array) -> void:
	for l in lines:
		_put(who, l)
		await advanced
	visible = false


func ask(who: String, t: String, choices: Array) -> int:
	_put(who, t)
	text_l.visible_ratio = 1.0
	for i in choices.size():
		var b := Button.new()
		b.text = choices[i]
		b.custom_minimum_size = Vector2(0, 54)
		b.focus_mode = FOCUS_NONE
		b.add_theme_font_size_override("font_size", 21)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.2, 0.24, 0.42)
		s.set_corner_radius_all(9)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.pressed.connect(func(): chosen.emit(i))
		opts.add_child(b)
	var r: int = await chosen
	for c in opts.get_children():
		c.queue_free()
	visible = false
	return r


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and opts.get_child_count() == 0:
		if text_l.visible_ratio < 1.0:
			text_l.visible_ratio = 1.0
			shown = 9999.0
		else:
			advanced.emit()
