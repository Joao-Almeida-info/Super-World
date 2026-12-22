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

	# carregando ki: base aberta, punhos fechados, peito aberto, tremendo
	var chg := {"y": -0.2, "hip": Vector3(2, 0, 0), "spine": Vector3(6, 0, 0), "head": Vector3(-4, 0, 0),
		"al": [Vector3(0.65, -0.75, -0.1), Vector3(0.05, -0.35, 0.93)], "ar": [Vector3(-0.65, -0.75, -0.1), Vector3(-0.05, -0.35, 0.93)],
		"ll": [Vector3(0.55, -0.8, 0.2), Vector3(0.1, -0.95, -0.3)], "lr": [Vector3(-0.55, -0.8, 0.2), Vector3(-0.1, -0.95, -0.3)]}
	var chg2 := p(chg, {"y": -0.215, "spine": Vector3(-8, 2, 0), "head": Vector3(-20, -3, 0),
		"al": [Vector3(0.75, -0.65, -0.15), Vector3(0.12, -0.3, 0.94)], "ar": [Vector3(-0.75, -0.65, -0.15), Vector3(-0.12, -0.3, 0.94)]})
	_add(sk, "charge", [[0.0, chg], [0.07, p(chg2, {"y": -0.205})], [0.14, chg], [0.21, chg2], [0.28, chg]], true)

	# onda: energia reunida acima da cabeça, depois empurrada com as duas palmas
	var kc := {"y": -0.1, "hip": Vector3(-4, 0, 0), "spine": Vector3(-20, 0, 0), "head": Vector3(8, 0, 0),
		"al": [Vector3(0.45, 0.85, 0.1), Vector3(-0.45, 0.85, 0.15)], "ar": [Vector3(-0.45, 0.85, 0.1), Vector3(0.45, 0.85, 0.15)],
		"ll": [Vector3(0.4, -0.85, 0.35), Vector3(0.05, -0.95, -0.25)], "lr": [Vector3(-0.4, -0.85, -0.3), Vector3(-0.1, -0.9, -0.4)]}
	var kf := {"y": -0.2, "hip": Vector3(10, 0, 0), "spine": Vector3(12, 0, 0), "head": Vector3(-10, 0, 0),
		"al": [Vector3(-0.12, 0.0, 1.0), Vector3(-0.14, -0.02, 1.0)], "ar": [Vector3(0.12, -0.04, 1.0), Vector3(0.14, 0.0, 1.0)],
		"ll": [Vector3(0.35, -0.75, 0.55), Vector3(0.05, -1.0, -0.15)], "lr": [Vector3(-0.35, -0.8, -0.5), Vector3(-0.15, -0.8, -0.6)]}
	_add(sk, "beam_charge", [[0.0, g], [0.22, kc, "out"], [0.34, p(kc, {"y": -0.13})], [0.45, kc]])
	_add(sk, "beam_fire", [[0.0, kf], [0.06, p(kf, {"spine": Vector3(8, 0, 0)})], [0.12, kf]], true)

	# voo: agacha, explode para cima, e voa com as mãos para frente
	var crouch := {"y": -0.45, "hip": Vector3(25, 0, 0), "spine": Vector3(30, 0, 0), "head": Vector3(-35, 0, 0),
		"al": [Vector3(0.5, -0.7, -0.5), Vector3(0.2, -0.9, 0.3)], "ar": [Vector3(-0.5, -0.7, -0.5), Vector3(-0.2, -0.9, 0.3)],
		"ll": [Vector3(0.3, -0.35, 0.9), Vector3(0.05, -0.7, -0.7)], "lr": [Vector3(-0.3, -0.35, 0.9), Vector3(-0.05, -0.7, -0.7)]}
	var rise := {"y": 0.05, "hip": Vector3(-6, 0, 0), "spine": Vector3(-14, 0, 0), "head": Vector3(-25, 0, 0),
		"al": [Vector3(0.45, -0.9, -0.2), Vector3(0.3, -0.95, 0.1)], "ar": [Vector3(-0.45, -0.9, -0.2), Vector3(-0.3, -0.95, 0.1)],
		"ll": [Vector3(0.08, -1.0, 0.0), Vector3(0.0, -1.0, -0.1)], "lr": [Vector3(-0.1, -0.85, 0.45), Vector3(-0.05, -0.7, -0.7)]}
	_add(sk, "takeoff", [[0.0, g], [0.2, crouch, "out"], [0.32, rise, "out"], [0.6, rise]])
	var hover := {"y": 0.0, "hip": Vector3(4, -15, 0), "spine": Vector3(2, 0, 0), "head": Vector3(0, 12, 0),
		"al": [Vector3(0.4, -0.92, 0.0), Vector3(0.15, -0.9, 0.35)], "ar": [Vector3(-0.4, -0.92, 0.0), Vector3(-0.15, -0.9, 0.35)],
		"ll": [Vector3(0.1, -0.98, 0.12), Vector3(0.0, -0.97, -0.25)], "lr": [Vector3(-0.12, -0.8, 0.55), Vector3(-0.05, -0.75, -0.65)]}
	_add(sk, "hover", [[0.0, hover], [0.9, p(hover, {"y": 0.06, "spine": Vector3(-3, 0, 0)})], [1.8, hover]], true)
	var fly := {"y": 0.0, "hip": Vector3(78, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-55, 0, 0),
		"al": [Vector3(0.14, 1.0, 0.1), Vector3(0.02, 1.0, 0.06)], "ar": [Vector3(-0.14, 1.0, 0.1), Vector3(-0.02, 1.0, 0.06)],
		"ll": [Vector3(0.07, -1.0, 0.0), Vector3(0.04, -1.0, -0.08)], "lr": [Vector3(-0.09, -0.97, 0.22), Vector3(-0.05, -0.92, -0.38)]}
	var fly2 := p(fly, {"y": 0.03, "hip": Vector3(80, 0, 5), "ll": [Vector3(0.07, -1.0, 0.07), Vector3(0.04, -0.98, -0.18)],
		"lr": [Vector3(-0.09, -0.99, 0.12), Vector3(-0.05, -0.97, -0.25)]})
	_add(sk, "fly", [[0.0, fly], [0.5, fly2], [1.0, fly]], true)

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
