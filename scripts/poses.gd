extends RefCounted
# Animações próprias, criadas em código a partir de poses-chave.
# Eixos do modelo: +Z frente, +X esquerda, +Y cima. Braços relativos ao peito, pernas ao quadril.

const FINGERS := ["index", "middle", "ring", "pinky"]

# quanto cada junta do dedo dobra no punho: a da ponta dobra menos, senão a unha fura a palma
const DOBRA := [1.02, 1.12, 0.62]
# no punho o polegar deita por cima dos outros dedos. Direção de cada falange, com a mão espalmada para baixo (lado esquerdo).
# A conta parte de onde a PELE do polegar aponta, não o osso: nos dois corpos anime o osso desce e a pele vai para a frente,
# e girando pelo osso o punho do jogo inteiro ficava de polegar esticado.
const POLEGAR := [Vector3(0.72, -0.56, 0.40), Vector3(0.84, -0.50, -0.20), Vector3(0.30, 0.02, -0.95)]
const POLE_PELE := [Vector3(0.84, 0.03, 0.54), Vector3(0.62, -0.06, 0.78), Vector3(0.52, -0.12, 0.84)]
static func polegar(_sk: Skeleton3D, sd: String, j: int, curl: float) -> Basis:
	var acc := Basis.IDENTITY
	var c := Basis.IDENTITY
	var lado := Vector3(1.0 if sd == "l" else -1.0, 1.0, 1.0)
	for q in mini(j, 2) + 1:
		var d: Vector3 = (POLE_PELE[q] as Vector3).normalized() * lado
		var alvo: Vector3 = (POLEGAR[q] as Vector3).normalized() * lado
		var para := d.slerp(alvo, pow(clampf(curl, 0.0, 1.0), 1.7))
		c = Basis(Quaternion(d, (acc.inverse() * para).normalized()))
		acc = acc * c
	return c if j < 3 else Basis.IDENTITY


static var cache: AnimationLibrary
# poses que não tocam o chão
const AIR := ["cri_par", "cri_voa", "cri_vel", "cri_freia", "cri_sobe", "abi_par", "abi_voa", "abi_vel", "abi_freia", "abi_sobe", "ast_par", "ast_voa", "ast_vel", "ast_freia", "ast_sobe", "aut_par", "aut_voa", "aut_vel", "aut_freia", "aut_sobe", "fer_voa", "fer_vel", "fer_par", "fer_freia", "fer_salta", "roc_par", "roc_voa", "roc_vel", "roc_freia", "roc_monta", "esp_par", "esp_voa", "esp_vel", "esp_freia", "esp_monta", "hover", "fly", "fly_fast", "fly_up", "fly_brake", "fly_go", "fly_spin", "sky", "drop", "flexao", "leap", "senta", "caido", "bandeira", "no_colo", "colo", "colo_grito", "medita", "deita", "carona", "nada", "boia", "monta", "flutua", "fly_1", "fly_fast_1", "fly_2", "fly_fast_2", "fly_3", "fly_fast_3", "q_cruza", "q_relaxa", "q_mergulho", "q_senta", "q_estrela", "q_mortal", "q_soneca", "q_trono", "q_piao", "q_solta", "q_e_sky", "q_e_cruza", "q_e_relaxa", "q_e_mergulho", "q_e_senta", "q_e_estrela", "q_e_mortal", "q_e_soneca", "q_e_trono", "q_e_piao", "fonte", "retoma", "plana", "pousa_ar", "lua_sai", "lua_ar", "lua_chega", "lua_vira", "lua_mola"]
# golpes: o pé de apoio fica cravado e o quadril passa por cima dele
const PIN := ["jab", "cross", "hook", "kick", "knee", "upper", "palm", "spin", "hammer", "body", "slam", "settle_l", "settle_r", "rest_l", "rest_r"]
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
	# guarda de boxe: aberta, punhos à frente na altura do ombro, cotovelos soltos e peito à mostra
	var g := fight(sk, GUARD, GUARD["hip"], GUARD["spine"], Vector3(4, 0, 0), Vector3(0.20, 1.40, 0.42), Vector3(0.75, -1, -0.1), Vector3(-0.17, 1.41, 0.27), Vector3(-0.85, -1, -0.2), [Vector3(0.24, -0.86, 0.45), Vector3(0.04, -0.98, -0.18)], [Vector3(-0.28, -0.92, -0.20), Vector3(-0.10, -0.82, -0.56)])
	var breathe := p(g, {"spine": Vector3(13, 4, 0)})
	_add(sk, "idle", [[0.0, g], [1.1, breathe], [2.2, g]], true)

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
	_espada(sk)
	_lamina(sk)
	_ferino(sk)
	_rochoso(sk)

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
	# outros jeitos de voar: punho na frente, braços cruzados e deitado de costas
	var one := {"fist": 1.0, "ar": [Vector3(-0.10, 0.99, 0.10), Vector3(0.02, 1.0, 0.02)], "al": [Vector3(0.30, -0.93, -0.20), Vector3(0.10, -0.95, 0.30)], "lr": [Vector3(-0.08, -0.80, 0.55), Vector3(-0.03, -0.78, -0.62)]}
	var two := {"fist": 0.55, "al": reach(1.0, Vector3(-0.085, 1.265, 0.185), Vector3(0.9, -0.7, -0.1)), "ar": reach(-1.0, Vector3(0.095, 1.305, 0.225), Vector3(-0.9, -0.7, -0.1))}
	var three := {"fist": 0.3, "al": [Vector3(0.80, 0.55, 0.10), Vector3(-0.60, 0.72, -0.25)], "ar": [Vector3(-0.80, 0.55, 0.10), Vector3(0.60, 0.72, -0.25)], "spine": Vector3(8, 0, 0), "head": Vector3(26, 0, 0),
		"ll": [Vector3(0.05, -1.0, 0.06), Vector3(-0.10, -0.99, 0.0)], "lr": [Vector3(-0.02, -0.92, 0.32), Vector3(0.16, -0.94, 0.10)]}
	for i in 3:
		var v: Dictionary = [one, two, three][i]
		var slow_a := p(fly, v)
		var fast_a := p(fast, v)
		if i == 2:
			slow_a["hip"] = Vector3(-64, 180, 0)
			fast_a["hip"] = Vector3(-80, 180, 0)
		var h: Vector3 = fast_a["hip"]
		_add(sk, "fly_%d" % (i + 1), [[0.0, slow_a], [0.8, p(slow_a, {"y": 0.05, "hip": (slow_a["hip"] as Vector3) + Vector3(-2, 0, 1.5)}), "io"], [1.6, slow_a, "io"]], true)
		_add(sk, "fly_fast_%d" % (i + 1), [[0.0, fast_a], [0.08, p(fast_a, {"y": 0.012, "hip": h + Vector3(1, 0, 1.2)})], [0.16, fast_a], [0.22, p(fast_a, {"hip": h + Vector3(0, 0, -1.2)})], [0.3, fast_a]], true)
	# freada no ar: joga as pernas para a frente e abre os braços
	# queda livre: barriga para baixo, braços e pernas abertos segurando o vento
	var sky := {"fist": 0.1, "y": 0.0, "hip": Vector3(66, 0, 0), "spine": Vector3(-20, 0, 0), "head": Vector3(-34, 0, 0),
		"al": [Vector3(0.88, 0.32, -0.30), Vector3(0.40, 0.80, -0.40)], "ar": [Vector3(-0.88, 0.32, -0.30), Vector3(-0.40, 0.80, -0.40)],
		"ll": [Vector3(0.42, -0.88, -0.12), Vector3(0.24, -0.72, -0.64)], "lr": [Vector3(-0.42, -0.88, -0.12), Vector3(-0.24, -0.72, -0.64)]}
	_quedas(sk)
	_acoes(sk)
	_retomada(sk)
	# perto do chão ele se vira, joga os pés para baixo e se prepara para o impacto
	var drop := {"fist": 0.5, "y": 0.0, "hip": Vector3(4, -8, 0), "spine": Vector3(14, 0, 0), "head": Vector3(12, 6, 0),
		"al": [Vector3(0.80, 0.25, 0.1), Vector3(0.45, 0.75, 0.4)], "ar": [Vector3(-0.85, 0.1, -0.1), Vector3(-0.5, 0.7, 0.3)],
		"ll": [Vector3(0.18, -0.62, 0.76), Vector3(0.04, -0.98, -0.2)], "lr": [Vector3(-0.2, -0.85, 0.42), Vector3(-0.06, -0.86, -0.5)]}
	_add(sk, "drop", [[0.0, drop], [0.15, p(drop, {"spine": Vector3(16, 2, 1)})], [0.3, drop]], true)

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

	# ---- boxe nas mãos e taekwondo nos pés. O corpo todo bate: o pé empurra, o quadril gira, o ombro
	# passa e só então chega o punho. Alvos em metros, no espaço do lutador (frente = +z).
	# mm = [meio do preparo, armado, contato, fim do contato, fim]
	var chin_l := Vector3(0.19, 1.43, 0.34)
	var chin_r := Vector3(-0.15, 1.45, 0.24)
	var front := [Vector3(0.24, -0.80, 0.52), Vector3(0.04, -0.98, -0.12)]      # perna da frente
	var rear := [Vector3(-0.26, -0.90, -0.28), Vector3(-0.10, -0.78, -0.62)]    # perna de trás, calcanhar no ar
	var fig := func(hip: Vector3, spine: Vector3, look: Vector3, lh: Vector3, le: Vector3, rh: Vector3, re: Vector3, ll: Array, lr: Array) -> Dictionary:
		return fight(sk, g, hip, spine, look, lh, le, rh, re, ll, lr)
	var dn_l := Vector3(0.65, -1.0, -0.1)
	var dn_r := Vector3(-0.75, -1.0, -0.1)
	var jab_a: Dictionary = fig.call(Vector3(5, -14, 0), Vector3(9, -2, 0), Vector3(4, -4, 0), Vector3(0.15, 1.44, 0.18), dn_l, chin_r, dn_r, front, rear)
	var jab_h: Dictionary = fig.call(Vector3(9, -34, 0), Vector3(8, -24, -3), Vector3(6, -4, 0), Vector3(0.01, 1.50, 0.86), Vector3(0.6, -0.8, 0), chin_r, dn_r,
		[Vector3(0.20, -0.70, 0.68), Vector3(0.02, -0.99, -0.12)], [Vector3(-0.22, -0.86, -0.46), Vector3(-0.10, -0.74, -0.66)])
	jab_h["pl"] = 75.0
	_strike(sk, "jab", [0.10, 0.20, 0.29, 0.37, 0.66], g, {}, jab_a, jab_h, p(jab_a, {}))
	var cross_a: Dictionary = fig.call(Vector3(7, -46, 0), Vector3(10, -12, 0), Vector3(5, -4, 0), chin_l, dn_l, Vector3(-0.17, 1.44, 0.06), Vector3(-0.7, -0.9, -0.3), front, rear)
	var cross_h: Dictionary = fig.call(Vector3(12, 30, 0), Vector3(10, 26, 4), Vector3(6, -2, 0), Vector3(0.12, 1.50, 0.18), dn_l, Vector3(0.0, 1.49, 0.88), Vector3(-0.6, -0.8, 0),
		[Vector3(0.22, -0.68, 0.70), Vector3(0.03, -0.98, -0.18)], [Vector3(-0.10, -0.86, -0.42), Vector3(-0.06, -0.70, -0.72)])
	cross_h["pr"] = 75.0
	_strike(sk, "cross", [0.15, 0.28, 0.39, 0.50, 0.88], g, {}, cross_a, cross_h, p(g, {}))
	# gancho: carrega na perna da frente, cotovelo sobe na altura do ombro e o tronco leva o braço junto
	var hook_a: Dictionary = fig.call(Vector3(9, 6, 0), Vector3(12, 16, -5), Vector3(6, 2, 0), Vector3(0.30, 1.40, 0.14), Vector3(1.0, -0.4, -0.2), chin_r, dn_r,
		[Vector3(0.22, -0.72, 0.62), Vector3(0.05, -0.96, -0.24)], rear)
	var hook_h: Dictionary = fig.call(Vector3(6, -54, 0), Vector3(7, -36, 0), Vector3(4, -4, 0), Vector3(-0.10, 1.51, 0.46), Vector3(0.8, 0.45, 0.5), chin_r, dn_r,
		[Vector3(0.14, -0.86, 0.46), Vector3(0.10, -0.94, -0.28)], rear)
	hook_h["pl"] = 25.0
	_strike(sk, "hook", [0.15, 0.29, 0.40, 0.51, 0.90], g, {}, hook_a, hook_h, p(g, {}))
	# gancho no fígado: desce com as pernas, não com as costas
	var low_f := [Vector3(0.30, -0.50, 0.80), Vector3(0.06, -0.92, -0.38)]
	var low_r := [Vector3(-0.34, -0.72, 0.10), Vector3(-0.12, -0.62, -0.78)]
	var body_a: Dictionary = fig.call(Vector3(14, 12, 0), Vector3(16, 18, -10), Vector3(0, 2, 0), Vector3(0.34, 1.10, 0.12), Vector3(0.8, -0.5, -0.4), chin_r + Vector3(0, -0.03, 0.05), dn_r, low_f, low_r)
	var body_h: Dictionary = fig.call(Vector3(13, -46, 0), Vector3(12, -34, -4), Vector3(0, -4, 0), Vector3(-0.02, 1.16, 0.56), Vector3(0.9, -0.3, 0.1), chin_r + Vector3(0, -0.03, 0.05), dn_r, low_f, low_r)
	_strike(sk, "body", [0.17, 0.32, 0.43, 0.55, 0.96], g, {}, body_a, body_h, p(g, {}))
	# uppercut: agacha com o punho baixo e estica as pernas; a força sai do chão
	var up_a: Dictionary = fig.call(Vector3(16, -44, 0), Vector3(16, -14, 6), Vector3(-4, -4, 0), chin_l, dn_l, Vector3(-0.22, 1.04, 0.10), Vector3(-0.5, -0.7, -0.6), low_f, low_r)
	var up_h: Dictionary = fig.call(Vector3(-4, 28, 0), Vector3(-8, 24, 0), Vector3(-8, 0, 0), Vector3(0.14, 1.46, 0.18), dn_l, Vector3(-0.02, 1.68, 0.40), Vector3(-0.2, -1.0, 0.25),
		[Vector3(0.14, -0.96, 0.24), Vector3(0.03, -0.99, -0.05)], [Vector3(-0.12, -0.96, -0.24), Vector3(-0.06, -0.88, -0.48)])
	up_a["pr"] = -40.0
	up_h["pr"] = -75.0
	_strike(sk, "upper", [0.19, 0.36, 0.48, 0.62, 1.06], g, {}, up_a, up_h, p(g, {}))

	# mãos do taekwondo: guarda mais baixa e aberta, uma na frente do peito e outra equilibrando
	var tk_l := Vector3(0.22, 1.30, 0.34)
	var tk_r := Vector3(-0.24, 1.18, 0.16)
	var sup := [Vector3(0.08, -0.98, 0.16), Vector3(0.02, -0.99, -0.12)]        # perna de apoio, joelho macio
	var leg_of := func(d: Dictionary, bend_to: Vector3, ankle: float) -> void:
		d["vr"] = _e(d["hip"]).inverse() * bend_to * 0.45
		d["fr"] = ankle
	var piv := func(deg: float) -> Array: return sup.map(func(q): return Basis(Vector3.UP, deg_to_rad(deg)) * (q as Vector3))
	var push_leg := [Vector3(-0.16, -0.96, -0.24), Vector3(-0.08, -0.80, -0.60)]
	# ap chagi: joelho sobe reto, a perna estica e o quadril empurra a sola do pé
	var ap_p: Dictionary = fig.call(Vector3(6, -24, 0), Vector3(8, 0, 0), Vector3(4, -4, 0), chin_l, dn_l, chin_r, dn_r, sup, push_leg)
	var ap_a: Dictionary = fig.call(Vector3(-4, 4, 0), Vector3(4, -4, 0), Vector3(4, -2, 0), tk_l, dn_l, tk_r, dn_r, piv.call(14.0), [Vector3(-0.08, 0.30, 0.95), Vector3(-0.02, -0.98, -0.20)])
	var ap_h: Dictionary = fig.call(Vector3(-14, 16, 0), Vector3(-6, -4, 0), Vector3(6, -4, 0), tk_l + Vector3(0.04, -0.06, -0.06), dn_l, Vector3(-0.32, 1.08, -0.06), dn_r, piv.call(26.0), [Vector3(-0.02, 0.18, 0.98), Vector3(0.0, 0.20, 0.98)])
	leg_of.call(ap_a, Vector3(0, -1, -0.2), 8.0)
	leg_of.call(ap_h, Vector3(0, -1, 0), 28.0)
	_strike(sk, "knee", [0.18, 0.34, 0.46, 0.58, 1.05], g, ap_p, ap_a, ap_h, p(ap_a, {}))
	# dollyo chagi: joelho aponta para o alvo com o calcanhar no quadril, o apoio gira, o quadril vira e o peito do pé estala
	var do_a: Dictionary = fig.call(Vector3(-4, 34, -12), Vector3(2, -8, -4), Vector3(4, 0, -4), tk_l, dn_l, tk_r, dn_r, piv.call(52.0), [Vector3(-0.42, 0.26, 0.87), Vector3(-0.42, -0.42, -0.80)])
	var do_h: Dictionary = fig.call(Vector3(-2, 82, -30), Vector3(0, -26, -8), Vector3(2, 0, -10), Vector3(0.26, 1.32, 0.14), dn_l, Vector3(-0.10, 1.00, -0.34), Vector3(-0.4, -0.6, -0.6), piv.call(112.0), [Vector3(-0.08, 0.34, 0.94), Vector3(0.10, 0.40, 0.91)])
	leg_of.call(do_a, Vector3(-0.8, -0.5, -0.5), 35.0)
	leg_of.call(do_h, Vector3(-0.85, -0.5, 0), 58.0)
	_strike(sk, "kick", [0.20, 0.38, 0.52, 0.63, 1.18], g, ap_p, do_a, do_h, p(do_a, {}))
	# yop chagi: recolhe o joelho no peito, o corpo fica de lado e o calcanhar empurra em linha reta
	var yo_a: Dictionary = fig.call(Vector3(0, 74, -14), Vector3(4, -20, 0), Vector3(4, 0, -4), tk_l, dn_l, Vector3(-0.06, 1.22, 0.30), dn_r, piv.call(96.0), [Vector3(0.40, 0.30, 0.72), Vector3(-0.50, -0.40, 0.40)])
	var yo_h: Dictionary = fig.call(Vector3(0, 100, -42), Vector3(0, -22, 4), Vector3(0, 0, -14), Vector3(0.24, 1.30, 0.02), dn_l, Vector3(-0.04, 1.04, 0.14), dn_r, piv.call(132.0), [Vector3(0.02, 0.14, 0.99), Vector3(0.0, 0.14, 0.99)])
	leg_of.call(yo_a, Vector3(-1, -0.4, 0), 0.0)
	leg_of.call(yo_h, Vector3(-1, -0.25, 0), -6.0)
	_strike(sk, "palm", [0.23, 0.44, 0.57, 0.72, 1.32], g, ap_p, yo_a, yo_h, p(yo_a, {}))
	# naeryo chagi: a perna sobe esticada acima da cabeça e o calcanhar desce como machado
	var na_a: Dictionary = fig.call(Vector3(-10, 14, 0), Vector3(-2, -4, 0), Vector3(4, -4, 0), tk_l + Vector3(0.10, 0, -0.10), dn_l, Vector3(-0.36, 1.14, 0.0), dn_r, [Vector3(0.05, -1.0, 0.02), Vector3(0.0, -1.0, -0.04)], [Vector3(-0.06, 0.84, 0.54), Vector3(-0.03, 0.90, 0.43)])
	var na_h: Dictionary = fig.call(Vector3(6, 14, 0), Vector3(14, -6, 0), Vector3(12, -4, 0), tk_l + Vector3(0.06, -0.06, -0.10), dn_l, Vector3(-0.34, 1.04, -0.12), dn_r, piv.call(26.0), [Vector3(-0.05, 0.40, 0.92), Vector3(-0.02, 0.10, 0.99)])
	leg_of.call(na_a, Vector3(0, -1, 0), 10.0)
	leg_of.call(na_h, Vector3(0, -1, 0), 18.0)
	_strike(sk, "hammer", [0.24, 0.50, 0.64, 0.80, 1.38], g, ap_p, na_a, na_h, p(ap_p, {}))
	# dwi huryeo chagi: gira pelas costas, a cabeça chega antes, o calcanhar varre
	var tw := func(yaw: float, thigh: Vector3, calf: Vector3, roll: float) -> Dictionary:
		var q := p(g, {"hip": Vector3(-4, yaw, roll), "spine": Vector3(2, -14, -4)})
		q["ll"] = [Vector3(0.05, -0.99, 0.1), Vector3(0.0, -1.0, -0.08)]
		q["lr"] = [thigh, calf]
		q["head"] = Vector3(0, -34, 6)
		q["vr"] = Vector3(0, -0.05, -0.45)
		q["fr"] = 20.0
		q["al"] = [Vector3(0.45, -0.75, 0.40), Vector3(-0.35, 0.35, 0.86)]
		q["ar"] = [Vector3(-0.45, -0.80, 0.25), Vector3(0.20, 0.10, 0.95)]
		return q
	var fold_t := Vector3(-0.34, -0.10, 0.90)
	var fold_c := Vector3(-0.15, -0.92, -0.35)
	var hook_t := Vector3(-0.96, 0.18, 0.18)
	_add(sk, "spin", [[0.0, g], [0.18, p(g, {"hip": Vector3(8, -58, 0), "spine": Vector3(12, -16, 0), "head": Vector3(0, 40, 0)}), "io"], [0.36, tw.call(-170.0, Vector3(-0.30, -0.70, 0.60), fold_c, -6.0), "io"], [0.48, tw.call(-232.0, fold_t, fold_c, -14.0)],
		[0.60, tw.call(-276.0, hook_t, Vector3(-0.97, 0.20, 0.10), -26.0), "out"], [0.70, tw.call(-304.0, hook_t, Vector3(-0.86, 0.12, -0.48), -24.0)], [0.92, tw.call(-346.0, fold_t, fold_c, -8.0), "io"], [1.30, p(g, {"hip": Vector3(6, -382, 0)}), "io"]])
	times["spin"] = [0.40, 0.60, 0.72, 1.28]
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
	# machado de cima: a cabeça afunda e os joelhos cedem; pelas costas: o peito é jogado para a frente
	hurt.call("hurt_down", {"y": -0.34, "hip": Vector3(24, -14, 0), "spine": Vector3(34, 4, 0), "head": Vector3(34, 6, 0), "fist": 0.4, "al": [Vector3(0.6, -0.8, 0.1), Vector3(0.35, -0.75, 0.55)], "ar": [Vector3(-0.6, -0.8, 0.0), Vector3(-0.35, -0.8, 0.45)],
		"ll": [Vector3(0.32, -0.55, 0.78), Vector3(0.05, -0.88, -0.48)], "lr": [Vector3(-0.32, -0.70, 0.30), Vector3(-0.12, -0.62, -0.78)]}, {"y": -0.2, "hip": Vector3(16, -14, 0), "spine": Vector3(22, 0, 0), "head": Vector3(14, 10, 0)})
	hurt.call("hurt_back", {"hip": Vector3(-10, -8, 0), "spine": Vector3(-26, 0, 0), "head": Vector3(-20, 0, 0), "fist": 0.3, "al": [Vector3(0.75, -0.35, -0.55), Vector3(0.5, 0.2, -0.3)], "ar": [Vector3(-0.75, -0.35, -0.55), Vector3(-0.5, 0.2, -0.3)],
		"ll": [Vector3(0.18, -0.80, 0.58), Vector3(0.04, -0.95, -0.25)], "lr": [Vector3(-0.2, -0.85, -0.48), Vector3(-0.08, -0.75, -0.65)]}, {"hip": Vector3(16, -10, 0), "spine": Vector3(20, 0, 0), "head": Vector3(8, 0, 0)})
	# rajada de socos: tronco vai de um lado para o outro, um braço entra enquanto o outro arma
	var fl_l := p(g, {"y": -0.16, "hip": Vector3(16, -4, 0), "spine": Vector3(16, -24, 0), "head": Vector3(-12, 26, 0), "al": [Vector3(0.05, 0.02, 1.0), Vector3(-0.05, 0.04, 1.0)], "ar": [Vector3(-0.62, -0.62, -0.5), Vector3(0.0, 0.15, 1.0)], "ll": [Vector3(0.28, -0.76, 0.6), Vector3(0.03, -0.98, -0.16)], "lr": [Vector3(-0.28, -0.8, -0.52), Vector3(-0.12, -0.78, -0.62)]})
	var fl_r := p(fl_l, {"hip": Vector3(16, -30, 0), "spine": Vector3(16, 24, 0), "head": Vector3(-12, 2, 0), "ar": [Vector3(-0.05, 0.02, 1.0), Vector3(0.05, 0.04, 1.0)], "al": [Vector3(0.62, -0.62, -0.5), Vector3(0.0, 0.15, 1.0)]})
	_add(sk, "flurry", [[0.0, jab_h], [0.05, jab_h], [0.22, cross_h, "out"], [0.27, cross_h], [0.44, jab_h, "out"]], true)
	var fl_a := p(g, {"y": -0.2, "hip": Vector3(4, 20, 0), "spine": Vector3(-6, 26, 0), "head": Vector3(-2, -30, 0), "fist": 1.0, "al": [Vector3(0.6, -0.65, -0.45), Vector3(-0.1, 0.3, 0.95)], "ar": [Vector3(-0.65, -0.6, -0.5), Vector3(0.1, 0.3, 0.95)]})
	# dobrado em cima do punho: o ar saiu todo, braço e perna pendurados
	var db := {"air": true, "fist": 0.15, "y": 0.0, "hip": Vector3(48, 0, 0), "spine": Vector3(56, 4, 0), "head": Vector3(26, 6, 8),
		"al": [Vector3(0.24, -0.86, 0.46), Vector3(0.10, -0.97, 0.18)], "ar": [Vector3(-0.20, -0.90, 0.38), Vector3(-0.12, -0.98, 0.10)],
		"ll": [Vector3(0.12, -0.96, 0.24), Vector3(0.05, -0.92, -0.38)], "lr": [Vector3(-0.10, -0.98, 0.12), Vector3(-0.04, -0.88, -0.46)], "fl": 30.0, "fr": 34.0}
	_add(sk, "dobrado", [[0.0, p(db, {"hip": Vector3(30, 0, 0), "spine": Vector3(44, 0, 0), "head": Vector3(-20, 0, 0)})], [0.10, db, "out"], [0.7, p(db, {"head": Vector3(32, -6, -8), "spine": Vector3(60, -4, 0)}), "io"], [1.5, db, "io"]])
	# um braço só, esticado para o céu, com alguém pendurado nele
	var eg := p(g, {"y": -0.05, "fist": 1.0, "hip": Vector3(-4, 18, 0), "spine": Vector3(-10, 14, 0), "head": Vector3(-26, -22, 0),
		"ar": [Vector3(-0.10, 0.94, 0.34), Vector3(0.04, 0.98, 0.16)], "al": [Vector3(0.42, -0.86, -0.28), Vector3(0.20, -0.86, 0.46)],
		"ll": [Vector3(0.24, -0.95, 0.20), Vector3(0.12, -0.98, -0.12)], "lr": [Vector3(-0.22, -0.95, -0.22), Vector3(-0.10, -0.94, -0.32)]})
	_add(sk, "suspende", [[0.0, p(eg, {"y": -0.24, "ar": [Vector3(-0.22, -0.30, 0.92), Vector3(0.05, 0.10, 0.99)], "hip": Vector3(16, 10, 0), "head": Vector3(-6, -14, 0)})], [0.30, eg, "out"], [1.3, p(eg, {"y": -0.07}), "io"]])
	_add(sk, "flurry_in", [[0.0, g], [0.26, fl_a, "io"], [0.36, jab_h, "out"]])
	# ki pequeno, uma mão de cada vez
	var bl_l := p(g, {"hip": Vector3(6, -8, 0), "spine": Vector3(4, -26, 0), "head": Vector3(-4, 28, 0), "fist": 0.1, "al": [Vector3(0.08, 0.02, 1.0), Vector3(0.0, 0.05, 1.0)], "ar": [Vector3(-0.55, -0.7, -0.4), Vector3(0.05, 0.2, 0.98)]})
	var bl_r := p(g, {"hip": Vector3(6, -36, 0), "spine": Vector3(4, 26, 0), "head": Vector3(-4, 6, 0), "fist": 0.1, "ar": [Vector3(-0.08, 0.02, 1.0), Vector3(0.0, 0.05, 1.0)], "al": [Vector3(0.55, -0.7, -0.4), Vector3(-0.05, 0.2, 0.98)]})
	_add(sk, "blast_l", [[0.0, bl_r], [0.12, bl_l, "out"], [0.26, bl_l], [0.46, g, "io"]])
	_add(sk, "blast_r", [[0.0, bl_l], [0.12, bl_r, "out"], [0.26, bl_r], [0.46, g, "io"]])
	# CORRIDA, no tempo de gente. O que faz correr parecer correr: o pé fica POUCO no chão (andando 62% do ciclo, correndo 31%,
	# disparando 22%); entre um pé e outro os dois estão no ar; o calcanhar sobe até o bumbum e o joelho puxa para a frente.
	# [instante, coxa, joelho, pé] em graus: contato, amortece, passa, EMPURRA, solta, calcanhar sobe, joelho na frente, estende.
	var PERNA := {
		"trote": [[0.0, 22, 14, -5], [0.12, 14, 30, 4], [0.24, -1, 27, 10], [0.36, -16, 13, 28], [0.43, -15, 46, 38], [0.51, -6, 74, 30], [0.61, 9, 86, 20], [0.75, 34, 74, 4], [0.88, 33, 32, -6]],
		"run": [[0.0, 27, 16, -4], [0.09, 18, 33, 4], [0.19, 1, 29, 12], [0.30, -21, 11, 34], [0.36, -21, 52, 42], [0.44, -11, 92, 34], [0.54, 8, 112, 22], [0.68, 50, 98, 4], [0.80, 54, 64, -2], [0.92, 39, 24, -7]],
		"rush": [[0.0, 30, 20, 2], [0.07, 19, 33, 7], [0.14, 1, 27, 16], [0.23, -27, 9, 40], [0.29, -28, 58, 46], [0.37, -15, 106, 40], [0.46, 6, 131, 28], [0.60, 60, 119, 8], [0.70, 79, 96, 2], [0.82, 65, 50, -4], [0.93, 42, 22, -2]]}
	# pé no chão até, duração do ciclo, tronco, salto, giro do peito, ombro para trás e para a frente, mão fechada
	var JEITO := {"trote": [0.36, 0.70, 5.0, 0.065, 21.0, -46.0, 24.0, 0.55], "run": [0.30, 0.62, 9.0, 0.105, 29.0, -64.0, 40.0, 0.75], "rush": [0.23, 0.47, 14.0, 0.125, 34.0, -80.0, 56.0, 0.90]}
	for kind in ["trote", "run", "rush"]:
		var J: Array = JEITO[kind]
		var rk: Array = []
		var pitch: float = J[2]
		var solta: float = J[0]
		var N := 24
		for n in N + 1:
			var ph := float(n) / N
			var L := _passada(PERNA[kind], ph)
			var R := _passada(PERNA[kind], ph + 0.5)
			var sw := cos((ph - 0.02) * TAU)              # 1 = perna esquerda na frente
			var peso := cos((ph * 2.0 - solta * 0.9) * TAU)      # 1 = joelho cedendo, o corpo no ponto mais baixo
			# do empurrão de um pé até o contato do outro o corpo voa num arco
			var f := (fposmod(ph, 0.5) - solta) / (0.5 - solta)
			var voa := 4.0 * f * (1.0 - f) if f > 0.0 else 0.0
			var po := {"fist": J[7], "y": 0.0, "lift": float(J[3]) * voa,
				# o quadril gira pouco com a perna que vai e quase não rebola: quem segura é a cintura
				"hip": Vector3(pitch + 4.5 * peso, -0.36 * float(J[4]) * sw, 3.2 * sin(ph * TAU)),
				# o peso cai em cima do pé que apoia, e o quadril dispara para a frente no empurrão: o corpo desenha um oito
				"ginga": Vector3(0.024 * cos((ph - solta * 0.5) * TAU), 0, 0.030 * cos((ph * 2.0 - solta * 2.0) * TAU)),
				# o peito responde ao contrário, um tempo depois, e amassa no impacto
				"spine": Vector3(0.35 * pitch + 6.0 * cos((ph * 2.0 - solta) * TAU), float(J[4]) * cos((ph - 0.05) * TAU), -6.0 * sin((ph - 0.04) * TAU)),
				# a cabeça fica: quem corre olha para onde vai
				"head": Vector3(-1.25 * pitch - 3.0 * cos((ph * 2.0 - solta - 0.12) * TAU), -0.58 * float(J[4]) * cos((ph - 0.06) * TAU), 2.6 * sin((ph - 0.06) * TAU))}
			for q in [["ll", "fl", L, 1.0], ["lr", "fr", R, -1.0]]:
				var a := deg_to_rad(q[2][0] + pitch)
				var b := deg_to_rad(q[2][0] + pitch - q[2][1])
				# joelho aponta para a frente, pé pisa debaixo do quadril: nada de joelho para dentro
				var abre := 0.045 + 0.05 * maxf(0.0, q[2][0] / 60.0)
				po[q[0]] = [Vector3(abre * q[3], -cos(a), sin(a)).normalized(), Vector3(-0.025 * q[3], -cos(b), sin(b)).normalized()]
				po[q[1]] = q[2][2]
			for q in [["al", 1.0, -1.0], ["ar", -1.0, 1.0]]:
				# braço contrário à perna, dobrado e colado ao corpo: o cotovelo soca para trás, o punho sobe até o queixo
				var s := cos((ph - 0.04) * TAU) * float(q[2])
				var s2 := cos((ph - 0.08) * TAU) * float(q[2])
				var up := deg_to_rad(lerpf(J[5], J[6], s * 0.5 + 0.5) - 0.35 * pitch)
				# o cotovelo não é de ferro: abre quando passa pelo quadril e fecha quando o punho sobe
				var dobra := deg_to_rad(lerpf(76.0, 94.0 + pitch * 1.4, s2 * 0.5 + 0.5) - 14.0 * (1.0 - s2 * s2))
				if q[0] == "ar":
					up *= 1.10      # ninguém é simétrico: o braço bom vai mais longe
				var fora := lerpf(0.26, 0.14, s * 0.5 + 0.5)
				po[q[0]] = [Vector3(fora * q[1], -cos(up), sin(up)).normalized(), Vector3(lerpf(0.10, -0.22, s2 * 0.5 + 0.5) * q[1], -cos(up + dobra), sin(up + dobra)).normalized()]
			rk.append([ph * float(J[1]), po])
		_add(sk, kind, rk, true)
	# A ÚLTIMA VELOCIDADE: ele corre rente ao chão, tronco deitado, cabeça firme, e REMA o ar com os braços.
	# Passada comprida, com só um voo curto entre um pé e outro (nada de quicar a cada passo).
	# [instante, coxa, joelho, pé]; o ciclo tem dois passos
	var SALTO := [[0.0, 30, 22, 2], [0.045, 10, 35, 10], [0.10, -30, 7, 26], [0.16, -42, 24, 25], [0.27, -40, 58, 22], [0.38, -20, 92, 18], [0.48, 16, 112, 14], [0.58, 68, 104, 8], [0.68, 84, 82, 4], [0.80, 76, 58, 0], [0.91, 50, 26, -3]]
	# amplitude da perna, duração do ciclo, tronco, voo entre os pés, giro do peito, (sem uso), (sem uso), mão aberta
	var FEITIO := {"fuga": [0.84, 0.90, 26.0, 0.10, 16.0, 0.0, 0.0, 0.08]}
	for kind in FEITIO:
		var J: Array = FEITIO[kind]
		var amp: float = J[0]
		var pitch: float = J[2]
		var rk: Array = []
		var N := 32
		for n in N + 1:
			var ph := float(n) / N
			var L := _passada(SALTO, ph)
			var R := _passada(SALTO, ph + 0.5)
			var fr1 := cos((ph - 0.84) * TAU)      # 1 = perna esquerda na frente
			var toca := cos((ph * 2.0 - 0.09) * TAU)       # 1 = pé no chão, corpo recolhido
			# o peito gira com a puxada do braço, pouco: a força vem do corpo, mas ele não torce
			var po := {"fist": J[7], "y": 0.0, "salto": float(J[3]), "hip": Vector3(pitch + 2.5 * toca, -0.30 * float(J[4]) * fr1, 2.0 * sin(ph * TAU)),
				"ginga": Vector3(0.016 * cos((ph - 0.05) * TAU), 0, 0.018 * cos((ph * 2.0 - 0.24) * TAU)),
				"spine": Vector3(0.12 * pitch + 4.0 * toca, float(J[4]) * fr1, -3.0 * sin((ph - 0.04) * TAU)),
				# cabeça firme, olhando para onde vai
				"head": Vector3(-1.10 * pitch - 2.0 * toca, -0.85 * float(J[4]) * fr1, 0)}
			for q in [["ll", "fl", L, 1.0], ["lr", "fr", R, -1.0]]:
				var a := deg_to_rad(q[2][0] * amp + pitch)
				var b := deg_to_rad(q[2][0] * amp + pitch - q[2][1] * lerpf(1.0, amp, 0.6))
				var abre := 0.045 + 0.05 * maxf(0.0, q[2][0] / 60.0)
				po[q[0]] = [Vector3(abre * q[3], -cos(a), sin(a)).normalized(), Vector3(-0.025 * q[3], -cos(b), sin(b)).normalized()]
				po[q[1]] = q[2][2]
			# cada braço junto com a perna contrária: o esquerdo vem à frente quando a perna direita está na frente
			for q in [["al", 1.0, 0.34], ["ar", -1.0, 0.84]]:
				var r := _rema(fposmod(ph - float(q[2]), 1.0))
				var up := deg_to_rad(r[0] * (1.05 if q[0] == "ar" else 1.0) - 0.3 * pitch)
				var dobra := deg_to_rad(r[1])
				po[q[0]] = [Vector3(r[2] * q[1], -cos(up), sin(up)).normalized(), Vector3(r[3] * q[1], -cos(up + dobra), sin(up + dobra)).normalized()]
			rk.append([ph * float(J[1]), po])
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
	# ---- treino: flexão e agachamento, no ritmo do anel
	var fx_up := {"air": true, "fist": 0.0, "y": -0.50, "hip": Vector3(72, 0, 0), "spine": Vector3(-4, 0, 0), "head": Vector3(-34, 0, 0),
		"al": [Vector3(0.16, -0.32, 0.94), Vector3(0.04, -0.24, 0.97)], "ar": [Vector3(-0.16, -0.32, 0.94), Vector3(-0.04, -0.24, 0.97)],
		"ll": [Vector3(0.08, -1.0, 0.0), Vector3(0.02, -1.0, -0.02)], "lr": [Vector3(-0.08, -1.0, 0.0), Vector3(-0.02, -1.0, -0.02)]}
	var fx_dn := p(fx_up, {"y": -0.70, "hip": Vector3(82, 0, 0), "spine": Vector3(-6, 0, 0), "head": Vector3(-30, 0, 0),
		"al": [Vector3(0.82, -0.52, 0.10), Vector3(-0.22, -0.06, 0.97)], "ar": [Vector3(-0.82, -0.52, 0.10), Vector3(0.22, -0.06, 0.97)]})
	_add(sk, "flexao", [[0.0, fx_dn], [0.10, fx_dn], [0.42, fx_up, "out"], [0.62, fx_up], [1.0, fx_dn, "io"]], true)
	var ag_up := {"fist": 0.3, "y": 0.0, "hip": Vector3(2, 0, 0), "spine": Vector3(-2, 0, 0), "head": Vector3(0, 0, 0),
		"al": [Vector3(0.22, -0.30, 0.92), Vector3(-0.30, 0.10, 0.94)], "ar": [Vector3(-0.22, -0.30, 0.92), Vector3(0.30, 0.10, 0.94)],
		"ll": [Vector3(0.24, -0.97, 0.06), Vector3(0.12, -0.99, -0.04)], "lr": [Vector3(-0.24, -0.97, 0.06), Vector3(-0.12, -0.99, -0.04)]}
	var ag_dn := p(ag_up, {"hip": Vector3(34, 0, 0), "spine": Vector3(-6, 0, 0), "head": Vector3(-24, 0, 0),
		"al": [Vector3(0.18, 0.30, 0.93), Vector3(-0.12, 0.18, 0.97)], "ar": [Vector3(-0.18, 0.30, 0.93), Vector3(0.12, 0.18, 0.97)],
		"ll": [Vector3(0.44, -0.20, 0.88), Vector3(0.10, -0.92, -0.38)], "lr": [Vector3(-0.44, -0.20, 0.88), Vector3(-0.10, -0.92, -0.38)]})
	_add(sk, "agacha", [[0.0, ag_dn], [0.10, ag_dn], [0.42, ag_up, "out"], [0.62, ag_up], [1.0, ag_dn, "io"]], true)
	# correndo e decolando: salto comprido, encolhe no ar e solta
	var lp := {"air": true, "fist": 0.7, "y": 0.10, "hip": Vector3(20, 0, 0), "spine": Vector3(-10, 0, 0), "head": Vector3(-10, 0, 0),
		"al": [Vector3(0.45, -0.25, 0.86), Vector3(0.10, 0.35, 0.93)], "ar": [Vector3(-0.45, -0.60, -0.66), Vector3(-0.20, -0.75, -0.62)],
		"ll": [Vector3(0.10, -0.85, -0.52), Vector3(0.04, -0.62, -0.78)], "lr": [Vector3(-0.12, -0.20, 0.97), Vector3(-0.04, -0.88, 0.40)]}
	var tk := {"air": true, "fist": 1.0, "y": 0.02, "hip": Vector3(40, 0, 0), "spine": Vector3(38, 0, 0), "head": Vector3(-44, 0, 0),
		"al": [Vector3(0.40, -0.72, 0.10), Vector3(-0.45, 0.30, 0.84)], "ar": [Vector3(-0.40, -0.72, 0.10), Vector3(0.45, 0.30, 0.84)],
		"ll": [Vector3(0.20, 0.10, 0.97), Vector3(0.02, -0.75, -0.66)], "lr": [Vector3(-0.20, 0.02, 0.99), Vector3(-0.02, -0.68, -0.73)]}
	var tk2 := p(tk, {"y": -0.03, "hip": Vector3(46, 0, 0), "spine": Vector3(46, 0, 0), "head": Vector3(-52, 0, 0)})
	_add(sk, "leap", [[0.0, lp], [0.26, p(lp, {"y": 0.16}), "out"], [0.44, tk, "io"], [0.70, tk2, "io"], [1.06, p(tk2, {"y": -0.06})], [1.18, zshoot, "out"], [1.36, fast, "io"]])
	load("res://scripts/lua.gd").poses(sk)      # corrida de sonho, salto de lua e a mola na árvore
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
		# PARAR (parada.gd manda nas pernas; aqui é o tronco e os braços). O pé cravado na frente é o `sd`
		var solto := p(stand, {"al": [Vector3(0.26, -0.96, -0.04), Vector3(0.09, -0.95, 0.24)], "ar": [Vector3(-0.26, -0.96, -0.04), Vector3(-0.09, -0.95, 0.24)]})
		# andando: um balanço pequeno do outro braço e pronto
		var pa0 := p(solto, {"spine": Vector3(2, 5 * g1, 0), "head": Vector3(0, -2 * g1, 0), "a" + o1: [Vector3(-0.24 * g1, -0.95, 0.20), Vector3(-0.06 * g1, -0.88, 0.46)], "a" + sd: [Vector3(0.26 * g1, -0.94, -0.18), Vector3(0.10 * g1, -0.97, 0.20)]})
		_add(sk, "para_a" + sd, [[0.0, pa0], [0.22, pa0, "io"], [0.62, p(solto, {"spine": Vector3(3, -2 * g1, 0)}), "io"], [1.05, solto, "io"]])
		# correndo: o tronco fica para trás, os braços abrem para segurar, depois passa um pouco para a frente e assenta
		var pc0 := p(stand, {"y": -0.05, "hip": Vector3(-7, -8 * g1, 0), "spine": Vector3(-9, 12 * g1, 0), "head": Vector3(8, -4 * g1, 0), "fist": 0.45,
			"a" + sd: [Vector3(0.52 * g1, -0.74, -0.42), Vector3(0.20 * g1, -0.52, 0.83)], "a" + o1: [Vector3(-0.46 * g1, -0.76, 0.46), Vector3(0.05 * g1, -0.16, 0.98)]})
		var pc1 := p(stand, {"y": -0.03, "hip": Vector3(3, 3 * g1, 0), "spine": Vector3(8, -5 * g1, 0), "head": Vector3(-5, 2 * g1, 0), "fist": 0.4,
			"a" + sd: [Vector3(0.36 * g1, -0.90, 0.22), Vector3(0.08 * g1, -0.72, 0.69)], "a" + o1: [Vector3(-0.38 * g1, -0.90, -0.20), Vector3(-0.12 * g1, -0.86, 0.50)]})
		var fim1 := p(solto, {"spine": Vector3(-4, 0, 0), "head": Vector3(-3, 0, 0), "al": [Vector3(0.31, -0.95, -0.02), Vector3(0.13, -0.96, 0.22)], "ar": [Vector3(-0.31, -0.95, -0.02), Vector3(-0.13, -0.96, 0.22)]})
		_add(sk, "para_c" + sd, [[0.0, pc0], [0.18, pc0, "io"], [0.44, pc1, "io"], [0.74, p(solto, {"spine": Vector3(4, 0, 0)}), "io"], [1.10, fim1, "io"], [1.65, p(solto, {"spine": Vector3(3, 0, 0)}), "io"], [2.05, solto, "io"]])
		# em disparada: baixo, de lado, braços abertos para o equilíbrio, enquanto a sola derrapa
		var pd0 := p(stand, {"y": -0.13, "hip": Vector3(-6, -20 * g1, 0), "spine": Vector3(-3, 16 * g1, 0), "head": Vector3(6, 2 * g1, 0), "fist": 0.35,
			"a" + sd: [Vector3(0.62 * g1, -0.66, -0.42), Vector3(0.38 * g1, -0.62, 0.68)], "a" + o1: [Vector3(-0.56 * g1, -0.76, 0.32), Vector3(0.12 * g1, -0.20, 0.97)]})
		# o corpo não congela na derrapada: ele senta, o peito vem para a frente e os braços caem com o peso
		var pd1 := p(pd0, {"y": -0.17, "hip": Vector3(2, -12 * g1, 0), "spine": Vector3(11, 8 * g1, 0), "head": Vector3(-6, 0, 0),
			"a" + sd: [Vector3(0.50 * g1, -0.84, -0.10), Vector3(0.24 * g1, -0.76, 0.60)], "a" + o1: [Vector3(-0.50 * g1, -0.84, 0.12), Vector3(-0.06 * g1, -0.62, 0.78)]})
		for tp in [["d", 0.42], ["e", 0.72]]:
			var td: float = tp[1]
			_add(sk, "para_" + tp[0] + sd, [[0.0, pd0], [0.16, pd0, "io"], [td, pd1, "io"], [td + 0.28, pc1, "io"], [td + 0.60, p(solto, {"spine": Vector3(6, 0, 0)}), "io"], [td + 1.0, fim1, "io"], [td + 1.6, p(solto, {"spine": Vector3(4, 0, 0)}), "io"], [td + 2.0, solto, "io"]])
		_add(sk, "rest_" + sd, [[0.0, p(plant, {"hip": Vector3(1, -4 * g1, 0), "spine": Vector3(2, 5 * g1, 0), "l" + sd: leg.call(0.09, -0.95, 0.27, -0.99, -0.02, g1), "l" + o1: leg.call(0.11, -0.97, -0.16, -0.93, -0.36, -g1)})], [0.34, joined, "io"], [0.75, stand, "io"]])
	# rola os ombros e estala o pescoço de um lado para o outro
	var calm_b := p(stand, {"spine": Vector3(-1.5, 1, -3), "head": Vector3(1, 2, 0), "al": [Vector3(0.27, -0.96, 0.0), Vector3(0.10, -0.96, 0.24)], "ar": [Vector3(-0.27, -0.96, -0.02), Vector3(-0.10, -0.96, 0.26)]})
	_add(sk, "calm", [[0.0, stand], [2.1, calm_b, "io"], [4.4, stand, "io"], [6.4, p(calm_b, {"head": Vector3(0, -4, 1)}), "io"], [8.8, stand, "io"]], true)
	# enfaixado na cama: um braço esticado para cima e uma perna pendurada
	var mum := p(stand, {"fist": 0.1, "hip": Vector3.ZERO, "spine": Vector3.ZERO, "head": Vector3(14, 0, 0), "al": [Vector3(0.35, -0.35, 0.87), Vector3(0.10, -0.2, 0.97)], "ar": [Vector3(-0.30, -0.95, 0.05), Vector3(-0.1, -0.99, 0.08)],
		"ll": [Vector3(0.06, -1.0, 0.0), Vector3(0.0, -1.0, -0.02)], "lr": [Vector3(-0.08, -0.74, 0.67), Vector3(-0.02, -0.76, 0.65)]})
	_add(sk, "mumia", [[0.0, mum], [1.4, p(mum, {"spine": Vector3(-1.2, 0, 0)}), "io"], [2.8, mum, "io"]], true)
	_add(sk, "stretch", [[0.0, stand],
		[0.7, p(stand, {"spine": Vector3(-12, 0, -2), "head": Vector3(-14, 0, 0), "al": [Vector3(0.5, -0.8, -0.35), Vector3(0.3, -0.7, 0.5)], "ar": [Vector3(-0.5, -0.8, -0.35), Vector3(-0.3, -0.7, 0.5)]})],
		[1.3, p(stand, {"spine": Vector3(4, 0, -4), "head": Vector3(6, 0, 26)}), "io"], [1.8, p(stand, {"spine": Vector3(4, 0, -4), "head": Vector3(6, 0, 29)})],
		[2.4, p(stand, {"spine": Vector3(4, 0, -2), "head": Vector3(6, 0, -26)}), "io"], [2.9, p(stand, {"spine": Vector3(4, 0, -2), "head": Vector3(6, 0, -29)})],
		[3.6, stand, "io"]])
	# protege os olhos do sol e procura algo ao longe
	# a mão encosta na testa e fica; quem vira é o tronco, com a cabeça junto
	var brow := reach(-1.0, Vector3(-0.140, 1.676, 0.118), Vector3(-0.75, -0.75, 0.10))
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
	_add(sk, "hip_l", [[0.0, hipp], [1.6, p(hipp, {"spine": Vector3(-6, -7, -9), "head": Vector3(-3, 5, 2)}), "io"], [3.4, p(hipp, {"head": Vector3(0, -12, 5)}), "io"], [4.8, hipp, "io"]], true)
	# parado no ar, um palmo do chão, de braços cruzados
	var flo := p(fold, {"air": true, "y": 0.26, "spine": Vector3(-5, 0, 0), "ll": [Vector3(0.08, -0.99, 0.08), Vector3(0.02, -0.97, -0.24)], "lr": [Vector3(-0.10, -0.90, 0.36), Vector3(-0.04, -0.86, -0.50)]})
	_add(sk, "flutua", [[0.0, flo], [1.5, p(flo, {"y": 0.33, "spine": Vector3(-8, 0, 0)}), "io"], [3.0, flo, "io"]], true)
	# soca a palma: abre, bate, aperta e encara
	var open_w := p(stand, {"spine": Vector3(-6, 8, 0), "head": Vector3(8, 0, 0), "fist": 0.9, "al": reach(1.0, Vector3(0.14, 1.26, 0.26), Vector3(1, -0.4, 0)), "ar": reach(-1.0, Vector3(-0.30, 1.30, 0.12), Vector3(-1, -0.1, -0.5))})
	var slap := p(stand, {"spine": Vector3(5, -6, 0), "head": Vector3(10, 4, 0), "fist": 1.0, "al": reach(1.0, Vector3(0.115, 1.24, 0.27), Vector3(1, -0.4, 0)), "ar": reach(-1.0, Vector3(-0.115, 1.25, 0.27), Vector3(-1, -0.3, 0))})
	_add(sk, "palmfist", [[0.0, stand], [0.4, open_w, "io"], [0.5, slap, "out"], [0.85, slap], [1.2, open_w, "io"], [1.3, slap, "out"], [1.75, p(slap, {"spine": Vector3(9, -4, 0), "head": Vector3(14, 3, 0)}), "io"], [2.5, p(slap, {"spine": Vector3(-2, 0, 0), "head": Vector3(2, 0, 0)}), "io"], [3.1, stand, "io"]])
	# aquecimento de luta
	_add(sk, "show", [[0.0, stand], [0.45, g, "io"], [0.62, jab_a, "io"], [0.70, jab_h, "out"], [0.80, jab_h], [0.98, cross_a, "io"], [1.07, cross_h, "out"], [1.22, cross_h], [1.6, g, "io"], [2.3, breathe, "io"], [3.0, stand, "io"]])
	# confere a roupa: olha para baixo, puxa a manga, vira para os dois lados
	var see := p(stand, {"spine": Vector3(8, 10, 0), "head": Vector3(20, 14, 0), "fist": 0.5, "al": reach(1.0, Vector3(0.17, 1.20, 0.24), Vector3(1, -0.4, -0.2)), "ar": reach(-1.0, Vector3(0.02, 1.21, 0.27), Vector3(-1, -0.5, 0))})
	_add(sk, "check", [[0.0, stand], [0.5, see, "io"], [0.95, p(see, {"head": Vector3(22, 18, 0), "ar": reach(-1.0, Vector3(0.07, 1.20, 0.27), Vector3(-1, -0.5, 0))})], [1.5, p(stand, {"hip": Vector3(0, 24, 3), "spine": Vector3(-3, 14, -4), "head": Vector3(6, -14, 0)}), "io"], [2.2, p(stand, {"hip": Vector3(0, -22, 2), "spine": Vector3(-4, -14, -2), "head": Vector3(4, 16, 0)}), "io"], [2.9, stand, "io"]])
	# sentado no chão, pernas cruzadas
	var sit := {"air": true, "y": -0.83, "fist": 0.25, "hip": Vector3(-10, 0, 0), "spine": Vector3(16, 0, 0), "head": Vector3(-6, 0, 0),
		"al": reach(1.0, Vector3(0.30, 1.02, 0.26), Vector3(1, -0.2, -0.4)), "ar": reach(-1.0, Vector3(-0.30, 1.02, 0.26), Vector3(-1, -0.2, -0.4)),
		"ll": [Vector3(0.78, 0.10, 0.62), Vector3(-0.92, -0.26, 0.28)], "lr": [Vector3(-0.78, 0.10, 0.62), Vector3(0.92, -0.30, 0.10)]}
	var sit2 := p(sit, {"spine": Vector3(12, 0, 0), "head": Vector3(-4, 14, 0)})
	_add(sk, "senta", [[0.0, sit], [1.6, sit2, "io"], [3.2, p(sit, {"spine": Vector3(17, 0, 0)}), "io"], [4.8, p(sit2, {"head": Vector3(-6, -12, 0)}), "io"], [6.4, sit, "io"]], true)
	# agarrado nas costas de alguém
	var ride := {"air": true, "y": 0.0, "fist": 0.8, "hip": Vector3(8, 0, 0), "spine": Vector3(10, 0, 0), "head": Vector3(-10, 22, 8),
		"al": reach(1.0, Vector3(0.05, 1.40, 0.36), Vector3(1, -0.5, 0)), "ar": reach(-1.0, Vector3(-0.05, 1.36, 0.36), Vector3(-1, -0.5, 0)),
		"ll": [Vector3(0.52, -0.42, 0.75), Vector3(-0.18, -0.55, 0.55)], "lr": [Vector3(-0.52, -0.42, 0.75), Vector3(0.18, -0.55, 0.55)]}
	_add(sk, "carona", [[0.0, ride], [0.5, p(ride, {"head": Vector3(-6, 20, 10)}), "io"], [1.0, ride, "io"]], true)
	# montado no dragão: joelhos abertos, uma mão no chifre e a outra solta no vento
	var mon := {"air": true, "y": -0.80, "fist": 0.8, "hip": Vector3(4, 0, 0), "spine": Vector3(8, 6, 0), "head": Vector3(-8, -4, 0),
		"al": reach(1.0, Vector3(0.24, 1.05, 0.52), Vector3(1, -0.4, -0.2)), "ar": [Vector3(-0.62, -0.62, -0.30), Vector3(-0.55, -0.50, 0.45)],
		"ll": [Vector3(0.62, -0.28, 0.72), Vector3(0.10, -0.86, -0.42)], "lr": [Vector3(-0.62, -0.28, 0.72), Vector3(-0.10, -0.86, -0.42)]}
	_add(sk, "monta", [[0.0, mon], [1.1, p(mon, {"y": -0.76, "spine": Vector3(4, 10, 3), "head": Vector3(-10, 10, 3), "ar": [Vector3(-0.80, -0.30, -0.26), Vector3(-0.80, -0.05, 0.40)]}), "io"], [2.4, p(mon, {"y": -0.83, "spine": Vector3(11, 0, -3), "head": Vector3(-12, -16, -2)}), "io"], [3.6, mon, "io"]], true)
	# nado: barriga na água, um braço entra enquanto o outro puxa, pernas em tesoura
	var nl := {"air": true, "y": 0.05, "fist": 0.12, "hip": Vector3(78, 0, 12), "spine": Vector3(-8, 0, 8), "head": Vector3(-46, 12, 0),
		"al": [Vector3(0.18, 0.96, 0.10), Vector3(0.05, 0.99, 0.12)], "ar": [Vector3(-0.30, -0.85, 0.42), Vector3(-0.05, -0.90, 0.40)],
		"ll": [Vector3(0.07, -0.98, 0.20), Vector3(0.05, -0.99, -0.05)], "lr": [Vector3(-0.07, -0.98, -0.16), Vector3(-0.05, -0.93, -0.36)]}
	var nm := p(nl, {"y": 0.09, "hip": Vector3(78, 0, 0), "spine": Vector3(-10, 0, 0), "al": [Vector3(0.40, 0.30, 0.86), Vector3(0.10, -0.45, 0.88)], "ar": [Vector3(-0.62, -0.30, -0.72), Vector3(-0.30, 0.55, -0.40)],
		"ll": [Vector3(0.07, -0.99, 0.02), Vector3(0.05, -0.96, -0.24)], "lr": [Vector3(-0.07, -0.99, 0.02), Vector3(-0.05, -0.97, -0.20)]})
	var nr := {"air": true, "y": 0.05, "fist": 0.12, "hip": Vector3(78, 0, -12), "spine": Vector3(-8, 0, -8), "head": Vector3(-46, -12, 0),
		"ar": [Vector3(-0.18, 0.96, 0.10), Vector3(-0.05, 0.99, 0.12)], "al": [Vector3(0.30, -0.85, 0.42), Vector3(0.05, -0.90, 0.40)],
		"lr": [Vector3(-0.07, -0.98, 0.20), Vector3(-0.05, -0.99, -0.05)], "ll": [Vector3(0.07, -0.98, -0.16), Vector3(0.05, -0.93, -0.36)]}
	var nn := p(nr, {"y": 0.09, "hip": Vector3(78, 0, 0), "spine": Vector3(-10, 0, 0), "ar": [Vector3(-0.40, 0.30, 0.86), Vector3(-0.10, -0.45, 0.88)], "al": [Vector3(0.62, -0.30, -0.72), Vector3(0.30, 0.55, -0.40)],
		"ll": [Vector3(0.07, -0.99, 0.02), Vector3(0.05, -0.97, -0.20)], "lr": [Vector3(-0.07, -0.99, 0.02), Vector3(-0.05, -0.96, -0.24)]})
	_add(sk, "nada", [[0.0, nl], [0.42, nm, "io"], [0.84, nr, "io"], [1.26, nn, "io"], [1.68, nl, "io"]], true)
	# parado na água: as mãos varrem na superfície e as pernas pedalam devagar
	var bo := {"air": true, "y": 0.0, "fist": 0.15, "hip": Vector3(6, 0, 0), "spine": Vector3(4, 0, 0), "head": Vector3(-6, 0, 0),
		"al": [Vector3(0.72, -0.55, 0.42), Vector3(0.62, 0.05, 0.78)], "ar": [Vector3(-0.72, -0.55, 0.42), Vector3(-0.62, 0.05, 0.78)],
		"ll": [Vector3(0.16, -0.84, 0.50), Vector3(0.08, -0.86, -0.46)], "lr": [Vector3(-0.14, -0.97, 0.05), Vector3(-0.08, -0.90, -0.38)]}
	var bo2 := p(bo, {"y": 0.05, "head": Vector3(-6, 14, 0), "al": [Vector3(0.80, -0.50, 0.16), Vector3(0.92, 0.05, 0.36)], "ar": [Vector3(-0.80, -0.50, 0.16), Vector3(-0.92, 0.05, 0.36)],
		"ll": [Vector3(0.14, -0.97, 0.05), Vector3(0.08, -0.90, -0.38)], "lr": [Vector3(-0.16, -0.84, 0.50), Vector3(-0.08, -0.86, -0.46)]})
	_add(sk, "boia", [[0.0, bo], [0.9, bo2, "io"], [1.8, p(bo, {"head": Vector3(-6, -12, 0)}), "io"], [2.7, p(bo2, {"head": Vector3(-6, 0, 0)}), "io"], [3.6, bo, "io"]], true)
	# agachado, coçando a orelha de um cachorro
	var pet := p(stand, {"fist": 0.2, "hip": Vector3(18, 0, 0), "spine": Vector3(26, 0, 0), "head": Vector3(-4, 0, 0),
		"al": [Vector3(0.35, -0.75, 0.55), Vector3(-0.35, -0.30, 0.85)], "ar": [Vector3(-0.12, -0.62, 0.78), Vector3(0.05, -0.60, 0.80)],
		"ll": [Vector3(0.22, -0.10, 0.97), Vector3(0.05, -0.90, -0.42)], "lr": [Vector3(-0.18, -0.92, 0.36), Vector3(-0.06, 0.10, -0.99)]})
	var pet2 := p(pet, {"spine": Vector3(29, 0, 0), "ar": [Vector3(-0.12, -0.55, 0.83), Vector3(0.12, -0.70, 0.70)]})
	var pk: Array = [[0.0, stand], [0.45, pet, "io"]]
	for i in 8:
		pk.append([0.75 + i * 0.22, pet2 if i % 2 == 0 else pet, "io"])
	pk.append([3.0, stand, "io"])
	_add(sk, "carinho", pk)
	# meditando: solto no ar, sobe e desce devagar
	var med := p(sit, {"y": -0.42, "fist": 0.15, "hip": Vector3(0, 0, 0), "spine": Vector3(0, 0, 0), "head": Vector3(8, 0, 0)})
	_cristalino(sk)
	_abissal(sk)
	_astral(sk, med)
	_automato(sk)
	_add(sk, "medita", [[0.0, med], [1.8, p(med, {"y": -0.34, "spine": Vector3(-3, 0, 0)}), "io"], [3.6, med, "io"]], true)
	# deitado olhando o céu, mãos atrás da cabeça e um joelho para cima
	var lie := {"air": true, "y": -0.86, "fist": 0.4, "hip": Vector3(-88, 0, 0), "spine": Vector3(4, 0, 0), "head": Vector3(18, 0, 0),
		"al": [Vector3(0.80, 0.55, 0.10), Vector3(-0.60, 0.72, -0.25)], "ar": [Vector3(-0.80, 0.55, 0.10), Vector3(0.60, 0.72, -0.25)],
		"ll": [Vector3(0.12, -0.60, 0.79), Vector3(0.05, -0.62, -0.78)], "lr": [Vector3(-0.08, -1.0, 0.04), Vector3(-0.04, -1.0, 0.02)]}
	var lie2 := p(lie, {"spine": Vector3(1, 0, 0), "lr": [Vector3(-0.10, -0.98, 0.10), Vector3(-0.04, -1.0, -0.03)]})
	var lie3 := p(lie, {"head": Vector3(22, -10, -6), "ar": [Vector3(-0.74, -0.62, 0.22), Vector3(0.62, -0.30, 0.72)], "ll": [Vector3(0.22, -0.60, 0.77), Vector3(0.10, -0.62, -0.78)]})
	_add(sk, "deita", [[0.0, lie], [2.0, lie2, "io"], [4.0, lie, "io"], [5.4, lie3, "io"], [7.3, p(lie3, {"spine": Vector3(1, 0, 0)}), "io"], [8.4, lie, "io"], [10.0, lie, "io"]], true)
	# ---- o final
	# sentado contra a parede, sem ninguém dentro: não respira, uma perna caiu para o lado
	var f_gone := {"air": true, "y": -0.84, "fist": 0.22, "hip": Vector3(-14, 0, 2), "spine": Vector3(13, 0, 5), "head": Vector3(17, 14, 12),
		"al": [Vector3(0.30, -0.93, 0.10), Vector3(0.20, -0.72, 0.62)], "ar": [Vector3(-0.36, -0.90, 0.02), Vector3(-0.30, -0.80, 0.46)],
		"ll": [Vector3(0.24, -0.24, 0.95), Vector3(0.16, -0.27, 0.95)], "lr": [Vector3(-0.42, 0.30, 0.85), Vector3(-0.20, -0.92, 0.10)]}
	_add(sk, "caido", [[0.0, f_gone], [2.0, f_gone]], true)
	# deitado, a cabeça no colo dela, um braço largado no chão
	var f_lap := {"air": true, "y": -0.85, "fist": 0.2, "hip": Vector3(-88, 0, 0), "spine": Vector3(9, 0, 2), "head": Vector3(12, 16, 6),
		"al": [Vector3(0.55, -0.80, -0.16), Vector3(0.50, -0.86, -0.05)], "ar": [Vector3(-0.22, -0.92, 0.30), Vector3(0.62, -0.62, 0.45)],
		"ll": [Vector3(0.14, -0.99, 0.08), Vector3(0.10, -0.99, -0.02)], "lr": [Vector3(-0.16, -0.90, 0.38), Vector3(-0.14, -0.92, -0.34)]}
	_add(sk, "no_colo", [[0.0, f_lap], [2.0, f_lap]], true)
	# ajoelhada sobre os calcanhares, curvada sobre ele; o corpo sacode com o choro
	var f_kn := {"air": true, "y": -0.70, "fist": 0.12, "hip": Vector3(0, 0, 0), "spine": Vector3(13, 0, 0), "head": Vector3(20, 0, 0),
		"al": [Vector3(0.22, -0.86, 0.45), Vector3(-0.10, -0.42, 0.90)], "ar": [Vector3(-0.22, -0.86, 0.45), Vector3(0.10, -0.42, 0.90)],
		"ll": [Vector3(0.16, -0.24, 0.96), Vector3(0.02, -0.10, -0.99)], "lr": [Vector3(-0.16, -0.24, 0.96), Vector3(-0.02, -0.10, -0.99)]}
	var f_kn2 := p(f_kn, {"spine": Vector3(18, 0, 2), "head": Vector3(26, 3, 0)})
	var f_kn3 := p(f_kn, {"spine": Vector3(10, 0, -1), "head": Vector3(17, -3, 0)})
	_add(sk, "colo", [[0.0, f_kn], [0.30, f_kn2, "out"], [0.62, f_kn, "io"], [0.86, f_kn2, "out"], [1.12, f_kn3, "io"], [1.9, f_kn, "io"], [2.15, f_kn2, "out"], [2.9, f_kn, "io"]], true)
	# o grito: a cabeça vai para trás, o peito abre
	var cry_n := p(f_kn, {"spine": Vector3(34, 0, 0), "head": Vector3(34, 0, 0)})
	var cry_y := p(f_kn, {"hip": Vector3(-4, 0, 0), "spine": Vector3(-9, 0, 0), "head": Vector3(-19, 0, 0)})
	var cry_z := p(cry_y, {"spine": Vector3(-7, 0, 3), "head": Vector3(-16, 4, 0)})
	_add(sk, "colo_grito", [[0.0, f_kn], [0.55, cry_n, "io"], [0.85, cry_y, "out"], [1.3, cry_z, "io"], [1.7, cry_y, "io"], [2.4, cry_z, "io"], [3.4, f_kn, "io"], [3.7, f_kn2, "out"], [4.3, f_kn, "io"]])
	# grudada nas costas dele, joelhos dobrados, puxando para trás
	var f_hug := p(stand, {"y": -0.10, "fist": 0.7, "hip": Vector3(14, 0, 0), "spine": Vector3(12, 0, 0), "head": Vector3(-8, 38, 8),
		"ll": [Vector3(0.12, -0.92, 0.38), Vector3(0.06, -0.86, -0.50)], "lr": [Vector3(-0.14, -0.97, -0.08), Vector3(-0.08, -0.86, -0.52)]})
	_add(sk, "gruda", [[0.0, f_hug], [0.5, p(f_hug, {"spine": Vector3(16, 0, 2)}), "io"], [1.0, p(f_hug, {"spine": Vector3(9, 0, -2)}), "io"], [1.5, f_hug, "io"]], true)
	# segurando a porta: pernas abertas, o corpo treme de força
	var f_hold := p(stand, {"y": -0.09, "fist": 0.55, "hip": Vector3(10, 0, 0), "spine": Vector3(8, 0, 0), "head": Vector3(4, 0, 0),
		"ll": [Vector3(0.34, -0.90, 0.28), Vector3(0.14, -0.94, -0.30)], "lr": [Vector3(-0.36, -0.92, -0.14), Vector3(-0.14, -0.90, -0.42)]})
	_add(sk, "segura", [[0.0, f_hold], [0.35, p(f_hold, {"spine": Vector3(11, 2, 0), "head": Vector3(9, 0, 0)}), "io"], [0.8, p(f_hold, {"spine": Vector3(6, -2, 0)}), "io"], [1.2, f_hold, "io"]], true)
	# no ar, puxada pelos pés: o corpo inteiro é uma bandeira e só as mãos seguram
	var f_flag := {"air": true, "y": 0.0, "fist": 0.5, "hip": Vector3(84, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-46, 0, 0),
		"al": [Vector3(0.16, 0.98, 0.10), Vector3(-0.10, 0.98, 0.14)], "ar": [Vector3(-0.16, 0.98, 0.10), Vector3(0.10, 0.98, 0.14)],
		"ll": [Vector3(0.10, -0.99, 0.06), Vector3(0.06, -0.98, -0.16)], "lr": [Vector3(-0.12, -0.98, -0.10), Vector3(-0.08, -0.96, -0.26)]}
	_add(sk, "bandeira", [[0.0, f_flag], [0.18, p(f_flag, {"hip": Vector3(80, 4, 4), "ll": [Vector3(0.12, -0.99, 0.14), Vector3(0.06, -0.92, -0.38)]}), "io"], [0.36, p(f_flag, {"hip": Vector3(88, -4, -3), "lr": [Vector3(-0.12, -0.98, 0.12), Vector3(-0.08, -0.90, -0.42)]}), "io"], [0.54, f_flag, "io"]], true)
	# levantando com ajuda: um pé firme, o peso vai para a frente, a coxa empurra, e só depois a coluna desenrola
	var er0 := p(stand, {"y": -0.34, "air": true, "fist": 0.4, "hip": Vector3(12, 0, 0), "spine": Vector3(26, 0, 0), "head": Vector3(16, 0, 0),
		"al": reach(1.0, Vector3(0.20, 0.98, 0.30), Vector3(1.0, -0.2, -0.3)), "ar": [Vector3(-0.30, -0.60, 0.70), Vector3(0.10, -0.20, 0.95)],
		"ll": [Vector3(0.18, -0.12, 0.97), Vector3(0.04, -0.96, -0.22)], "lr": [Vector3(-0.16, -0.95, 0.24), Vector3(-0.06, 0.02, -0.99)]})
	var er1 := p(er0, {"y": -0.31, "hip": Vector3(26, 0, 0), "spine": Vector3(34, 0, 0), "head": Vector3(8, 0, 0)})
	var er2 := p(er0, {"y": -0.18, "hip": Vector3(34, 0, 0), "spine": Vector3(30, 0, 0), "head": Vector3(-4, 0, 0),
		"ll": [Vector3(0.18, -0.58, 0.80), Vector3(0.04, -0.93, -0.36)], "lr": [Vector3(-0.16, -0.90, 0.40), Vector3(-0.06, -0.62, -0.78)]})
	var er3 := p(er0, {"y": -0.045, "hip": Vector3(16, 0, 0), "spine": Vector3(26, 0, 3), "head": Vector3(2, 0, 0), "al": [Vector3(0.24, -0.94, 0.22), Vector3(0.10, -0.90, 0.40)],
		"ll": [Vector3(0.14, -0.92, 0.38), Vector3(0.05, -0.97, -0.22)], "lr": [Vector3(-0.14, -0.98, 0.10), Vector3(-0.05, -0.94, -0.32)]})
	var er4 := p(stand, {"y": -0.005, "air": true, "spine": Vector3(13, 0, 3), "head": Vector3(12, 0, 0)})
	_add(sk, "ergue", [[0.0, er0], [0.42, er1, "io"], [0.95, er2, "io"], [1.45, er3, "io"], [2.05, er4, "io"], [2.8, p(er4, {"spine": Vector3(10, 0, 2)}), "io"]])
	# protegendo o rosto do vento que puxa
	var f_gale := p(stand, {"y": -0.06, "fist": 0.2, "hip": Vector3(-10, 14, 0), "spine": Vector3(-6, 8, 0), "head": Vector3(12, -6, 0), "al": reach(1.0, Vector3(0.10, 1.50, 0.34), Vector3(1, -0.4, 0)),
		"ll": [Vector3(0.20, -0.90, 0.42), Vector3(0.10, -0.95, -0.22)], "lr": [Vector3(-0.20, -0.95, -0.12), Vector3(-0.10, -0.88, -0.44)]})
	_add(sk, "vendaval", [[0.0, f_gale], [0.4, p(f_gale, {"spine": Vector3(-2, 10, 0)}), "io"], [0.9, p(f_gale, {"spine": Vector3(-9, 6, 2)}), "io"], [1.4, f_gale, "io"]], true)
	# reverência
	var bow := p(stand, {"hip": Vector3(24, 0, 0), "spine": Vector3(26, 0, 0), "head": Vector3(14, 0, 0), "fist": 0.1,
		"al": [Vector3(0.20, -0.97, 0.12), Vector3(0.05, -0.98, 0.18)], "ar": [Vector3(-0.20, -0.97, 0.12), Vector3(-0.05, -0.98, 0.18)], "ll": [Vector3(0.10, -0.90, 0.50), Vector3(0.04, -0.93, 0.36)], "lr": [Vector3(-0.10, -0.90, 0.50), Vector3(-0.04, -0.93, 0.36)]})
	_add(sk, "reverencia", [[0.0, stand], [0.55, bow, "io"], [1.25, p(bow, {"spine": Vector3(28, 0, 0)})], [1.9, stand, "io"]])
	# abre o menu: dois dedos sobem na frente do rosto e riscam o ar para baixo
	var mn0 := p(stand, {"spine": Vector3(1, 8, 0), "head": Vector3(-3, -6, 0), "fist": 0.3, "ar": reach(-1.0, Vector3(-0.19, 1.57, 0.36), Vector3(-0.8, -1, -0.1))})
	var mn1 := p(mn0, {"spine": Vector3(5, 12, 0), "head": Vector3(8, -8, 0), "ar": reach(-1.0, Vector3(-0.17, 1.17, 0.38), Vector3(-0.9, -0.7, -0.1))})
	var mnA := p(mn0, {"spine": Vector3(2, 9, 0), "ar": reach(-1.0, Vector3(-0.18, 1.50, 0.40), Vector3(-0.8, -1, -0.1))})
	_add(sk, "menu", [[0.0, stand], [0.22, mn0, "out"], [0.31, mnA, "io"], [0.54, mn1, "io"], [0.90, p(mn1, {"spine": Vector3(4, 11, 0)}), "io"], [1.45, stand, "io"]])
	# chama com a mão: "vem"
	var come := p(g, {"spine": Vector3(-2, 10, 0), "head": Vector3(-10, 12, 6), "fist": 0.15, "al": [Vector3(0.35, -0.10, 0.93), Vector3(0.05, 0.15, 0.99)], "ar": reach(-1.0, Vector3(-0.21, 1.045, -0.03), Vector3(-1.0, 0.0, -0.45))})
	var call_ := p(come, {"fist": 0.9, "al": [Vector3(0.35, -0.10, 0.93), Vector3(-0.05, 0.62, 0.78)]})
	# braço no alto
	var win0 := p(stand, {"y": 0.0, "spine": Vector3(18, 12, 0), "head": Vector3(14, 0, 0), "fist": 1.0, "ar": [Vector3(-0.35, -0.80, 0.30), Vector3(0.30, 0.30, 0.90)], "ll": [Vector3(0.30, -0.80, 0.50), Vector3(0.10, -0.88, -0.46)], "lr": [Vector3(-0.32, -0.80, 0.48), Vector3(-0.10, -0.88, -0.46)]})
	var win := p(stand, {"spine": Vector3(-12, -10, 4), "head": Vector3(-20, 4, 0), "fist": 1.0, "ar": [Vector3(-0.16, 0.98, 0.10), Vector3(0.02, 1.0, 0.04)], "al": reach(1.0, Vector3(0.215, 1.045, -0.03), Vector3(1.0, 0.0, -0.45)), "ll": [Vector3(0.24, -0.96, 0.10), Vector3(0.10, -0.99, -0.05)], "lr": [Vector3(-0.28, -0.95, 0.0), Vector3(-0.12, -0.98, -0.12)]})
	# rindo de segurar a barriga
	var lk: Array = [[0.0, stand]]
	var la := p(stand, {"spine": Vector3(-14, 0, 0), "head": Vector3(-24, 0, 0), "fist": 0.3, "al": reach(1.0, Vector3(0.02, 1.14, 0.17), Vector3(1, -0.3, 0)), "ar": reach(-1.0, Vector3(-0.03, 1.19, 0.18), Vector3(-1, -0.3, 0))})
	for i in 9:
		lk.append([0.35 + i * 0.13, p(la, {"spine": Vector3(-14 + (5 if i % 2 == 0 else 0), 0, 0), "head": Vector3(-24 - (4 if i % 2 == 0 else 0), 0, 0)}), "io"])
	for i in 7:
		lk.append([1.65 + i * 0.13, p(la, {"hip": Vector3(14, 0, 0), "spine": Vector3(20 + (6 if i % 2 == 0 else 0), 0, 0), "head": Vector3(8, 0, 0)}), "io"])
	lk.append([2.95, stand, "io"])
	_add(sk, "ri", lk)
	# varrendo a porta de casa
	var sw0 := p(stand, {"fist": 1.0, "hip": Vector3(8, 10, 0), "spine": Vector3(14, 14, 0), "head": Vector3(10, -6, 0), "ar": reach(-1.0, Vector3(0.02, 1.32, 0.26), Vector3(-1, -0.2, 0)), "al": reach(1.0, Vector3(0.20, 1.02, 0.30), Vector3(1, -0.5, -0.2)), "ll": [Vector3(0.18, -0.95, 0.24), Vector3(0.05, -0.97, -0.22)], "lr": [Vector3(-0.20, -0.96, -0.10), Vector3(-0.08, -0.96, -0.24)]})
	var sw1 := p(sw0, {"hip": Vector3(8, -8, 0), "spine": Vector3(16, -14, 0), "al": reach(1.0, Vector3(0.02, 1.02, 0.33), Vector3(1, -0.5, -0.2)), "ar": reach(-1.0, Vector3(0.06, 1.33, 0.22), Vector3(-1, -0.2, 0))})
	_add(sk, "varre", [[0.0, sw0], [0.55, sw1, "out"], [0.75, sw1], [1.35, sw0, "io"]], true)
	# ---------- conversa: corpo de quem fala ----------
	var act := func(n: String, a: Dictionary, b: Dictionary, hold := 1.5, fast := 0.3) -> void:
		_add(sk, n, [[0.0, stand], [fast, a, "out"], [fast + hold * 0.45, b, "io"], [fast + hold, a, "io"], [fast + hold + 0.5, stand, "io"]])
	var hipl := reach(1.0, Vector3(0.215, 1.045, -0.03), Vector3(1.0, 0.0, -0.45))
	var pt := p(stand, {"spine": Vector3(6, 14, -2), "head": Vector3(2, -10, 0), "fist": 0.75, "ar": reach(-1.0, Vector3(-0.30, 1.40, 0.42), Vector3(-0.6, -1, 0)), "al": hipl, "ll": [Vector3(0.10, -0.96, 0.24), Vector3(0.04, -0.98, -0.12)]})
	act.call("a_aponta", pt, p(pt, {"spine": Vector3(10, 16, -2), "ar": reach(-1.0, Vector3(-0.28, 1.37, 0.45), Vector3(-0.6, -1, 0))}), 1.3, 0.22)
	var sr := p(stand, {"y": 0.0, "spine": Vector3(-4, 0, 3), "head": Vector3(4, 6, 12), "fist": 0.0, "al": [Vector3(0.50, -0.82, 0.10), Vector3(0.70, 0.30, 0.62)], "ar": [Vector3(-0.50, -0.82, 0.10), Vector3(-0.70, 0.30, 0.62)]})
	act.call("a_ombros", sr, p(sr, {"head": Vector3(4, -6, -8), "al": [Vector3(0.46, -0.86, 0.10), Vector3(0.74, 0.16, 0.62)], "ar": [Vector3(-0.46, -0.86, 0.10), Vector3(-0.74, 0.16, 0.62)]}), 1.2)
	var su := p(stand, {"spine": Vector3(-15, 0, 0), "head": Vector3(-6, 0, 0), "fist": 0.0, "al": reach(1.0, Vector3(0.30, 1.40, 0.28), Vector3(0.8, -1, 0)), "ar": reach(-1.0, Vector3(-0.30, 1.40, 0.28), Vector3(-0.8, -1, 0)), "ll": [Vector3(0.10, -0.92, 0.36), Vector3(0.04, -0.98, -0.06)], "lr": [Vector3(-0.20, -0.92, -0.34), Vector3(-0.08, -0.90, -0.40)]})
	act.call("a_susto", su, p(su, {"spine": Vector3(-11, 0, 0), "head": Vector3(2, 0, 0)}), 1.1, 0.14)
	var th := p(stand, {"spine": Vector3(6, -6, 0), "head": Vector3(12, 8, 6), "fist": 0.7, "ar": reach(-1.0, Vector3(-0.035, 1.505, 0.155), Vector3(-0.5, -1, 0.1)), "al": reach(1.0, Vector3(-0.09, 1.215, 0.200), Vector3(1, -0.5, 0))})
	act.call("a_pensa", th, p(th, {"head": Vector3(-4, -14, -5)}), 1.9, 0.4)
	var no := p(stand, {"spine": Vector3(-3, 0, 0), "head": Vector3(0, 16, 0), "fist": 0.0, "al": reach(1.0, Vector3(0.04, 1.32, 0.36), Vector3(1, -0.7, 0)), "ar": reach(-1.0, Vector3(-0.04, 1.27, 0.33), Vector3(-1, -0.7, 0))})
	var no2 := p(no, {"head": Vector3(0, -16, 0), "al": reach(1.0, Vector3(0.34, 1.30, 0.32), Vector3(1, -0.7, 0)), "ar": reach(-1.0, Vector3(-0.34, 1.26, 0.30), Vector3(-1, -0.7, 0))})
	_add(sk, "a_nega", [[0.0, stand], [0.24, no, "io"], [0.44, no2, "io"], [0.64, no, "io"], [0.86, no2, "io"], [1.4, stand, "io"]])
	var fp := p(stand, {"spine": Vector3(12, 0, 0), "head": Vector3(22, 4, 0), "fist": 0.05, "ar": reach(-1.0, Vector3(-0.03, 1.60, 0.185), Vector3(-0.8, -0.8, 0.2)), "al": hipl})
	act.call("a_testa", fp, p(fp, {"head": Vector3(24, -8, 0)}), 2.3, 0.35)
	var sc := p(stand, {"spine": Vector3(3, 0, 4), "head": Vector3(10, 10, 10), "fist": 0.45, "ar": reach(-1.0, Vector3(-0.150, 1.58, 0.06), Vector3(-0.7, -1, 0.1))})
	var sc2 := p(sc, {"ar": reach(-1.0, Vector3(-0.150, 1.56, 0.06), Vector3(-0.7, -1, 0.1))})
	_add(sk, "a_coca", [[0.0, stand], [0.35, sc, "io"], [0.50, sc2, "io"], [0.65, sc, "io"], [0.80, sc2, "io"], [0.95, sc, "io"], [1.5, p(sc, {"head": Vector3(6, -8, 4)}), "io"], [2.0, stand, "io"]])
	var wh := p(stand, {"y": -0.03, "hip": Vector3(8, 0, 0), "spine": Vector3(20, -4, 4), "head": Vector3(-14, 8, 5), "fist": 0.05, "al": reach(1.0, Vector3(0.115, 1.55, 0.175), Vector3(1, -0.4, 0.2)), "ll": [Vector3(0.12, -0.92, 0.34), Vector3(0.05, -0.96, -0.20)]})
	act.call("a_inclina", wh, p(wh, {"head": Vector3(-12, -14, -3)}), 1.7, 0.35)
	var yl := p(stand, {"hip": Vector3(6, 0, 0), "spine": Vector3(20, 0, 0), "head": Vector3(-16, 0, 0), "fist": 1.0, "al": [Vector3(0.50, -0.72, -0.46), Vector3(0.34, -0.86, -0.20)], "ar": [Vector3(-0.50, -0.72, -0.46), Vector3(-0.34, -0.86, -0.20)], "ll": [Vector3(0.16, -0.92, 0.36), Vector3(0.05, -0.97, -0.16)], "lr": [Vector3(-0.24, -0.94, -0.18), Vector3(-0.10, -0.92, -0.36)]})
	act.call("a_grita", yl, p(yl, {"spine": Vector3(25, 0, 0), "head": Vector3(-20, 3, 0)}), 1.0, 0.16)
	var op := p(stand, {"spine": Vector3(-8, 0, 0), "head": Vector3(-5, 0, 0), "fist": 0.05, "al": [Vector3(0.44, -0.86, 0.24), Vector3(0.52, 0.26, 0.82)], "ar": [Vector3(-0.50, -0.80, 0.30), Vector3(-0.58, 0.40, 0.72)]})
	act.call("a_abre", op, p(op, {"spine": Vector3(-6, 8, 0), "head": Vector3(-4, -8, 3)}), 1.3)
	var ex := p(stand, {"spine": Vector3(4, 6, 0), "head": Vector3(2, -5, 3), "fist": 0.1, "ar": reach(-1.0, Vector3(-0.26, 1.22, 0.32), Vector3(-1, -0.8, -0.2))})
	var ex2 := p(ex, {"spine": Vector3(6, 2, 0), "head": Vector3(5, -2, -2), "ar": reach(-1.0, Vector3(-0.32, 1.33, 0.30), Vector3(-1, -0.8, -0.2))})
	_add(sk, "a_explica", [[0.0, stand], [0.35, ex, "io"], [0.70, ex2, "io"], [1.05, ex, "io"], [1.45, ex2, "io"], [1.8, ex, "io"], [2.4, stand, "io"]])
	var co := p(stand, {"spine": Vector3(5, 0, 0), "head": Vector3(14, 6, 0), "fist": 0.5, "al": reach(1.0, Vector3(0.07, 1.28, 0.30), Vector3(1, -0.7, 0)), "ar": reach(-1.0, Vector3(-0.02, 1.33, 0.32), Vector3(-1, -0.7, 0))})
	var co2 := p(co, {"ar": reach(-1.0, Vector3(-0.05, 1.37, 0.30), Vector3(-1, -0.7, 0))})
	_add(sk, "a_conta", [[0.0, stand], [0.35, co, "io"], [0.55, co2], [0.75, co], [0.95, co2], [1.15, co], [1.35, p(co2, {"head": Vector3(-6, 0, 0)}), "io"], [2.0, stand, "io"]])
	var he := p(stand, {"spine": Vector3(8, 0, 0), "head": Vector3(14, 0, 4), "fist": 0.1, "ar": reach(-1.0, Vector3(0.02, 1.32, 0.185), Vector3(-1, -0.6, 0))})
	act.call("a_peito", he, p(he, {"head": Vector3(8, 0, 2), "spine": Vector3(5, 0, 0)}), 2.2, 0.55)
	var sd := p(stand, {"spine": Vector3(12, 0, 0), "head": Vector3(22, 10, 4), "al": [Vector3(0.18, -0.98, 0.06), Vector3(0.0, -0.98, 0.18)], "ar": [Vector3(-0.18, -0.98, 0.06), Vector3(0.0, -0.98, 0.18)]})
	_add(sk, "a_triste", [[0.0, stand], [0.8, sd, "io"], [2.6, p(sd, {"spine": Vector3(14, 0, 0), "head": Vector3(25, 6, 2)}), "io"], [4.4, sd, "io"]], true)
	var bk := p(stand, {"spine": Vector3(-10, 0, 0), "head": Vector3(4, 0, 0), "fist": 0.2, "al": [Vector3(0.36, -0.90, 0.10), Vector3(0.24, -0.72, 0.62)], "ar": [Vector3(-0.36, -0.90, 0.10), Vector3(-0.24, -0.72, 0.62)], "lr": [Vector3(-0.18, -0.94, -0.28), Vector3(-0.08, -0.93, -0.34)]})
	act.call("a_recua", bk, p(bk, {"spine": Vector3(-7, 0, 0)}), 0.7, 0.18)
	var of := p(stand, {"spine": Vector3(10, 0, 0), "head": Vector3(4, 0, 0), "fist": 0.2, "al": reach(1.0, Vector3(0.12, 1.16, 0.40), Vector3(1, -0.6, 0)), "ar": reach(-1.0, Vector3(-0.12, 1.16, 0.40), Vector3(-1, -0.6, 0))})
	act.call("a_oferece", of, p(of, {"spine": Vector3(14, 0, 0)}), 1.4, 0.4)
	# o joelho do Tavo
	var kn := p(stand, {"y": -0.05, "hip": Vector3(24, 0, 0), "spine": Vector3(24, 0, 0), "head": Vector3(-14, 6, 0), "fist": 0.4, "ar": [Vector3(-0.12, -0.80, 0.58), Vector3(0.0, -0.93, 0.36)], "al": hipl, "ll": [Vector3(0.10, -0.90, 0.46), Vector3(0.04, -0.96, 0.10)], "lr": [Vector3(-0.12, -0.72, 0.68), Vector3(-0.04, -0.96, 0.02)]})
	var kn2 := p(kn, {"ar": [Vector3(-0.12, -0.84, 0.52), Vector3(0.02, -0.96, 0.26)]})
	_add(sk, "a_joelho", [[0.0, stand], [0.45, kn, "io"], [0.70, kn2, "io"], [0.95, kn, "io"], [1.20, kn2, "io"], [1.45, kn, "io"], [2.1, stand, "io"]])
	# dormindo em pé, quase cai e volta
	var dz := p(stand, {"spine": Vector3(12, 0, 5), "head": Vector3(26, 0, 12), "fist": 0.2})
	_add(sk, "a_dorme", [[0.0, dz], [1.5, p(dz, {"hip": Vector3(3, 0, 5), "spine": Vector3(16, 0, 9), "head": Vector3(30, 0, 16)}), "io"], [1.8, p(dz, {"spine": Vector3(4, 0, 0), "head": Vector3(6, 0, 2)}), "out"], [2.6, p(dz, {"hip": Vector3(2, 0, -4), "spine": Vector3(12, 0, -7), "head": Vector3(24, 0, -10)}), "io"], [4.0, dz, "io"]], true)
	var lx := p(stand, {"spine": Vector3(-12, 0, 0), "head": Vector3(-20, 0, 0), "fist": 0.3, "al": reach(1.0, Vector3(0.02, 1.14, 0.17), Vector3(1, -0.3, 0)), "ar": reach(-1.0, Vector3(-0.03, 1.19, 0.18), Vector3(-1, -0.3, 0))})
	var lh: Array = [[0.0, stand]]
	for i in 12:
		lh.append([0.28 + i * 0.12, p(lx, {"spine": Vector3((-12 if i < 6 else 18) + (5 if i % 2 == 0 else 0), 0, 0), "head": Vector3(-20 if i < 6 else 6, 0, 0)}), "io"])
	lh.append([2.1, stand, "io"])
	_add(sk, "a_ri", lh)
	var ck := p(stand, {"spine": Vector3(8, 18, 0), "head": Vector3(4, -12, 6), "fist": 0.7, "ar": reach(-1.0, Vector3(-0.10, 1.30, 0.42), Vector3(-1, -0.6, 0))})
	var ck2 := p(ck, {"ar": reach(-1.0, Vector3(-0.13, 1.28, 0.30), Vector3(-1, -0.6, 0))})
	_add(sk, "a_cutuca", [[0.0, stand], [0.28, ck, "out"], [0.45, ck2], [0.60, ck, "out"], [0.80, ck2], [1.3, stand, "io"]])
	# confere os lados antes de contar
	_add(sk, "a_olha", [[0.0, stand], [0.35, p(stand, {"spine": Vector3(8, 16, 0), "head": Vector3(4, 34, 0)}), "io"], [0.9, p(stand, {"spine": Vector3(8, 16, 0), "head": Vector3(4, 36, 0)})], [1.3, p(stand, {"spine": Vector3(8, -16, 0), "head": Vector3(4, -34, 0)}), "io"], [1.8, p(stand, {"spine": Vector3(8, -16, 0), "head": Vector3(4, -36, 0)})], [2.3, stand, "io"]])
	# escreve no ar, em cima da prancheta
	var wr: Array = [[0.0, stand]]
	for i in 7:
		wr.append([0.3 + i * 0.13, p(stand, {"spine": Vector3(8, 0, 0), "head": Vector3(22, 0, 0), "fist": 0.7, "ar": reach(-1.0, Vector3(-0.08 + 0.025 * i, 1.25 + 0.02 * (i % 2), 0.33), Vector3(-1, -0.6, 0)), "al": reach(1.0, Vector3(0.14, 1.20, 0.33), Vector3(1, -0.6, 0))}), "io"])
	wr.append([1.7, stand, "io"])
	_add(sk, "a_assina", wr)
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
		"acel":
			return x * x      # vem ganhando velocidade e passa pelo ponto sem parar
		"lin":
			return x      # curva já desenhada ponto a ponto: não pode parar em cada um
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
	# "giro" roda o corpo em volta dele mesmo, para qualquer lado que ele esteja apontado
	var hip := _e(pose["hip"]) * Basis(Vector3.UP, deg_to_rad(float(pose.get("giro", 0.0))))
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
			gb = _hinge(sk, gb, "upperarm_" + side, "lowerarm_" + side, "hand_" + side, Vector3(0, 0, 1), chest * pose["a" + side][0].normalized(), chest * pose["a" + side][1].normalized(), n.begins_with("lower"))
			if n.begins_with("lower"):
				# virar o punho gira metade no antebraço e metade na mão
				gb = Basis((chest * d).normalized(), deg_to_rad(float(pose.get("p" + side, 0.0))) * (0.5 if side == "l" else -0.5)) * gb
		elif n.begins_with("hand_") and pose.has("lam") and (side == "r" or pose.get("duas", false) or pose.has("lam2")):
			# mão fechada num cabo: o polegar aponta para a ponta da lâmina e o pulso só vira o que falta
			var L: Vector3 = (hip * _e(pose["hip"]).inverse() * (pose["lam2" if side == "l" and pose.has("lam2") else "lam"] as Vector3)).normalized()
			var F: Vector3 = (chest * (pose["a" + side][1] as Vector3)).normalized()
			var fw := F - L * F.dot(L)
			fw = (fw if fw.length() > 0.12 else Vector3.DOWN - L * Vector3.DOWN.dot(L) + fw * 4.0).normalized()
			var xx := fw * (1.0 if side == "l" else -1.0)      # na pose de descanso os dedos apontam para fora e o polegar para a frente
			gb = Basis(xx, L.cross(xx), L) * rest
		elif n.begins_with("hand_"):
			if curl_k >= 0.6 and sk.find_bone("middle_01_" + side) >= 0:
				# punho fechado bate reto: o pulso alinha com o antebraço
				var line: Vector3 = (chest * (pose["a" + side][1] as Vector3)).normalized()
				var straight := _aim(sk, i, "middle_01_" + side, gb, line)
				gb = Basis(gb.orthonormalized().get_rotation_quaternion().slerp(straight.orthonormalized().get_rotation_quaternion(), 0.85))
			gb = Basis((chest * (pose["a" + side][1] as Vector3)).normalized(), deg_to_rad(float(pose.get("p" + side, 0.0))) * (0.5 if side == "l" else -0.5)) * gb
		elif n.begins_with("thigh") or n.begins_with("calf"):
			var d: Vector3 = pose["l" + side][0 if n.begins_with("thigh") else 1]
			gb = _aim(sk, i, ("calf_" if n.begins_with("thigh") else "foot_") + side, gb, hip * d.normalized())
			gb = _hinge(sk, gb, "thigh_" + side, "calf_" + side, "foot_" + side, Vector3(0, 0, -1), hip * pose["l" + side][0].normalized(), hip * pose["l" + side][1].normalized(), n.begins_with("calf"), hip * (pose.get("v" + side, Vector3(0, 0, -0.10)) as Vector3))
		elif n.begins_with("foot") and pose.has("chapa"):
			gb = Basis(Vector3.UP, deg_to_rad(float(pose["chapa"][0 if side == "l" else 1]))) * rest      # sola chapada na lâmina
		elif n.begins_with("foot") and not pose.get("air", false):
			# tornozelo: positivo estica o peito do pé, negativo puxa os dedos para a canela
			gb = pg * sk.get_bone_global_rest(par).basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, deg_to_rad(float(pose.get("f" + side, 0.0)))) * rest
			# pé apoiado fica plano no chão; o de trás levanta o calcanhar
			var up := smoothstep(0.03, 0.2 if not pose.has("salto") else 0.34, ankle[side] - lowest)
			var out := yaw * Basis(Vector3.UP, 0.22 if side == "l" else -0.22) * rest
			# e aponta para onde o joelho aponta: canela e pé nunca torcem um contra o outro
			var toe := gb.orthonormalized() * rest.inverse() * Vector3(0, 0, 1)
			toe.y = 0.0
			if toe.length() > 0.25 and (toe.z > 0.0 or not pose.has("salto")):      # sola virada para o céu não diz para onde o pé aponta
				out = Basis(Vector3.UP, atan2(toe.x, toe.z)) * rest
			gb = Basis(out.get_rotation_quaternion().slerp(gb.orthonormalized().get_rotation_quaternion(), up))
		elif n.begins_with("foot") and pose.get("pes", false):
			gb = pg * sk.get_bone_global_rest(par).basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, deg_to_rad(float(pose.get("f" + side, 16.0)))) * rest
		elif n.begins_with("thumb_"):
			# polegar fecha por baixo dos dedos
			var pr := sk.get_bone_global_rest(par).basis.orthonormalized()
			gb = pg * pr.inverse() * polegar(sk, side, int(n.get_slice("_", 1)) - 1, curl_k) * pr * sk.get_bone_rest(i).basis.orthonormalized()
		elif n.get_slice("_", 0) in FINGERS:
			# punho fechado
			var rest_local := sk.get_bone_rest(i).basis.orthonormalized()
			var parent_rest := sk.get_bone_global_rest(par).basis.orthonormalized()
			var delta := pg * parent_rest.inverse()
			var curl := Basis(Vector3(0, 0, 1), (-1.35 if side == "l" else 1.35) * curl_k * DOBRA[clampi(int(n.get_slice("_", 1)) - 1, 0, 2)])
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


# cotovelo e joelho são dobradiças: o osso gira em torno de si até a dobra cair do lado certo.
# v0 = para onde a ponta vai quando dobra, na pose de descanso (cotovelo: frente; joelho: trás)
static func _hinge(sk: Skeleton3D, gb: Basis, up: String, mid: String, tip: String, v0: Vector3, U: Vector3, F: Vector3, lower: bool, hint := Vector3.ZERO) -> Basis:
	var bend := F - U * F.dot(U)
	bend += hint - U * hint.dot(U)
	var w := smoothstep(0.05, 0.22, bend.length())
	if w <= 0.0:
		return gb
	var a := sk.get_bone_global_rest(sk.find_bone(up)).origin
	var b := sk.get_bone_global_rest(sk.find_bone(mid)).origin
	var c := sk.get_bone_global_rest(sk.find_bone(tip)).origin
	var axis := F if lower else U
	var along0 := (c - b).normalized() if lower else (b - a).normalized()
	var v := bend.normalized()
	if lower:
		v = U.cross(v).normalized().cross(F).normalized()
	var bone := mid if lower else up
	var rest := sk.get_bone_global_rest(sk.find_bone(bone)).basis.orthonormalized()
	var v1 := (v0 - along0 * v0.dot(along0)).normalized()
	var want := Basis(axis, v, axis.cross(v)) * Basis(along0, v1, along0.cross(v1)).inverse() * rest
	return Basis(gb.orthonormalized().get_rotation_quaternion().slerp(want.orthonormalized().get_rotation_quaternion(), w))


static func _aim(sk: Skeleton3D, bone: int, child: String, gb: Basis, dir: Vector3) -> Basis:
	var c := sk.find_bone(child)
	var cur := (gb * sk.get_bone_rest(c).origin).normalized()
	return Basis(Quaternion(cur, dir)) * gb


# tempo de gente: arma o golpe, estoura, segura o contato e só então volta
const STRIKES := {"slam": 0.8}
static var times := {}      # golpe -> [armado, contato, fim do contato, fim]


# golpe com peso: prepara, segura armado um instante, bate, fica no contato e só então recolhe
static func _strike(sk: Skeleton3D, n: String, tm: Array, g: Dictionary, pre: Dictionary, load_: Dictionary, hit: Dictionary, back: Dictionary) -> void:
	var keys: Array = [[0.0, g]]
	if pre.is_empty():
		keys.append([tm[0] + (tm[1] - tm[0]) * 0.35, load_, "io"])
	else:
		keys.append([tm[0], pre, "io"])
	keys.append([tm[1], load_, "io"])
	keys.append([tm[2], hit, "out"])
	keys.append([tm[3], hit])
	keys.append([lerpf(tm[3], tm[4], 0.42), back, "io"])
	keys.append([tm[4], g, "io"])
	times[n] = [tm[1], tm[2], tm[3], tm[4]]
	_add(sk, n, keys)


# monta uma pose de luta por alvos: punhos em metros, pernas e cabeça em direções do mundo do lutador
static func fight(sk: Skeleton3D, base: Dictionary, hip_e: Vector3, sp: Vector3, look: Vector3, lh: Vector3, le: Vector3, rh: Vector3, re: Vector3, ll: Array, lr: Array) -> Dictionary:
	var hip := _e(hip_e)
	var chest := hip * _e(sp)
	var d := p(base, {"hip": hip_e, "spine": sp})
	d["head"] = (chest.inverse() * _e(look)).get_euler() * 180.0 / PI
	for q in [["l", ll], ["r", lr]]:
		d["l" + q[0]] = [hip.inverse() * (q[1][0] as Vector3).normalized(), hip.inverse() * (q[1][1] as Vector3).normalized()]
	for q in [["l", lh, le, 1.0], ["r", rh, re, -1.0]]:
		var ua := Vector3(q[3] * 0.3, -0.6, 0.6)
		for it in 3:      # o ombro anda com o braço: acerta o alvo em poucas voltas
			var at := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
			var last := at
			var rot := hip
			for k in 3:
				var o := sk.get_bone_global_rest(sk.find_bone("spine_0%d" % (k + 1))).origin
				at += rot * (o - last)
				last = o
				rot = hip * _e(sp * (k + 1) / 3.0)
			var co := sk.get_bone_global_rest(sk.find_bone("clavicle_" + q[0])).origin
			at += chest * (co - last)
			var uo := sk.get_bone_global_rest(sk.find_bone("upperarm_" + q[0])).origin
			at += chest * Basis(Vector3.BACK, q[3] * clampf(ua.y + 0.35, -0.2, 1.2) * 0.32) * Basis(Vector3.UP, -q[3] * clampf(ua.z, -0.8, 1.0) * 0.26) * (uo - co)
			var l1 := 0.251
			var l2 := 0.2436
			var to: Vector3 = q[1] - at
			var n := clampf(to.length(), 0.12, (l1 + l2) * 0.985)
			var u := to.normalized()
			var e: Vector3 = q[2]
			var sv := (e - u * e.dot(u)).normalized()
			var a := acos(clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0))
			var up := u * cos(a) + sv * sin(a)
			ua = chest.inverse() * up
			d["a" + q[0]] = [ua, chest.inverse() * ((at + u * n) - (at + up * l1)).normalized()]
	return d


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
	var a := Animation.new()
	var length: float = keys[keys.size() - 1][0]
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var solved: Array = []
	for k in keys:
		k[1] = k[1].duplicate()
		if anim_name in AIR:
			k[1]["air"] = true
			k[1]["pes"] = anim_name.begins_with("q_") or anim_name in ["sky", "retoma", "plana", "pousa_ar"]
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
		# correndo, o molejo é o atraso: o quadril manda, o peito responde depois, o braço depois dele, a mão por último
		if anim_name.begins_with("pulo_"):
			lag[i] = 0.0
		elif anim_name.begins_with("lua_"):
			# no sonho o braço é mole: o antebraço chega depois, a mão por último. Nos movimentos de corpo inteiro ninguém atrasa
			lag[i] = lag[i] * (3.0 if key in ["lowerarm", "hand", "thumb"] or key in FINGERS else 1.4) if anim_name.begins_with("lua_ar") else 0.0
		if anim_name in ["trote", "run", "rush"] and not key in ["thigh", "calf", "foot", "ball"]:
			lag[i] *= 1.7
	# movimento comprido e macio não precisa de trinta quadros gravados por segundo
	var fps := 12.0 if loop and length > 6.5 and anim_name.begins_with("q_") and anim_name != "q_estrela" or anim_name in ["sky", "plana"] else (60.0 if anim_name.begins_with("lua_") or anim_name == "fuga" else 30.0)
	var steps := int(ceil(length * fps))
	var anchor := -1
	var held := Vector3.ZERO   # onde o pé de apoio está cravado
	var drift := Vector3.ZERO
	for s in steps + 1:
		var time := minf(length, s / fps)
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
		var air := clampf(lerpf(float(k0.get("air", false)), float(k1.get("air", false)), clampf(here[1], 0.0, 1.0)), 0.0, 1.0)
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
		var ginga: Vector3 = (k0.get("ginga", Vector3.ZERO) as Vector3).lerp(k1.get("ginga", Vector3.ZERO), clampf(here[1], 0.0, 1.0))
		var pos := sk.get_bone_global_rest(pelvis).origin + Vector3(drift.x, y, drift.z) + ginga
		a.position_track_insert_key(pt, time, parent.affine_inverse() * pos)
	if keys[0][1].has("salto"):
		# do empurrão até o próximo pé o corpo voa numa parábola de verdade, e não na altura do pé que estiver mais baixo
		var inv := parent.affine_inverse()
		var h: float = keys[0][1]["salto"]
		var em := func(t: float) -> Vector3: return parent * a.position_track_interpolate(pt, fposmod(t, length))
		var pes := {}
		for meio in 2:
			var ini: float = (0.5 * meio + 0.10) * length
			var fim: float = 0.5 * (meio + 1) * length
			var y0: float = em.call(ini).y
			var y1: float = em.call(fim).y
			for k in a.track_get_key_count(pt):
				var t := a.track_get_key_time(pt, k)
				if t > ini and t < fim:
					var f := (t - ini) / (fim - ini)
					var pos: Vector3 = parent * a.track_get_key_value(pt, k)
					pos.y = lerpf(y0, y1, f) + 4.0 * h * f * (1.0 - f)
					pes[k] = inv * pos
		for k in pes:
			a.track_set_key_value(pt, k, pes[k])
	if keys[0][1].has("reto"):
		# corpo reto: o quadril sobe e desce menos do que a perna pediria
		var inv2 := parent.affine_inverse()
		var nk := a.track_get_key_count(pt)
		var media := 0.0
		for k in nk:
			media += (parent * (a.track_get_key_value(pt, k) as Vector3)).y / nk
		for k in nk:
			var pos: Vector3 = parent * a.track_get_key_value(pt, k)
			pos.y = lerpf(pos.y, media, float(keys[0][1]["reto"]))
			a.track_set_key_value(pt, k, inv2 * pos)
	cache.add_animation(anim_name, a)


# em que trecho das poses-chave cai um instante: [índice, peso já suavizado]
static func _where(keys: Array, time: float) -> Array:
	var i := 0
	while i < keys.size() - 2 and time > keys[i + 1][0]:
		i += 1
	var kind: String = keys[i + 1][2] if keys[i + 1].size() > 2 else "io"
	return [i, _ease(clampf((time - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0.0, 1.0), kind)]


# jeitos de cair: cada um segura o vento de um modo. O tecido e o cabelo sobem sozinhos com a velocidade
# curva fechada e macia que passa por todos os pontos: perna de gente não anda de quina
# O BRAÇO QUE REMA. [instante, ombro, cotovelo, braço para fora, antebraço para fora]; o ombro conta a partir do peito, que já vai deitado
# Na frente: braço dobrado, a mão aberta na altura do peito. A PUXADA para trás é curta e forte, passa do quadril
# com o cotovelo abrindo (nunca estica). A volta é solta e mais lenta, o cotovelo dobra e a mão passa rente ao quadril.
const REMA := [[0.0, 88.0, 64.0, 0.20, -0.12], [0.07, 90.0, 62.0, 0.19, -0.12], [0.40, -15.0, 35.0, 0.24, 0.06], [0.47, -18.0, 38.0, 0.25, 0.06], [0.74, 27.0, 88.0, 0.22, 0.0], [1.0, 88.0, 64.0, 0.20, -0.12]]
static func _rema(u: float) -> Array:
	var i := 0
	while i < REMA.size() - 2 and REMA[i + 1][0] <= u:
		i += 1
	var f := smoothstep(float(REMA[i][0]), float(REMA[i + 1][0]), u)
	var out: Array = []
	for c in [1, 2, 3, 4]:
		out.append(lerpf(REMA[i][c], REMA[i + 1][c], f))
	return out


static func _passada(k: Array, ph: float) -> Array:
	var t := fposmod(ph, 1.0)
	var n := k.size()
	var i := n - 1
	while i > 0 and k[i][0] > t:
		i -= 1
	var t1: float = k[i][0]
	var t2: float = k[(i + 1) % n][0] + (1.0 if i == n - 1 else 0.0)
	var t0: float = k[(i - 1 + n) % n][0] - (1.0 if i == 0 else 0.0)
	var t3: float = k[(i + 2) % n][0] + (1.0 if i >= n - 2 else 0.0)
	var u := (t - t1) / (t2 - t1)
	var out: Array = []
	for c in [1, 2, 3]:
		var a: float = k[(i - 1 + n) % n][c]
		var b: float = k[i][c]
		var d: float = k[(i + 1) % n][c]
		var e: float = k[(i + 2) % n][c]
		var m1 := (d - a) / (t2 - t0) * (t2 - t1)
		var m2 := (e - b) / (t3 - t1) * (t2 - t1)
		out.append((2.0 * u * u * u - 3.0 * u * u + 1.0) * b + (u * u * u - 2.0 * u * u + u) * m1 + (-2.0 * u * u * u + 3.0 * u * u) * d + (u * u * u - u * u) * m2)
	return out


# RETOMADA: o ar bate no peito e abre os braços, as pernas vão para a frente como pêndulo, voltam, passam do ponto
# atrás, e a onda sai pela ponta dos pés. O giro do corpo no mundo quem faz é a velocidade, não a pose.
static func _retomada(sk: Skeleton3D) -> void:
	var a0 := {"y": 0.0, "fist": 0.2, "hip": Vector3(2, 0, 0), "spine": Vector3(2, 0, 0), "head": Vector3(6, 0, 0),
		"al": [Vector3(0.62, -0.60, 0.50), Vector3(0.30, 0.20, 0.93)], "ar": [Vector3(-0.62, -0.60, 0.50), Vector3(-0.30, 0.20, 0.93)],
		"ll": [Vector3(0.10, -0.86, 0.50), Vector3(0.04, -0.92, -0.38)], "lr": [Vector3(-0.10, -0.94, 0.30), Vector3(-0.04, -0.86, -0.50)], "fl": 20.0, "fr": 20.0}
	# o ar pega
	var pega := p(a0, {"hip": Vector3(-24, 0, 0), "spine": Vector3(-16, 0, 0), "head": Vector3(26, 0, 0),
		"al": [Vector3(0.84, 0.46, -0.28), Vector3(0.60, 0.79, -0.10)], "ar": [Vector3(-0.84, 0.46, -0.28), Vector3(-0.60, 0.79, -0.10)],
		"ll": [Vector3(0.12, -0.62, 0.77), Vector3(0.05, -0.80, 0.60)], "lr": [Vector3(-0.12, -0.74, 0.66), Vector3(-0.05, -0.92, 0.38)]})
	# deita e as pernas passam para trás
	var deita_ := p(a0, {"hip": Vector3(34, 0, 0), "spine": Vector3(-22, 0, 0), "head": Vector3(-14, 0, 0),
		"al": [Vector3(0.94, 0.10, -0.32), Vector3(0.86, 0.36, -0.36)], "ar": [Vector3(-0.94, 0.10, -0.32), Vector3(-0.86, 0.36, -0.36)],
		"ll": [Vector3(0.09, -0.99, 0.08), Vector3(0.04, -0.98, -0.16)], "lr": [Vector3(-0.09, -0.99, -0.02), Vector3(-0.04, -0.96, -0.28)]})
	var passa := p(a0, {"hip": Vector3(62, 0, 0), "spine": Vector3(-34, 0, 0), "head": Vector3(-34, 0, 0),
		"al": [Vector3(0.90, -0.30, -0.32), Vector3(0.80, -0.36, -0.48)], "ar": [Vector3(-0.90, -0.30, -0.32), Vector3(-0.80, -0.36, -0.48)],
		"ll": [Vector3(0.08, -0.93, -0.36), Vector3(0.03, -0.86, -0.50)], "lr": [Vector3(-0.08, -0.90, -0.42), Vector3(-0.03, -0.80, -0.60)]})
	var onda := p(passa, {"hip": Vector3(70, 0, 0), "spine": Vector3(-6, 0, 0), "head": Vector3(-40, 0, 0), "al": [Vector3(0.78, -0.58, -0.22), Vector3(0.58, -0.78, -0.22)], "ar": [Vector3(-0.78, -0.58, -0.22), Vector3(-0.58, -0.78, -0.22)],
		"ll": [Vector3(0.07, -0.99, 0.14), Vector3(0.03, -0.99, -0.10)], "lr": [Vector3(-0.07, -0.99, 0.08), Vector3(-0.03, -0.98, -0.20)]})
	var fim := _asa()
	_add(sk, "retoma", [[0.0, a0], [0.16, pega, "out"], [0.30, p(pega, {"hip": Vector3(-20, 0, 0)}), "io"], [0.62, deita_, "io"], [0.96, passa, "io"], [1.34, onda, "io"], [1.72, p(fim, {"spine": Vector3(-19, 0, 0)}), "io"], [2.1, fim, "io"]])
	# PLANAR: braços de asa, o corpo respira no vento e balança de um lado para o outro
	_add(sk, "plana", [[0.0, fim], [1.1, p(fim, {"hip": Vector3(68, 0, 5), "spine": Vector3(-20, 0, 3), "head": Vector3(-36, 4, 0), "al": [Vector3(0.88, -0.26, -0.40), Vector3(0.78, -0.30, -0.52)], "ar": [Vector3(-0.90, -0.40, -0.20), Vector3(-0.80, -0.52, -0.30)], "ll": [Vector3(0.09, -0.98, 0.10), Vector3(0.04, -0.97, -0.24)]}), "io"],
		[2.3, p(fim, {"spine": Vector3(-12, 0, 0), "ll": [Vector3(0.09, -0.98, -0.10), Vector3(0.04, -0.98, -0.20)]}), "io"], [3.5, p(fim, {"hip": Vector3(68, 0, -5), "spine": Vector3(-20, 0, -3), "head": Vector3(-36, -5, 0), "ar": [Vector3(-0.88, -0.26, -0.40), Vector3(-0.78, -0.30, -0.52)], "al": [Vector3(0.90, -0.40, -0.20), Vector3(0.80, -0.52, -0.30)], "lr": [Vector3(-0.09, -0.98, 0.10), Vector3(-0.04, -0.97, -0.24)]}), "io"], [4.8, fim, "io"]], true)
	# PARAR no ar: levanta o peito, as pernas passam para a frente, balançam e assentam
	var ho := {"fist": 0.35, "y": 0.0, "hip": Vector3(2, -12, 0), "spine": Vector3(0, 4, 0), "head": Vector3(2, 8, 0),
		"al": [Vector3(0.38, -0.92, 0.05), Vector3(0.12, -0.92, 0.32)], "ar": [Vector3(-0.38, -0.92, 0.05), Vector3(-0.12, -0.92, 0.32)],
		"ll": [Vector3(0.1, -0.98, 0.1), Vector3(0.02, -0.97, -0.22)], "lr": [Vector3(-0.12, -0.84, 0.5), Vector3(-0.05, -0.8, -0.58)]}
	var abre_ := p(ho, {"fist": 0.12, "hip": Vector3(-16, -4, 0), "spine": Vector3(-6, 0, 0), "head": Vector3(14, 2, 0), "al": [Vector3(0.88, -0.30, 0.20), Vector3(0.66, 0.05, 0.74)], "ar": [Vector3(-0.88, -0.30, 0.20), Vector3(-0.66, 0.05, 0.74)],
		"ll": [Vector3(0.12, -0.86, 0.50), Vector3(0.05, -0.98, 0.10)], "lr": [Vector3(-0.12, -0.72, 0.68), Vector3(-0.05, -0.94, -0.10)]})
	_add(sk, "pousa_ar", [[0.0, p(fim, {"hip": Vector3(44, 0, 0)})], [0.45, abre_, "io"], [0.95, p(ho, {"hip": Vector3(9, -10, 0), "ll": [Vector3(0.1, -0.98, -0.12), Vector3(0.02, -0.93, -0.36)]}), "io"], [1.5, ho, "io"]])


# pernas por alvo: o tornozelo vai a um ponto fixo da lâmina e o joelho aponta para onde se manda
static func pisa(sk: Skeleton3D, d: Dictionary, zl: float, zr: float, jl: Vector3, jr: Vector3, alto_l := 0.0, alto_r := 0.0) -> Dictionary:
	var hip := _e(d["hip"])
	var pel := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
	for q in [["l", zl, jl, alto_l], ["r", zr, jr, alto_r]]:
		var th := sk.get_bone_global_rest(sk.find_bone("thigh_" + q[0])).origin
		var kn := sk.get_bone_global_rest(sk.find_bone("calf_" + q[0])).origin
		var fo := sk.get_bone_global_rest(sk.find_bone("foot_" + q[0])).origin
		var de := pel + Vector3(0, d["y"], 0) + hip * (th - pel)
		var l1 := th.distance_to(kn)
		var l2 := kn.distance_to(fo)
		var to := Vector3(0.0, fo.y + float(q[3]), q[1]) - de
		var n := clampf(to.length(), 0.2, (l1 + l2) * 0.992)
		var u := to.normalized()
		var jo: Vector3 = q[2]
		var sv := (jo - u * jo.dot(u)).normalized()
		var c := acos(clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0))
		var up := u * cos(c) + sv * sin(c)
		d["l" + q[0]] = [hip.inverse() * up, hip.inverse() * (u * n - up * l1).normalized()]
	d["chapa"] = [-38.0, -84.0]
	return d


# EM PÉ NA ESPADA: corpo de lado, pé esquerdo na ponta, e só a cabeça olha para onde vai
static func _espada(sk: Skeleton3D) -> void:
	var PL := 0.33
	var PR := -0.25
	var par := pisa(sk, {"fist": 0.40, "y": -0.045, "hip": Vector3(2, -68, 0), "spine": Vector3(3, 12, 0), "head": Vector3(-2, 48, 0),
		"al": [Vector3(0.34, -0.93, 0.06), Vector3(0.16, -0.95, 0.28)], "ar": [Vector3(-0.34, -0.93, -0.04), Vector3(-0.16, -0.95, 0.24)]}, PL, PR, Vector3(-0.8, 0, 0.6), Vector3(-0.95, 0, 0.15))
	var par2 := pisa(sk, p(par, {"y": -0.058, "spine": Vector3(0, 12, 1.5), "head": Vector3(0, 47, -1), "al": [Vector3(0.40, -0.90, 0.04), Vector3(0.22, -0.94, 0.26)], "ar": [Vector3(-0.40, -0.90, -0.02), Vector3(-0.22, -0.94, 0.22)]}), PL, PR, Vector3(-0.8, 0, 0.6), Vector3(-0.95, 0, 0.15))
	_add(sk, "esp_par", [[0.0, par], [1.3, par2, "io"], [2.6, par, "io"]], true)
	# indo: joelho solto, os braços sentem o vento
	var voa := pisa(sk, p(par, {"y": -0.105, "hip": Vector3(7, -64, 0), "spine": Vector3(9, 16, 3), "head": Vector3(-10, 44, 0),
		"al": [Vector3(0.56, -0.78, 0.26), Vector3(0.44, -0.84, 0.32)], "ar": [Vector3(-0.60, -0.76, -0.22), Vector3(-0.50, -0.84, 0.10)]}), PL, PR, Vector3(-0.75, 0, 0.7), Vector3(-0.9, 0, 0.35))
	var voa2 := pisa(sk, p(voa, {"y": -0.125, "spine": Vector3(11, 17, 1), "al": [Vector3(0.62, -0.72, 0.28), Vector3(0.52, -0.78, 0.34)], "ar": [Vector3(-0.66, -0.70, -0.26), Vector3(-0.58, -0.80, 0.06)]}), PL, PR, Vector3(-0.75, 0, 0.7), Vector3(-0.9, 0, 0.35))
	_add(sk, "esp_voa", [[0.0, voa], [0.8, voa2, "io"], [1.6, voa, "io"]], true)
	# rápido: surfista. Quadril baixo, joelho de trás para dentro, braço da frente aponta e o de trás equilibra
	var vel := pisa(sk, p(par, {"fist": 0.18, "y": -0.30, "hip": Vector3(20, -54, 0), "spine": Vector3(24, 26, 4), "head": Vector3(-32, 22, 0),
		"al": [Vector3(0.58, -0.38, 0.72), Vector3(0.36, -0.22, 0.91)], "ar": [Vector3(-0.86, -0.06, -0.50), Vector3(-0.70, 0.48, -0.22)]}), PL, PR, Vector3(-0.6, 0, 0.8), Vector3(-0.8, 0, 0.6))
	var vel2 := pisa(sk, p(vel, {"y": -0.288, "spine": Vector3(25, 26, 5)}), PL, PR, Vector3(-0.6, 0, 0.8), Vector3(-0.8, 0, 0.6))
	_add(sk, "esp_vel", [[0.0, vel], [0.13, vel2, "io"], [0.36, vel, "io"]], true)
	# freio: joga o peso no pé de trás e abre os braços
	var fre := pisa(sk, p(par, {"fist": 0.12, "y": -0.20, "hip": Vector3(-6, -72, -14), "spine": Vector3(8, 8, -8), "head": Vector3(4, 52, 8),
		"al": [Vector3(0.80, -0.20, 0.50), Vector3(0.62, 0.20, 0.74)], "ar": [Vector3(-0.84, -0.30, -0.30), Vector3(-0.72, -0.10, 0.40)]}), PL, PR, Vector3(-0.7, 0, 0.7), Vector3(-0.95, 0, 0.1))
	_add(sk, "esp_freia", [[0.0, voa], [0.16, fre, "out"], [0.44, pisa(sk, p(fre, {"y": -0.16}), PL, PR, Vector3(-0.7, 0, 0.7), Vector3(-0.95, 0, 0.1)), "io"], [0.85, par, "io"]])
	# subir nela: encolhe no ar, o pé acha a lâmina, ela afunda, ele dobra até embaixo e levanta com o empurrão
	var enc := pisa(sk, p(par, {"y": 0.16, "hip": Vector3(14, -46, 0), "spine": Vector3(18, 10, 0), "head": Vector3(10, 26, 0), "al": [Vector3(0.88, 0.10, 0.20), Vector3(0.62, 0.70, 0.20)], "ar": [Vector3(-0.88, 0.10, 0.20), Vector3(-0.62, 0.70, 0.20)]}), 0.24, -0.16, Vector3(-0.6, 0, 0.8), Vector3(-0.8, 0, 0.6), 0.34, 0.42)
	var tranco := pisa(sk, p(vel, {"y": -0.44, "spine": Vector3(34, 24, 0), "head": Vector3(-30, 24, 0)}), PL, PR, Vector3(-0.6, 0, 0.8), Vector3(-0.8, 0, 0.6))
	var sobe := pisa(sk, p(voa, {"y": -0.05}), PL, PR, Vector3(-0.75, 0, 0.7), Vector3(-0.9, 0, 0.35))
	_add(sk, "esp_monta", [[0.0, enc], [0.17, enc], [0.27, tranco, "out"], [0.40, tranco], [0.66, sobe, "io"], [0.92, voa, "io"]])


# ponta por alvo, em metros a partir do chão do corpo: tornozelo ou punho vai até lá e o joelho ou cotovelo aponta para onde se manda
static func perna_em(sk: Skeleton3D, d: Dictionary, sd: String, alvo: Vector3, joelho: Vector3) -> void:
	var hip := _e(d["hip"])
	var pel := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
	var th := sk.get_bone_global_rest(sk.find_bone("thigh_" + sd)).origin
	var kn := sk.get_bone_global_rest(sk.find_bone("calf_" + sd)).origin
	var fo := sk.get_bone_global_rest(sk.find_bone("foot_" + sd)).origin
	var l1 := th.distance_to(kn)
	var l2 := kn.distance_to(fo)
	var to := alvo - (pel + Vector3(0, d["y"], 0) + hip * (th - pel))
	var n := clampf(to.length(), 0.2, (l1 + l2) * 0.985)
	var u := to.normalized()
	var sv := (joelho - u * joelho.dot(u)).normalized()
	var c := acos(clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0))
	var up := u * cos(c) + sv * sin(c)
	d["l" + sd] = [hip.inverse() * up, hip.inverse() * (u * n - up * l1).normalized()]


static func braco_em(sk: Skeleton3D, d: Dictionary, sd: String, alvo: Vector3, cotovelo: Vector3) -> void:
	var sg := 1.0 if sd == "l" else -1.0
	var hip := _e(d["hip"])
	var chest := hip * _e(d["spine"])
	var ua := Vector3(sg * 0.3, -0.6, 0.6)
	for it in 4:
		var at := sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
		var last := at
		var rot := hip
		at.y += d["y"]
		for k in 3:
			var o := sk.get_bone_global_rest(sk.find_bone("spine_0%d" % (k + 1))).origin
			at += rot * (o - last)
			last = o
			rot = hip * _e((d["spine"] as Vector3) * (k + 1) / 3.0)
		var co := sk.get_bone_global_rest(sk.find_bone("clavicle_" + sd)).origin
		at += chest * (co - last)
		at += chest * Basis(Vector3.BACK, sg * clampf(ua.y + 0.35, -0.2, 1.2) * 0.32) * Basis(Vector3.UP, -sg * clampf(ua.z, -0.8, 1.0) * 0.26) * (sk.get_bone_global_rest(sk.find_bone("upperarm_" + sd)).origin - co)
		var l1 := 0.251
		var l2 := 0.2436
		var to := alvo - at
		var n := clampf(to.length(), 0.12, (l1 + l2) * 0.985)
		var u := to.normalized()
		var sv := (cotovelo - u * cotovelo.dot(u)).normalized()
		var a := acos(clampf((l1 * l1 + n * n - l2 * l2) / (2.0 * l1 * n), -1.0, 1.0))
		var up := u * cos(a) + sv * sin(a)
		ua = chest.inverse() * up
		d["a" + sd] = [ua, chest.inverse() * ((at + u * n) - (at + up * l1)).normalized()]


# quatro patas: [y, inclinação do quadril, coluna, pé esq (y,z), pé dir, mão esq, mão dir]
static func _bicho(sk: Skeleton3D, y: float, q: float, col: float, pl: Vector2, pr: Vector2, ml: Vector2, mr: Vector2, gira := 0.0, fl := 28.0) -> Dictionary:
	var d := {"air": true, "pes": true, "fist": 0.30, "y": y, "hip": Vector3(q, gira, 0), "spine": Vector3(col, -gira * 1.6, 0), "head": Vector3(-clampf((q + col) * 0.80, -20.0, 66.0), gira * 0.6, 0), "fl": fl, "fr": fl}
	perna_em(sk, d, "l", Vector3(0.13, pl.x, pl.y), Vector3(0.30, 0.25, 1))
	perna_em(sk, d, "r", Vector3(-0.13, pr.x, pr.y), Vector3(-0.30, 0.25, 1))
	braco_em(sk, d, "l", Vector3(0.17, ml.x, ml.y), Vector3(0.55, 0.25, -1))
	braco_em(sk, d, "r", Vector3(-0.17, mr.x, mr.y), Vector3(-0.55, 0.25, -1))
	return d


# CRISTALINO: quem voa são as asas de gelo; o corpo só se entrega ao vento. Peito aberto, ombro para trás, perna solta.
static func _cristalino(sk: Skeleton3D) -> void:
	var par := {"air": true, "fist": 0.12, "y": 0.0, "hip": Vector3(8, -6, 0), "spine": Vector3(-10, 4, 0), "head": Vector3(2, 0, 0),
		"al": [Vector3(0.72, -0.68, -0.14), Vector3(0.50, -0.80, 0.34)], "ar": [Vector3(-0.72, -0.68, -0.14), Vector3(-0.50, -0.80, 0.34)],
		"ll": [Vector3(0.08, -0.90, 0.42), Vector3(0.02, -0.92, -0.38)], "lr": [Vector3(-0.08, -0.99, 0.04), Vector3(-0.03, -0.96, -0.26)], "fl": 34.0, "fr": 40.0}
	var par2 := p(par, {"y": 0.09, "hip": Vector3(5, -6, 0), "spine": Vector3(-14, 4, 0), "head": Vector3(6, 0, 0), "al": [Vector3(0.80, -0.58, -0.18), Vector3(0.62, -0.74, 0.24)], "ar": [Vector3(-0.80, -0.58, -0.18), Vector3(-0.62, -0.74, 0.24)],
		"ll": [Vector3(0.08, -0.93, 0.34), Vector3(0.02, -0.90, -0.44)]})
	_add(sk, "cri_par", [[0.0, par], [0.8, par2, "io"], [1.6, par, "io"]], true)
	var voa := p(par, {"y": 0.0, "hip": Vector3(66, 0, 0), "spine": Vector3(-20, 0, 0), "head": Vector3(-34, 0, 0),
		"al": [Vector3(0.66, -0.66, -0.36), Vector3(0.40, -0.84, -0.30)], "ar": [Vector3(-0.66, -0.66, -0.36), Vector3(-0.40, -0.84, -0.30)],
		"ll": [Vector3(0.07, -0.99, -0.02), Vector3(0.03, -0.97, -0.20)], "lr": [Vector3(-0.07, -0.98, -0.12), Vector3(-0.03, -0.94, -0.34)], "fl": 44.0, "fr": 46.0})
	var voa2 := p(voa, {"y": 0.05, "hip": Vector3(63, 0, 1.5), "spine": Vector3(-23, 0, -1.5), "lr": [Vector3(-0.07, -0.99, -0.04), Vector3(-0.03, -0.97, -0.24)], "ll": [Vector3(0.07, -0.98, -0.10), Vector3(0.03, -0.95, -0.30)]})
	_add(sk, "cri_voa", [[0.0, voa], [1.1, voa2, "io"], [2.2, voa, "io"]], true)
	var vel := p(voa, {"hip": Vector3(82, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-48, 0, 0), "al": [Vector3(0.24, -0.93, -0.28), Vector3(0.10, -0.98, -0.14)], "ar": [Vector3(-0.24, -0.93, -0.28), Vector3(-0.10, -0.98, -0.14)],
		"ll": [Vector3(0.05, -1.0, -0.02), Vector3(0.0, -0.99, -0.08)], "lr": [Vector3(-0.05, -1.0, -0.04), Vector3(0.0, -0.99, -0.12)], "fl": 54.0, "fr": 54.0})
	_add(sk, "cri_vel", [[0.0, vel], [0.35, p(vel, {"hip": Vector3(83, 0, 1.2)}), "io"], [0.7, vel, "io"]], true)
	var fre := p(par, {"hip": Vector3(-26, 0, 0), "spine": Vector3(10, 0, 0), "head": Vector3(14, 0, 0), "al": [Vector3(0.86, -0.20, 0.46), Vector3(0.62, 0.20, 0.76)], "ar": [Vector3(-0.86, -0.20, 0.46), Vector3(-0.62, 0.20, 0.76)],
		"ll": [Vector3(0.12, -0.72, 0.68), Vector3(0.05, -0.95, 0.10)], "lr": [Vector3(-0.12, -0.84, 0.52), Vector3(-0.05, -0.97, -0.10)]})
	_add(sk, "cri_freia", [[0.0, voa], [0.20, fre, "out"], [0.50, fre], [1.0, par, "io"]])
	# encolhe com os braços cruzados; quando abre, o gelo rasga as costas
	var enc := {"y": -0.36, "fist": 0.6, "hip": Vector3(28, 0, 0), "spine": Vector3(30, 0, 0), "head": Vector3(20, 0, 0), "al": [Vector3(0.10, -0.60, 0.80), Vector3(-0.86, 0.34, 0.36)], "ar": [Vector3(-0.10, -0.60, 0.80), Vector3(0.86, 0.34, 0.36)],
		"ll": [Vector3(0.24, -0.46, 0.86), Vector3(0.05, -0.86, -0.50)], "lr": [Vector3(-0.24, -0.46, 0.86), Vector3(-0.05, -0.86, -0.50)]}
	var abre := p(par, {"hip": Vector3(-6, 0, 0), "spine": Vector3(-20, 0, 0), "head": Vector3(-14, 0, 0), "fist": 0.05, "al": [Vector3(0.90, 0.05, -0.42), Vector3(0.84, 0.36, -0.40)], "ar": [Vector3(-0.90, 0.05, -0.42), Vector3(-0.84, 0.36, -0.40)]})
	_add(sk, "cri_sobe", [[0.0, enc], [0.26, p(enc, {"y": -0.42}), "out"], [0.40, abre, "out"], [0.58, abre], [0.90, par, "io"]])


# ABISSAL: o ar para ele é água. A onda nasce no peito, passa pelo quadril e morre no pé, sempre atrasada
static func _abissal(sk: Skeleton3D) -> void:
	for g in [["abi_voa", 1.5, 1.0, 72.0], ["abi_vel", 0.82, 1.25, 80.0]]:
		var ch := []
		for i in 13:
			var a := TAU * i / 12.0
			var k: float = g[2]
			var om := sin(a - 0.5) * 0.42 * k          # ombro: a nadadeira de raia sobe e desce
			var an := sin(a - 1.35) * 0.62 * k         # e a mão chega depois
			var tr := 0.0 if g[0] == "abi_voa" else 0.55
			var br := Vector3(1.0 - tr * 0.45, om - tr * 0.55, -0.10 - tr * 0.3)
			var mb := Vector3(1.0 - tr * 0.55, an - tr * 0.6, -0.22 - tr * 0.3)
			# na conta do peito deitado, "para cima" do mundo são as costas: -z
			var q := func(v: Vector3, s: float) -> Vector3: return Vector3(v.x * s, -0.25 - tr * 0.6 + v.z * 0.4, -v.y)
			ch.append([g[1] * i / 12.0, {"air": true, "fist": 0.0, "y": 0.045 * sin(a), "hip": Vector3(float(g[3]) + sin(a - 1.0) * 11.0 * k, 0, 0), "spine": Vector3(-10.0 + sin(a + 0.3) * 13.0 * k, 0, 0), "head": Vector3(-46.0 - sin(a + 0.8) * 7.0, 0, 0),
				"al": [q.call(br, 1.0), q.call(mb, 1.0)], "ar": [q.call(br, -1.0), q.call(mb, -1.0)],
				"ll": [Vector3(0.05, -0.97, sin(a - 1.9) * 0.26 * k), Vector3(0.02, -0.95, -0.16 + sin(a - 2.6) * 0.34 * k)], "lr": [Vector3(-0.05, -0.97, sin(a - 1.9) * 0.26 * k), Vector3(-0.02, -0.95, -0.16 + sin(a - 2.6) * 0.34 * k)], "fl": 50.0 + sin(a - 3.2) * 16.0, "fr": 50.0 + sin(a - 3.2) * 16.0}, "lin"])
		_add(sk, g[0], ch, true)
	# parado: rema de leve com as mãos espalmadas, pernas em tesoura mole
	var pc := []
	for i in 13:
		var a := TAU * i / 12.0
		var ab := 0.62 + 0.30 * sin(a)
		var fr := 0.30 + 0.34 * cos(a)
		pc.append([2.4 * i / 12.0, {"air": true, "fist": 0.0, "y": 0.05 * sin(a + 1.2), "hip": Vector3(12.0 + 3.0 * sin(a), 0, 0), "spine": Vector3(2.0 - 4.0 * sin(a), 0, 0), "head": Vector3(-10, 0, 0),
			"al": [Vector3(ab, -0.66, fr * 0.6), Vector3(ab * 1.1, -0.30, fr)], "ar": [Vector3(-ab, -0.66, fr * 0.6), Vector3(-ab * 1.1, -0.30, fr)], "pl": 40.0 * cos(a), "pr": 40.0 * cos(a),
			"ll": [Vector3(0.10, -0.93, 0.18 + 0.26 * sin(a)), Vector3(0.03, -0.94, -0.26 + 0.22 * sin(a - 0.9))], "lr": [Vector3(-0.10, -0.93, 0.18 - 0.26 * sin(a)), Vector3(-0.03, -0.94, -0.26 - 0.22 * sin(a - 0.9))], "fl": 40.0, "fr": 40.0}, "lin"])
	_add(sk, "abi_par", pc, true)
	var g0: Dictionary = pc[0][1]
	var fre := p(g0, {"hip": Vector3(-24, 0, 0), "spine": Vector3(20, 0, 0), "head": Vector3(4, 0, 0), "al": [Vector3(0.74, -0.10, 0.66), Vector3(0.90, 0.30, 0.30)], "ar": [Vector3(-0.74, -0.10, 0.66), Vector3(-0.90, 0.30, 0.30)],
		"ll": [Vector3(0.12, -0.66, 0.74), Vector3(0.04, -0.98, 0.10)], "lr": [Vector3(-0.12, -0.66, 0.74), Vector3(-0.04, -0.98, 0.10)]})
	_add(sk, "abi_freia", [[0.0, g0], [0.22, fre, "out"], [0.50, fre], [1.0, g0, "io"]])
	# mergulha para cima: encolhe, junta as mãos em cima da cabeça e a perna bate uma vez só
	var enc := {"y": -0.40, "fist": 0.0, "hip": Vector3(34, 0, 0), "spine": Vector3(24, 0, 0), "head": Vector3(-20, 0, 0), "al": [Vector3(0.34, -0.80, -0.50), Vector3(0.20, -0.92, -0.34)], "ar": [Vector3(-0.34, -0.80, -0.50), Vector3(-0.20, -0.92, -0.34)],
		"ll": [Vector3(0.16, -0.40, 0.90), Vector3(0.04, -0.84, -0.54)], "lr": [Vector3(-0.16, -0.40, 0.90), Vector3(-0.04, -0.84, -0.54)]}
	var seta := p(g0, {"y": 0.0, "hip": Vector3(-4, 0, 0), "spine": Vector3(-10, 0, 0), "head": Vector3(-18, 0, 0), "al": [Vector3(0.16, 0.98, 0.10), Vector3(-0.10, 0.99, 0.04)], "ar": [Vector3(-0.16, 0.98, 0.10), Vector3(0.10, 0.99, 0.04)],
		"ll": [Vector3(0.03, -1.0, -0.06), Vector3(0.0, -0.98, -0.18)], "lr": [Vector3(-0.03, -1.0, -0.06), Vector3(0.0, -0.98, -0.18)], "fl": 55.0, "fr": 55.0})
	_add(sk, "abi_sobe", [[0.0, enc], [0.22, p(enc, {"y": -0.46}), "out"], [0.36, seta, "out"], [0.62, p(seta, {"hip": Vector3(6, 0, 0), "spine": Vector3(-18, 0, 0)}), "io"], [0.95, g0, "io"]])


# ASTRAL: não faz esforço nenhum. Senta no ar, e o céu leva
static func _astral(sk: Skeleton3D, med: Dictionary) -> void:
	var par := p(med, {"air": true, "y": 0.0})
	_add(sk, "ast_par", [[0.0, par], [1.9, p(par, {"y": 0.07, "spine": Vector3(-3, 0, 0), "head": Vector3(4, 5, 2)}), "io"], [3.8, par, "io"]], true)
	# andando: um joelho recolhido, a outra perna solta, uma mão no joelho e a outra aberta atrás
	var voa := {"air": true, "fist": 0.12, "y": 0.0, "hip": Vector3(16, -8, 0), "spine": Vector3(6, 6, 0), "head": Vector3(-16, 2, 0),
		"al": [Vector3(0.30, -0.70, 0.62), Vector3(-0.10, -0.24, 0.96)], "ar": [Vector3(-0.70, -0.64, -0.34), Vector3(-0.62, -0.74, 0.10)],
		"ll": [Vector3(0.22, -0.10, 0.97), Vector3(-0.30, -0.93, -0.18)], "lr": [Vector3(-0.20, -0.24, 0.95), Vector3(0.24, -0.92, -0.32)], "fl": 34.0, "fr": 40.0}
	_add(sk, "ast_voa", [[0.0, voa], [1.5, p(voa, {"y": 0.06, "hip": Vector3(12, -8, 2), "lr": [Vector3(-0.20, -0.30, 0.93), Vector3(0.22, -0.88, -0.42)], "head": Vector3(-12, 4, 2)}), "io"], [3.0, voa, "io"]], true)
	# depressa: recostado de lado, como quem dorme numa rede, olhando para a frente
	var vel := {"air": true, "fist": 0.10, "y": 0.0, "hip": Vector3(44, -16, 0), "spine": Vector3(10, 8, 0), "head": Vector3(-40, 6, 0),
		"al": [Vector3(0.40, -0.84, 0.36), Vector3(-0.30, -0.60, 0.74)], "ar": [Vector3(-0.40, -0.90, -0.20), Vector3(-0.16, -0.98, -0.10)],
		"ll": [Vector3(0.20, -0.40, 0.89), Vector3(-0.22, -0.92, -0.32)], "lr": [Vector3(-0.18, -0.54, 0.82), Vector3(0.18, -0.90, -0.40)], "fl": 44.0, "fr": 48.0}
	_add(sk, "ast_vel", [[0.0, vel], [0.7, p(vel, {"y": 0.03, "hip": Vector3(42, -14, 2)}), "io"], [1.4, vel, "io"]], true)
	var fre := p(par, {"hip": Vector3(-14, 0, 0), "spine": Vector3(-4, 0, 0), "head": Vector3(12, 0, 0), "al": [Vector3(0.70, -0.30, 0.64), Vector3(0.34, 0.60, 0.72)], "ar": [Vector3(-0.60, -0.76, 0.24), Vector3(-0.30, -0.70, 0.64)]})
	_add(sk, "ast_freia", [[0.0, voa], [0.24, fre, "out"], [0.60, fre], [1.2, par, "io"]])
	# de pé, fecha os olhos, abre as mãos e o chão desiste dele; no ar dobra as pernas
	var pe := {"y": 0.0, "fist": 0.1, "hip": Vector3(0, 0, 0), "spine": Vector3(-6, 0, 0), "head": Vector3(-16, 0, 0), "al": [Vector3(0.46, -0.88, 0.10), Vector3(0.40, -0.82, 0.42)], "ar": [Vector3(-0.46, -0.88, 0.10), Vector3(-0.40, -0.82, 0.42)],
		"ll": [Vector3(0.08, -0.99, 0.04), Vector3(0.02, -0.99, -0.08)], "lr": [Vector3(-0.08, -0.99, 0.04), Vector3(-0.02, -0.99, -0.08)]}
	var solto := p(pe, {"air": true, "fl": 40.0, "fr": 40.0, "ll": [Vector3(0.10, -0.94, 0.30), Vector3(0.02, -0.94, -0.32)], "lr": [Vector3(-0.08, -0.98, 0.12), Vector3(-0.02, -0.95, -0.30)]})
	_add(sk, "ast_sobe", [[0.0, pe], [0.30, p(pe, {"head": Vector3(-22, 0, 0)}), "io"], [0.55, solto, "io"], [1.05, par, "io"]])


# AUTÔMATO: corda, engrenagem e fogo. Não flutua: se segura no próprio jato, corrigindo aos trancos
static func _automato(sk: Skeleton3D) -> void:
	var par := {"air": true, "fist": 0.0, "y": 0.0, "hip": Vector3(2, 0, 0), "spine": Vector3(0, 0, 0), "head": Vector3(-2, 0, 0),
		"al": [Vector3(0.52, -0.86, 0.0), Vector3(0.46, -0.88, 0.10)], "ar": [Vector3(-0.52, -0.86, 0.0), Vector3(-0.46, -0.88, 0.10)],
		"ll": [Vector3(0.12, -0.99, 0.06), Vector3(0.06, -1.0, -0.04)], "lr": [Vector3(-0.12, -0.99, 0.06), Vector3(-0.06, -1.0, -0.04)], "fl": 44.0, "fr": 44.0}
	var t1 := p(par, {"y": 0.022, "hip": Vector3(4, 0, 2.5), "spine": Vector3(-2, 0, -2), "al": [Vector3(0.60, -0.80, 0.02), Vector3(0.54, -0.83, 0.10)]})
	var t2 := p(par, {"y": -0.012, "hip": Vector3(0, 0, -2.5), "spine": Vector3(1, 0, 2), "ar": [Vector3(-0.62, -0.78, 0.02), Vector3(-0.56, -0.82, 0.10)], "head": Vector3(-2, 9, 0)})
	# tranco curto, espera, tranco curto: máquina corrige e para
	_add(sk, "aut_par", [[0.0, par], [0.16, t1, "out"], [0.62, t1], [0.78, t2, "out"], [1.30, t2], [1.44, par, "out"], [1.90, par]], true)
	var voa := p(par, {"hip": Vector3(56, 0, 0), "spine": Vector3(0, 0, 0), "head": Vector3(-48, 0, 0), "al": [Vector3(0.40, -0.91, -0.06), Vector3(0.40, -0.91, -0.06)], "ar": [Vector3(-0.40, -0.91, -0.06), Vector3(-0.40, -0.91, -0.06)],
		"ll": [Vector3(0.10, -0.99, 0.0), Vector3(0.05, -1.0, -0.02)], "lr": [Vector3(-0.10, -0.99, 0.0), Vector3(-0.05, -1.0, -0.02)]})
	_add(sk, "aut_voa", [[0.0, voa], [0.12, p(voa, {"hip": Vector3(57, 0, 1.6), "y": 0.01}), "out"], [0.70, p(voa, {"hip": Vector3(57, 0, 1.6)})], [0.82, p(voa, {"hip": Vector3(55, 0, -1.6), "y": -0.01}), "out"], [1.40, voa]], true)
	var vel := p(voa, {"fist": 1.0, "hip": Vector3(82, 0, 0), "head": Vector3(-70, 0, 0), "al": [Vector3(0.14, -0.99, -0.02), Vector3(0.08, -1.0, 0.0)], "ar": [Vector3(-0.14, -0.99, -0.02), Vector3(-0.08, -1.0, 0.0)], "ll": [Vector3(0.05, -1.0, 0.0), Vector3(0.02, -1.0, 0.0)], "lr": [Vector3(-0.05, -1.0, 0.0), Vector3(-0.02, -1.0, 0.0)], "fl": 58.0, "fr": 58.0})
	_add(sk, "aut_vel", [[0.0, vel], [0.05, p(vel, {"y": 0.008}), "lin"], [0.10, vel, "lin"], [0.16, p(vel, {"y": -0.007, "hip": Vector3(82, 0, 0.8)}), "lin"], [0.22, vel, "lin"]], true)
	# vira os pés para a frente e freia no jato
	var fre := p(par, {"hip": Vector3(-40, 0, 0), "spine": Vector3(22, 0, 0), "head": Vector3(16, 0, 0), "al": [Vector3(0.56, -0.50, 0.66), Vector3(0.40, -0.30, 0.87)], "ar": [Vector3(-0.56, -0.50, 0.66), Vector3(-0.40, -0.30, 0.87)], "ll": [Vector3(0.14, -0.96, 0.22), Vector3(0.08, -0.99, 0.10)], "lr": [Vector3(-0.14, -0.96, 0.22), Vector3(-0.08, -0.99, 0.10)], "fl": 6.0, "fr": 6.0})
	_add(sk, "aut_freia", [[0.0, voa], [0.16, fre, "out"], [0.52, fre], [0.80, par, "io"]])
	# trava os joelhos, dobra o tronco, o cano abre nas costas, acende e empurra
	var arma := {"y": -0.20, "fist": 0.3, "hip": Vector3(20, 0, 0), "spine": Vector3(22, 0, 0), "head": Vector3(-20, 0, 0), "al": [Vector3(0.52, -0.80, -0.26), Vector3(0.40, -0.90, -0.10)], "ar": [Vector3(-0.52, -0.80, -0.26), Vector3(-0.40, -0.90, -0.10)],
		"ll": [Vector3(0.22, -0.76, 0.60), Vector3(0.05, -0.92, -0.36)], "lr": [Vector3(-0.22, -0.76, 0.60), Vector3(-0.05, -0.92, -0.36)]}
	_add(sk, "aut_sobe", [[0.0, arma], [0.10, arma, "out"], [0.34, p(arma, {"y": -0.24}), "lin"], [0.44, par, "out"], [0.95, par]])


# ESPADA NA MÃO. O corte nasce no pé de trás, sobe pelo quadril e só no fim chega à lâmina: por isso ela sai atrasada e passa do alvo.
# [quadril, coluna, olhar, mão direita, para onde a lâmina aponta, pernas]
static func _lamina(sk: Skeleton3D) -> void:
	var fr := [Vector3(0.24, -0.84, 0.50), Vector3(0.05, -0.98, -0.16)]
	var tr := [Vector3(-0.27, -0.88, -0.32), Vector3(-0.12, -0.80, -0.58)]
	var fr_l := [Vector3(0.22, -0.58, 0.80), Vector3(0.03, -0.99, -0.10)]       # passo fundo
	var tr_l := [Vector3(-0.24, -0.72, -0.64), Vector3(-0.12, -0.66, -0.74)]
	var g0 := p(GUARD, {"fist": 1.0})
	var f := func(hip: Vector3, sp: Vector3, olha: Vector3, mao: Vector3, lam: Vector3, ll: Array, lr: Array, duas := true, solta := Vector3(0.36, 1.12, 0.16)) -> Dictionary:
		var L := lam.normalized()
		var esq := mao - L * 0.125 if duas else solta
		var d := {}
		for vez in (4 if duas else 1):
			d = fight(sk, g0, hip, sp, olha, esq, Vector3(0.75, -0.9, -0.15), mao, Vector3(-0.8, -0.9, -0.15), ll, lr)
			# as duas palmas no mesmo cabo: o punho esquerdo recua até a mão dele fechar logo atrás da direita
			var peito := _e(hip) * _e(sp)
			var fw := []
			for q in ["r", "l"]:
				var F: Vector3 = (peito * (d["a" + q][1] as Vector3)).normalized()
				var w := F - L * F.dot(L)
				fw.append((w if w.length() > 0.12 else Vector3.DOWN - L * Vector3.DOWN.dot(L) + w * 4.0).normalized())
			var cabo: Vector3 = mao + fw[0] * 0.082 - L.cross(-fw[0]) * 0.030
			if duas:
				esq = cabo - L * 0.105 - fw[1] * 0.082 + L.cross(fw[1]) * 0.030
		d["lam"] = L
		d["duas"] = duas
		return d
	var g: Dictionary = f.call(Vector3(6, -22, 0), Vector3(8, -8, 0), Vector3(3, -2, 0), Vector3(-0.07, 1.06, 0.36), Vector3(0.10, 0.62, 0.78), fr, tr)
	var g2: Dictionary = f.call(Vector3(6, -22, 0), Vector3(10, -8, 1), Vector3(3, -2, 0), Vector3(-0.07, 1.04, 0.355), Vector3(0.13, 0.60, 0.79), fr, tr)
	_add(sk, "lam_idle", [[0.0, g], [1.25, g2, "io"], [2.5, g, "io"]], true)
	var blk: Dictionary = f.call(Vector3(8, -28, 0), Vector3(12, -10, 0), Vector3(6, -4, 0), Vector3(-0.20, 1.20, 0.36), Vector3(0.62, 0.78, 0.10), fr, tr, false)
	var bl2 := p(blk, {})
	bl2 = f.call(Vector3(8, -28, 0), Vector3(13, -10, 0), Vector3(6, -4, 0), Vector3(-0.20, 1.19, 0.35), Vector3(0.62, 0.78, 0.09), fr, tr, false)
	_add(sk, "lam_block", [[0.0, blk], [0.6, bl2, "io"], [1.2, blk, "io"]], true)
	var corte := func(n: String, tm: Array, arma: Dictionary, bate: Dictionary, passa: Dictionary, volta: Dictionary) -> void:
		times[n] = [tm[0], tm[1], tm[2], tm[4]]
		_add(sk, n, [[0.0, g], [tm[0] * 0.8, arma, "io"], [tm[0], arma], [tm[1], bate, "acel"], [tm[2], passa, "out"], [tm[3], passa], [lerpf(tm[3], tm[4], 0.5), volta, "io"], [tm[4], g, "io"]])
	# 1: do ombro direito ao quadril esquerdo
	var a1: Dictionary = f.call(Vector3(2, -44, 0), Vector3(-6, -24, 4), Vector3(4, -8, 0), Vector3(-0.27, 1.56, 0.02), Vector3(-0.30, 0.70, -0.65), fr, tr)
	var b1: Dictionary = f.call(Vector3(10, 4, 0), Vector3(12, 14, 0), Vector3(8, 0, 0), Vector3(-0.02, 1.22, 0.46), Vector3(0.12, 0.30, 0.95), fr_l, tr)
	var c1: Dictionary = f.call(Vector3(14, 28, 0), Vector3(18, 26, -4), Vector3(8, 6, 0), Vector3(0.30, 0.90, 0.24), Vector3(0.80, -0.50, 0.10), fr_l, tr)
	corte.call("lam_1", [0.20, 0.29, 0.38, 0.46, 0.84], a1, b1, c1, c1)
	# 2: volta de revés, na altura do peito
	var a2: Dictionary = f.call(Vector3(8, 36, 0), Vector3(8, 28, 0), Vector3(4, 4, 0), Vector3(0.28, 1.18, 0.16), Vector3(0.72, 0.18, -0.66), fr, tr)
	var b2: Dictionary = f.call(Vector3(8, 0, 0), Vector3(8, 0, 0), Vector3(4, 0, 0), Vector3(-0.02, 1.28, 0.47), Vector3(0.05, 0.10, 0.99), fr, tr)
	var c2: Dictionary = f.call(Vector3(4, -40, 0), Vector3(4, -32, 3), Vector3(4, -6, 0), Vector3(-0.50, 1.32, 0.10), Vector3(-0.84, 0.16, -0.40), fr, tr, false)
	corte.call("lam_2", [0.18, 0.27, 0.36, 0.44, 0.82], a2, b2, c2, c2)
	# 3: de baixo para cima, as pernas empurram
	var a3: Dictionary = f.call(Vector3(18, -46, 0), Vector3(18, -24, 0), Vector3(-2, -8, 0), Vector3(-0.32, 0.84, 0.02), Vector3(-0.42, -0.52, -0.62), fr_l, tr_l)
	var b3: Dictionary = f.call(Vector3(6, -4, 0), Vector3(6, 4, 0), Vector3(2, 0, 0), Vector3(-0.05, 1.16, 0.48), Vector3(-0.02, 0.18, 0.98), fr, tr)
	var c3: Dictionary = f.call(Vector3(-6, 24, 0), Vector3(-12, 22, -4), Vector3(-6, 4, 0), Vector3(0.20, 1.68, 0.24), Vector3(0.48, 0.84, -0.26), fr, tr)
	corte.call("lam_3", [0.24, 0.34, 0.44, 0.54, 0.95], a3, b3, c3, c3)
	# 4: giro inteiro. A lâmina vai aberta e o corpo roda por dentro dela
	var a4: Dictionary = f.call(Vector3(10, -56, 0), Vector3(10, -30, 0), Vector3(2, -10, 0), Vector3(-0.44, 1.10, -0.02), Vector3(-0.72, 0.06, -0.69), fr_l, tr)
	var m4: Dictionary = f.call(Vector3(8, 0, 0), Vector3(8, -8, 0), Vector3(2, 14, 0), Vector3(-0.40, 1.16, 0.34), Vector3(-0.76, 0.02, 0.64), fr_l, tr)
	times["lam_4"] = [0.24, 0.36, 0.62, 1.12]
	_add(sk, "lam_4", [[0.0, g], [0.19, a4, "io"], [0.24, a4], [0.36, p(m4, {"giro": 50.0}), "acel"], [0.44, p(m4, {"giro": 150.0}), "lin"], [0.52, p(m4, {"giro": 250.0}), "lin"], [0.62, p(m4, {"giro": 345.0}), "out"], [0.74, p(m4, {"giro": 360.0}), "io"], [1.12, g, "io"]])
	# 5: de cima, com o peso todo
	var a5: Dictionary = f.call(Vector3(-10, -10, 0), Vector3(-14, -4, 0), Vector3(-4, 0, 0), Vector3(-0.05, 1.80, 0.06), Vector3(0.0, 0.46, -0.89), fr, tr)
	var b5: Dictionary = f.call(Vector3(14, -4, 0), Vector3(16, 0, 0), Vector3(8, 0, 0), Vector3(-0.03, 1.26, 0.48), Vector3(0.0, 0.40, 0.92), fr_l, tr)
	var c5: Dictionary = f.call(Vector3(26, 0, 0), Vector3(30, 0, 0), Vector3(12, 0, 0), Vector3(-0.03, 0.74, 0.44), Vector3(0.0, -0.36, 0.93), fr_l, tr_l)
	corte.call("lam_5", [0.36, 0.47, 0.54, 0.72, 1.22], a5, b5, c5, c5)
	# 6: estocada
	var a6: Dictionary = f.call(Vector3(6, -52, 0), Vector3(6, -28, 0), Vector3(2, -10, 0), Vector3(-0.32, 1.18, -0.06), Vector3(0.30, 0.04, 0.95), fr, tr)
	var b6: Dictionary = f.call(Vector3(16, 8, 0), Vector3(12, 22, 0), Vector3(4, 0, 0), Vector3(-0.08, 1.26, 0.60), Vector3(0.10, 0.02, 0.99), fr_l, tr_l, false)
	corte.call("lam_6", [0.28, 0.38, 0.42, 0.60, 1.06], a6, b6, b6, b6)
	_nanquim(sk, f, fr, tr, fr_l, tr_l)
	_lamina_anda(sk, f, fr, tr)
	_lamina_golpes(sk, f, fr, tr, fr_l, tr_l)
	load("res://scripts/estilos.gd").monta(sk, f, fr, tr, fr_l, tr_l)
	load("res://scripts/formas_poses.gd").monta(sk)
	_dentro(sk, g0, fr, tr, fr_l, tr_l)
	# saca: a mão vai ao ombro, puxa por cima e assenta na guarda
	var s1: Dictionary = p(g, {})
	s1 = fight(sk, g0, Vector3(2, -30, 0), Vector3(-2, -18, 4), Vector3(4, -6, 0), Vector3(0.24, 1.12, 0.30), Vector3(0.75, -0.9, -0.1), Vector3(-0.20, 1.60, -0.10), Vector3(-0.9, 0.4, 0.1), fr, tr)
	var s2: Dictionary = f.call(Vector3(6, -20, 0), Vector3(6, -8, 0), Vector3(4, -2, 0), Vector3(-0.26, 1.56, 0.20), Vector3(-0.10, 0.95, 0.10), fr, tr, false)
	_add(sk, "lam_saca", [[0.0, g], [0.12, s1, "out"], [0.17, s1], [0.30, s2, "io"], [0.46, g, "io"]])
	# guarda: o mesmo caminho de volta, sem pressa. A mão fica um instante no cabo até a lâmina assentar
	_add(sk, "lam_guarda", [[0.0, g], [0.14, s2, "io"], [0.26, s1, "io"], [0.38, s1], [0.52, s1]])


# NANQUIM, a lâmina pesada. Quem manda é o peso: o corpo recua para juntar, SEGURA, o quadril vira primeiro e a lâmina só vem depois,
# passa do alvo arrastando o tronco, e o pé precisa de tempo para achar o chão de novo. Cada golpe começa onde o anterior parou.
# MUNDO DE DENTRO: junta as mãos; puxa a cerca do chão; racha com um machado que não está na mão, está no céu
static func _dentro(sk: Skeleton3D, g0: Dictionary, fr: Array, tr: Array, fr_l: Array, tr_l: Array) -> void:
	var el := Vector3(0.75, -0.9, -0.15)
	var er := Vector3(-0.8, -0.9, -0.15)
	var pe_l := [Vector3(0.10, -0.98, 0.10), Vector3(0.05, -0.99, -0.06)]
	var pe_r := [Vector3(-0.10, -0.98, 0.0), Vector3(-0.05, -0.99, -0.10)]
	var ab := p(g0, {"fist": 0.0})
	var a := fight(sk, ab, Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(2, 0, 0), Vector3(0.24, 1.0, 0.18), el, Vector3(-0.24, 1.0, 0.18), er, pe_l, pe_r)
	var b := fight(sk, ab, Vector3(2, 0, 0), Vector3(8, 0, 0), Vector3(16, 0, 0), Vector3(0.05, 1.25, 0.28), el, Vector3(-0.05, 1.25, 0.28), er, pe_l, pe_r)
	var c := fight(sk, ab, Vector3(5, 0, 0), Vector3(12, 0, 0), Vector3(20, 0, 0), Vector3(0.05, 1.22, 0.28), el, Vector3(-0.05, 1.06, 0.38), er, pe_l, pe_r)
	_add(sk, "mundo_abre", [[0.0, a], [0.40, b, "io"], [0.82, b], [1.14, c, "io"], [1.9, c], [6.0, c]])
	# trombo: o ombro vai para trás, o tronco gira com ele, a cabeça fica; um passo curto para não cair, e volta
	for sd in [1.0, -1.0]:
		var o0 := fight(sk, ab, Vector3(1, 0, 0), Vector3(3, 0, 0), Vector3(0, 0, 0), Vector3(0.27, 0.94, 0.08), el, Vector3(-0.27, 0.94, 0.08), er, pe_l, pe_r)
		var o1 := fight(sk, ab, Vector3(-3, -13 * sd, -3 * sd), Vector3(-6, -30 * sd, -7 * sd), Vector3(6, 24 * sd, 0), Vector3(0.36, 1.02, 0.14 if sd > 0.0 else -0.14), el, Vector3(-0.36, 1.02, 0.14 if sd < 0.0 else -0.14), er, fr if sd > 0.0 else pe_l, tr if sd > 0.0 else pe_r)
		var o2 := fight(sk, ab, Vector3(4, 8 * sd, 0), Vector3(9, 12 * sd, 2 * sd), Vector3(0, -10 * sd, 0), Vector3(0.28, 0.92, 0.10), el, Vector3(-0.28, 0.92, 0.10), er, pe_l, pe_r)
		_add(sk, "tromba_r" if sd > 0.0 else "tromba_l", [[0.0, o0], [0.09, o1, "out"], [0.20, o1], [0.52, o2, "io"], [1.05, o0, "io"]])
	# quase: o corpo quebra para trás e o queixo sobe; só os olhos acompanham o que passou
	var q0 := fight(sk, ab, Vector3(-6, -14, 0), Vector3(-10, -6, 0), Vector3(-6, 0, 0), Vector3(0.34, 0.98, 0.10), el, Vector3(-0.36, 1.00, 0.06), er, fr, tr)
	var q1 := fight(sk, ab, Vector3(-20, -18, 0), Vector3(-30, -8, 6), Vector3(-26, 6, 0), Vector3(0.46, 0.92, -0.02), el, Vector3(-0.50, 0.96, -0.10), er, fr_l, tr)
	_add(sk, "quase", [[0.0, q0], [0.035, q1, "out"], [0.40, q1]])
	# a mão raspa o chão e sobe: a cerca vem junto
	var g := fight(sk, g0, Vector3(6, -20, 0), Vector3(8, -8, 0), Vector3(2, 0, 0), Vector3(0.14, 1.25, 0.36), el, Vector3(-0.16, 1.18, 0.28), er, fr, tr)
	var e1 := fight(sk, ab, Vector3(26, -30, 0), Vector3(30, -14, 0), Vector3(-22, 10, 0), Vector3(0.34, 0.98, 0.10), el, Vector3(-0.36, 0.42, 0.26), er, fr_l, tr_l)
	var e2 := fight(sk, ab, Vector3(-2, 26, 0), Vector3(-8, 22, -4), Vector3(4, -8, 0), Vector3(0.36, 0.96, -0.12), el, Vector3(-0.10, 1.86, 0.44), er, fr, tr)
	_add(sk, "mundo_ergue", [[0.0, g], [0.16, e1, "io"], [0.21, e1], [0.32, e2, "acel"], [0.50, e2], [0.72, g, "io"]])
	# as duas mãos fechadas num cabo que não se vê: sobem atrás da cabeça e descem até o joelho
	var r1 := fight(sk, g0, Vector3(-8, 0, 0), Vector3(-20, 0, 0), Vector3(-4, 0, 0), Vector3(0.05, 1.86, -0.10), Vector3(0.8, 0.2, 0.1), Vector3(-0.05, 1.92, -0.04), Vector3(-0.8, 0.2, 0.1), fr, tr)
	var r2 := fight(sk, g0, Vector3(34, 0, 0), Vector3(38, 0, 0), Vector3(-26, 0, 0), Vector3(0.05, 0.60, 0.50), el, Vector3(-0.05, 0.66, 0.56), er, fr_l, tr_l)
	_add(sk, "mundo_racha", [[0.0, g], [0.30, r1, "io"], [0.46, r1], [0.62, r2, "acel"], [0.95, r2], [1.25, g, "io"]])


static func _nanquim(sk: Skeleton3D, f: Callable, fr: Array, tr: Array, fr_l: Array, tr_l: Array) -> void:
	var fundo := [Vector3(0.24, -0.42, 0.88), Vector3(0.02, -0.99, -0.14)]       # joelho da frente quase em ângulo reto
	var atras := [Vector3(-0.22, -0.62, -0.75), Vector3(-0.10, -0.52, -0.85)]
	var senta := [Vector3(-0.30, -0.70, 0.30), Vector3(-0.16, -0.86, -0.48)]     # peso no pé de trás
	var leve := [Vector3(0.20, -0.86, 0.46), Vector3(0.06, -0.96, -0.02)]
	# guarda dela: de lado, a lâmina baixa e escondida atrás do quadril. Quem está na frente não vê o tamanho
	var g: Dictionary = f.call(Vector3(8, -40, 0), Vector3(10, -12, 0), Vector3(4, 0, 0), Vector3(-0.27, 0.88, 0.05), Vector3(-0.34, -0.44, -0.83), fr, tr)
	var g2: Dictionary = f.call(Vector3(8, -40, 0), Vector3(12.5, -12, 0.6), Vector3(4, 0, 0), Vector3(-0.27, 0.865, 0.045), Vector3(-0.345, -0.455, -0.82), fr, tr)
	_add(sk, "lam_nidle", [[0.0, g], [1.5, g2, "io"], [3.0, g, "io"]], true)
	# 1: sobe de trás para o ombro e desce atravessando tudo
	var a1: Dictionary = f.call(Vector3(-3, -58, 0), Vector3(-8, -30, 6), Vector3(4, -4, 0), Vector3(-0.31, 1.52, -0.08), Vector3(-0.22, 0.52, -0.82), leve, senta)
	var l1: Dictionary = f.call(Vector3(9, -16, 0), Vector3(2, -34, 6), Vector3(6, -2, 0), Vector3(-0.30, 1.56, 0.06), Vector3(-0.42, 0.70, -0.58), fr_l, tr)
	var b1: Dictionary = f.call(Vector3(14, 12, 0), Vector3(16, 8, 0), Vector3(8, 0, 0), Vector3(-0.02, 1.20, 0.49), Vector3(0.10, 0.18, 0.98), fr_l, tr_l)
	var c1: Dictionary = f.call(Vector3(20, 38, 0), Vector3(26, 26, -6), Vector3(8, 6, 0), Vector3(0.33, 0.78, 0.20), Vector3(0.80, -0.46, -0.38), fundo, tr_l)
	var x1: Dictionary = f.call(Vector3(22, 44, 0), Vector3(29, 30, -7), Vector3(9, 6, 0), Vector3(0.36, 0.78, 0.12), Vector3(0.66, -0.36, -0.66), fundo, tr_l)
	times["lam_n1"] = [0.46, 0.65, 0.73, 1.42]
	_add(sk, "lam_n1", [[0.0, g], [0.34, a1, "io"], [0.46, a1], [0.54, l1, "io"], [0.61, b1, "acel"], [0.70, c1, "out"], [0.82, x1, "out"], [1.02, c1, "io"], [1.42, g, "io"]])
	# 2: do quadril esquerdo, rasgando para cima
	var a2: Dictionary = f.call(Vector3(18, 52, 0), Vector3(22, 34, -6), Vector3(4, 0, 0), Vector3(0.33, 0.84, 0.08), Vector3(0.58, -0.24, -0.78), fr_l, tr)
	var l2: Dictionary = f.call(Vector3(12, 14, 0), Vector3(18, 34, -4), Vector3(3, 0, 0), Vector3(0.31, 0.92, 0.18), Vector3(0.82, -0.20, -0.52), fr_l, tr)
	var b2: Dictionary = f.call(Vector3(6, -8, 0), Vector3(6, 0, 0), Vector3(2, 0, 0), Vector3(0.0, 1.22, 0.50), Vector3(0.04, 0.14, 0.99), fr, tr)
	var c2: Dictionary = f.call(Vector3(-4, -42, 0), Vector3(-9, -30, 5), Vector3(-2, -4, 0), Vector3(-0.36, 1.62, 0.12), Vector3(-0.72, 0.62, -0.32), leve, tr)
	var x2: Dictionary = f.call(Vector3(-6, -48, 0), Vector3(-12, -34, 6), Vector3(-2, -4, 0), Vector3(-0.38, 1.64, 0.02), Vector3(-0.62, 0.44, -0.65), leve, senta)
	times["lam_n2"] = [0.34, 0.53, 0.61, 1.28]
	_add(sk, "lam_n2", [[0.0, c1], [0.25, a2, "io"], [0.34, a2], [0.42, l2, "io"], [0.48, b2, "acel"], [0.57, c2, "out"], [0.69, x2, "out"], [0.88, c2, "io"], [1.28, g, "io"]])
	# 3: a lâmina sobe inteira, o mundo espera, e ela desce com ele por cima
	var a3: Dictionary = f.call(Vector3(-9, -14, 0), Vector3(-18, -4, 0), Vector3(-2, 0, 0), Vector3(-0.05, 1.86, -0.02), Vector3(0.02, 0.10, -0.99), leve, tr)
	var l3: Dictionary = f.call(Vector3(12, -6, 0), Vector3(-6, -4, 0), Vector3(4, 0, 0), Vector3(-0.04, 1.84, 0.12), Vector3(0.0, 0.62, -0.78), fr_l, tr)
	var b3: Dictionary = f.call(Vector3(22, -2, 0), Vector3(20, 0, 0), Vector3(10, 0, 0), Vector3(-0.03, 1.14, 0.54), Vector3(0.0, 0.16, 0.98), fundo, tr_l)
	var c3: Dictionary = f.call(Vector3(32, 0, 0), Vector3(36, 0, 0), Vector3(16, 0, 0), Vector3(-0.03, 0.60, 0.50), Vector3(0.0, -0.30, 0.95), fundo, atras)
	var r3: Dictionary = f.call(Vector3(20, -14, 0), Vector3(22, -8, 0), Vector3(6, 0, 0), Vector3(-0.16, 0.80, 0.34), Vector3(-0.16, -0.42, 0.89), fr_l, tr)
	times["lam_n3"] = [0.54, 0.76, 0.81, 1.86]
	_add(sk, "lam_n3", [[0.0, c2], [0.34, a3, "io"], [0.54, a3], [0.62, l3, "io"], [0.68, b3, "acel"], [0.74, c3, "out"], [1.12, c3], [1.42, r3, "io"], [1.86, g, "io"]])
	# CARGA: a lâmina volta para o quadril esquerdo e o corpo se fecha em cima dela
	var q: Dictionary = f.call(Vector3(20, 34, 0), Vector3(20, 26, 0), Vector3(-2, -2, 0), Vector3(0.17, 0.86, 0.22), Vector3(0.50, -0.20, -0.84), fr_l, tr_l, false, Vector3(0.27, 0.86, 0.10))
	var q1: Dictionary = f.call(Vector3(25, 40, 0), Vector3(25, 30, 0), Vector3(-3, -2, 0), Vector3(0.18, 0.83, 0.19), Vector3(0.48, -0.17, -0.86), fundo, tr_l, false, Vector3(0.28, 0.83, 0.08))
	var q2: Dictionary = f.call(Vector3(25.6, 40.6, 0), Vector3(26.5, 30.6, 0), Vector3(-3, -2, 0), Vector3(0.18, 0.824, 0.185), Vector3(0.48, -0.165, -0.862), fundo, tr_l, false, Vector3(0.28, 0.824, 0.075))
	_add(sk, "lam_ncarga", [[0.0, g], [0.30, q, "io"], [0.55, q1, "out"]])
	_add(sk, "lam_nsegura", [[0.0, q1], [0.7, q2, "io"], [1.4, q1, "io"]], true)
	# SOLTA: sai de uma vez, para, e só depois a lâmina volta para casa
	var lz: Dictionary = f.call(Vector3(16, 6, 0), Vector3(22, 32, 0), Vector3(2, 0, 0), Vector3(0.14, 0.94, 0.30), Vector3(0.74, -0.10, -0.66), fundo, tr_l, false, Vector3(0.30, 0.90, 0.02))
	var bz: Dictionary = f.call(Vector3(12, -14, 0), Vector3(10, -4, 0), Vector3(3, 0, 0), Vector3(-0.10, 1.20, 0.54), Vector3(0.06, 0.06, 0.99), fundo, tr_l, false, Vector3(0.40, 0.98, -0.10))
	var cz: Dictionary = f.call(Vector3(10, -46, 0), Vector3(6, -36, 4), Vector3(2, 0, 0), Vector3(-0.60, 1.34, 0.02), Vector3(-0.90, 0.22, -0.38), fundo, tr_l, false, Vector3(0.42, 0.98, -0.16))
	var xz: Dictionary = f.call(Vector3(10, -50, 0), Vector3(5, -39, 5), Vector3(2, 0, 0), Vector3(-0.60, 1.38, -0.06), Vector3(-0.82, 0.27, -0.50), fundo, tr_l, false, Vector3(0.42, 0.97, -0.17))
	var dz: Dictionary = f.call(Vector3(4, 14, 0), Vector3(4, 12, 0), Vector3(12, -4, 0), Vector3(0.12, 1.02, 0.28), Vector3(0.60, 0.10, -0.79), leve, tr, false, Vector3(0.26, 0.92, 0.12))
	var ez: Dictionary = f.call(Vector3(3, 10, 0), Vector3(3, 8, 0), Vector3(14, -2, 0), Vector3(0.15, 0.94, 0.20), Vector3(0.48, -0.30, -0.82), leve, tr, false, Vector3(0.26, 0.92, 0.10))
	times["lam_nsolta"] = [0.07, 0.13, 0.20, 2.55]      # a bainha fecha em 1.79: é o CLIQUE da costura
	_add(sk, "lam_nsolta", [[0.0, q1], [0.07, lz, "io"], [0.13, bz, "acel"], [0.20, cz, "out"], [0.32, xz, "out"], [1.30, xz], [1.64, dz, "io"], [1.79, ez, "out"], [2.10, ez], [2.55, g, "io"]])


# ANDAR E CORRER COM ELA NA MÃO. São só peito e braços (as pernas são as da passada, no mesmo pé); quem lê é `Fighter.porta`.
# A leve vai baixa, ao lado do quadril, ponta para trás, e o outro braço rema por dois. A pesada pede as duas mãos no cabo,
# o peito vira para ela e a ponta quase risca o chão. Devagar, a pesada descansa no ombro.
# fase 0 = pé esquerdo na frente
static func _lamina_anda(sk: Skeleton3D, f: Callable, fr: Array, tr: Array) -> void:
	for tipo in ["corre", "anda", "fuga", "pcorre", "panda", "pfuga"]:
		var N := 8 if tipo in ["pcorre", "pfuga"] else 12
		var ks: Array = []
		for i in N + 1:
			var a := TAU * i / N
			var s := cos(a - 0.12)            # 1 = pé esquerdo na frente: o braço direito vem, o esquerdo vai
			var s2 := cos(a - 0.55)           # a mão chega depois do ombro, a ponta depois da mão
			var s3 := cos(a - 1.05)
			var b2 := cos(2.0 * a - 1.2)      # o peso caindo a cada pisada
			var b3 := cos(2.0 * a - 2.0)
			var d: Dictionary
			match tipo:
				"corre":
					d = f.call(Vector3(9, 0, 0), Vector3(7 + 3.0 * b2, -15 + 13 * s, -3.0 * s2), Vector3(2, 0, 0), Vector3(-0.37, 0.90 - 0.020 * b2, -0.10 + 0.075 * s2), Vector3(-0.17 - 0.05 * s3, -0.27 - 0.07 * b3, -0.94), fr, tr, false,
						Vector3(lerpf(0.10, 0.33, s * 0.5 + 0.5), lerpf(1.24, 0.98, s2 * 0.5 + 0.5), lerpf(0.36, -0.20, s * 0.5 + 0.5)))
				"anda":
					d = f.call(Vector3(2, 0, 0), Vector3(2, -4 + 6 * s, 0), Vector3(1, 0, 0), Vector3(-0.31, 0.84 - 0.006 * b2, 0.03 + 0.05 * s2), Vector3(-0.22, -0.55 - 0.03 * s3, 0.80), fr, tr, false,
						Vector3(0.29, 0.90 + 0.02 * absf(s2), 0.02 - 0.15 * s2))
				"fuga":
					# na última velocidade o braço vai com o vento, e a lâmina vira um leme
					d = f.call(Vector3(14, 0, 0), Vector3(8 + 1.5 * b2, -20 + 4 * s, 0), Vector3(2, 0, 0), Vector3(-0.38, 1.00 - 0.012 * b2, -0.26 + 0.02 * s2), Vector3(-0.22 - 0.02 * s3, 0.02 - 0.03 * b3, -0.97), fr, tr, false,
						Vector3(0.36, 1.02 - 0.012 * b3, -0.26 - 0.02 * s2))
				"pcorre":
					d = f.call(Vector3(9, 0, 0), Vector3(12 + 4.0 * b2, -36 + 7 * s, 3 - 2.0 * s2), Vector3(2, 0, 0), Vector3(-0.27, 0.87 - 0.032 * b3, 0.03 + 0.045 * s2), Vector3(-0.30 - 0.05 * s3, -0.50 - 0.06 * b3, -0.81), fr, tr)
				"pfuga":
					d = f.call(Vector3(14, 0, 0), Vector3(12 + 2.0 * b2, -38 + 3 * s, 3), Vector3(2, 0, 0), Vector3(-0.28, 0.92 - 0.018 * b3, 0.0 + 0.02 * s2), Vector3(-0.32 - 0.03 * s3, -0.40 - 0.03 * b3, -0.86), fr, tr)
				"panda":
					# descansa no ombro; a cada passo ela bate de leve na clavícula
					d = f.call(Vector3(2, 0, 0), Vector3(1, -6 + 5 * s, 2), Vector3(1, 0, 0), Vector3(-0.27, 1.395 - 0.010 * b3, 0.19), Vector3(-0.06, 0.37 + 0.014 * b3, -0.93), fr, tr, false,
						Vector3(0.29, 0.90 + 0.02 * absf(s2), 0.02 - 0.15 * s2))
			ks.append([1.0 * i / N, d, "lin"])
		_add(sk, "lam_" + tipo, ks, true)
	# no ar: abre para o equilíbrio, a lâmina fica para trás
	var ar: Dictionary = f.call(Vector3(6, 0, 0), Vector3(4, -14, 4), Vector3(4, 0, 0), Vector3(-0.44, 1.12, -0.10), Vector3(-0.46, 0.02, -0.88), fr, tr, false, Vector3(0.46, 1.24, 0.10))
	var ar2: Dictionary = f.call(Vector3(6, 0, 0), Vector3(6, -12, 3), Vector3(4, 0, 0), Vector3(-0.44, 1.15, -0.09), Vector3(-0.44, 0.08, -0.88), fr, tr, false, Vector3(0.46, 1.28, 0.08))
	_add(sk, "lam_ar", [[0.0, ar], [0.4, ar2, "io"], [0.8, ar, "io"]], true)
	var pa: Dictionary = f.call(Vector3(6, 0, 0), Vector3(6, -30, 3), Vector3(4, 0, 0), Vector3(-0.25, 1.04, 0.04), Vector3(-0.34, 0.12, -0.93), fr, tr)
	var pa2: Dictionary = f.call(Vector3(6, 0, 0), Vector3(8, -30, 3), Vector3(4, 0, 0), Vector3(-0.25, 1.06, 0.05), Vector3(-0.33, 0.20, -0.92), fr, tr)
	_add(sk, "lam_par", [[0.0, pa], [0.5, pa2, "io"], [1.0, pa, "io"]], true)


# GOLPES DE BOTÃO PRÓPRIO: corte correndo, estocada da pesada, mergulho
static func _lamina_golpes(sk: Skeleton3D, f: Callable, fr: Array, tr: Array, fr_l: Array, tr_l: Array) -> void:
	var fundo := [Vector3(0.24, -0.34, 0.92), Vector3(0.03, -0.99, -0.14)]
	var atras := [Vector3(-0.22, -0.60, -0.77), Vector3(-0.10, -0.50, -0.86)]
	# CORTE CORRENDO (leve): sai de onde ela já estava, atrás do quadril. Passa pelo outro deslizando, e só olha depois
	var r0: Dictionary = f.call(Vector3(12, -16, 0), Vector3(10, -18, 0), Vector3(3, 0, 0), Vector3(-0.36, 0.90, -0.10), Vector3(-0.18, -0.28, -0.94), fr, tr, false, Vector3(0.20, 1.16, 0.26))
	var ra: Dictionary = f.call(Vector3(18, -44, 0), Vector3(16, -30, 0), Vector3(3, 0, 0), Vector3(-0.40, 0.88, -0.20), Vector3(-0.44, -0.20, -0.87), fr_l, tr_l, false, Vector3(0.12, 1.18, 0.32))
	var rl: Dictionary = f.call(Vector3(18, -14, 0), Vector3(16, -28, 0), Vector3(4, 0, 0), Vector3(-0.42, 0.96, 0.12), Vector3(-0.90, -0.14, -0.41), fundo, tr_l, false, Vector3(0.24, 1.08, 0.18))
	var rb: Dictionary = f.call(Vector3(16, 10, 0), Vector3(14, 6, 0), Vector3(4, 0, 0), Vector3(-0.10, 1.14, 0.53), Vector3(-0.10, 0.10, 0.99), fundo, atras, false, Vector3(0.38, 1.00, -0.04))
	var rc: Dictionary = f.call(Vector3(12, 34, 0), Vector3(8, 34, -4), Vector3(3, 4, 0), Vector3(0.36, 1.40, 0.20), Vector3(0.84, 0.46, -0.28), fundo, atras, false, Vector3(0.40, 0.98, -0.18))
	var rx: Dictionary = f.call(Vector3(14, 38, 0), Vector3(8, 38, -5), Vector3(4, 4, 0), Vector3(0.36, 1.44, 0.10), Vector3(0.62, 0.52, -0.59), fundo, atras, false, Vector3(0.40, 0.98, -0.20))
	var rv: Dictionary = f.call(Vector3(6, -4, 0), Vector3(8, 6, 0), Vector3(3, 0, 0), Vector3(-0.10, 1.10, 0.36), Vector3(0.30, 0.10, 0.95), fr_l, tr, false, Vector3(0.36, 1.06, 0.06))
	var g: Dictionary = f.call(Vector3(6, -22, 0), Vector3(8, -8, 0), Vector3(3, -2, 0), Vector3(-0.07, 1.06, 0.36), Vector3(0.10, 0.62, 0.78), fr, tr)
	times["lam_r"] = [0.17, 0.30, 0.37, 1.16]
	_add(sk, "lam_r", [[0.0, r0], [0.12, ra, "io"], [0.17, ra], [0.23, rl, "io"], [0.28, rb, "acel"], [0.35, rc, "out"], [0.46, rx, "out"], [0.72, rx], [0.94, rv, "io"], [1.16, g, "io"]])
	# CORTE CORRENDO (pesada): a ponta que vinha arrastando rasga o chão e sobe com terra e tudo
	var gn: Dictionary = f.call(Vector3(8, -40, 0), Vector3(10, -12, 0), Vector3(4, 0, 0), Vector3(-0.27, 0.88, 0.05), Vector3(-0.34, -0.44, -0.83), fr, tr)
	var pa: Dictionary = f.call(Vector3(24, -48, 0), Vector3(26, -28, 0), Vector3(0, 0, 0), Vector3(-0.30, 0.74, -0.04), Vector3(-0.34, -0.36, -0.87), fr_l, tr_l)
	var pl: Dictionary = f.call(Vector3(22, -14, 0), Vector3(26, -26, 0), Vector3(2, 0, 0), Vector3(-0.28, 0.72, 0.14), Vector3(-0.46, -0.66, -0.59), fundo, tr_l)
	var pb: Dictionary = f.call(Vector3(12, 4, 0), Vector3(10, 4, 0), Vector3(2, 0, 0), Vector3(-0.05, 1.02, 0.54), Vector3(-0.05, -0.08, 0.99), fundo, tr_l)
	var pc: Dictionary = f.call(Vector3(-6, 20, 0), Vector3(-14, 18, -4), Vector3(-6, 2, 0), Vector3(0.12, 1.72, 0.26), Vector3(0.26, 0.92, -0.30), fr, tr)
	var px: Dictionary = f.call(Vector3(-9, 24, 0), Vector3(-18, 22, -5), Vector3(-8, 2, 0), Vector3(0.14, 1.78, 0.12), Vector3(0.26, 0.62, -0.74), fr, tr)
	times["lam_rp"] = [0.26, 0.43, 0.51, 1.56]
	_add(sk, "lam_rp", [[0.0, gn], [0.18, pa, "io"], [0.26, pa], [0.34, pl, "io"], [0.40, pb, "acel"], [0.49, pc, "out"], [0.62, px, "out"], [0.96, px], [1.56, gn, "io"]])
	# ESTOCADA DA PESADA: as duas mãos, o corpo inteiro atrás da ponta
	var ea: Dictionary = f.call(Vector3(8, -58, 0), Vector3(12, -28, 0), Vector3(2, -4, 0), Vector3(-0.26, 1.10, 0.00), Vector3(0.24, 0.02, 0.97), fr, tr_l)
	var eb: Dictionary = f.call(Vector3(20, -6, 0), Vector3(16, 6, 0), Vector3(5, 0, 0), Vector3(-0.05, 1.18, 0.55), Vector3(0.02, 0.02, 1.0), fundo, atras)
	var ex: Dictionary = f.call(Vector3(23, -4, 0), Vector3(20, 8, 0), Vector3(6, 0, 0), Vector3(-0.05, 1.14, 0.54), Vector3(0.02, -0.03, 1.0), fundo, atras)
	times["lam_n6"] = [0.42, 0.55, 0.61, 1.52]
	_add(sk, "lam_n6", [[0.0, gn], [0.30, ea, "io"], [0.42, ea], [0.54, eb, "acel"], [0.64, ex, "out"], [0.92, ex], [1.52, gn, "io"]])
	# MERGULHO: vira no ar com ela em cima da cabeça, desce, crava, e puxa de volta
	var enc := [Vector3(0.20, -0.44, 0.88), Vector3(0.06, -0.86, -0.50)]
	var enc_r := [Vector3(-0.22, -0.66, 0.40), Vector3(-0.10, -0.70, -0.70)]
	var ma: Dictionary = p(f.call(Vector3(-8, 0, 0), Vector3(-20, 0, 0), Vector3(16, 0, 0), Vector3(-0.05, 1.82, -0.02), Vector3(0.0, 0.20, -0.98), enc, enc_r), {"air": true, "y": 0.0})
	var md: Dictionary = p(f.call(Vector3(16, 0, 0), Vector3(8, 0, 0), Vector3(22, 0, 0), Vector3(-0.04, 1.46, 0.44), Vector3(0.0, -0.62, 0.78), enc, enc_r), {"air": true, "y": 0.0})
	var md2: Dictionary = p(f.call(Vector3(17, 0, 0), Vector3(9, 0, 1), Vector3(22, 0, 0), Vector3(-0.04, 1.44, 0.44), Vector3(0.0, -0.64, 0.77), enc, enc_r), {"air": true, "y": 0.0})
	_add(sk, "lam_mergulha", [[0.0, ma], [0.10, ma], [0.22, md, "acel"], [0.6, md2, "io"], [1.0, md, "io"]])
	var mc: Dictionary = f.call(Vector3(30, 0, 0), Vector3(32, 0, 0), Vector3(14, 0, 0), Vector3(-0.03, 0.66, 0.46), Vector3(0.0, -0.52, 0.85), fundo, atras)
	var mt: Dictionary = f.call(Vector3(22, -10, 0), Vector3(22, -6, 0), Vector3(4, 0, 0), Vector3(-0.08, 0.86, 0.40), Vector3(0.0, -0.20, 0.98), fr_l, tr_l)
	_add(sk, "lam_crava", [[0.0, mc], [0.05, p(mc, {"y": -0.40}), "out"], [0.34, mc, "io"], [0.58, mt, "io"], [0.95, g, "io"]])


# FERINO: não flutua. Corre em cima do ar, de quatro, e só continua no alto porque continua batendo a pata
static func _ferino(sk: Skeleton3D) -> void:
	# [y, quadril, coluna, pé esq y z, pé dir y z, mão esq y z, mão dir y z, gira, ponta do pé]
	for g in [["fer_voa", 0.56, 0.86, 0.0], ["fer_vel", 0.42, 1.12, 0.03]]:
		var a: float = g[2]
		var so: float = g[3]
		var ks := [[0.0, -0.30 + so, 74, 34, 0.24, 0.16 * a, 0.20, 0.06 * a, 0.20, 0.16, 0.24, 0.05, 2, 10],
			[0.20, -0.40, 72, 14, 0.10, 0.20 * a, 0.12, 0.02, 0.42, 0.72, 0.34, 0.58, 4, 6],
			[0.44, -0.27 + so, 80, -14, 0.36, -0.74 * a, 0.26, -0.90 * a, 0.44, 0.98, 0.36, 0.92, -2, 52],
			[0.64, -0.33, 86, -4, 0.62, -0.62 * a, 0.54, -0.74 * a, 0.06, 0.78, 0.10, 0.62, -4, 44],
			[0.82, -0.34, 82, 18, 0.44, -0.16, 0.36, -0.28, 0.10, 0.30, 0.06, 0.18, 0, 24]]
		var ch := []
		for i in 17:
			var u := fmod(i / 16.0, 1.0)
			var j := 0
			while j < 4 and u >= ks[j + 1][0]:
				j += 1
			var t0: float = ks[j][0]
			var t1: float = ks[(j + 1) % 5][0] + (1.0 if j == 4 else 0.0)
			var w := (u - t0) / (t1 - t0)
			var v := []
			for c in range(1, 14):
				v.append(cubic_interpolate(float(ks[j][c]), float(ks[(j + 1) % 5][c]), float(ks[(j + 4) % 5][c]), float(ks[(j + 2) % 5][c]), w))
			ch.append([g[1] * i / 16.0, _bicho(sk, v[0], v[1], v[2], Vector2(v[3], v[4]), Vector2(v[5], v[6]), Vector2(v[7], v[8]), Vector2(v[9], v[10]), v[11], v[12]), "lin"])
		_add(sk, g[0], ch, true)
	# parado ele não consegue: pisoteia o ar, uma pata de cada vez, e o corpo sobe e desce
	var pa := []
	for i in 4:
		var b := [0.05, 0.05, 0.05, 0.05]
		b[[0, 3, 1, 2][i]] = 0.30
		pa.append(_bicho(sk, -0.44 + 0.05 * (i % 2), 58, 14, Vector2(b[0], -0.10), Vector2(b[1], 0.06), Vector2(b[2], 0.50), Vector2(b[3], 0.42), [4.0, -4.0, -3.0, 3.0][i], 8.0))
	_add(sk, "fer_par", [[0.0, pa[0]], [0.17, pa[1], "io"], [0.34, pa[2], "io"], [0.51, pa[3], "io"], [0.68, pa[0], "io"]], true)
	# freia cravando as quatro
	var fr := _bicho(sk, -0.46, 40, 26, Vector2(0.07, 0.46), Vector2(0.07, 0.30), Vector2(0.06, 0.78), Vector2(0.06, 0.66), 0.0, -8.0)
	_add(sk, "fer_freia", [[0.0, pa[1]], [0.12, fr, "out"], [0.45, p(fr, {"y": -0.43})], [0.80, pa[0], "io"]])
	# salto: agacha como gato, estica inteiro, e a primeira patada já é no ar
	var mola_ := _bicho(sk, -0.60, 52, 34, Vector2(0.08, 0.06), Vector2(0.08, -0.04), Vector2(0.06, 0.54), Vector2(0.06, 0.46), 0.0, 4.0)
	var lanca := _bicho(sk, -0.05, 40, -16, Vector2(0.12, -0.50), Vector2(0.10, -0.62), Vector2(1.30, 0.62), Vector2(1.24, 0.70), 3.0, 56.0)
	var enrola := _bicho(sk, -0.26, 70, 34, Vector2(0.30, 0.14), Vector2(0.24, 0.02), Vector2(0.44, 0.56), Vector2(0.40, 0.46), 2.0, 10.0)
	_add(sk, "fer_salta", [[0.0, mola_], [0.20, mola_, "out"], [0.34, lanca, "out"], [0.52, lanca], [0.74, enrola, "io"], [0.86, pa[0], "io"]])


# ROCHOSO: arranca um pedaço do chão e fica em cima. Pesado: base larga, joelho dobrado, o corpo manda na pedra
static func _rochoso(sk: Skeleton3D) -> void:
	var pe := func(d: Dictionary, fz: float) -> Dictionary:
		perna_em(sk, d, "l", Vector3(0.27, 0.095, 0.08 + fz), Vector3(0.45, 0, 1))
		perna_em(sk, d, "r", Vector3(-0.27, 0.095, -0.08 + fz), Vector3(-0.45, 0, 1))
		d["chapa"] = [16.0, -16.0]
		return d
	var par: Dictionary = pe.call({"air": true, "fist": 1.0, "y": -0.09, "hip": Vector3(4, 0, 0), "spine": Vector3(4, 0, 0), "head": Vector3(-6, 0, 0),
		"al": [Vector3(0.44, -0.88, 0.10), Vector3(0.18, -0.90, 0.38)], "ar": [Vector3(-0.44, -0.88, 0.10), Vector3(-0.18, -0.90, 0.38)]}, 0.0)
	var par2: Dictionary = pe.call(p(par, {"y": -0.105, "spine": Vector3(1, 0, 0), "head": Vector3(-3, 0, 0), "al": [Vector3(0.48, -0.86, 0.08), Vector3(0.22, -0.90, 0.36)], "ar": [Vector3(-0.48, -0.86, 0.08), Vector3(-0.22, -0.90, 0.36)]}), 0.0)
	_add(sk, "roc_par", [[0.0, par], [1.7, par2, "io"], [3.4, par, "io"]], true)
	var voa: Dictionary = pe.call(p(par, {"y": -0.20, "hip": Vector3(16, 0, 0), "spine": Vector3(14, 0, 0), "head": Vector3(-24, 0, 0),
		"al": [Vector3(0.62, -0.74, -0.10), Vector3(0.30, -0.74, 0.55)], "ar": [Vector3(-0.62, -0.74, -0.10), Vector3(-0.30, -0.74, 0.55)]}), -0.04)
	var voa2: Dictionary = pe.call(p(voa, {"y": -0.225, "spine": Vector3(16, 0, 1.5)}), -0.04)
	_add(sk, "roc_voa", [[0.0, voa], [0.9, voa2, "io"], [1.8, voa, "io"]], true)
	# rápido: abaixa, uma mão agarra a beira da pedra
	var vel: Dictionary = pe.call(p(par, {"fist": 0.55, "y": -0.47, "hip": Vector3(34, 10, 0), "spine": Vector3(34, 8, 0), "head": Vector3(-50, -14, 0), "ar": [Vector3(-0.74, -0.30, -0.60), Vector3(-0.60, -0.10, -0.80)]}), -0.10)
	braco_em(sk, vel, "l", Vector3(0.10, 0.08, 0.66), Vector3(0.8, 0.5, 0.0))
	var vel2 := p(vel, {"head": Vector3(-48, -14, 2)})
	_add(sk, "roc_vel", [[0.0, vel], [0.18, vel2, "io"], [0.40, vel, "io"]], true)
	var fre: Dictionary = pe.call(p(par, {"y": -0.30, "hip": Vector3(-14, 0, 0), "spine": Vector3(16, 0, 0), "head": Vector3(4, 0, 0),
		"al": [Vector3(0.80, -0.30, 0.45), Vector3(0.50, 0.10, 0.86)], "ar": [Vector3(-0.80, -0.30, 0.45), Vector3(-0.50, 0.10, 0.86)]}), 0.10)
	_add(sk, "roc_freia", [[0.0, voa], [0.20, fre, "out"], [0.55, fre], [1.1, par, "io"]])
	# pisão: levanta o joelho, desce com o corpo todo, a terra solta e empurra ele para cima
	var ergue: Dictionary = pe.call(p(par, {"y": -0.05, "hip": Vector3(-6, 0, 5), "spine": Vector3(-4, 0, -6), "head": Vector3(12, 0, 0), "al": [Vector3(0.70, -0.40, 0.55), Vector3(0.10, 0.60, 0.75)], "ar": [Vector3(-0.70, -0.40, 0.55), Vector3(-0.10, 0.60, 0.75)]}), 0.0)
	perna_em(sk, ergue, "r", Vector3(-0.24, 0.62, 0.34), Vector3(-0.35, 0.3, 1))
	var pisa_: Dictionary = pe.call(p(par, {"y": -0.42, "hip": Vector3(30, 0, 0), "spine": Vector3(26, 0, 0), "head": Vector3(-30, 0, 0), "al": [Vector3(0.66, -0.70, -0.25), Vector3(0.30, -0.95, 0.05)], "ar": [Vector3(-0.66, -0.70, -0.25), Vector3(-0.30, -0.95, 0.05)]}), 0.0)
	_add(sk, "roc_monta", [[0.0, par], [0.26, ergue, "io"], [0.34, ergue], [0.42, pisa_, "in"], [0.66, p(pisa_, {"y": -0.45})], [1.05, voa, "io"], [1.35, par, "io"]])


static func _asa() -> Dictionary:
	return {"y": 0.0, "fist": 0.18, "hip": Vector3(66, 0, 0), "spine": Vector3(-16, 0, 0), "head": Vector3(-36, 0, 0),
		"al": [Vector3(0.89, -0.34, -0.30), Vector3(0.79, -0.42, -0.42)], "ar": [Vector3(-0.89, -0.34, -0.30), Vector3(-0.79, -0.42, -0.42)],
		"ll": [Vector3(0.09, -0.99, 0.02), Vector3(0.04, -0.98, -0.16)], "lr": [Vector3(-0.09, -0.99, -0.04), Vector3(-0.04, -0.97, -0.24)], "fl": 30.0, "fr": 30.0}


# toda ação tem o seu movimento, e todo movimento tem a sua resposta: o corpo sente o que acabou de fazer
static func _acoes(sk: Skeleton3D) -> void:
	var stand := {"y": 0.0, "fist": 0.30, "hip": Vector3(0, 0, 3), "spine": Vector3(1, 0, -4), "head": Vector3(0, 0, 1),
		"al": [Vector3(0.24, -0.97, 0.0), Vector3(0.08, -0.97, 0.2)], "ar": [Vector3(-0.22, -0.97, -0.02), Vector3(-0.06, -0.97, 0.22)],
		"ll": [Vector3(0.05, -1.0, 0.02), Vector3(0.02, -1.0, -0.04)], "lr": [Vector3(-0.2, -0.97, 0.1), Vector3(-0.08, -0.98, -0.14)]}
	# um joelho quase no chão
	var kn := p(stand, {"hip": Vector3(16, 0, 0), "spine": Vector3(20, 0, 0), "head": Vector3(4, 0, 0),
		"al": [Vector3(0.24, -0.72, 0.64), Vector3(0.0, -0.40, 0.90)], "ar": [Vector3(-0.24, -0.72, 0.64), Vector3(0.0, -0.40, 0.90)],
		"ll": [Vector3(0.22, -0.10, 0.97), Vector3(0.05, -0.90, -0.42)], "lr": [Vector3(-0.18, -0.92, 0.36), Vector3(-0.06, 0.10, -0.99)]})
	# BAÚ: ajoelha, prende os dedos na tampa, força, ela cede, a luz sobe e ele se inclina para ver
	_add(sk, "abre", [[0.0, stand], [0.45, p(kn, {"spine": Vector3(30, 0, 0)}), "io"], [0.62, p(kn, {"spine": Vector3(36, 0, 0), "head": Vector3(10, 0, 0)}), "io"], [0.86, p(kn, {"spine": Vector3(33, 0, 2), "hip": Vector3(20, 0, 0)})],
		[1.10, p(kn, {"spine": Vector3(-4, 0, 0), "head": Vector3(-6, 0, 0), "al": [Vector3(0.30, 0.10, 0.95), Vector3(0.06, 0.50, 0.86)], "ar": [Vector3(-0.30, 0.10, 0.95), Vector3(-0.06, 0.50, 0.86)]}), "out"],
		[1.65, p(kn, {"spine": Vector3(26, 0, 0), "head": Vector3(14, 0, 6), "al": [Vector3(0.46, -0.86, 0.10), Vector3(0.10, -0.62, 0.76)], "ar": [Vector3(-0.30, -0.60, 0.74), Vector3(0.05, -0.50, 0.86)]}), "io"],
		[2.05, p(kn, {"spine": Vector3(24, 6, 0), "head": Vector3(12, -8, -4)}), "io"], [2.75, stand, "io"]])
	# FONTE e POÇO: ajoelha, junta as mãos em concha, bebe, solta o ar e enxuga a boca
	var bb := p(kn, {"spine": Vector3(8, 0, 0), "head": Vector3(-8, 0, 0)})
	_add(sk, "bebe", [[0.0, stand], [0.5, p(kn, {"spine": Vector3(32, 0, 0)}), "io"], [0.85, p(kn, {"spine": Vector3(35, 0, 0), "head": Vector3(8, 0, 0)}), "io"], [1.30, bb, "io"], [1.9, p(bb, {"head": Vector3(-20, 0, 0), "spine": Vector3(4, 0, 0)}), "io"], [2.3, p(bb, {"head": Vector3(6, 0, 0), "spine": Vector3(14, 0, 0)}), "io"], [2.7, p(bb, {"head": Vector3(-6, 14, 0), "spine": Vector3(2, 0, 0)}), "io"], [3.4, stand, "io"]])
	# descansando na fonte: sentado nos calcanhares, mãos nas coxas, o peito sobe e desce
	var ft := {"air": true, "y": -0.70, "fist": 0.15, "hip": Vector3(0, 0, 0), "spine": Vector3(4, 0, 0), "head": Vector3(8, 0, 0),
		"al": [Vector3(0.22, -0.86, 0.45), Vector3(-0.10, -0.42, 0.90)], "ar": [Vector3(-0.22, -0.86, 0.45), Vector3(0.10, -0.42, 0.90)],
		"ll": [Vector3(0.20, -0.24, 0.95), Vector3(0.02, -0.10, -0.99)], "lr": [Vector3(-0.20, -0.24, 0.95), Vector3(-0.02, -0.10, -0.99)]}
	_add(sk, "fonte", [[0.0, ft], [1.6, p(ft, {"spine": Vector3(-3, 0, 0), "head": Vector3(2, 0, 0)}), "io"], [3.2, ft, "io"], [4.6, p(ft, {"spine": Vector3(-3, 6, 0), "head": Vector3(-6, 16, 0)}), "io"], [6.2, ft, "io"]], true)
	# FOGO: palmas para o calor, esfrega as mãos, palmas de novo
	var aq := p(stand, {"hip": Vector3(6, 0, 0), "spine": Vector3(12, 0, 0), "head": Vector3(6, 0, 0), "al": [Vector3(0.26, -0.70, 0.66), Vector3(-0.06, 0.02, 1.0)], "ar": [Vector3(-0.26, -0.70, 0.66), Vector3(0.06, 0.02, 1.0)]})
	var esf := p(aq, {"spine": Vector3(16, 0, 0), "head": Vector3(12, 0, 0)})
	_add(sk, "aquece", [[0.0, stand], [0.5, aq, "io"], [1.5, p(aq, {"spine": Vector3(9, 0, 3)}), "io"], [1.9, esf, "io"], [2.9, p(esf, {"spine": Vector3(13, 0, -2)}), "io"], [3.3, aq, "io"], [4.2, p(aq, {"spine": Vector3(8, 0, 0), "head": Vector3(-2, 0, 0)}), "io"], [4.8, stand, "io"]])
	# PEGAR: agacha, a mão desce até o chão, traz para perto dos olhos, confere e guarda no cinto
	var olha := p(stand, {"spine": Vector3(4, 0, 0), "head": Vector3(18, -8, 4), "ar": [Vector3(-0.30, -0.84, 0.46), Vector3(0.20, 0.42, 0.88)]})
	_add(sk, "pega", [[0.0, stand], [0.5, p(kn, {"spine": Vector3(34, -10, 0), "ar": [Vector3(-0.10, -0.80, 0.58), Vector3(0.0, -0.98, 0.20)]}), "io"], [0.8, p(kn, {"spine": Vector3(36, -10, 0), "ar": [Vector3(-0.10, -0.80, 0.58), Vector3(0.0, -0.98, 0.20)]})], [1.4, olha, "io"], [2.1, p(olha, {"head": Vector3(14, 6, -5)}), "io"], [2.6, p(stand, {"spine": Vector3(2, -8, 0), "head": Vector3(6, -10, 0)}), "io"], [3.0, stand, "io"]])
	# ESPIAR: mãos nos joelhos, inclina a cabeça para um lado, para o outro, e endireita as costas
	var esp := p(stand, {"hip": Vector3(34, 0, 0), "spine": Vector3(14, 0, 0), "head": Vector3(-28, 0, 0), "al": [Vector3(0.40, -0.90, 0.16), Vector3(-0.10, -0.96, 0.22)], "ar": [Vector3(-0.40, -0.90, 0.16), Vector3(0.10, -0.96, 0.22)],
		"ll": [Vector3(0.14, -0.72, 0.68), Vector3(0.06, -0.96, 0.22)], "lr": [Vector3(-0.14, -0.72, 0.68), Vector3(-0.06, -0.96, 0.22)]})
	_add(sk, "espia", [[0.0, stand], [0.5, esp, "io"], [1.1, p(esp, {"head": Vector3(-26, 10, 16)}), "io"], [1.9, p(esp, {"head": Vector3(-26, -10, -16), "spine": Vector3(16, 0, 0)}), "io"], [2.5, p(stand, {"spine": Vector3(-10, 0, 0), "head": Vector3(-6, 0, 0)}), "io"], [3.0, stand, "io"]])
	# TOCAR: a mão vai devagar, encosta, espera responder e volta
	var tq := p(stand, {"hip": Vector3(3, 14, 0), "spine": Vector3(8, 12, 0), "head": Vector3(4, -18, 0), "ar": [Vector3(-0.10, -0.22, 0.97), Vector3(0.05, 0.12, 0.99)], "al": [Vector3(0.28, -0.95, -0.12), Vector3(0.10, -0.95, 0.28)]})
	_add(sk, "toca", [[0.0, stand], [0.45, p(tq, {"ar": [Vector3(-0.24, -0.55, 0.80), Vector3(0.05, 0.30, 0.95)]}), "io"], [0.7, tq, "io"], [1.3, p(tq, {"spine": Vector3(10, 13, 0)}), "io"], [1.5, p(tq, {"spine": Vector3(-3, 6, 0), "head": Vector3(-6, -10, 0), "ar": [Vector3(-0.36, -0.80, 0.48), Vector3(0.05, 0.20, 0.97)]}), "out"], [2.2, stand, "io"]])
	# SINO: arma o corpo inteiro, empurra com as duas mãos e o som faz ele se encolher
	var sn := p(stand, {"hip": Vector3(8, 0, 0), "spine": Vector3(14, 0, 0), "al": [Vector3(0.16, -0.10, 0.98), Vector3(0.02, 0.10, 0.99)], "ar": [Vector3(-0.16, -0.10, 0.98), Vector3(-0.02, 0.10, 0.99)], "ll": [Vector3(0.10, -0.84, 0.52), Vector3(0.05, -0.99, -0.10)], "lr": [Vector3(-0.14, -0.92, -0.34), Vector3(-0.06, -0.80, -0.60)]})
	_add(sk, "sino", [[0.0, stand], [0.35, p(sn, {"hip": Vector3(-8, 0, 0), "spine": Vector3(-6, 0, 0), "al": [Vector3(0.50, -0.80, -0.10), Vector3(-0.10, 0.50, 0.86)], "ar": [Vector3(-0.50, -0.80, -0.10), Vector3(0.10, 0.50, 0.86)]}), "io"], [0.50, sn, "out"], [0.70, sn],
		[1.0, p(stand, {"spine": Vector3(18, 0, 0), "head": Vector3(16, 0, 0), "al": [Vector3(0.80, 0.10, 0.30), Vector3(-0.60, 0.78, 0.10)], "ar": [Vector3(-0.80, 0.10, 0.30), Vector3(0.60, 0.78, 0.10)]}), "out"], [1.9, p(stand, {"spine": Vector3(16, 0, 2), "head": Vector3(14, 0, 6), "al": [Vector3(0.80, 0.10, 0.30), Vector3(-0.60, 0.78, 0.10)], "ar": [Vector3(-0.80, 0.10, 0.30), Vector3(0.60, 0.78, 0.10)]}), "io"], [2.6, stand, "io"]])
	# MURAL: o dedo corre as linhas e a cabeça vai junto
	var le := p(stand, {"spine": Vector3(5, 0, 0), "head": Vector3(-4, -8, 0), "ar": [Vector3(-0.34, -0.16, 0.92), Vector3(-0.02, 0.44, 0.90)]})
	var le2 := p(le, {"head": Vector3(-4, 12, 0), "ar": [Vector3(0.10, -0.16, 0.97), Vector3(0.24, 0.44, 0.86)]})
	_add(sk, "le", [[0.0, stand], [0.4, le, "io"], [1.1, le2, "io"], [1.4, p(le, {"head": Vector3(2, -8, 0)}), "io"], [2.1, p(le2, {"head": Vector3(2, 12, 0)}), "io"], [2.7, stand, "io"]])
	# PROVOCAR: abre a base, oferece a mão, chama com os quatro dedos duas vezes e inclina a cabeça com um sorriso torto
	var pv := p(stand, {"hip": Vector3(3, -24, 0), "spine": Vector3(2, -8, 0), "head": Vector3(6, 26, -7), "al": [Vector3(0.36, -0.86, -0.20), Vector3(0.05, -0.62, 0.70)], "ar": [Vector3(-0.20, -0.62, 0.74), Vector3(0.05, 0.10, 0.99)],
		"ll": [Vector3(0.20, -0.95, 0.22), Vector3(0.06, -0.98, -0.16)], "lr": [Vector3(-0.24, -0.95, -0.14), Vector3(-0.10, -0.96, -0.24)]})
	_add(sk, "provoca", [[0.0, stand], [0.45, pv, "io"], [0.80, p(pv, {"spine": Vector3(5, -10, 0), "head": Vector3(2, 26, -10)}), "io"], [1.15, p(pv, {"spine": Vector3(0, -6, 0), "head": Vector3(8, 26, -6)}), "io"], [1.55, p(pv, {"spine": Vector3(-5, -4, 0), "head": Vector3(-8, 24, -12)}), "io"],
		[2.00, p(pv, {"spine": Vector3(-4, -5, 0), "head": Vector3(-7, 24, -14)}), "io"], [2.55, p(stand, {"spine": Vector3(-2, -4, 0), "head": Vector3(-4, 16, -8)}), "io"], [3.1, stand, "io"]])
	# VITÓRIA: encolhe, salta com o punho no alto, cai amassando o joelho, puxa o punho no "é isso!", e ri sem graça com a mão na nuca
	var enc := p(stand, {"hip": Vector3(24, 0, 0), "spine": Vector3(20, 6, 0), "head": Vector3(-6, 0, 0), "fist": 0.9, "al": [Vector3(0.34, -0.82, -0.46), Vector3(0.10, -0.80, -0.20)], "ar": [Vector3(-0.34, -0.82, -0.46), Vector3(-0.05, -0.60, 0.60)],
		"ll": [Vector3(0.22, -0.72, 0.66), Vector3(0.06, -0.82, -0.56)], "lr": [Vector3(-0.22, -0.72, 0.66), Vector3(-0.06, -0.82, -0.56)]})
	var alto := p(stand, {"lift": 0.30, "hip": Vector3(-6, 8, 0), "spine": Vector3(-14, -8, 5), "head": Vector3(-18, 0, 0), "fist": 1.0, "ar": [Vector3(-0.16, 0.98, 0.10), Vector3(0.02, 0.99, 0.08)], "al": [Vector3(0.52, -0.72, -0.10), Vector3(-0.20, 0.30, 0.92)],
		"ll": [Vector3(0.10, -0.99, -0.06), Vector3(0.03, -0.92, -0.38)], "lr": [Vector3(-0.12, -0.60, 0.78), Vector3(-0.04, -0.86, -0.50)], "fl": 34.0, "fr": 26.0})
	var cai_ := p(enc, {"hip": Vector3(16, 0, 0), "spine": Vector3(12, -10, 0), "ar": [Vector3(-0.30, 0.30, 0.90), Vector3(0.10, 0.86, 0.50)], "al": [Vector3(0.50, -0.72, 0.20), Vector3(0.10, 0.10, 0.98)]})
	var puxa := p(stand, {"hip": Vector3(8, -10, 0), "spine": Vector3(12, -14, 0), "head": Vector3(6, 14, 0), "fist": 1.0, "ar": [Vector3(-0.30, -0.80, -0.52), Vector3(-0.05, 0.10, 0.99)], "al": [Vector3(0.42, -0.74, 0.46), Vector3(-0.20, 0.52, 0.82)],
		"ll": [Vector3(0.18, -0.90, 0.40), Vector3(0.06, -0.94, -0.34)], "lr": [Vector3(-0.20, -0.94, -0.20), Vector3(-0.08, -0.88, -0.46)]})
	var semg := p(stand, {"spine": Vector3(-4, 4, 3), "head": Vector3(4, 12, 9), "fist": 0.3, "ar": [Vector3(-0.80, 0.40, 0.24), Vector3(0.60, 0.72, -0.30)], "al": [Vector3(0.28, -0.95, 0.02), Vector3(0.05, -0.90, 0.40)]})
	_add(sk, "vitoria", [[0.0, stand], [0.30, enc, "io"], [0.40, p(enc, {"hip": Vector3(26, 0, 0)}), "io"], [0.60, alto, "out"], [0.74, p(alto, {"lift": 0.32})], [0.94, cai_, "io"], [1.24, p(alto, {"lift": 0.0, "hip": Vector3(-2, 6, 0), "ll": stand["ll"], "lr": stand["lr"], "fl": 0.0, "fr": 0.0}), "io"], [1.50, puxa, "out"], [1.80, p(puxa, {"spine": Vector3(9, -12, 0)}), "io"],
		[2.45, semg, "io"], [2.75, p(semg, {"spine": Vector3(2, 4, 3), "head": Vector3(10, 10, 8)}), "io"], [3.0, p(semg, {"spine": Vector3(-5, 4, 3)}), "io"], [3.25, p(semg, {"spine": Vector3(1, 4, 3), "head": Vector3(9, 10, 8)}), "io"], [3.9, stand, "io"]])
	# SENTAR e DEITAR começam antes de encostar no chão: dobra os joelhos e uma mão procura o apoio
	_add(sk, "baixa", [[0.0, stand], [0.32, p(kn, {"hip": Vector3(22, -8, 0), "ar": [Vector3(-0.50, -0.80, -0.30), Vector3(-0.30, -0.92, -0.20)]}), "io"], [0.62, p(kn, {"hip": Vector3(4, -10, 0), "spine": Vector3(24, 0, 0), "ar": [Vector3(-0.46, -0.70, -0.54), Vector3(-0.22, -0.94, -0.26)], "ll": [Vector3(0.40, 0.10, 0.90), Vector3(-0.10, -0.80, 0.10)], "lr": [Vector3(-0.40, -0.10, 0.90), Vector3(0.10, -0.60, -0.70)]}), "io"]])
	# LEVANTAR: apoia, junta o corpo e sobe
	_add(sk, "levanta", [[0.0, p(kn, {"spine": Vector3(30, 0, 0)})], [0.22, p(kn, {"hip": Vector3(24, 0, 0), "spine": Vector3(26, 0, 0)}), "io"], [0.62, stand, "io"]])


# cada jeito de cair é uma cena, não uma pose: começa, vive, faz alguma coisa e volta.
# As mãos têm o roteiro delas em atos.gd, nos mesmos tempos daqui.
static func _quedas(sk: Skeleton3D) -> void:
	# entrada: o chão some, os braços sobem, os joelhos encolhem
	var en := {"y": 0.0, "fist": 0.1, "hip": Vector3(-14, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(26, 0, 0),
		"al": [Vector3(0.80, 0.55, 0.20), Vector3(0.45, 0.86, 0.25)], "ar": [Vector3(-0.86, 0.35, 0.30), Vector3(-0.55, 0.80, 0.25)],
		"ll": [Vector3(0.14, -0.55, 0.82), Vector3(0.05, -0.90, -0.42)], "lr": [Vector3(-0.14, -0.86, 0.48), Vector3(-0.05, -0.78, -0.62)]}
	# primeiro ele só cai: em pé, o vento levanta os braços, as pernas procuram chão. Depois tomba para o lado da pose que vem
	var cs0 := p(en, {"hip": Vector3(3, 0, 0), "spine": Vector3(2, 0, 0), "head": Vector3(14, 0, 0), "al": [Vector3(0.60, -0.76, 0.24), Vector3(0.42, -0.50, 0.75)], "ar": [Vector3(-0.60, -0.76, 0.24), Vector3(-0.42, -0.50, 0.75)],
		"ll": [Vector3(0.12, -0.94, 0.30), Vector3(0.04, -0.94, -0.34)], "lr": [Vector3(-0.12, -0.98, 0.06), Vector3(-0.04, -0.88, -0.46)]})
	var cs1 := p(cs0, {"hip": Vector3(-5, 5, 2), "spine": Vector3(-4, -4, 0), "head": Vector3(24, -4, 0), "al": [Vector3(0.90, 0.18, 0.26), Vector3(0.62, 0.74, 0.24)], "ar": [Vector3(-0.92, -0.10, 0.30), Vector3(-0.68, 0.68, 0.28)],
		"ll": [Vector3(0.14, -0.76, 0.62), Vector3(0.05, -0.92, -0.38)], "lr": [Vector3(-0.13, -0.97, -0.10), Vector3(-0.05, -0.80, -0.60)]})
	var cs2 := p(cs1, {"hip": Vector3(-3, -6, -3), "spine": Vector3(-6, 5, 0), "head": Vector3(26, 5, 0), "al": [Vector3(0.90, 0.34, 0.16), Vector3(0.50, 0.85, 0.16)], "ar": [Vector3(-0.86, 0.36, 0.20), Vector3(-0.46, 0.86, 0.20)],
		"ll": [Vector3(0.13, -0.97, -0.06), Vector3(0.05, -0.82, -0.58)], "lr": [Vector3(-0.14, -0.78, 0.60), Vector3(-0.05, -0.92, -0.38)]})
	# três segundos caindo de verdade: braço que o vento levanta, perna pedalando no vazio, tronco que balança para se equilibrar
	var cs3 := p(cs2, {"hip": Vector3(6, 4, 5), "spine": Vector3(5, 6, 3), "head": Vector3(30, 6, 0), "al": [Vector3(0.82, 0.50, 0.28), Vector3(0.36, 0.90, 0.24)], "ar": [Vector3(-0.95, -0.16, 0.26), Vector3(-0.74, 0.62, 0.26)],
		"ll": [Vector3(0.16, -0.66, 0.73), Vector3(0.06, -0.96, -0.26)], "lr": [Vector3(-0.12, -0.96, -0.22), Vector3(-0.05, -0.72, -0.69)]})
	var cs4 := p(cs1, {"hip": Vector3(-8, -3, -4), "spine": Vector3(-9, -5, -2), "head": Vector3(28, -8, 0), "al": [Vector3(0.96, -0.06, 0.24), Vector3(0.80, 0.55, 0.22)], "ar": [Vector3(-0.80, 0.52, 0.26), Vector3(-0.34, 0.91, 0.22)],
		"ll": [Vector3(0.12, -0.98, -0.12), Vector3(0.05, -0.80, -0.60)], "lr": [Vector3(-0.15, -0.70, 0.70), Vector3(-0.05, -0.95, -0.30)]})
	_add(sk, "q_solta", [[0.0, cs0], [0.42, cs1, "io"], [0.90, cs3, "io"], [1.36, cs4, "io"], [1.84, cs2, "io"], [2.30, cs3, "io"], [2.72, cs1, "io"], [3.20, cs4, "io"], [3.70, cs1, "io"]])

	# PARAQUEDISTA: barriga para baixo, o vento segura; inclina para um lado, para o outro, e confere a hora
	var pq := {"y": 0.0, "fist": 0.05, "hip": Vector3(80, 0, 0), "spine": Vector3(-20, 0, 0), "head": Vector3(-42, 0, 0),
		"al": [Vector3(0.93, 0.10, -0.32), Vector3(0.40, 0.90, -0.12)], "ar": [Vector3(-0.93, 0.10, -0.32), Vector3(-0.40, 0.90, -0.12)],
		"ll": [Vector3(0.34, -0.92, -0.10), Vector3(0.16, -0.66, -0.74)], "lr": [Vector3(-0.34, -0.92, -0.10), Vector3(-0.16, -0.66, -0.74)]}
	var pq_e := p(pq, {"hip": Vector3(78, 0, 13), "spine": Vector3(-18, 0, 5), "al": [Vector3(0.94, -0.16, -0.20), Vector3(0.62, 0.78, -0.05)]})
	var pq_d := p(pq, {"hip": Vector3(78, 0, -13), "spine": Vector3(-18, 0, -5), "ar": [Vector3(-0.94, -0.16, -0.20), Vector3(-0.62, 0.78, -0.05)]})
	var pq_h := p(pq, {"hip": Vector3(74, 0, -6), "spine": Vector3(-14, 0, -4), "head": Vector3(-14, 16, 0), "al": [Vector3(0.62, 0.30, 0.72), Vector3(-0.72, 0.62, 0.30)], "ar": [Vector3(-0.95, 0.04, -0.26), Vector3(-0.60, 0.78, -0.10)]})
	_add(sk, "sky", [[0.0, pq], [1.2, pq_e, "io"], [2.6, pq_d, "io"], [3.6, pq, "io"], [4.5, pq_h, "io"], [5.9, p(pq_h, {"hip": Vector3(70, 0, 2)}), "io"], [6.8, pq, "io"], [8.0, pq, "io"]], true)

	# BRAÇOS CRUZADOS: espera o chão como quem espera o elevador: olha para um lado, bate o pé, suspira
	var cr := {"y": 0.0, "fist": 0.5, "hip": Vector3(-5, 0, 0), "spine": Vector3(-3, 0, 0), "head": Vector3(12, 0, 0),
		"al": reach(1.0, Vector3(0.015, 1.255, 0.150), Vector3(1.0, -0.8, -0.1)), "ar": reach(-1.0, Vector3(-0.005, 1.300, 0.205), Vector3(-1.0, -0.8, -0.1)),
		"ll": [Vector3(0.09, -0.99, 0.10), Vector3(0.05, -0.99, -0.08)], "lr": [Vector3(-0.10, -0.96, 0.26), Vector3(-0.04, -0.93, -0.36)], "fr": 10.0, "fl": 14.0}
	var ck: Array = [[0.0, cr], [1.2, p(cr, {"hip": Vector3(-4, 4, 2), "spine": Vector3(-2, 0, -2)}), "io"], [2.5, p(cr, {"head": Vector3(6, 0, 0)}), "io"],
		[3.0, p(cr, {"head": Vector3(4, 42, 0), "spine": Vector3(-3, 8, 0)}), "io"], [4.2, p(cr, {"head": Vector3(8, 46, 4), "spine": Vector3(-3, 8, 0)}), "io"], [4.9, p(cr, {"head": Vector3(16, 0, -5)}), "io"]]
	for i in 7:
		ck.append([5.3 + i * 0.19, p(cr, {"head": Vector3(18, -4, -6), "fr": -20.0 if i % 2 == 0 else 14.0, "lr": [Vector3(-0.10, -0.94, 0.30), Vector3(-0.04, -0.96, -0.26 if i % 2 == 0 else -0.30)]}), "io"])
	ck.append_array([[7.4, p(cr, {"spine": Vector3(-9, 0, 0), "head": Vector3(-8, 0, 0)}), "io"], [8.2, p(cr, {"spine": Vector3(5, 0, 0), "head": Vector3(20, 0, 0)}), "io"], [9.4, cr, "io"]])
	_add(sk, "q_cruza", ck, true)

	# RELAXANDO: de costas, mãos na nuca, o pé de cima balança; coça a barriga; espreguiça
	var rx := {"y": 0.0, "fist": 0.35, "hip": Vector3(-76, 0, 0), "spine": Vector3(10, 0, 0), "head": Vector3(24, 0, 0),
		"al": [Vector3(0.82, 0.50, 0.24), Vector3(-0.60, 0.72, -0.25)], "ar": [Vector3(-0.82, 0.50, 0.24), Vector3(0.60, 0.72, -0.25)],
		"ll": [Vector3(0.10, -0.60, 0.79), Vector3(0.02, -0.70, -0.71)], "lr": [Vector3(0.00, -0.42, 0.90), Vector3(0.62, -0.62, 0.46)]}
	var pe := func(k: float, extra: Dictionary) -> Dictionary: return p(p(rx, {"lr": [Vector3(0.0, -0.42, 0.90), Vector3(0.62, -0.62 + 0.16 * k, 0.46 + 0.16 * k)], "fr": 18.0 * k, "hip": Vector3(-76 + 1.5 * k, 2.0 * k, 2.0 * k)}), extra)
	var rk: Array = [[0.0, pe.call(-1.0, {})]]
	for i in range(1, 12):
		var ex := {}
		if i >= 6 and i <= 9:
			ex = {"ar": [Vector3(-0.74, -0.62, 0.22), Vector3(0.62, -0.30, 0.72)], "head": Vector3(30, -8, -6)}
		rk.append([i * 0.6, pe.call(1.0 if i % 2 == 1 else -1.0, ex), "io"])
	var es0 := p(rx, {"hip": Vector3(-84, 0, 0), "spine": Vector3(-16, 0, 0), "head": Vector3(-14, 0, 6), "al": [Vector3(0.42, 0.90, 0.05), Vector3(0.16, 0.97, 0.10)], "ar": [Vector3(-0.42, 0.90, 0.05), Vector3(-0.12, 0.98, 0.12)],
		"ll": [Vector3(0.10, -0.98, 0.14), Vector3(0.05, -1.0, 0.02)], "lr": [Vector3(-0.10, -0.98, 0.20), Vector3(-0.05, -1.0, 0.02)], "fl": 26.0, "fr": 26.0})
	rk.append_array([[7.6, p(rx, {"head": Vector3(10, 0, 0), "al": [Vector3(0.70, 0.40, 0.58), Vector3(-0.20, 0.70, 0.68)], "ar": [Vector3(-0.70, 0.40, 0.58), Vector3(0.20, 0.70, 0.68)]}), "io"], [9.8, es0, "io"], [10.8, p(es0, {"spine": Vector3(-21, 0, 5), "hip": Vector3(-87, 0, -3), "head": Vector3(-22, 0, 8)}), "io"],
		[11.4, p(rx, {"spine": Vector3(14, 0, 0), "head": Vector3(26, 0, 0), "al": [Vector3(0.90, 0.10, 0.42), Vector3(0.40, 0.55, 0.72)], "ar": [Vector3(-0.90, 0.10, 0.42), Vector3(-0.40, 0.55, 0.72)]}), "io"], [12.6, pe.call(1.0, {}), "io"], [13.2, pe.call(-1.0, {}), "io"], [13.8, pe.call(1.0, {}), "io"], [14.4, pe.call(-1.0, {}), "io"]])
	_add(sk, "q_relaxa", rk, true)

	# MERGULHO: flecha com as mãos nas coxas; dá um parafuso; estica um punho para a frente e volta
	var mg := {"y": 0.0, "fist": 0.1, "hip": Vector3(164, 0, 0), "spine": Vector3(-4, 0, 0), "head": Vector3(-26, 0, 0),
		"al": [Vector3(0.30, -0.94, 0.02), Vector3(0.02, -0.99, 0.10)], "ar": [Vector3(-0.30, -0.94, 0.02), Vector3(-0.02, -0.99, 0.10)],
		"ll": [Vector3(0.05, -1.0, 0.0), Vector3(0.02, -0.99, -0.10)], "lr": [Vector3(-0.05, -1.0, 0.0), Vector3(-0.02, -0.98, -0.18)], "fl": 34.0, "fr": 34.0}
	var gk: Array = [[0.0, mg], [0.9, p(mg, {"hip": Vector3(161, 0, 5), "spine": Vector3(-8, 0, 0)}), "io"], [1.9, p(mg, {"hip": Vector3(166, 0, -4), "spine": Vector3(0, 0, 0)}), "io"]]
	for i in 9:
		gk.append([2.1 + i * 0.13, p(mg, {"hip": Vector3(168, i * 45.0, 0)})])
	var sp := p(mg, {"spine": Vector3(-12, 0, -8), "head": Vector3(-34, 0, 0), "ar": [Vector3(-0.14, 0.97, 0.16), Vector3(-0.02, 0.99, 0.08)], "lr": [Vector3(-0.06, -0.86, 0.50), Vector3(-0.02, -0.80, -0.60)], "hip": Vector3(156, 0, 6)})
	gk.append_array([[3.9, mg, "io"], [4.5, sp, "io"], [5.7, p(sp, {"hip": Vector3(158, 0, -4)}), "io"], [6.4, mg, "io"], [7.0, mg, "io"]])
	_add(sk, "q_mergulho", gk, true)

	# PERNAS CRUZADAS: mãos nos joelhos; respira; junta as palmas; o corpo gira devagar no ar
	var st := {"y": 0.0, "fist": 0.15, "hip": Vector3(-4, 0, 0), "spine": Vector3(2, 0, 0), "head": Vector3(8, 0, 0),
		"al": [Vector3(0.52, -0.80, 0.28), Vector3(0.30, -0.35, 0.88)], "ar": [Vector3(-0.52, -0.80, 0.28), Vector3(-0.30, -0.35, 0.88)],
		"ll": [Vector3(0.78, 0.02, 0.62), Vector3(-0.92, -0.30, 0.26)], "lr": [Vector3(-0.78, 0.02, 0.62), Vector3(0.92, -0.16, 0.36)]}
	var pr := p(st, {"spine": Vector3(8, 0, 0), "head": Vector3(22, 0, 0), "al": [Vector3(0.62, -0.72, 0.30), Vector3(-0.66, 0.44, 0.60)], "ar": [Vector3(-0.62, -0.72, 0.30), Vector3(0.66, 0.44, 0.60)]})
	_add(sk, "q_senta", [[0.0, st], [1.0, p(st, {"spine": Vector3(-4, 0, 0), "hip": Vector3(-3, 10, 2)}), "io"], [2.4, p(st, {"spine": Vector3(5, 0, 0), "hip": Vector3(-5, 24, -1)}), "io"], [3.8, p(st, {"spine": Vector3(-4, 0, 0), "hip": Vector3(-3, 12, -2)}), "io"], [4.9, pr, "io"], [6.9, p(pr, {"head": Vector3(30, 0, 0), "spine": Vector3(13, 0, 0), "hip": Vector3(-2, -10, 0)}), "io"], [7.9, p(st, {"hip": Vector3(-4, -22, 0)}), "io"], [9.0, p(st, {"spine": Vector3(-4, 0, 0), "hip": Vector3(-3, -10, 2)}), "io"], [10.0, st, "io"]], true)

	# LARGADO: de costas, braços e pernas sobem com o vento; resolve nadar de costas; desiste
	var es := {"y": 0.0, "fist": 0.12, "hip": Vector3(-86, 0, 0), "spine": Vector3(-12, 0, 0), "head": Vector3(-14, 0, 0),
		"al": [Vector3(0.80, 0.34, 0.48), Vector3(0.46, 0.44, 0.77)], "ar": [Vector3(-0.80, 0.34, 0.48), Vector3(-0.46, 0.44, 0.77)],
		"ll": [Vector3(0.36, -0.78, 0.50), Vector3(0.20, -0.86, 0.46)], "lr": [Vector3(-0.32, -0.70, 0.64), Vector3(-0.16, -0.94, 0.28)]}
	var ek: Array = [[0.0, es], [0.8, p(es, {"hip": Vector3(-82, 8, 9), "al": [Vector3(0.70, 0.52, 0.48), Vector3(0.30, 0.62, 0.72)], "head": Vector3(-18, 14, 0)}), "io"], [1.7, p(es, {"hip": Vector3(-92, -6, -8), "ar": [Vector3(-0.72, 0.10, 0.68), Vector3(-0.30, 0.55, 0.78)], "lr": [Vector3(-0.36, -0.56, 0.74), Vector3(-0.2, -0.95, 0.10)], "head": Vector3(-10, -16, 0)}), "io"], [2.8, es, "io"]]
	# nado de costas: um braço sobe por cima da cabeça enquanto o outro empurra até a coxa
	var cima := [Vector3(0.22, 0.96, 0.14), Vector3(0.10, 0.99, 0.08)]
	var frente := [Vector3(0.24, 0.10, 0.96), Vector3(0.10, 0.20, 0.97)]
	var baixo := [Vector3(0.42, -0.86, -0.10), Vector3(0.26, -0.95, 0.12)]
	var lado := [Vector3(0.95, 0.10, -0.26), Vector3(0.62, 0.72, -0.10)]
	var volta := [cima, lado, baixo, frente]
	var X := Vector3(-1, 1, 1)
	# braçada redonda: a curva passa pelas quatro posições sem fazer quina
	var gira := func(u: float, k: int) -> Vector3:
		var n := int(floor(u))
		return (volta[posmod(n, 4)][k] as Vector3).cubic_interpolate(volta[posmod(n + 1, 4)][k], volta[posmod(n - 1, 4)][k], volta[posmod(n + 2, 4)][k], u - n).normalized()
	for i in 33:
		var u := i * 0.25
		var ch := 0.20 * cos(u * PI)
		ek.append([3.5 + u * 0.38, p(es, {"head": Vector3(6, 0, 0), "spine": Vector3(0, 0, 10.0 * cos(u * PI * 0.5)), "al": [gira.call(u, 0), gira.call(u, 1)], "ar": [gira.call(u + 2.0, 0) * X, gira.call(u + 2.0, 1) * X],
			"ll": [Vector3(0.10, -0.96, 0.10 + ch), Vector3(0.04, -0.98, -0.12)], "lr": [Vector3(-0.10, -0.96, 0.10 - ch), Vector3(-0.04, -0.98, -0.12)], "fl": 30.0, "fr": 30.0}), "io" if i == 0 else "lin"])
	ek.append_array([[7.3, p(es, {"hip": Vector3(-80, 0, 0), "head": Vector3(-24, 0, 0)}), "io"], [8.4, es, "io"]])
	_add(sk, "q_estrela", ek, true)

	# CAMBALHOTA: abraça as canelas e roda; abre no ar, estica; encolhe e roda de novo
	var mt := {"y": 0.0, "fist": 0.6, "hip": Vector3(0, 0, 0), "spine": Vector3(38, 0, 0), "head": Vector3(26, 0, 0),
		"al": [Vector3(0.38, -0.62, 0.68), Vector3(-0.10, -0.62, 0.78)], "ar": [Vector3(-0.38, -0.62, 0.68), Vector3(0.10, -0.62, 0.78)],
		"ll": [Vector3(0.14, 0.16, 0.97), Vector3(0.02, -0.90, -0.42)], "lr": [Vector3(-0.14, 0.16, 0.97), Vector3(-0.02, -0.90, -0.42)], "fl": 30.0, "fr": 30.0}
	var ab := p(mt, {"spine": Vector3(-14, 0, 0), "head": Vector3(-16, 0, 0), "al": [Vector3(0.86, 0.44, -0.10), Vector3(0.70, 0.70, 0.0)], "ar": [Vector3(-0.86, 0.44, -0.10), Vector3(-0.70, 0.70, 0.0)],
		"ll": [Vector3(0.10, -0.99, -0.08), Vector3(0.05, -0.99, -0.12)], "lr": [Vector3(-0.10, -0.99, -0.08), Vector3(-0.05, -0.99, -0.12)]})
	var mk: Array = []
	var tm := 0.0
	for i in 33:
		var g := float(i) * 45.0
		mk.append([tm, p(ab if i >= 19 and i <= 24 else mt, {"hip": Vector3(fmod(g, 360.0), 0, 0)})])
		tm += 0.085 if i < 17 or i > 26 else 0.20
	_add(sk, "q_mortal", mk, true)

	# SONECA: dorme de lado com a mão na bochecha; se coça; vira para o outro lado; sonha e dá um chute
	var so := {"y": 0.0, "fist": 0.3, "hip": Vector3(8, 0, 84), "spine": Vector3(16, 0, 0), "head": Vector3(14, 0, -8),
		"al": [Vector3(0.30, -0.62, 0.72), Vector3(-0.50, 0.30, 0.80)], "ar": [Vector3(-0.42, -0.42, 0.80), Vector3(0.20, 0.94, -0.10)],
		"ll": [Vector3(0.06, -0.62, 0.78), Vector3(0.0, -0.80, -0.60)], "lr": [Vector3(-0.02, -0.42, 0.90), Vector3(0.0, -0.84, -0.54)], "fl": 22.0, "fr": 22.0}
	var so2 := mirror(so)
	var meio := p(so, {"hip": Vector3(-70, 0, 0), "spine": Vector3(-4, 0, 0), "head": Vector3(-6, 0, 0), "al": [Vector3(0.72, 0.10, 0.68), Vector3(0.30, 0.60, 0.74)], "ar": [Vector3(-0.72, 0.10, 0.68), Vector3(-0.30, 0.60, 0.74)]})
	var ch2 := p(so2, {"ll": [Vector3(0.02, -0.20, 0.97), Vector3(0.0, -0.60, 0.80)]})
	_add(sk, "q_soneca", [[0.0, so], [1.3, p(so, {"spine": Vector3(10, 0, 0), "hip": Vector3(10, 3, 80)}), "io"], [2.6, so, "io"], [3.4, p(so, {"al": [Vector3(0.55, -0.80, -0.20), Vector3(0.10, -0.90, -0.40)]}), "io"], [4.8, p(so, {"al": [Vector3(0.55, -0.80, -0.20), Vector3(0.10, -0.90, -0.40)], "hip": Vector3(8, 0, 80)}), "io"], [5.9, so, "io"],
		[6.5, meio, "io"], [7.2, so2, "io"], [8.6, p(so2, {"spine": Vector3(10, 0, 0)}), "io"], [9.8, so2, "io"], [9.95, ch2], [10.25, so2, "io"], [10.4, ch2], [10.8, so2, "io"], [12.4, p(so2, {"spine": Vector3(10, 0, 0)}), "io"], [13.0, meio, "io"], [13.7, so, "io"], [14.2, so, "io"]], true)

	# TRONO: queixo no punho e tédio; troca a perna; confere as unhas
	var tr := {"y": 0.0, "fist": 0.8, "hip": Vector3(-14, 0, 0), "spine": Vector3(18, 0, -5), "head": Vector3(6, 0, -8),
		"al": [Vector3(0.52, -0.80, 0.34), Vector3(0.10, -0.30, 0.94)], "ar": reach(-1.0, Vector3(-0.07, 1.47, 0.13), Vector3(-0.7, -1.0, 0.45)),
		"ll": [Vector3(0.16, -0.16, 0.97), Vector3(0.03, -0.98, 0.14)], "lr": [Vector3(-0.02, 0.10, 0.99), Vector3(0.52, -0.80, 0.28)], "fr": 12.0}
	var tr2 := p(tr, {"ll": [Vector3(0.02, 0.10, 0.99), Vector3(-0.52, -0.80, 0.28)], "lr": [Vector3(-0.16, -0.16, 0.97), Vector3(-0.03, -0.98, 0.14)], "fl": 12.0, "fr": 0.0})
	var unha := p(tr2, {"spine": Vector3(2, 0, 4), "head": Vector3(14, -16, 8), "ar": [Vector3(-0.40, -0.72, 0.55), Vector3(0.18, 0.62, 0.76)]})
	_add(sk, "q_trono", [[0.0, tr], [1.6, p(tr, {"hip": Vector3(-12, 4, 2), "head": Vector3(9, 0, -11), "fr": -8.0}), "io"], [3.4, p(tr, {"fr": 16.0}), "io"], [3.9, p(tr, {"lr": [Vector3(-0.30, 0.40, 0.86), Vector3(-0.10, -0.52, 0.84)]}), "io"], [4.5, p(tr, {"lr": [Vector3(-0.30, -0.10, 0.94), Vector3(-0.05, -0.96, 0.20)], "ll": [Vector3(0.26, 0.40, 0.88), Vector3(0.10, -0.52, 0.84)]}), "io"], [5.1, tr2, "io"], [6.4, p(tr2, {"head": Vector3(10, 0, -11)}), "io"], [7.3, unha, "io"], [8.2, p(unha, {"head": Vector3(10, -6, 14)}), "io"], [9.1, unha, "io"], [10.0, tr2, "io"],
		[10.5, p(tr, {"lr": [Vector3(-0.30, 0.34, 0.88), Vector3(-0.05, -0.60, 0.80)]}), "io"], [11.0, tr, "io"]], true)

	# PIÃO: abraçado nos ombros, gira rápido; abre os braços e quase para; fecha e dispara, como patinador
	var pf := p(cr, {"hip": Vector3(0, 0, 0), "head": Vector3(2, 0, 0), "spine": Vector3(0, 0, 0), "fist": 0.2, "al": [Vector3(0.40, -0.55, 0.73), Vector3(-0.80, 0.50, 0.30)], "ar": [Vector3(-0.40, -0.60, 0.70), Vector3(0.80, 0.50, 0.30)],
		"lr": [Vector3(-0.05, -0.99, 0.04), Vector3(0.05, -0.99, -0.10)], "ll": [Vector3(0.05, -0.99, 0.04), Vector3(0.02, -0.99, 0.0)], "fl": 34.0, "fr": 34.0})
	var pa := p(pf, {"spine": Vector3(-10, 0, 0), "head": Vector3(-14, 0, 0), "al": [Vector3(0.95, 0.24, 0.10), Vector3(0.97, 0.10, 0.18)], "ar": [Vector3(-0.95, 0.24, 0.10), Vector3(-0.97, 0.10, 0.18)], "lr": [Vector3(-0.30, -0.72, 0.62), Vector3(0.46, -0.84, -0.26)]})
	var pk: Array = []
	tm = 0.0
	for i in 49:
		pk.append([tm, p(pa if i >= 34 and i <= 39 else pf, {"hip": Vector3(0, fmod(i * 45.0, 360.0), 0)})])
		tm += 0.07 if i < 32 else (0.18 if i < 34 else (0.27 if i < 40 else (0.12 if i < 42 else 0.07)))
	_add(sk, "q_piao", pk, true)

	# EMENDAS: cada queda tem a sua passagem, do corpo em pé no vento até o primeiro quadro da pose. Armar, tombar, passar do ponto e assentar
	var j := cs1
	# paraquedista: recolhe, joga o peito para a frente, abre os braços; o vento bate na barriga e ele quica
	_add(sk, "q_e_sky", [[0.0, j], [0.20, p(j, {"hip": Vector3(-14, 0, 0), "spine": Vector3(-12, 0, 0), "head": Vector3(10, 0, 0), "al": [Vector3(0.60, 0.76, 0.10), Vector3(0.30, 0.94, 0.10)], "ar": [Vector3(-0.60, 0.76, 0.10), Vector3(-0.30, 0.94, 0.10)], "ll": [Vector3(0.12, -0.70, 0.70), Vector3(0.05, -0.80, -0.58)], "lr": [Vector3(-0.12, -0.70, 0.70), Vector3(-0.05, -0.80, -0.58)]}), "io"],
		[0.52, p(pq, {"hip": Vector3(44, 0, 0), "spine": Vector3(8, 0, 0), "head": Vector3(-24, 0, 0), "al": [Vector3(0.70, 0.62, 0.34), Vector3(0.42, 0.88, 0.20)], "ar": [Vector3(-0.70, 0.62, 0.34), Vector3(-0.42, 0.88, 0.20)], "ll": [Vector3(0.16, -0.98, 0.10), Vector3(0.08, -0.96, -0.26)], "lr": [Vector3(-0.16, -0.98, 0.10), Vector3(-0.08, -0.96, -0.26)]}), "io"],
		[0.82, p(pq, {"hip": Vector3(89, 0, 4), "spine": Vector3(-28, 0, 0), "head": Vector3(-46, 0, 0), "al": [Vector3(0.88, 0.06, -0.47), Vector3(0.40, 0.84, -0.36)], "ar": [Vector3(-0.88, 0.06, -0.47), Vector3(-0.40, 0.84, -0.36)]}), "out"], [1.12, p(pq, {"hip": Vector3(76, 0, -2), "spine": Vector3(-16, 0, 0)}), "io"], [1.40, pq, "io"]])
	# braços cruzados: desiste de lutar contra o vento; baixa os braços, junta as pernas e cruza
	_add(sk, "q_e_cruza", [[0.0, j], [0.34, p(cr, {"hip": Vector3(2, 0, 0), "spine": Vector3(5, 0, 0), "head": Vector3(22, 0, 0), "al": [Vector3(0.62, -0.62, 0.48), Vector3(0.30, -0.10, 0.95)], "ar": [Vector3(-0.62, -0.62, 0.48), Vector3(-0.30, -0.10, 0.95)], "ll": [Vector3(0.12, -0.92, 0.36), Vector3(0.05, -0.96, -0.24)]}), "io"],
		[0.66, p(cr, {"spine": Vector3(-7, 0, 0), "head": Vector3(4, 0, 0), "al": [Vector3(0.48, -0.70, 0.52), Vector3(-0.30, 0.20, 0.93)], "ar": [Vector3(-0.48, -0.70, 0.52), Vector3(0.20, 0.30, 0.93)]}), "io"], [0.94, p(cr, {"spine": Vector3(1, 0, 0), "head": Vector3(16, 0, 0)}), "out"], [1.18, cr, "io"]])
	# relaxando: senta no vento, deixa as costas irem, as pernas sobem, as mãos acham a nuca e só então uma perna cruza
	_add(sk, "q_e_relaxa", [[0.0, j], [0.30, p(j, {"hip": Vector3(-20, 0, 0), "spine": Vector3(14, 0, 0), "head": Vector3(20, 0, 0), "ll": [Vector3(0.13, -0.42, 0.90), Vector3(0.05, -0.94, 0.10)], "lr": [Vector3(-0.13, -0.48, 0.87), Vector3(-0.05, -0.96, 0.0)], "al": [Vector3(0.84, 0.0, 0.54), Vector3(0.50, 0.40, 0.76)], "ar": [Vector3(-0.84, 0.0, 0.54), Vector3(-0.50, 0.40, 0.76)]}), "io"],
		[0.68, p(rx, {"hip": Vector3(-58, 0, 0), "spine": Vector3(0, 0, 0), "head": Vector3(28, 0, 0), "al": [Vector3(0.86, 0.34, 0.38), Vector3(-0.05, 0.92, 0.36)], "ar": [Vector3(-0.86, 0.34, 0.38), Vector3(0.05, 0.92, 0.36)], "ll": [Vector3(0.12, -0.62, 0.77), Vector3(0.04, -0.92, 0.0)], "lr": [Vector3(-0.12, -0.60, 0.79), Vector3(-0.04, -0.92, -0.10)]}), "io"],
		[1.04, p(rx, {"hip": Vector3(-86, 0, 3), "spine": Vector3(6, 0, 0), "head": Vector3(18, 0, 0), "lr": [Vector3(-0.10, -0.24, 0.96), Vector3(0.20, -0.62, 0.72)]}), "out"], [1.36, pe.call(1.0, {}), "io"], [1.62, pe.call(-1.0, {}), "io"]])
	# mergulho: braços lá em cima, dobra na cintura, a cabeça vai primeiro, as pernas chicoteiam e as mãos batem na coxa
	_add(sk, "q_e_mergulho", [[0.0, j], [0.26, p(j, {"hip": Vector3(-10, 0, 0), "spine": Vector3(-16, 0, 0), "head": Vector3(-10, 0, 0), "al": [Vector3(0.22, 0.97, 0.06), Vector3(0.06, 0.99, 0.08)], "ar": [Vector3(-0.22, 0.97, 0.06), Vector3(-0.06, 0.99, 0.08)], "ll": [Vector3(0.07, -0.99, 0.02), Vector3(0.03, -0.90, -0.42)], "lr": [Vector3(-0.07, -0.99, 0.02), Vector3(-0.03, -0.90, -0.42)]}), "io"],
		[0.60, p(mg, {"hip": Vector3(54, 0, 0), "spine": Vector3(46, 0, 0), "head": Vector3(10, 0, 0), "al": [Vector3(0.16, 0.90, 0.40), Vector3(0.04, 0.96, 0.26)], "ar": [Vector3(-0.16, 0.90, 0.40), Vector3(-0.04, 0.96, 0.26)], "ll": [Vector3(0.06, -0.82, 0.57), Vector3(0.02, -0.86, 0.50)], "lr": [Vector3(-0.06, -0.82, 0.57), Vector3(-0.02, -0.86, 0.50)]}), "io"],
		[0.92, p(mg, {"hip": Vector3(138, 0, 0), "spine": Vector3(10, 0, 0), "head": Vector3(-16, 0, 0), "al": [Vector3(0.62, 0.70, 0.30), Vector3(0.50, 0.80, 0.30)], "ar": [Vector3(-0.62, 0.70, 0.30), Vector3(-0.50, 0.80, 0.30)]}), "io"],
		[1.16, p(mg, {"hip": Vector3(172, 0, 0), "spine": Vector3(-12, 0, 0), "al": [Vector3(0.80, -0.55, 0.20), Vector3(0.40, -0.90, 0.16)], "ar": [Vector3(-0.80, -0.55, 0.20), Vector3(-0.40, -0.90, 0.16)]}), "out"], [1.42, mg, "io"]])
	# pernas cruzadas: puxa os joelhos, abre, dobra uma perna e depois a outra, e as mãos descansam
	_add(sk, "q_e_senta", [[0.0, j], [0.34, p(st, {"hip": Vector3(6, 0, 0), "spine": Vector3(16, 0, 0), "head": Vector3(20, 0, 0), "al": [Vector3(0.50, -0.60, 0.62), Vector3(0.16, -0.40, 0.90)], "ar": [Vector3(-0.50, -0.60, 0.62), Vector3(-0.16, -0.40, 0.90)], "ll": [Vector3(0.18, -0.12, 0.97), Vector3(0.05, -0.95, -0.20)], "lr": [Vector3(-0.18, -0.22, 0.96), Vector3(-0.05, -0.95, -0.20)]}), "io"],
		[0.66, p(st, {"hip": Vector3(-8, 0, 3), "spine": Vector3(8, 0, 0), "ll": [Vector3(0.66, 0.04, 0.74), Vector3(-0.80, -0.52, 0.28)], "lr": [Vector3(-0.42, -0.16, 0.89), Vector3(0.05, -0.92, 0.30)]}), "io"], [0.96, p(st, {"spine": Vector3(-5, 0, 0), "head": Vector3(0, 0, 0), "al": [Vector3(0.62, -0.66, 0.42), Vector3(0.30, -0.10, 0.94)], "ar": [Vector3(-0.62, -0.66, 0.42), Vector3(-0.30, -0.10, 0.94)]}), "io"], [1.26, st, "io"]])
	# largado: o corpo desiste; a cabeça cai para trás, o peito vai atrás, e braço e perna ficam para cima, atrasados
	_add(sk, "q_e_estrela", [[0.0, j], [0.26, p(j, {"hip": Vector3(8, 0, 0), "spine": Vector3(14, 0, 0), "head": Vector3(34, 0, 0), "al": [Vector3(0.52, -0.80, 0.28), Vector3(0.36, -0.86, 0.34)], "ar": [Vector3(-0.52, -0.80, 0.28), Vector3(-0.36, -0.86, 0.34)]}), "io"],
		[0.62, p(es, {"hip": Vector3(-36, 0, -4), "spine": Vector3(-20, 0, 0), "head": Vector3(-26, 0, 0), "al": [Vector3(0.80, -0.20, 0.56), Vector3(0.50, -0.10, 0.86)], "ar": [Vector3(-0.80, -0.20, 0.56), Vector3(-0.50, -0.10, 0.86)], "ll": [Vector3(0.20, -0.97, 0.12), Vector3(0.10, -0.98, -0.16)], "lr": [Vector3(-0.20, -0.95, 0.22), Vector3(-0.10, -0.98, -0.16)]}), "io"],
		[0.98, p(es, {"hip": Vector3(-95, 0, 6), "spine": Vector3(-4, 0, 0), "head": Vector3(-20, 0, 0), "ll": [Vector3(0.34, -0.66, 0.66), Vector3(0.18, -0.70, 0.68)], "lr": [Vector3(-0.30, -0.60, 0.74), Vector3(-0.16, -0.76, 0.62)], "al": [Vector3(0.70, 0.30, 0.64), Vector3(0.30, 0.36, 0.88)], "ar": [Vector3(-0.70, 0.30, 0.64), Vector3(-0.30, 0.36, 0.88)]}), "out"], [1.38, es, "io"]])
	# cambalhota: abre bem os braços, joga o tronco, agarra as canelas; a primeira volta sai devagar e vai pegando embalo
	_add(sk, "q_e_mortal", [[0.0, j], [0.28, p(ab, {"hip": Vector3(-16, 0, 0), "spine": Vector3(-18, 0, 0), "al": [Vector3(0.46, 0.88, 0.0), Vector3(0.20, 0.97, 0.05)], "ar": [Vector3(-0.46, 0.88, 0.0), Vector3(-0.20, 0.97, 0.05)]}), "io"],
		[0.56, p(mt, {"hip": Vector3(40, 0, 0), "spine": Vector3(30, 0, 0), "al": [Vector3(0.40, 0.10, 0.90), Vector3(0.10, -0.10, 0.98)], "ar": [Vector3(-0.40, 0.10, 0.90), Vector3(-0.10, -0.10, 0.98)], "ll": [Vector3(0.13, -0.50, 0.85), Vector3(0.03, -0.92, -0.30)], "lr": [Vector3(-0.13, -0.50, 0.85), Vector3(-0.03, -0.92, -0.30)]}), "io"],
		[0.76, p(mt, {"hip": Vector3(105, 0, 0)})], [0.92, p(mt, {"hip": Vector3(175, 0, 0)})], [1.05, p(mt, {"hip": Vector3(240, 0, 0)})], [1.17, p(mt, {"hip": Vector3(302, 0, 0)})], [1.28, mt]])
	# soneca: boceja, se espreguiça, a cabeça pesa para o lado e o corpo vai atrás, procurando o travesseiro
	_add(sk, "q_e_soneca", [[0.0, j], [0.46, p(j, {"hip": Vector3(-8, 0, 0), "spine": Vector3(-16, 0, 6), "head": Vector3(-20, 0, 8), "al": [Vector3(0.34, 0.93, 0.0), Vector3(-0.30, 0.94, 0.10)], "ar": [Vector3(-0.50, 0.70, 0.46), Vector3(0.62, 0.50, 0.60)], "ll": [Vector3(0.09, -0.99, 0.0), Vector3(0.04, -0.98, -0.16)], "lr": [Vector3(-0.09, -0.99, 0.0), Vector3(-0.04, -0.98, -0.16)]}), "io"],
		[0.86, p(so, {"hip": Vector3(-6, 0, 18), "spine": Vector3(4, 0, 10), "head": Vector3(22, 0, 14), "al": [Vector3(0.60, -0.50, 0.60), Vector3(0.0, 0.0, 1.0)], "ar": [Vector3(-0.60, -0.40, 0.68), Vector3(0.10, 0.70, 0.70)], "ll": [Vector3(0.10, -0.90, 0.42), Vector3(0.03, -0.94, -0.30)], "lr": [Vector3(-0.08, -0.84, 0.54), Vector3(-0.03, -0.94, -0.30)]}), "io"],
		[1.26, p(so, {"hip": Vector3(2, 0, 60), "spine": Vector3(8, 0, 4), "ll": [Vector3(0.08, -0.72, 0.68), Vector3(0.0, -0.88, -0.44)], "lr": [Vector3(-0.04, -0.58, 0.81), Vector3(0.0, -0.90, -0.40)]}), "io"], [1.58, p(so, {"hip": Vector3(9, 0, 91), "spine": Vector3(22, 0, 0)}), "out"], [1.90, so, "io"]])
	# trono: ajeita a calça, senta no nada, cruza a perna com calma e o queixo acha o punho
	_add(sk, "q_e_trono", [[0.0, j], [0.34, p(j, {"hip": Vector3(8, 0, 0), "spine": Vector3(12, 0, 0), "head": Vector3(18, 0, 0), "al": [Vector3(0.44, -0.86, 0.24), Vector3(0.10, -0.80, 0.58)], "ar": [Vector3(-0.44, -0.86, 0.24), Vector3(-0.10, -0.80, 0.58)], "ll": [Vector3(0.14, -0.86, 0.48), Vector3(0.05, -0.94, -0.32)], "lr": [Vector3(-0.14, -0.86, 0.48), Vector3(-0.05, -0.94, -0.32)]}), "io"],
		[0.68, p(tr, {"hip": Vector3(-22, 0, 0), "spine": Vector3(6, 0, 0), "head": Vector3(4, 0, 0), "ar": [Vector3(-0.62, -0.60, 0.50), Vector3(-0.20, 0.10, 0.97)], "lr": [Vector3(-0.18, -0.20, 0.96), Vector3(-0.04, -0.98, 0.10)]}), "io"],
		[1.00, p(tr, {"hip": Vector3(-16, 0, 0), "spine": Vector3(10, 0, 0), "ar": [Vector3(-0.50, -0.60, 0.62), Vector3(-0.05, 0.50, 0.86)], "lr": [Vector3(-0.26, 0.40, 0.88), Vector3(-0.05, -0.50, 0.86)]}), "io"], [1.32, p(tr, {"spine": Vector3(21, 0, -6)}), "io"], [1.56, tr, "io"]])
	# pião: torce para um lado, abre os braços e solta a torção; fecha e a volta acelera, como patinador
	_add(sk, "q_e_piao", [[0.0, j], [0.34, p(pa, {"hip": Vector3(0, -34, 0), "spine": Vector3(-4, -20, 0), "head": Vector3(0, 10, 0)}), "io"], [0.62, p(pa, {"hip": Vector3(0, 30, 0), "spine": Vector3(-6, 8, 0)}), "in"], [0.80, p(pa, {"hip": Vector3(0, 100, 0)})], [0.95, p(pa, {"hip": Vector3(0, 170, 0), "al": [Vector3(0.80, -0.30, 0.52), Vector3(0.10, 0.20, 0.97)], "ar": [Vector3(-0.80, -0.30, 0.52), Vector3(-0.10, 0.20, 0.97)]})],
		[1.08, p(pf, {"hip": Vector3(0, 240, 0)})], [1.19, p(pf, {"hip": Vector3(0, 302, 0)})], [1.29, pf]])
