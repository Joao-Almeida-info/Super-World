extends Control
# Plano do mapa: pequeno no canto (mini) ou tela cheia (arrasta, aproxima, escolhe destino).

const HudButton = preload("res://scripts/hud_button.gd")
var world
var main
var mini := true
var center := Vector2.ZERO
var span := 1800.0
var pedido := 0.0
var target := Vector2(INF, INF)
var tex: ImageTexture
var tex_center := Vector2(INF, INF)
var tex_span := 0.0
var tex_planet := -1
var task := -1
var result: Dictionary = {}
var lock := Mutex.new()
var dragged := 0.0
var pressing := false
var muda := false
var claro := false       # dentro da folha de luz


func _ready() -> void:
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE if mini else MOUSE_FILTER_STOP


# usada também para gerar a foto do mapa
static func render(w, c: Vector2, sp: float, px: int, py: int) -> Image:
	var img := Image.create(px, py, false, Image.FORMAT_RGB8)
	for y in py:
		for x in px:
			var ax := c.x + ((x + 0.5) / px - 0.5) * sp
			var ay := c.y + ((y + 0.5) / py - 0.5) * sp * py / px
			if sp > 150000.0:
				# média de 5 amostras: tira o granulado visto de longe
				var o := sp / px * 0.33
				var v: Color = w.map_color(ax, ay, true)
				for q in [Vector2(o, o * 0.4), Vector2(-o, -o * 0.4), Vector2(-o * 0.4, o), Vector2(o * 0.4, -o)]:
					v += w.map_color(ax + q.x, ay + q.y, true)
				img.set_pixel(x, y, v / 5.0)
			else:
				img.set_pixel(x, y, w.map_color(ax, ay))
	return img


func _job(c: Vector2, sp: float, px: int, py: int, pl: int) -> void:
	var img := render(world, c, sp, px, py)
	lock.lock()
	result = {"img": img, "c": c, "s": sp, "p": pl}
	lock.unlock()


func finish() -> void:
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
	result = {}
	tex = null
	tex_planet = -1


func _exit_tree() -> void:
	if not muda:
		finish()


func _process(_d: float) -> void:
	if not is_visible_in_tree():
		return
	if mini and main.player:
		center = world.to_abs(main.player.global_position)
		# só abre a escala quando a imagem nova chega: antes ficava um quadrado preto em volta
		var quer := 900.0 if main.player.velocity.length() < 40.0 else 3600.0
		if tex == null or tex_span >= quer * 1.4:
			span = quer
		pedido = quer
	lock.lock()
	var r := result
	result = {}
	lock.unlock()
	if not r.is_empty():
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		if r["p"] == world.planet:
			tex = ImageTexture.create_from_image(r["img"])
			tex_center = r["c"]
			tex_span = r["s"]
			tex_planet = r["p"]
	var grow := 1.5 if mini or claro else 1.0       # sobra em volta, para arrastar sem ver a beira
	var stale: bool = tex == null or tex_planet != world.planet or absf(tex_span - (pedido if mini and pedido > 0.0 else span) * grow) > 1.0
	if not stale:
		stale = tex_center.distance_to(center) > span * (0.2 if mini else 0.002)
	if stale and task < 0 and (not pressing or claro and tex_center.distance_to(center) > span * 0.12):
		var px := 96 if mini else (360 if span > 150000.0 or claro else 240)
		task = WorkerThreadPool.add_task(_job.bind(center, (pedido if mini and pedido > 0.0 else span) * grow, px, px if mini else int(px * size.y / size.x), world.planet))
	# o do canto muda devagar: quinze vezes por segundo o olho não nota, e perguntar todos os lugares em volta a cada quadro pesava
	pinta_t -= _d
	if not mini or pinta_t <= 0.0:
		pinta_t = 0.066
		parado_t += 1
		if mini and main.player:
			# parado, olhando para o mesmo lado e sem inimigo: o mapa é o mesmo desenho, só confere duas vezes por segundo
			var f: Vector3 = main.player.global_transform.basis.z
			var k := [center.snapped(Vector2.ONE * span / size.x), snappedf(atan2(f.x, f.z), 0.03), tex, span]
			if k == pinta_k and parado_t < 8 and not is_instance_valid(main.enemy):
				return
			pinta_k = k
			parado_t = 0
		queue_redraw()


var pinta_t := 0.0
var pinta_k: Array = []
var parado_t := 0
func _to_px(a: Vector2) -> Vector2:
	return size * 0.5 + (a - center) * size.x / span


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.14, 0.9))
	if tex:
		var w := tex_span * size.x / span
		var h := w * tex.get_height() / tex.get_width()
		draw_texture_rect(tex, Rect2(_to_px(tex_center) - Vector2(w, h) * 0.5, Vector2(w, h)), false)
	var font := get_theme_default_font()
	if main.player:
		var p := _to_px(world.to_abs(main.player.global_position))
		_dot(_to_px(world.spawn), Color(1.0, 0.85, 0.2), "Início" if not mini else "")
		_dot(_to_px(main.room_abs()), Color(1.0, 0.5, 0.15), "Sala de gravidade" if not mini and span < 9000.0 else "")
		if span < 16000.0:
			var cell: float = world.POI
			var a := Vector2i(int(floor((center.x - span * 0.5) / cell)), int(floor((center.y - span * 0.5) / cell)))
			var b := Vector2i(int(floor((center.x + span * 0.5) / cell)), int(floor((center.y + span * 0.5) / cell)))
			for cy in range(a.y, b.y + 1):
				for cx in range(a.x, b.x + 1):
					var pl: Dictionary = world.place(Vector2i(cx, cy))
					if not pl.is_empty() and not (mini and span > 1000.0 and not pl["kind"] in ["vila", "santuario"]) and not (mini and main.progress.cleared.has(pl["id"])):
						_place(_to_px(pl["pos"]), pl)
		if span < 9000.0:
			for m in main.places.marcos.wanted(world, center, minf(span * 0.75, 2600.0)):
				var known: bool = main.progress.n.has("v_" + m["id"])
				var q := _to_px(m["pos"])
				if not Rect2(Vector2.ZERO, size).has_point(q):
					continue
				if known:
					_dot(q, Color(0.72, 0.62, 1.0), main.places.marcos.nome(m["tipo"]) if not mini and span < 5000.0 else "")
				elif not mini or world.to_abs(main.player.global_position).distance_to(m["pos"]) < 700.0:
					draw_circle(q, 9.0, Color(0, 0, 0, 0.7))
					draw_string(font, q + Vector2(-5, 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.9, 0.5))
		var goal: Vector2 = main.goal_abs()
		if goal.x != INF:
			_star(_to_px(goal).clamp(Vector2(14, 14), size - Vector2(14, 14)))
		if target.x != INF:
			draw_line(p, _to_px(target), Color(1, 1, 1, 0.5), 2.0)
			_dot(_to_px(target), Color(0.3, 1.0, 0.6), "Destino" if not mini else "")
		if mini and is_instance_valid(main.enemy) and not main.enemy.dead:
			_dot(_to_px(world.to_abs(main.enemy.global_position)), Color(1.0, 0.15, 0.2), "")
		for id in main.online.aliados:
			var al: Dictionary = main.online.aliados[id]
			if al["planeta"] == world.planet:
				_dot(_to_px(al["lugar"]), main.online.cor(id), al["nome"] if not mini else "")
		var f: Vector3 = -main.player.global_transform.basis.z
		var d := Vector2(f.x, f.z).normalized()
		var s := Vector2(-d.y, d.x)
		var pts := PackedVector2Array([p + d * 12.0, p - d * 8.0 + s * 8.0, p - d * 3.0, p - d * 8.0 - s * 8.0])
		if Rect2(Vector2.ZERO, size).has_point(p) and d.length() > 0.5:
			draw_colored_polygon(pts, Color.WHITE)
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color.BLACK, 2.0)
	if not mini:
		var bar := size.x * 0.2
		var km := span * 0.2 / 1000.0
		draw_line(Vector2(20, size.y - 20), Vector2(20 + bar, size.y - 20), Color.WHITE, 4.0)
		draw_string_outline(font, Vector2(20, size.y - 30), "%s km" % (snappedf(km, 0.1) if km < 10.0 else roundf(km)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color.BLACK)
		draw_string(font, Vector2(20, size.y - 30), "%s km" % (snappedf(km, 0.1) if km < 10.0 else roundf(km)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		if task >= 0:
			draw_string(font, Vector2(size.x - 150, size.y - 20), "Desenhando...", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.95, 0.75, 0.3) if not claro else Color.WHITE, false, 4.0)


func _dot(p: Vector2, c: Color, text: String) -> void:
	p = p.clamp(Vector2(7, 7), size - Vector2(7, 7))
	if HudButton.folha:
		# tirados da mesma folha dos botões: todos os pontos vão num desenho só
		draw_texture_rect_region(HudButton.folha, Rect2(p - Vector2(7, 7), Vector2(14, 14)), Rect2(0, 0, HudButton.CEL, HudButton.CEL), Color.BLACK)
		draw_texture_rect_region(HudButton.folha, Rect2(p - Vector2(5, 5), Vector2(10, 10)), Rect2(0, 0, HudButton.CEL, HudButton.CEL), c)
	else:
		draw_circle(p, 7.0, Color.BLACK)
		draw_circle(p, 5.0, c)
	if text != "":
		var font := get_theme_default_font()
		draw_string_outline(font, p + Vector2(11, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color.BLACK)
		draw_string(font, p + Vector2(11, 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)


func zoom(f: float) -> void:
	span = clampf(span * f, 1200.0, world.HALF * 4.0)


func _gui_input(e: InputEvent) -> void:
	if mini:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		pressing = e.pressed
		if e.pressed:
			dragged = 0.0
		elif dragged < 14.0:
			target = (center + (e.position - size * 0.5) * span / size.x).clamp(Vector2.ONE * -world.HALF, Vector2.ONE * world.HALF)
	elif e is InputEventMouseMotion and pressing:
		dragged += e.relative.length()
		center -= e.relative * span / size.x
		center = center.clamp(Vector2.ONE * -world.HALF, Vector2.ONE * world.HALF)


func _place(q: Vector2, pl: Dictionary) -> void:
	if not Rect2(Vector2.ZERO, size).grow(-6.0).has_point(q):
		return
	var done: bool = main.progress.cleared.has(pl["id"])
	var c: Color = {"vila": Color(0.45, 0.85, 1.0), "acampamento": Color(1.0, 0.35, 0.3), "santuario": Color(1.0, 0.95, 0.6), "ruina": Color(0.75, 0.6, 1.0), "arena": Color(1.0, 0.55, 0.1)}[pl["kind"]]
	if done:
		c = Color(0.5, 0.5, 0.55)
	var r := 5.0 if mini else 9.0
	var pts: PackedVector2Array
	match pl["kind"]:
		"vila":
			pts = PackedVector2Array([q + Vector2(-r, r), q + Vector2(-r, -r * 0.2), q + Vector2(0, -r * 1.2), q + Vector2(r, -r * 0.2), q + Vector2(r, r)])
		"acampamento":
			pts = PackedVector2Array([q + Vector2(-r, r), q + Vector2(0, -r), q + Vector2(r, r)])
		"santuario":
			pts = PackedVector2Array([q + Vector2(0, -r * 1.3), q + Vector2(r * 0.7, 0), q + Vector2(0, r * 1.3), q + Vector2(-r * 0.7, 0)])
		"arena":
			for i in 6:
				pts.append(q + Vector2(cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * r)
		_:
			pts = PackedVector2Array([q + Vector2(-r, r), q + Vector2(-r, -r), q + Vector2(r * 0.4, -r), q + Vector2(r, r)])
	draw_colored_polygon(pts, c)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.BLACK, 2.0)
	if not mini and span < 9000.0:
		var font := get_theme_default_font()
		var nm: String = {"vila": "Vila", "acampamento": "Acampamento", "santuario": "Fonte de ki", "ruina": "Ruína", "arena": "Arena"}[pl["kind"]]
		draw_string_outline(font, q + Vector2(13, 6), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color.BLACK)
		draw_string(font, q + Vector2(13, 6), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)


func _star(q: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		pts.append(q + Vector2(cos(a), sin(a)) * ((9.0 if mini else 15.0) if i % 2 == 0 else (4.0 if mini else 6.5)))
	draw_colored_polygon(pts, Color(1.0, 0.85, 0.1))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.BLACK, 2.0)
