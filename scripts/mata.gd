extends RefCounted
# Árvores: tronco torto que afina, galhos, e copa feita de ramos recortados. Uma malha por espécie e por distância.
const KINDS := ["copada", "alta", "cerejeira", "pinheiro", "bambu"]
# por planeta: quais nascem (o bosque inteiro costuma ser da mesma espécie)
const WHERE := [[0, 0, 1, 2, 3, 4, 1], [3, 1, 1], [3, 3, 3, 1], [2, 0, 4, 1, 2], [1, 1]]
var st: SurfaceTool
var rng := RandomNumberGenerator.new()
var far := false


func _v(p: Vector3, n: Vector3, uv: Vector2, c: Color, inner := 1.0) -> void:
	st.set_color(c)
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(Vector2(inner, 1.0 if far else 0.0))      # y: qual das três distâncias esta malha atende
	st.add_vertex(p)


func _limb(pts: Array, rad: Array, col: Color, sides: int) -> void:
	col.a = 0.0
	if far:
		pts = [pts[0], pts[pts.size() / 2], pts[pts.size() - 1]]
		rad = [rad[0] * 0.8, rad[rad.size() / 2], rad[rad.size() - 1]]
		sides = 3
	var rows: Array = []
	var x := Vector3.RIGHT
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		x = (x - d * x.dot(d)).normalized() if absf(x.dot(d)) < 0.97 else d.cross(Vector3.UP).normalized()
		var y := d.cross(x)
		var row: Array = []
		for s in sides:
			var a := TAU * s / sides
			var n := x * cos(a) + y * sin(a)
			row.append([pts[i] + n * rad[i], n])
		rows.append(row)
	for i in rows.size() - 1:
		for s in sides:
			var q := (s + 1) % sides
			for v in [rows[i][s], rows[i + 1][s], rows[i + 1][q], rows[i][s], rows[i + 1][q], rows[i][q]]:
				_v(v[0], v[1], Vector2.ZERO, col)


# FOLHA DE VERDADE: quatro pontos dobrados na nervura. Sem figura e sem recorte: a placa pinta só o que é folha.
# UV: x de -1 a 1 (beira a beira), y do cabo à ponta
func _folha(at: Vector3, para: Vector3, cara: Vector3, comp: float, larg: float, mid: Vector3, r: float, col: Color) -> void:
	var u := para.cross(cara)
	u = u.normalized() if u.length() > 0.01 else para.cross(Vector3.RIGHT).normalized()
	var f := u.cross(para).normalized()
	var meio := at + para * comp * 0.42
	var a := meio + u * larg * 0.5 + f * larg * 0.16
	var b := meio - u * larg * 0.5 + f * larg * 0.16
	var ponta := at + para * comp - f * comp * 0.10
	var no: Vector3 = ((meio - mid).normalized() * 0.70 + f * 0.25 + Vector3(0, 0.38, 0)).normalized()
	var dentro: float = clampf((meio - mid).length() / r, 0.0, 1.0) * 0.55 + clampf((meio.y - mid.y) / r * 0.5 + 0.5, 0.0, 1.0) * 0.45
	if far:      # do meio para longe a dobra não se vê: um triângulo por folha
		for q in [[at + u * larg * 0.5, Vector2(0.8, 0.1)], [ponta, Vector2(0.3, 1)], [at - u * larg * 0.5, Vector2(-0.8, 0.1)]]:
			_v(q[0], no, q[1], col, dentro)
		return
	for q in [[at, Vector2(0, 0)], [a, Vector2(1, 0.45)], [ponta, Vector2(0, 1)], [at, Vector2(0, 0)], [ponta, Vector2(0, 1)], [b, Vector2(-1, 0.45)]]:
		_v(q[0], no, q[1], col, dentro)


# ramo: um punhado de folhas no lugar de um cartão. jeito 0: folha larga; 1: agulha de pinheiro; 3: flor de cerejeira
var copa := Vector3.ONE        # tamanho do tufo em que o ramo está
func _card(at: Vector3, d: Vector3, s: float, quad: int, mid: Vector3, r: float, col: Color) -> void:
	col.a = 1.0
	var u := d.cross(Vector3.UP if absf(d.y) < 0.92 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var n: int = ({0: 12, 1: 13, 3: 10} if far else {0: 21, 1: 21, 3: 17})[quad]
	var giro := rng.randf() * TAU
	for i in n:
		var a := giro + i * 2.39996
		var k := sqrt((i + 0.5) / n) * s * 0.50
		var p := at + (u * cos(a) + v * sin(a)) * k
		# a folha nasce na casca da copa, não solta no ar: volta para a superfície do tufo
		var e := Vector3((p.x - mid.x) / copa.x, (p.y - mid.y) / copa.y, (p.z - mid.z) / copa.z)
		e = e.normalized() * rng.randf_range(0.66, 0.96 if quad != 1 else 0.90)
		p = mid + e * copa
		var fora := (u * cos(a) + v * sin(a))
		var c := col.darkened(rng.randf() * 0.16)
		if rng.randf() < 0.022 and quad == 0:
			c = col.lerp(Color(0.62, 0.56, 0.26), 0.6)       # folha velha
		c.a = 1.0
		var g := rng.randf_range(0.8, 1.25) * (1.62 if far else 1.0)
		match quad:
			1:      # agulhas em leque, apontando para cima e para fora
				var pa := (fora * 0.75 + Vector3(0, 0.55, 0) + (e * copa).normalized() * 0.35 + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))).normalized()
				_folha(p, pa, d, 0.54 * g, 0.17 * g, mid, r, c)
			3:
				var pf := (fora * 0.6 + d * 0.5 + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.5, 0.4), rng.randf_range(-0.6, 0.6))).normalized()
				_folha(p, pf, (d + Vector3(0, 0.6, 0)).normalized(), 0.34 * g, 0.34 * g, mid, r, c.lightened(rng.randf() * 0.35))
			_:      # a folha cai um pouco e olha para fora
				var pl := (fora * 0.70 + d * 0.35 + Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.75, 0.10), rng.randf_range(-0.45, 0.45))).normalized()
				_folha(p, pl, (d + Vector3(0, 0.5, 0)).normalized(), 0.37 * g, 0.25 * g, mid, r, c)


# miolo: um caroço de sombra dentro do tufo. Tapa o que ficaria atrás dele (a placa nem pinta) e a copa fecha com menos folha
func _miolo(mid: Vector3, r: Vector3, quad: int, col: Color) -> void:
	col.a = 1.0
	var L := 4 if far else 6
	var H := 3 if far else 4
	for j in H:
		for i in L:
			var q: Array = []
			for e in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * (e[0] + 0.5 * (e[1] % 2)) / L
				var b: float = PI * e[1] / H
				q.append(Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)))
			for t in [0, 1, 2, 0, 2, 3]:
				# caroço irregular: o contorno não é bola
				var w: float = 0.74 + 0.13 * sin(q[t].x * 7.0 + mid.x * 5.0) * cos(q[t].z * 6.0 + mid.y * 3.0) - 0.06 * absf(q[t].y)
				_v(mid + q[t] * r * w, (q[t] + Vector3(0, 0.2, 0)).normalized(), Vector2(0, 2), col, 0.36 + 0.34 * (q[t].y * 0.5 + 0.5))


func _crown(mid: Vector3, r: Vector3, n: int, s: float, quad: int, col: Color) -> void:
	copa = r
	_miolo(mid, r, quad, col)
	n = maxi(roundi(n * 0.85), 2)
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996 + rng.randf() * 0.5
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var k := rng.randf_range(0.66, 0.98)
		_card(mid + d * r * k, (d + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4))).normalized(), s * rng.randf_range(0.80, 1.2), quad, mid, (r.x + r.y) * 0.5, col.darkened(rng.randf() * 0.12))


func make(kind: int, leaf: Color, near: bool) -> ArrayMesh:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed = 31 + kind * 7
	far = not near
	var bark := Color(0.50, 0.42, 0.35)
	var sd := 8 if near else 5
	match kind:
		0:  # copa larga, três galhos
			_limb([Vector3(0, -0.4, 0), Vector3(0.05, 0.5, 0), Vector3(0.18, 1.9, 0.1), Vector3(0.10, 3.3, 0.05), Vector3(0.0, 4.8, 0)], [0.46, 0.30, 0.24, 0.17, 0.07], bark, sd)
			if near:
				for q in [[Vector3(1.7, 4.3, 0.5), 2.2], [Vector3(-1.5, 4.2, 0.7), 2.5], [Vector3(0.2, 4.4, -1.7), 2.8]]:
					_limb([Vector3(0.14, q[1], 0.08), (Vector3(0.14, q[1], 0.08) + q[0]) * 0.5 + Vector3(0, -0.15, 0), q[0]], [0.13, 0.09, 0.03], bark, 5)
			# a copa é feita de tufos em volta dos galhos, cada um numa altura: silhueta de árvore, não de pirulito
			for q in [[Vector3(0.1, 5.7, -0.1), 1.75, 1.25, 15], [Vector3(1.75, 4.75, 0.55), 1.45, 0.95, 12], [Vector3(-1.65, 4.95, 0.75), 1.40, 1.0, 12], [Vector3(0.35, 4.55, -1.80), 1.45, 0.9, 11], [Vector3(-0.55, 4.25, 1.85), 1.20, 0.75, 9], [Vector3(-1.75, 4.1, -0.95), 1.10, 0.7, 8]]:
				_crown(q[0], Vector3(q[1], q[2], q[1]), q[3] if near else maxi(q[3] / 4, 2), 1.75 if near else 2.5, 0, leaf.lightened((q[0].y - 4.4) * 0.05))
		1:  # alta e esguia, folhagem em andares
			_limb([Vector3(0, -0.4, 0), Vector3(0, 0.6, 0), Vector3(-0.12, 3.0, 0.05), Vector3(0.05, 6.0, 0), Vector3(0, 8.6, 0)], [0.40, 0.25, 0.20, 0.13, 0.04], bark.lightened(0.10), sd)
			for q in [[3.6, 1.5, 0.9], [5.2, 1.75, 1.1], [6.8, 1.45, 1.1], [8.2, 0.95, 1.0]]:
				_crown(Vector3(sin(q[0]) * 0.3, q[0], cos(q[0]) * 0.3), Vector3(q[1], q[2], q[1]), 15 if near else 6, 1.7 if near else 2.1, 0, leaf.darkened(0.06).lightened((q[0] - 3.0) * 0.015))
		2:  # cerejeira florida
			_limb([Vector3(0, -0.4, 0), Vector3(0.1, 0.4, 0), Vector3(0.45, 1.4, 0.15), Vector3(0.15, 2.4, 0.0), Vector3(-0.1, 3.4, -0.1)], [0.42, 0.30, 0.25, 0.18, 0.08], bark.darkened(0.25), sd)
			var ends := [Vector3(2.3, 3.6, 0.8), Vector3(-2.2, 3.7, 0.9), Vector3(0.4, 4.0, -2.2), Vector3(-0.3, 4.5, 1.7)]
			if not near:
				_crown(Vector3(0, 4.25, 0), Vector3(2.9, 1.25, 2.9), 20, 2.3, 3, Color(0.92, 0.70, 0.77))
				ends = []
			for e in ends:
				if near:
					_limb([Vector3(0.2, 2.1, 0.05), (Vector3(0.2, 2.1, 0.05) + e) * 0.5 + Vector3(0, 0.25, 0), e], [0.15, 0.09, 0.03], bark.darkened(0.25), 5)
				_crown(e + Vector3(0, 0.35, 0), Vector3(1.7, 0.95, 1.7), 15 if near else 2, 1.7 if near else 3.3, 3, Color(0.92, 0.70, 0.77))
			_crown(Vector3(0, 4.7, 0), Vector3(1.8, 1.0, 1.8), 16 if near else 5, 1.7 if near else 2.2, 3, Color(0.95, 0.77, 0.82))
		3:  # pinheiro de tronco torto, em bandejas
			_limb([Vector3(0, -0.4, 0), Vector3(0.1, 0.5, 0), Vector3(0.75, 2.2, 0.1), Vector3(0.35, 3.9, -0.1), Vector3(0.9, 5.5, 0.1), Vector3(0.8, 6.7, 0)], [0.42, 0.29, 0.24, 0.19, 0.12, 0.04], Color(0.46, 0.28, 0.20), sd)
			for q in [[Vector3(-1.1, 3.4, 0.5), 1.5], [Vector3(2.1, 4.0, -0.4), 1.6], [Vector3(-0.5, 4.9, -0.8), 1.5], [Vector3(1.7, 5.7, 0.8), 1.4], [Vector3(0.8, 6.9, 0.0), 1.5]]:
				if near:
					_limb([Vector3(0.6, q[0].y - 0.5, 0), q[0] - Vector3(0, 0.2, 0)], [0.11, 0.04], Color(0.44, 0.27, 0.20), 5)
				_crown(q[0], Vector3(q[1], 0.42, q[1]), 13 if near else 5, 1.55 if near else 2.1, 1, leaf.darkened(0.12).lerp(Color(0.24, 0.42, 0.27), 0.5))
		_:  # touceira de bambu
			for i in 9 if near else 3:
				var a := i * 2.4
				var b := Vector3(cos(a), 0, sin(a)) * (0.25 + 0.09 * i)
				var h := rng.randf_range(5.5, 8.8)
				var tip := b * 2.6 + Vector3(0, h, 0)
				_limb([b - Vector3(0, 0.3, 0), b * 1.15 + Vector3(0, h * 0.4, 0), b * 1.6 + Vector3(0, h * 0.75, 0), tip], [0.075, 0.07, 0.055, 0.02], Color(0.52, 0.62, 0.30), 6 if near else 4)
				_crown(tip - Vector3(0, h * 0.18, 0), Vector3(0.75, h * 0.24, 0.75), 9 if near else 5, 1.25 if near else 2.0, 0, leaf.lightened(0.10).lerp(Color(0.40, 0.54, 0.24), 0.55))
	st.index()
	return st.commit()


# de longe a árvore é uma foto dela mesma, virada para quem olha: dois triângulos no lugar de cem
func lado(m: Mesh) -> float:
	var b := m.get_aabb()
	return maxf(b.end.y + 0.4, 2.0 * maxf(maxf(-b.position.x, b.end.x), maxf(-b.position.z, b.end.z))) * 1.04


func vulto(kind: int, leaf: Color, perto: Mesh) -> ArrayMesh:
	var s := lado(perto)
	var c: Color = [leaf.lightened(0.04), leaf.darkened(0.06).lightened(0.03), Color(0.93, 0.72, 0.79), leaf.darkened(0.12).lerp(Color(0.24, 0.42, 0.27), 0.5), leaf.lightened(0.10).lerp(Color(0.40, 0.54, 0.24), 0.55)][kind]
	c.a = 1.0
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		st.set_color(c)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2((kind + 0.5 + q[0] * 0.49) / 5.0, 0.5 - q[1] * 0.49))
		st.set_uv2(Vector2(s, 2.0))
		st.add_vertex(Vector3(q[0] * s * 0.49, q[1] * s * 0.49, 0))
	st.index()
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-s, -1.0, -s) * 0.75, Vector3(s * 1.5, s + 2.0, s * 1.5))
	return m


# touceira de capim: três cartões cruzados
func tuft(w: float, h: float) -> ArrayMesh:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a := PI * i / 3.0 + 0.3
		var u := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var o := Vector3(-sin(a), 0, cos(a)) * 0.08 * (i - 1)
		for q in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_color(Color.WHITE)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.005 + (q[0] + 1) * 0.245, 0.995 - q[1] * 0.49))
			st.set_uv2(Vector2(0, q[1]))
			st.add_vertex(o + u * q[0] + Vector3(0, h * q[1], 0))
	st.index()
	return st.commit()
