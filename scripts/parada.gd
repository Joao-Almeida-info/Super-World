extends RefCounted
# PARAR DE ANDAR E DE CORRER. Quando a pessoa solta o direcional, ele planeja os últimos passos: onde cada pé pousa, quando,
# e o corpo chega junto. O pé que pousou fica preso naquele ponto do chão até sair de novo: nada escorrega.
#   andando: termina o passo e junta o outro pé
#   correndo: crava o calcanhar na frente com o corpo para trás, um passo curto, e junta
#   em disparada: derrapa com os dois pés e o corpo baixo, e só depois dá os últimos passos
# O tronco e os braços são as poses p/para_a, p/para_c e p/para_d (poses.gd); as pernas são daqui.
const K := 1.25                  # curva da freada: segura mais no começo
var f                            # o corpo
var on := false                  # ainda mandando na velocidade
var w := 0.0                     # quanto manda nas pernas
var t := 0.0
var T := 0.6
var D := 0.5
var v0 := 0.0
var rumo := Vector3.ZERO
var jeito := "a"
var frente := "r"                # o pé que está no ar e vai ser cravado
var passos: Array = []           # [pé, começa, pousa, quanto à frente do corpo (INF: lugar da pose parada), altura]
var pe := {}                     # pé -> {"p": onde está preso, "de": de onde saiu, "i": passo em curso, "leva": anda com o corpo}
var solta_s := 0.0               # até quando os pés derrapam
var queda := 0.0
var pousou := {}
var poeira := 0.0


func _init(corpo) -> void:
	f = corpo


func comeca(vel: Vector2, gelo: bool) -> void:
	v0 = vel.length()
	rumo = Vector3(vel.x, 0, vel.y) / v0
	jeito = "a" if v0 < 2.4 else ("c" if v0 < 8.0 else "d")
	T = clampf(0.56 + 0.024 * v0, 0.58, 1.0) * (1.7 if gelo else 1.0)
	if gelo and v0 > 2.4:
		jeito = "d"
	D = v0 * T / (K + 1.0)
	t = 0.0
	on = true
	w = 1.0
	queda = 0.0
	pousou = {}
	var S: Transform3D = f.skeleton.global_transform
	var z := {}
	pe = {}
	for sd in ["l", "r"]:
		var a: Vector3 = S * f.skeleton.get_bone_global_pose(f.skeleton.find_bone("foot_" + sd)).origin
		z[sd] = a.y
		pe[sd] = {"p": a, "de": a, "i": -1, "leva": false, "alt": a.y - f.global_position.y}
	# quem está mais alto é o pé no ar: é ele que vai para a frente
	frente = "l" if z["l"] > z["r"] else "r"
	var tras := "r" if frente == "l" else "l"
	solta_s = 0.0
	if jeito == "a":
		passos = [[frente, 0.0, 0.26, INF, 0.05], [tras, 0.24, 0.58, INF, 0.06]]
	elif jeito == "c":
		passos = [[frente, 0.0, 0.16, 0.30 + 0.018 * v0, 0.05], [tras, 0.10, 0.40, INF, 0.13], [frente, 0.40, 0.68, INF, 0.07]]
	else:
		solta_s = T * (1.0 - pow(minf(2.8 / v0, 1.0), 1.0 / K))
		passos = [[frente, 0.0, 0.13, 0.46, 0.05], [tras, 0.05, 0.24, -0.20, 0.10], [tras, solta_s, solta_s + 0.24, INF, 0.09], [frente, solta_s + 0.22, solta_s + 0.48, INF, 0.07]]


func acaba() -> float:
	return maxf(T, float(passos[-1][2]))


# quanto já andou até a hora x
func andou(x: float) -> float:
	return D * (1.0 - pow(1.0 - clampf(x / T, 0.0, 1.0), K + 1.0))


func vel(dt: float) -> Vector3:
	var de := andou(t)
	t += dt
	if t >= acaba():
		on = false
	return rumo * ((andou(t) - de) / maxf(dt, 0.0001))


func pose() -> String:
	return "p/para_%s%s" % ["e" if jeito == "d" and solta_s > 0.57 else jeito, frente]


func derrapa() -> bool:
	return on and jeito == "d" and t > 0.10 and t < solta_s


# as pernas largam: voltou a andar, levou golpe, pulou
func larga() -> void:
	on = false
	if w >= 1.0:
		w = 0.99


func perna(delta: float) -> void:
	var sk: Skeleton3D = f.skeleton
	var S: Transform3D = sk.global_transform
	var k: float = f.model.scale.y
	var falta := andou(T) - andou(t)          # o que o corpo ainda vai andar
	var lado := rumo.cross(Vector3.UP)
	var alvos := {}
	var incl := {}
	for sd in ["l", "r"]:
		var q: Dictionary = pe[sd]
		var fi := sk.find_bone("foot_" + sd)
		var clipe: Vector3 = S * sk.get_bone_global_pose(fi).origin
		# em que passo este pé está
		var i := -1
		for n in passos.size():
			if passos[n][0] == sd and t >= passos[n][1]:
				i = n
		if i != q["i"]:
			q["i"] = i
			q["de"] = q["p"]
		var inc := 0.0
		if i >= 0:
			var ps: Array = passos[i]
			var u := clampf((t - ps[1]) / maxf(ps[2] - ps[1], 0.01), 0.0, 1.0)
			var s := 1.0 if sd == "r" else -1.0
			if u < 1.0 or not pousou.has(i):
				var alvo: Vector3
				if is_inf(ps[3]):
					alvo = clipe + rumo * falta          # o lugar em que a pose parada quer o pé, já contando o que falta andar
				else:
					alvo = f.global_position + rumo * (andou(ps[2]) - andou(t) + float(ps[3]) * k) + lado * 0.095 * s * k
				alvo.y = f._floor(f.get_world_3d().direct_space_state, alvo) + 0.088 * k
				var e := u * u * (3.0 - 2.0 * u)
				var de: Vector3 = q["de"]
				q["p"] = de.lerp(alvo, e)
				q["p"].y = lerpf(de.y, alvo.y, e) + sin(u * PI) * float(ps[4]) * k
				# o pé sai de ponta e chega de calcanhar
				inc = lerpf(0.55, 0.0, smoothstep(0.0, 0.45, u)) - (0.42 if not is_inf(ps[3]) and float(ps[3]) > 0.0 else 0.12) * smoothstep(0.55, 0.95, u)
				if u >= 1.0:
					pousou[i] = t
					f.passo.emit(sd, Vector3(alvo.x, alvo.y - 0.088 * k, alvo.z))
					f.mola_v = maxf(f.mola_v, 0.25 + minf(v0, 9.0) * (0.10 if ps[4] > 0.0 and n_forte(i) else 0.03))
			elif pousou.has(i):
				inc = -(0.42 if not is_inf(ps[3]) and float(ps[3]) > 0.0 else 0.12) * (1.0 - smoothstep(0.0, 0.10, t - float(pousou[i])))
				# na derrapada a sola desliza junto com o corpo, de propósito
				if jeito == "d" and i < 2 and t < solta_s:
					q["p"] += rumo * (andou(t) - andou(maxf(t - delta, 0.0)))
					q["p"].y = f._floor(f.get_world_3d().direct_space_state, q["p"]) + 0.088 * k
		alvos[sd] = q["p"]
		incl[sd] = inc
	# o quadril desce o que for preciso para a perna alcançar
	var quer := 0.0
	for sd in ["l", "r"]:
		var H: Vector3 = S * sk.get_bone_global_pose(sk.find_bone("thigh_" + sd)).origin
		var C: Vector3 = S * sk.get_bone_global_pose(sk.find_bone("calf_" + sd)).origin
		var A: Vector3 = S * sk.get_bone_global_pose(sk.find_bone("foot_" + sd)).origin
		var L := (H.distance_to(C) + C.distance_to(A)) * 0.992
		var g: Vector3 = alvos[sd]
		var h := Vector2(H.x - g.x, H.z - g.z).length()
		var no_ar: bool = pe[sd]["i"] >= 0 and not pousou.has(pe[sd]["i"]) or pe[sd]["i"] < 0
		var maxi_y := g.y + sqrt(maxf(L * L - h * h, 0.09))
		quer = maxf(quer, (H.y - maxi_y) * (0.35 if no_ar else 1.0))
		# perna de trás esticada: o calcanhar sobe e quem segura é a ponta
		if h > L * 0.55 and (g - f.global_position).dot(rumo) < 0.0:
			incl[sd] = maxf(incl[sd], clampf((h / L - 0.55) * 2.2, 0.0, 0.9))
			g.y += clampf((h / L - 0.55) * 0.35, 0.0, 0.14) * k
			alvos[sd] = g
	queda = lerpf(queda, clampf(quer, 0.0, 0.20 * k), 1.0 - exp(-20.0 * delta))
	if not on and w < 1.0:
		w = move_toward(w, 0.0, delta / 0.16)
	f.model.position.y -= queda * w
	S = sk.global_transform
	var Si := S.affine_inverse()
	for sd in ["l", "r"]:
		var fi := sk.find_bone("foot_" + sd)
		var a: Vector3 = S * sk.get_bone_global_pose(fi).origin
		var g: Vector3 = a.lerp(alvos[sd], smoothstep(0.0, 1.0, w))
		var n := (Vector3.UP + rumo * tan(clampf(incl[sd], -0.6, 0.95))).normalized()
		f._leg(sd, fi, Si * g, (Si.basis * n).normalized(), w)


func n_forte(i: int) -> bool:
	return i == 0 and jeito != "a"
