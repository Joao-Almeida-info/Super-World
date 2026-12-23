extends Control
# Letra da música, acendendo palavra por palavra junto com a voz.
# cada palavra: [texto, começo, fim]
const W := [
	[["Não", 9.38, 9.55], ["para!", 9.58, 9.98], ["Não", 10.12, 10.30], ["para!", 10.32, 10.80]],
	[["Vira", 11.84, 12.20], ["a", 12.20, 12.28], ["noite,", 12.38, 12.84], ["rasga", 12.98, 13.32], ["o", 13.36, 13.42], ["vento!", 13.56, 13.88]],
	[["Dispara!", 13.98, 14.54], ["Dispara!", 15.16, 15.80]],
	[["Cem", 16.36, 16.64], ["por", 16.70, 16.96], ["hora,", 17.02, 17.42], ["mil", 17.54, 17.70], ["por", 17.76, 17.92], ["cento!", 18.00, 18.70]],
	[["Sobe!", 21.00, 21.50], ["Tá", 22.42, 22.54], ["subindo...", 22.56, 23.05]],
	[["Sobe!", 23.26, 23.55], ["Sobe!", 23.58, 23.82], ["Sobe!", 23.86, 24.30]],
	[["Três!", 25.50, 25.94], ["Dois!", 26.12, 26.54], ["Um!", 26.72, 27.20]],
	[["ES!", 27.86, 28.08], ["TRON!", 28.08, 28.32], ["DO!", 28.34, 28.68], ["Vou", 28.74, 28.88], ["além,", 28.92, 29.18], ["além,", 29.22, 29.46], ["além!", 29.50, 30.00]],
	[["ES!", 30.15, 30.37], ["TRON!", 30.37, 30.61], ["DO!", 30.63, 30.97], ["Vou", 31.03, 31.17], ["além,", 31.21, 31.47], ["além,", 31.51, 31.75], ["além!", 31.79, 32.29]],
	[["Quero", 32.39, 32.63], ["ver", 32.67, 32.77], ["quem", 32.81, 32.93], ["vai", 32.99, 33.21], ["me", 33.27, 33.39], ["parar!", 33.55, 34.61]],
	[["ES!", 34.72, 34.94], ["TRON!", 34.94, 35.17], ["DO!", 35.20, 35.54], ["Go!", 35.56, 35.82], ["Go!", 35.88, 36.32]],
	[["Sobe!", 43.85, 44.35], ["Tá", 45.27, 45.39], ["subindo...", 45.41, 45.90]],
	[["Sobe!", 46.11, 46.40], ["Sobe!", 46.43, 46.67], ["Sobe!", 46.71, 47.15]],
	[["Três!", 48.35, 48.79], ["Dois!", 48.97, 49.39], ["Um!", 49.57, 50.05]],
	[["ES!", 50.71, 50.93], ["TRON!", 50.93, 51.17], ["DO!", 51.19, 51.53], ["Vou", 51.59, 51.73], ["além,", 51.77, 52.03], ["além,", 52.07, 52.31], ["além!", 52.35, 52.85]],
	[["ES!", 53.00, 53.22], ["TRON!", 53.22, 53.46], ["DO!", 53.48, 53.82], ["Vou", 53.88, 54.02], ["além,", 54.06, 54.32], ["além,", 54.36, 54.60], ["além!", 54.64, 55.14]],
	[["Quero", 55.25, 55.49], ["ver", 55.53, 55.63], ["quem", 55.67, 55.79], ["vai", 55.85, 56.07], ["me", 56.13, 56.25], ["parar!", 56.41, 57.47]],
	[["ES!", 57.57, 57.79], ["TRON!", 57.79, 58.03], ["DO!", 58.05, 58.39], ["Go!", 58.41, 58.67], ["Go!", 58.73, 59.17], ["Go!", 59.87, 60.37]],
]
var t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var f := get_theme_default_font()
	for line in W:
		if t < line[0][1] - 0.12 or t > line[-1][2] + 0.45:
			continue
		if _next_starts(line):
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
	return i + 1 < W.size() and t >= W[i + 1][0][1] - 0.12
