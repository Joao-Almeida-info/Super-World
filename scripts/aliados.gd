extends Control
# Aliados na tela: nome, vida e distância embaixo do mapa; seta na borda quando o amigo sai da vista.
var on
var fonte: Font
const ALTURA := 40.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	fonte = get_theme_default_font()


static func longe(d: float) -> String:
	return "%d m" % int(d) if d < 1000.0 else "%.1f km" % (d / 1000.0)


var t := 0.0
func _process(delta: float) -> void:
	t += delta
	if t > 0.03 and (on.ligado() or t > 1.0):
		t = 0.0
		queue_redraw()


func distancia(al: Dictionary) -> float:
	var main = on.main
	var d: Vector2 = al["lugar"] - main.world.to_abs(main.player.global_position)
	return Vector3(d.x, float(al["alto"]) - main.player.global_position.y, d.y).length()


func _draw() -> void:
	if not on.ligado() or on.aliados.is_empty():
		return
	var main = on.main
	var tela := size
	var y := tela.y * 0.335
	for id in on.aliados:
		var al: Dictionary = on.aliados[id]
		var c: Color = on.cor(id)
		var perto: bool = al["planeta"] == main.world.planet
		var txt: String = longe(distancia(al)) if perto else ("em cena" if al.get("some", false) else ("entrando" if al["planeta"] < 0 else "outro planeta"))
		draw_circle(Vector2(26, y + 10), 7.0, c)
		_txt(Vector2(42, y + 17), "%s   %s" % [al["nome"], txt], 18, Color.WHITE)
		draw_rect(Rect2(42, y + 24, 150, 7), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(42, y + 24, 150.0 * float(al["hp"]), 7), Color(0.95, 0.25, 0.22) if al["hp"] < 0.3 else c)
		y += ALTURA
		if perto and not al.get("some", false):
			_seta(al, c, tela)


func _txt(p: Vector2, s: String, tam: int, c: Color) -> void:
	draw_string_outline(fonte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0, 0, 0, 0.8))
	draw_string(fonte, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)


# fora da tela: a seta corre pela borda. Longe demais para ver o corpo: um losango no lugar dele
func _seta(al: Dictionary, c: Color, tela: Vector2) -> void:
	var main = on.main
	var cam: Camera3D = main.camera
	var w = main.world
	var p := Vector3(al["lugar"].x - w.ox, float(al["alto"]) + 1.6, al["lugar"].y - w.oz)
	var d: float = p.distance_to(main.player.global_position)
	var l: Vector3 = cam.global_transform.affine_inverse() * p
	var frente := l.z < -0.1
	var s: Vector2 = cam.unproject_position(p) if frente else Vector2.INF
	# a tela do jogo pode ser desenhada menor que a dos botões
	var vp := cam.get_viewport().get_visible_rect().size
	if frente:
		s = s / vp * tela
	var borda := Rect2(Vector2(70, 90), tela - Vector2(140, 170))
	if frente and borda.has_point(s):
		if d > 60.0:
			var q := s + Vector2(0, -26)
			draw_colored_polygon(PackedVector2Array([q + Vector2(0, -9), q + Vector2(8, 0), q + Vector2(0, 9), q + Vector2(-8, 0)]), c)
			if not (is_instance_valid(al["corpo"]) and al["corpo"].visible and d < 400.0):
				_txt(q + Vector2(14, 6), "%s  %s" % [al["nome"], longe(d)], 17, c)
		return
	var rumo := Vector2(l.x, -l.y)
	if not frente and absf(rumo.x) < 0.2:
		rumo.x = 0.2
	rumo = rumo.normalized() if rumo.length() > 0.01 else Vector2.DOWN
	var meio := tela * 0.5
	var ex := (borda.size.x * 0.5) / maxf(absf(rumo.x), 0.001)
	var ey := (borda.size.y * 0.5) / maxf(absf(rumo.y), 0.001)
	var e := borda.get_center() + rumo * minf(ex, ey)
	# não passa por cima da lista de aliados nem do objetivo
	if e.x < 270.0 and e.y < tela.y * 0.34 + ALTURA * on.aliados.size():
		e.x = 280.0
	if e.x > tela.x * 0.72 and e.y > tela.y * 0.42:
		e.y = tela.y * 0.42      # os botões ficam livres
	var n := rumo.orthogonal()
	draw_colored_polygon(PackedVector2Array([e + rumo * 20.0, e - rumo * 9.0 + n * 14.0, e - rumo * 3.0, e - rumo * 9.0 - n * 14.0]), Color(0, 0, 0, 0.6))
	draw_colored_polygon(PackedVector2Array([e + rumo * 16.0, e - rumo * 7.0 + n * 11.0, e - rumo * 2.0, e - rumo * 7.0 - n * 11.0]), c)
	var tx := longe(d)
	var lg := fonte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_txt(e - rumo * 30.0 + Vector2(-lg * 0.5, 6), tx, 16, Color.WHITE)
