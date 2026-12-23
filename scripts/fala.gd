extends Label
# Texto de fala que tapa palavrão: "*palavra*" aparece com a primeira letra e um borrão quadriculado, com bipe.
signal bleep
var hidden_at: Array = []     # [começo, fim] de cada palavra tapada
var beeped := 0


func set_line(t: String) -> void:
	hidden_at.clear()
	beeped = 0
	var out := ""
	var from := -1
	for c in t:
		if c == "*":
			if from < 0:
				from = out.length()
			else:
				hidden_at.append([from + 1, out.length()])
				from = -1
		else:
			out += c
	text = out


func _process(_d: float) -> void:
	if not hidden_at.is_empty():
		queue_redraw()
		if beeped < hidden_at.size() and visible_characters_now() >= int(hidden_at[beeped][0]):
			beeped += 1
			bleep.emit()


func visible_characters_now() -> int:
	return int(visible_ratio * text.length() + 0.5)


func _draw() -> void:
	for h in hidden_at:
		var box := Rect2()
		for i in range(h[0], mini(h[1], visible_characters_now())):
			var r := get_character_bounds(i)
			box = r if box.size == Vector2.ZERO else box.merge(r)
		if box.size.x <= 0.0:
			continue
		box = box.grow_individual(1, -2, 2, -2)
		draw_rect(box, Color(0.42, 0.40, 0.42))
		# quadradinhos que tremem, como censura de TV
		var s := maxf(box.size.y / 5.0, 4.0)
		var tick := Time.get_ticks_msec() / 110
		var x := 0
		while x * s < box.size.x:
			for y in 5:
				var n := fposmod(sin(float(x * 37 + y * 91 + tick * 13)) * 4375.5, 1.0)
				var c := Rect2(box.position + Vector2(x, y) * s, Vector2(s, s)).intersection(box)
				draw_rect(c, Color(0.95, 0.80, 0.70).lerp(Color(0.25, 0.22, 0.28), n))
			x += 1
