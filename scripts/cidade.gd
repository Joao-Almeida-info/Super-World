extends RefCounted
# A vila inteira numa malha só: casas de verdade, praça, feira, torre do relógio e tralha de gente morando.
# É montada numa tarefa à parte, para não engasgar o voo.
var st: SurfaceTool          # casca: parede, telhado, chão; vista de longe
var dt: SurfaceTool          # detalhe: some de longe e não faz sombra
var gl := SurfaceTool.new()
var parts: Array = []        # cinco pedaços: praça e quatro cantos, para a câmera só desenhar o que vê
var boxes: Array = []
var rocks: Array = []
var fires: Array = []
var trees: Array = []        # onde vai árvore de verdade
var rng := RandomNumberGenerator.new()
var wood := Color(0.44, 0.31, 0.22, 0.8)
var style := 0
var rock := Color(0.6, 0.6, 0.6)
var walls: Array = []
var roofs: Array = []
var trim := Color.WHITE

# parede, telhado, inclinação do telhado, neve/folha por cima
const LOOK := [
	{"w": [Color(0.94, 0.88, 0.76), Color(0.86, 0.74, 0.60), Color(0.78, 0.82, 0.84), Color(0.93, 0.80, 0.70)], "r": [Color(0.78, 0.30, 0.22), Color(0.26, 0.46, 0.66), Color(0.34, 0.56, 0.36), Color(0.80, 0.52, 0.22)], "h": 2.7, "top": null},
	{"w": [Color(0.90, 0.68, 0.48), Color(0.84, 0.56, 0.40), Color(0.94, 0.82, 0.64), Color(0.76, 0.48, 0.38)], "r": [Color(0.30, 0.52, 0.56), Color(0.66, 0.26, 0.22), Color(0.90, 0.70, 0.36), Color(0.46, 0.30, 0.42)], "h": 1.7, "top": null},
	{"w": [Color(0.62, 0.46, 0.36), Color(0.74, 0.60, 0.48), Color(0.56, 0.60, 0.68), Color(0.80, 0.78, 0.76)], "r": [Color(0.34, 0.40, 0.58), Color(0.52, 0.26, 0.28), Color(0.28, 0.46, 0.50), Color(0.44, 0.34, 0.52)], "h": 3.9, "top": Color(0.78, 0.82, 0.88, 1.0)},
	{"w": [Color(0.80, 0.76, 0.62), Color(0.66, 0.72, 0.60), Color(0.88, 0.80, 0.72), Color(0.60, 0.56, 0.50)], "r": [Color(0.72, 0.26, 0.40), Color(0.28, 0.56, 0.50), Color(0.60, 0.40, 0.66), Color(0.86, 0.56, 0.30)], "h": 3.2, "top": Color(0.34, 0.52, 0.28, 0.3)},
	{"w": [Color(0.46, 0.42, 0.54), Color(0.38, 0.36, 0.46), Color(0.58, 0.52, 0.60), Color(0.50, 0.40, 0.46)], "r": [Color(0.32, 0.18, 0.44), Color(0.50, 0.16, 0.26), Color(0.20, 0.24, 0.42), Color(0.40, 0.30, 0.50)], "h": 4.4, "top": null},
]


func _box(tool: SurfaceTool, c: Vector3, s: Vector3, col: Color, yaw := 0.0, tilt := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.LEFT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		# embaixo ninguém vê
		if f[0] == Vector3.DOWN and c.y - s.y * 0.5 < 0.4:
			continue
		var n: Vector3 = b * f[0]
		var q0: Vector3 = c + b * ((f[0] - f[1] - f[2]) * s * 0.5)
		var q1: Vector3 = c + b * ((f[0] - f[1] + f[2]) * s * 0.5)
		var q2: Vector3 = c + b * ((f[0] + f[1] + f[2]) * s * 0.5)
		var q3: Vector3 = c + b * ((f[0] + f[1] - f[2]) * s * 0.5)
		for v in [q0, q1, q2, q0, q2, q3]:
			tool.set_color(col)
			tool.set_normal(n)
			tool.set_uv(Vector2(v.x + v.z, v.y) * 0.12)
			tool.add_vertex(v)


func _tube(at: Vector3, y0: float, y1: float, r0: float, r1: float, col: Color, sides: int, tool: SurfaceTool = null) -> void:
	var g := tool if tool else st
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := [Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(a) * r1, y1, sin(a) * r1), Vector3(cos(b) * r1, y1, sin(b) * r1), Vector3(cos(b) * r0, y0, sin(b) * r0)]
		var m := (a + b) * 0.5
		var up := clampf((r0 - r1) / maxf(absf(y1 - y0), 0.02), -1.0, 30.0)
		var n := Vector3(cos(m), up, sin(m)).normalized()
		for t in [0, 2, 1, 0, 3, 2]:
			g.set_color(col)
			g.set_normal(n)
			g.set_uv(Vector2(i, p[t].y) * 0.2)
			g.add_vertex(at + p[t])


func _ball(at: Vector3, r: Vector3, col: Color, sides := 6, rows := 4, tool: SurfaceTool = null) -> void:
	var g := tool if tool else st
	for j in rows:
		for i in sides:
			var q: Array = []
			for e in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * e[0] / sides
				var b: float = PI * e[1] / rows
				q.append(Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)))
			for t in [0, 2, 1, 0, 3, 2]:   # do lado certo: antes via-se o avesso, escuro
				var d: Vector3 = q[t]
				g.set_color(col)
				g.set_normal(d)
				g.set_uv(Vector2(d.x, d.y))
				g.add_vertex(at + d * r)


func _tri(p: Array, col: Color, up := Vector3.UP, tool: SurfaceTool = null) -> void:
	var g := tool if tool else st
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	var o: Array = p
	if n.dot(up) < 0.0:
		n = -n
		o = [p[0], p[2], p[1]]
	for v in o:
		g.set_color(col)
		g.set_normal(n)
		g.set_uv(Vector2(v.x + v.z, v.y) * 0.16)
		g.add_vertex(v)


# telhado de duas águas com beiral, telhas em fileiras e cumeeira
func _roof(c: Vector3, w: float, h: float, d: float, col: Color, yaw: float, wall: Color, rows := 3) -> void:
	var b := Basis(Vector3.UP, yaw)
	var top = LOOK[style]["top"]
	for s in [-1.0, 1.0]:
		for i in rows:
			var t0 := float(i) / rows
			var t1 := float(i + 1) / rows
			var x0: float = lerpf(w * 0.5, 0.0, t0) * s
			var x1: float = lerpf(w * 0.5, 0.0, t1) * s
			var y0 := h * t0
			var y1 := h * t1
			var shade: Color = col.darkened(0.10 * (i % 2))
			if top != null and i >= rows - 2:
				shade = (top as Color).darkened(0.04 * (i % 2))
			var out := Vector3(s * h, w * 0.5, 0).normalized()
			var lift := out * 0.13
			var a := c + b * (Vector3(x0, y0, -d * 0.5) + lift)
			var a2 := c + b * (Vector3(x0, y0, d * 0.5) + lift)
			var e := c + b * (Vector3(x1, y1, -d * 0.5) + lift * 0.25)
			var e2 := c + b * (Vector3(x1, y1, d * 0.5) + lift * 0.25)
			_tri([a, a2, e2], shade, b * out)
			_tri([a, e2, e], shade, b * out)
			# degrau da telha
			var l := c + b * (Vector3(x0, y0, -d * 0.5) - out * 0.05)
			var l2 := c + b * (Vector3(x0, y0, d * 0.5) - out * 0.05)
			_tri([l, l2, a2], shade.darkened(0.25), b * Vector3(s, -0.4, 0))
			_tri([l, a2, a], shade.darkened(0.25), b * Vector3(s, -0.4, 0))
		# forro do beiral
		_tri([c + b * Vector3(w * 0.5 * s, -0.04, -d * 0.5), c + b * Vector3(w * 0.5 * s, -0.04, d * 0.5), c + b * Vector3(0, h - 0.1, d * 0.5)], wood.darkened(0.2), Vector3.DOWN)
		_tri([c + b * Vector3(w * 0.5 * s, -0.04, -d * 0.5), c + b * Vector3(0, h - 0.1, d * 0.5), c + b * Vector3(0, h - 0.1, -d * 0.5)], wood.darkened(0.2), Vector3.DOWN)
	_box(st, c + b * Vector3(0, h + 0.10, 0), Vector3(0.30, 0.22, d + 0.2), wood.darkened(0.15) if top == null else top, yaw)
	# triângulo da frente e de trás, com vigas
	for s in [-1.0, 1.0]:
		var z: float = s * (d * 0.5 - 0.62)
		_tri([c + b * Vector3(-w * 0.5 + 0.6, 0, z), c + b * Vector3(w * 0.5 - 0.6, 0, z), c + b * Vector3(0, h - 0.28, z)], wall, b * Vector3(0, 0, s))
		_box(st, c + b * Vector3(0, h * 0.42, z + s * 0.05), Vector3(0.18, h * 0.80, 0.12), wood, yaw)
		var ang := atan2(h, w * 0.5)
		for q in [-1.0, 1.0]:
			_box(st, c + b * Vector3(q * w * 0.25, h * 0.5 + 0.02, s * (d * 0.5 + 0.02)), Vector3(sqrt(w * w * 0.25 + h * h) + 0.1, 0.24, 0.14), wood, yaw, -ang * q)


func _window(at: Vector3, b: Basis, yaw: float, big := 1.0, flowers := false, lit := true) -> void:
	_box(gl if lit else st, at, Vector3(0.80 * big, 0.95, 0.10), Color(1.0, 0.86, 0.50) if lit else Color(0.24, 0.30, 0.42), yaw)
	for q in [[0.0, 0.52, 0.98, 0.10], [0.0, -0.52, 1.06, 0.12], [-0.45, 0.0, 0.10, 1.1], [0.45, 0.0, 0.10, 1.1], [0.0, 0.0, 0.06, 1.0], [0.0, 0.05, 0.86, 0.06]]:
		_box(dt, at + b * Vector3(q[0] * big, q[1], 0.05), Vector3(q[2] * (big if q[2] > 0.5 else 1.0), q[3], 0.10), wood, yaw)
	for s in [-1.0, 1.0]:
		_box(dt, at + b * Vector3(s * (0.45 * big + 0.27), 0, 0.03), Vector3(0.42, 1.05, 0.07), trim, yaw)
	if flowers:
		_box(dt, at + b * Vector3(0, -0.68, 0.22), Vector3(1.0 * big, 0.22, 0.32), wood.lightened(0.12), yaw)
		for i in 5:
			_ball(at + b * Vector3((-0.4 + i * 0.2) * big, -0.48, 0.24), Vector3(0.13, 0.13, 0.13), [Color(0.95, 0.35, 0.40), Color(1.0, 0.82, 0.30), Color(0.98, 0.98, 0.98)][i % 3], 4, 2, dt)


func house(at: Vector3, yaw: float, k: int, shop := "") -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	var w := 5.6 + (k % 3) * 0.9
	var d := 6.0 + (k % 2) * 1.4
	var two := k % 3 != 0
	var h := 5.6 if two else 3.2
	var wall: Color = walls[k % walls.size()]
	var roof: Color = roofs[(k * 3 + 1) % roofs.size()]
	trim = Color(roofs[(k * 3 + 2) % roofs.size()].lightened(0.05), 0.8)
	# alicerce de pedra
	_box(st, at + Vector3(0, 0.1, 0), Vector3(w + 0.35, 1.0, d + 0.35), rock.darkened(0.12), yaw)
	for i in 7:
		_box(dt, at + b * Vector3(-w * 0.5 + (i + 0.5) * w / 7.0, 0.22 + 0.2 * (i % 2), d * 0.5 + 0.2), Vector3(w / 7.0 - 0.08, 0.30, 0.10), rock.lightened(0.05 * (i % 3)), yaw)
	_box(st, at + Vector3(0, 1.9, 0), Vector3(w, 3.0, d), wall, yaw)
	if two:
		# o andar de cima avança sobre a rua
		_box(st, at + b * Vector3(0, 4.45, 0.25), Vector3(w + 0.5, 2.4, d + 0.5), wall.lightened(0.05), yaw)
		_box(st, at + b * Vector3(0, 3.25, 0.25), Vector3(w + 0.66, 0.24, d + 0.66), wood, yaw)
	var zf := d * 0.5 + (0.5 if two else 0.0)
	# vigas aparentes
	var hw := w + (0.5 if two else 0.0)
	for sx in [-1.0, 1.0]:
		_box(st, at + b * Vector3(sx * w * 0.5, 1.8, d * 0.5), Vector3(0.24, 3.0, 0.24), wood, yaw)
		_box(st, at + b * Vector3(sx * w * 0.5, 1.8, -d * 0.5), Vector3(0.24, 3.0, 0.24), wood, yaw)
		if two:
			_box(st, at + b * Vector3(sx * hw * 0.5, 4.45, zf), Vector3(0.22, 2.4, 0.22), wood, yaw)
			_box(dt, at + b * Vector3(sx * hw * 0.34, 3.85, zf + 0.02), Vector3(0.14, 1.6, 0.08), wood, yaw, sx * 0.75)
			_box(dt, at + b * Vector3(sx * w * 0.42, 3.0, d * 0.5 + 0.28), Vector3(0.16, 0.75, 0.16), wood, yaw)
	_box(st, at + b * Vector3(0, h - 0.06, zf), Vector3(hw + 0.1, 0.22, 0.2), wood, yaw)
	# porta com degrau, moldura, maçaneta e toldo
	var dx := -w * 0.18 if k % 2 == 0 else w * 0.16
	_box(st, at + b * Vector3(dx, 0.22, d * 0.5 + 0.55), Vector3(1.9, 0.44, 0.9), rock.lightened(0.14), yaw)
	_box(st, at + b * Vector3(dx, 0.10, d * 0.5 + 1.15), Vector3(2.2, 0.22, 0.6), rock.lightened(0.08), yaw)
	_box(st, at + b * Vector3(dx, 1.55, d * 0.5 + 0.05), Vector3(1.55, 2.5, 0.14), wood.darkened(0.2), yaw)
	_box(st, at + b * Vector3(dx, 1.50, d * 0.5 + 0.12), Vector3(1.2, 2.2, 0.10), trim, yaw)
	for q in 3:
		_box(dt, at + b * Vector3(dx - 0.4 + q * 0.4, 1.50, d * 0.5 + 0.18), Vector3(0.05, 2.1, 0.03), trim.darkened(0.3), yaw)
	_ball(at + b * Vector3(dx + 0.42, 1.4, d * 0.5 + 0.24), Vector3(0.07, 0.07, 0.07), Color(0.95, 0.80, 0.35), 4, 2, dt)
	# lampião do lado da porta
	_box(dt, at + b * Vector3(dx + 1.05, 2.35, d * 0.5 + 0.25), Vector3(0.06, 0.06, 0.5), Color(0.18, 0.16, 0.20), yaw)
	_box(gl, at + b * Vector3(dx + 1.05, 2.15, d * 0.5 + 0.45), Vector3(0.22, 0.30, 0.22), Color(1.0, 0.78, 0.38), yaw)
	var wx := w * 0.24 if dx < 0.0 else -w * 0.26
	if shop == "":
		_window(at + b * Vector3(wx, 1.95, d * 0.5 + 0.06), b, yaw, 1.15, true, true)
	else:
		_stall_front(at + b * Vector3(wx, 0, d * 0.5), b, yaw, shop)
	if two:
		for sx in [-1.0, 1.0]:
			_window(at + b * Vector3(sx * hw * 0.24, 4.65, zf + 0.06), b, yaw, 1.0, (k + int(sx)) % 2 == 0, k % 4 != 1)
	# janelas dos lados e de trás
	for sx in [-1.0, 1.0]:
		var bs := b * Basis(Vector3.UP, sx * PI * 0.5)
		_window(at + b * Vector3(sx * (w * 0.5 + 0.05), 1.95, -d * 0.12), bs, yaw + sx * PI * 0.5, 1.0, false, (k + int(sx)) % 3 == 0)
	_window(at + b * Vector3(0, 1.95, -d * 0.5 - 0.05), b * Basis(Vector3.UP, PI), yaw + PI, 1.0, false, false)
	# telhado, chaminé com fumaça escura no topo, água-furtada
	var rh: float = LOOK[style]["h"]
	_roof(at + b * Vector3(0, h, zf - d * 0.5) if two else at + Vector3(0, h + 0.2, 0), hw + 1.5, rh, d + 1.9, roof, yaw, wall.lightened(0.06))
	_box(st, at + b * Vector3(-w * 0.28, h + rh * 0.62, -d * 0.24), Vector3(0.85, rh + 0.8, 0.85), rock.darkened(0.05), yaw)
	_box(st, at + b * Vector3(-w * 0.28, h + rh * 1.12 + 0.3, -d * 0.24), Vector3(1.05, 0.24, 1.05), rock.lightened(0.12), yaw)
	_box(st, at + b * Vector3(-w * 0.28, h + rh * 1.12 + 0.46, -d * 0.24), Vector3(0.6, 0.14, 0.6), Color(0.12, 0.10, 0.12), yaw)
	if k % 4 == 2:
		_window(at + b * Vector3(0, h + rh * 0.36, zf + 0.42), b, yaw, 0.8, false, true)
	boxes.append([at + b * Vector3(0, h * 0.5, 0.1), Vector3(hw, h, d + 0.4), yaw])
	boxes.append([at + Vector3(0, h + rh * 0.35, 0), Vector3(w * 0.6, rh * 0.7, d), yaw])
	# a tralha de quem mora ali
	match k % 5:
		0:
			_barrel(at + b * Vector3(w * 0.5 + 0.6, 0, d * 0.35))
			_barrel(at + b * Vector3(w * 0.5 + 0.7, 0, d * 0.12), 0.8)
		1:
			# lenha empilhada
			for r in 3:
				for q in 5 - r:
					_box(dt, at + b * Vector3(-w * 0.5 - 0.65, 0.18 + r * 0.28, -0.7 + q * 0.32 + r * 0.16), Vector3(0.95, 0.24, 0.26), wood.lightened(0.18 + 0.06 * (q % 2)), yaw)
		2:
			_crate(at + b * Vector3(w * 0.5 + 0.7, 0, d * 0.3), yaw + 0.2)
			_crate(at + b * Vector3(w * 0.5 + 0.8, 0.8, d * 0.3), yaw + 0.6, 0.6)
		3:
			# vasos
			for q in 3:
				_pot(at + b * Vector3(dx - 1.3 - q * 0.62, 0, d * 0.5 + 0.55), 0.8 + 0.2 * (q % 2), q)
		4:
			bench(at + b * Vector3(wx, 0, d * 0.5 + 0.7), yaw)


# a casa da guilda: placa larga em cima da porta e o punho de ferro pendurado para a rua
var guilda: Array = []
func _placa_guilda(at: Vector3, yaw: float, k: int) -> Array:
	var b := Basis(Vector3.UP, yaw)
	var w := 5.6 + (k % 3) * 0.9
	var d := 6.0 + (k % 2) * 1.4
	var dx := -w * 0.18 if k % 2 == 0 else w * 0.16
	var f := d * 0.5
	_box(st, at + b * Vector3(dx, 3.02, f + 0.62), Vector3(2.7, 0.62, 0.10), wood.darkened(0.25), yaw)
	_box(st, at + b * Vector3(dx, 3.02, f + 0.68), Vector3(2.5, 0.46, 0.06), Color(0.72, 0.18, 0.14, 0.8), yaw)
	# espadas não: três moedas e um punho
	for q in [-0.85, 0.0, 0.85]:
		_ball(at + b * Vector3(dx + q, 3.02, f + 0.73), Vector3(0.15, 0.15, 0.04), Color(0.95, 0.78, 0.32), 8, 4)
	_box(st, at + b * Vector3(dx + 1.75, 3.55, f + 0.9), Vector3(0.07, 0.07, 1.5), Color(0.16, 0.14, 0.17), yaw)
	_box(st, at + b * Vector3(dx + 1.75, 2.85, f + 1.25), Vector3(0.10, 0.80, 0.74), wood.lightened(0.18), yaw)
	_box(st, at + b * Vector3(dx + 1.75, 2.86, f + 1.25), Vector3(0.16, 0.32, 0.36), Color(0.20, 0.19, 0.23), yaw)
	for q in 4:
		_box(st, at + b * Vector3(dx + 1.75, 3.05, f + 1.115 + q * 0.09), Vector3(0.17, 0.12, 0.075), Color(0.27, 0.26, 0.30), yaw)
	# a luz de dentro vaza por baixo da porta
	_box(gl, at + b * Vector3(dx, 0.46, f + 0.30), Vector3(1.15, 0.05, 0.22), Color(1.0, 0.76, 0.36), yaw)
	return [at + b * Vector3(dx, 0, f + 1.9), yaw]


func _stall_front(at: Vector3, b: Basis, yaw: float, shop: String) -> void:
	_box(dt, at + b * Vector3(0, 0.95, 0.35), Vector3(2.2, 0.14, 0.8), wood.lightened(0.15), yaw)
	_box(dt, at + b * Vector3(0, 0.5, 0.35), Vector3(2.0, 0.9, 0.6), wood, yaw)
	_box(gl, at + b * Vector3(0, 1.75, 0.04), Vector3(2.0, 1.2, 0.1), Color(1.0, 0.86, 0.50), yaw)
	for i in 6:
		_box(dt, at + b * Vector3(-1.05 + i * 0.42, 2.55, 0.62), Vector3(0.42, 0.08, 1.35), trim if i % 2 == 0 else Color(0.97, 0.94, 0.88), yaw)
	var c: Array = {"pao": [Color(0.88, 0.62, 0.30), Color(0.80, 0.50, 0.22)], "fruta": [Color(0.90, 0.28, 0.22), Color(0.98, 0.74, 0.22), Color(0.45, 0.72, 0.30)], "peixe": [Color(0.58, 0.72, 0.84), Color(0.72, 0.80, 0.88)], "pocao": [Color(0.55, 0.35, 0.85), Color(0.30, 0.78, 0.72), Color(0.95, 0.45, 0.60)]}[shop]
	for i in 7:
		_ball(at + b * Vector3(-0.85 + i * 0.28, 1.12, 0.30 + 0.16 * (i % 2)), Vector3(0.17, 0.11 if shop != "pocao" else 0.20, 0.13), c[i % c.size()], 5, 3, dt)
	# placa pendurada
	_box(dt, at + b * Vector3(1.55, 3.0, 0.75), Vector3(0.08, 0.08, 1.3), Color(0.18, 0.16, 0.20), yaw)
	_box(dt, at + b * Vector3(1.55, 2.45, 0.95), Vector3(0.08, 0.75, 0.85), wood.lightened(0.25), yaw)
	_ball(at + b * Vector3(1.55, 2.45, 0.95), Vector3(0.10, 0.22, 0.26), c[0], 6, 4, dt)


func _barrel(at: Vector3, k := 1.0) -> void:
	_go(at)
	_tube(at, 0.0, 0.5 * k, 0.34 * k, 0.43 * k, wood.lightened(0.14), 8, dt)
	_tube(at, 0.5 * k, 1.0 * k, 0.43 * k, 0.34 * k, wood.lightened(0.14), 8, dt)
	_tube(at, 1.0 * k, 1.01 * k, 0.34 * k, 0.0, wood.lightened(0.28), 8, dt)
	for y in [0.22, 0.74]:
		_tube(at, y * k, (y + 0.08) * k, 0.425 * k, 0.43 * k, Color(0.30, 0.30, 0.36), 8, dt)
	boxes.append([at + Vector3(0, 0.5 * k, 0), Vector3(0.75, 1.0, 0.75) * k, 0.0])


func _crate(at: Vector3, yaw: float, k := 0.8) -> void:
	_go(at)
	_box(dt, at + Vector3(0, k * 0.5, 0), Vector3(k, k, k), wood.lightened(0.24), yaw)
	for y in [0.08, 0.92]:
		_box(dt, at + Vector3(0, k * y, 0), Vector3(k * 1.06, k * 0.13, k * 1.06), wood.lightened(0.05), yaw)
	boxes.append([at + Vector3(0, k * 0.5, 0), Vector3(k, k, k), yaw])


func _pot(at: Vector3, k: float, i: int) -> void:
	_go(at)
	_tube(at, 0.0, 0.42 * k, 0.18 * k, 0.28 * k, Color(0.78, 0.44, 0.30), 7, dt)
	_ball(at + Vector3(0, 0.66 * k, 0), Vector3(0.32, 0.34, 0.32) * k, Color(0.34, 0.58, 0.28, 0.3), 8, 6, dt)
	for q in 4:
		_ball(at + Vector3(cos(q * 1.6) * 0.24 * k, (0.74 + 0.06 * (q % 2)) * k, sin(q * 1.6) * 0.24 * k), Vector3.ONE * 0.09 * k, [Color(0.95, 0.40, 0.50), Color(1.0, 0.84, 0.35), Color(0.70, 0.55, 0.95)][i % 3], 5, 3, dt)


func bench(at: Vector3, yaw: float) -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	_box(dt, at + Vector3(0, 0.46, 0), Vector3(1.8, 0.09, 0.48), wood.lightened(0.18), yaw)
	_box(dt, at + b * Vector3(0, 0.82, -0.22), Vector3(1.8, 0.34, 0.07), wood.lightened(0.14), yaw)
	for s in [-1.0, 1.0]:
		_box(dt, at + b * Vector3(s * 0.75, 0.42, -0.04), Vector3(0.10, 0.86, 0.46), wood.darkened(0.1), yaw)
	boxes.append([at + Vector3(0, 0.35, 0), Vector3(1.8, 0.7, 0.5), yaw])


func lamp(at: Vector3, yaw: float) -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	var iron := Color(0.20, 0.19, 0.25)
	_tube(at, 0.0, 0.35, 0.26, 0.16, iron, 7, dt)
	_tube(at, 0.35, 4.6, 0.07, 0.06, iron, 6, dt)
	_box(dt, at + b * Vector3(0, 4.35, 0), Vector3(1.3, 0.07, 0.07), iron, yaw)
	for s in [-1.0, 1.0]:
		_box(gl, at + b * Vector3(s * 0.58, 4.02, 0), Vector3(0.28, 0.36, 0.28), Color(1.0, 0.80, 0.42), yaw)
		_tube(at + b * Vector3(s * 0.58, 0, 0), 4.20, 4.40, 0.26, 0.04, iron, 6, dt)
	boxes.append([at + Vector3(0, 2.3, 0), Vector3(0.3, 4.6, 0.3), yaw])


func _fence(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var n := maxi(1, int(d.length() / 1.5))
	var yaw := atan2(-d.z, d.x)
	for i in n + 1:
		_box(dt, a + d * (float(i) / n) + Vector3(0, 0.5, 0), Vector3(0.12, 1.0, 0.12), wood.lightened(0.2), yaw)
	for y in [0.42, 0.80]:
		_box(dt, (a + b) * 0.5 + Vector3(0, y, 0), Vector3(d.length(), 0.09, 0.06), wood.lightened(0.28), yaw)


func _garden(at: Vector3, yaw: float) -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	for r in 4:
		_box(dt, at + b * Vector3(0, 0.08, -1.8 + r * 1.2), Vector3(5.0, 0.20, 0.7), Color(0.36, 0.24, 0.17, 0.4), yaw)
		for i in 7:
			var p := at + b * Vector3(-2.1 + i * 0.7, 0.18, -1.8 + r * 1.2)
			if r % 2 == 0:
				_ball(p + Vector3(0, 0.10, 0), Vector3(0.24, 0.20, 0.24), Color(0.44, 0.66, 0.30, 0.3).darkened(0.08 * (i % 2)), 6, 3, dt)
			else:
				_tube(p, 0.0, 0.62, 0.10, 0.02, Color(0.30, 0.60, 0.28), 4, dt)
				_ball(p + Vector3(0.08, 0.30, 0.05), Vector3.ONE * 0.09, Color(0.92, 0.30, 0.22), 5, 3, dt)
	for q in [[-3.0, -2.6, 3.0, -2.6], [3.0, -2.6, 3.0, 2.6], [-3.0, 2.6, -3.0, -2.6]]:
		_fence(at + b * Vector3(q[0], 0, q[1]), at + b * Vector3(q[2], 0, q[3]))


func _cart(at: Vector3, yaw: float) -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	_box(dt, at + Vector3(0, 0.95, 0), Vector3(2.6, 0.12, 1.4), wood.lightened(0.2), yaw)
	for s in [-1.0, 1.0]:
		_box(dt, at + b * Vector3(0, 1.22, s * 0.68), Vector3(2.6, 0.45, 0.08), wood.lightened(0.12), yaw)
		_box(dt, at + b * Vector3(1.9, 0.86, s * 0.45), Vector3(1.6, 0.09, 0.09), wood, yaw, -0.12)
		for i in 10:
			var a := TAU * i / 10.0
			_box(dt, at + b * Vector3(-0.2 + cos(a) * 0.58, 0.62 + sin(a) * 0.58, s * 0.82), Vector3(0.40, 0.10, 0.10), wood.darkened(0.15), yaw, a + PI * 0.5)
			if i % 2 == 0:
				_box(dt, at + b * Vector3(-0.2 + cos(a) * 0.28, 0.62 + sin(a) * 0.28, s * 0.82), Vector3(0.55, 0.06, 0.06), wood.lightened(0.05), yaw, a)
	for i in 5:
		_ball(at + b * Vector3(-0.9 + i * 0.42, 1.28, 0.22 * (i % 2 * 2 - 1)), Vector3(0.36, 0.30, 0.36), Color(0.92, 0.80, 0.42).darkened(0.05 * (i % 2)), 6, 3, dt)
	boxes.append([at + Vector3(0, 0.8, 0), Vector3(2.7, 1.5, 1.7), yaw])


# varal com roupa entre dois postes
func _laundry(a: Vector3, b: Vector3) -> void:
	_go((a + b) * 0.5)
	var d := b - a
	var yaw := atan2(-d.z, d.x)
	for p in [a, b]:
		_box(dt, p + Vector3(0, 1.2, 0), Vector3(0.12, 2.4, 0.12), wood, yaw)
	_box(dt, (a + b) * 0.5 + Vector3(0, 2.25, 0), Vector3(d.length(), 0.03, 0.03), Color(0.92, 0.90, 0.84), yaw)
	var n := int(d.length() / 0.95)
	for i in n:
		var p := a + d * ((i + 0.6) / (n + 0.4))
		var h := 0.7 + 0.35 * (i * 3 % 3)
		_box(dt, p + Vector3(0, 2.22 - h * 0.5, 0), Vector3(0.62, h, 0.04), [Color(0.95, 0.95, 0.98), Color(0.88, 0.36, 0.34), Color(0.40, 0.58, 0.82), Color(0.98, 0.82, 0.42), Color(0.55, 0.78, 0.55)][i % 5], yaw, 0.05 * (i % 2 * 2 - 1))


# bandeirinhas de festa de um poste ao outro
func _flags(a: Vector3, b: Vector3, sag := 1.0) -> void:
	_go((a + b) * 0.5)
	var n := maxi(6, int(a.distance_to(b) / 0.85))
	var last := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) - Vector3(0, 4.0 * sag * t * (1.0 - t), 0)
		var d := (p - last).normalized()
		var c: Color = [Color(0.92, 0.30, 0.28), Color(1.0, 0.82, 0.30), Color(0.32, 0.62, 0.88), Color(0.45, 0.75, 0.42)][i % 4]
		var m := (p + last) * 0.5
		var side := d.cross(Vector3.UP).normalized()
		for s in [1.0, -1.0]:
			_tri([last, p, m - Vector3(0, 0.55, 0)], c, side * s, dt)
		last = p


# torre do relógio: dá para ver a vila de longe
func tower(at: Vector3, yaw: float) -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	var w: Color = walls[1]
	_box(st, at + Vector3(0, 0.5, 0), Vector3(5.6, 2.0, 5.6), rock.darkened(0.1), yaw)
	_box(st, at + Vector3(0, 6.5, 0), Vector3(4.4, 12.0, 4.4), w, yaw)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(st, at + b * Vector3(sx * 2.2, 6.5, sz * 2.2), Vector3(0.45, 12.0, 0.45), wood, yaw)
	for y in [4.6, 8.4, 12.4]:
		_box(st, at + Vector3(0, y, 0), Vector3(4.9, 0.35, 4.9), wood, yaw)
	for i in 4:
		var bb := b * Basis(Vector3.UP, i * PI * 0.5)
		var yy := yaw + i * PI * 0.5
		_box(gl, at + bb * Vector3(0, 10.4, 2.24), Vector3(2.2, 2.2, 0.10), Color(1.0, 0.93, 0.70), yy)
		for q in 12:
			var a := TAU * q / 12.0
			_box(st, at + bb * Vector3(cos(a) * 0.95, 10.4 + sin(a) * 0.95, 2.32), Vector3(0.22, 0.09, 0.05), Color(0.20, 0.15, 0.18), yy, a)
		_box(st, at + bb * Vector3(0.0, 10.75, 2.35), Vector3(0.10, 0.8, 0.05), Color(0.20, 0.15, 0.18), yy)
		_box(st, at + bb * Vector3(0.28, 10.4, 2.35), Vector3(0.6, 0.10, 0.05), Color(0.20, 0.15, 0.18), yy)
		for s in [-1.0, 1.0]:
			_box(st, at + bb * Vector3(s * 1.9, 14.0, 1.9), Vector3(0.4, 3.0, 0.4), wood, yy)
		if i != 0:
			_window(at + bb * Vector3(0, 6.4, 2.24), bb, yy, 1.0, false, i == 2)
	_box(st, at + b * Vector3(0, 1.9, 2.25), Vector3(1.5, 2.8, 0.2), wood.darkened(0.15), yaw)
	_tube(at, 13.2, 14.6, 0.95, 0.62, Color(0.72, 0.56, 0.24), 10)
	_tube(at, 14.6, 15.0, 0.62, 0.1, Color(0.72, 0.56, 0.24), 10)
	var c: Color = roofs[1]
	_tube(at, 15.4, 16.6, 4.3, 2.9, c, 4)
	_tube(at, 16.6, 21.5, 2.9, 0.12, c.lightened(0.06), 4)
	_tube(at, 21.5, 23.4, 0.06, 0.05, Color(0.2, 0.18, 0.2), 5)
	_ball(at + Vector3(0, 23.4, 0), Vector3.ONE * 0.28, Color(0.95, 0.80, 0.35), 6, 4)
	boxes.append([at + Vector3(0, 6.3, 0), Vector3(4.8, 12.6, 4.8), yaw])
	boxes.append([at + Vector3(0, 17.0, 0), Vector3(3.6, 4.0, 3.6), yaw])


# moinho de vento (as pás ficam paradas: o vento daqui é preguiçoso)
func mill(at: Vector3, yaw: float) -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	_tube(at, -0.5, 1.0, 3.6, 3.4, rock, 10)
	_tube(at, 1.0, 9.0, 3.3, 2.2, walls[0], 10)
	for y in [3.6, 6.6]:
		_tube(at, y, y + 0.3, 3.3 - (y - 1.0) * 0.138 + 0.08, 3.3 - (y - 0.7) * 0.138 + 0.08, wood, 10)
	_tube(at, 9.0, 9.4, 2.8, 2.7, wood, 10)
	_tube(at, 9.4, 12.2, 2.7, 0.1, roofs[0], 10)
	_box(st, at + b * Vector3(0, 1.4, 3.15), Vector3(1.3, 2.4, 0.3), wood.darkened(0.2), yaw)
	_window(at + b * Vector3(0, 5.2, 2.80), b, yaw, 0.8, false, true)
	var hub := at + b * Vector3(0, 8.6, 3.0)
	_ball(hub, Vector3(0.4, 0.4, 0.5), wood.darkened(0.2), 7, 4)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var dir := Vector3(cos(a), sin(a), 0)
		_box(st, hub + b * (dir * 3.0), Vector3(6.0, 0.18, 0.14), wood, yaw, a)
		var side := Vector3(-sin(a), cos(a), 0)
		_box(st, hub + b * (dir * 3.6 + side * 0.65), Vector3(4.4, 1.15, 0.05), Color(0.96, 0.93, 0.86), yaw, a)
		for q in 5:
			_box(st, hub + b * (dir * (1.6 + q) + side * 0.62 + Vector3(0, 0, 0.05)), Vector3(0.07, 1.2, 0.05), wood.lightened(0.1), yaw, a)
	boxes.append([at + Vector3(0, 5.0, 0), Vector3(5.2, 10.0, 5.2), yaw])


# poço com roldana
func well(at: Vector3) -> void:
	_tube(at, 0.0, 0.95, 1.55, 1.5, rock.lightened(0.10), 12)
	_tube(at, 0.95, 1.10, 1.72, 1.72, rock.lightened(0.22), 12)
	_tube(at, 1.10, 1.101, 1.72, 1.20, rock.lightened(0.26), 12)
	_tube(at, 0.60, 0.601, 1.45, 0.0, Color(0.22, 0.42, 0.60), 12)
	for s in [-1.0, 1.0]:
		_box(st, at + Vector3(s * 1.45, 1.75, 0), Vector3(0.2, 2.6, 0.2), wood)
	_box(st, at + Vector3(0, 2.35, 0), Vector3(3.0, 0.16, 0.16), wood.lightened(0.1))
	_box(st, at + Vector3(0.2, 1.75, 0), Vector3(0.03, 1.2, 0.03), Color(0.85, 0.80, 0.66))
	_tube(at + Vector3(0.2, 0, 0), 1.05, 1.35, 0.16, 0.20, wood.lightened(0.2), 7)
	_roof(at + Vector3(0, 3.0, 0), 3.0, 1.1, 3.6, roofs[0], PI * 0.5, walls[0], 2)
	boxes.append([at + Vector3(0, 0.6, 0), Vector3(2.9, 1.2, 2.9), 0.0])


# banca de feira com toldo listrado
func market(at: Vector3, yaw: float, i: int) -> void:
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	_box(st, at + Vector3(0, 0.55, 0), Vector3(2.8, 1.1, 1.3), wood.lightened(0.05), yaw)
	_box(st, at + b * Vector3(0, 1.12, 0.05), Vector3(3.0, 0.10, 1.5), wood.lightened(0.2), yaw)
	for sx in [-1.4, 1.4]:
		for sz in [-0.7, 0.75]:
			_box(st, at + b * Vector3(sx, 1.3, sz), Vector3(0.11, 2.6 if sz < 0.0 else 2.2, 0.11), wood, yaw)
	var c: Color = roofs[i % roofs.size()]
	for q in 8:
		var p := at + b * Vector3(-1.4 + q * 0.4, 2.52, 0.05)
		var x := b * Vector3(0.2, 0, 0)
		var up := b * Vector3(0, 0.22, -0.95)
		var dn := b * Vector3(0, -0.34, 1.05)
		var cc: Color = c.lightened(0.08) if q % 2 == 0 else Color(0.98, 0.95, 0.88)
		for s in [Vector3.UP, Vector3.DOWN]:
			_tri([p - x + up, p + x + up, p + x + dn], cc, s)
			_tri([p - x + up, p + x + dn, p - x + dn], cc, s)
			_tri([p - x + dn, p + x + dn, p + dn - Vector3(0, 0.28, 0)], cc, b * Vector3(0, 0, s.y))
	var goods: Array = [[Color(0.90, 0.28, 0.22), Color(0.98, 0.74, 0.22)], [Color(0.55, 0.78, 0.34), Color(0.94, 0.55, 0.20)], [Color(0.86, 0.60, 0.30), Color(0.76, 0.48, 0.22)]][i % 3]
	for t in 3:
		_box(st, at + b * Vector3(-0.95 + t * 0.95, 1.24, 0.2), Vector3(0.82, 0.16, 0.9), wood.lightened(0.32), yaw)
		for q in 9:
			_ball(at + b * Vector3(-1.2 + t * 0.95 + (q % 3) * 0.25, 1.38 + 0.05 * (q / 3), -0.05 + (q / 3) * 0.25), Vector3.ONE * 0.13, goods[t % 2].darkened(0.06 * (q % 2)), 4, 2, dt)
	boxes.append([at + Vector3(0, 0.6, 0), Vector3(2.9, 1.2, 1.4), yaw])


func hay(at: Vector3) -> void:
	_go(at)
	_tube(at, 0.0, 0.9, 1.3, 1.25, Color(0.74, 0.60, 0.32, 0.3), 12)
	_tube(at, 0.9, 2.2, 1.25, 0.1, Color(0.78, 0.65, 0.36, 0.3), 12)
	boxes.append([at + Vector3(0, 0.8, 0), Vector3(2.0, 1.6, 2.0), 0.0])


# árvore de praça, com canteiro
func plaza_tree(at: Vector3) -> void:
	_go(at)
	_tube(at, 0.0, 0.45, 1.5, 1.45, rock.lightened(0.12), 8)
	_tube(at, 0.45, 0.46, 1.45, 0.0, Color(0.36, 0.26, 0.18, 0.4), 8)
	trees.append(at + Vector3(0, 0.4, 0))
	boxes.append([at + Vector3(0, 1.4, 0), Vector3(1.4, 2.8, 1.4), 0.0])


# caminho de pedra
func _path(a: Vector3, b: Vector3, w: float) -> void:
	var d := b - a
	var n := int(d.length() / 1.05)
	var yaw := atan2(-d.z, d.x)
	var s := Vector3(-d.z, 0, d.x).normalized()
	for i in n:
		for q in int(w / 1.1):
			var j := rng.randf_range(-0.12, 0.12)
			var p := a + d * ((i + 0.5) / n) + s * ((q + 0.5) * 1.1 - w * 0.5 + j)
			_slab(p, Vector2(rng.randf_range(0.80, 0.98), rng.randf_range(0.80, 0.98)), rock.lightened(0.16 + rng.randf() * 0.14), yaw + j)


func _slab(at: Vector3, s: Vector2, col: Color, yaw: float) -> void:
	col = Color(col.darkened(0.10 + rng.randf() * 0.12), 0.5)
	_go(at)
	var b := Basis(Vector3.UP, yaw)
	var p := []
	for q in [[-0.5, -0.40], [-0.02, -0.5], [0.5, -0.38], [0.46, 0.44], [0.02, 0.5], [-0.46, 0.42]]:
		p.append(at + b * Vector3(q[0] * s.x, 0.035, q[1] * s.y))
	for i in range(1, 5):
		_tri([p[0], p[i], p[i + 1]], col, Vector3.UP, dt)


# em que pedaço da vila a peça entra
func _go(at: Vector3) -> void:
	var k := 0
	if Vector2(at.x, at.z).length() > 16.0:
		k = 1 + (0 if at.x < 0.0 else 1) + (0 if at.z < 0.0 else 2)
	st = parts[k][0]
	dt = parts[k][1]


func begin(planet: int, v: int, rock_: Color) -> void:
	for i in 5:
		var q := [SurfaceTool.new(), SurfaceTool.new()]
		q[0].begin(Mesh.PRIMITIVE_TRIANGLES)
		q[1].begin(Mesh.PRIMITIVE_TRIANGLES)
		parts.append(q)
	_go(Vector3.ZERO)
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	style = planet
	rng.seed = 500 + v * 17 + planet * 101
	rock = Color(rock_.lerp(Color(0.62, 0.59, 0.56), 0.62), 0.6)
	walls = []
	roofs = []
	for c in LOOK[planet]["w"]:
		walls.append(Color((c as Color).lerp(Color(0.86, 0.81, 0.72), 0.30), 0.9))
	for c in LOOK[planet]["r"]:
		# tinta queimada de sol: menos brinquedo, mais barro e ardósia
		roofs.append(Color((c as Color).lerp(Color(0.50, 0.36, 0.30), 0.42), 0.7))
	if planet == 4:
		wood = Color(0.26, 0.21, 0.28, 0.8)


# só algumas casas soltas, para o fundo das cenas
func some(planet: int, rock_: Color, list: Array) -> Array:
	begin(planet, 0, rock_)
	for q in list:
		house(q[0], q[1], q[2])
	return [parts[0][0].commit(), parts[1][0].commit(), parts[2][0].commit(), parts[3][0].commit(), parts[4][0].commit(), gl.commit()]


func make(planet: int, v: int, rock_: Color) -> Dictionary:
	begin(planet, v, rock_)
	# praça redonda de pedra e quatro ruas
	for r in 7:
		var n := 6 + r * 7
		for i in n:
			var a := TAU * (i + 0.5 * (r % 2)) / n
			var rr := 2.6 + r * 1.15
			_slab(Vector3(sin(a) * rr, 0, cos(a) * rr), Vector2(TAU * rr / n * 0.93, 1.05), rock.lightened(0.12 + rng.randf() * 0.16) if (i + r) % 5 != 0 else rock.lightened(0.02), a)
	for q in 4:
		var a := q * PI * 0.5 + (0.0 if q % 2 == 0 else 0.0)
		_path(Vector3(sin(a) * 10.5, 0, cos(a) * 10.5), Vector3(sin(a) * (45.0 if q != 0 else 19.5), 0, cos(a) * (45.0 if q != 0 else 19.5)), 3.4)
	# chão batido por baixo das lajes: a praça e as ruas aparecem de longe
	var soil := Color(rock.lerp(Color(0.50, 0.39, 0.28), 0.7), 0.4)
	for i in 28:
		var a := TAU * i / 28.0
		var b := TAU * (i + 1) / 28.0
		_go(Vector3(sin(a), 0, cos(a)))
		_tri([Vector3(0, 0.015, 0), Vector3(sin(a) * 11.4, 0.015, cos(a) * 11.4), Vector3(sin(b) * 11.4, 0.015, cos(b) * 11.4)], soil)
	for q in 4:
		var b := Basis(Vector3.UP, q * PI * 0.5)
		var e := 47.0 if q != 0 else 19.5
		_go(b * Vector3(0, 0, 30.0))
		_tri([b * Vector3(-1.9, 0.013, 10.0), b * Vector3(1.9, 0.013, 10.0), b * Vector3(1.9, 0.013, e)], soil)
		_tri([b * Vector3(-1.9, 0.013, 10.0), b * Vector3(1.9, 0.013, e), b * Vector3(-1.9, 0.013, e)], soil)
	well(Vector3.ZERO)
	# primeira roda de casas: lojas viradas para a praça
	var shops := ["pao", "", "fruta", "", "pocao", "", "peixe", ""]
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0 + rng.randf_range(-0.05, 0.05)
		var r := 21.5 + (i % 3) * 2.6
		house(Vector3(sin(a) * r, 0, cos(a) * r), a + PI, i + v * 2, shops[(i + v) % 8])
		if i == 7:
			guilda = _placa_guilda(Vector3(sin(a) * r, 0, cos(a) * r), a + PI, i + v * 2)
	# segunda roda: mais casas, a torre, o moinho e as hortas
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var r := 39.0 + (i % 2) * 4.0
		var at := Vector3(sin(a) * r, 0, cos(a) * r)
		if absf(sin(a * 2.0)) < 0.16:
			continue      # a rua passa aqui
		match (i + v) % 7:
			0:
				if i < 7:
					tower(at, a + PI)
				else:
					mill(at, a + PI)
			3:
				_garden(at, a)
				hay(at + Vector3(sin(a + 0.9), 0, cos(a + 0.9)) * 5.0)
			_:
				house(at, a + PI + rng.randf_range(-0.12, 0.12), i * 3 + v + 1)
	# feira na praça (longe de onde o pessoal conversa)
	for i in 3:
		market(Vector3(-9.6 + i * 4.2, 0, -10.6 - (0.9 if i == 1 else 0.0)), 0.0, i + v)
	# postes, bancos, canteiros e bandeirinhas
	var poles: Array = []
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var at := Vector3(sin(a) * 13.6, 0, cos(a) * 13.6)
		if i % 2 == 0:
			lamp(at, a)
			poles.append(at + Vector3(0, 4.5, 0))
		else:
			plaza_tree(at)
	for i in poles.size():
		_flags(poles[i], poles[(i + 1) % poles.size()], 0.28)
	for i in 4:
		var a := TAU * i / 4.0 + 0.55
		if i != 2:
			bench(Vector3(sin(a) * 10.4, 0, cos(a) * 10.4), a + PI)
	# tralha pela vila
	_cart(Vector3(15.8, 0, -4.4), 1.2)
	_laundry(Vector3(-31.0, 0, 5.0), Vector3(-31.0, 0, -4.0))
	_laundry(Vector3(30.0, 0, 13.0), Vector3(34.0, 0, 5.0))
	for q in [[-15.4, -6.0], [-14.6, -7.0], [16.2, 6.4], [30.0, -6.0], [-29.0, 12.0]]:
		_crate(Vector3(q[0], 0, q[1]), q[0])
		_barrel(Vector3(q[0] + 1.0, 0, q[1] + 0.5))
	for i in 5:
		_pot(Vector3(-2.6 + i * 1.3, 0, 18.6), 1.0, i)
	# portais de entrada nas três ruas compridas
	for q in [1, 2, 3]:
		var a: float = q * PI * 0.5
		var b := Basis(Vector3.UP, a)
		_go(b * Vector3(0, 0, 47.0))
		for s in [-1.0, 1.0]:
			_box(st, b * Vector3(s * 3.4, 2.4, 47.0), Vector3(0.55, 4.8, 0.55), wood, a)
			_tube(b * Vector3(s * 3.4, 0, 47.0), 0.0, 0.7, 0.75, 0.6, rock, 8)
			boxes.append([b * Vector3(s * 3.4, 2.4, 47.0), Vector3(0.7, 4.8, 0.7), a])
			_box(gl, b * Vector3(s * 2.6, 3.5, 47.0), Vector3(0.42, 0.62, 0.42), Color(1.0, 0.45, 0.25), a)
		_box(st, b * Vector3(0, 4.5, 47.0), Vector3(8.0, 0.35, 0.4), wood.lightened(0.06), a)
		_roof(b * Vector3(0, 4.8, 47.0), 2.0, 0.8, 8.6, roofs[q % 4], a + PI * 0.5, walls[0], 2)
	var out: Array = []
	for q in parts:
		q[0].index()
		q[1].index()
		out.append([q[0].commit(), q[1].commit()])
	return {"mesh": out, "glow": gl.commit(), "boxes": boxes, "rocks": rocks, "fires": fires, "trees": trees, "guilda": guilda}
