extends RefCounted
# A FORJA. Cada espada é uma peça só dela: lâmina, guarda, cabo, pomo e bainha. Nada é dividido entre duas.
# Medida: a ponta está em +Z (z = 1), a guarda em z = -0.46, o cabo vai até z = -0.80. O fio olha para -X, o dorso para +X.
const Look = preload("res://scripts/look.gd")
static var pronto := {}


# lâmina de perfil livre. f: fatias [z, x do fio, x do dorso, grossura]; dupla: corta dos dois lados
static func lam(f: Array, dupla := false, vazado := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var perfil: Array = [[0.0, 0.0], [0.30, 0.80], [0.44, 1.0 - vazado], [0.56, 1.0 - vazado], [0.70, 0.80], [1.0, 0.0]] if dupla else [[0.0, 0.0], [0.34, 0.72], [0.40, 0.95 - vazado], [0.80, 1.0], [1.0, 0.55]]
	var sec := func(q: Array) -> Array:
		var r := []
		for p in perfil:
			r.append(Vector3(lerpf(q[1], q[2], p[0]), q[3] * p[1], q[0]))
		for i in range(perfil.size() - 1, -1, -1):
			if perfil[i][1] > 0.0:
				r.append(Vector3(lerpf(q[1], q[2], perfil[i][0]), -q[3] * perfil[i][1], q[0]))
		return r
	var a: Array = sec.call(f[0])
	_tampa(st, a, true)
	for i in range(1, f.size()):
		var b: Array = sec.call(f[i])
		_liga(st, a, b)
		a = b
	_tampa(st, a, false)
	st.generate_normals()
	return st.commit()


static func _liga(st: SurfaceTool, a: Array, b: Array) -> void:
	var n := a.size()
	for j in n:
		var q := [a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]]
		for t in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[t])


static func _tampa(st: SurfaceTool, a: Array, vira: bool) -> void:
	var c := Vector3.ZERO
	for p in a:
		c += p
	c /= a.size()
	for j in a.size():
		for v in ([a[(j + 1) % a.size()], a[j], c] if vira else [a[j], a[(j + 1) % a.size()], c]):
			st.add_vertex(v)


# cano que segue um caminho qualquer. r: raio (ou [de lado, de altura]) por ponto. quina: faces retas
static func cano(c: Array, r: Array, S := 10, quina := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if quina:
		st.set_smooth_group(-1)
	var ant := []
	var lado := Vector3.ZERO
	for i in c.size():
		var d: Vector3 = ((c[mini(i + 1, c.size() - 1)] as Vector3) - c[maxi(i - 1, 0)]).normalized()
		if lado == Vector3.ZERO:
			lado = d.cross(Vector3.UP) if absf(d.y) < 0.9 else d.cross(Vector3.RIGHT)
		lado = (lado - d * lado.dot(d)).normalized()
		var alto := lado.cross(d).normalized()
		var rx: float = r[i][0] if r[i] is Array else r[i]
		var ry: float = r[i][1] if r[i] is Array else r[i]
		var an := []
		for j in S:
			var a := TAU * j / S
			an.append((c[i] as Vector3) + lado * cos(a) * rx + alto * sin(a) * ry)
		if i > 0:
			_liga(st, ant, an)
		else:
			_tampa(st, an, true)
		ant = an
	_tampa(st, ant, false)
	st.generate_normals()
	return st.commit()


static func reto(p: Array, S := 12, quina := false) -> ArrayMesh:      # [z, de lado, de altura]
	return cano(p.map(func(q): return Vector3(0, 0, q[0])), p.map(func(q): return [q[1], q[2]]), S, quina)


static func anel(o: Vector3, r: float, g: float, eixo := Vector3.UP, N := 16) -> ArrayMesh:
	var u := eixo.cross(Vector3.BACK if absf(eixo.z) < 0.9 else Vector3.RIGHT).normalized()
	var v := eixo.cross(u).normalized()
	var c := []
	for i in N + 1:
		c.append(o + u * cos(TAU * i / N) * r + v * sin(TAU * i / N) * r)
	return cano(c, c.map(func(_q): return g), 6)


# pedaço de gelo ou de pedra: um prisma torto que afina
static func lasca(de: Vector3, ate: Vector3, r: float) -> ArrayMesh:
	return cano([de, de.lerp(ate, 0.30), ate], [r * 0.7, r, r * 0.04], 5, true)


# volta de fita em torno do cabo
static func fita(z0: float, z1: float, r: float, voltas: int, g := 0.0045) -> ArrayMesh:
	var c := []
	var N := voltas * 8
	for i in N + 1:
		var a := TAU * voltas * i / N
		c.append(Vector3(cos(a) * r, sin(a) * r, lerpf(z0, z1, float(i) / N)))
	return cano(c, c.map(func(_q): return g), 5)


# cada espada: lista de [malha, cor, brilha?]. `cor` é índice em `Espadas.L[id]["cor"]` ou uma Color
static func pecas(id: String) -> Array:
	if pronto.has(id):
		return pronto[id]
	var r := []
	match id:
		"geada":
			# agulha de gelo de quatro quinas. O gelo cresceu em volta da mão e virou a guarda
			r.append([cano([Vector3(0, 0, -0.44), Vector3(0, 0, -0.10), Vector3(0, 0, 0.45), Vector3(0, 0, 0.82), Vector3(0, 0, 1.0)], [[0.034, 0.017], [0.028, 0.015], [0.021, 0.012], [0.014, 0.009], [0.001, 0.001]], 4, true), 0])
			r.append([cano([Vector3(0, 0, -0.40), Vector3(0, 0, 0.55)], [[0.007, 0.0185], [0.002, 0.0125]], 4, true), 9])
			for q in [[-0.018, -0.20, -0.085, -0.05, 0.017], [0.020, -0.02, 0.075, 0.12, 0.014], [-0.016, 0.16, -0.055, 0.28, 0.011], [0.013, 0.34, 0.042, 0.44, 0.008], [0.02, -0.30, 0.10, -0.20, 0.018]]:
				r.append([lasca(Vector3(q[0], 0, q[1]), Vector3(q[2], 0, q[3]), q[4]), 0])
			for q in [[-0.16, 0.02, -0.30], [0.15, -0.02, -0.34], [-0.10, 0.07, -0.36], [0.10, 0.06, -0.33], [-0.09, -0.07, -0.34], [0.09, -0.07, -0.37], [-0.12, 0.0, -0.58], [0.07, 0.03, -0.60]]:
				r.append([lasca(Vector3(q[0] * 0.10, q[1] * 0.2, -0.47), Vector3(q[0], q[1], q[2]), 0.026), 1])
			r.append([reto([[-0.47, 0.030, 0.026], [-0.50, 0.019, 0.017], [-0.64, 0.016, 0.015], [-0.76, 0.019, 0.017]], 6, true), 2])
			r.append([fita(-0.51, -0.74, 0.0185, 7, 0.0035), 1])
			r.append([lasca(Vector3(0, 0, -0.75), Vector3(0.006, 0, -0.88), 0.028), 0])
		"folha":
			# folha de salgueiro: fina no pé, gorda no meio. Cabo de bambu. São duas iguais
			var f := []
			for i in 15:
				var u := i / 14.0
				var g := pow(sin(PI * pow(lerpf(0.10, 1.0, u), 1.25)), 0.75)
				var z := lerpf(-0.40, 1.0, u)
				var cu := 0.10 * u * u
				f.append([z, cu - 0.088 * g - 0.002, cu + 0.052 * g + 0.002, 0.004 + 0.008 * (1.0 - u)])
			r.append([lam(f), 0])
			r.append([cano([Vector3(0, 0, -0.40), Vector3(0.012, 0, 0.1), Vector3(0.04, 0, 0.55), Vector3(0.088, 0, 0.94)], [[0.010, 0.013], [0.007, 0.012], [0.004, 0.009], [0.001, 0.004]], 6), 1])
			for q in [[-0.05, -0.17], [0.05, -0.13], [-0.03, 0.10], [0.055, 0.14], [-0.02, 0.36], [0.075, 0.40]]:
				r.append([cano([Vector3(0.012, 0, q[1]), Vector3(q[0], 0, q[1] + 0.11)], [[0.003, 0.011], [0.0008, 0.005]], 4), 1])
			r.append([cano([Vector3(-0.075, 0.0, -0.36), Vector3(-0.035, 0.0, -0.43), Vector3(0, 0, -0.455), Vector3(0.05, 0, -0.44), Vector3(0.085, 0, -0.49)], [0.002, 0.011, 0.024, 0.012, 0.002], 6), 1])
			r.append([reto([[-0.45, 0.023, 0.021], [-0.53, 0.019, 0.018], [-0.540, 0.0235, 0.022], [-0.55, 0.019, 0.018], [-0.65, 0.018, 0.017], [-0.66, 0.0235, 0.022], [-0.67, 0.0185, 0.0175], [-0.77, 0.0185, 0.0175], [-0.78, 0.023, 0.021], [-0.80, 0.020, 0.019]], 9), 2])
			r.append([cano([Vector3(0, 0, -0.79), Vector3(0.02, 0, -0.86), Vector3(0.012, 0, -0.94), Vector3(0.03, 0, -1.02)], [0.006, 0.004, 0.004, 0.001], 5), 1])
		"mare":
			# sabre largo; o dorso é a crista de uma onda atrás da outra
			var f := []
			for i in 29:
				var u := i / 28.0
				var cu := 0.24 * u * u
				var onda := absf(sin(u * PI * 4.5)) * 0.030 * (1.0 - smoothstep(0.84, 1.0, u)) * smoothstep(0.02, 0.2, u)
				var g := lerpf(0.046, 0.082, smoothstep(0.15, 0.74, u)) * pow(1.0 - pow(u, 7.0), 0.7)
				f.append([lerpf(-0.44, 1.0, u) - 0.035 * u, cu - g, cu + 0.024 * (1.0 - pow(u, 6.0)) + onda + 0.001, 0.011 - 0.005 * u])
			r.append([lam(f), 0])
			var e := []
			for i in 13:
				var u := i / 12.0
				e.append(Vector3(0.24 * u * u - 0.004, 0, lerpf(-0.42, 0.72, u)))
			e = e.slice(0, 10)
			r.append([cano(e, e.map(func(q): return [0.006 * (1.0 - q.z * 0.8), 0.0125 - 0.003 * q.z]), 4), 9])
			# guarda: a onda quebra por cima da mão
			var o := []
			for i in 15:
				var a := lerpf(-0.6, 4.6, i / 14.0)
				var rr := 0.070 * (1.0 - i / 18.0)
				o.append(Vector3(-0.085 - cos(a) * rr, 0, -0.50 + sin(a) * rr))
			r.append([cano([Vector3(0.05, 0, -0.45), Vector3(0, 0, -0.455), Vector3(-0.05, 0, -0.47)] + o, [[0.004, 0.012], [0.018, 0.028], [0.017, 0.028]] + range(15).map(func(i): return [0.016 * (1.0 - i / 16.0), 0.024 * (1.0 - i / 18.0)]), 8), 1])
			r.append([cano([Vector3(0, 0, -0.46), Vector3(0.004, 0, -0.60), Vector3(-0.012, 0, -0.74), Vector3(-0.045, 0, -0.82)], [[0.020, 0.018], [0.0175, 0.0165], [0.020, 0.018], [0.022, 0.020]], 10), 2])
			for z in [-0.52, -0.57, -0.62, -0.67, -0.72]:
				r.append([anel(Vector3(0.002 - 0.018 * smoothstep(-0.62, -0.74, z), 0, z), 0.0195, 0.0035, Vector3.BACK, 10), 1])
			r.append([anel(Vector3(-0.062, 0, -0.845), 0.024, 0.007), 1])
		"sino":
			# régua de bronze, ponta em bisel, argolas soltas no dorso. O pomo é um sino de verdade
			r.append([lam([[-0.44, -0.050, 0.050, 0.013], [0.0, -0.056, 0.054, 0.013], [0.60, -0.064, 0.060, 0.012], [0.80, -0.068, 0.062, 0.011], [0.90, -0.052, 0.062, 0.009], [1.0, 0.040, 0.058, 0.004]], false, 0.25), 0])
			for i in 7:
				var z := -0.28 + i * 0.155
				r.append([anel(Vector3(0.070, 0, z), 0.021, 0.0042, Vector3.BACK, 12), 1])
			for z in [-0.36, -0.12, 0.12, 0.36, 0.60]:
				r.append([reto([[z, 0.012, 0.0145], [z + 0.10, 0.012, 0.0145]], 4, true), 9])
			r.append([reto([[-0.43, 0.050, 0.020], [-0.45, 0.094, 0.030], [-0.475, 0.094, 0.030], [-0.49, 0.045, 0.024]], 8, true), 1])
			r.append([reto([[-0.49, 0.0195, 0.018], [-0.72, 0.0185, 0.017]], 10), 2])
			r.append([fita(-0.50, -0.71, 0.0200, 8, 0.004), Color(0.62, 0.20, 0.14)])
			r.append([reto([[-0.715, 0.010, 0.010], [-0.73, 0.022, 0.022], [-0.75, 0.034, 0.034], [-0.80, 0.041, 0.041], [-0.84, 0.052, 0.052], [-0.85, 0.052, 0.052], [-0.845, 0.040, 0.040]], 14), 0])
			r.append([cano([Vector3(0, 0, -0.80), Vector3(0, 0, -0.87)], [0.008, 0.013], 8), 1])
		"bigorna":
			# um bloco. Quadrada na ponta, lascada, com o buraco por onde passava a corrente
			r.append([lam([[-0.42, -0.070, 0.070, 0.026], [-0.34, -0.118, 0.092, 0.030], [0.10, -0.128, 0.096, 0.029], [0.16, -0.112, 0.096, 0.029], [0.21, -0.130, 0.096, 0.028], [0.62, -0.136, 0.098, 0.026], [0.68, -0.120, 0.098, 0.026], [0.72, -0.138, 0.098, 0.025], [0.93, -0.142, 0.096, 0.024], [1.0, -0.118, 0.040, 0.020]]), 0])
			r.append([lam([[-0.30, 0.050, 0.104, 0.036], [0.88, 0.056, 0.106, 0.031]]), 1])
			r.append([anel(Vector3(0.010, 0, 0.80), 0.036, 0.013, Vector3.UP, 12), 1])
			for z in [-0.20, 0.05, 0.30, 0.55]:
				for y in [1.0, -1.0]:
					r.append([cano([Vector3(0.078, 0.028 * y, z), Vector3(0.078, 0.042 * y, z)], [0.014, 0.010], 6), 9])
			r.append([lam([[-0.50, -0.105, 0.105, 0.034], [-0.42, -0.105, 0.105, 0.038]]), 1])
			r.append([reto([[-0.49, 0.024, 0.023], [-0.80, 0.022, 0.021]], 8), 2])
			r.append([fita(-0.51, -0.79, 0.0245, 6, 0.006), Color(0.46, 0.36, 0.26)])
			r.append([reto([[-0.79, 0.030, 0.030], [-0.80, 0.044, 0.044], [-0.86, 0.044, 0.044], [-0.875, 0.028, 0.028]], 6, true), 1])
			for i in 3:
				r.append([anel(Vector3(0, 0, -0.895 - i * 0.042), 0.022, 0.0065, Vector3.UP if i % 2 == 0 else Vector3.RIGHT, 10), 1])
		"brasa":
			# saiu do fogo antes da hora: fio serrilhado de chama, trincas acesas, o miolo ainda vivo
			var f := []
			for i in 25:
				var u := i / 24.0
				var cu := 0.09 * sin(u * 2.6)
				var dente := (0.030 if i % 4 == 1 else (0.012 if i % 4 == 2 else 0.0)) * (1.0 - u * 0.6)
				f.append([lerpf(-0.44, 1.0, u) - 0.0, cu - (0.052 + 0.016 * sin(u * 9.0)) * pow(1.0 - pow(u, 5.0), 0.8) - dente, cu + 0.040 * (1.0 - pow(u, 4.0)) + 0.001, 0.013 - 0.006 * u])
			r.append([lam(f), 0])
			var tr := []
			for i in 15:
				var u := i / 14.0
				tr.append(Vector3(0.09 * sin(u * 2.6 * 0.86) + (0.014 if i % 2 == 0 else -0.012), 0, lerpf(-0.42, 0.80, u)))
			r.append([cano(tr, tr.map(func(q): return [0.0065 * (1.1 - q.z), 0.0150 - 0.005 * q.z]), 4, true), 9])
			for i in [2, 5, 8, 11]:
				r.append([cano([tr[i], tr[i] + Vector3(-0.045, 0, 0.055)], [[0.004, 0.0135], [0.001, 0.007]], 4, true), 9])
			for lado in [1.0, -1.0]:
				r.append([cano([Vector3(0, 0, -0.46), Vector3(0.055 * lado, 0, -0.47), Vector3(0.095 * lado, 0, -0.43), Vector3(0.090 * lado, 0, -0.36), Vector3(0.115 * lado, 0, -0.30)], [0.026, 0.019, 0.015, 0.010, 0.001], 6, true), 1])
			r.append([reto([[-0.47, 0.021, 0.019], [-0.60, 0.018, 0.017], [-0.76, 0.020, 0.018]], 8), 2])
			r.append([fita(-0.49, -0.75, 0.0205, 5, 0.007), Color(0.30, 0.24, 0.22)])
			r.append([cano([Vector3(0, 0, -0.755), Vector3(0, 0, -0.79), Vector3(0, 0, -0.84), Vector3(0, 0, -0.86)], [0.016, 0.030, 0.026, 0.006], 6, true), 9])
		"nanquim":
			# comprida, fina, de um aço que não devolve luz. A guarda é uma mancha de tinta que secou
			var f := []
			for i in 21:
				var u := i / 20.0
				var cu := 0.150 * u * u
				f.append([lerpf(-0.44, 1.0, u), cu - lerpf(0.040, 0.034, u) * (1.0 - pow(maxf(u - 0.86, 0.0) / 0.14, 2.0) * 0.0) * pow(1.0 - pow(u, 14.0), 0.7), cu + lerpf(0.030, 0.026, u) * pow(1.0 - pow(maxf(u - 0.88, 0.0) / 0.12, 1.4), 1.0) + 0.0006, 0.0125 - 0.004 * u])
			r.append([lam(f), 0])
			var fio := []
			for i in 21:
				var u := i / 20.0
				fio.append(Vector3(0.150 * u * u - lerpf(0.040, 0.034, u) * pow(1.0 - pow(u, 14.0), 0.7) + 0.003 + 0.004 * sin(u * 26.0), 0, lerpf(-0.42, 0.985, u)))
			r.append([cano(fio, fio.map(func(_q): return [0.0055, 0.0030]), 4), 9])
			var st := []
			for i in 26:
				var a := TAU * i / 25.0
				st.append(0.066 + 0.013 * sin(a * 3.0 + 0.6) + 0.008 * sin(a * 7.0) + 0.006 * sin(a * 5.0 + 2.0))
			r.append([_mancha(st, 0.011, -0.462), 1])
			r.append([reto([[-0.44, 0.032, 0.017], [-0.455, 0.034, 0.019]], 10), 1])
			r.append([reto([[-0.47, 0.022, 0.018], [-0.66, 0.0195, 0.0165], [-0.90, 0.021, 0.0175]], 10), 2])
			for i in 8:
				var z := -0.50 - i * 0.050
				for y in [1.0, -1.0]:
					r.append([cano([Vector3(-0.012, 0.019 * y, z), Vector3(0, 0.0205 * y, z - 0.013), Vector3(0.012, 0.019 * y, z)], [0.0012, 0.0055, 0.0012], 5), Color(0.86, 0.80, 0.68)])
			r.append([reto([[-0.895, 0.024, 0.020], [-0.925, 0.024, 0.020], [-0.94, 0.012, 0.010]], 10), 1])
		_:
			# VENTO: reta, dois fios, fina na cintura. Atrás da guarda, duas asas; no pomo, a fita que mostra para onde ele sopra
			r.append([lam([[-0.44, -0.040, 0.040, 0.012], [-0.20, -0.050, 0.050, 0.0125], [0.15, -0.044, 0.044, 0.012], [0.50, -0.054, 0.054, 0.011], [0.76, -0.060, 0.060, 0.009], [0.90, -0.036, 0.036, 0.007], [1.0, -0.001, 0.001, 0.001]], true, 0.45), 0])
			r.append([cano([Vector3(0, 0, -0.40), Vector3(0, 0, 0.60)], [[0.0045, 0.0105], [0.0015, 0.0085]], 4), 9])
			for lado in [1.0, -1.0]:
				for k in 3:
					var g := 1.0 - k * 0.24
					r.append([cano([Vector3(0, 0, -0.462), Vector3(0.050 * g * lado, 0, -0.475 + 0.010 * k), Vector3(0.105 * g * lado, 0, -0.445 + 0.025 * k), Vector3(0.150 * g * lado, 0, -0.375 + 0.035 * k), Vector3(0.165 * g * lado, 0, -0.300 + 0.03 * k)], [[0.014, 0.016], [0.013, 0.012], [0.014, 0.009], [0.010, 0.006], [0.001, 0.001]], 6), 1])
			r.append([reto([[-0.43, 0.020, 0.015], [-0.462, 0.026, 0.024], [-0.49, 0.018, 0.018]], 10), 1])
			r.append([reto([[-0.485, 0.0175, 0.016], [-0.62, 0.0195, 0.018], [-0.77, 0.0165, 0.015]], 10), 2])
			r.append([fita(-0.50, -0.76, 0.0195, 9, 0.003), 1])
			r.append([anel(Vector3(0, 0, -0.80), 0.028, 0.008), 1])
			for k in 2:
				var c := []
				for i in 11:
					var u := i / 10.0
					c.append(Vector3(0.018 * (1 - 2 * k) + 0.05 * sin(u * 5.0 + k) * u, 0.02 * sin(u * 4.0 + 2.0 * k) * u, -0.825 - 0.36 * u * (1.0 - 0.18 * k)))
				r.append([cano(c, range(11).map(func(i): return [0.013 * (1.0 - i / 14.0), 0.002]), 4), Color(0.36, 0.72, 0.92)])
	pronto[id] = r
	return r


static func _mancha(raios: Array, g: float, z: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := []
	var b := []
	var n := raios.size() - 1
	for i in n:
		var an := TAU * i / n
		var p := Vector3(cos(an) * raios[i], sin(an) * raios[i] * 0.80, 0)
		a.append(p + Vector3(0, 0, z - g))
		b.append(p + Vector3(0, 0, z + g))
	_liga(st, a, b)
	_tampa(st, a, true)
	_tampa(st, b, false)
	st.generate_normals()
	return st.commit()


# onde cada uma dorme no corpo: costas, quadril (esquerdo) ou rim (deitadas atrás da cintura)
const DORME := {"": "costas", "geada": "quadril", "folha": "rim", "mare": "quadril", "sino": "costas", "bigorna": "costas", "brasa": "quadril", "nanquim": "quadril"}


# a casa dela. Fica no corpo mesmo quando a lâmina está fora
static func casa(id: String) -> Array:
	var ch := "casa_" + id
	if pronto.has(ch):
		return pronto[ch]
	var r := []
	var curva := func(k: float, folga: float, z0: float, z1: float, N := 12) -> Array:
		var c := []
		for i in N + 1:
			var z := lerpf(z0, z1, float(i) / N)
			var u := (z + 0.44) / 1.44
			c.append(Vector3(k * u * u + folga, 0, z))
		return c
	match id:
		"geada":
			# um tubo de gelo com a sombra da lâmina lá dentro
			r.append([cano([Vector3(0, 0, -0.42), Vector3(0, 0, -0.36), Vector3(0, 0, 0.5), Vector3(0, 0, 1.0), Vector3(0, 0, 1.10)], [[0.052, 0.036], [0.046, 0.032], [0.036, 0.026], [0.026, 0.020], [0.002, 0.002]], 6, true), Color(0.62, 0.84, 0.95)])
			for z in [-0.36, 0.10, 0.56]:
				r.append([reto([[z, 0.054 - 0.014 * (z + 0.36), 0.040 - 0.010 * (z + 0.36)], [z + 0.05, 0.053 - 0.014 * (z + 0.36), 0.039 - 0.010 * (z + 0.36)]], 6, true), 2])
			# a correia com que ela foi carregada, ainda com o nó
			var co := Color(0.36, 0.22, 0.14)
			r.append([cano([Vector3(0.050, 0, -0.33), Vector3(0.12, 0.02, -0.22), Vector3(0.15, 0.03, 0.02), Vector3(0.12, 0.02, 0.28), Vector3(0.042, 0, 0.42)], [[0.013, 0.004]].map(func(_x): return [0.013, 0.004]) + [[0.013, 0.004], [0.013, 0.004], [0.013, 0.004], [0.013, 0.004]], 6), co])
			r.append([cano([Vector3(0.135, 0.030, -0.005), Vector3(0.150, 0.042, 0.030), Vector3(0.158, 0.028, 0.055)], [0.016, 0.024, 0.014], 6), co])
			for k in [-1.0, 1.0]:
				r.append([cano([Vector3(0.152, 0.034, 0.03), Vector3(0.185, 0.036, 0.04 + 0.035 * k), Vector3(0.205, 0.022, 0.05 + 0.075 * k)], [[0.009, 0.004], [0.010, 0.004], [0.007, 0.003]], 5), co])
			for q in [[0.03, -0.20, 0.085, -0.03, 0.020], [-0.03, 0.22, -0.078, 0.38, 0.017], [0.025, 0.66, 0.062, 0.80, 0.014]]:
				r.append([lasca(Vector3(q[0], 0, q[1]), Vector3(q[2], 0, q[3]), q[4]), 0])
		"folha":
			# dois gomos de bambu amarrados com corda
			r.append([reto([[-0.38, 0.110, 0.030], [-0.36, 0.112, 0.033], [0.02, 0.100, 0.030], [0.03, 0.108, 0.034], [0.05, 0.100, 0.030], [0.46, 0.094, 0.028], [0.47, 0.102, 0.032], [0.49, 0.094, 0.028], [1.02, 0.090, 0.024], [1.05, 0.060, 0.018]], 10), Color(0.62, 0.66, 0.34)])
			for z in [-0.20, 0.25, 0.72]:
				r.append([reto([[z, 0.112, 0.037], [z + 0.045, 0.112, 0.037]], 10), 2])
			r.append([cano([Vector3(0.10, 0.02, -0.18), Vector3(0.15, 0.03, -0.26), Vector3(0.17, 0.03, -0.36)], [[0.022, 0.003], [0.030, 0.003], [0.001, 0.001]], 4), 1])
		"mare":
			# couro molhado, boca e ponteira de cobre, uma concha no meio
			var c: Array = curva.call(0.24, -0.010, -0.42, 0.98)
			r.append([cano(c, range(13).map(func(i): return [lerpf(0.068, 0.080, sin(PI * i / 12.0)), 0.024]), 10), 2])
			r.append([cano(c.slice(0, 2), [[0.078, 0.032], [0.076, 0.031]], 10), 1])
			r.append([cano(c.slice(10), [[0.080, 0.030], [0.070, 0.028], [0.030, 0.016]], 10), 1])
			for i in 5:
				var a := lerpf(-0.9, 0.9, i / 4.0)
				var o: Vector3 = c[4] + Vector3(0, 0.026, -0.03)
				r.append([cano([o, o + Vector3(sin(a) * 0.055, 0.004, cos(a) * 0.075)], [0.004, 0.013], 5), Color(0.86, 0.80, 0.72)])
		"sino":
			# não tem bainha: panos de oração enrolados, e o fio fica respirando
			r.append([cano([Vector3(0.0, -0.030, -0.38), Vector3(0.0, -0.030, 0.62)], [[0.034, 0.007], [0.028, 0.007]], 6, true), Color(0.30, 0.19, 0.13)])
			for z in [-0.34, 0.06, 0.46]:
				r.append([cano([Vector3(0, -0.004, z), Vector3(0, -0.004, z + 0.11)], [[0.084, 0.030], [0.082, 0.029]], 8), Color(0.66, 0.16, 0.12)])
			r.append([cano([Vector3(0.02, 0.03, 0.10), Vector3(0.10, 0.045, 0.16), Vector3(0.13, 0.05, 0.30), Vector3(0.17, 0.04, 0.44)], [[0.030, 0.003], [0.034, 0.003], [0.032, 0.003], [0.026, 0.002]], 4), Color(0.66, 0.16, 0.12)])
		"bigorna":
			# dois ganchos de ferro e uma corrente: bainha nenhuma aguentou
			for z in [-0.26, 0.42]:
				r.append([cano([Vector3(0.12, -0.05, z), Vector3(-0.14, -0.05, z), Vector3(-0.165, 0, z), Vector3(-0.14, 0.045, z), Vector3(-0.08, 0.050, z)], [[0.020, 0.012], [0.020, 0.012], [0.020, 0.012], [0.020, 0.011], [0.012, 0.008]], 6, true), 1])
			for i in 9:
				r.append([anel(Vector3(0.13, -0.052, -0.24 + i * 0.080), 0.030, 0.008, Vector3.UP if i % 2 == 0 else Vector3.RIGHT, 10), 1])
		"brasa":
			# gaiola de ferro: fechada, ela derretia
			var c := curva.call(0.0, 0.0, -0.42, 1.0) as Array
			for i in c.size():
				c[i].x = 0.09 * sin((c[i].z + 0.44) / 1.44 * 2.6)
			for lado in [-1.0, 1.0]:
				r.append([cano(c.map(func(p): return p + Vector3(0.082 * lado * (1.0 - 0.45 * smoothstep(0.5, 1.0, p.z)), 0, 0)), c.map(func(_p): return [0.011, 0.014]), 6, true), 2])
			for i in [0, 3, 6, 9, 12]:
				var g := 1.0 - 0.45 * smoothstep(0.5, 1.0, c[i].z)
				r.append([cano([c[i] + Vector3(0, 0, -0.016), c[i] + Vector3(0, 0, 0.016)], [[0.096 * g, 0.028], [0.096 * g, 0.028]], 8, true), 1])
			r.append([cano(c.slice(0, 12), range(12).map(func(i): return [0.030 * (1.0 - i / 16.0), 0.010]), 4), 9])
		"nanquim":
			# laca vermelha, comprida, cordão preto. A única cor que ela deixa perto
			var c: Array = curva.call(0.150, -0.004, -0.43, 1.02)
			r.append([cano(c, range(13).map(func(i): return [0.050 - 0.008 * i / 12.0, 0.025]), 12), 2])
			r.append([cano(c.slice(0, 2), [[0.054, 0.029], [0.052, 0.028]], 12), 1])
			r.append([cano(c.slice(11), [[0.046, 0.028], [0.030, 0.018]], 12), 1])
			var p1: Vector3 = c[2]
			for i in 3:
				r.append([cano([p1 + Vector3(0, 0, i * 0.022 - 0.01), p1 + Vector3(0, 0, i * 0.022 + 0.006)], [[0.055, 0.032], [0.055, 0.032]], 10), Color(0.06, 0.05, 0.07)])
			r.append([cano([p1 + Vector3(0.05, 0.0, 0.02), p1 + Vector3(0.10, 0.01, 0.06), p1 + Vector3(0.12, 0.0, 0.16), p1 + Vector3(0.10, 0.0, 0.28)], [0.007, 0.006, 0.006, 0.009], 6), Color(0.06, 0.05, 0.07)])
		_:
			# penas compridas presas uma na outra: leve, e o vento passa
			for i in 8:
				var z := -0.40 + i * 0.165
				for lado in [1.0, -1.0]:
					r.append([cano([Vector3(0.012 * lado, 0, z), Vector3(0.052 * lado, 0, z + 0.07), Vector3(0.062 * lado, 0, z + 0.17), Vector3(0.024 * lado, 0, z + 0.31)], [[0.018, 0.016], [0.034, 0.022], [0.030, 0.021], [0.002, 0.004]], 6), Color(0.88, 0.92, 0.95) if i % 2 == 0 else Color(0.52, 0.70, 0.82)])
			r.append([reto([[-0.43, 0.062, 0.030], [-0.36, 0.060, 0.029]], 10), 1])
			r.append([cano([Vector3(0, 0.0, -0.36), Vector3(0, 0, 0.92)], [[0.012, 0.027], [0.004, 0.018]], 6), 1])
	pronto[ch] = r
	return r


static func junta(quem, lista: Array, cores: Array, luz: Material) -> Node3D:
	var n := Node3D.new()
	var acesas := []
	for q in lista:
		if q[1] is int and q[1] == 9:
			acesas.append(q[0])
		else:
			quem._part(n, q[0], quem._plain(q[1] if q[1] is Color else cores[q[1]], 0.0, false, 0.0))
	preload("res://scripts/objetos.gd").funde(n)
	if not acesas.is_empty():
		var st := SurfaceTool.new()
		for m in acesas:
			st.append_from(m, 0, Transform3D.IDENTITY)
		var s := MeshInstance3D.new()
		s.mesh = st.commit()
		s.material_override = luz
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(s)
	return n
