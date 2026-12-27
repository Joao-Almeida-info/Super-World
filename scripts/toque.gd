extends RefCounted
# O CORPO TEM PELE. Aqui se mede, no próprio modelo, a que distância do osso fica a pele (e a manga) em cada pedaço do braço e do tronco.
# Com isso dá para perguntar de qualquer ponto: está dentro ou fora do corpo? E dedo nenhum entra na carne.
const AX0 := 0.16
const AXP := 0.02
const NA := 30             # fatias do braço, do ombro ao punho
const Y0 := 0.94
const YP := 0.025
const NY := 24             # fatias do tronco
const G := 16              # direções em volta
const GORDO := 0.0075      # meia grossura de um dedo
static var tab := {}       # malha -> [braço, centro do braço, tronco, centro do tronco]
var f
var an
var bind := {}
var malhas: Array = []     # [tabela, folga]


func _init(quem) -> void:
	f = quem
	an = f.an


static func mede(nome: String, m: Mesh) -> Array:
	if tab.has(nome):
		return tab[nome]
	var br := PackedFloat32Array()
	br.resize(NA * G)
	var tr := PackedFloat32Array()
	tr.resize(NY * G)
	for i in m.get_surface_count():
		if (m as ArrayMesh).surface_get_name(i) in ["mao", "pe", "perna"]:
			continue
		var a := m.surface_get_arrays(i)
		if a[Mesh.ARRAY_CUSTOM0] == null:
			continue
		var c: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var passo: int = c.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for k in range(0, c.size(), passo):
			var x := absf(c[k])
			var y := c[k + 1]
			var z := c[k + 2]
			if y > 1.22 and x > AX0:
				var n := int((x - AX0) / AXP + 0.5)
				var dy := y - 1.42
				var dz := z + 0.035
				var g := int(fposmod(atan2(dz, dy) / TAU * G + 0.5, G))
				if n < NA:
					br[n * G + g] = maxf(br[n * G + g], sqrt(dy * dy + dz * dz))
			elif x < 0.24 and y > Y0:
				var n := int((y - Y0) / YP)
				if n < NY:
					var dz := z + 0.02
					var g := int(fposmod(atan2(dz, c[k]) / TAU * G + 0.5, G))
					tr[n * G + g] = maxf(tr[n * G + g], sqrt(c[k] * c[k] + dz * dz))
	# direção sem ponto nenhum: vale a média das vizinhas
	for t in [br, tr]:
		for n in t.size() / G:
			for g in G:
				if t[n * G + g] <= 0.0:
					t[n * G + g] = maxf(t[n * G + (g + 1) % G], t[n * G + (g + G - 1) % G])
	tab[nome] = [br, tr]
	return tab[nome]


static func _le(t: PackedFloat32Array, n: float, ang: float, tam: int) -> float:
	var i := clampi(int(floor(n)), 0, tam - 1)
	var j := mini(i + 1, tam - 1)
	var fn := clampf(n - i, 0.0, 1.0)
	var g := fposmod(ang / TAU * G, G)
	var a := int(g) % G
	var b := (a + 1) % G
	var fg: float = g - floorf(g)
	return lerpf(lerpf(t[i * G + a], t[i * G + b], fg), lerpf(t[j * G + a], t[j * G + b], fg), fn)


# guarda onde cada osso está agora
var vem := {}
func olha() -> void:
	_resto()
	for b in ["upperarm_l", "lowerarm_l", "upperarm_r", "lowerarm_r", "spine_02", "spine_03", "pelvis"]:
		if not bind.has(b):
			for i in f.body_mi.get_parent().get_child_count():
				var mi = f.body_mi.get_parent().get_child(i)
				if mi is MeshInstance3D and mi in an.nos and mi.skin:
					for k in mi.skin.get_bind_count():
						if String(mi.skin.get_bind_name(k)) == b or mi.skin.get_bind_bone(k) == f.skeleton.find_bone(b):
							bind[b] = mi.skin.get_bind_pose(k)
					break
		vem[b] = (f.skeleton.get_bone_global_pose(f.skeleton.find_bone(b)) * (bind[b] as Transform3D)).affine_inverse()


func olha_braco() -> void:
	for b in ["upperarm_l", "lowerarm_l"]:
		vem[b] = (f.skeleton.get_bone_global_pose(f.skeleton.find_bone(b)) * (bind[b] as Transform3D)).affine_inverse()


static func _sino(x: float, c: float, w: float) -> float:
	var d := (x - c) / w
	return exp(-d * d)


# quanto o ponto entrou no braço desse lado (negativo = está fora, a essa distância da pele)
func no_braco(p: Vector3, sd: String, so_cima := false) -> float:
	var pior := -1.0
	for b in (["upperarm_"] if so_cima else ["upperarm_", "lowerarm_"]):
		var q: Vector3 = (vem[b + sd] as Transform3D) * p
		var x := absf(q.x)
		if (b == "upperarm_" and (x < 0.17 or x > 0.45)) or (b == "lowerarm_" and (x < 0.43 or x > 0.72)):
			continue
		var dy := q.y - 1.42
		var dz := q.z + 0.035
		var ang := atan2(dz, dy)
		var r := 0.0
		for m in malhas:
			r = maxf(r, _le(m[0][0], (x - AX0) / AXP, ang, NA) + m[1] if x < m[2] else 0.0)
		r += an.porte_v.x * (_sino(x, 0.32, 0.10) + 0.75 * _sino(x, 0.52, 0.09) + 0.55 * _sino(x, 0.19, 0.05)) * smoothstep(0.74, 0.62, x)
		pior = maxf(pior, r - sqrt(dy * dy + dz * dz))
	return pior


func no_tronco(p: Vector3) -> float:
	if p.distance_squared_to(ce) > 0.25:
		return -1.0
	var q: Vector3 = (vem["spine_03"] as Transform3D) * p
	if q.y < 1.24:
		# da cintura para baixo quem manda é o quadril: medir pela inclinação do peito errava centímetros
		var b: Vector3 = (vem["pelvis"] as Transform3D) * p
		q = q.lerp(b, smoothstep(1.24, 1.06, b.y))
	if q.y < Y0 or q.y > 1.50:
		return -1.0
	var dz := q.z + 0.02
	var r := 0.0
	for m in malhas:
		r = maxf(r, _le(m[0][1], (q.y - Y0) / YP, atan2(dz, q.x), NY) + m[1])
	r += an.porte_v.y * _sino(q.y, 1.36, 0.10) + an.porte_v.z * _sino(q.y, 1.08, 0.15)
	r = maxf(r, _cinto(atan2(dz, q.x), q.y))
	return r - sqrt(q.x * q.x + dz * dz)


# distância do eixo até a pele (com roupa) num ângulo e numa altura do corpo em pé: 0 = lado esquerdo, +PI/2 = frente
func raio(ang: float, y: float) -> float:
	var r := 0.0
	for m in malhas:
		r = maxf(r, _le(m[0][1], (y - Y0) / YP, ang, NY) + m[1])
	return maxf(r + an.porte_v.y * _sino(y, 1.36, 0.10) + an.porte_v.z * _sino(y, 1.08, 0.15), _cinto(ang, y))


# o cinto fica por fora da roupa
func _cinto(ang: float, y: float) -> float:
	var c: Vector4 = an.cinto_v
	if c.x == 0.0 or absf(y - c.x) > c.w * 0.5 + 0.012:
		return 0.0
	return c.y * c.z / maxf(sqrt(pow(c.z * cos(ang), 2.0) + pow(c.y * sin(ang), 2.0)), 0.01) + 0.004


# ------------------------------------------------ o corpo inteiro, para qualquer pose
func _osso(b: String) -> Vector3:
	return f.skeleton.get_bone_global_pose(f.skeleton.find_bone(b)).origin


var ca := Vector3.ZERO       # centro da cabeça
var co := []                 # coxas: [quadril, joelho]
var ce := Vector3.ZERO
func _resto() -> void:
	ce = (_osso("spine_03") + _osso("pelvis")) * 0.5
	var g: Transform3D = f.skeleton.get_bone_global_pose(f.skeleton.find_bone("Head"))
	ca = g.origin + (g.origin - _osso("neck_01")).normalized() * 0.075
	co = [[_osso("thigh_l"), _osso("calf_l")], [_osso("thigh_r"), _osso("calf_r")]]


# quanto o ponto da mão desse lado entrou em alguma coisa
func entrou(p: Vector3, sd: String) -> float:
	var m := maxf(no_tronco(p), no_braco(p, "r" if sd == "l" else "l"))
	m = maxf(m, 0.098 - p.distance_to(ca))
	for c in co:
		m = maxf(m, _coxa(p, c))
	return m


func _coxa(p: Vector3, c: Array) -> float:
	var q := Geometry3D.get_closest_point_to_segment(p, c[0], c[1])
	var k: float = q.distance_to(c[0]) / maxf((c[1] as Vector3).distance_to(c[0]), 0.01)
	return lerpf(0.090, 0.062, k) + an.porte_v.w * 0.8 - p.distance_to(q)


# vetor que tira uma bola de raio r de dentro do corpo (zero = já está fora)
func empurra(p: Vector3, r: float, sd: String, com_braco := true) -> Vector3:
	var o := "r" if sd == "l" else "l"
	var pior := 0.0
	var n := Vector3.ZERO
	var d := no_tronco(p) + r
	if d > pior:
		pior = d
		n = p - Geometry3D.get_closest_point_to_segment(p, _osso("pelvis"), _osso("neck_01"))
	d = 0.098 + r - p.distance_to(ca)
	if d > pior:
		pior = d
		n = p - ca
	for c in co:
		d = _coxa(p, c) + r
		if d > pior:
			pior = d
			n = p - Geometry3D.get_closest_point_to_segment(p, c[0], c[1])
	d = no_braco(p, o) + r if com_braco else 0.0
	if d > pior:
		pior = d
		var a := _osso("upperarm_" + o)
		var b := _osso("lowerarm_" + o)
		var c := _osso("hand_" + o)
		var q1 := Geometry3D.get_closest_point_to_segment(p, a, b)
		var q2 := Geometry3D.get_closest_point_to_segment(p, b, c)
		n = p - (q1 if p.distance_to(q1) < p.distance_to(q2) else q2)
	return n.normalized() * pior
