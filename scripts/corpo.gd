extends RefCounted
# Corpo guiado: diz-se onde estão quadril, mãos, pés e cabeça NO LUGAR, e os ossos se resolvem.
# Dois corpos no mesmo espaço: o punho encosta de verdade no rosto do outro, e o joelho fica no chão.
# Tudo em metros, no espaço da cena. Frente do corpo parado = +Z, cima = +Y, esquerda = +X.
var a                      # ator
var sk: Skeleton3D
var cena: Node3D           # de quem são as coordenadas
var R := {}                # rotação de cada osso em relação ao corpo parado (espaço do esqueleto)
var P := {}                # origem de cada osso
var G := Transform3D()     # cena -> esqueleto
var E := 1.0               # metros da cena por metro do esqueleto


func _init(ator, onde: Node3D) -> void:
	a = ator
	sk = ator.skeleton
	cena = onde


func _i(n: String) -> int:
	return sk.find_bone(n)


func _rest(n: String) -> Vector3:
	return sk.get_bone_global_rest(_i(n)).origin


func comeca() -> void:
	G = sk.global_transform.affine_inverse() * cena.global_transform
	E = 1.0 / G.basis.get_scale().x
	R.clear()
	P.clear()


# ponto e direção da cena para dentro do esqueleto
func _p(v: Vector3) -> Vector3:
	return G * v


func _b(b: Basis) -> Basis:
	return (G.basis.orthonormalized() * b).orthonormalized()


func _d(v: Vector3) -> Vector3:
	return (G.basis.orthonormalized() * v).normalized()


# grava o osso: rotação contada do corpo parado
func _poe(n: String, r: Basis) -> void:
	var i := _i(n)
	var pai := sk.get_bone_parent(i)
	var pn := sk.get_bone_name(pai) if pai >= 0 else ""
	R[n] = r
	var pb: Basis = sk.get_bone_global_pose(pai).basis.orthonormalized() if pai >= 0 else Basis()
	var g := r * sk.get_bone_global_rest(i).basis.orthonormalized()
	sk.set_bone_pose_rotation(i, (pb.inverse() * g).orthonormalized().get_rotation_quaternion())
	if pn != "" and R.has(pn) and P.has(pn):
		P[n] = P[pn] + (R[pn] as Basis) * (_rest(n) - _rest(pn))


func quadril(pos: Vector3, b: Basis) -> void:
	var i := _i("pelvis")
	var pai := sk.get_bone_parent(i)
	var pg := sk.get_bone_global_pose(pai)
	var p := _p(pos)
	sk.set_bone_pose_position(i, pg.affine_inverse() * p)
	P["pelvis"] = p
	_poe("pelvis", _b(b))
	P["pelvis"] = p


# tronco: cada vértebra soma um pedaço da curva (graus: para a frente, giro, para o lado), no eixo do próprio corpo
func tronco(v: Vector3, partes := [0.30, 0.34, 0.36]) -> void:
	var r: Basis = R["pelvis"]
	var k := 0
	for n in ["spine_01", "spine_02", "spine_03"]:
		r = r * _euler(v * partes[k])
		_poe(n, r)
		k += 1


func cabeca(v: Vector3) -> void:
	var r: Basis = R["spine_03"]
	r = r * _euler(v * 0.38)
	_poe("neck_01", r)
	r = r * _euler(v * 0.62)
	_poe("Head", r)


# cabeça olhando para um ponto da cena, com um tombo a mais
func cabeca_para(alvo: Vector3, mais := Vector3.ZERO, max_g := 70.0) -> void:
	var r: Basis = R["spine_03"]
	var h: Vector3 = P["spine_03"] + r * (_rest("Head") - _rest("spine_03"))
	var d := (r.inverse() * (_p(alvo) - h)).normalized()
	var y := clampf(rad_to_deg(atan2(d.x, d.z)), -max_g, max_g)
	var x := clampf(-rad_to_deg(asin(clampf(d.y, -1.0, 1.0))), -55.0, 55.0)
	cabeca(Vector3(x, y, 0) + mais)


func _euler(v: Vector3) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(v.y)) * Basis(Vector3.RIGHT, deg_to_rad(v.x)) * Basis(Vector3.BACK, deg_to_rad(v.z))


# giro que leva o par (direção do osso, eixo da dobra) parado para o novo
static func _par(d0: Vector3, e0: Vector3, d1: Vector3, e1: Vector3) -> Basis:
	e0 = (e0 - d0 * e0.dot(d0)).normalized()
	e1 = (e1 - d1 * e1.dot(d1)).normalized()
	var A := Basis(d0, e0, d0.cross(e0))
	var B := Basis(d1, e1, d1.cross(e1))
	return (B * A.transposed()).orthonormalized()


func _dois(raiz: Vector3, alvo: Vector3, dobra: Vector3, l1: float, l2: float) -> Array:
	var d := alvo - raiz
	var L := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.997)
	var u := d.normalized()
	var h := dobra - u * dobra.dot(u)
	h = h.normalized() if h.length() > 0.01 else u.cross(Vector3.RIGHT).normalized()
	var co := clampf((l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L), -1.0, 1.0)
	return [raiz + u * l1 * co + h * l1 * sqrt(1.0 - co * co), raiz + u * L]


# braço: onde o PUNHO (meio dos nós dos dedos) fica, para onde o cotovelo aponta, para onde vão os dedos e as costas da mão
func braco(sd: String, alvo: Vector3, cotovelo: Vector3, dedos: Vector3, costas: Vector3, fecha: float, ombro := Vector3.ZERO, solto := 0.0) -> void:
	var s := 1.0 if sd == "l" else -1.0
	_poe("clavicle_" + sd, (R["spine_03"] as Basis) * Basis(Vector3.BACK, deg_to_rad(ombro.z * s)) * Basis(Vector3.UP, deg_to_rad(ombro.y * s)))
	var U := "upperarm_" + sd
	var F := "lowerarm_" + sd
	var H := "hand_" + sd
	var sh: Vector3 = P["clavicle_" + sd] + (R["clavicle_" + sd] as Basis) * (_rest(U) - _rest("clavicle_" + sd))
	var fd := _d(dedos)
	if solto < 0.0:
		# soco: o punho fica na linha do antebraço, que é o que aguenta a pancada
		var la := _rest(U).distance_to(_rest(F))
		var lb := _rest(F).distance_to(_rest(H))
		for n in 3:
			var e: Vector3 = _dois(sh, _p(alvo) - fd * 0.082, _d(cotovelo), la, lb)[0]
			fd = (_p(alvo) - e).normalized()
	var cb := _d(costas)
	cb = (cb - fd * cb.dot(fd)).normalized()
	var pulso := _p(alvo) - fd * 0.082
	var l1 := _rest(U).distance_to(_rest(F))
	var l2 := _rest(F).distance_to(_rest(H))
	var q := _dois(sh, pulso, _d(cotovelo), l1, l2)
	var el: Vector3 = q[0]
	var wr: Vector3 = q[1]
	# parado: braço para o lado, palma para baixo; o cotovelo dobra para a frente (+Z), eixo da dobra = cima
	var d0 := (_rest(F) - _rest(U)).normalized()
	var d1 := (_rest(H) - _rest(F)).normalized()
	var u1 := (el - sh).normalized()
	var u2 := (wr - el).normalized()
	var ex := u1.cross(u2)
	if ex.length() < 0.03:
		ex = u1.cross(-_d(cotovelo))
	ex = ex.normalized()
	# no corpo parado, dobrar o cotovelo leva a mão para +Z: eixo = d x Z
	var e0 := d0.cross(Vector3(0, 0, 1)).normalized()
	P[U] = sh
	_poe(U, _par(d0, e0, u1, ex))
	P[U] = sh
	var hand0 := Basis(d1, Vector3.UP, d1.cross(Vector3.UP))
	var hand1 := Basis(fd, cb, fd.cross(cb))
	var rh := (hand1 * hand0.transposed()).orthonormalized()
	# o antebraço torce metade do caminho até a mão
	var rf := _par(d1, d1.cross(Vector3(0, 0, 1)).normalized(), u2, ex)
	var tw := (rf.inverse() * rh).get_rotation_quaternion()
	var ang := wrapf(2.0 * atan2(Vector3(tw.x, tw.y, tw.z).dot(d1), tw.w), -PI, PI)
	rf = rf * Basis(d1, clampf(ang, -2.4, 2.4) * 0.6)
	_poe(F, rf)
	P[F] = el
	if solto > 0.0:
		rh = Basis(rh.get_rotation_quaternion().slerp(rf.get_rotation_quaternion(), solto))
	_poe(H, rh)
	P[H] = wr
	if solto < 0.0 or fecha >= 0.95:
		_punho(sd)
	else:
		a._fingers(sd, fecha)


# perna: onde fica o TORNOZELO, para onde o joelho aponta, para onde vai a ponta do pé e para onde olha o peito do pé
func perna(sd: String, tornozelo: Vector3, joelho: Vector3, ponta: Vector3, peito: Vector3) -> void:
	var U := "thigh_" + sd
	var F := "calf_" + sd
	var H := "foot_" + sd
	var hp: Vector3 = P["pelvis"] + (R["pelvis"] as Basis) * (_rest(U) - _rest("pelvis"))
	var l1 := _rest(U).distance_to(_rest(F))
	var l2 := _rest(F).distance_to(_rest(H))
	var q := _dois(hp, _p(tornozelo), _d(joelho), l1, l2)
	var kn: Vector3 = q[0]
	var an: Vector3 = q[1]
	var d0 := (_rest(F) - _rest(U)).normalized()
	var d1 := (_rest(H) - _rest(F)).normalized()
	var u1 := (kn - hp).normalized()
	var u2 := (an - kn).normalized()
	# o joelho dobra para trás: eixo = coxa x canela
	var ex := u1.cross(u2)
	if ex.length() < 0.03:
		ex = u1.cross(-_d(joelho))
	ex = ex.normalized()
	var e0 := d0.cross(Vector3(0, 0, -1)).normalized()
	P[U] = hp
	_poe(U, _par(d0, e0, u1, ex))
	P[U] = hp
	_poe(F, _par(d1, d1.cross(Vector3(0, 0, -1)).normalized(), u2, ex))
	P[F] = kn
	var pt := _d(ponta)
	var pe := _d(peito)
	pe = (pe - pt * pe.dot(pt)).normalized()
	var f0 := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 0, 1).cross(Vector3(0, 1, 0)))
	_poe(H, (Basis(pt, pe, pt.cross(pe)) * f0.transposed()).orthonormalized())
	P[H] = an
	_poe("ball_" + sd, R[H])


# onde ficou um osso, de volta no espaço da cena
func onde(n: String, soma := Vector3.ZERO) -> Vector3:
	return G.affine_inverse() * (P[n] + (R[n] as Basis) * soma)


# punho de bater: quatro dedos enrolados até a palma, nós alinhados, polegar por cima
const PUNHO := {"index": [84.0, 94.0, 40.0], "middle": [84.0, 96.0, 42.0], "ring": [86.0, 96.0, 42.0], "pinky": [88.0, 94.0, 40.0]}
func _punho(sd: String) -> void:
	a._fingers(sd, 1.0)
	for f in PUNHO:
		# os dedos parados abrem em leque; no punho todos enrolam no mesmo eixo, o da largura da mão
		var raiz := _rest(f + "_01_" + sd)
		var d0 := (_rest(f + "_02_" + sd) - raiz).normalized()
		var reto := Basis(Quaternion(d0, Vector3(signf(d0.x), 0, 0)))
		for j in 3:
			var i := _i("%s_0%d_%s" % [f, j + 1, sd])
			if i < 0:
				continue
			var pr := sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.orthonormalized()
			var c := Basis(Vector3(0, 0, 1), deg_to_rad(PUNHO[f][j]) * (-1.0 if sd == "l" else 1.0))
			if j == 0:
				c = c * reto
			sk.set_bone_pose_rotation(i, (pr.inverse() * c * pr * sk.get_bone_rest(i).basis.orthonormalized()).get_rotation_quaternion())
	# polegar: deita atravessado por cima dos dedos do meio, encostado neles
	var acc := Basis()
	for j in 3:
		var i := _i("thumb_0%d_%s" % [j + 1, sd])
		var g := _rest("thumb_0%d_%s" % [j + 1, sd])
		var d: Vector3 = (_rest("thumb_0%d_%s" % [j + 2, sd]) - g).normalized() if j < 2 else (g - _rest("thumb_02_" + sd)).normalized()
		var para := (POLEGAR[j] as Vector3).normalized() * Vector3(1.0 if sd == "l" else -1.0, 1.0, 1.0)
		var c := Basis(Quaternion(d, (acc.inverse() * para).normalized()))
		acc = acc * c
		var pr := sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.orthonormalized()
		sk.set_bone_pose_rotation(i, (pr.inverse() * c * pr * sk.get_bone_rest(i).basis.orthonormalized()).get_rotation_quaternion())


static var POLEGAR := [Vector3(0.50, -0.70, -0.10), Vector3(0.18, -0.02, -0.96), Vector3(-0.38, 0.30, -0.85)]


# dedos levados para trás, contra a junta: só os pedidos, em graus na primeira junta
func dobra_dedos(sd: String, quais: Array, graus: float) -> void:
	for f in quais:
		for j in 2:
			var i := _i("%s_0%d_%s" % [f, j + 1, sd])
			if i < 0:
				continue
			var pr := sk.get_bone_global_rest(sk.get_bone_parent(i)).basis.orthonormalized()
			var c := Basis(Vector3(0, 0, 1), deg_to_rad(-graus * (1.0 if j == 0 else 0.25)) * (-1.0 if sd == "l" else 1.0))
			sk.set_bone_pose_rotation(i, (pr.inverse() * c * pr * sk.get_bone_rest(i).basis.orthonormalized()).get_rotation_quaternion())
