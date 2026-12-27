extends Node3D
const Tinta = preload("res://scripts/tinta.gd")
# Quem mais mora no céu: dragões compridos que serpenteiam entre os pilares, e lutadores de passagem.
var main

# ---------------------------------------------------------------- dragão
var body: MeshInstance3D
var near_mesh: ArrayMesh
var far_mesh: ArrayMesh
var mat := ShaderMaterial.new()
var home := Vector2(INF, INF)
var alt := 0.0
var orbit := Vector3(430.0, 46.0, 0.0)
var at := 0.0
var pace := 17.0
var planet := -1
var ride := false
var ride_t := 0.0
var roar_t := 12.0
var greet := false
const LEN := 176.0
const COLORS := [[Color(0.80, 0.17, 0.13), Color(0.99, 0.84, 0.46), Color(0.88, 0.80, 0.66)], [Color(0.16, 0.13, 0.17), Color(0.95, 0.72, 0.30), Color(0.99, 0.74, 0.24)], [Color(0.62, 0.80, 0.96), Color(0.98, 0.98, 1.0), Color(0.86, 0.88, 0.92)], [Color(0.14, 0.56, 0.44), Color(1.0, 0.90, 0.72), Color(0.99, 0.66, 0.78)], [Color(0.26, 0.15, 0.36), Color(0.96, 0.50, 0.22), Color(1.0, 0.56, 0.20)]]
const TALK := ["Você pesa.", "O último que subiu caiu. Eu não ajudei.", "Não puxa o bigode.", "Para onde? Tanto faz. Eu só dou volta.", "Trezentos anos voando e ninguém trouxe um lanche.", "Lá embaixo vocês parecem ocupados.", "Isso no seu pé é lama?", "Tá bonito hoje, né? Fui eu que escolhi a altura."]


func path(u: float) -> Vector3:
	var a := u / orbit.x
	var r := orbit.x * (1.0 + 0.22 * sin(a * 3.0 + orbit.z)) + 16.0 * sin(u * 0.045)
	return Vector3(cos(a) * r, orbit.y * sin(a * 2.0 + orbit.z) + 13.0 * sin(u * 0.036 + 1.0), sin(a) * r)


func frame(back: float) -> Transform3D:
	var u := at - back
	var f := (path(u + 1.5) - path(u - 1.5)).normalized()
	var f2 := (path(u + 14.0) - path(u + 11.0)).normalized()
	var side := Vector3.UP.cross(f).normalized()
	var roll := clampf(f2.dot(side) * 1.6, -0.9, 0.9)
	var up := f.cross(side).normalized()
	var s2 := side * cos(roll) - up * sin(roll)
	var u2 := up * cos(roll) + side * sin(roll)
	return Transform3D(Basis(s2, u2, f), path(u))


var st: SurfaceTool

func _v(p: Vector3, n: Vector3, col: Color, back: float, lay := 0.0, uv := Vector2.ZERO) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(Vector2(back, lay))
	# num número só (1 mandíbula, 2 e 4 pálpebras, 8 olho, 16 lado, 32 orelha): os formatos de vários canais chegavam pela metade na placa
	st.set_custom(0, Color(tag.r + (4.0 if tag.g > 0.8 else (2.0 if tag.g > 0.2 else 0.0)) + tag.b * 8.0 + tag.a * 16.0 + (32.0 if na_orelha else 0.0), 0, 0))
	st.add_vertex(p)


# do que é feita a parte viva da cara: r = vai com a mandíbula, g = pálpebra (0,5 a de baixo, 1 a de cima), b = globo do olho, a = lado (0 ou 1)
var tag := Color(0, 0, 0, 0)
const OLHO := Vector3(1.36, 1.42, 2.40)
const RAIO := 0.40
var na_orelha := false


# orelha de bicho: folha comprida enrolada em concha, aberta para a frente, com pelo saindo de dentro
func _orelha(sg: float, hide: Color, mane: Color, rng: RandomNumberGenerator) -> void:
	na_orelha = true
	tag = Color(0, 0, 0, 1.0 if sg > 0.0 else 0.0)
	var esp := [Vector3(1.38, 1.22, 0.10), Vector3(2.15, 1.62, 0.10), Vector3(3.15, 2.05, -0.55), Vector3(3.95, 2.45, -1.75)]
	const N := 14
	const M := 12
	var fora: Array = []
	var dentro: Array = []
	var eixo: Array = []
	for i in N + 1:
		var t := float(i) / N
		var k := 1.0 - t
		var c: Vector3 = esp[0] * k * k * k + esp[1] * 3.0 * k * k * t + esp[2] * 3.0 * k * t * t + esp[3] * t * t * t
		var d: Vector3 = ((esp[1] - esp[0]) * k * k + (esp[2] - esp[1]) * 2.0 * k * t + (esp[3] - esp[2]) * t * t).normalized()
		var abre := Vector3(0.35, 0.10, 1.0)
		abre = (abre - d * abre.dot(d)).normalized()          # para onde a concha se abre
		var lado := abre.cross(d).normalized()
		var larg := 0.02 + 0.70 * pow(sin(PI * pow(lerpf(0.10, 1.0, t), 0.72)), 0.85) if i < N else 0.015
		var volta := deg_to_rad(lerpf(150.0, 96.0, smoothstep(0.0, 0.45, t)))      # fechada na raiz, aberta na folha
		var ra: Array = []
		var rb: Array = []
		for j in M + 1:
			var a := (float(j) / M * 2.0 - 1.0) * volta
			var o := lado * sin(a) - abre * cos(a) * 0.62
			ra.append(c + o * larg)
			rb.append(c + o * larg * 0.84 + abre * 0.03)
		fora.append(ra)
		dentro.append(rb)
		eixo.append([c, d, abre, lado, larg])
	var m := Vector3(sg, 1, 1)
	for face in 2:
		var g: Array = fora if face == 0 else dentro
		for i in N:
			for j in M:
				for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
					var y: int = i + q[0]
					var x: int = j + q[1]
					var du: Vector3 = g[mini(y + 1, N)][x] - g[maxi(y - 1, 0)][x]
					var dv: Vector3 = g[y][mini(x + 1, M)] - g[y][maxi(x - 1, 0)]
					var n := du.cross(dv).normalized()
					if (n.dot(eixo[y][2]) > 0.0) == (face == 0) and absf(x - M * 0.5) < M * 0.36 or n == Vector3.ZERO:
						n = -n if n != Vector3.ZERO else (eixo[y][2] as Vector3)
					var beira := absf(float(x) / M * 2.0 - 1.0)
					var t := float(y) / N
					var cor: Color
					if face == 0:
						cor = hide.darkened(0.10 + 0.40 * smoothstep(0.65, 1.0, t))
						cor.a = 0.6
					else:
						cor = hide.lerp(Color(0.95, 0.62, 0.50), 0.62).darkened(0.42 - 0.36 * beira)
						cor.a = 0.5
					_v((g[y][x] as Vector3) * m, n * m, cor, 0.0)
	# a borda, para não acabar em papel
	for i in N:
		for x in [0, M]:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var g: Array = fora if q[1] == 0 else dentro
				var cor := hide.darkened(0.45)
				cor.a = 0.6
				_v((g[i + q[0]][x] as Vector3) * m, (eixo[i + q[0]][2] as Vector3) * m, cor, 0.0)
	# pelo de dentro, nascendo no fundo e saindo pela abertura
	for i in 16:
		var t := rng.randf_range(0.04, 0.34)
		var e: Array = eixo[int(t * N)]
		var x := rng.randf_range(-0.85, 0.35)
		var p: Vector3 = (e[0] as Vector3) + (e[3] as Vector3) * x * float(e[4]) * 0.9 - (e[2] as Vector3) * float(e[4]) * 0.30 * (1.0 - x * x)
		var l := rng.randf_range(0.7, 1.35)
		var v: Array = []
		for q in [p, p + (e[2] as Vector3) * l * 0.16 + (e[1] as Vector3) * l * 0.25, p + (e[2] as Vector3) * l * 0.20 + (e[1] as Vector3) * l * 0.65, p + (e[2] as Vector3) * l * 0.10 + (e[1] as Vector3) * l]:
			v.append((q as Vector3) * m)
		_lock(v, (e[3] as Vector3) * m, 0.075, mane.darkened(rng.randf() * 0.15), 0.0, Vector3(sg * 0.5, 0.9, 0.3))
	na_orelha = false
	tag = Color(0, 0, 0, 0)


func _comeca() -> void:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_R_FLOAT)
	tag = Color(0, 0, 0, 0)


# casca que cobre o olho: o shader é que a põe no lugar, conforme a piscada (UV: de canto a canto, da raiz à beira)
func _palpebra(sg: float, cima: bool, hide: Color) -> void:
	tag = Color(0, 1.0 if cima else 0.5, 0, 1.0 if sg > 0.0 else 0.0)
	var c := hide.darkened(0.30)
	for j in 4:
		for i in 12:
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var u: float = (i + k[0]) / 12.0
				var v: float = [0.0, 0.45, 0.85, 0.95, 1.0][j + k[1]]
				_v(OLHO * Vector3(sg, 1, 1), Vector3.UP, Color(c.r, c.g, c.b, 0.6) if v < 0.97 else Color(0.10, 0.03, 0.03, 0.6), 0.0, 0.0, Vector2(u, v))
	tag = Color(0, 0, 0, 0)


func _t(a: Vector3, b: Vector3, c: Vector3, col: Color, back: float, la := 0.0, lb := 0.0, lc := 0.0) -> void:
	var n := (c - a).cross(b - a).normalized()
	_v(a, n, col, back, la)
	_v(b, n, col, back, lb)
	_v(c, n, col, back, lc)


# elipsoide de cabeça/olho/focinho; z para a frente
func _ball(c: Vector3, r: Vector3, col: Color, back := 0.0, glow := false, sides := 10, rows := 6) -> void:
	for j in rows:
		for i in sides:
			var q := []
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var th: float = PI * (j + k[1]) / rows
				var ph: float = TAU * (i + k[0]) / sides
				var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				_v(c + d * r, (d / r).normalized(), col, back, 2.0 if glow else 0.0)


func _horn(pts: Array, r0: float, col: Color, back := 0.0, lay0 := 0.0, lay1 := 0.0) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ra := r0 * (1.0 - float(i) / (pts.size() - 1))
		var rb := r0 * (1.0 - float(i + 1) / (pts.size() - 1))
		var d := (b - a).normalized()
		var x := d.cross(Vector3(0.3, 0.9, 0.2)).normalized()
		var y := d.cross(x)
		for k in 5:
			var p := x * cos(TAU * k / 5.0) + y * sin(TAU * k / 5.0)
			var q := x * cos(TAU * (k + 1) / 5.0) + y * sin(TAU * (k + 1) / 5.0)
			var la := lerpf(lay0, lay1, float(i) / (pts.size() - 1))
			var lb := lerpf(lay0, lay1, float(i + 1) / (pts.size() - 1))
			_v(a + p * ra, p, col, back, la)
			_v(b + p * rb, p, col, back, lb)
			_v(b + q * rb, q, col, back, lb)
			_v(a + p * ra, p, col, back, la)
			_v(b + q * rb, q, col, back, lb)
			_v(a + q * ra, q, col, back, la)


# mecha de pelo: fita curva e macia, com fios desenhados pelo shader. pts são 4 pontos de controle
func _lock(pts: Array, x: Vector3, w: float, col: Color, back := 0.0, out := Vector3.ZERO, luz := Vector3.ZERO) -> void:
	var seg := 5
	var hair := Color(col.r, col.g, col.b, 0.3)
	var prev: Array = []
	for i in seg + 1:
		var t := float(i) / seg
		var k := 1.0 - t
		var p: Vector3 = pts[0] * k * k * k + pts[1] * 3.0 * k * k * t + pts[2] * 3.0 * k * t * t + pts[3] * t * t * t
		var d: Vector3 = ((pts[1] - pts[0]) * k * k + (pts[2] - pts[1]) * 2.0 * k * t + (pts[3] - pts[2]) * t * t).normalized()
		var side := (x - d * x.dot(d)).normalized()
		var n := side.cross(d).normalized()
		if n.dot(out if out != Vector3.ZERO else Vector3(p.x, p.y, 0)) < 0.0:
			n = -n
		if luz != Vector3.ZERO:
			n = n.lerp(luz.normalized(), 0.75).normalized()      # pelo de baixo pega a luz de quem está em volta, não a do próprio avesso
		var ww := w * (0.62 + 0.5 * sin(t * PI * 0.8)) * (1.0 - t * t * 0.55)
		var row := [[p - side * ww, (n * 0.72 - side * 0.7).normalized(), 0.0], [p + n * ww * 0.34, n, 0.5], [p + side * ww, (n * 0.72 + side * 0.7).normalized(), 1.0]]
		if i > 0:
			for q in 2:
				for v in [[prev, q, i - 1], [row, q, i], [row, q + 1, i], [prev, q, i - 1], [row, q + 1, i], [prev, q + 1, i - 1]]:
					var o: Array = v[0][v[1]]
					var tt: float = float(v[2]) / seg
					_v(o[0], o[1], hair, back, tt * 0.75, Vector2(o[2], tt))
		prev = row


func _girth(s: float) -> float:
	# pescoço fino, peito cheio e uma cauda comprida que vai sumindo
	return 2.15 * (0.60 + 0.40 * smoothstep(0.0, 0.16, s)) * pow(1.0 - smoothstep(0.34, 1.0, s) * 0.965, 0.95)


# peça esculpida: entra com posição, giro e tamanho; a cor da pele multiplica a pintura
func _piece(n: String, hide: Color, back: float, at0 := Vector3.ZERO, k := 1.0, flip := 1.0, tw := Basis()) -> void:
	var a: Array = load("res://models/dragao/%s.res" % n).surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var m := Vector3(flip, 1, 1)
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for n_i in ix.size():
		var i := ix[n_i]
		var q := c[i]
		# o triângulo inteiro é pele ou não é: meio a meio, o shader achava que era pelo e abria riscos
		var pele: bool = c[ix[n_i - n_i % 3]].a > 0.5
		var col := Color(hide.r * q.r, hide.g * q.g, hide.b * q.b, 0.6) if pele else Color(q.r, q.g, q.b, 0.0)
		_v(at0 + tw * (v[i] * m) * k, tw * (no[i] * m), col, back)


# tubo curvo e liso, de grossura variável
func _tube(pts: Array, rad: Array, col: Color, back := 0.0, lay0 := 0.0, lay1 := 0.0, sides := 9, steps := 4, anel := 0.0) -> void:
	var line: Array = []
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for q in steps + (1 if i == pts.size() - 2 else 0):
			var t := float(q) / steps
			line.append([p1.cubic_interpolate(p2, p0, p3, t), lerpf(rad[i], rad[i + 1], t)])
	var x := Vector3.RIGHT
	var rows: Array = []
	for i in line.size():
		var d: Vector3 = (line[mini(i + 1, line.size() - 1)][0] - line[maxi(i - 1, 0)][0]).normalized()
		x = (x - d * x.dot(d)).normalized() if absf(x.dot(d)) < 0.98 else d.cross(Vector3.UP).normalized()
		var y := d.cross(x)
		var row: Array = []
		for s in sides:
			var a := TAU * s / sides
			var n := x * cos(a) + y * sin(a)
			row.append([line[i][0] + n * line[i][1] * (1.0 + (0.05 * sin(i * 2.1) if anel == 0.0 else anel * (0.5 - float(i % 2)) + 0.05 * sin(a * 3.0 + i * 0.7))), n])
		rows.append(row)
	for i in rows.size() - 1:
		var la := lerpf(lay0, lay1, float(i) / (rows.size() - 1))
		var lb := lerpf(lay0, lay1, float(i + 1) / (rows.size() - 1))
		var ca := col.darkened(0.45 * (1.0 - smoothstep(0.0, 0.25, float(i) / rows.size())))
		if anel > 0.0:
			ca = ca.darkened(0.15 * float((i + 1) % 2)).lerp(Color(0.95, 0.86, 0.66, 0.0), 0.55 * smoothstep(0.55, 1.0, float(i) / rows.size()))
		for s in sides:
			var a: Array = rows[i][s]
			var b: Array = rows[i + 1][s]
			var c: Array = rows[i + 1][(s + 1) % sides]
			var e: Array = rows[i][(s + 1) % sides]
			for v in [[a, la], [b, lb], [c, lb], [a, la], [c, lb], [e, la]]:
				_v(v[0][0], v[0][1], ca, back, v[1])


func _skin(c: Array, rings: int, sides: int) -> void:
	var hide: Color = c[0]
	var belly: Color = c[1]
	belly.a = 0.0
	for j in rings:
		for i in sides:
			for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var s: float = float(j + k[1]) / rings
				var a: float = TAU * (i + k[0]) / sides
				var r := _girth(s)
				var d := Vector3(sin(a), cos(a), 0)
				var low: bool = cos(TAU * (i + 0.5) / sides) < -0.62
				var plate := 0.0
				var nz := 0.0
				if low:
					# placas da barriga: cada uma nasce por baixo da anterior
					plate = 0.055 * k[1]
					nz = 0.35 - 0.7 * k[1]
				var dark := 0.42 * smoothstep(-0.2, 0.95, cos(a))      # dorso mais escuro
				var skin := Color(hide.darkened(dark * 0.55).lerp(belly.darkened(0.25), 0.55 * smoothstep(-0.25, -0.66, cos(a))), 1.0)
				_v(d * r * Vector3(0.94, 1.04, 1) * (1.0 + plate), (d + Vector3(0, 0, nz)).normalized(), belly.darkened(0.10 + 0.32 * (1.0 - k[1])) if low else skin, s * LEN, 0.0, Vector2(a / TAU, s * LEN))


# de longe: só o corpo e a cabeça simples
func _dragon_far(c: Array) -> ArrayMesh:
	_comeca()
	_skin(c, 84, 8)
	_tube([Vector3(0, 0, -1), Vector3(0, 0.3, 1.5), Vector3(0, 0.4, 4.5), Vector3(0, 0.4, 7.0)], [2.4, 1.7, 1.1, 0.5], c[0] * Color(1, 1, 1, 0), 0.0, 0.0, 0.0, 7, 2)
	for i in 40:
		var s := (i + 0.5) / 41.0
		var r := _girth(s)
		_lock([Vector3(0, r * 0.9, 2.0), Vector3(0, r + 1.0, 0.5), Vector3(0, r + 1.0, -3.0), Vector3(0, r + 0.4, -5.0)], Vector3(1, 0, 0), 0.7, c[2], s * LEN, Vector3.UP)
	for q in 9:
		var a := q * 0.7 + 0.35
		var d := Vector3(sin(a), cos(a), 0)
		_lock([d, d * 2.6, d * 2.7 + Vector3(0, 0, -4), d * 1.8 + Vector3(0, 0, -8)], d.cross(Vector3.BACK), 1.1, c[2], 0.0, d)
	st.index()
	return st.commit()


func _dragon(c: Array) -> ArrayMesh:
	_comeca()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var hide: Color = c[0]
	var belly: Color = c[1]
	var mane: Color = c[2]
	belly.a = 0.0
	var horn := Color(0.66, 0.53, 0.36, 0.0)
	var ivory := Color(0.97, 0.93, 0.80, 0.0)
	_skin(c, 170, 16)
	# crina do dorso: pelo deitado para trás, do pescoço à cauda
	for j in 170:
		var s := (j + 0.5) / 175.0
		var r := _girth(s)
		var h := (0.75 + 0.9 * (1.0 - smoothstep(0.0, 0.10, s))) * (0.35 + 0.65 * r / 2.15)
		var o := rng.randf_range(-0.30, 0.30) * r
		var y := sqrt(maxf(r * r - o * o, 0.0)) * 1.0
		var l := h * rng.randf_range(1.9, 2.9)
		_lock([Vector3(o, y * 0.96, 0.4), Vector3(o * 1.2, y + h * 0.85, 0.1), Vector3(o * 1.7, y + h * 1.05, -l * 0.55), Vector3(o * 2.0, y + h * rng.randf_range(0.35, 0.95), -l)], Vector3(1, 0, 0.25 * signf(o)).normalized(), 0.26 * (0.5 + r / 4.3), mane.darkened(rng.randf() * 0.18), s * LEN, Vector3.UP)
	# pincel da cauda
	for i in 26:
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), sin(a), 0)
		var l := rng.randf_range(4.0, 8.0)
		_lock([d * 0.05, d * 0.7 + Vector3(0, 0, -l * 0.3), d * rng.randf_range(0.7, 1.4) + Vector3(0, 0.2, -l * 0.65), d * rng.randf_range(0.1, 0.8) + Vector3(0, 0.4, -l)], d.cross(Vector3.BACK).normalized(), 0.30, mane.darkened(rng.randf() * 0.2), LEN * 0.985)
	# ------- patas
	var claws := [[Vector3(1.60, -2.43, 1.92), -0.75], [Vector3(2.09, -2.43, 2.15), -0.25], [Vector3(2.90, -2.43, 2.15), 0.25], [Vector3(3.40, -2.43, 1.92), 0.75], [Vector3(2.63, -2.43, 0.02), 3.0]]
	for q in [[0.150, 0.86, 1.0], [0.435, 0.80, -1.0]]:
		var b: float = q[0] * LEN
		var r := _girth(q[0])
		for sg in [-1.0, 1.0]:
			var tw := Basis(Vector3.RIGHT, 0.42 * sg * q[2] - 0.15)
			var o := Vector3(sg * r * 0.62, -r * 0.30, 0)
			_piece("pata", hide, b, o, q[1], sg, tw)
			for g in claws:
				var d := Vector3(sin(g[1]), 0, cos(g[1]))
				var p: Vector3 = g[0] - d * 0.12
				var l: Array = []
				for v in [p, p + d * 0.42 + Vector3(0, 0.12, 0), p + d * 0.80 + Vector3(0, -0.08, 0), p + d * 0.98 + Vector3(0, -0.50, 0)]:
					l.append(o + tw * (v * Vector3(sg, 1, 1)) * q[1])
				_tube(l, [0.17, 0.15, 0.09, 0.01], ivory, b, 0.0, 0.0, 7, 3)
			for g in 11:
				# pelo do cotovelo
				var p: Vector3 = Vector3(2.0, -1.35, -1.35) + Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.5, 0.4), 0)
				var l := rng.randf_range(1.6, 3.2)
				var pts: Array = []
				for v in [p, p + Vector3(0.25, 0.3, -l * 0.35), p + Vector3(0.5, 0.55, -l * 0.7), p + Vector3(0.35, 0.8, -l)]:
					pts.append(o + tw * (v * Vector3(sg, 1, 1)) * q[1])
				_lock(pts, Vector3(0.3, 1, 0).normalized(), 0.20, mane.darkened(rng.randf() * 0.2), b, Vector3(sg, 0.3, 0))
	# ------- cabeça
	_piece("cabeca", hide, 0.0)
	tag.r = 1.0
	_piece("mandibula", hide.darkened(0.06), 0.0)
	_piece("lingua", Color.WHITE, 0.0)
	tag.r = 0.0
	for sg in [-1.0, 1.0]:
		# o olho: quem pinta íris, fenda e brilho é o shader, que sabe para onde ele está olhando
		tag = Color(0, 0, 1, 1.0 if sg > 0.0 else 0.0)
		_ball(OLHO * Vector3(sg, 1, 1), Vector3.ONE * RAIO, Color(0.95, 0.62, 0.12, 0.0), 0.0, false, 18, 12)
		tag = Color(0, 0, 0, 0)
		_palpebra(sg, true, hide)
		_palpebra(sg, false, hide)
		# galhada de cervo, de anéis, com três pontas
		_tube([Vector3(sg * 0.95, 1.75, 0.7), Vector3(sg * 1.25, 2.65, -0.1), Vector3(sg * 1.85, 3.35, -1.6), Vector3(sg * 2.25, 3.75, -3.6), Vector3(sg * 2.05, 4.75, -5.6)], [0.44, 0.35, 0.29, 0.20, 0.02], horn, 0.0, 0.0, 0.0, 10, 9, 0.14)
		_tube([Vector3(sg * 1.45, 2.90, -0.6), Vector3(sg * 1.95, 3.7, -0.3), Vector3(sg * 1.95, 4.8, -0.7)], [0.26, 0.18, 0.02], horn, 0.0, 0.0, 0.0, 8, 7, 0.12)
		_tube([Vector3(sg * 2.05, 3.50, -2.5), Vector3(sg * 2.75, 4.2, -2.8), Vector3(sg * 2.85, 5.2, -3.8)], [0.21, 0.15, 0.02], horn, 0.0, 0.0, 0.0, 8, 7, 0.12)
		# bigodes que não acabam mais, saindo de trás da venta
		_tube([Vector3(sg * 0.88, 0.92, 4.90), Vector3(sg * 1.7, 0.80, 5.5), Vector3(sg * 3.0, 0.50, 5.0), Vector3(sg * 4.1, 0.1, 2.9), Vector3(sg * 4.6, 0.8, 0.0), Vector3(sg * 4.2, 1.9, -3.4), Vector3(sg * 4.5, 1.3, -7.2), Vector3(sg * 3.8, 2.1, -11.0)], [0.19, 0.15, 0.12, 0.10, 0.08, 0.06, 0.04, 0.004], hide.lerp(mane, 0.35).darkened(0.12) * Color(1, 1, 1, 0), 0.0, 0.0, 1.35, 8, 6)
		_orelha(sg, hide, mane, rng)
		# sobrancelha de pelo, em chama, por cima do cenho
		for q in 22:
			var t := q / 21.0
			var p := Vector3(sg * lerpf(0.86, 2.12, t), lerpf(2.20, 2.90, t), lerpf(2.90, 0.70, t))
			var l := rng.randf_range(1.3, 2.4) * (0.7 + 0.5 * t)
			_lock([p, p + Vector3(sg * 0.25, 0.60, -l * 0.10), p + Vector3(sg * 0.60, 1.00, -l * 0.55), p + Vector3(sg * 0.70, 1.15 + 0.5 * t, -l)], Vector3(sg * 0.5, 0.3, -0.6).normalized(), 0.20, mane.darkened(rng.randf() * 0.2), 0.0, Vector3(sg * 0.6, 0.6, 0.4))
		# barba na linha do queixo
		tag.r = 1.0
		for q in 34:
			var t := q / 33.0
			var z := lerpf(4.5, 0.0, t)
			var p := Vector3(sg * lerpf(0.50, 1.22, t), lerpf(-1.80, -0.75, t), z)
			var l := rng.randf_range(1.6, 3.2)
			_lock([p, p + Vector3(sg * 0.25, -0.75, -l * 0.15), p + Vector3(sg * 0.45, -1.25, -l * 0.6), p + Vector3(sg * 0.35, -1.25 - rng.randf() * 0.6, -l)], Vector3(0.2, 0.5, 0.8).normalized(), 0.20, mane.darkened(rng.randf() * 0.22), 0.0, Vector3(sg, -0.2, 0.2), Vector3(sg * 0.8, 0.6, 0.2))
		tag.r = 0.0
	# cavanhaque
	tag.r = 1.0
	for i in 26:
		var p := Vector3(rng.randf_range(-0.45, 0.45), -2.15, rng.randf_range(4.3, 5.15))
		var l := rng.randf_range(1.6, 3.4)
		_lock([p, p + Vector3(0, -l * 0.4, 0.1), p + Vector3(p.x * 0.6, -l * 0.8, -l * 0.35), p + Vector3(p.x * 0.4, -l, -l * 0.95)], Vector3.RIGHT, 0.18, mane.darkened(rng.randf() * 0.2), 0.0, Vector3.BACK, Vector3(signf(p.x) * 0.5, 0.65, 0.55))
	tag.r = 0.0
	# juba: camadas de fios que nascem em volta do crânio e escorrem pelo pescoço
	for lyr in 8:
		var n := 25
		for i in n:
			var a := TAU * (i + 0.5 * (lyr % 2) + rng.randf_range(-0.3, 0.3)) / n
			if absf(wrapf(a, -PI, PI)) < 0.40:
				continue
			var d := Vector3(sin(a), cos(a), 0)
			var x := Vector3(cos(a), -sin(a), 0)
			var z := 0.15 - lyr * 0.72
			var l := rng.randf_range(2.8, 5.2)
			var puff := rng.randf_range(0.55, 1.15)
			var o := Vector3(0, 0.12, z)
			_lock([d * 1.22 + o, d * (1.30 + puff) + o + Vector3(0, 0, -l * 0.10), d * (1.25 + puff) + x * rng.randf_range(-0.3, 0.3) + o + Vector3(0, 0, -l * 0.62), d * (1.45 + puff * 0.35) + x * rng.randf_range(-0.5, 0.5) + o + Vector3(0, -0.15, -l)], x, rng.randf_range(0.22, 0.34), mane.darkened(rng.randf() * 0.22), 0.0, d)
	st.index()
	return st.commit()


func _limb(a: Vector3, b: Vector3, ra: float, rb: float, col: Color, back: float) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3(0.2, 0.1, 1.0)).normalized()
	var y := d.cross(x)
	for k in 7:
		var p := x * cos(TAU * k / 7.0) + y * sin(TAU * k / 7.0)
		var q := x * cos(TAU * (k + 1) / 7.0) + y * sin(TAU * (k + 1) / 7.0)
		for v in [[a, p, ra], [b, p, rb], [b, q, rb], [a, p, ra], [b, q, rb], [a, q, ra]]:
			_v(v[0] + v[1] * v[2], v[1], col, back)


func _ready() -> void:
	mat.shader = load("res://shaders/dragao.gdshader")
	body = MeshInstance3D.new()
	body.material_override = mat
	body.custom_aabb = AABB(Vector3(-900, -300, -900), Vector3(1800, 600, 1800))
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)


# mora em cima da floresta de pilares mais próxima
func _nest(a: Vector2) -> void:
	var w = main.world
	var s = main.serra
	var c := Vector2i(int(floor(a.x / s.CELL)), int(floor(a.y / s.CELL)))
	var bd := INF
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var l: Array = s.at_cell(c + Vector2i(dx, dz))
			if l.size() < 5:
				continue
			var m := Vector2.ZERO
			var hi := 0.0
			for o in l:
				m += o[0] / l.size()
				hi = maxf(hi, o[1] + o[3] * 0.80)
			if a.distance_to(m) < bd:
				bd = a.distance_to(m)
				home = m
				alt = hi
	greet = false
	at = 700.0 + fposmod(home.x, 900.0)


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	if main == null or main.world == null or main.serra == null:
		return
	var w = main.world
	var on: bool = main.started and not main.testing and not w.empty and not main.espaco.on and main.corte.kind == "" and main.epilogo.kind == ""
	visible = on and not main.in_room
	if not on:
		ride = false
		return
	var p = main.player
	var a: Vector2 = w.to_abs(p.global_position)
	if planet != w.planet:
		planet = w.planet
		near_mesh = _dragon(COLORS[planet])
		far_mesh = _dragon_far(COLORS[planet])
		body.mesh = far_mesh
		mat.set_shader_parameter("grain", w.ground_mat.get_shader_parameter("grain"))
		home = Vector2(INF, INF)
		ride = false
	if not ride and (home.x == INF or a.distance_to(home) > 2300.0):
		_nest(a)
	if home.x == INF:
		body.visible = false
	else:
		body.visible = true
		_dragon_tick(delta, p)
	_flyers(delta, p, on)


func head_at() -> Vector3:
	return body.global_position + frame(-1.0).origin


func _dragon_tick(delta: float, p) -> void:
	var w = main.world
	# com alguém em cima ele se anima
	pace = lerpf(pace, 34.0 if ride else 17.0, 1.0 - exp(-0.6 * delta))
	at += pace * delta
	body.global_position = Vector3(home.x - w.ox, alt, home.y - w.oz)
	mat.set_shader_parameter("at", at)
	Tinta.poe(mat, "orbit", orbit)
	Tinta.poe(mat, "mist", w.sky_mat.sky_horizon_color)
	Tinta.poe(mat, "sky_light", w.sky_mat.sky_horizon_color.lerp(w.sky_mat.sky_top_color, 0.45))
	_cara(delta, p)
	var f := frame(1.2)
	var seat := body.global_position + f.origin + f.basis.y * 1.95
	var d: float = p.global_position.distance_to(body.global_position + frame(0.0).origin)
	var cd: float = main.camera.global_position.distance_to(body.global_position + frame(LEN * 0.35).origin)
	if body.mesh == near_mesh and cd > 330.0:
		body.mesh = far_mesh
	elif body.mesh == far_mesh and cd < 290.0:
		body.mesh = near_mesh
	roar_t -= delta
	if d < 260.0 and roar_t <= 0.0:
		roar_t = randf_range(22.0, 45.0)
		ruge = 1.9
		main.fx.sound("dragao", randf_range(0.92, 1.06), lerpf(-1.0, -16.0, clampf(d / 260.0, 0.0, 1.0)))
	if d < 90.0 and not greet:
		greet = true
		if not main.progress.n.has("dragao"):
			main.progress.n["dragao"] = 1
			main._gain(120 + 40 * w.planet)
			main._msg("DRAGÃO DO ALTO\nEle finge que não te viu.", 5.0)
	if ride:
		ride_t += delta
		p.velocity = Vector3.ZERO
		p.flying = true
		p.grounded = false
		p.global_transform = Transform3D(Basis(-f.basis.x, f.basis.y, -f.basis.z).orthonormalized(), seat - f.basis.y * 0.03)
		p.play("p/monta", 1.0, false, 0.3)
		var out: bool = main.btn["pulo"]
		if ride_t > 0.8 and out or is_instance_valid(main.enemy) or p.dead or main.talking:
			leave(p, f)
		elif fmod(ride_t, 16.0) < delta and ride_t > 3.0 and main.barks.is_empty():
			main.bark(["[Dragão]" + TALK[int(ride_t / 16.0) % TALK.size()]])


# A CARA VIVE: pisca (às vezes duas seguidas), segue com o olho quem chega perto, respira de boca entreaberta e abre tudo no rugido
var pisca_t := 3.0
var pisca := 0.0
var fecha := 0.0
var de_novo := false
var boca := 0.2
var ruge := 0.0
var orelha := 0.0
var sacode := 0.0
var sacode_t := 4.0
var olha := Vector3(0, 0, 30)
func _cara(delta: float, p) -> void:
	pisca_t -= delta
	if pisca_t <= 0.0:
		fecha = 1.0
		if pisca_t < -0.13:
			fecha = 0.0
			pisca_t = 0.16 if not de_novo and randf() < 0.22 else randf_range(2.6, 6.5)
			de_novo = pisca_t < 0.2
	pisca = move_toward(pisca, fecha, delta * (11.0 if fecha > pisca else 6.0))
	ruge = maxf(0.0, ruge - delta)
	var c := frame(0.0)
	var q: Vector3 = c.affine_inverse() * (p.global_position + Vector3(0, 1.2, 0) - body.global_position)
	# só dá bola para quem está perto e na frente do ombro; senão olha para onde vai
	var liga: bool = not ride and q.length() < 120.0 and q.z > -14.0
	olha = olha.lerp(q if liga else Vector3(sin(at * 0.03) * 9.0, sin(at * 0.021) * 4.0, 30.0), 1.0 - exp(-5.0 * delta))
	var fala: bool = ride and main.bark_t > 0.0
	var alvo := 0.16 + 0.07 * sin(at * 0.11)
	if ruge > 0.0:
		alvo = 1.0 + 0.06 * sin(ruge * 60.0)
	elif fala:
		alvo = 0.25 + 0.25 * absf(sin(ruge + Time.get_ticks_msec() * 0.009))
	boca = lerpf(boca, alvo, 1.0 - exp(-(9.0 if alvo > boca else 5.0) * delta))
	# rugindo ele franze: o olho aperta sem fechar
	mat.set_shader_parameter("pisca", maxf(pisca, 0.42 * clampf(ruge * 2.0, 0.0, 1.0)))
	mat.set_shader_parameter("boca", boca)
	# orelha: deita no rugido e no voo ligeiro, e calma dá uma sacudida de vez em quando
	sacode_t -= delta
	if sacode_t < 0.0:
		sacode_t = randf_range(3.5, 9.0)
		sacode = 1.0
	sacode = maxf(0.0, sacode - delta * 2.2)
	orelha = lerpf(orelha, 1.0 if ruge > 0.0 else (0.45 if ride else 0.0), 1.0 - exp(-7.0 * delta))
	mat.set_shader_parameter("orelha", orelha + 0.30 * sin(sacode * 19.0) * sacode)
	mat.set_shader_parameter("olha", olha)


func near() -> bool:
	if home.x == INF or ride or not body.visible:
		return false
	return main.player.global_position.distance_to(body.global_position + frame(1.2).origin) < 15.0


func mount() -> void:
	ride = true
	ride_t = 0.0
	ruge = 1.2
	main.player.turbo = 0.0
	main.fx.sound("dragao", 1.12, -3.0)
	main.ajustes.buzz(60)
	main.aventura.add("dragoes")
	main._msg("Segura firme!\n(Pular para soltar)", 3.0)


func leave(p, f: Transform3D) -> void:
	ride = false
	p.rotation = Vector3(0, atan2(-f.basis.z.x, -f.basis.z.z), 0)
	p.velocity = f.basis.z * 34.0 + Vector3(0, 9, 0)
	p.flying = true
	p.turbo = 0.5
	main.fx.sound("whoosh", 0.8)


# ---------------------------------------------------------------- lutadores de passagem
var guys: Array = []       # [nó, tempo, lado, giro, fala, rastro]
var next_t := 25.0
const NAMES := ["Tião Foguete", "Lia do Vento", "Zeca Rasante", "Duda", "Mestre Cuco", "Rita Raio", "Bento", "Nana"]
const HI := ["Tá com o freio de mão puxado, é?", "Bonita capa! Era de cortina?", "Última padaria antes do mar paga o pão!", "Não olha para baixo! ...Tô brincando, olha, tá lindo.", "Eu também tô perdido! Tchau!", "Sua mãe sabe que você voa sem casaco?", "Vai na frente. Eu finjo que deixei.", "Passarinho às duas horas! ...Não, às outras duas!"]


func _flyers(delta: float, p, on: bool) -> void:
	next_t -= delta
	var free: bool = on and p.flying and p.velocity.length() > 16.0 and p.altitude() > 14.0 and not is_instance_valid(main.enemy) and not main.talking and not ride and not main.corrida.on
	if free and next_t <= 0.0 and guys.is_empty():
		next_t = randf_range(70.0, 130.0)
		_send(p)
	for g in guys.duplicate():
		_guy(g, delta, p)


func _send(p) -> void:
	var n := 1 if main.gfx == 0 or randf() < 0.6 else 2
	for i in n:
		var g = main.elenco.pega_voador()
		if g == null:
			if i > 0:
				break       # o segundo só vem se já estiver pronto
			g = CharacterBody3D.new()
			g.set_script(load("res://scripts/voador.gd"))
			main.add_child(g)
			g.setup(main, NAMES[randi() % NAMES.size()])
			main.elenco.segura(g)
		main.lab.nota("voador")
		var side := (1.0 if randf() < 0.5 else -1.0) * (1.0 if i == 0 else -1.0)
		var b: Basis = p.global_transform.basis
		g.global_position = p.global_position + b.z * (38.0 + i * 16.0) + b.x * side * 14.0 + Vector3(0, -7, 0)
		g.velocity = p.velocity
		guys.append([g, 0.0, side, 0.0, HI[randi() % HI.size()] if i == 0 else ""])


func _guy(g: Array, delta: float, p) -> void:
	var n = g[0]
	if not is_instance_valid(n):
		guys.erase(g)
		return
	g[1] += delta
	var t: float = g[1]
	var v: Vector3 = p.velocity if p.velocity.length() > 14.0 else -p.global_transform.basis.z * 14.0
	var f := v.normalized()
	var r := f.cross(Vector3.UP).normalized()
	if main.talking or is_instance_valid(main.enemy):
		t = maxf(t, 12.0)
		g[1] = t
	# alcança, emparelha balançando, faz a graça, acelera e vai embora em curva
	var want: Vector3
	if t < 11.0:
		var slot: Vector3 = p.global_position + f * (2.5 + 2.0 * sin(t * 0.7)) + r * g[2] * (5.2 + 1.0 * sin(t * 1.1)) + Vector3(0, 0.6 + 1.1 * sin(t * 0.9 + 1.0), 0)
		want = v + (slot - n.global_position) * 1.5
		var lim: float = v.length() + 46.0
		if want.length() > lim:
			want = want.normalized() * lim
	else:
		var u := t - 11.0
		want = (f + r * g[2] * minf(u * 0.5, 1.4) + Vector3(0, minf(u * 0.4, 0.9), 0)).normalized() * (v.length() + 30.0 + 60.0 * minf(u, 2.0))
	n.fly(want, delta, p, t > 6.6 and t < 7.9 or t > 11.2 and t < 12.2)
	if g[4] != "" and t > 3.2 and n.global_position.distance_to(p.global_position) < 14.0:
		if main.barks.is_empty() and main.bark_t <= 0.0:
			main.bark(["[%s]%s" % [n.who, g[4]]])
		g[4] = ""
	if t > 11.0 and t - delta <= 11.0:
		main.fx.sound("sonic", 1.2, -6.0)
	if t > 17.0:
		n.queue_free()
		guys.erase(g)
