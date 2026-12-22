extends Control
# Botão de jogo: disco escuro, aro colorido, ícone, custo e recarga.
var key := ""
var color := Color.WHITE
var icon: Texture2D
var caption := ""
var down := false
var ready_k := 1.0     # 0 a 1: recarga ou recurso disponível
var press_k := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(d: float) -> void:
	var goal := 1.0 if down else 0.0
	if absf(press_k - goal) > 0.01:
		press_k = lerpf(press_k, goal, 1.0 - exp(-22.0 * d))
		queue_redraw()


func set_down(v: bool) -> void:
	down = v
	queue_redraw()


func set_ready(k: float) -> void:
	if absf(k - ready_k) > 0.02 or (k >= 1.0) != (ready_k >= 1.0):
		ready_k = k
		queue_redraw()


func set_caption(t: String) -> void:
	if t != caption:
		caption = t
		queue_redraw()


func _draw() -> void:
	var r := size.x * 0.5 * (1.0 - 0.09 * press_k)
	var c := size * 0.5
	var on := ready_k >= 1.0
	draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.25))
	draw_circle(c, r, Color(0.06, 0.08, 0.16, 0.62).lerp(Color(color, 0.8), press_k))
	draw_arc(c, r - 2.5, 0, TAU, 40, Color(color, 0.35), 4.0, true)
	draw_arc(c, r - 2.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(ready_k, 0.0, 1.0), 40, color if on else color.darkened(0.35), 4.0, true)
	if icon:
		var s := r * 1.16
		draw_texture_rect(icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, 0.96 if on else 0.38))
	if caption != "":
		var f := get_theme_default_font()
		var w := f.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var p := Vector2(c.x - w * 0.5, size.y + 14)
		draw_string_outline(f, p, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 7, Color(0.03, 0.04, 0.09))
		draw_string(f, p, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
