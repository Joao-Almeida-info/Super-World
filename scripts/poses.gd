extends RefCounted
# Animações próprias, criadas em código a partir de poses-chave.
# Eixos do modelo: +Z frente, +X esquerda, +Y cima. Braços relativos ao peito, pernas ao quadril.

const FINGERS := ["index", "middle", "ring", "pinky"]

static var cache: AnimationLibrary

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
	var chg := {"y": -0.36, "hip": Vector3(10, 0, 0), "spine": Vector3(16, 0, 0), "head": Vector3(-14, 0, 0),
		"al": [Vector3(0.82, -0.52, 0.05), Vector3(0.12, -0.62, 0.78)], "ar": [Vector3(-0.82, -0.52, 0.05), Vector3(-0.12, -0.62, 0.78)],
		"ll": [Vector3(0.78, -0.55, 0.38), Vector3(0.08, -0.98, -0.18)], "lr": [Vector3(-0.78, -0.55, 0.38), Vector3(-0.08, -0.98, -0.18)]}
	var burst := p(chg, {"y": -0.24, "hip": Vector3(-4, 0, 0), "spine": Vector3(-26, 0, 0), "head": Vector3(-30, 0, 0),
		"al": [Vector3(0.95, -0.2, -0.25), Vector3(0.55, -0.1, 0.8)], "ar": [Vector3(-0.95, -0.2, -0.25), Vector3(-0.55, -0.1, 0.8)]})
	_add(sk, "charge_in", [[0.0, g], [0.16, gather, "io"], [0.27, burst, "out"], [0.42, burst], [0.62, chg, "io"]])
	var keys: Array = []
	for i in 17:
		# tremor irregular em cima de uma respiração pesada
		var w := i / 16.0 * TAU
		var q := 1.0 if i % 2 == 0 else -1.0
		var br := sin(w)
		keys.append([i * 0.06, p(chg, {"y": -0.36 + 0.012 * q + 0.02 * br, "spine": Vector3(16 - 7 * br, 1.6 * q, 1.0 * q), "head": Vector3(-14 - 8 * br, -2.0 * q, 0),
			"al": [Vector3(0.82 + 0.03 * q, -0.52 + 0.05 * br, 0.05), Vector3(0.12, -0.62 + 0.05 * q, 0.78)],
			"ar": [Vector3(-0.82 + 0.03 * q, -0.52 + 0.05 * br, 0.05), Vector3(-0.12, -0.62 - 0.05 * q, 0.78)]})])
	keys[16][1] = keys[0][1]
	_add(sk, "charge", keys, true)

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
	var rise := {"y": 0.05, "hip": Vector3(-4, 0, 0), "spine": Vector3(-16, 0, 0), "head": Vector3(-34, 0, 0),
		"al": [Vector3(0.28, -0.95, -0.2), Vector3(0.12, -0.98, -0.05)], "ar": [Vector3(-0.28, -0.95, -0.2), Vector3(-0.12, -0.98, -0.05)],
		"ll": [Vector3(0.06, -1.0, 0.0), Vector3(0.0, -1.0, -0.1)], "lr": [Vector3(-0.1, -0.88, 0.45), Vector3(-0.04, -0.8, -0.6)]}
	_add(sk, "takeoff", [[0.0, g], [0.17, crouch, "out"], [0.24, p(crouch, {"y": -0.6})], [0.33, rise, "out"], [0.6, rise]])
	_add(sk, "land", [[0.0, crouch], [0.14, p(crouch, {"y": -0.6})], [0.34, p(crouch, {"y": -0.5}), "io"], [0.6, g, "io"]])
	_add(sk, "fly_up", [[0.0, rise], [0.5, p(rise, {"y": 0.08, "spine": Vector3(-19, 0, 0)})], [1.0, rise]], true)

	var hover := {"y": 0.0, "hip": Vector3(2, -12, 0), "spine": Vector3(0, 4, 0), "head": Vector3(2, 8, 0),
		"al": [Vector3(0.38, -0.92, 0.05), Vector3(0.12, -0.92, 0.32)], "ar": [Vector3(-0.38, -0.92, 0.05), Vector3(-0.12, -0.92, 0.32)],
		"ll": [Vector3(0.1, -0.98, 0.1), Vector3(0.02, -0.97, -0.22)], "lr": [Vector3(-0.12, -0.84, 0.5), Vector3(-0.05, -0.8, -0.58)]}
	var hover2 := p(hover, {"y": 0.07, "hip": Vector3(-2, -10, 1.5), "spine": Vector3(-5, 3, -1.5), "al": [Vector3(0.46, -0.88, 0.0), Vector3(0.18, -0.92, 0.28)],
		"ar": [Vector3(-0.46, -0.88, 0.0), Vector3(-0.18, -0.92, 0.28)], "ll": [Vector3(0.12, -0.98, 0.04), Vector3(0.03, -0.95, -0.3)], "lr": [Vector3(-0.13, -0.88, 0.42), Vector3(-0.05, -0.85, -0.5)]})
	_add(sk, "hover", [[0.0, hover], [1.0, hover2], [2.0, hover]], true)

	# cruzeiro: peito à frente, braços soltos para trás, uma perna flexionada
	var fly := {"y": 0.0, "hip": Vector3(52, 0, 0), "spine": Vector3(-14, 0, 0), "head": Vector3(-36, 0, 0),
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
	var brake := {"y": 0.0, "hip": Vector3(-28, 0, 0), "spine": Vector3(14, 0, 0), "head": Vector3(12, 0, 0),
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
	var d1 := p(g, {"y": -0.02, "hip": Vector3(10, 0, -30), "spine": Vector3(16, 0, -16), "head": Vector3(-8, 0, 24),
		"ll": [Vector3(0.3, -0.7, 0.6), Vector3(0.1, -0.7, -0.7)], "lr": [Vector3(-0.25, -0.95, 0.0), Vector3(-0.2, -0.95, -0.2)],
		"al": [Vector3(0.7, -0.5, 0.3), Vector3(0.1, 0.4, 0.9)], "ar": [Vector3(-0.85, -0.3, 0.0), Vector3(-0.5, 0.2, 0.8)]})
	var d2 := p(g, {"y": -0.3, "hip": Vector3(16, 0, 8), "spine": Vector3(20, 0, 8), "ll": [Vector3(0.6, -0.72, 0.3), Vector3(0.25, -0.9, -0.35)], "lr": [Vector3(-0.35, -0.7, 0.45), Vector3(-0.15, -0.8, -0.6)]})
	_add(sk, "dodge_l", [[0.0, g], [0.06, d0, "out"], [0.18, d1, "out"], [0.34, d2, "io"], [0.5, g, "io"]])
	_add(sk, "dodge_r", [[0.0, g], [0.06, mirror(d0), "out"], [0.18, mirror(d1), "out"], [0.34, mirror(d2), "io"], [0.5, g, "io"]])
	return cache


static func _ease(x: float, kind: String) -> float:
	match kind:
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
			gb = chest * rest
		elif n.begins_with("upperarm") or n.begins_with("lowerarm"):
			var d: Vector3 = pose["a" + side][0 if n.begins_with("upper") else 1]
			gb = _aim(sk, i, ("lowerarm_" if n.begins_with("upper") else "hand_") + side, gb, chest * d.normalized())
		elif n.begins_with("thigh") or n.begins_with("calf"):
			var d: Vector3 = pose["l" + side][0 if n.begins_with("thigh") else 1]
			gb = _aim(sk, i, ("calf_" if n.begins_with("thigh") else "foot_") + side, gb, hip * d.normalized())
		elif n.get_slice("_", 0) in FINGERS:
			# punho fechado
			var rest_local := sk.get_bone_rest(i).basis.orthonormalized()
			var parent_rest := sk.get_bone_global_rest(par).basis.orthonormalized()
			var delta := pg * parent_rest.inverse()
			var curl := Basis(Vector3(0, 0, 1), -1.35 if side == "l" else 1.35)
			gb = delta * curl * parent_rest * rest_local
		glob[i] = gb.orthonormalized()
		rots[i] = (pg.inverse() * glob[i]).orthonormalized().get_rotation_quaternion()
	return rots


static func _aim(sk: Skeleton3D, bone: int, child: String, gb: Basis, dir: Vector3) -> Basis:
	var c := sk.find_bone(child)
	var cur := (gb * sk.get_bone_rest(c).origin).normalized()
	return Basis(Quaternion(cur, dir)) * gb


static func _add(sk: Skeleton3D, anim_name: String, keys: Array, loop := false) -> void:
	var a := Animation.new()
	var length: float = keys[keys.size() - 1][0]
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var solved: Array = []
	for k in keys:
		solved.append(_solve(sk, k[1]))
	var pelvis := sk.find_bone("pelvis")
	var parent := sk.get_bone_global_rest(sk.get_bone_parent(pelvis))
	var tracks := {}
	for i in solved[0]:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, "Armature/Skeleton3D:" + sk.get_bone_name(i))
		tracks[i] = t
	var pt := a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pt, "Armature/Skeleton3D:pelvis")
	var steps := int(ceil(length * 30.0))
	for s in steps + 1:
		var time := minf(length, s / 30.0)
		var i0 := 0
		while i0 < keys.size() - 2 and time > keys[i0 + 1][0]:
			i0 += 1
		var span: float = keys[i0 + 1][0] - keys[i0][0]
		var kind: String = keys[i0 + 1][2] if keys[i0 + 1].size() > 2 else "io"
		var w := _ease(clampf((time - keys[i0][0]) / span, 0.0, 1.0), kind)
		for i in tracks:
			var q0: Quaternion = solved[i0][i]
			var q1: Quaternion = solved[i0 + 1][i]
			if q0.dot(q1) < 0.0:
				q1 = -q1
			var q := q0.slerp(q1, clampf(w, 0.0, 1.0))
			if w > 1.0:
				q = q1 * Quaternion.IDENTITY.slerp(q0.inverse() * q1, w - 1.0)
			a.rotation_track_insert_key(tracks[i], time, q.normalized())
		var y := lerpf(keys[i0][1]["y"], keys[i0 + 1][1]["y"], w)
		var pos := sk.get_bone_global_rest(pelvis).origin + Vector3(0, y, 0)
		a.position_track_insert_key(pt, time, parent.affine_inverse() * pos)
	cache.add_animation(anim_name, a)
