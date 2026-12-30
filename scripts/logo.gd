extends Control
# Logotipo: título inclinado com um mundo partido em cinco ao lado.
var k := 1.0   # 0 a 1, usado na entrada da abertura

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var f: Font = load("res://fontes/titulo.ttf")
	var c := Vector2(76, 76)
	var cols := [Color(0.35, 0.8, 0.4), Color(0.95, 0.45, 0.25), Color(0.75, 0.92, 1.0), Color(0.85, 0.5, 0.85), Color(0.5, 0.35, 0.75)]
	for i in 5:
		var a0 := TAU * i / 5.0 + t * 0.12
		var mid := a0 + TAU / 10.0
		var off := Vector2(cos(mid), sin(mid)) * (7.0 + 2.0 * sin(t * 1.4 + i) + (1.0 - k) * 60.0)
		var p := PackedVector2Array([c + off])
		for j in 9:
			var a := a0 + 0.06 + (TAU / 5.0 - 0.12) * j / 8.0
			p.append(c + off + Vector2(cos(a), sin(a)) * 56.0)
		draw_colored_polygon(p, Color(cols[i], k))
	draw_circle(c, 9.0 + sin(t * 3.0) * 1.5, Color(1.0, 0.95, 0.7, k))
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.16, 1), Vector2(168, 0)))
	for w in [["SUPER", 58.0, 54], ["WORLD", 126.0, 78]]:
		draw_string_outline(f, Vector2(0, w[1]), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[2], 22, Color(0.03, 0.04, 0.12, k))
		draw_string_outline(f, Vector2(0, w[1]), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[2], 10, Color(0.85, 0.3, 0.06, k))
		draw_string(f, Vector2(0, w[1]), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, w[2], Color(1.0, 0.88, 0.42, k))
