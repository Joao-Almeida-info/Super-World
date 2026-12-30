extends Control
# Ficha do herói: nível, experiência e onde pôr os pontos.
const C = preload("res://scripts/creator.gd")
const ROWS := [
	["vida", "Vida", Color(1.0, 0.36, 0.36), "aguenta mais pancada"],
	["stamina", "Vigor", Color(0.4, 0.95, 0.5), "corre, defende e esquiva por mais tempo"],
	["forca", "Força", Color(1.0, 0.62, 0.22), "cada golpe machuca mais"],
	["ki", "Ki", Color(1.0, 0.86, 0.25), "mais energia, e ela enche mais rápido"],
	["veloz", "Velocidade", Color(0.4, 0.8, 1.0), "corre e voa mais rápido"],
	["defesa", "Defesa", Color(0.72, 0.62, 1.0), "apanha menos"],
]
var main
var rows := {}
var title: Label
var bar: ProgressBar
var bar_l: Label
var pts: Label
var zoom := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	var panel := PanelContainer.new()
	var sb := C.style(Color(0.05, 0.07, 0.14, 0.93), 12)
	sb.border_color = Color(1.0, 0.75, 0.25)
	sb.border_width_left = 4
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	panel.anchor_left = 0.42
	panel.anchor_right = 0.985
	panel.anchor_top = 0.02
	panel.anchor_bottom = 0.98
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	panel.add_child(v)
	title = _l(27, Color(1.0, 0.84, 0.35))
	v.add_child(title)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 24)
	bar.add_theme_stylebox_override("background", C.style(Color(0.14, 0.17, 0.30), 8))
	bar.add_theme_stylebox_override("fill", C.style(Color(0.35, 0.80, 1.0), 8))
	v.add_child(bar)
	bar_l = _l(17, Color.WHITE)
	bar_l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bar_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(bar_l)
	pts = _l(21, Color(0.6, 0.95, 1.0))
	v.add_child(pts)
	for r in ROWS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.size_flags_vertical = SIZE_EXPAND_FILL
		v.add_child(h)
		var stripe := ColorRect.new()
		stripe.color = r[2]
		stripe.custom_minimum_size = Vector2(6, 0)
		h.add_child(stripe)
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 0)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(t)
		var a := _l(21, r[2].lightened(0.25))
		t.add_child(a)
		var b := _l(16, Color(0.78, 0.82, 0.92))
		t.add_child(b)
		var plus := C.btn("+", Vector2(76, 56), _add.bind(r[0]))
		plus.add_theme_font_size_override("font_size", 32)
		h.add_child(plus)
		rows[r[0]] = [a, b, plus]
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	var bk := C.btn("LIVRO", Vector2(190, 58), func():
		visible = false
		main.livro.open_it(0))
	foot.add_child(bk)
	var close := C.btn("VOLTAR AO JOGO", Vector2(0, 58), close_it)
	close.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(close)


func _l(px: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	return l


func open_it() -> void:
	if main.talking or main.player_dead or main.clash or is_instance_valid(main.enemy):
		main._msg("Agora não: tem briga!", 1.2)
		return
	main.talking = true
	main._free_touch()
	zoom = 0.0
	visible = true
	fill()


func close_it() -> void:
	visible = false
	main.talking = false
	main.progress.save()


func valores() -> Dictionary:
	var p = main.progress
	var pl = main.player
	return {"vida": "%d" % pl.max_hp, "stamina": "%d" % pl.max_stamina, "forca": "+%d%%" % roundi((p.mult("forca") - 1.0) * 100.0), "ki": "%d" % pl.max_ki, "veloz": "+%d%%" % roundi((p.mult("veloz") - 1.0) * 100.0), "defesa": "-%d%% de dano" % roundi((1.0 - p.mult("defesa")) * 100.0)}


func fill() -> void:
	var p = main.progress
	title.text = "%s   NÍVEL %d" % [main.creator.hero_name(), p.level]
	bar.max_value = p.need()
	bar.value = p.xp
	bar_l.text = "%d / %d de experiência" % [p.xp, p.need()]
	pts.text = "Você tem %d ponto%s para usar" % [p.points, "" if p.points == 1 else "s"] if p.points > 0 else "Lute, treine e cumpra pedidos para subir de nível"
	var now := valores()
	for r in ROWS:
		var q: Array = rows[r[0]]
		q[0].text = "%s  %d    %s" % [r[1], p.lv[r[0]], now[r[0]]]
		q[1].text = r[3]
		q[2].disabled = p.points <= 0
		q[2].modulate.a = 1.0 if p.points > 0 else 0.3


func _add(k: String) -> void:
	var p = main.progress
	if p.points <= 0:
		return
	p.points -= 1
	p.lv[k] += 1
	var hp0: float = main.player.max_hp
	main.player.stats()
	main.player.hp = minf(main.player.max_hp, main.player.hp + maxf(0.0, main.player.max_hp - hp0))
	main.fx.sound("kistart", 1.4, -6.0)
	main.fx.ring(main.player.global_position + Vector3(0, 0.3, 0), main.player.aura_color, 3.0, 0.5)
	main.player.set_aura(true, main.player.aura_color, 0.9)
	main.ajustes.buzz(25)
	fill()


# o herói aparece de corpo inteiro ao lado da ficha
func frame(delta: float) -> bool:
	if not visible:
		return false
	zoom = minf(1.0, zoom + delta * 2.2)
	var pl = main.player
	var f: Vector3 = -pl.global_transform.basis.z
	var side: Vector3 = f.cross(Vector3.UP)
	var k := smoothstep(0.0, 1.0, zoom)
	var c: Camera3D = main.camera
	var mid: Vector3 = pl.global_position + Vector3(0, 1.0 * pl.model.scale.y, 0)
	var at: Vector3 = mid + f * lerpf(4.6, 3.5, k) + Vector3(0, 0.25, 0) - side * 0.5
	at.y = maxf(at.y, main.world.ground(at.x, at.z) + 0.3)
	c.global_position = at
	c.look_at(mid - side * 0.95, Vector3.UP)
	c.fov = 42.0
	c.h_offset = 0.0
	c.v_offset = 0.0
	return true
