extends RefCounted
# PULOS: cada clipe tem 1,0 de comprimento e é um pulo inteiro, do empurrão ao pé que procura o chão.
# Quem toca o clipe não é o relógio, é a física: a posição nele é quanto do pulo já passou. Pulo curto passa depressa, comprido devagar,
# e o corpo nunca fica parado esperando. Três famílias: "p" parado, "a" andando, "c" correndo.
const Poses = preload("res://scripts/poses.gd")
const Lua = preload("res://scripts/lua.gd")
const PRONTOS := "res://models/pulos.res"
const P := ["p0", "p1", "p1e", "p2", "p3", "p4", "p4e"]
const A := ["a0", "a0e", "a1", "a1e", "a2", "a2e", "a3", "a3e"]
const C := ["c0", "c0e", "c1", "c1e", "c2", "c2e", "c3", "c3e", "c4", "c4e"]
const V := ["v0", "v0e", "v1", "v1e"]          # na velocidade máxima
const D := ["d0", "d0e", "d1", "d1e"]          # segundo pulo, no ar
const H := ["h0", "h0e"]                       # botão segurado: sobe até o fim
const L := ["l0", "l0e"]                       # de lado, encarando alguém (l0 = para a esquerda)
const T := ["t0"]                              # para trás


static func _k(hip: Vector3, spine: Vector3, head: Vector3, l: Array, r: Array, al: Array, ar: Array, fl := 30.0, fr := 30.0, fist := 0.25, y := 0.0) -> Dictionary:
	var pe := func(sg: float, q: Array) -> Array: return Lua._p(sg, q[0], q[1], q[2] if q.size() > 2 else 0.08)
	var br := func(sg: float, q: Array) -> Array: return Lua._b(sg, q[0], q[1], q[2] if q.size() > 2 else 0.45, q[3] if q.size() > 3 else 0.28)
	return {"air": true, "y": y, "fist": fist, "hip": hip, "spine": spine, "head": head, "ll": pe.call(1.0, l), "lr": pe.call(-1.0, r), "al": br.call(1.0, al), "ar": br.call(-1.0, ar), "fl": fl, "fr": fr}


# pose pelo nome: [chaves]. Perna: [coxa à frente, joelho, abertura]. Braço: [giro, cotovelo, para fora, antebraço para fora]
static func chaves(n: String) -> Array:
	var v := func(x: float, y := 0.0, z := 0.0) -> Vector3: return Vector3(x, y, z)
	# empurrão: a perna estica até a ponta do pé e o braço puxa o corpo para cima
	var emp := _k(v.call(6), v.call(4), v.call(-6), [14, 34], [12, 30], [-34, 34], [-38, 34], 18, 18, 0.35)
	var sobe := _k(v.call(2), v.call(-9), v.call(-12), [-6, 6], [-9, 8], [128, 34, 0.40], [118, 38, 0.42], 46, 46, 0.3)
	# procura o chão: joelho já meio dobrado, ponta do pé voltando, braços abertos para equilibrar
	var abre := _k(v.call(6), v.call(2), v.call(10), [22, 36], [16, 30], [74, 30, 0.95, 0.6], [66, 32, 0.98, 0.62], 22, 22, 0.15)
	var pousa := _k(v.call(12), v.call(12), v.call(10), [36, 48], [32, 46], [38, 44, 0.80, 0.4], [30, 46, 0.84, 0.4], 2, 2, 0.2)
	# andando e correndo cai um pé de cada vez
	var abre1 := _k(v.call(9, 8), v.call(1, -10), v.call(6), [44, 30], [-14, 40], [30, 46, 0.75, 0.4], [96, 40, 0.70, 0.4], 6, 34, 0.2)
	var pousa1 := _k(v.call(11, 7), v.call(9, -10), v.call(4), [36, 18], [-2, 78], [-14, 56, 0.55, 0.3], [62, 58, 0.50, 0.25], -6, 30, 0.25)
	match n:
		"p0":      # joelhos no peito
			return [[0.0, emp], [0.14, sobe], [0.34, _k(v.call(14), v.call(16), v.call(-4), [84, 96], [78, 100], [66, 44, 0.42], [60, 46, 0.42], 24, 24, 0.4)], [0.50, _k(v.call(18), v.call(22), v.call(-10), [104, 118], [98, 120], [44, 52, 0.40], [40, 52, 0.40], 28, 28, 0.5)], [0.76, abre], [1.0, pousa]]
		"p1":      # tesoura: as pernas se cruzam no alto e trocam
			return [[0.0, emp], [0.14, sobe], [0.32, _k(v.call(6, -14), v.call(-6, 22), v.call(-4, -8), [62, 44], [-34, 40], [-30, 46, 0.7], [118, 34, 0.6], 24, 44)], [0.58, _k(v.call(6, 14), v.call(-4, -22), v.call(4, 8), [-28, 52], [58, 40], [108, 36, 0.65], [-24, 48, 0.7], 42, 20)], [0.80, abre], [1.0, pousa]]
		"p2":      # estrela: abre tudo no alto e recolhe
			return [[0.0, emp], [0.14, sobe], [0.30, _k(v.call(-4), v.call(-14), v.call(-10), [10, 22, 0.30], [10, 22, 0.30], [150, 14, 0.8, 0.7], [150, 14, 0.8, 0.7], 34, 34, 0.05)], [0.48, _k(v.call(-6), v.call(-17), v.call(-8), [18, 14, 0.72], [18, 14, 0.72], [128, 12, 1.9, 1.7], [128, 12, 1.9, 1.7], 40, 40, 0.0)], [0.78, abre], [1.0, pousa]]
		"p3":      # arco: calcanhar no bumbum, peito aberto para o céu
			return [[0.0, emp], [0.14, sobe], [0.32, _k(v.call(-2), v.call(-18), v.call(-18), [-14, 70], [-18, 76], [158, 26, 0.7, 0.4], [152, 30, 0.72, 0.4], 44, 44)], [0.50, _k(v.call(2), v.call(-24), v.call(-20), [-20, 112], [-24, 118], [176, 30, 0.75, 0.4], [170, 34, 0.75, 0.4], 48, 48, 0.1)], [0.76, abre], [1.0, pousa]]
		"p4":      # um joelho e um punho: salto de quem alcança a prateleira de cima
			return [[0.0, emp], [0.15, _k(v.call(2, -10), v.call(-10, 16), v.call(-14), [-8, 6], [58, 86], [20, 40, 0.4], [150, 20, 0.30], 46, 12, 0.5)], [0.44, _k(v.call(-3, -14), v.call(-14, 22, 5), v.call(-18, -6), [-14, 12], [98, 104], [-34, 36, 0.6], [176, 8, 0.20, 0.10], 50, 8, 0.8)], [0.76, _k(v.call(5, 0), v.call(2, 4), v.call(8), [14, 26], [44, 52], [40, 36, 0.9, 0.5], [92, 38, 0.85, 0.5], 24, 12)], [1.0, pousa]]
		"a0":      # passo largo por cima da poça
			return [[0.0, _k(v.call(12, -8), v.call(2, 12), v.call(-6), [-18, 12], [50, 78], [62, 60], [-46, 48], 40, 8)], [0.20, _k(v.call(10, -12), v.call(-6, 20), v.call(-8), [-34, 18], [78, 50], [92, 44], [-62, 40, 0.6], 46, 6)], [0.48, _k(v.call(9, -8), v.call(-8, 16), v.call(-4), [-44, 46], [72, 18], [104, 40, 0.6], [-56, 36, 0.75], 44, 16)], [0.76, _espelha(abre1)], [1.0, _espelha(pousa1)]]
		"a1":      # troca de pé no ar
			return [[0.0, _k(v.call(12, -8), v.call(2, 12), v.call(-6), [-18, 12], [50, 78], [62, 60], [-46, 48], 40, 8)], [0.22, _k(v.call(8, -10), v.call(-6, 18), v.call(-8), [-30, 26], [84, 74], [100, 40], [-58, 40, 0.6], 44, 10)], [0.50, _k(v.call(8, 4), v.call(-4, -6), v.call(0), [44, 92], [12, 28], [28, 50, 0.6], [36, 48, 0.7], 20, 34)], [0.78, abre1], [1.0, pousa1]]
		"a2":      # barreira: uma perna passa esticada, a outra dobra de lado
			return [[0.0, _k(v.call(14, -6), v.call(6, 10), v.call(-8), [-16, 14], [56, 88], [70, 60], [-40, 50], 40, 6)], [0.24, _k(v.call(20, -8), v.call(14, 14), v.call(-16), [-16, 74, 0.35], [92, 34], [98, 30], [-54, 40, 0.7], 34, 0)], [0.48, _k(v.call(18, 0), v.call(14, 2), v.call(-14), [38, 104, 0.80], [74, 12], [78, 34, 0.6], [-20, 44, 0.8], 14, 4)], [0.76, _espelha(abre1)], [1.0, _espelha(pousa1)]]
		"a3":      # pulinho leve: os dois joelhos, os braços por fora
			return [[0.0, _k(v.call(10, -6), v.call(3, 8), v.call(-6), [-14, 14], [40, 70], [40, 50], [-36, 46], 38, 10)], [0.22, _k(v.call(8, -6), v.call(-2, 8), v.call(-6), [26, 70], [70, 90], [96, 30, 0.9, 0.6], [70, 34, 0.95, 0.6], 26, 14)], [0.50, _k(v.call(12, 4), v.call(8, -4), v.call(-6), [78, 98], [64, 92], [80, 26, 1.3, 0.9], [84, 26, 1.3, 0.9], 20, 22)], [0.78, abre1], [1.0, pousa1]]
		"c0":      # corre no ar: três passadas no vazio e os braços em moinho
			var l: Array = [[0.0, _k(v.call(18, -10), v.call(0, 18), v.call(-10), [-24, 8], [66, 96], [96, 60], [-60, 44], 46, 6)]]
			for i in 6:
				var f := PI * (0.10 + i * 0.36)
				var c := cos(f)
				var s := sin(f)
				l.append([0.13 + i * 0.125, _k(v.call(10 + 3 * s, -10 * c), v.call(-8 + 4 * s, 20 * c, 4 * s), v.call(-4, -10 * c), [8 - 56 * c, 48 - 40 * s * (1.0 if i < 3 else -1.0)], [8 + 56 * c, 48 + 40 * s * (1.0 if i < 3 else -1.0)], [60 + 92 * cos(f - 0.3), 38, 0.75, 0.5], [30 - 92 * cos(f - 0.3), 38, 0.78, 0.5], 24, 24, 0.12)])
			l.append([0.88, abre1])
			l.append([1.0, pousa1])
			return l
		"c1":      # voa em espacate e fecha a tesoura só no fim
			return [[0.0, _k(v.call(18, -10), v.call(0, 18), v.call(-10), [-24, 8], [66, 96], [96, 60], [-60, 44], 46, 6)], [0.16, _k(v.call(13, -14), v.call(-10, 24), v.call(-10), [-42, 16], [88, 44], [140, 28, 0.5], [-74, 34, 0.7], 48, 10)], [0.38, _k(v.call(9, -12), v.call(-14, 22, 3), v.call(-6), [-58, 24], [92, 10], [164, 20, 0.7, 0.4], [-88, 26, 0.95, 0.7], 50, 24, 0.1)], [0.58, _k(v.call(10, -4), v.call(-10, 10, 4), v.call(-2), [-46, 60], [74, 16], [120, 30, 0.95, 0.6], [-40, 34, 1.1, 0.8], 46, 14, 0.1)], [0.80, _espelha(abre1)], [1.0, _espelha(pousa1)]]
		"c2":      # salto em distância: arqueia, pendura, e joga as pernas para a frente
			return [[0.0, _k(v.call(18, -10), v.call(0, 18), v.call(-10), [-24, 8], [66, 96], [96, 60], [-60, 44], 46, 6)], [0.18, _k(v.call(6, -6), v.call(-16, 10), v.call(-14), [-34, 34], [40, 70], [150, 24, 0.6], [40, 40, 0.8], 46, 24)], [0.38, _k(v.call(-2, 0), v.call(-26, 0), v.call(-14), [-36, 74], [-30, 66], [178, 18, 0.7, 0.4], [172, 18, 0.7, 0.4], 48, 48, 0.05)], [0.62, _k(v.call(16, 2), v.call(18, 0), v.call(-8), [62, 84], [52, 80], [112, 20, 0.55], [104, 20, 0.55], 20, 22)], [0.82, _k(v.call(6, 6), v.call(16, -8), v.call(0), [70, 26], [40, 52], [56, 24, 0.7], [70, 24, 0.7], -4, 10)], [1.0, pousa1]]
		"c3":      # barreirista em voo: tronco deita na coxa, o pé de trás vem por fora
			return [[0.0, _k(v.call(18, -10), v.call(0, 18), v.call(-10), [-24, 8], [66, 96], [96, 60], [-60, 44], 46, 6)], [0.20, _k(v.call(26, -10), v.call(18, 16), v.call(-24), [-30, 60, 0.30], [98, 40], [104, 22], [-66, 36, 0.8], 40, 0)], [0.42, _k(v.call(28, -2), v.call(22, 6), v.call(-28), [18, 108, 0.90], [92, 8], [88, 24, 0.6], [-34, 40, 1.0], 20, 0)], [0.62, _k(v.call(18, 8), v.call(6, -10), v.call(-14), [80, 100, 0.40], [34, 14], [20, 44, 0.8], [40, 40, 0.9], 10, 24)], [0.82, abre1], [1.0, pousa1]]
		"c4":      # joelhada alta e braços de asa: sobe como quem pisa num degrau que não existe, e pisa em outro
			return [[0.0, _k(v.call(18, -10), v.call(0, 18), v.call(-10), [-24, 8], [66, 96], [96, 60], [-60, 44], 46, 6)], [0.18, _k(v.call(6, -10), v.call(-12, 18), v.call(-14), [-28, 10], [108, 116], [150, 30, 0.8, 0.5], [30, 40, 1.0, 0.7], 50, 14)], [0.40, _k(v.call(4, 2), v.call(-8, -2), v.call(-8), [34, 92], [58, 40], [104, 18, 1.5, 1.3], [104, 18, 1.5, 1.3], 30, 30, 0.05)], [0.60, _k(v.call(6, 10), v.call(-10, -18), v.call(-8), [104, 112], [-22, 16], [36, 36, 1.1, 0.7], [140, 30, 0.8, 0.5], 14, 48, 0.1)], [0.82, abre1], [1.0, pousa1]]
		"v0":      # flecha: os dois braços param no fim da remada, a perna da frente fura o vento, e só no fim ele abre para frear
			return [[0.0, _k(v.call(24, -8), v.call(4, 16), v.call(-22), [-28, 10], [70, 92], [40, 70], [-74, 30], 46, 4)], [0.14, _k(v.call(26, -10), v.call(-4, 16), v.call(-22), [-46, 14], [92, 60], [-30, 30, 0.4], [-86, 22, 0.45], 50, 8, 0.5)], [0.34, _k(v.call(30, -6), v.call(-6, 10), v.call(-26), [-52, 26], [84, 22], [-82, 12, 0.42], [-88, 12, 0.42], 52, 18, 0.35)], [0.58, _k(v.call(26, -2), v.call(-4, 4), v.call(-20), [-40, 48], [70, 26], [-66, 18, 0.7, 0.5], [-70, 18, 0.7, 0.5], 46, 14, 0.25)], [0.80, _k(v.call(14, 6), v.call(4, -8), v.call(-6), [-8, 62], [48, 30], [10, 34, 1.0, 0.7], [-6, 36, 1.0, 0.7], 30, 4, 0.15)], [1.0, _espelha(pousa1)]]
		"v1":      # puxa o ar: uma braçada só, dos dois braços, da frente até atrás do quadril
			return [[0.0, _k(v.call(24, -8), v.call(4, 16), v.call(-22), [-28, 10], [70, 92], [40, 70], [-74, 30], 46, 4)], [0.16, _k(v.call(14, -8), v.call(-12, 10), v.call(-14), [-44, 18], [74, 84], [128, 22, 0.4], [112, 26, 0.45], 50, 10, 0.1)], [0.36, _k(v.call(24, -4), v.call(4, 6), v.call(-22), [-46, 50], [62, 62], [70, 14, 0.75, 0.6], [62, 14, 0.75, 0.6], 48, 18, 0.0)], [0.58, _k(v.call(30, 0), v.call(8, 0), v.call(-28), [-30, 70], [36, 50], [-64, 20, 0.6, 0.4], [-68, 20, 0.6, 0.4], 44, 28, 0.3)], [0.80, abre1], [1.0, pousa1]]
		"d0":      # pisa no próprio ar: junta, e a perna estoura para baixo
			return [[0.0, _k(v.call(20), v.call(22), v.call(-16), [82, 108], [68, 104], [-40, 50, 0.5], [-44, 50, 0.5], 14, 10, 0.6)], [0.13, _k(v.call(10, -8), v.call(4, 12), v.call(-14), [-10, 6], [84, 104], [70, 40, 0.4], [20, 60, 0.4], 50, 12, 0.6)], [0.34, _k(v.call(0, -8), v.call(-14, 14), v.call(-16), [-18, 14], [72, 96], [156, 16, 0.35], [-36, 40, 0.6], 52, 14, 0.35)], [0.56, _k(v.call(4, 2), v.call(-8, -4), v.call(-4), [14, 44], [40, 62], [112, 26, 0.9, 0.6], [60, 34, 1.0, 0.7], 34, 26, 0.1)], [0.80, abre], [1.0, pousa]]
		"d1":      # as duas pernas batem juntas, os braços abrem como quem segura a borda do ar
			return [[0.0, _k(v.call(24), v.call(26), v.call(-18), [92, 116], [86, 116], [60, 60, 0.6], [56, 60, 0.6], 16, 16, 0.6)], [0.14, _k(v.call(6), v.call(-2), v.call(-14), [-4, 4], [-8, 6], [20, 24, 1.1, 0.9], [16, 24, 1.1, 0.9], 52, 52, 0.0)], [0.36, _k(v.call(-2), v.call(-16), v.call(-14), [-22, 34], [-14, 26], [-30, 16, 1.2, 1.0], [-34, 16, 1.2, 1.0], 48, 48, 0.05)], [0.58, _k(v.call(8, 4), v.call(4, -6), v.call(0), [36, 62], [10, 40], [40, 28, 1.3, 1.0], [30, 28, 1.3, 1.0], 26, 32, 0.1)], [0.80, abre], [1.0, pousa]]
		"h0":      # sobe inteiro esticado, demora lá em cima solto, e desce juntando as pernas
			return [[0.0, emp], [0.12, sobe], [0.30, _k(v.call(-2, -8), v.call(-14, 12), v.call(-20), [-12, 6], [16, 40], [174, 10, 0.28], [40, 30, 0.6], 54, 36, 0.2)], [0.50, _k(v.call(-2, -4), v.call(-16, 6), v.call(-8), [-14, 26], [34, 66], [130, 24, 1.0, 0.7], [70, 24, 1.3, 1.1], 46, 30, 0.05)], [0.68, _k(v.call(8, 2), v.call(4, -2), v.call(8), [30, 60], [44, 74], [84, 26, 1.4, 1.1], [80, 26, 1.4, 1.1], 30, 28, 0.05)], [0.85, abre], [1.0, pousa]]
		"l0":      # de lado sem tirar o olho: a perna de fora empurra e fica, a guarda não abre
			return [[0.0, _k(v.call(10, 0, 8), v.call(8, 0, -6), v.call(-6), [26, 40, 0.10], [10, 26, 0.45], [58, 88, 0.45, -0.1], [52, 92, 0.45, -0.1], 10, 34, 0.9)], [0.22, _k(v.call(10, 0, 16), v.call(8, 0, -12), v.call(-6), [58, 84, 0.25], [2, 12, 0.70], [66, 84, 0.5, 0.0], [44, 80, 0.7, 0.1], 16, 44, 0.9)], [0.55, _k(v.call(12, 0, 8), v.call(10, 0, -4), v.call(-6), [46, 64, 0.35], [30, 58, 0.45], [58, 80, 0.6, 0.05], [50, 84, 0.6, 0.0], 14, 24, 0.9)], [1.0, _k(v.call(14, 0, -4), v.call(12, 0, 4), v.call(-8), [34, 50, 0.40], [30, 48, 0.22], [56, 88, 0.45, -0.1], [50, 92, 0.45, -0.1], 0, 6, 0.9)]]
		"t0":      # para trás: as pernas vão para a frente, o quadril recua, os olhos ficam
			return [[0.0, _k(v.call(16), v.call(12), v.call(-14), [44, 40], [34, 40], [50, 86, 0.45, -0.1], [46, 90, 0.45, -0.1], 0, 0, 0.9)], [0.24, _k(v.call(22), v.call(18), v.call(-22), [72, 34, 0.12], [48, 60, 0.12], [84, 40, 0.6, 0.3], [70, 46, 0.7, 0.4], 30, 20, 0.5)], [0.55, _k(v.call(18), v.call(18), v.call(-18), [58, 70], [66, 78], [62, 66, 0.65, 0.1], [56, 70, 0.65, 0.1], 18, 14, 0.7)], [1.0, _k(v.call(16), v.call(14), v.call(-14), [18, 44], [42, 40], [54, 88, 0.45, -0.1], [48, 92, 0.45, -0.1], 6, 0, 0.9)]]
	return []


static func _espelha(d: Dictionary) -> Dictionary:
	var e := Poses.mirror(d)
	for k in d:
		if not e.has(k):
			e[k] = d[k]
	e["fl"] = d.get("fr", 0.0)
	e["fr"] = d.get("fl", 0.0)
	return e


static func assa(sk: Skeleton3D) -> void:
	for n in P + A + C + V + D + H + L + T:
		var ks: Array = chaves(String(n).trim_suffix("e"))
		if String(n).ends_with("e"):
			ks = ks.map(func(q): return [q[0], _espelha(q[1])])
		Poses._add(sk, "pulo_" + n, Lua._curva(ks))
