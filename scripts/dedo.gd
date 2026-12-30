extends Control
# O DEDO: mostra na tela o gesto que se espera. Um toque, um arrasto, um risco de cima para baixo.
var modo := ""                 # "", toque, segura, joystick, arrasta, risco
var alvo := Vector2.ZERO
var raio := 60.0
var t := 0.0
var k := 0.0
var texto := ""
var fonte: Font


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	fonte = ThemeDB.fallback_font


func mostra(m: String, onde := Vector2.ZERO, r := 60.0, tx := "") -> void:
	if m != modo or tx != texto:
		t = 0.0
		k = 0.0
	modo = m
	alvo = onde
	raio = r
	texto = tx


func _process(delta: float) -> void:
	t += delta
	k = move_toward(k, 0.0 if modo == "" and texto == "" else 1.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	if k <= 0.0:
		return
	if texto != "":
		var px := 27
		var w := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var c := Vector2(size.x * 0.5, 92)
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(0.05, 0.05, 0.08, 0.72 * k)
		fundo.set_corner_radius_all(20)
		draw_style_box(fundo, Rect2(c - Vector2(w * 0.5 + 26, 26), Vector2(w + 52, 50)))
		draw_string(fonte, c + Vector2(-w * 0.5, 9), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1.0, 0.95, 0.82, k))
	if modo == "":
		return
	var u := fposmod(t, 1.8) / 1.8
	var p := alvo
	var aperta := 0.0
	match modo:
		"toque":
			aperta = smoothstep(0.25, 0.38, u) * (1.0 - smoothstep(0.48, 0.60, u))
			_anel(alvo, raio, u)
		"segura":
			aperta = smoothstep(0.12, 0.22, u) * (1.0 - smoothstep(0.90, 1.0, u))
			_anel(alvo, raio, u)
			draw_arc(alvo, raio + 9.0, -PI * 0.5, -PI * 0.5 + TAU * smoothstep(0.2, 0.9, u), 40, Color(1.0, 0.86, 0.45, k), 6.0, true)
		"joystick":
			var v := Vector2(sin(t * 1.7), -cos(t * 1.7) * 0.9) * 62.0
			aperta = 1.0
			draw_arc(alvo, 90.0, 0, TAU, 48, Color(1, 1, 1, 0.55 * k), 3.0, true)
			draw_line(alvo, alvo + v, Color(1.0, 0.86, 0.45, 0.8 * k), 5.0, true)
			p = alvo + v
		"arrasta":
			aperta = 1.0
			p = alvo + Vector2(sin(t * 2.2) * 120.0, 0)
			draw_line(alvo - Vector2(130, 0), alvo + Vector2(130, 0), Color(1, 1, 1, 0.35 * k), 4.0, true)
			for sd in [-1.0, 1.0]:
				var e: Vector2 = alvo + Vector2(sd * 150.0, 0)
				draw_polyline([e + Vector2(-sd * 14, -14), e, e + Vector2(-sd * 14, 14)], Color(1, 1, 1, 0.6 * k), 5.0, true)
		"risco":
			var q := smoothstep(0.12, 0.62, u)
			aperta = smoothstep(0.02, 0.10, u) * (1.0 - smoothstep(0.66, 0.78, u))
			p = alvo + Vector2(0, 250.0 * q)
			draw_line(alvo, p, Color(1.0, 0.86, 0.45, 0.75 * k * aperta), 7.0, true)
			var e := alvo + Vector2(0, 285)
			draw_polyline([e + Vector2(-16, -16), e, e + Vector2(16, -16)], Color(1, 1, 1, 0.6 * k), 5.0, true)
	_mao(p, aperta)


func _anel(c: Vector2, r: float, u: float) -> void:
	draw_arc(c, r + 4.0 + 3.0 * sin(t * 6.0), 0, TAU, 48, Color(1.0, 0.86, 0.45, 0.95 * k), 5.0, true)
	draw_arc(c, r + 34.0 * smoothstep(0.38, 0.95, u), 0, TAU, 48, Color(1, 1, 1, 0.7 * k * (1.0 - smoothstep(0.38, 0.95, u))), 4.0, true)


# mão de luva branca, indicador esticado. A ponta do dedo é o ponto que toca
func _mao(p: Vector2, aperta: float) -> void:
	var e := 1.0 - 0.10 * aperta
	draw_set_transform(p + Vector2(10, 14) * (1.0 - aperta), -0.42, Vector2(e, e))
	for passo in 2:
		var g: float = 5.0 if passo == 0 else 0.0
		var c := Color(0.08, 0.07, 0.10, k) if passo == 0 else Color(0.98, 0.96, 0.92, k)
		_dedo(Vector2(0, 12), Vector2(0, 62), 12.0 + g, c)
		_dedo(Vector2(24, 52), Vector2(24, 72), 11.0 + g, c)
		_dedo(Vector2(45, 58), Vector2(45, 76), 10.5 + g, c)
		_dedo(Vector2(64, 66), Vector2(64, 82), 9.5 + g, c)
		_dedo(Vector2(-22, 74), Vector2(4, 98), 11.0 + g, c)
		_dedo(Vector2(14, 88), Vector2(50, 90), 25.0 + g, c)
		_dedo(Vector2(30, 104), Vector2(34, 128), 21.0 + g, c)
	for x in [12.5, 34.5, 55.0]:
		draw_line(Vector2(x, 62), Vector2(x, 80), Color(0.08, 0.07, 0.10, 0.55 * k), 2.5, true)
	draw_set_transform(Vector2.ZERO)


func _dedo(a: Vector2, b: Vector2, r: float, c: Color) -> void:
	draw_circle(a, r, c)
	draw_circle(b, r, c)
	var n := (b - a).normalized().orthogonal() * r
	draw_colored_polygon(PackedVector2Array([a + n, b + n, b - n, a - n]), c)
