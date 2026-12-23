extends Control
# Letra da música palavra por palavra e o nome de quem aparece.
# cada palavra: [texto, começo, fim]
const W := [
	[["Acordei", 14.90, 15.40], ["com", 15.46, 15.56], ["o", 15.58, 15.66], ["céu", 15.78, 16.22], ["chamando", 16.30, 16.98], ["por", 17.08, 17.24], ["mim", 17.30, 17.58]],
	[["Uma", 17.84, 17.96], ["estrada", 18.02, 18.46], ["de", 18.50, 18.54], ["estrelas", 18.58, 19.38], ["que", 19.44, 19.56], ["não", 19.62, 19.76], ["tem", 19.82, 20.10], ["fim", 20.20, 20.54]],
	[["Se", 20.88, 20.94], ["o", 20.98, 21.04], ["vento", 21.08, 21.32], ["é", 21.38, 21.48], ["forte,", 21.64, 22.00], ["eu", 22.04, 22.12], ["corro", 22.16, 22.42], ["contra", 22.52, 22.86], ["o", 22.92, 23.00], ["vento", 23.08, 23.48]],
	[["O", 23.54, 23.62], ["impossível", 23.68, 24.48], ["dura", 24.54, 25.06], ["só", 25.24, 25.44], ["um", 25.56, 25.74], ["momento!", 25.80, 26.50]],
	[["Escuto", 28.86, 29.42], ["o", 29.42, 29.96], ["seu", 30.14, 30.42], ["passo", 30.52, 31.00], ["junto", 31.06, 31.58], ["do", 31.62, 31.72], ["meu", 31.82, 32.68]],
	[["O", 33.08, 33.18], ["medo", 33.26, 33.90], ["bateu...", 33.96, 34.52], ["e", 35.94, 36.00], ["o", 36.04, 36.10], ["medo", 36.18, 36.78], ["correu!", 36.88, 37.44]],
	[["Vem!", 37.50, 38.10], ["Mais", 38.18, 38.54], ["alto", 38.58, 38.98], ["que", 39.06, 39.24], ["a", 39.32, 39.40], ["montanha!", 39.48, 40.32]],
	[["Vem!", 40.42, 41.00], ["Quem", 41.08, 41.32], ["sonha", 41.44, 41.92], ["nunca", 42.00, 42.46], ["se", 42.50, 42.58], ["acanha!", 42.62, 43.24]],
	[["Dentro", 44.00, 44.48], ["do", 44.52, 44.60], ["peito", 44.70, 44.90], ["explode", 44.94, 45.28], ["um", 45.32, 45.38], ["trovão", 45.42, 46.34]],
	[["Tum,", 46.54, 46.86], ["tum,", 47.28, 47.62], ["tum!", 48.00, 48.32], ["É", 48.42, 48.52], ["o", 48.56, 48.64], ["meu", 48.70, 48.84], ["coração!", 48.90, 49.70]],
	[["Vem!", 66.94, 67.42], ["Rasgando", 67.80, 68.24], ["o", 68.28, 68.38], ["infinito!", 68.44, 69.28]],
	[["Vem!", 69.82, 70.38], ["O", 70.74, 70.82], ["mundo", 70.90, 71.10], ["é", 71.14, 71.22], ["tão", 71.28, 71.58], ["bonito!", 71.64, 72.32]],
	[["E", 72.76, 72.94], ["se", 73.06, 73.16], ["eu", 73.26, 73.38], ["cair,", 73.46, 73.98], ["encosta", 74.02, 74.46], ["no", 74.50, 74.58], ["chão:", 74.70, 75.40]],
	[["Tum,", 75.62, 75.98], ["tum,", 76.36, 76.66], ["tum!", 77.08, 77.40], ["É", 77.50, 77.58], ["o", 77.62, 77.74], ["meu", 77.78, 77.96], ["coração!", 78.00, 79.20]],
]
var t := 0.0
var who := ""
var what := ""
var who_t := 0.0
var left := true


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func card(n: String, w: String, on_left := true) -> void:
	who = n
	what = w
	left = on_left
	who_t = t


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var f := get_theme_default_font()
	if who != "":
		_name(f)
	for line in W:
		if t < line[0][1] - 0.25 or t > line[-1][2] + 0.45:
			continue
		if t > line[-1][2] and _next_starts(line):
			continue
		var fs := 34
		var gap := 11.0
		var total := -gap
		for w in line:
			total += f.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap
		var x := (size.x - total) * 0.5
		for w in line:
			var wide := f.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var now: bool = t >= w[1] and t <= w[2] + 0.06
			var y := size.y - 30.0 - (7.0 * (1.0 - clampf((t - w[1]) / 0.18, 0.0, 1.0)) if now else 0.0)
			var c := Color(1.0, 0.85, 0.2) if t >= w[1] else Color(1, 1, 1, 0.92)
			draw_string_outline(f, Vector2(x, y), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(0.75, 0.2, 0.02) if t >= w[1] else Color(0.03, 0.04, 0.12))
			draw_string(f, Vector2(x, y), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if now else c)
			x += wide + gap


func _next_starts(line: Array) -> bool:
	var i := W.find(line)
	return i + 1 < W.size() and t >= W[i + 1][0][1] - 0.25


# nome gigante inclinado, entrando de lado
func _name(f: Font) -> void:
	var k := 1.0 - pow(1.0 - clampf((t - who_t) / 0.22, 0.0, 1.0), 3.0)
	var fs := 92
	var wide := f.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := (60.0 if left else size.x - maxf(wide, f.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x) - 120.0) + (1.0 - k) * (-500.0 if left else 500.0) + (t - who_t) * (9.0 if left else -9.0)
	var y := size.y - 170.0
	draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-0.16, 1), Vector2(x + 20.0, y)))
	draw_rect(Rect2(-40, 14, maxf(wide, f.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x) + 80, 42), Color(0.03, 0.04, 0.12, 0.88))
	draw_string_outline(f, Vector2.ZERO, who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 26, Color(0.03, 0.04, 0.12))
	draw_string_outline(f, Vector2.ZERO, who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(0.85, 0.25, 0.05))
	draw_string(f, Vector2.ZERO, who, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.75))
	draw_string(f, Vector2(0, 44), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.8, 0.3))
	draw_set_transform_matrix(Transform2D.IDENTITY)
