extends RefCounted
# QUINZE JEITOS DE USAR A ÁRVORE COMO MOLA. O caminho do corpo é a mesma conta (a palma nunca descola); o que muda é o corpo.
# Cada um tem o seu espelho, e por cima vai uma variação sorteada na hora: duas molas iguais não existem.
#  0 MOLA        duas mãos, encolhe os joelhos no peito, estoura em arco
#  1 UMA MÃO     só o braço direito segura; o outro abre para equilibrar, pernas em estrela
#  2 TESOURA     pernas abertas para a frente e para trás, e no estouro elas trocam
#  3 PARAFUSO    sai girando em volta do próprio corpo, braços colados
#  4 CANIVETE    pernas esticadas dobram até o peito e abrem num estalo
#  5 ESTRELA     entra de lado, pernas bem abertas, uma mão na frente da outra
#  6 UM PÉ       pisa na árvore como quem corre: um pé empurra, o outro joelho rasga para cima
#  7 PIÃO        numa mão só, o corpo dá uma volta inteira em cima dela
#  8 SAPO        chega de pé, agacha fundo na copa, braços para trás, e salta comprido
#  9 AVIÃO       sola com sola, joelhos abertos; sai reto como uma tábua, braços de asa
# 10 DE LADO     de pé e atravessado, como em cima de uma prancha; desvira no ar
# 11 ESPACATE    dois pés juntos, e no alto as pernas abrem inteiras
# 12 TRÊS APOIOS pés e uma mão, cabeça baixa, o outro braço atrás; sai rasgando
# 13 CANGURU     pés juntos, joelhos no peito na subida, estica só na hora de voltar a correr
# 14 ARANHA      o único mortal: para trás, corpo aberto e torto, meio parafuso junto; dispara, flutua, e acha o chão antes do corpo
const Poses = preload("res://scripts/poses.gd")
const Lua = preload("res://scripts/lua.gd")
# [mão esquerda, mão direita, tem espelho, usa os pés]
const LISTA := [[1, 1, false, false], [0, 1, true, false], [1, 1, true, false], [1, 1, true, false], [1, 1, false, false], [1, 1, true, false], [0, 0, true, true], [0, 1, true, false], [0, 0, false, true], [1, 1, false, false], [0, 0, true, true], [0, 0, true, true], [0, 0, true, true], [0, 0, false, true], [0, 0, true, true]]
const T := [0.0, 0.17, 0.34, 0.50, 0.60, 0.69, 0.83, 0.93, 1.10, 1.34, 1.46]


static func _base() -> Array:
	var P := func(s, c, j, a = 0.06): return Lua._p(s, c, j, a)
	var B := func(s, g, d, f, f2): return Lua._b(s, g, d, f, f2)
	var k: Array = [
		{"fist": 0.12, "hip": Vector3(14, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-14, 0, 0), "al": B.call(1.0, 104.0, 44.0, 0.60, 0.30), "ar": B.call(-1.0, 98.0, 48.0, 0.60, 0.30), "ll": P.call(1.0, 34.0, 40.0), "lr": P.call(-1.0, -24.0, 46.0), "fl": 24.0, "fr": 34.0},
		{"fist": 0.05, "hip": Vector3(48, 4, 0), "spine": Vector3(4, 0, 0), "head": Vector3(-34, 0, 0), "al": B.call(1.0, 136.0, 24.0, 0.30, 0.12), "ar": B.call(-1.0, 130.0, 28.0, 0.30, 0.12), "ll": P.call(1.0, 4.0, 34.0), "lr": P.call(-1.0, -26.0, 30.0), "fl": 34.0, "fr": 38.0},
		{"fist": 0.02, "hip": Vector3(106, 3, 0), "spine": Vector3(4, 0, 0), "head": Vector3(-42, 0, 0), "al": B.call(1.0, 156.0, 20.0, 0.20, 0.06), "ar": B.call(-1.0, 154.0, 21.0, 0.20, 0.06), "ll": P.call(1.0, 12.0, 18.0), "lr": P.call(-1.0, -30.0, 22.0), "fl": 38.0, "fr": 40.0},
		{"fist": 0.0, "hip": Vector3(158, 0, 0), "spine": Vector3.ZERO, "head": Vector3(-40, 0, 0), "al": B.call(1.0, 170.0, 17.0, 0.16, 0.04), "ar": B.call(-1.0, 170.0, 17.0, 0.16, 0.04), "ll": P.call(1.0, 6.0, 20.0), "lr": P.call(-1.0, -14.0, 14.0), "fl": 38.0, "fr": 40.0},
		{"fist": 0.10, "hip": Vector3(177, 0, 0), "spine": Vector3(8, 0, 0), "head": Vector3(-34, 0, 0), "al": B.call(1.0, 140.0, 66.0, 0.40, -0.10), "ar": B.call(-1.0, 140.0, 66.0, 0.40, -0.10), "ll": P.call(1.0, 88.0, 112.0, 0.16), "lr": P.call(-1.0, 80.0, 116.0, 0.16), "fl": 6.0, "fr": 10.0},
		{"fist": 0.10, "hip": Vector3(191, 0, 0), "spine": Vector3(12, 0, 0), "head": Vector3(-34, 0, 0), "al": B.call(1.0, 140.0, 66.0, 0.40, -0.10), "ar": B.call(-1.0, 140.0, 66.0, 0.40, -0.10), "ll": P.call(1.0, 104.0, 130.0, 0.18), "lr": P.call(-1.0, 98.0, 132.0, 0.18), "fl": -4.0, "fr": 0.0},
		{"fist": 0.10, "hip": Vector3(214, 0, 0), "spine": Vector3(-2, 0, 0), "head": Vector3(-30, 0, 0), "al": B.call(1.0, 171.0, 17.0, 0.16, 0.04), "ar": B.call(-1.0, 171.0, 17.0, 0.16, 0.04), "ll": P.call(1.0, 2.0, 5.0), "lr": P.call(-1.0, -6.0, 5.0), "fl": 46.0, "fr": 46.0},
		{"fist": 0.06, "hip": Vector3(250, 4, 0), "spine": Vector3(-30, 0, 0), "head": Vector3(-26, 0, 0), "al": B.call(1.0, 186.0, 18.0, 0.34, 0.18), "ar": B.call(-1.0, 197.0, 20.0, 0.42, 0.24), "ll": P.call(1.0, -18.0, 26.0), "lr": P.call(-1.0, 16.0, 12.0), "fl": 42.0, "fr": 38.0},
		{"fist": 0.06, "hip": Vector3(322, -4, 3), "spine": Vector3(-20, 10, 0), "head": Vector3(-6, -6, 0), "al": B.call(1.0, 200.0, 24.0, 0.74, 0.48), "ar": B.call(-1.0, 242.0, 30.0, 0.86, 0.55), "ll": P.call(1.0, -26.0, 50.0, 0.10), "lr": P.call(-1.0, 46.0, 26.0, 0.10), "fl": 32.0, "fr": 20.0},
		Lua._ar(Lua.EMENDA), Lua._ar(Lua.EMENDA + TAU * 0.12 / 1.15)]
	k[9]["hip"] += Vector3(360, 0, 0)
	k[10]["hip"] += Vector3(360, 0, 0)
	for q in k:
		q["air"] = 1.0
		q["y"] = 0.0
		q["giro"] = 0.0
	return k


static func _muda(k: Array, i: int, d: Dictionary) -> void:
	for c in d:
		k[i][c] = d[c]


static func chaves(e: int) -> Array:
	var k := _base()
	var t := T.duplicate()
	var L := func(c, j, a = 0.06): return Lua._p(1.0, c, j, a)
	var R := func(c, j, a = 0.06): return Lua._p(-1.0, c, j, a)
	var A := func(g, d, f, f2): return Lua._b(1.0, g, d, f, f2)
	var D := func(g, d, f, f2): return Lua._b(-1.0, g, d, f, f2)
	match e:
		1:
			_muda(k, 2, {"al": A.call(120.0, 26.0, 0.70, 0.45), "ll": L.call(14.0, 20.0, 0.22)})
			_muda(k, 3, {"al": A.call(96.0, 24.0, 1.6, 1.1), "ll": L.call(10.0, 12.0, 0.55), "lr": R.call(-10.0, 10.0, 0.50), "head": Vector3(-34, -14, 0)})
			_muda(k, 4, {"al": A.call(88.0, 30.0, 2.2, 1.6), "ll": L.call(24.0, 14.0, 0.95), "lr": R.call(70.0, 104.0, 0.30), "spine": Vector3(6, 0, 8)})
			_muda(k, 5, {"al": A.call(84.0, 34.0, 2.4, 1.6), "ll": L.call(34.0, 18.0, 1.05), "lr": R.call(88.0, 122.0, 0.34), "spine": Vector3(8, 0, 10)})
			_muda(k, 6, {"al": A.call(110.0, 22.0, 1.3, 0.9), "ll": L.call(-4.0, 6.0, 0.60), "lr": R.call(4.0, 8.0, 0.40)})
			_muda(k, 7, {"al": A.call(150.0, 24.0, 1.0, 0.7), "giro": 24.0})
			_muda(k, 8, {"giro": 12.0})
		2:
			_muda(k, 2, {"ll": L.call(52.0, 14.0), "lr": R.call(-34.0, 24.0)})
			_muda(k, 3, {"ll": L.call(74.0, 10.0), "lr": R.call(-44.0, 14.0)})
			_muda(k, 4, {"ll": L.call(92.0, 12.0), "lr": R.call(-52.0, 20.0), "fl": 30.0, "fr": 44.0})
			_muda(k, 5, {"ll": L.call(86.0, 16.0), "lr": R.call(-48.0, 28.0), "fl": 30.0, "fr": 44.0})
			_muda(k, 6, {"ll": L.call(8.0, 8.0), "lr": R.call(30.0, 10.0)})
			_muda(k, 7, {"ll": L.call(-46.0, 14.0), "lr": R.call(78.0, 12.0)})
			_muda(k, 8, {"ll": L.call(-38.0, 44.0, 0.10), "lr": R.call(70.0, 34.0, 0.10)})
		3:
			_muda(k, 5, {"giro": -14.0})
			_muda(k, 6, {"giro": 26.0})
			_muda(k, 7, {"giro": 132.0, "spine": Vector3(-12, 8, 0), "al": A.call(150.0, 96.0, 0.20, -0.75), "ar": D.call(146.0, 100.0, 0.20, -0.75), "ll": L.call(-4.0, 6.0, 0.02), "lr": R.call(2.0, 10.0, 0.02), "fist": 0.8})
			_muda(k, 8, {"giro": 304.0, "hip": Vector3(318, 0, 0), "spine": Vector3(-6, 8, 0), "al": A.call(104.0, 84.0, 0.34, -0.40), "ar": D.call(100.0, 88.0, 0.40, -0.30), "ll": L.call(4.0, 14.0, 0.04), "lr": R.call(10.0, 20.0, 0.04), "fist": 0.6})
			_muda(k, 9, {"giro": 360.0})
			_muda(k, 10, {"giro": 360.0})
		4:
			_muda(k, 2, {"ll": L.call(8.0, 8.0, 0.03), "lr": R.call(-6.0, 8.0, 0.03)})
			_muda(k, 3, {"ll": L.call(36.0, 5.0, 0.03), "lr": R.call(32.0, 5.0, 0.03)})
			_muda(k, 4, {"ll": L.call(106.0, 6.0, 0.03), "lr": R.call(104.0, 6.0, 0.03), "fl": 40.0, "fr": 40.0, "spine": Vector3(14, 0, 0)})
			_muda(k, 5, {"ll": L.call(122.0, 8.0, 0.03), "lr": R.call(120.0, 8.0, 0.03), "fl": 40.0, "fr": 40.0, "spine": Vector3(18, 0, 0)})
			_muda(k, 6, {"ll": L.call(-10.0, 3.0, 0.03), "lr": R.call(-10.0, 3.0, 0.03)})
			_muda(k, 7, {"ll": L.call(-26.0, 6.0, 0.03), "lr": R.call(-24.0, 6.0, 0.03), "spine": Vector3(-34, 0, 0)})
		5:
			_muda(k, 1, {"giro": 18.0})
			_muda(k, 2, {"giro": 56.0, "ll": L.call(6.0, 12.0, 0.50), "lr": R.call(-6.0, 12.0, 0.50)})
			_muda(k, 3, {"giro": 82.0, "ll": L.call(0.0, 8.0, 1.0), "lr": R.call(0.0, 8.0, 1.0), "head": Vector3(-24, 0, 0)})
			_muda(k, 4, {"giro": 90.0, "ll": L.call(4.0, 10.0, 1.7), "lr": R.call(4.0, 10.0, 1.7), "fl": 40.0, "fr": 40.0, "spine": Vector3(2, 0, 0)})
			_muda(k, 5, {"giro": 88.0, "ll": L.call(6.0, 12.0, 1.9), "lr": R.call(6.0, 12.0, 1.9), "fl": 40.0, "fr": 40.0, "spine": Vector3(2, 0, 0)})
			_muda(k, 6, {"giro": 70.0, "ll": L.call(0.0, 5.0, 1.1), "lr": R.call(0.0, 5.0, 1.1)})
			_muda(k, 7, {"giro": 34.0, "ll": L.call(-10.0, 10.0, 0.50), "lr": R.call(10.0, 12.0, 0.50)})
			_muda(k, 8, {"giro": 8.0})
		7:
			_muda(k, 2, {"al": A.call(120.0, 26.0, 0.70, 0.45)})
			_muda(k, 3, {"giro": 8.0, "al": A.call(92.0, 24.0, 1.4, 1.0), "ll": L.call(6.0, 10.0, 0.30), "lr": R.call(-14.0, 40.0, 0.20)})
			_muda(k, 4, {"giro": 78.0, "al": A.call(88.0, 40.0, 1.8, 1.0), "ll": L.call(8.0, 8.0, 0.36), "lr": R.call(40.0, 100.0, 0.70), "spine": Vector3(4, 0, 0)})
			_muda(k, 5, {"giro": 176.0, "al": A.call(88.0, 40.0, 1.8, 1.0), "ll": L.call(10.0, 8.0, 0.40), "lr": R.call(46.0, 108.0, 0.80), "spine": Vector3(4, 0, 0)})
			_muda(k, 6, {"giro": 318.0, "al": A.call(110.0, 30.0, 1.1, 0.7), "ll": L.call(0.0, 6.0, 0.20), "lr": R.call(10.0, 40.0, 0.20)})
			for i in [7, 8, 9, 10]:
				k[i]["giro"] = 360.0
		8, 6, 10, 11, 12, 13, 14:
			_muda(k, 1, {"hip": Vector3(8, 0, 0), "spine": Vector3(-12, 0, 0), "head": Vector3(-2, 0, 0), "al": A.call(150.0, 26.0, 0.60, 0.35), "ar": D.call(142.0, 30.0, 0.66, 0.40), "ll": L.call(66.0, 86.0), "lr": R.call(40.0, 80.0), "fl": 10.0, "fr": 14.0})
			_muda(k, 2, {"hip": Vector3(-6, 0, 0), "spine": Vector3(-4, 0, 0), "head": Vector3(10, 0, 0), "al": A.call(122.0, 24.0, 0.80, 0.55), "ar": D.call(116.0, 26.0, 0.84, 0.58), "ll": L.call(44.0, 30.0, 0.14), "lr": R.call(38.0, 32.0, 0.14), "fl": 4.0, "fr": 6.0})
			_muda(k, 3, {"air": 0.0, "hip": Vector3(4, 0, 0), "spine": Vector3(6, 0, 0), "head": Vector3(8, 0, 0), "al": A.call(60.0, 30.0, 0.70, 0.45), "ar": D.call(56.0, 32.0, 0.72, 0.46), "ll": L.call(16.0, 16.0, 0.16), "lr": R.call(10.0, 14.0, 0.16), "fl": 0.0, "fr": 2.0})
			_muda(k, 4, {"air": 0.0, "hip": Vector3(34, 0, 0), "spine": Vector3(26, 0, 0), "head": Vector3(-40, 0, 0), "al": A.call(-30.0, 30.0, 0.50, 0.34), "ar": D.call(-34.0, 30.0, 0.50, 0.34), "ll": L.call(104.0, 118.0, 0.30), "lr": R.call(98.0, 120.0, 0.30), "fl": 4.0, "fr": 8.0})
			_muda(k, 5, {"air": 0.0, "hip": Vector3(42, 0, 0), "spine": Vector3(30, 0, 0), "head": Vector3(-50, 0, 0), "al": A.call(-64.0, 26.0, 0.48, 0.32), "ar": D.call(-68.0, 26.0, 0.48, 0.32), "ll": L.call(118.0, 134.0, 0.34), "lr": R.call(112.0, 136.0, 0.34), "fl": 6.0, "fr": 10.0})
			_muda(k, 6, {"air": 0.0, "hip": Vector3(26, 0, 0), "spine": Vector3(-14, 0, 0), "head": Vector3(-24, 0, 0), "al": A.call(120.0, 20.0, 0.30, 0.14), "ar": D.call(114.0, 24.0, 0.32, 0.16), "ll": L.call(-6.0, 6.0, 0.10), "lr": R.call(-14.0, 6.0, 0.10), "fl": 40.0, "fr": 42.0})
			_muda(k, 7, {"hip": Vector3(34, 0, 0), "spine": Vector3(-28, 0, 0), "head": Vector3(-26, 0, 0), "al": A.call(168.0, 14.0, 0.36, 0.20), "ar": D.call(160.0, 18.0, 0.40, 0.22), "ll": L.call(-32.0, 12.0, 0.08), "lr": R.call(-22.0, 22.0, 0.08), "fl": 44.0, "fr": 44.0})
			_muda(k, 8, {"hip": Vector3(24, -6, 3), "spine": Vector3(-20, 10, 0), "head": Vector3(-10, -6, 0), "al": A.call(192.0, 24.0, 0.70, 0.44), "ar": D.call(214.0, 30.0, 0.86, 0.55)})
			k[9]["hip"] -= Vector3(360, 0, 0)
			k[10]["hip"] -= Vector3(360, 0, 0)
			_pes(e, k, t)
		9:
			_muda(k, 3, {"ll": L.call(24.0, 60.0, 0.50), "lr": R.call(20.0, 60.0, 0.50)})
			_muda(k, 4, {"ll": [Vector3(0.80, -0.30, 0.52).normalized(), Vector3(-0.86, -0.46, -0.20).normalized()], "lr": [Vector3(-0.80, -0.30, 0.52).normalized(), Vector3(0.86, -0.46, -0.20).normalized()], "fl": 30.0, "fr": 30.0})
			_muda(k, 5, {"ll": [Vector3(0.84, -0.10, 0.54).normalized(), Vector3(-0.90, -0.34, -0.26).normalized()], "lr": [Vector3(-0.84, -0.10, 0.54).normalized(), Vector3(0.90, -0.34, -0.26).normalized()], "fl": 30.0, "fr": 30.0})
			_muda(k, 6, {"ll": L.call(-2.0, 3.0, 0.02), "lr": R.call(-2.0, 3.0, 0.02)})
			_muda(k, 7, {"spine": Vector3(-10, 0, 0), "head": Vector3(-12, 0, 0), "al": A.call(120.0, 14.0, 1.5, 1.4), "ar": D.call(120.0, 14.0, 1.5, 1.4), "ll": L.call(-6.0, 3.0, 0.02), "lr": R.call(-6.0, 3.0, 0.02), "fl": 46.0, "fr": 46.0})
			_muda(k, 8, {"hip": Vector3(326, 0, 0), "spine": Vector3(-14, 0, 0), "al": A.call(140.0, 16.0, 2.2, 1.9), "ar": D.call(130.0, 18.0, 2.2, 1.9), "ll": L.call(-10.0, 8.0, 0.03), "lr": R.call(8.0, 10.0, 0.03), "fl": 42.0, "fr": 40.0})
	var o: Array = []
	for i in k.size():
		o.append([t[i], k[i]])
	return o


# por cima do sapo, cada mola de pé tem o seu corpo
static func _pes(e: int, k: Array, t: Array) -> void:
	var L := func(c, j, a = 0.06): return Lua._p(1.0, c, j, a)
	var R := func(c, j, a = 0.06): return Lua._p(-1.0, c, j, a)
	var A := func(g, d, f, f2): return Lua._b(1.0, g, d, f, f2)
	var D := func(g, d, f, f2): return Lua._b(-1.0, g, d, f, f2)
	match e:
		6:
			_muda(k, 2, {"hip": Vector3(2, 6, 0), "ll": L.call(38.0, 26.0), "lr": R.call(-34.0, 60.0), "al": A.call(-40.0, 40.0, 0.44, 0.26), "ar": D.call(84.0, 56.0, 0.34, 0.06)})
			_muda(k, 3, {"hip": Vector3(10, 6, 0), "ll": L.call(24.0, 20.0), "lr": R.call(-30.0, 84.0), "fr": 30.0, "al": A.call(-52.0, 44.0, 0.44, 0.26), "ar": D.call(76.0, 60.0, 0.34, 0.04)})
			_muda(k, 4, {"hip": Vector3(26, 2, 0), "spine": Vector3(16, -8, 0), "ll": L.call(66.0, 92.0), "lr": R.call(6.0, 118.0), "fr": 26.0, "al": A.call(-24.0, 60.0, 0.42, 0.22), "ar": D.call(20.0, 66.0, 0.36, 0.10)})
			_muda(k, 5, {"hip": Vector3(30, -4, 0), "spine": Vector3(14, 8, 0), "ll": L.call(58.0, 98.0), "lr": R.call(48.0, 118.0), "fr": 14.0, "al": A.call(20.0, 72.0, 0.36, 0.10), "ar": D.call(-20.0, 60.0, 0.42, 0.22)})
			_muda(k, 6, {"hip": Vector3(16, -10, 0), "spine": Vector3(-12, 20, 0), "ll": L.call(-34.0, 6.0), "lr": R.call(98.0, 96.0), "fl": 46.0, "fr": 6.0, "al": A.call(142.0, 30.0, 0.34, 0.14), "ar": D.call(-68.0, 44.0, 0.50, 0.34)})
			_muda(k, 7, {"hip": Vector3(14, -10, 2), "spine": Vector3(-22, 18, 0), "ll": L.call(-44.0, 26.0), "lr": R.call(88.0, 82.0), "al": A.call(166.0, 24.0, 0.50, 0.30), "ar": D.call(-84.0, 40.0, 0.70, 0.50)})
			_muda(k, 8, {"ll": L.call(-40.0, 50.0), "lr": R.call(66.0, 54.0), "ar": D.call(-100.0, 38.0, 0.86, 0.55)})
			for i in [9, 10]:
				k[i]["ar"] = Lua._ar(Lua.EMENDA if i == 9 else Lua.EMENDA + TAU * 0.12 / 1.15)["ar"]
		10:
			for q in [[1, 20.0], [2, 62.0], [3, 84.0], [4, 92.0], [5, 90.0], [6, 70.0], [7, 38.0], [8, 8.0]]:
				k[q[0]]["giro"] = q[1]
			_muda(k, 3, {"ll": L.call(8.0, 14.0, 0.42), "lr": R.call(4.0, 14.0, 0.42), "al": A.call(70.0, 24.0, 1.8, 1.3), "ar": D.call(70.0, 24.0, 1.8, 1.3), "head": Vector3(0, -58, 0)})
			_muda(k, 4, {"hip": Vector3(12, 0, 0), "spine": Vector3(22, 0, 0), "head": Vector3(-20, -62, 0), "ll": L.call(66.0, 96.0, 0.85), "lr": R.call(60.0, 96.0, 0.85), "al": A.call(62.0, 34.0, 1.6, 1.0), "ar": D.call(50.0, 40.0, 1.6, 1.0)})
			_muda(k, 5, {"hip": Vector3(16, 0, 0), "spine": Vector3(28, 0, 0), "head": Vector3(-24, -62, 0), "ll": L.call(80.0, 112.0, 0.95), "lr": R.call(74.0, 112.0, 0.95), "al": A.call(50.0, 40.0, 1.4, 0.9), "ar": D.call(36.0, 46.0, 1.4, 0.9)})
			_muda(k, 6, {"hip": Vector3(14, 0, 0), "spine": Vector3(-10, 0, 0), "head": Vector3(-10, -46, 0), "ll": L.call(0.0, 6.0, 0.36), "lr": R.call(-4.0, 6.0, 0.36), "al": A.call(134.0, 20.0, 1.0, 0.7), "ar": D.call(126.0, 24.0, 1.0, 0.7)})
			_muda(k, 7, {"ll": L.call(-24.0, 14.0, 0.30), "lr": R.call(10.0, 30.0, 0.30)})
		11:
			_muda(k, 6, {"al": A.call(110.0, 18.0, 0.9, 0.6), "ar": D.call(110.0, 18.0, 0.9, 0.6)})
			_muda(k, 7, {"hip": Vector3(16, 0, 0), "spine": Vector3(-14, 6, 0), "ll": L.call(-58.0, 10.0), "lr": R.call(74.0, 10.0), "fl": 44.0, "fr": 40.0, "al": A.call(120.0, 16.0, 1.5, 1.2), "ar": D.call(100.0, 18.0, 1.6, 1.3)})
			_muda(k, 8, {"hip": Vector3(12, -4, 0), "spine": Vector3(-20, 8, 0), "ll": L.call(-78.0, 8.0), "lr": R.call(92.0, 8.0), "fl": 44.0, "fr": 42.0, "al": A.call(146.0, 18.0, 1.7, 1.3), "ar": D.call(150.0, 20.0, 1.8, 1.4)})
		12:
			_muda(k, 3, {"hip": Vector3(16, 0, 0), "ar": D.call(48.0, 22.0, 0.24, 0.10), "al": A.call(120.0, 26.0, 0.80, 0.5)})
			_muda(k, 4, {"hip": Vector3(52, -8, 0), "spine": Vector3(30, -16, 0), "head": Vector3(-62, 10, 0), "ll": L.call(112.0, 118.0, 0.42), "lr": R.call(66.0, 112.0, 0.60), "ar": D.call(68.0, 12.0, 0.14, 0.04), "al": A.call(-120.0, 16.0, 0.80, 0.55), "fist": 0.2})
			_muda(k, 5, {"hip": Vector3(58, -8, 0), "spine": Vector3(34, -18, 0), "head": Vector3(-70, 10, 0), "ll": L.call(122.0, 130.0, 0.46), "lr": R.call(74.0, 124.0, 0.64), "ar": D.call(74.0, 14.0, 0.14, 0.04), "al": A.call(-132.0, 16.0, 0.80, 0.55), "fist": 0.2})
			_muda(k, 6, {"hip": Vector3(40, 0, 0), "spine": Vector3(-8, 14, 0), "ll": L.call(-10.0, 6.0), "lr": R.call(40.0, 80.0), "ar": D.call(-20.0, 30.0, 0.50, 0.34), "al": A.call(-40.0, 40.0, 0.60, 0.40)})
			_muda(k, 7, {"hip": Vector3(46, 0, 0), "ll": L.call(-34.0, 10.0), "lr": R.call(20.0, 70.0), "ar": D.call(-60.0, 24.0, 0.60, 0.42), "al": A.call(60.0, 40.0, 0.60, 0.40)})
			_muda(k, 8, {"ar": D.call(-96.0, 34.0, 0.86, 0.55), "al": A.call(140.0, 34.0, 0.74, 0.46)})
			for i in [9, 10]:
				k[i]["ar"] = Lua._ar(Lua.EMENDA if i == 9 else Lua.EMENDA + TAU * 0.12 / 1.15)["ar"]
		13:
			_muda(k, 7, {"hip": Vector3(10, 0, 0), "spine": Vector3(8, 0, 0), "head": Vector3(-10, 0, 0), "ll": L.call(70.0, 96.0, 0.05), "lr": R.call(64.0, 98.0, 0.05), "fl": 14.0, "fr": 16.0, "al": A.call(150.0, 30.0, 0.50, 0.30), "ar": D.call(140.0, 34.0, 0.55, 0.34)})
			_muda(k, 8, {"hip": Vector3(6, 0, 0), "spine": Vector3(16, 0, 0), "head": Vector3(-8, 0, 0), "ll": L.call(112.0, 124.0, 0.05), "lr": R.call(106.0, 126.0, 0.05), "fl": 6.0, "fr": 8.0, "al": A.call(176.0, 40.0, 0.62, 0.36), "ar": D.call(190.0, 40.0, 0.66, 0.40)})
		14:
			# dispara no encolhido torto, abre no alto e o giro flutua; o olho acha o chão antes do corpo chegar
			_muda(k, 6, {"hip": Vector3(-4, 0, 0), "spine": Vector3(-26, 0, 0), "head": Vector3(-30, 0, 0), "al": A.call(168.0, 16.0, 0.40, 0.24), "ar": D.call(150.0, 24.0, 0.50, 0.30), "ll": L.call(4.0, 5.0), "lr": R.call(22.0, 40.0)})
			_muda(k, 7, {"hip": Vector3(-62, 0, 0), "giro": 10.0, "spine": Vector3(-34, -10, 6), "head": Vector3(-34, -10, 0), "al": A.call(150.0, 20.0, 0.95, 0.70), "ar": D.call(120.0, 40.0, 0.90, 0.60), "ll": L.call(16.0, 14.0, 0.10), "lr": R.call(76.0, 104.0, 0.16), "fl": 44.0, "fr": 24.0})
			_muda(k, 8, {"hip": Vector3(-196, 0, 0), "giro": 74.0, "spine": Vector3(-22, -18, 10), "head": Vector3(-38, -20, 0), "al": A.call(96.0, 26.0, 1.3, 1.0), "ar": D.call(60.0, 56.0, 0.80, 0.44), "ll": L.call(-8.0, 10.0, 0.16), "lr": R.call(88.0, 112.0, 0.22), "fl": 46.0, "fr": 20.0})
			var m: Dictionary = k[8].duplicate(true)
			m.merge({"hip": Vector3(-272, 0, 0), "giro": 138.0, "spine": Vector3(-26, -12, 6), "head": Vector3(-40, 24, 0), "al": A.call(118.0, 22.0, 1.5, 1.2), "ar": D.call(104.0, 34.0, 1.3, 0.9), "ll": L.call(-24.0, 16.0, 0.16), "lr": R.call(58.0, 84.0, 0.20)}, true)
			var m2: Dictionary = m.duplicate(true)
			m2.merge({"hip": Vector3(-326, 0, 0), "giro": 250.0, "spine": Vector3(-16, 4, 0), "head": Vector3(-8, 26, 0), "al": A.call(158.0, 26.0, 1.0, 0.7), "ar": D.call(196.0, 34.0, 1.0, 0.7), "ll": L.call(-30.0, 36.0, 0.12), "lr": R.call(50.0, 46.0, 0.12)}, true)
			k.insert(9, m)
			k.insert(10, m2)
			t[8] = 1.12
			t.insert(9, 1.32)
			t.insert(10, 1.56)
			t[11] = 1.82
			t[12] = 1.94
			for i in [11, 12]:
				k[i]["hip"] -= Vector3(360, 0, 0)
				k[i]["giro"] = 360.0


static func espelho(d: Dictionary) -> Dictionary:
	var f := Vector3(-1, 1, 1)
	var r := Vector3(1, -1, -1)
	var o := d.duplicate(true)
	for c in ["hip", "spine", "head"]:
		o[c] = d[c] * r
	for c in [["al", "ar"], ["ll", "lr"]]:
		o[c[0]] = [d[c[1]][0] * f, d[c[1]][1] * f]
		o[c[1]] = [d[c[0]][0] * f, d[c[0]][1] * f]
	o["fl"] = d["fr"]
	o["fr"] = d["fl"]
	o["giro"] = -float(d["giro"])
	return o


# ------------------------------------------------------------------ jeitos de boiar no salto de lua
#  0 MOINHO (em lua.gd)   1 CORRIDA NO VAZIO   2 ASA   3 SONHO: um joelho alto, os braços sobem sozinhos
#  4 PASSADA ABERTA       5 MERGULHO           6 NADO  7 AGARRA: puxa o ar com as mãos, uma depois da outra
const AR := [["", 0], ["1", 0], ["2", 0], ["3", 0], ["3e", 0], ["4", 0], ["4e", 0], ["5", 0], ["6", 0], ["7", 0]]
const SAI := ["", "e", "1", "1e", "2", "2e"]
const VOLTA := [0.0, 0.92, 1.5, 1.8, 1.7, 1.3, 1.6, 1.25]
static func _boia(j: int, f: float) -> Dictionary:
	var s := sin(f)
	var c := cos(f)
	var s2 := sin(f * 2.0)
	var L := func(x, y, a = 0.08): return Lua._p(1.0, x, y, a)
	var R := func(x, y, a = 0.08): return Lua._p(-1.0, x, y, a)
	var A := func(g, d, x, y): return Lua._b(1.0, g, d, x, y)
	var D := func(g, d, x, y): return Lua._b(-1.0, g, d, x, y)
	match j:
		1:
			return {"fist": 0.35, "hip": Vector3(17 + 3 * s2, -12 * c, 3 * s), "spine": Vector3(-4 + 6 * s2, 24 * cos(f - 0.3), 5 * s), "head": Vector3(-14, -13 * cos(f - 0.4), 0),
				"ll": L.call(20 + 58 * c, 58 - 50 * s), "lr": R.call(20 - 58 * c, 58 + 50 * s), "fl": 20 + 18 * s, "fr": 20 - 18 * s,
				"al": A.call(26 - 84 * cos(f - 0.25), 62 - 14 * cos(f - 0.6), 0.40, 0.14), "ar": D.call(26 + 78 * cos(f - 0.25), 62 + 14 * cos(f - 0.6), 0.40, 0.14)}
		2:
			return {"fist": 0.05, "hip": Vector3(36 + 4 * s, 5 * c, 6 * s), "spine": Vector3(-20 + 5 * c, -6 * c, -5 * s), "head": Vector3(-28 - 3 * c, 8 * s, 0),
				"ll": L.call(-22 + 12 * s, 26 + 18 * c), "lr": R.call(-28 - 12 * s, 34 - 20 * c), "fl": 40.0, "fr": 42.0,
				"al": A.call(-46 + 16 * s, 20 + 8 * c, 1.7 + 0.3 * s, 1.3), "ar": D.call(-46 + 16 * sin(f + 1.1), 22 + 8 * c, 1.7 + 0.3 * sin(f + 1.1), 1.3)}
		3:
			return {"fist": 0.08, "hip": Vector3(-4 + 5 * s, 8 * c, 9 * s), "spine": Vector3(-14 + 6 * sin(f - 0.6), -10 * c, -7 * sin(f - 0.5)), "head": Vector3(-10 + 6 * sin(f - 1.0), -8 * c, -6 * s),
				"ll": L.call(76 + 12 * s, 84 + 14 * c, 0.12), "lr": R.call(-14 + 12 * sin(f - 0.8), 26 + 16 * c, 0.10), "fl": 26.0 + 8 * s, "fr": 40.0,
				"al": A.call(140 + 26 * sin(f - 0.5), 34 + 14 * s, 0.85 + 0.2 * c, 0.5), "ar": D.call(112 + 34 * sin(f + 0.9), 44 + 16 * c, 1.0, 0.6)}
		4:
			return {"fist": 0.15, "hip": Vector3(10 + 5 * s, -14 + 5 * c, 4 * s), "spine": Vector3(-12 + 7 * sin(f - 0.5), 28 - 8 * c, 0), "head": Vector3(-6, -16 + 5 * c, 0),
				"ll": L.call(70 + 12 * s, 34 + 20 * c), "lr": R.call(-52 - 10 * s, 26 + 18 * sin(f + 0.8)), "fl": 20.0, "fr": 44.0,
				"al": A.call(-72 + 18 * sin(f - 0.6), 34 + 12 * c, 0.65, 0.45), "ar": D.call(116 + 20 * sin(f - 0.6), 38 + 14 * c, 0.45, 0.22)}
		5:
			return {"fist": 0.05, "hip": Vector3(60 + 7 * s, 10 * c, 10 * sin(f - 0.4)), "spine": Vector3(-22 + 6 * sin(f - 0.5), 14 * cos(f - 0.3), 0), "head": Vector3(-44 - 4 * s, -8 * c, 0),
				"ll": L.call(-6 + 20 * s, 20 + 14 * c), "lr": R.call(-6 - 20 * s, 20 - 14 * c), "fl": 44.0, "fr": 44.0,
				"al": A.call(148 + 26 * s, 24 + 12 * c, 0.36, 0.16), "ar": D.call(148 - 26 * s, 24 - 12 * c, 0.36, 0.16)}
		6:
			# braçada de peito: abre, puxa, junta e estica; as pernas fecham um tempo depois
			var g := 0.5 - 0.5 * c
			return {"fist": 0.05, "hip": Vector3(38 - 10 * s, 0, 3 * s), "spine": Vector3(-20 - 8 * sin(f - 0.5), 0, 0), "head": Vector3(-30 - 6 * s, 5 * s, 0),
				"ll": L.call(14 + 40 * maxf(0.0, sin(f - 0.8)), 24 + 70 * maxf(0.0, sin(f - 0.8)), 0.14 + 0.5 * maxf(0.0, sin(f - 0.8))), "lr": R.call(10 + 40 * maxf(0.0, sin(f - 0.8)), 26 + 70 * maxf(0.0, sin(f - 0.8)), 0.14 + 0.5 * maxf(0.0, sin(f - 0.8))), "fl": 36.0, "fr": 36.0,
				"al": A.call(150 - 96 * g, 22 + 40 * maxf(0.0, s), 0.30 + 1.2 * maxf(0.0, s), 0.14 + 0.8 * maxf(0.0, s)), "ar": D.call(146 - 92 * g, 24 + 40 * maxf(0.0, s), 0.30 + 1.2 * maxf(0.0, s), 0.14 + 0.8 * maxf(0.0, s))}
	return {"fist": 0.30 + 0.25 * s, "hip": Vector3(20 + 4 * s2, 12 * s, 5 * c), "spine": Vector3(4 + 6 * s2, -26 * sin(f - 0.3), 6 * c), "head": Vector3(-20, 12 * s, 0),
		"ll": L.call(24 - 44 * s, 58 + 26 * c), "lr": R.call(24 + 44 * s, 58 - 26 * c), "fl": 24.0, "fr": 24.0,
		"al": A.call(82 + 66 * s, 52 - 26 * s, 0.34, 0.06), "ar": D.call(82 - 66 * s, 52 + 26 * s, 0.34, 0.06)}


static func _voos(sk: Skeleton3D) -> void:
	for j in range(1, 8):
		for m in (2 if j in [3, 4] else 1):
			var ks: Array = []
			for i in 33:
				var po := _boia(j, TAU * i / 32.0)
				po["air"] = 1.0
				po["y"] = 0.0
				po["giro"] = 0.0
				ks.append([VOLTA[j] * i / 32.0, espelho(po) if m == 1 else po])
			Poses._add(sk, "lua_ar%d%s" % [j, "e" if m == 1 else ""], ks, true)
	# saídas: a comum, os dois braços juntos, e a que rasga o ar com o ombro
	for j in 3:
		for m in 2:
			var ks := Lua.saida()
			if j == 1:
				_muda([ks[1][1]], 0, {"al": Lua._b(1.0, 40.0, 60.0, 0.36, 0.16), "ar": Lua._b(-1.0, 36.0, 62.0, 0.36, 0.16)})
				_muda([ks[2][1]], 0, {"al": Lua._b(1.0, 142.0, 26.0, 0.34, 0.16), "ar": Lua._b(-1.0, 136.0, 28.0, 0.34, 0.16), "spine": Vector3(-20, 6, 0)})
				_muda([ks[3][1]], 0, {"al": Lua._b(1.0, 176.0, 22.0, 0.60, 0.40), "ar": Lua._b(-1.0, 170.0, 24.0, 0.66, 0.44), "spine": Vector3(-28, 4, 0), "ll": Lua._p(1.0, -44.0, 40.0, 0.10), "lr": Lua._p(-1.0, 40.0, 70.0, 0.10)})
			elif j == 2:
				_muda([ks[2][1]], 0, {"hip": Vector3(24, -20, 8), "spine": Vector3(-6, 34, 0)})
				_muda([ks[3][1]], 0, {"hip": Vector3(30, -18, 10), "spine": Vector3(-14, 34, 6), "al": Lua._b(1.0, 150.0, 20.0, 0.40, 0.20), "ar": Lua._b(-1.0, -70.0, 24.0, 0.95, 0.70), "ll": Lua._p(1.0, -40.0, 18.0, 0.10), "lr": Lua._p(-1.0, 60.0, 92.0, 0.14)})
			if j == 0 and m == 0:
				continue
			var ult: Dictionary = ks[3][1].duplicate(true)
			ult["spine"] += Vector3(5, -8, 0)
			ult["hip"] += Vector3(3, 4, -3)
			ks = [ks[0], ks[1], ks[2], ks[3], [0.62, ult], [0.80, ult.duplicate(true)]]
			for q in ks:
				q[1]["giro"] = 0.0
				if m == 1:
					q[1] = espelho(q[1])
			Poses._add(sk, "lua_sai%s%s" % [str(j) if j > 0 else "", "e" if m == 1 else ""], Lua._curva(ks))
	var ch := Lua.chegada()
	for q in ch:
		q[1]["giro"] = 0.0
		q[1] = espelho(q[1])
	Poses._add(sk, "lua_chegae", Lua._curva(ch))


# feito uma vez, aqui; o celular só abre o arquivo pronto
static func assa(sk: Skeleton3D) -> void:
	_voos(sk)
	for e in LISTA.size():
		for m in (2 if LISTA[e][2] else 1):
			var ks := chaves(e)
			if m == 1:
				for q in ks.size() - 2:      # o fim cai sempre no mesmo ponto do moinho
					ks[q][1] = espelho(ks[q][1])
				ks[-1][1]["giro"] = -float(ks[-1][1]["giro"])
				ks[-2][1]["giro"] = -float(ks[-2][1]["giro"])
			var tudo := Lua._curva(ks)
			var va: Array = []
			var mo: Array = []
			for k in tudo:
				if k[0] <= Lua.VIRA + 0.0001:
					va.append([k[0], k[1]])
				if k[0] >= Lua.VIRA - 0.0001:
					mo.append([k[0] - Lua.VIRA, k[1].duplicate(true)])
			var n := "%d%s" % [e, "e" if m == 1 else ""]
			Poses._add(sk, "lua_vira" + n, va)
			Poses._add(sk, "lua_mola" + n, mo)
