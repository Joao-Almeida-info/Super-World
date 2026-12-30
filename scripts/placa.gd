extends Control
# A placa do herói, no alto: nível no carimbo, nome, e o aviso de pontos que se toca.
const Tema = preload("res://scripts/tema.gd")
var main
var aro: Texture2D = load("res://texturas/ui/aro.png")
var ponto: Button
var visto := ""
var tremor := 0.0
var vida_era := 1.0
var perde := 1.0          # a faixa clara que demora a cair


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ponto = Button.new()
	ponto.focus_mode = FOCUS_NONE
	Tema.letra(ponto, 19, Tema.TINTA, "numero")
	for q in ["font_hover_color", "font_pressed_color"]:
		ponto.add_theme_color_override(q, Tema.TINTA)
	for q in ["normal", "hover", "pressed"]:
		ponto.add_theme_stylebox_override(q, Tema.pincel(Tema.OURO, 14.0))
	ponto.pressed.connect(func():
		main.painel.open_it()
		if main.painel.visible:
			main.painel._aba("status", false))
	add_child(ponto)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var k: float = clampf(main.player.hp / maxf(main.player.max_hp, 1.0), 0.0, 1.0)
	if k < vida_era - 0.002:
		tremor = 0.3
	vida_era = k
	tremor = maxf(0.0, tremor - delta)
	perde = maxf(k, move_toward(perde, k, delta * 0.35)) if tremor <= 0.0 else maxf(perde, k)
	var p: int = main.progress.points
	ponto.visible = p > 0 and main.masmorra == null
	if ponto.visible:
		ponto.text = "%d ponto%s para usar" % [p, "s" if p > 1 else ""]
		ponto.position = Vector2(560, 8)
		ponto.modulate.a = 0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.005)
	var q := "%s|%d|%d|%d|%s" % [main.creator.hero_name(), main.progress.level, int(main.player.hp), int(perde * 200.0), int(tremor * 30.0)]
	if q != visto:
		visto = q
		queue_redraw()


func _draw() -> void:
	var c := Vector2(238, 52)
	if tremor > 0.0:
		c += Vector2(randf_range(-3, 3), randf_range(-3, 3))
	draw_circle(c, 36.0, Color(Tema.TINTA, 0.90))
	draw_texture_rect(aro, Rect2(c - Vector2(44, 44), Vector2(88, 88)), false, Tema.VERM)
	var n := str(main.progress.level)
	var px := 36 if n.length() < 3 else 28
	var w := Tema.numero.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(Tema.numero, c + Vector2(-w * 0.5 - 2.0, px * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Tema.PAPEL)
	var nome: String = main.creator.hero_name()
	draw_string_outline(Tema.titulo, Vector2(288, 36), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, 10, Tema.TINTA)
	draw_string(Tema.titulo, Vector2(288, 36), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Tema.PAPEL)
	# a vida que acabou de ir embora
	var b: ProgressBar = main.hp_bar
	if perde > vida_era + 0.005:
		var x0 := b.position.x + b.size.x * vida_era
		var x1 := b.position.x + b.size.x * perde
		var y0 := b.position.y + 3.0
		var y1 := b.position.y + b.size.y - 3.0
		draw_colored_polygon(PackedVector2Array([Vector2(x0 + 4, y0), Vector2(x1 + 4, y0), Vector2(x1 - 4, y1), Vector2(x0 - 4, y1)]), Tema.PAPEL)


class Numero extends Control:
	var main
	var visto := -1
	func _process(_d: float) -> void:
		if is_visible_in_tree() and int(main.player.hp) != visto:
			visto = int(main.player.hp)
			queue_redraw()
	func _draw() -> void:
		var t := "%d" % maxi(0, visto)
		var w := Tema.numero.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string_outline(Tema.numero, Vector2(size.x - w - 14, 18), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Tema.TINTA)
		draw_string(Tema.numero, Vector2(size.x - w - 14, 18), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Tema.PAPEL)
