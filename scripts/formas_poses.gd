extends RefCounted
# O CORPO DE QUEM SE TRANSFORMA. Regra (pesquisa de 01/01/2027): a força trava, junta pressão, e só então rompe. Quanto maior o grau, mais vezes trava.
# forma_1 a forma_5 (um por grau), pod_* (os poderes) e forma_cai (acabou o ki).
const Poses = preload("res://scripts/poses.gd")
# segundo em que rompe e segundo em que a cena acaba, por grau. O 5 é casado com o som (music/presenca.ogg): não mexa num sem o outro
const ROMPE := [0.0, 0.85, 1.9, 3.1, 4.3, 6.59]
const FIM := [0.0, 1.45, 2.9, 4.3, 5.9, 8.9]


static func monta(sk: Skeleton3D) -> void:
	# de pé, respirando: o começo de tudo
	var de_pe := {"y": 0.0, "hip": Vector3(0, -6, 0), "spine": Vector3(4, 2, 0), "head": Vector3(12, 4, 0), "fist": 1.0,
		"al": [Vector3(0.30, -0.94, 0.04), Vector3(0.10, -0.90, 0.36)], "ar": [Vector3(-0.30, -0.94, 0.04), Vector3(-0.10, -0.90, 0.36)],
		"ll": [Vector3(0.26, -0.96, 0.14), Vector3(0.08, -0.98, -0.14)], "lr": [Vector3(-0.28, -0.96, -0.02), Vector3(-0.10, -0.97, -0.18)]}
	# fechado: o corpo segura o que quer sair. Punhos no peito, queixo enterrado
	var fecha := {"y": -0.26, "hip": Vector3(16, -4, 0), "spine": Vector3(36, 0, 0), "head": Vector3(30, 2, 0),
		"al": [Vector3(0.30, -0.66, 0.66), Vector3(-0.72, 0.52, 0.36)], "ar": [Vector3(-0.30, -0.66, 0.66), Vector3(0.72, 0.56, 0.42)],
		"ll": [Vector3(0.44, -0.78, 0.44), Vector3(0.10, -0.90, -0.40)], "lr": [Vector3(-0.44, -0.78, 0.44), Vector3(-0.10, -0.90, -0.40)]}
	# meio caminho: as costas sobem, os cotovelos abrem, e a força empurra de volta
	var meio := Poses.p(fecha, {"y": -0.16, "hip": Vector3(8, -6, 0), "spine": Vector3(16, 3, 0), "head": Vector3(14, 3, 0),
		"al": [Vector3(0.66, -0.66, 0.24), Vector3(0.06, 0.02, 0.99)], "ar": [Vector3(-0.66, -0.66, 0.24), Vector3(-0.06, 0.06, 0.99)],
		"ll": [Vector3(0.40, -0.85, 0.34), Vector3(0.12, -0.94, -0.30)], "lr": [Vector3(-0.42, -0.87, 0.20), Vector3(-0.12, -0.92, -0.36)]})
	# aberto: peito para fora, punhos baixos e longe do corpo
	var abre := Poses.p(de_pe, {"y": -0.06, "fist": 1.0, "hip": Vector3(-6, -8, 0), "spine": Vector3(-12, 3, 0), "head": Vector3(-8, 3, 0),
		"al": [Vector3(0.82, -0.52, -0.24), Vector3(0.52, -0.62, 0.58)], "ar": [Vector3(-0.82, -0.52, -0.24), Vector3(-0.52, -0.62, 0.58)],
		"ll": [Vector3(0.40, -0.88, 0.26), Vector3(0.12, -0.96, -0.24)], "lr": [Vector3(-0.42, -0.90, 0.04), Vector3(-0.12, -0.92, -0.36)]})
	# o grito: costas em arco, garganta para o céu
	var grita := Poses.p(abre, {"y": -0.03, "hip": Vector3(-8, -8, 0), "spine": Vector3(-19, 3, 0), "head": Vector3(-40, 2, 0),
		"al": [Vector3(0.78, -0.56, -0.38), Vector3(0.66, -0.66, 0.34)], "ar": [Vector3(-0.78, -0.56, -0.38), Vector3(-0.66, -0.66, 0.34)]})
	# depois: a cabeça cai, os braços pendem. Silêncio
	var pende := Poses.p(de_pe, {"y": -0.05, "fist": 0.15, "hip": Vector3(4, -4, 0), "spine": Vector3(17, 2, 0), "head": Vector3(38, 4, 0),
		"al": [Vector3(0.20, -0.96, 0.24), Vector3(0.05, -0.97, 0.22)], "ar": [Vector3(-0.20, -0.96, 0.24), Vector3(-0.05, -0.97, 0.22)]})
	# controle: reto, mãos soltas, queixo baixo e o olho por cima. Não precisa de guarda
	var calmo := Poses.p(de_pe, {"fist": 0.35, "hip": Vector3(-2, -6, 0), "spine": Vector3(-2, 2, 0), "head": Vector3(13, 3, 0),
		"al": [Vector3(0.34, -0.93, -0.06), Vector3(0.14, -0.96, 0.22)], "ar": [Vector3(-0.34, -0.93, -0.06), Vector3(-0.14, -0.96, 0.22)]})
	# tremor: cresce com a força. Nunca mexe o quadril, senão o pé escorrega
	var treme := func(d: Dictionary, k: float, i: int) -> Dictionary:
		var q := 1.0 if i % 2 == 0 else -1.0
		return Poses.p(d, {"spine": d["spine"] + Vector3(0.5 * q, 0.9 * q, 0.5 * q) * k, "head": d["head"] + Vector3(0.6 * q, -1.1 * q, 0) * k,
			"al": [d["al"][0], d["al"][1] + Vector3(0, 0.03, 0.02) * q * k], "ar": [d["ar"][0], d["ar"][1] + Vector3(0, -0.03, 0.02) * q * k]})
	var segura := func(l: Array, d: Dictionary, de: float, ate: float, k0: float, k1: float) -> void:
		var i := 0
		var x := de
		while x < ate - 0.05:
			l.append([x, treme.call(d, lerpf(k0, k1, (x - de) / maxf(ate - de, 0.01)), i)])
			x += 0.07
			i += 1
	var a: Array = []

	# 1: fecha os punhos, enche o peito, solta. Um gesto só
	a = [[0.0, de_pe], [0.30, Poses.p(fecha, {"y": -0.10, "spine": Vector3(20, 0, 0), "ll": de_pe["ll"], "lr": de_pe["lr"]}), "io"]]
	a.append([0.62, Poses.p(meio, {"y": -0.06, "ll": de_pe["ll"], "lr": de_pe["lr"]}), "io"])
	a.append([0.78, Poses.p(meio, {"y": -0.10}), "io"])
	a.append([0.88, abre, "out"])
	segura.call(a, abre, 0.95, 1.25, 1.0, 0.4)
	a.append([1.45, de_pe, "io"])
	Poses._add(sk, "forma_1", a)

	# 2: trava uma vez
	a = [[0.0, de_pe], [0.32, fecha, "io"]]
	segura.call(a, fecha, 0.40, 0.80, 0.3, 0.9)
	a.append([1.05, meio, "io"])
	segura.call(a, meio, 1.12, 1.45, 0.9, 1.6)
	a.append([1.62, fecha, "io"])
	a.append([1.82, Poses.p(fecha, {"y": -0.29, "spine": Vector3(40, 0, 0)}), "io"])
	a.append([1.93, abre, "out"])
	a.append([2.05, grita, "out"])
	segura.call(a, grita, 2.12, 2.55, 1.6, 0.6)
	a.append([2.90, de_pe, "io"])
	Poses._add(sk, "forma_2", a)

	# 3: trava duas vezes, e na segunda quase vai
	a = [[0.0, de_pe], [0.38, fecha, "io"]]
	segura.call(a, fecha, 0.46, 1.05, 0.3, 1.0)
	a.append([1.25, meio, "io"])
	segura.call(a, meio, 1.32, 1.60, 1.0, 1.6)
	a.append([1.76, fecha, "io"])
	segura.call(a, fecha, 1.84, 2.10, 1.2, 1.6)
	a.append([2.32, Poses.p(abre, {"spine": Vector3(-2, 3, 0), "head": Vector3(2, 3, 0)}), "io"])
	segura.call(a, Poses.p(abre, {"spine": Vector3(-2, 3, 0), "head": Vector3(2, 3, 0)}), 2.39, 2.75, 1.6, 2.4)
	a.append([2.98, Poses.p(fecha, {"y": -0.30}), "io"])
	a.append([3.12, abre, "out"])
	a.append([3.24, grita, "out"])
	segura.call(a, grita, 3.31, 3.85, 2.2, 0.7)
	a.append([4.30, calmo, "io"])
	Poses._add(sk, "forma_3", a)

	# 4: três vezes. Cada uma vai mais longe, e a última o dobra até quase o chão
	a = [[0.0, de_pe], [0.45, fecha, "io"]]
	segura.call(a, fecha, 0.53, 1.10, 0.3, 0.9)
	a.append([1.32, meio, "io"])
	segura.call(a, meio, 1.39, 1.70, 0.9, 1.4)
	a.append([1.88, fecha, "io"])
	a.append([2.20, abre, "io"])
	segura.call(a, abre, 2.27, 2.72, 1.5, 2.2)
	a.append([2.90, Poses.p(meio, {"y": -0.20}), "io"])
	a.append([3.14, Poses.p(grita, {"head": Vector3(-20, 2, 0)}), "io"])
	segura.call(a, Poses.p(grita, {"head": Vector3(-20, 2, 0)}), 3.21, 3.78, 2.0, 2.8)
	a.append([4.02, Poses.p(fecha, {"y": -0.32, "spine": Vector3(44, 0, 0)}), "io"])
	segura.call(a, Poses.p(fecha, {"y": -0.32, "spine": Vector3(44, 0, 0)}), 4.09, 4.22, 0.5, 0.5)
	a.append([4.33, abre, "out"])
	a.append([4.45, grita, "out"])
	segura.call(a, grita, 4.52, 5.15, 2.6, 0.7)
	a.append([5.90, calmo, "io"])
	Poses._add(sk, "forma_4", a)

	# 5: uma subida só, do chão até a garganta rasgar; solta lá em cima, pende no silêncio, e volta outra pessoa
	a = [[0.0, de_pe], [0.28, fecha, "io"]]
	var i5 := 0
	var x5 := 0.36
	while x5 < 6.52:
		var u := (x5 - 0.36) / 6.16
		var d: Dictionary
		if u < 0.42:
			d = _entre(fecha, meio, smoothstep(0.05, 0.42, u))
		elif u < 0.72:
			d = _entre(meio, abre, smoothstep(0.42, 0.72, u))
		else:
			d = _entre(abre, grita, smoothstep(0.72, 1.0, u))
		d["head"] = d["head"] - Vector3(20.0 * (1.0 - smoothstep(0.3, 0.7, u)) * smoothstep(0.0, 0.06, u), 0, 0)      # o rosto aparece desde o começo
		a.append([x5, treme.call(d, 0.3 + 2.9 * u * u, i5)])
		x5 += 0.075
		i5 += 1
	a.append([6.59, grita])
	a.append([7.05, pende, "io"])
	a.append([7.90, Poses.p(pende, {"spine": Vector3(18, 2, 0)}), "io"])
	a.append([8.16, calmo, "out"])
	a.append([8.90, calmo])
	Poses._add(sk, "forma_5", a)
	Poses._add(sk, "forma_calmo", [[0.0, calmo], [1.3, Poses.p(calmo, {"spine": Vector3(-4, 2, 0)}), "io"], [2.6, calmo, "io"]], true)
	# o ki acabou: o joelho cede, a mão procura a coxa, e ele se segura de pé
	var cede := Poses.p(pende, {"y": -0.17, "spine": Vector3(38, 0, 0), "head": Vector3(20, 0, 0), "fist": 0.3,
		"al": [Vector3(0.16, -0.72, 0.66), Vector3(0.10, -0.86, 0.44)], "ar": [Vector3(-0.16, -0.72, 0.66), Vector3(-0.10, -0.86, 0.44)],
		"ll": [Vector3(0.34, -0.84, 0.40), Vector3(0.08, -0.93, -0.34)], "lr": [Vector3(-0.34, -0.84, 0.40), Vector3(-0.08, -0.93, -0.34)]})
	Poses._add(sk, "forma_cai", [[0.0, de_pe], [0.26, cede, "io"], [0.60, Poses.p(cede, {"spine": Vector3(30, 0, 0)}), "io"], [0.95, cede, "io"], [1.30, de_pe, "io"]])

	# ---------- poderes
	# lança: puxa o braço lá atrás, o quadril vira, a mão sai reta como quem atira um dardo curto
	var l1 := Poses.p(de_pe, {"y": -0.13, "fist": 0.3, "hip": Vector3(2, -52, 0), "spine": Vector3(4, -30, 0), "head": Vector3(2, 66, 0),
		"al": [Vector3(0.97, -0.06, 0.20), Vector3(0.98, 0.08, 0.14)], "ar": [Vector3(-0.50, 0.02, -0.86), Vector3(0.10, 0.50, 0.86)],
		"ll": [Vector3(0.34, -0.88, 0.34), Vector3(0.06, -0.97, -0.22)], "lr": [Vector3(-0.40, -0.84, 0.10), Vector3(-0.10, -0.86, -0.50)]})
	var l2 := Poses.p(l1, {"y": -0.17, "fist": 0.1, "hip": Vector3(8, 24, 0), "spine": Vector3(10, 16, 0), "head": Vector3(-4, -36, 0),
		"al": [Vector3(0.50, -0.70, -0.50), Vector3(0.0, -0.40, 0.60)], "ar": [Vector3(-0.66, 0.16, 0.74), Vector3(-0.63, 0.14, 0.76)],
		"ll": [Vector3(0.20, -0.74, 0.64), Vector3(0.02, -0.97, -0.24)], "lr": [Vector3(-0.26, -0.90, -0.34), Vector3(-0.08, -0.72, -0.69)]})
	Poses._add(sk, "pod_lanca", [[0.0, de_pe], [0.24, l1, "io"], [0.34, l1], [0.42, l2, "out"], [0.60, l2], [0.85, de_pe, "io"]])
	# chuva: recolhe embaixo e empurra o céu com a palma
	var c1 := Poses.p(fecha, {"fist": 0.2, "y": -0.22, "spine": Vector3(24, -14, 0), "ar": [Vector3(-0.24, -0.88, 0.40), Vector3(0.10, -0.20, 0.97)], "al": [Vector3(0.24, -0.88, 0.40), Vector3(-0.30, -0.10, 0.94)]})
	var c2 := Poses.p(de_pe, {"fist": 0.0, "y": 0.0, "hip": Vector3(-4, -10, 0), "spine": Vector3(-14, -8, 0), "head": Vector3(-46, 6, 0),
		"ar": [Vector3(-0.14, 0.98, 0.10), Vector3(-0.02, 0.99, 0.06)], "al": [Vector3(0.60, -0.76, -0.24), Vector3(0.40, -0.70, 0.58)]})
	var c3 := Poses.p(de_pe, {"fist": 0.5, "y": -0.10, "spine": Vector3(16, 10, 0), "head": Vector3(-4, 0, 0), "ar": [Vector3(-0.20, -0.30, 0.93), Vector3(-0.02, -0.70, 0.71)]})
	Poses._add(sk, "pod_chuva", [[0.0, de_pe], [0.26, c1, "io"], [0.40, c2, "out"], [0.95, c2], [1.10, c3, "out"], [1.45, c3], [1.75, de_pe, "io"]])
	# nascente: a mão espalmada bate no chão e ele empurra para baixo com o corpo inteiro
	var n1 := Poses.p(de_pe, {"fist": 0.0, "y": 0.0, "spine": Vector3(-14, 10, 0), "head": Vector3(-4, 0, 0), "ar": [Vector3(-0.36, 0.84, 0.36), Vector3(-0.06, 0.96, 0.24)]})
	var n2 := Poses.p(de_pe, {"fist": 0.0, "y": -0.46, "hip": Vector3(34, -10, 0), "spine": Vector3(48, 10, 0), "head": Vector3(-34, 0, 0),
		"ar": [Vector3(-0.10, -0.94, 0.32), Vector3(-0.02, -0.99, 0.06)], "al": [Vector3(0.80, -0.30, -0.52), Vector3(0.50, -0.50, -0.70)],
		"ll": [Vector3(0.50, -0.42, 0.75), Vector3(0.04, -0.94, -0.34)], "lr": [Vector3(-0.56, -0.58, 0.58), Vector3(-0.10, -0.66, -0.74)]})
	Poses._add(sk, "pod_nascente", [[0.0, de_pe], [0.30, n1, "io"], [0.46, n2, "out"], [1.15, Poses.p(n2, {"y": -0.49, "spine": Vector3(51, 10, 0)})], [1.60, de_pe, "io"]])


static func _entre(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var d := {}
	for c in b:
		if not a.has(c):
			d[c] = b[c]
		elif b[c] is Array:
			d[c] = [a[c][0].lerp(b[c][0], k), a[c][1].lerp(b[c][1], k)]
		elif b[c] is Vector3:
			d[c] = a[c].lerp(b[c], k)
		else:
			d[c] = lerpf(a[c], b[c], k)
	for c in a:
		if not d.has(c):
			d[c] = a[c]
	return d
