extends RefCounted
# Animações próprias, criadas em código a partir de poses-chave.
# Eixos do modelo: +Z frente, +X esquerda, +Y cima. Braços relativos ao peito, pernas ao quadril.

const FINGERS := ["index", "middle", "ring", "pinky"]

static var cache: AnimationLibrary
# poses que não tocam o chão
const AIR := ["hover", "fly", "fly_fast", "fly_up", "fly_brake", "fly_go", "fly_spin"]
# golpes: o pé de apoio fica cravado e o quadril passa por cima dele
const PIN := ["jab", "cross", "hook", "kick", "knee", "upper", "palm", "spin", "hammer", "slam", "settle_l", "settle_r", "rest_l", "rest_r"]
# atraso de cada junta em segundos: o quadril puxa, a mão chega por último
const LAG := {"spine_01": 0.004, "spine_02": 0.009, "spine_03": 0.014, "neck_01": 0.02, "Head": 0.032, "clavicle": 0.016, "upperarm": 0.02, "lowerarm": 0.034, "hand": 0.05, "thigh": 0.0, "calf": 0.012, "foot": 0.022, "ball": 0.034}

# pose base: guarda de luta
const GUARD := {
	"y": -0.09, "hip": Vector3(6, -22, 0), "spine": Vector3(10, 4, 0), "head": Vector3(-6, 18, 0),
	"al": [Vector3(0.35, -0.75, 0.45), Vector3(-0.35, 0.45, 0.85)],
	"ar": [Vector3(-0.45, -0.85, 0.1), Vector3(0.25, 0.5, 0.8)],
	"ll": [Vector3(0.28, -0.93, 0.3), Vector3(0.05, -0.95, -0.25)],
	"lr": [Vector3(-0.3, -0.93, -0.2), Vector3(-0.1, -0.85, -0.5)],
}


static func p(base: Dictionary, changes: Dictionary) -> Dictionary:
	var d := base.duplicate()
	d.merge(changes, true)
	return d


# braço por alvo: diz onde o punho deve ficar (em volta do peito) e para onde o cotovelo aponta
static func reach(side: float, target: Vector3, elbow: Vector3) -> Array:
	var sh := Vector3(0.212 * side, 1.4555, -0.0654)
	var l1 := 0.251
	var l2 := 0.2436
	var d := target - sh
	var n := clampf(d.length(), 0.06, (l1 + l2) * 0.985)
	var u := d.normalized()
	var side_v := (elbow - u * elbow.dot(u)).normalized()
	var a := acos(clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0))
	var up := u * cos(a) + side_v * sin(a)
	return [up, ((sh + u * n) - (sh + up * l1)).normalized()]


static func mirror(d: Dictionary) -> Dictionary:
	var f := Vector3(-1, 1, 1)
	var r := Vector3(1, -1, -1)
	return {"y": d["y"], "hip": d["hip"] * r, "spine": d["spine"] * r, "head": d["head"] * r,
		"al": [d["ar"][0] * f, d["ar"][1] * f], "ar": [d["al"][0] * f, d["al"][1] * f],
		"ll": [d["lr"][0] * f, d["lr"][1] * f], "lr": [d["ll"][0] * f, d["ll"][1] * f]}


static func library(sk: Skeleton3D) -> AnimationLibrary:
	if cache:
		return cache
	cache = AnimationLibrary.new()
	var g := GUARD
	var breathe := p(g, {"y": -0.115, "spine": Vector3(13, 4, 0), "al": [Vector3(0.4, -0.72, 0.45), Vector3(-0.35, 0.5, 0.82)]})
	_add(sk, "idle", [[0.0, g], [1.1, breathe], [2.2, g]], true)

	# jab: recua um pouco, estoura, passa do ponto e volta
	var jab_a := p(g, {"hip": Vector3(6, -34, 0), "al": [Vector3(0.6, -0.7, 0.0), Vector3(-0.2, 0.4, 0.9)]})
	var jab_h := p(g, {"y": -0.12, "hip": Vector3(12, -6, 0), "spine": Vector3(12, -30, 0), "head": Vector3(-6, 30, 0),
		"al": [Vector3(0.05, 0.0, 1.0), Vector3(-0.05, 0.02, 1.0)]})
	_add(sk, "jab", [[0.0, g], [0.09, jab_a, "io"], [0.16, jab_h, "out"], [0.24, jab_h], [0.40, g, "io"]])

	var cross_a := p(g, {"hip": Vector3(8, 5, 0), "spine": Vector3(8, 30, 0), "ar": [Vector3(-0.7, -0.5, -0.5), Vector3(0.1, 0.3, 0.95)]})
	var cross_h := p(g, {"y": -0.15, "hip": Vector3(14, -45, 0), "spine": Vector3(16, -35, 0), "head": Vector3(-10, 60, 0),
		"ar": [Vector3(0.1, 0.0, 1.0), Vector3(0.15, 0.0, 1.0)], "al": [Vector3(0.5, -0.8, -0.3), Vector3(-0.2, 0.6, 0.6)],
		"lr": [Vector3(-0.25, -0.85, -0.5), Vector3(-0.1, -0.8, -0.6)], "ll": [Vector3(0.3, -0.8, 0.55), Vector3(0.0, -1.0, -0.15)]})
	_add(sk, "cross", [[0.0, g], [0.11, cross_a, "io"], [0.20, cross_h, "out"], [0.29, cross_h], [0.46, g, "io"]])

	# chute lateral alto
	var kick_a := p(g, {"y": -0.06, "hip": Vector3(0, -55, 0), "lr": [Vector3(-0.3, -0.2, 0.9), Vector3(-0.1, -1.0, -0.1)]})
	var kick_h := p(g, {"y": -0.02, "hip": Vector3(-8, 50, -14), "spine": Vector3(-14, 10, -18), "head": Vector3(0, -40, 10),
		"lr": [Vector3(-0.45, 0.2, 0.87), Vector3(-0.45, 0.28, 0.85)], "ll": [Vector3(0.1, -1.0, -0.05), Vector3(0.0, -1.0, -0.05)],
		"al": [Vector3(0.8, -0.3, 0.3), Vector3(0.1, 0.5, 0.8)], "ar": [Vector3(-0.8, -0.5, -0.3), Vector3(-0.5, -0.3, -0.6)]})
	_add(sk, "kick", [[0.0, g], [0.14, kick_a, "io"], [0.24, kick_h, "back"], [0.36, kick_h], [0.58, g, "io"]])

	# martelo: os dois punhos de cima para baixo
	var ham_a := p(g, {"y": 0.02, "hip": Vector3(-8, 0, 0), "spine": Vector3(-28, 0, 0), "head": Vector3(10, 0, 0),
		"al": [Vector3(0.25, 0.95, 0.0), Vector3(-0.3, 0.8, -0.5)], "ar": [Vector3(-0.25, 0.95, 0.0), Vector3(0.3, 0.8, -0.5)]})
	var ham_h := p(g, {"y": -0.24, "hip": Vector3(22, 0, 0), "spine": Vector3(40, 0, 0), "head": Vector3(-30, 0, 0),
		"al": [Vector3(0.1, -0.45, 0.9), Vector3(-0.2, -0.65, 0.75)], "ar": [Vector3(-0.1, -0.45, 0.9), Vector3(0.2, -0.65, 0.75)],
		"ll": [Vector3(0.3, -0.75, 0.6), Vector3(0.05, -0.85, -0.5)], "lr": [Vector3(-0.3, -0.9, -0.3), Vector3(-0.1, -0.6, -0.8)]})
	_add(sk, "hammer", [[0.0, g], [0.22, ham_a, "io"], [0.31, ham_h, "out"], [0.46, ham_h], [0.70, g, "io"]])

	var block := p(g, {"y": -0.16, "spine": Vector3(18, 0, 0), "head": Vector3(8, 15, 0),
		"al": [Vector3(0.2, -0.45, 0.87), Vector3(-0.75, 0.65, 0.15)], "ar": [Vector3(-0.2, -0.45, 0.87), Vector3(0.75, 0.65, 0.2)]})
	_add(sk, "block", [[0.0, block], [0.5, p(block, {"y": -0.175})], [1.0, block]], true)

	# carregando ki: junta tudo no centro, abre de uma vez e segura numa base larga, tremendo
	var gather := {"y": -0.3, "hip": Vector3(20, 0, 0), "spine": Vector3(34, 0, 0), "head": Vector3(22, 0, 0),
		"al": [Vector3(0.15, -0.6, 0.75), Vector3(-0.85, 0.25, 0.4)], "ar": [Vector3(-0.15, -0.6, 0.75), Vector3(0.85, 0.3, 0.45)],
		"ll": [Vector3(0.45, -0.75, 0.45), Vector3(0.1, -0.9, -0.4)], "lr": [Vector3(-0.45, -0.75, 0.45), Vector3(-0.1, -0.9, -0.4)]}
	# de pé e aberto: coluna reta, peito para fora, cotovelos afastados e punhos cerrados na altura da cintura
	var chg := {"y": 0.0, "hip": Vector3(-3, -10, 0), "spine": Vector3(3, 5, 0), "head": Vector3(25, 5, 0),
		"al": [Vector3(0.60, -0.75, -0.30), Vector3(0.36, -0.50, 0.79)], "ar": [Vector3(-0.60, -0.75, -0.30), Vector3(-0.36, -0.50, 0.79)],
		"ll": [Vector3(0.34, -0.88, 0.36), Vector3(0.10, -0.96, -0.26)], "lr": [Vector3(-0.38, -0.92, 0.04), Vector3(-0.12, -0.90, -0.42)]}
	var burst := p(chg, {"hip": Vector3(-8, -10, 0), "spine": Vector3(-14, 4, 0), "head": Vector3(20, 4, 0),
		"al": [Vector3(0.86, -0.42, -0.30), Vector3(0.62, -0.42, 0.66)], "ar": [Vector3(-0.86, -0.42, -0.30), Vector3(-0.62, -0.42, 0.66)]})
	_add(sk, "charge_in", [[0.0, g], [0.16, gather, "io"], [0.27, burst, "out"], [0.42, burst], [0.62, chg, "io"]])
	var keys: Array = []
	for i in 33:
		# respiração pesada: o peito enche e os ombros sobem, a cabeça fica baixa, com raiva; tremor por cima
		var w := i / 32.0 * TAU
		var q := 1.0 if i % 2 == 0 else -1.0
		var br := sin(w)
		keys.append([i * 0.06, p(chg, {"hip": Vector3(-3 - 1.5 * br, -10, 0.5 * q), "spine": Vector3(3 - 6 * br, 5 + 1.1 * q, 0.7 * q), "head": Vector3(25 + 4 * br, 5 - 1.4 * q, 0),
			"al": [Vector3(0.60 + 0.06 * br, -0.75 + 0.05 * br, -0.30), Vector3(0.36 + 0.03 * q, -0.50 + 0.07 * br, 0.79)],
			"ar": [Vector3(-0.60 - 0.06 * br, -0.75 + 0.05 * br, -0.30), Vector3(-0.36 + 0.03 * q, -0.50 + 0.07 * br, 0.79)]})])
	keys[32][1] = keys[0][1]
	_add(sk, "charge", keys, true)
	# soltando o ki: encolhe, explode para cima, fica de pé e grita para o céu
	var dip := p(chg, {"hip": Vector3(16, -8, 0), "spine": Vector3(22, 4, 0), "head": Vector3(30, 4, 0),
		"al": [Vector3(0.42, -0.72, 0.42), Vector3(-0.30, 0.30, 0.90)], "ar": [Vector3(-0.42, -0.72, 0.42), Vector3(0.30, 0.30, 0.90)],
		"ll": [Vector3(0.40, -0.66, 0.64), Vector3(0.10, -0.90, -0.42)], "lr": [Vector3(-0.42, -0.72, 0.42), Vector3(-0.12, -0.82, -0.56)]})
	var yell := p(chg, {"hip": Vector3(-3, -8, 0), "spine": Vector3(-15, 3, 0), "head": Vector3(-44, 2, 0),
		"al": [Vector3(0.70, -0.62, -0.34), Vector3(0.62, -0.62, 0.40)], "ar": [Vector3(-0.70, -0.62, -0.34), Vector3(-0.62, -0.62, 0.40)],
		"ll": [Vector3(0.24, -0.97, 0.12), Vector3(0.12, -0.99, -0.06)], "lr": [Vector3(-0.28, -0.96, -0.02), Vector3(-0.14, -0.98, -0.14)]})
	var ok: Array = [[0.0, chg], [0.13, dip, "io"], [0.27, yell, "out"]]
	for i in 11:
		var q := 1.0 if i % 2 == 0 else -1.0
		ok.append([0.33 + i * 0.06, p(yell, {"spine": Vector3(-15 - 0.25 * i, 3 + 1.2 * q, 0.8 * q), "head": Vector3(-44 - 0.4 * i, 2 - 1.8 * q, 0),
			"al": [Vector3(0.70 + 0.03 * q, -0.62, -0.34), Vector3(0.62, -0.62 + 0.05 * q, 0.40)], "ar": [Vector3(-0.70 + 0.03 * q, -0.62, -0.34), Vector3(-0.62, -0.62 - 0.05 * q, 0.40)]})])
	ok.append([1.45, p(chg, {"hip": Vector3(1, -4, 0), "spine": Vector3(6, 2, 0), "head": Vector3(6, 2, 0), "fist": 0.6,
		"al": [Vector3(0.30, -0.95, 0.0), Vector3(0.12, -0.94, 0.30)], "ar": [Vector3(-0.30, -0.95, 0.0), Vector3(-0.12, -0.94, 0.30)],
		"ll": [Vector3(0.14, -0.99, 0.06), Vector3(0.06, -0.99, -0.06)], "lr": [Vector3(-0.18, -0.98, 0.02), Vector3(-0.08, -0.99, -0.10)]}), "io"])
	_add(sk, "charge_out", ok)

	# onda: energia reunida acima da cabeça, depois empurrada com as duas palmas
	var kc := {"y": -0.1, "hip": Vector3(-4, 0, 0), "spine": Vector3(-20, 0, 0), "head": Vector3(8, 0, 0),
		"al": [Vector3(0.45, 0.85, 0.1), Vector3(-0.45, 0.85, 0.15)], "ar": [Vector3(-0.45, 0.85, 0.1), Vector3(0.45, 0.85, 0.15)],
		"ll": [Vector3(0.4, -0.85, 0.35), Vector3(0.05, -0.95, -0.25)], "lr": [Vector3(-0.4, -0.85, -0.3), Vector3(-0.1, -0.9, -0.4)]}
	var kf := {"y": -0.2, "hip": Vector3(10, 0, 0), "spine": Vector3(12, 0, 0), "head": Vector3(-10, 0, 0),
		"al": [Vector3(-0.12, 0.0, 1.0), Vector3(-0.14, -0.02, 1.0)], "ar": [Vector3(0.12, -0.04, 1.0), Vector3(0.14, 0.0, 1.0)],
		"ll": [Vector3(0.35, -0.75, 0.55), Vector3(0.05, -1.0, -0.15)], "lr": [Vector3(-0.35, -0.8, -0.5), Vector3(-0.15, -0.8, -0.6)]}
	_add(sk, "beam_charge", [[0.0, g], [0.22, kc, "out"], [0.34, p(kc, {"y": -0.13})], [0.45, kc]])
	_add(sk, "beam_fire", [[0.0, kf], [0.06, p(kf, {"spine": Vector3(8, 0, 0)})], [0.12, kf]], true)

	# decolagem: punho no chão, mola nas pernas e corpo esticado na subida
	var crouch := {"y": -0.56, "hip": Vector3(34, 14, 0), "spine": Vector3(30, 10, 0), "head": Vector3(-40, -10, 0),
		"al": [Vector3(0.55, -0.35, -0.75), Vector3(0.25, -0.5, -0.8)], "ar": [Vector3(-0.1, -0.95, 0.3), Vector3(0.05, -1.0, 0.1)],
		"ll": [Vector3(0.35, -0.15, 0.93), Vector3(0.05, -0.95, -0.3)], "lr": [Vector3(-0.3, -0.75, 0.3), Vector3(-0.05, -0.15, -0.98)]}
	var rise := {"air": true, "fist": 0.7, "y": 0.05, "hip": Vector3(-4, 0, 0), "spine": Vector3(-16, 0, 0), "head": Vector3(-34, 0, 0),
		"al": [Vector3(0.28, -0.95, -0.2), Vector3(0.12, -0.98, -0.05)], "ar": [Vector3(-0.28, -0.95, -0.2), Vector3(-0.12, -0.98, -0.05)],
		"ll": [Vector3(0.06, -1.0, 0.0), Vector3(0.0, -1.0, -0.1)], "lr": [Vector3(-0.1, -0.88, 0.45), Vector3(-0.04, -0.8, -0.6)]}
	_add(sk, "takeoff", [[0.0, g], [0.17, crouch, "out"], [0.24, p(crouch, {"y": -0.6})], [0.33, rise, "out"], [0.6, rise]])
	_add(sk, "land", [[0.0, crouch], [0.14, p(crouch, {"y": -0.6})], [0.34, p(crouch, {"y": -0.5}), "io"], [0.6, g, "io"]])
	_add(sk, "fly_up", [[0.0, rise], [0.5, p(rise, {"y": 0.08, "spine": Vector3(-19, 0, 0)})], [1.0, rise]], true)

	var hover := {"fist": 0.45, "y": 0.0, "hip": Vector3(2, -12, 0), "spine": Vector3(0, 4, 0), "head": Vector3(2, 8, 0),
		"al": [Vector3(0.38, -0.92, 0.05), Vector3(0.12, -0.92, 0.32)], "ar": [Vector3(-0.38, -0.92, 0.05), Vector3(-0.12, -0.92, 0.32)],
		"ll": [Vector3(0.1, -0.98, 0.1), Vector3(0.02, -0.97, -0.22)], "lr": [Vector3(-0.12, -0.84, 0.5), Vector3(-0.05, -0.8, -0.58)]}
	var hover2 := p(hover, {"y": 0.07, "hip": Vector3(-2, -10, 1.5), "spine": Vector3(-5, 3, -1.5), "al": [Vector3(0.46, -0.88, 0.0), Vector3(0.18, -0.92, 0.28)],
		"ar": [Vector3(-0.46, -0.88, 0.0), Vector3(-0.18, -0.92, 0.28)], "ll": [Vector3(0.12, -0.98, 0.04), Vector3(0.03, -0.95, -0.3)], "lr": [Vector3(-0.13, -0.88, 0.42), Vector3(-0.05, -0.85, -0.5)]})
	_add(sk, "hover", [[0.0, hover], [1.0, hover2], [2.0, hover]], true)

	# cruzeiro: peito à frente, braços soltos para trás, uma perna flexionada
	var fly := {"fist": 0.55, "y": 0.0, "hip": Vector3(52, 0, 0), "spine": Vector3(-14, 0, 0), "head": Vector3(-36, 0, 0),
		"al": [Vector3(0.34, -0.88, -0.34), Vector3(0.2, -0.97, -0.05)], "ar": [Vector3(-0.34, -0.88, -0.34), Vector3(-0.2, -0.97, -0.05)],
		"ll": [Vector3(0.07, -1.0, -0.04), Vector3(0.03, -0.98, -0.2)], "lr": [Vector3(-0.1, -0.93, 0.34), Vector3(-0.05, -0.8, -0.6)]}
	var fly2 := p(fly, {"y": 0.045, "spine": Vector3(-18, 2, 2), "al": [Vector3(0.38, -0.86, -0.3), Vector3(0.24, -0.96, 0.0)],
		"ar": [Vector3(-0.38, -0.86, -0.3), Vector3(-0.24, -0.96, 0.0)], "ll": [Vector3(0.08, -0.99, 0.04), Vector3(0.03, -0.96, -0.28)], "lr": [Vector3(-0.1, -0.96, 0.26), Vector3(-0.05, -0.84, -0.54)]})
	_add(sk, "fly", [[0.0, fly], [0.7, fly2], [1.4, fly]], true)
	# velocidade máxima: corpo em flecha, braços colados, vibração do vento
	var fast := {"y": 0.0, "hip": Vector3(82, 0, 0), "spine": Vector3(-7, 0, 0), "head": Vector3(-62, 0, 0),
		"al": [Vector3(0.2, -0.97, -0.12), Vector3(0.06, -0.99, 0.02)], "ar": [Vector3(-0.2, -0.97, -0.12), Vector3(-0.06, -0.99, 0.02)],
		"ll": [Vector3(0.04, -1.0, 0.0), Vector3(0.0, -1.0, -0.05)], "lr": [Vector3(-0.05, -1.0, 0.05), Vector3(-0.01, -0.99, -0.12)]}
	var fast2 := p(fast, {"y": 0.012, "hip": Vector3(83, 0, 1.2), "spine": Vector3(-8, 1, 0), "al": [Vector3(0.23, -0.96, -0.1), Vector3(0.08, -0.99, 0.03)], "lr": [Vector3(-0.05, -1.0, 0.02), Vector3(-0.01, -0.99, -0.08)]})
	_add(sk, "fly_fast", [[0.0, fast], [0.07, fast2], [0.15, fast], [0.21, p(fast2, {"hip": Vector3(82, 0, -1.2)})], [0.3, fast]], true)
	# freada no ar: joga as pernas para a frente e abre os braços
	var brake := {"fist": 0.25, "y": 0.0, "hip": Vector3(-28, 0, 0), "spine": Vector3(14, 0, 0), "head": Vector3(12, 0, 0),
		"al": [Vector3(0.9, -0.1, 0.35), Vector3(0.5, 0.1, 0.8)], "ar": [Vector3(-0.9, -0.1, 0.35), Vector3(-0.5, 0.1, 0.8)],
		"ll": [Vector3(0.16, -0.75, 0.65), Vector3(0.05, -0.95, -0.1)], "lr": [Vector3(-0.16, -0.5, 0.85), Vector3(-0.05, -0.95, -0.3)]}
	_add(sk, "fly_brake", [[0.0, fly], [0.14, brake, "out"], [0.32, brake], [0.6, hover, "io"]])

	# desaparecer: antebraços cruzam na frente do peito e cortam para baixo
	var x_arms := p(g, {"y": -0.1, "hip": Vector3(4, 0, 0), "spine": Vector3(10, 0, 0), "head": Vector3(12, 0, 0),
		"al": [Vector3(0.1, -0.35, 0.93), Vector3(-0.8, 0.6, 0.1)], "ar": [Vector3(-0.1, -0.35, 0.93), Vector3(0.8, 0.6, 0.2)]})
	var cut := p(g, {"y": -0.04, "hip": Vector3(-2, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-6, 0, 0),
		"al": [Vector3(0.75, -0.65, -0.1), Vector3(0.55, -0.8, 0.2)], "ar": [Vector3(-0.75, -0.65, -0.1), Vector3(-0.55, -0.8, 0.2)]})
	_add(sk, "vanish", [[0.0, g], [0.09, x_arms, "out"], [0.13, x_arms], [0.18, cut, "out"], [0.3, cut]])
	_add(sk, "appear", [[0.0, p(crouch, {"y": -0.34, "hip": Vector3(18, 24, 0)})], [0.26, g, "io"]])

	# ---- mais golpes, cada um com preparo, impacto que passa do ponto e volta à guarda
	var hk_a := p(g, {"y": -0.16, "hip": Vector3(8, -48, 0), "spine": Vector3(10, -26, 0), "head": Vector3(-4, 60, 0), "al": [Vector3(0.95, -0.3, -0.25), Vector3(0.2, 0.0, 1.0)]})
	var hk_h := p(g, {"y": -0.13, "hip": Vector3(10, 34, 0), "spine": Vector3(8, 40, 6), "head": Vector3(-4, -40, 0), "al": [Vector3(0.45, 0.02, 0.9), Vector3(-0.98, 0.05, 0.25)],
		"ll": [Vector3(0.25, -0.9, 0.0), Vector3(0.1, -0.9, -0.45)], "lr": [Vector3(-0.35, -0.85, 0.35), Vector3(-0.1, -0.98, -0.15)]})
	_add(sk, "hook", [[0.0, g], [0.1, hk_a, "io"], [0.19, hk_h, "back"], [0.28, hk_h], [0.46, g, "io"]])
	var kn_a := p(g, {"y": -0.18, "spine": Vector3(16, 0, 0), "al": [Vector3(0.3, 0.1, 0.95), Vector3(-0.2, 0.2, 0.95)], "ar": [Vector3(-0.3, 0.1, 0.95), Vector3(0.2, 0.2, 0.95)]})
	var kn_h := p(g, {"y": 0.04, "hip": Vector3(-16, 22, 0), "spine": Vector3(24, 0, 0), "head": Vector3(0, -10, 0), "al": [Vector3(0.45, -0.75, 0.3), Vector3(0.05, -0.55, 0.8)], "ar": [Vector3(-0.45, -0.75, 0.3), Vector3(-0.05, -0.55, 0.8)],
		"lr": [Vector3(-0.1, 0.35, 0.93), Vector3(-0.05, -0.85, -0.5)], "ll": [Vector3(0.1, -1.0, 0.0), Vector3(0.0, -1.0, -0.05)]})
	_add(sk, "knee", [[0.0, g], [0.12, kn_a, "io"], [0.21, kn_h, "back"], [0.31, kn_h], [0.5, g, "io"]])
	var up_a := p(g, {"y": -0.36, "hip": Vector3(18, 34, 0), "spine": Vector3(24, 24, 10), "head": Vector3(-26, -30, 0), "ar": [Vector3(-0.5, -0.8, -0.3), Vector3(-0.05, -0.55, 0.85)],
		"ll": [Vector3(0.4, -0.6, 0.65), Vector3(0.05, -0.9, -0.4)], "lr": [Vector3(-0.4, -0.65, 0.35), Vector3(-0.1, -0.7, -0.7)]})
	var up_h := p(g, {"y": 0.05, "hip": Vector3(-10, -40, 0), "spine": Vector3(-18, -30, 0), "head": Vector3(-14, 50, 0), "ar": [Vector3(-0.1, 0.85, 0.5), Vector3(0.05, 0.99, 0.1)], "al": [Vector3(0.6, -0.75, -0.25), Vector3(0.0, 0.2, 0.95)],
		"ll": [Vector3(0.15, -0.99, 0.0), Vector3(0.05, -1.0, -0.05)], "lr": [Vector3(-0.2, -0.9, 0.35), Vector3(-0.05, -0.8, -0.6)]})
	_add(sk, "upper", [[0.0, g], [0.15, up_a, "io"], [0.25, up_h, "out"], [0.37, up_h], [0.6, g, "io"]])
	var pl_a := p(g, {"y": -0.24, "hip": Vector3(4, 30, 0), "spine": Vector3(4, 20, 0), "head": Vector3(-4, -45, 0), "al": [Vector3(0.55, -0.7, -0.3), Vector3(-0.5, 0.0, 0.85)], "ar": [Vector3(-0.5, -0.65, -0.5), Vector3(0.3, 0.1, 0.95)]})
	var pl_h := p(g, {"y": -0.26, "hip": Vector3(16, 0, 0), "spine": Vector3(18, 0, 0), "head": Vector3(-18, 0, 0), "al": [Vector3(0.1, -0.1, 1.0), Vector3(-0.1, 0.12, 1.0)], "ar": [Vector3(-0.1, -0.1, 1.0), Vector3(0.1, -0.12, 1.0)],
		"ll": [Vector3(0.3, -0.7, 0.65), Vector3(0.05, -0.99, -0.1)], "lr": [Vector3(-0.3, -0.75, -0.6), Vector3(-0.15, -0.75, -0.65)]})
	_add(sk, "palm", [[0.0, g], [0.18, pl_a, "io"], [0.27, pl_h, "out"], [0.42, pl_h], [0.68, g, "io"]])
	# chute giratório: o quadril dá a volta inteira
	var sp := func(yaw: float, leg: Array, y: float) -> Dictionary:
		return p(g, {"y": y, "hip": Vector3(-6, yaw, -10), "spine": Vector3(-8, 0, -14), "head": Vector3(0, 0, 8), "lr": leg, "ll": [Vector3(0.05, -1.0, 0.0), Vector3(0.0, -1.0, -0.1)],
			"al": [Vector3(0.8, -0.4, 0.1), Vector3(-0.1, 0.3, 0.9)], "ar": [Vector3(-0.8, -0.4, 0.1), Vector3(0.1, 0.3, 0.9)]})
	var bent := [Vector3(-0.4, -0.35, 0.8), Vector3(-0.1, -0.9, -0.4)]
	var out := [Vector3(-0.97, 0.18, 0.15), Vector3(-0.97, 0.2, 0.12)]
	_add(sk, "spin", [[0.0, g], [0.1, sp.call(-120.0, bent, -0.12), "io"], [0.19, sp.call(-215.0, bent, 0.0)], [0.28, sp.call(-275.0, out, 0.03), "out"], [0.37, sp.call(-300.0, out, 0.02)], [0.5, sp.call(-345.0, bent, -0.06), "io"], [0.66, p(g, {"hip": Vector3(6, -382, 0)}), "io"]])
	# defesa quebrada pelo chefe / golpe de área
	var sl_a := p(g, {"y": 0.05, "hip": Vector3(-14, 0, 0), "spine": Vector3(-24, 0, 0), "head": Vector3(-6, 0, 0), "al": [Vector3(0.75, 0.6, -0.1), Vector3(0.1, 0.95, 0.1)], "ar": [Vector3(-0.75, 0.6, -0.1), Vector3(-0.1, 0.95, 0.1)]})
	var sl_h := p(crouch, {"y": -0.52, "hip": Vector3(34, 0, 0), "al": [Vector3(0.35, -0.85, 0.4), Vector3(0.15, -0.95, 0.25)], "ar": [Vector3(-0.35, -0.85, 0.4), Vector3(-0.15, -0.95, 0.25)]})
	_add(sk, "slam", [[0.0, g], [0.3, sl_a, "io"], [0.4, sl_h, "out"], [0.72, sl_h], [1.0, g, "io"]])

	var glide := p(g, {"y": -0.18, "spine": Vector3(20, 0, 0), "ll": [Vector3(0.4, -0.85, 0.3), Vector3(0.1, -0.9, -0.4)],
		"lr": [Vector3(-0.4, -0.85, -0.25), Vector3(-0.15, -0.75, -0.65)]})
	_add(sk, "glide", [[0.0, glide], [0.3, p(glide, {"y": -0.15})], [0.6, glide]], true)

	# levar golpe: cada um dobra o corpo de um jeito
	var hurt := func(n: String, hit: Dictionary, back: Dictionary):
		_add(sk, n, [[0.0, g], [0.07, p(g, hit), "out"], [0.20, p(g, hit)], [0.42, p(g, back), "io"], [0.70, g, "io"]])
	hurt.call("hurt_head", {"hip": Vector3(-8, -18, 0), "spine": Vector3(-20, 6, 0), "head": Vector3(-34, 8, 0), "fist": 0.4, "al": [Vector3(0.7, -0.6, 0.35), Vector3(0.3, -0.1, 0.95)], "ar": [Vector3(-0.75, -0.6, 0.1), Vector3(-0.4, -0.3, 0.85)],
		"ll": [Vector3(0.22, -0.9, 0.42), Vector3(0.06, -0.99, 0.0)], "lr": [Vector3(-0.3, -0.9, -0.35), Vector3(-0.1, -0.86, -0.5)]}, {"spine": Vector3(8, 6, 0), "head": Vector3(10, 14, 0)})
	hurt.call("hurt_l", {"hip": Vector3(2, 14, 6), "spine": Vector3(6, 34, 12), "head": Vector3(4, 46, 18), "fist": 0.4, "al": [Vector3(0.6, -0.75, -0.2), Vector3(0.3, -0.5, 0.8)], "ar": [Vector3(-0.35, -0.8, 0.5), Vector3(0.1, 0.1, 1.0)]}, {"spine": Vector3(14, 14, 4), "head": Vector3(10, 20, 4)})
	hurt.call("hurt_r", {"hip": Vector3(2, -46, -6), "spine": Vector3(6, -34, -12), "head": Vector3(4, -46, -18), "fist": 0.4, "ar": [Vector3(-0.6, -0.75, -0.2), Vector3(-0.3, -0.5, 0.8)], "al": [Vector3(0.35, -0.8, 0.5), Vector3(-0.1, 0.1, 1.0)]}, {"spine": Vector3(14, -10, -4), "head": Vector3(10, 4, -4)})
	hurt.call("hurt_gut", {"hip": Vector3(26, -14, 0), "spine": Vector3(40, 0, 0), "head": Vector3(22, 6, 0), "fist": 0.7, "al": reach(1.0, Vector3(0.05, 1.12, 0.17), Vector3(1, -0.3, -0.2)), "ar": reach(-1.0, Vector3(-0.05, 1.08, 0.19), Vector3(-1, -0.3, -0.2)),
		"ll": [Vector3(0.2, -0.72, 0.66), Vector3(0.05, -0.86, -0.5)], "lr": [Vector3(-0.24, -0.78, 0.5), Vector3(-0.08, -0.72, -0.68)]}, {"hip": Vector3(16, -14, 0), "spine": Vector3(28, 0, 0), "head": Vector3(4, 8, 0)})
	hurt.call("hurt_up", {"hip": Vector3(-14, -12, 0), "spine": Vector3(-30, 0, 0), "head": Vector3(-50, 0, 0), "fist": 0.3, "al": [Vector3(0.85, -0.3, 0.2), Vector3(0.7, 0.2, 0.6)], "ar": [Vector3(-0.85, -0.3, 0.2), Vector3(-0.7, 0.2, 0.6)],
		"ll": [Vector3(0.18, -0.98, 0.1), Vector3(0.08, -0.99, -0.1)], "lr": [Vector3(-0.22, -0.97, 0.0), Vector3(-0.1, -0.97, -0.2)]}, {"spine": Vector3(-6, 4, 0), "head": Vector3(-10, 10, 0)})
	# rajada de socos: tronco vai de um lado para o outro, um braço entra enquanto o outro arma
	var fl_l := p(g, {"y": -0.16, "hip": Vector3(16, -4, 0), "spine": Vector3(16, -24, 0), "head": Vector3(-12, 26, 0), "al": [Vector3(0.05, 0.02, 1.0), Vector3(-0.05, 0.04, 1.0)], "ar": [Vector3(-0.62, -0.62, -0.5), Vector3(0.0, 0.15, 1.0)], "ll": [Vector3(0.28, -0.76, 0.6), Vector3(0.03, -0.98, -0.16)], "lr": [Vector3(-0.28, -0.8, -0.52), Vector3(-0.12, -0.78, -0.62)]})
	var fl_r := p(fl_l, {"hip": Vector3(16, -30, 0), "spine": Vector3(16, 24, 0), "head": Vector3(-12, 2, 0), "ar": [Vector3(-0.05, 0.02, 1.0), Vector3(0.05, 0.04, 1.0)], "al": [Vector3(0.62, -0.62, -0.5), Vector3(0.0, 0.15, 1.0)]})
	_add(sk, "flurry", [[0.0, fl_l], [0.03, fl_l], [0.12, fl_r, "out"], [0.15, fl_r], [0.24, fl_l, "out"]], true)
	var fl_a := p(g, {"y": -0.2, "hip": Vector3(4, 20, 0), "spine": Vector3(-6, 26, 0), "head": Vector3(-2, -30, 0), "fist": 1.0, "al": [Vector3(0.6, -0.65, -0.45), Vector3(-0.1, 0.3, 0.95)], "ar": [Vector3(-0.65, -0.6, -0.5), Vector3(0.1, 0.3, 0.95)]})
	_add(sk, "flurry_in", [[0.0, g], [0.26, fl_a, "io"], [0.34, fl_l, "out"]])
	# ki pequeno, uma mão de cada vez
	var bl_l := p(g, {"hip": Vector3(6, -8, 0), "spine": Vector3(4, -26, 0), "head": Vector3(-4, 28, 0), "fist": 0.1, "al": [Vector3(0.08, 0.02, 1.0), Vector3(0.0, 0.05, 1.0)], "ar": [Vector3(-0.55, -0.7, -0.4), Vector3(0.05, 0.2, 0.98)]})
	var bl_r := p(g, {"hip": Vector3(6, -36, 0), "spine": Vector3(4, 26, 0), "head": Vector3(-4, 6, 0), "fist": 0.1, "ar": [Vector3(-0.08, 0.02, 1.0), Vector3(0.0, 0.05, 1.0)], "al": [Vector3(0.55, -0.7, -0.4), Vector3(-0.05, 0.2, 0.98)]})
	_add(sk, "blast_l", [[0.0, bl_r], [0.12, bl_l, "out"], [0.26, bl_l], [0.46, g, "io"]])
	_add(sk, "blast_r", [[0.0, bl_l], [0.12, bl_r, "out"], [0.26, bl_r], [0.46, g, "io"]])
	# corrida de herói: cada perna passa por contato, apoio, impulso, recolhe e joga o joelho
	var LEG := [[0.0, Vector3(0, -0.78, 0.62), Vector3(0, -0.99, 0.05)], [0.12, Vector3(0, -0.96, 0.28), Vector3(0, -0.88, -0.48)], [0.32, Vector3(0, -0.76, -0.65), Vector3(0, -0.72, -0.70)],
		[0.46, Vector3(0, -0.86, -0.50), Vector3(0, 0.12, -0.99)], [0.66, Vector3(0, -0.86, 0.50), Vector3(0, -0.12, -0.99)], [0.84, Vector3(0, -0.30, 0.95), Vector3(0, -0.93, -0.36)], [1.0, Vector3(0, -0.78, 0.62), Vector3(0, -0.99, 0.05)]]
	var leg_at := func(ph: float, side: float, pitch: float) -> Array:
		var t := fposmod(ph, 1.0)
		var i := 0
		while t > LEG[i + 1][0]:
			i += 1
		var w: float = smoothstep(0.0, 1.0, (t - LEG[i][0]) / (LEG[i + 1][0] - LEG[i][0]))
		var res: Array = []
		for c in [1, 2]:
			var v: Vector3 = LEG[i][c].lerp(LEG[i + 1][c], w)
			# as pernas são relativas ao quadril inclinado: desfaz a inclinação
			res.append((Basis(Vector3.RIGHT, -deg_to_rad(pitch)) * v.normalized() + Vector3(0.05 * side, 0, 0)).normalized())
		return res
	for kind in ["run", "rush"]:
		var rush: bool = kind == "rush"
		var rk: Array = []
		var pitch := 30.0 if rush else 17.0
		for n in 13:
			var ph := n / 12.0
			var sw := cos(ph * TAU)              # 1 = perna esquerda na frente
			var hop := absf(sin(ph * TAU + 0.35))
			var po := {"fist": 0.75, "y": 0.0, "lift": (0.10 if rush else 0.075) * pow(clampf(sin(ph * TAU * 2.0 - 1.9), 0.0, 1.0), 1.0),
				"hip": Vector3(pitch, -13.0 * sw, 5.0 * sin(ph * TAU)), "spine": Vector3(8.0 + 4.0 * hop, 24.0 * sw, -4.0 * sin(ph * TAU)), "head": Vector3(-pitch - 6.0 - 4.0 * hop, -11.0 * sw, 0),
				"ll": leg_at.call(ph, 1.0, pitch), "lr": leg_at.call(ph + 0.5, -1.0, pitch)}
			if rush:
				# braços para trás, abertos pelo vento, com um tranco a cada passo
				var j := 0.10 * sin(ph * TAU * 2.0)
				po["fist"] = 0.45
				po["al"] = [Vector3(0.40, -0.72 + j, -0.56), Vector3(0.20, -0.62 + j, -0.76)]
				po["ar"] = [Vector3(-0.40, -0.72 - j, -0.56), Vector3(-0.20, -0.62 - j, -0.76)]
			else:
				# braços em L, cotovelo sobe atrás e o punho chega na altura do queixo
				po["al"] = [Vector3(0.26, -0.82, -0.62 * sw - 0.06), Vector3(-0.12, 0.30 - 0.35 * sw, 0.92)]
				po["ar"] = [Vector3(-0.26, -0.82, 0.62 * sw - 0.06), Vector3(0.12, 0.30 + 0.35 * sw, 0.92)]
			rk.append([ph * (0.42 if rush else 0.56), po])
		_add(sk, kind, rk, true)
	# partida no ar: encolhe, dispara esticado e assenta no cruzeiro
	var zcoil := p(hover, {"hip": Vector3(20, 0, 0), "spine": Vector3(26, 0, 0), "head": Vector3(-30, 0, 0), "fist": 0.9,
		"al": [Vector3(0.45, -0.7, 0.4), Vector3(-0.1, 0.1, 1.0)], "ar": [Vector3(-0.45, -0.7, 0.4), Vector3(0.1, 0.1, 1.0)],
		"ll": [Vector3(0.16, -0.45, 0.88), Vector3(0.05, -0.85, -0.52)], "lr": [Vector3(-0.16, -0.35, 0.93), Vector3(-0.05, -0.75, -0.66)]})
	var zshoot := p(fly, {"hip": Vector3(66, 0, 0), "spine": Vector3(-26, 0, 0), "head": Vector3(-38, 0, 0), "fist": 0.6,
		"al": [Vector3(0.55, -0.6, -0.6), Vector3(0.4, -0.7, -0.6)], "ar": [Vector3(-0.55, -0.6, -0.6), Vector3(-0.4, -0.7, -0.6)],
		"ll": [Vector3(0.05, -0.99, -0.12), Vector3(0.02, -0.98, -0.18)], "lr": [Vector3(-0.05, -0.99, -0.12), Vector3(-0.02, -0.98, -0.18)]})
	_add(sk, "fly_go", [[0.0, hover], [0.14, zcoil, "out"], [0.30, zshoot, "out"], [0.42, zshoot], [0.75, fly, "io"]])
	# giro no ar quando o turbo enche
	var ztuck := p(fly, {"hip": Vector3(74, 0, 0), "spine": Vector3(-4, 0, 0), "head": Vector3(-46, 0, 0), "fist": 1.0,
		"al": [Vector3(0.12, -0.8, 0.55), Vector3(-0.75, 0.3, 0.55)], "ar": [Vector3(-0.12, -0.8, 0.55), Vector3(0.75, 0.3, 0.55)], "ll": [Vector3(0.02, -1, 0), Vector3(0, -1, -0.05)], "lr": [Vector3(-0.02, -1, 0.04), Vector3(0, -1, -0.08)]})
	_add(sk, "fly_spin", [[0.0, fly], [0.22, ztuck, "io"], [0.92, ztuck], [1.15, zshoot, "out"], [1.5, fast, "io"]])
	# ---- gestos de gente
	var stand := {"y": 0.0, "fist": 0.35, "hip": Vector3(0, 0, 3), "spine": Vector3(1, 0, -4), "head": Vector3(0, 0, 1),
		"al": [Vector3(0.24, -0.97, 0.0), Vector3(0.08, -0.97, 0.2)], "ar": [Vector3(-0.22, -0.97, -0.02), Vector3(-0.06, -0.97, 0.22)],
		"ll": [Vector3(0.05, -1.0, 0.02), Vector3(0.02, -1.0, -0.04)], "lr": [Vector3(-0.2, -0.97, 0.1), Vector3(-0.08, -0.98, -0.14)]}
	# fim da corrida: apoia, o quadril afunda, o tronco passa do ponto, o pé de trás chega e o peso assenta
	for sd in ["l", "r"]:
		var g1 := 1.0 if sd == "l" else -1.0
		var o1 := "r" if sd == "l" else "l"
		var leg := func(x: float, y1: float, z1: float, y2: float, z2: float, side: float) -> Array:
			return [Vector3(x * side, y1, z1), Vector3(x * 0.3 * side, y2, z2)]
		var plant := p(stand, {"hip": Vector3(3, -9 * g1, -2 * g1), "spine": Vector3(-5, 12 * g1, 0), "head": Vector3(3, -5 * g1, 0), "fist": 0.55,
			"l" + sd: leg.call(0.1, -0.86, 0.5, -0.99, 0.08, g1), "l" + o1: leg.call(0.12, -0.93, -0.28, -0.8, -0.62, -g1),
			"a" + sd: [Vector3(0.36 * g1, -0.88, -0.38), Vector3(0.12 * g1, -0.86, 0.42)], "a" + o1: [Vector3(-0.3 * g1, -0.88, 0.32), Vector3(0.02 * g1, -0.62, 0.78)]})
		var sink := p(stand, {"hip": Vector3(10, -4 * g1, -4 * g1), "spine": Vector3(13, 5 * g1, 2 * g1), "head": Vector3(-9, -2 * g1, 0), "fist": 0.45,
			"l" + sd: leg.call(0.1, -0.84, 0.52, -0.92, -0.36, g1), "l" + o1: leg.call(0.12, -0.9, 0.12, -0.72, -0.7, -g1),
			"a" + sd: [Vector3(0.3 * g1, -0.94, 0.16), Vector3(0.06 * g1, -0.8, 0.58)], "a" + o1: [Vector3(-0.32 * g1, -0.94, -0.12), Vector3(-0.08 * g1, -0.88, 0.42)]})
		var joined := p(stand, {"hip": Vector3(3, 0, 4 * g1), "spine": Vector3(5, -2 * g1, -4 * g1), "head": Vector3(-3, 2 * g1, 1),
			"l" + sd: leg.call(0.08, -0.97, 0.18, -0.98, -0.16, g1), "l" + o1: leg.call(0.2, -0.96, 0.14, -0.97, -0.2, -g1),
			"a" + sd: [Vector3(0.24 * g1, -0.97, -0.08), Vector3(0.08 * g1, -0.95, 0.24)], "a" + o1: [Vector3(-0.24 * g1, -0.97, 0.06), Vector3(-0.06 * g1, -0.94, 0.3)]})
		# solta o ar: ombros sobem e caem
		var inhale := p(stand, {"hip": Vector3(-1, 0, 4 * g1), "spine": Vector3(-5, 0, -5 * g1), "head": Vector3(-5, 0, 1), "al": [Vector3(0.3, -0.95, -0.02), Vector3(0.12, -0.97, 0.18)], "ar": [Vector3(-0.3, -0.95, -0.04), Vector3(-0.12, -0.97, 0.2)]})
		var exhale := p(stand, {"spine": Vector3(5, 0, -4), "head": Vector3(4, 0, 1)})
		_add(sk, "settle_" + sd, [[0.0, plant], [0.2, sink, "out"], [0.52, joined, "io"], [0.95, inhale, "io"], [1.5, exhale, "io"], [1.95, stand, "io"]])
		_add(sk, "rest_" + sd, [[0.0, p(plant, {"hip": Vector3(1, -4 * g1, 0), "spine": Vector3(2, 5 * g1, 0), "l" + sd: leg.call(0.09, -0.95, 0.27, -0.99, -0.02, g1), "l" + o1: leg.call(0.11, -0.97, -0.16, -0.93, -0.36, -g1)})], [0.34, joined, "io"], [0.75, stand, "io"]])
	# rola os ombros e estala o pescoço de um lado para o outro
	_add(sk, "stretch", [[0.0, stand],
		[0.7, p(stand, {"spine": Vector3(-12, 0, -2), "head": Vector3(-14, 0, 0), "al": [Vector3(0.5, -0.8, -0.35), Vector3(0.3, -0.7, 0.5)], "ar": [Vector3(-0.5, -0.8, -0.35), Vector3(-0.3, -0.7, 0.5)]})],
		[1.3, p(stand, {"spine": Vector3(4, 0, -4), "head": Vector3(6, 0, 26)}), "io"], [1.8, p(stand, {"spine": Vector3(4, 0, -4), "head": Vector3(6, 0, 29)})],
		[2.4, p(stand, {"spine": Vector3(4, 0, -2), "head": Vector3(6, 0, -26)}), "io"], [2.9, p(stand, {"spine": Vector3(4, 0, -2), "head": Vector3(6, 0, -29)})],
		[3.6, stand, "io"]])
	# protege os olhos do sol e procura algo ao longe
	# a mão encosta na testa e fica; quem vira é o tronco, com a cabeça junto
	var brow := reach(-1.0, Vector3(-0.155, 1.70, 0.105), Vector3(-1.0, 0.1, 0.35))
	var scout := p(stand, {"spine": Vector3(3, 12, -2), "head": Vector3(-2, 3, 0), "fist": 0.06, "ar": brow})
	_add(sk, "scout", [[0.0, stand], [0.55, scout, "io"], [1.3, p(scout, {"spine": Vector3(4, 14, -2)})], [2.1, p(scout, {"spine": Vector3(4, -14, 1), "head": Vector3(-3, -3, 0)}), "io"], [3.0, p(scout, {"spine": Vector3(5, -17, 1), "head": Vector3(-4, -4, 0)})], [3.7, stand, "io"]])
	# braços cruzados de verdade: um por cima do outro, encostados no peito
	var fold := p(stand, {"spine": Vector3(-3, 0, -3), "head": Vector3(3, 0, 1), "fist": 0.55,
		"al": reach(1.0, Vector3(-0.085, 1.265, 0.185), Vector3(0.9, -0.7, -0.1)), "ar": reach(-1.0, Vector3(0.095, 1.305, 0.225), Vector3(-0.9, -0.7, -0.1))})
	_add(sk, "fold", [[0.0, fold], [1.5, p(fold, {"spine": Vector3(-6, 0, -3), "head": Vector3(2, 9, 1)})], [3.0, p(fold, {"spine": Vector3(-3, 0, -2), "head": Vector3(5, 4, -2)})], [4.4, p(fold, {"spine": Vector3(-6, 0, -3), "head": Vector3(1, -10, 0)})], [6.0, fold]], true)
	# mão na cintura, peso numa perna só
	var hipp := p(stand, {"hip": Vector3(-2, 10, 6), "spine": Vector3(-3, -6, -9), "head": Vector3(-2, -8, 4), "fist": 0.4,
		"al": reach(1.0, Vector3(0.215, 1.045, -0.03), Vector3(1.0, 0.0, -0.45)), "ar": [Vector3(-0.24, -0.97, 0.02), Vector3(-0.08, -0.96, 0.26)],
		"ll": [Vector3(0.10, -0.99, 0.0), Vector3(0.03, -1.0, -0.03)], "lr": [Vector3(-0.26, -0.95, 0.18), Vector3(-0.12, -0.98, -0.12)]})
	_add(sk, "hip", [[0.0, stand], [0.6, hipp, "io"], [1.9, p(hipp, {"spine": Vector3(-6, -7, -9), "head": Vector3(-3, 6, 2)})], [3.2, p(hipp, {"head": Vector3(0, -14, 5)}), "io"], [4.4, hipp], [5.1, stand, "io"]])
	# soca a palma: abre, bate, aperta e encara
	var open_w := p(stand, {"spine": Vector3(-6, 8, 0), "head": Vector3(8, 0, 0), "fist": 0.9, "al": reach(1.0, Vector3(0.14, 1.26, 0.26), Vector3(1, -0.4, 0)), "ar": reach(-1.0, Vector3(-0.30, 1.30, 0.12), Vector3(-1, -0.1, -0.5))})
	var slap := p(stand, {"spine": Vector3(5, -6, 0), "head": Vector3(10, 4, 0), "fist": 1.0, "al": reach(1.0, Vector3(0.115, 1.24, 0.27), Vector3(1, -0.4, 0)), "ar": reach(-1.0, Vector3(-0.115, 1.25, 0.27), Vector3(-1, -0.3, 0))})
	_add(sk, "palmfist", [[0.0, stand], [0.4, open_w, "io"], [0.5, slap, "out"], [0.85, slap], [1.2, open_w, "io"], [1.3, slap, "out"], [1.75, p(slap, {"spine": Vector3(9, -4, 0), "head": Vector3(14, 3, 0)}), "io"], [2.5, p(slap, {"spine": Vector3(-2, 0, 0), "head": Vector3(2, 0, 0)}), "io"], [3.1, stand, "io"]])
	# aquecimento de luta
	_add(sk, "show", [[0.0, stand], [0.45, g, "io"], [0.62, jab_a, "io"], [0.70, jab_h, "out"], [0.80, jab_h], [0.98, cross_a, "io"], [1.07, cross_h, "out"], [1.22, cross_h], [1.6, g, "io"], [2.3, breathe, "io"], [3.0, stand, "io"]])
	# confere a roupa: olha para baixo, puxa a manga, vira para os dois lados
	var see := p(stand, {"spine": Vector3(8, 10, 0), "head": Vector3(20, 14, 0), "fist": 0.5, "al": reach(1.0, Vector3(0.17, 1.20, 0.24), Vector3(1, -0.4, -0.2)), "ar": reach(-1.0, Vector3(0.02, 1.21, 0.27), Vector3(-1, -0.5, 0))})
	_add(sk, "check", [[0.0, stand], [0.5, see, "io"], [0.95, p(see, {"head": Vector3(22, 18, 0), "ar": reach(-1.0, Vector3(0.07, 1.20, 0.27), Vector3(-1, -0.5, 0))})], [1.5, p(stand, {"hip": Vector3(0, 24, 3), "spine": Vector3(-3, 14, -4), "head": Vector3(6, -14, 0)}), "io"], [2.2, p(stand, {"hip": Vector3(0, -22, 2), "spine": Vector3(-4, -14, -2), "head": Vector3(4, 16, 0)}), "io"], [2.9, stand, "io"]])
	# exausto: mãos nos joelhos, costas subindo e descendo
	var tired := {"y": 0.0, "fist": 0.25, "hip": Vector3(34, 0, 0), "spine": Vector3(30, 0, 0), "head": Vector3(-26, 0, 0),
		"al": [Vector3(0.2, -0.45, 0.87), Vector3(0.02, -0.95, 0.3)], "ar": [Vector3(-0.2, -0.45, 0.87), Vector3(-0.02, -0.95, 0.3)],
		"ll": [Vector3(0.28, -0.75, 0.65), Vector3(0.04, -0.75, -0.7)], "lr": [Vector3(-0.28, -0.75, 0.65), Vector3(-0.04, -0.75, -0.7)]}
	_add(sk, "tired", [[0.0, tired], [0.42, p(tired, {"spine": Vector3(20, 0, 0), "head": Vector3(-20, 0, 0)}), "out"], [1.0, tired, "io"]], true)
	# aceno: o cotovelo puxa, a mão atrasa
	var w0 := p(stand, {"fist": 0.05, "head": Vector3(-4, 0, 5), "ar": [Vector3(-0.8, 0.1, 0.35), Vector3(-0.35, 0.95, 0.1)]})
	var w1 := p(w0, {"ar": [Vector3(-0.8, 0.14, 0.35), Vector3(0.3, 0.95, 0.12)]})
	_add(sk, "wave", [[0.0, stand], [0.35, w0, "out"], [0.55, w1], [0.75, w0], [0.95, w1], [1.15, w0], [1.6, stand, "io"]])

	# passos de guarda: para o lado e para trás, sempre encarando o inimigo
	var arms := {"hip": Vector3(8, 0, 0), "spine": Vector3(12, 0, 0), "head": Vector3(-8, 0, 0)}
	var s0 := p(p(g, arms), {"y": -0.15, "ll": [Vector3(0.5, -0.85, 0.1), Vector3(0.2, -0.95, -0.2)], "lr": [Vector3(-0.42, -0.88, 0.05), Vector3(-0.3, -0.9, -0.25)]})
	var s1 := p(s0, {"y": -0.09, "ll": [Vector3(0.2, -0.97, 0.1), Vector3(0.1, -0.98, -0.15)], "lr": [Vector3(-0.1, -0.8, 0.5), Vector3(-0.05, -0.8, -0.6)]})
	var s2 := p(s0, {"y": -0.12, "ll": [Vector3(-0.05, -0.97, 0.1), Vector3(-0.15, -0.95, -0.15)], "lr": [Vector3(0.05, -0.95, 0.25), Vector3(0.05, -0.98, -0.1)]})
	var s3 := p(s0, {"y": -0.08, "ll": [Vector3(0.45, -0.75, 0.45), Vector3(0.2, -0.85, -0.5)], "lr": [Vector3(-0.15, -0.97, 0.1), Vector3(-0.2, -0.95, -0.15)]})
	_add(sk, "side_l", [[0.0, s0], [0.13, s1], [0.26, s2], [0.39, s3], [0.52, s0]], true)
	_add(sk, "side_r", [[0.0, mirror(s0)], [0.13, mirror(s1)], [0.26, mirror(s2)], [0.39, mirror(s3)], [0.52, mirror(s0)]], true)
	var b0 := p(p(g, arms), {"y": -0.14, "ll": [Vector3(0.15, -0.88, 0.45), Vector3(0.08, -0.98, -0.05)], "lr": [Vector3(-0.15, -0.9, -0.4), Vector3(-0.1, -0.85, -0.5)]})
	var b1 := p(b0, {"y": -0.08, "ll": [Vector3(0.12, -0.85, 0.5), Vector3(0.05, -0.75, -0.65)], "lr": [Vector3(-0.12, -0.99, 0.0), Vector3(-0.1, -0.98, -0.15)]})
	var c0 := p(b0, {"ll": mirror(b0)["ll"], "lr": mirror(b0)["lr"]})
	var c1 := p(b1, {"ll": mirror(b1)["ll"], "lr": mirror(b1)["lr"]})
	_add(sk, "back", [[0.0, b0], [0.14, b1], [0.28, c0], [0.42, c1], [0.56, b0]], true)

	# esquiva lateral: agacha, salta de lado com o corpo inclinado e pousa
	var d0 := p(g, {"y": -0.26, "hip": Vector3(14, 0, 12), "spine": Vector3(18, 0, 8), "ll": [Vector3(0.35, -0.75, 0.5), Vector3(0.1, -0.85, -0.5)], "lr": [Vector3(-0.5, -0.8, 0.2), Vector3(-0.4, -0.85, -0.3)]})
	var d1 := p(g, {"lift": 0.12, "y": -0.02, "hip": Vector3(10, 0, -30), "spine": Vector3(16, 0, -16), "head": Vector3(-8, 0, 24),
		"ll": [Vector3(0.3, -0.7, 0.6), Vector3(0.1, -0.7, -0.7)], "lr": [Vector3(-0.25, -0.95, 0.0), Vector3(-0.2, -0.95, -0.2)],
		"al": [Vector3(0.7, -0.5, 0.3), Vector3(0.1, 0.4, 0.9)], "ar": [Vector3(-0.85, -0.3, 0.0), Vector3(-0.5, 0.2, 0.8)]})
	var d2 := p(g, {"y": -0.3, "hip": Vector3(16, 0, 8), "spine": Vector3(20, 0, 8), "ll": [Vector3(0.6, -0.72, 0.3), Vector3(0.25, -0.9, -0.35)], "lr": [Vector3(-0.35, -0.7, 0.45), Vector3(-0.15, -0.8, -0.6)]})
	_add(sk, "dodge_l", [[0.0, g], [0.06, d0, "out"], [0.18, d1, "out"], [0.34, d2, "io"], [0.5, g, "io"]])
	_add(sk, "dodge_r", [[0.0, g], [0.06, mirror(d0), "out"], [0.18, mirror(d1), "out"], [0.34, mirror(d2), "io"], [0.5, g, "io"]])
	return cache


static func _ease(x: float, kind: String) -> float:
	match kind:
		"settle":
			# chega, passa um pouco do ponto e assenta
			return 1.0 - exp(-5.5 * x) * cos(6.2 * x) * (1.0 - x * x * x)
		"out":
			return 1.0 - pow(1.0 - x, 3.0)
		"back":
			return 1.0 + 2.4 * pow(x - 1.0, 3.0) + 1.4 * pow(x - 1.0, 2.0)
		"io":
			return x * x * (3.0 - 2.0 * x)
	return x * x * (3.0 - 2.0 * x)


static func _e(v: Vector3) -> Basis:
	return Basis.from_euler(v * PI / 180.0)


# Converte uma pose em rotações locais de cada osso
static func _solve(sk: Skeleton3D, pose: Dictionary) -> Dictionary:
	var hip := _e(pose["hip"])
	var sp: Vector3 = pose["spine"]
	var chest := hip * _e(sp)
	var rots := {}
	var glob := {}
	var curl_k: float = pose.get("fist", 1.0)
	# altura dos tornozelos nesta pose, para saber qual pé está apoiado
	var pel := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
	var ankle := {}
	for sd in ["l", "r"]:
		var th := sk.get_bone_global_rest(sk.find_bone("thigh_" + sd)).origin
		var kn := sk.get_bone_global_rest(sk.find_bone("calf_" + sd)).origin
		var fo := sk.get_bone_global_rest(sk.find_bone("foot_" + sd)).origin
		ankle[sd] = (pel + hip * (th - pel) + hip * (pose["l" + sd][0].normalized()) * th.distance_to(kn) + hip * (pose["l" + sd][1].normalized()) * kn.distance_to(fo)).y
	var lowest: float = minf(ankle["l"], ankle["r"])
	var yaw := Basis(Vector3.UP, hip.get_euler().y)
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		var par := sk.get_bone_parent(i)
		var pg: Basis = glob[par] if par >= 0 else Basis.IDENTITY
		var rest := sk.get_bone_global_rest(i).basis.orthonormalized()
		var gb := pg * sk.get_bone_rest(i).basis.orthonormalized()
		var side := "l" if n.ends_with("_l") else "r"
		if n == "pelvis":
			gb = hip * rest
		elif n.begins_with("spine_"):
			var k := float(n.right(1).to_int()) / 3.0
			gb = hip * _e(sp * k) * rest
		elif n == "neck_01":
			gb = chest * _e(pose["head"] * 0.4) * rest
		elif n == "Head":
			gb = chest * _e(pose["head"]) * rest
		elif n.begins_with("clavicle"):
			# o ombro sobe e avança junto com o braço
			var ua: Vector3 = pose["a" + side][0].normalized()
			var sg := 1.0 if side == "l" else -1.0
			gb = chest * Basis(Vector3.BACK, sg * clampf(ua.y + 0.35, -0.2, 1.2) * 0.32) * Basis(Vector3.UP, -sg * clampf(ua.z, -0.8, 1.0) * 0.26) * rest
		elif n.begins_with("upperarm") or n.begins_with("lowerarm"):
			var d: Vector3 = pose["a" + side][0 if n.begins_with("upper") else 1]
			gb = _aim(sk, i, ("lowerarm_" if n.begins_with("upper") else "hand_") + side, gb, chest * d.normalized())
		elif n.begins_with("thigh") or n.begins_with("calf"):
			var d: Vector3 = pose["l" + side][0 if n.begins_with("thigh") else 1]
			gb = _aim(sk, i, ("calf_" if n.begins_with("thigh") else "foot_") + side, gb, hip * d.normalized())
		elif n.begins_with("foot") and not pose.get("air", false):
			# pé apoiado fica plano no chão; o de trás levanta o calcanhar
			var up := smoothstep(0.03, 0.2, ankle[side] - lowest)
			var out := yaw * Basis(Vector3.UP, 0.22 if side == "l" else -0.22) * rest
			gb = Basis(out.get_rotation_quaternion().slerp(gb.orthonormalized().get_rotation_quaternion(), up))
		elif n.get_slice("_", 0) in FINGERS:
			# punho fechado
			var rest_local := sk.get_bone_rest(i).basis.orthonormalized()
			var parent_rest := sk.get_bone_global_rest(par).basis.orthonormalized()
			var delta := pg * parent_rest.inverse()
			var curl := Basis(Vector3(0, 0, 1), (-1.35 if side == "l" else 1.35) * curl_k)
			gb = delta * curl * parent_rest * rest_local
		glob[i] = gb.orthonormalized()
		rots[i] = (pg.inverse() * glob[i]).orthonormalized().get_rotation_quaternion()
	# quanto descer ou subir o quadril para a sola encostar no chão
	var low := INF
	var pos := {}
	for i in sk.get_bone_count():
		var par := sk.get_bone_parent(i)
		pos[i] = pos[par] + glob[par] * sk.get_bone_rest(i).origin if par >= 0 else sk.get_bone_rest(i).origin
		var n := sk.get_bone_name(i)
		if n == "pelvis":
			pos[i] = sk.get_bone_global_rest(i).origin
		if n.begins_with("foot_") or (n.begins_with("ball_") and not "leaf" in n):
			low = minf(low, pos[i].y - sk.get_bone_global_rest(i).origin.y)
	pose["_y"] = pose["y"] if pose.get("air", false) else -low + float(pose.get("lift", 0.0))
	return rots


static func _aim(sk: Skeleton3D, bone: int, child: String, gb: Basis, dir: Vector3) -> Basis:
	var c := sk.find_bone(child)
	var cur := (gb * sk.get_bone_rest(c).origin).normalized()
	return Basis(Quaternion(cur, dir)) * gb


# tempo de gente: arma o golpe, estoura, segura o contato e só então volta
const STRIKES := {"jab": 1.0, "cross": 1.0, "hook": 1.05, "knee": 1.05, "kick": 1.05, "upper": 1.05, "palm": 1.05, "hammer": 1.05, "slam": 0.8}
static var times := {}      # golpe -> [armado, contato, fim do contato, fim]


static func _add(sk: Skeleton3D, anim_name: String, keys: Array, loop := false) -> void:
	if STRIKES.has(anim_name) and keys.size() == 5:
		var kf: float = STRIKES[anim_name]
		var old: Array = keys.map(func(x): return float(x[0]))
		var at := 0.0
		var slow := [1.75, 1.05, 1.75, 1.45]
		var out: Array = [keys[0].duplicate()]
		for q in 4:
			at += (old[q + 1] - old[q]) * slow[q] * kf
			var k2: Array = keys[q + 1].duplicate()
			k2[0] = at
			out.append(k2)
		keys = out
		times[anim_name] = [keys[1][0], keys[2][0], keys[3][0], keys[4][0]]
	elif anim_name == "spin":
		keys = keys.map(func(x):
			var y: Array = x.duplicate()
			y[0] = float(y[0]) * 1.3
			return y)
		times["spin"] = [0.13, 0.36, 0.48, 0.86]
	var a := Animation.new()
	var length: float = keys[keys.size() - 1][0]
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var solved: Array = []
	for k in keys:
		k[1] = k[1].duplicate()
		if anim_name in AIR:
			k[1]["air"] = true
		solved.append(_solve(sk, k[1]))
	for i in range(1, keys.size() - 1):
		# pose segurada não congela: segue cedendo na direção do movimento
		if keys[i][1].hash() == keys[i - 1][1].hash() and not loop:
			var from: Dictionary = solved[maxi(i - 2, 0)]
			for b in solved[i]:
				var d: Quaternion = from[b].inverse() * solved[i][b]
				if d.w < 0.0:
					d = -d
				solved[i][b] = solved[i][b] * Quaternion.IDENTITY.slerp(d, 0.07)
	if anim_name in PIN or anim_name in ["land", "charge_in", "dodge_l", "dodge_r", "appear"]:
		keys[keys.size() - 1] = [length, keys[keys.size() - 1][1], "settle"]
	var pelvis := sk.find_bone("pelvis")
	var parent := sk.get_bone_global_rest(sk.get_bone_parent(pelvis))
	var tracks := {}
	for i in solved[0]:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, "Armature/Skeleton3D:" + sk.get_bone_name(i))
		tracks[i] = t
	var pt := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pt, "Armature/Skeleton3D:pelvis")
	var lag := {}
	for i in tracks:
		var n := sk.get_bone_name(i)
		var key := n if LAG.has(n) else n.get_slice("_", 0)
		lag[i] = LAG.get(key, 0.05 if key in FINGERS or key == "thumb" else 0.0)
	var steps := int(ceil(length * 30.0))
	var anchor := -1
	var held := Vector3.ZERO   # onde o pé de apoio está cravado
	var drift := Vector3.ZERO
	for s in steps + 1:
		var time := minf(length, s / 30.0)
		var seen := {}
		var now := {}
		for i in tracks:
			var tt: float = time - lag[i]
			if loop:
				tt = fposmod(tt, length)
			elif s == steps:
				tt = time  # termina exatamente na pose final
			tt = clampf(tt, 0.0, length)
			if not seen.has(tt):
				seen[tt] = _where(keys, tt)
			var at: Array = seen[tt]
			var q0: Quaternion = solved[at[0]][i]
			var q1: Quaternion = solved[at[0] + 1][i]
			if q0.dot(q1) < 0.0:
				q1 = -q1
			var q := q0.slerp(q1, clampf(at[1], 0.0, 1.0))
			if at[1] > 1.0:
				q = q1 * Quaternion.IDENTITY.slerp(q0.inverse() * q1, at[1] - 1.0)
			now[i] = q.normalized()
			a.rotation_track_insert_key(tracks[i], time, now[i])
		# mede os pés deste quadro para apoiar a sola sem atravessar nem flutuar
		var g := {}
		var ps := {}
		var low := INF
		var low_i := -1
		for i in sk.get_bone_count():
			var par := sk.get_bone_parent(i)
			var pg: Basis = g[par] if par >= 0 else Basis.IDENTITY
			g[i] = pg * Basis(now[i])
			ps[i] = sk.get_bone_global_rest(i).origin if i == pelvis else (ps[par] + pg * sk.get_bone_rest(i).origin if par >= 0 else sk.get_bone_rest(i).origin)
			var n := sk.get_bone_name(i)
			if n.begins_with("foot_") or (n.begins_with("ball_") and not "leaf" in n):
				var dy: float = ps[i].y - sk.get_bone_global_rest(i).origin.y
				if dy < low:
					low = dy
				if n.begins_with("ball_") and (low_i < 0 or ps[i].y < ps[low_i].y - 0.02):
					low_i = i
		var here := _where(keys, time)
		var k0: Dictionary = keys[here[0]][1]
		var k1: Dictionary = keys[here[0] + 1][1]
		var air := lerpf(1.0 if k0.get("air", false) else 0.0, 1.0 if k1.get("air", false) else 0.0, clampf(here[1], 0.0, 1.0))
		var lift := lerpf(float(k0.get("lift", 0.0)), float(k1.get("lift", 0.0)), here[1])
		var y := lerpf(-low + lift, lerpf(k0["y"], k1["y"], here[1]), air)
		if anim_name in PIN:
			if anchor != low_i:
				anchor = low_i
				held = ps[anchor] + drift
			drift = held - ps[anchor]
			drift.y = 0.0
			drift = drift.limit_length(0.45)
			# no fim, volta ao centro para emendar com o próximo movimento
			drift *= 1.0 - smoothstep(0.72, 1.0, time / length)
		var pos := sk.get_bone_global_rest(pelvis).origin + Vector3(drift.x, y, drift.z)
		a.position_track_insert_key(pt, time, parent.affine_inverse() * pos)
	cache.add_animation(anim_name, a)


# em que trecho das poses-chave cai um instante: [índice, peso já suavizado]
static func _where(keys: Array, time: float) -> Array:
	var i := 0
	while i < keys.size() - 2 and time > keys[i + 1][0]:
		i += 1
	var kind: String = keys[i + 1][2] if keys[i + 1].size() > 2 else "io"
	return [i, _ease(clampf((time - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0.0, 1.0), kind)]
