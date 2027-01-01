extends "res://scripts/pano.gd"
# O MANTO DO TRAILER: preto azulado, cobre os ombros e o corpo inteiro, capuz baixo sobre os olhos.
# Parado e andando ele fecha em volta do corpo; na briga, no voo e na corrida ele é jogado para trás e solta os braços.
const S_MANTO = preload("res://shaders/manto.gdshader")
const GW := 11
const GH := 8
const NU := 56
const NV := 74
# perfil do molde, de cima para baixo: altura, largura, fundo na frente, fundo atrás, centro, abertura da frente em graus
const Z := [1.893, 1.885, 1.86, 1.82, 1.76, 1.68, 1.60, 1.545, 1.505, 1.470, 1.435, 1.36, 1.20, 0.80, 0.46, 0.25]
const RX := [0.012, 0.045, 0.088, 0.122, 0.142, 0.147, 0.135, 0.132, 0.184, 0.230, 0.262, 0.290, 0.312, 0.335, 0.360, 0.385]
const RY := [0.014, 0.055, 0.108, 0.150, 0.176, 0.178, 0.160, 0.142, 0.142, 0.152, 0.165, 0.185, 0.220, 0.265, 0.300, 0.325]
const RB := [0.014, 0.055, 0.108, 0.150, 0.176, 0.190, 0.200, 0.206, 0.210, 0.204, 0.200, 0.204, 0.232, 0.275, 0.315, 0.345]
const CY := [0.030, 0.028, 0.022, 0.012, 0.004, 0.004, 0.012, 0.022, 0.030, 0.036, 0.036, 0.034, 0.03, 0.02, 0.02, 0.02]
const TZ := [1.9, 1.634, 1.627, 1.619, 1.610, 1.598, 1.582, 1.562, 1.540, 1.505, 1.47, 1.36, 0.05]
const TH := [0.0, 0.0, 14.0, 30.0, 45.0, 55.0, 57.0, 46.0, 26.0, 4.0, 0.0, -7.0, -11.0]      # abaixo de zero, uma aba passa por cima da outra
const FILAS := [1.42, 1.33, 1.17, 0.99, 0.80, 0.61, 0.43, 0.25]
static var malha: ArrayMesh
var fechado := PackedVector3Array()
var aberto := PackedVector3Array()
var abre := 0.0
var suja := 0.0
var larga := 1.0            # ombro de gente grande pede manto maior
var barra := 0.0
var calma := 0.0            # relógio lento: o pano grosso nunca treme
var rumo_v := Vector3.ZERO
var corre := 0.0             # 0 andando, 1 na corrida
var inclina := Vector3.ZERO # para onde o manto inteiro está pendendo
var vulto_m: ShaderMaterial = null


static func _em(zs: Array, l: Array, z: float) -> float:
	if z >= zs[0]:
		return l[0]
	for i in range(1, zs.size()):
		if z >= zs[i]:
			return lerpf(l[i], l[i - 1], (z - zs[i]) / (zs[i - 1] - zs[i]))
	return l[l.size() - 1]


func molde(k: int) -> Vector3:
	return fechado[k].lerp(aberto[k], abre)


func _separa() -> void:
	pass             # o manto separa depois, com as abas já juntas


# um ponto do molde. u vai de uma beira da frente à outra, dando a volta pelas costas
static func ponto(u: float, z: float, abr: float, fino := true) -> Vector3:
	var th := deg_to_rad(_em(TZ, TH, z))
	var t := lerpf(th, TAU - th, u)
	if abr > 0.0:
		t = PI + (t - PI) * (1.0 - 0.60 * abr * smoothstep(1.515, 1.40, z))
	var c := cos(t)
	var s := sin(t)
	var rx := _em(Z, RX, z)
	var ry := _em(Z, RY, z) + 0.016 * exp(-pow((z - 1.638) / 0.04, 2.0)) - 0.022 * exp(-pow((z - 1.76) / 0.05, 2.0))
	var rb := _em(Z, RB, z)
	var r := ry if c >= 0.0 else rb + (ry - rb) * clampf(1.0 + c * 1.5, 0.0, 1.0)
	var d := 0.0
	if fino and z > 1.52:
		# dobra macia do pano que sobra no capuz, e a beira que avança
		var a := t - TAU if t > PI else t
		var g := z - 1.66
		var fz := clampf((1.87 - z) / 0.08, 0.0, 1.0) * clampf((z - 1.52) / 0.05, 0.0, 1.0)
		d = fz * (0.013 * (pow(absf(sin(a * 2.3 + g * 17.0 + 0.9 * sin(a * 1.7 + 1.0))), 0.65) - 0.68) + 0.010 * (pow(absf(sin(a * 1.6 - g * 26.0 + 2.1 + 0.7 * sin(g * 22.0))), 0.7) - 0.66)) * (1.0 - 0.55 * exp(-pow(a / 0.30, 2.0)))
		d += 0.030 * clampf((z - 1.52) / 0.1, 0.0, 1.0) * exp(-pow((absf(a) - th) / 0.35, 2.0)) * clampf((1.86 - z) / 0.06, 0.0, 1.0)
	if th < 0.0 and abr < 0.5:
		d += 0.016 * (1.0 - u) * smoothstep(0.16, 0.0, minf(u, 1.0 - u)) - 0.010 * smoothstep(0.84, 1.0, u)      # a de cima fica por fora
	return Vector3(s * (rx + d), z, c * (r + d) - _em(Z, CY, z))


static func _faz() -> ArrayMesh:
	if malha:
		return malha
	var zs := []
	for j in NV:
		# metade das fileiras no capuz e no ombro, onde a forma é que manda
		zs.append(lerpf(1.893, 1.42, pow(j / 38.0, 0.9)) if j <= 38 else lerpf(1.42, 0.25, (j - 38) / float(NV - 1 - 38)))
	var v := PackedVector3Array()
	var ab := PackedFloat32Array()
	var u1 := PackedVector2Array()
	var u2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in NV:
		var z: float = zs[j]
		var fy := 0.0
		for i in range(1, GH):
			if z < FILAS[i - 1]:
				fy = i - 1 + clampf((FILAS[i - 1] - z) / (FILAS[i - 1] - FILAS[i]), 0.0, 1.0)
		for i in NU:
			var u := float(i) / (NU - 1)
			v.append(ponto(u, z, 0.0))
			var o := ponto(u, z, 1.0)
			ab.append_array([o.x, o.y, o.z])
			u1.append(Vector2(u, smoothstep(1.50, 1.61, z)))
			u2.append(Vector2(u * (GW - 1), fy))
			if i < NU - 1 and j < NV - 1:
				var a := j * NU + i
				idx.append_array([a, a + 1, a + NU, a + 1, a + NU + 1, a + NU])
	var n := PackedVector3Array()
	n.resize(v.size())
	for k in range(0, idx.size(), 3):
		var c := (v[idx[k + 2]] - v[idx[k]]).cross(v[idx[k + 1]] - v[idx[k]])
		for q2 in 3:
			n[idx[k + q2]] += c
	for j in NV:      # a costura da frente do capuz fecha lisa
		var a := j * NU
		if _em(TZ, TH, zs[j]) < 0.5:
			var m := n[a] + n[a + NU - 1]
			n[a] = m
			n[a + NU - 1] = m
	for k in n.size():
		n[k] = n[k].normalized()
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	A[Mesh.ARRAY_TEX_UV] = u1
	A[Mesh.ARRAY_TEX_UV2] = u2
	A[Mesh.ARRAY_CUSTOM0] = ab
	A[Mesh.ARRAY_INDEX] = idx
	malha = ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return malha


func veste(fighter) -> void:
	f = fighter
	bone = f.skeleton.find_bone("spine_03")
	gw = GW
	gh = GH
	rest_inv = f.skeleton.get_bone_global_rest(bone).affine_inverse()
	var br: Vector3 = f.skeleton.get_bone_global_rest(f.skeleton.find_bone("upperarm_l")).origin
	larga = clampf((absf(br.x) + 0.074 + f.thick) / 0.262, 0.94, 1.5)
	mat.set_shader_parameter("larga", larga)
	var esc := Vector3(larga, 1, larga)
	for j in GH:
		for i in GW:
			var u := float(i) / (GW - 1)
			fechado.append(ponto(u, FILAS[j], 0.0, false) * esc)
			# jogado para trás ele junta: desce estreito, em dobras, e não em sino
			aberto.append(ponto(u, FILAS[j], 1.0, false) * Vector3(larga * lerpf(1.0, 0.55, maxf(j - 1, 0) / 6.0), 1, larga))
	rest.resize(GW * GH)
	q.resize(GW * GH)
	old.resize(GW * GH)
	len_v.resize(GW * GH)
	len_h.resize(GW * GH)
	_molda(0.0)
	stiff = 0.045
	fix = 2
	light = 0.35      # lã grossa: pesa, e a barra volta para o tornozelo
	shrink = 0.35
	mat.shader = S_MANTO
	material_override = mat
	mesh = _faz()
	custom_aabb = AABB(Vector3(-2, -1.5, -2), Vector3(4, 4.5, 4))


# fechado ou jogado para trás: muda onde ele prende, e o pano corre atrás
func _molda(k: float) -> void:
	for i in rest.size():
		rest[i] = rest_inv * fechado[i].lerp(aberto[i], k)
	for j in GH:
		for i in GW:
			var a := j * GW + i
			len_v[a] = fechado[a].distance_to(fechado[a - GW]) * f.model.scale.y if j > 0 else 0.0
			len_h[a] = fechado[a].lerp(aberto[a], k).distance_to(fechado[a + 1].lerp(aberto[a + 1], k)) * f.model.scale.y if i < GW - 1 else 0.0


func quer_abrir() -> float:
	if f.get("dead") == true or f.get("caido") == true:
		return 0.55
	# lâmina na mão pede espaço: o manto vai para trás dos ombros e o lado fica livre para o corte
	if f.get("armado") == true and f.is_on_floor():
		return 0.9
	# na briga e no voo a frente se afasta e o braço sai; o ombro e as costas continuam cobertos
	if str(f.get("action") if f.get("action") != null else "") != "" or f.aura_size > 0.25 or f.get("armado") == true or f.get("guard_up") == true:
		return 0.55
	if f.get("solta_braco") == true:
		return 0.42
	var pose: String = f.anim.assigned_animation
	if pose.begins_with("p/idle") or pose.begins_with("p/side_") or pose == "p/back" or pose.begins_with("p/lam_") or pose == "p/menu" or pose == "p/nada" or pose == "p/boia":
		return 0.55
	if pose in ["p/senta", "p/medita", "p/baixa", "p/deita"]:
		return 0.5      # sentado, o pano abre no joelho e escorre para trás
	if f.no_vento():
		return 0.0
	return 0.0                # andando e correndo ele fica fechado, sem fresta (pedido do João)


func step(delta: float, caps: Array, air: Vector3, push: Vector3, gust: float, floor_y: float, hang := -9.0, gn := Vector3.UP) -> void:
	corre = lerpf(corre, smoothstep(2.6, 7.0, Vector2(f.velocity.x, f.velocity.z).length()) if not f.no_vento() else 0.0, 1.0 - exp(-4.0 * delta))
	var quer := quer_abrir()
	if absf(quer - abre) > 0.002:
		abre = move_toward(abre, quer, delta * (4.5 if quer > abre else 1.4))
		_molda(abre)
	calma = fmod(calma + minf(delta, 0.05) * (0.9 + 0.9 * minf(f.wind, 1.6)), TAU * 100.0)
	_pende(delta, air)
	var junto := 1.0 - abre
	super(delta, caps, air * lerpf(1.0, 0.30, junto), push * lerpf(1.0, 0.35, junto), calma, floor_y, hang, gn)
	# o ombro que mexe empurra até a parte presa
	for k in GW * fix:
		for c in caps:
			if c.size() == 3 and c[2] > 0.0:
				var ab: Vector3 = c[1] - c[0]
				var p := q[k]
				var o: Vector3 = p - (c[0] + ab * clampf((p - c[0]).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0))
				var l := o.length()
				if l < c[2] and l > 0.001:
					q[k] = p + o * ((c[2] - l) / l)
	_por_fora()
	_junta_abas()
	_aparta(f.manto_coisas(abre), true)
	send(f.global_transform.basis)
	mat.set_shader_parameter("vento", f.wind)
	mat.set_shader_parameter("fase", calma)
	_suja(delta)


# Pano pesado no vento não bate na barra: ele pende inteiro, numa linha só do ombro ao pé,
# e uma onda comprida desce por ele devagar
func _pende(delta: float, air: Vector3) -> void:
	var quer := (Vector3(air.x, 0, air.z) * lerpf(0.056, 0.080, corre)).limit_length(lerpf(0.34, 0.46, corre))
	# e nunca pende parado: vai e volta de lado, sem pressa
	quer += Vector3(-quer.z, 0, quer.x) * 0.38 * (1.0 - 0.7 * corre) * sin(calma * 0.55) + quer * 0.22 * (1.0 - 0.5 * corre) * sin(calma * 0.8 + 1.0)
	inclina = inclina.lerp(quer, 1.0 - exp(-1.5 * delta))
	if fresh:
		return
	if f.no_vento():
		_voa(delta, air)
		return
	var basis_f: Basis = f.global_transform.basis
	var base: Transform3D = Transform3D(basis_f, Vector3.ZERO) * f.model.transform * f.skeleton.transform
	var xf: Transform3D = base * f.skeleton.get_bone_global_pose(bone)
	var pe: Transform3D = base * f.skeleton.get_bone_global_rest(bone)      # o corpo balança ao andar; a barra pende do ombro, não do quadril
	pe.origin = pe.origin.lerp(xf.origin, 0.6)
	var forca := inclina.length()
	var rumo := inclina / forca if forca > 0.001 else Vector3.ZERO
	var a := (1.0 - exp(-13.0 * delta)) * (1.0 - abre)
	var junto := smoothstep(0.7, 0.55, abre)
	for j in range(fix, GH):
		var s := (j - 1.0) / (GH - 2.0)
		var onda_j := minf(1.0, s * 2.6)
		for i in GW:
			var k := j * GW + i
			var home: Vector3 = (xf * rest[k]).lerp(pe * rest[k], s * 0.7)
			var n := Vector3(home.x - xf.origin.x, 0, home.z - xf.origin.z).normalized()
			var lado := n.dot(rumo)
			# de onde o vento vem o pano encosta no corpo; do outro lado ele enche
			var alvo := home + inclina * s * (1.0 + 0.35 * maxf(lado, 0.0))
			# na corrida a barra sobe com o ar e solta a passada; a onda corre mais
			alvo.y += s * s * forca * (0.10 + 0.34 * corre)
			alvo += n * corre * 0.028 * s * sin(calma * 3.6 - j * 0.9 + i * 1.1)
			alvo += n * (onda_j * (0.012 + 0.13 * forca) * sin(calma - j * 0.62 + i * 0.75) + (0.16 if lado > 0.0 else 0.03) * forca * lado * sin(PI * minf(s * 0.8 + 0.1, 1.0)))
			var novo := q[k].lerp(alvo, a)
			# perna e mão empurram o pano por dentro, e ele contorna sem deixar passar
			var fora := 0.0
			for m in f.manto_pts:
				var mp: Vector3 = m[0]
				var dy: float = absf(novo.y - mp.y)
				if dy < 0.46:
					var falta: float = (mp.x - xf.origin.x) * n.x + (mp.z - xf.origin.z) * n.z + m[1] - ((novo.x - xf.origin.x) * n.x + (novo.z - xf.origin.z) * n.z)
					if falta > 0.0:
						fora = maxf(fora, falta * smoothstep(0.46, 0.16, dy))
			novo += n * fora * junto
			old[k] = old[k].lerp(novo, 0.35 * (1.0 - abre)) + (novo - q[k]) * 0.65
			q[k] = novo


# a palavra final: depois que o pano puxou de volta, a perna e a mão ainda ficam do lado de dentro
func _por_fora() -> void:
	var junto := smoothstep(0.7, 0.55, abre)
	if junto <= 0.0 or fresh or f.no_vento():
		return
	var xf: Transform3D = Transform3D(f.global_transform.basis, Vector3.ZERO) * f.model.transform * f.skeleton.transform * f.skeleton.get_bone_global_pose(bone)
	for k in range(GW * fix, q.size()):
		var n := Vector3(q[k].x - xf.origin.x, 0, q[k].z - xf.origin.z)
		var r := n.length()
		n /= maxf(r, 0.001)
		var fora := 0.0
		for m in f.manto_pts:
			var dy: float = absf(q[k].y - m[0].y)
			if dy < 0.30:
				var v := Vector3(m[0].x - xf.origin.x, 0, m[0].z - xf.origin.z)
				# só empurra quem está na frente do que empurra, não o pano do lado
				var l := absf(v.x * n.z - v.z * n.x)
				fora = maxf(fora, (v.dot(n) + m[1] - r) * smoothstep(0.30, 0.10, dy) * smoothstep(m[1] + 0.22, m[1], l))
		if fora > 0.0:
			q[k] += n * fora * junto
			old[k] += n * fora * junto * 0.6


# fechado, as duas beiras da frente são uma só: o que empurra uma empurra a outra
func _junta_abas() -> void:
	var k := 1.0 - smoothstep(0.0, 0.25, abre)
	if k <= 0.0 or fresh:
		return
	var basis_f: Basis = f.global_transform.basis * f.model.transform.basis
	var frente: Vector3 = (basis_f * Vector3(0, 0, 1)).normalized()
	for j in range(1, GH):
		for par in [[0, GW - 1, 0], [1, GW - 2, 1]]:
			var a: int = j * GW + par[0]
			var b: int = j * GW + par[1]
			# a distância que elas têm no molde, virada para onde o corpo está
			var d: Vector3 = basis_f * (fechado[a] - fechado[b])
			var erro := (q[a] - q[b]) - d
			# quem está mais para fora manda: se a perna empurrou uma, a outra vai junto
			var w: float = k * (1.0 if par[2] == 0 else 0.5)
			var fa := clampf(0.5 - erro.dot(frente) * 25.0, 0.0, 1.0)
			q[a] -= erro * w * fa
			q[b] += erro * w * (1.0 - fa)
			old[a] -= erro * w * fa
			old[b] += erro * w * (1.0 - fa)


# no ar ele continua em volta do corpo, esticado para onde o vento corre
func _voa(delta: float, air: Vector3) -> void:
	var forca := smoothstep(1.0, 6.0, air.length())
	rumo_v = rumo_v.lerp(air.normalized() * forca, 1.0 - exp(-3.5 * delta))
	var sc: float = f.model.scale.y
	var xf: Transform3D = Transform3D(f.global_transform.basis, Vector3.ZERO) * f.model.transform * f.skeleton.transform * f.skeleton.get_bone_global_pose(bone)
	var d := (Vector3.DOWN * lerpf(0.8, 0.06, smoothstep(0.15, 0.8, f.jato)) + rumo_v * 1.15).normalized()
	var c0: Vector3 = xf * (rest_inv * Vector3(0, FILAS[1], -0.034))
	var a := 1.0 - exp(-8.0 * delta)
	for j in range(fix, GH):
		var s := (j - 1.0) / (GH - 2.0)
		var meio: Vector3 = c0 + d * ((FILAS[1] - FILAS[j]) * sc)
		var eixo := rest_inv * Vector3(0, FILAS[j], -0.03)
		for i in GW:
			var k := j * GW + i
			var rad: Vector3 = xf.basis * (rest[k] - eixo)
			rad -= d * rad.dot(d) * s
			var alvo: Vector3 = meio + rad * lerpf(1.0, 0.72, s)
			alvo += rad.normalized() * (0.015 + 0.055 * s) * sin(calma * 2.8 - s * 4.0 + i * 0.7) * (0.4 + 0.6 * forca) * sc
			var novo := q[k].lerp(alvo, a)
			old[k] = old[k].lerp(novo, 0.35 * a) + (novo - q[k]) * 0.6
			q[k] = novo


# a neve junta aos poucos, a barra arrasta a do chão; correr e brigar sacode, e longe do frio derrete
func _suja(delta: float) -> void:
	var w = f.world_ref
	if w == null:
		return
	var pl := int(w.planet)
	var frio: bool = w.frio > 0.5 and f.global_position.y < 260.0
	var areia: bool = pl == 1
	var sp: float = f.velocity.length()
	var mexe := clampf((sp - 5.0) / 9.0, 0.0, 1.0) + (0.8 if abre > 0.9 else 0.0)
	if frio:
		suja = clampf(suja + delta * (0.016 - 0.09 * mexe * maxf(suja - 0.18, 0.0)), 0.0, 1.0)
		barra = move_toward(barra, 1.0, delta * 0.05 * clampf(sp, 0.0, 3.0)) if f.grounded else move_toward(barra, 0.3, delta * 0.1)
	else:
		suja = move_toward(suja, 0.0, delta * 0.035)
		barra = move_toward(barra, 0.8 if areia and f.grounded else 0.0, delta * (0.03 * clampf(sp, 0.0, 3.0) if areia else 0.03))
	mat.set_shader_parameter("suja", suja)
	mat.set_shader_parameter("barra", barra)
	mat.set_shader_parameter("sujo", Color(0.90, 0.94, 1.0) if frio or not areia else Color(0.72, 0.42, 0.24))


func send(basis_f: Basis) -> void:
	var inv := basis_f.inverse()
	var out := PackedVector3Array()
	out.resize(88)
	for k in q.size():
		out[k] = inv * q[k]
	var base: Transform3D = f.model.transform * f.skeleton.transform
	var hb: int = f.skeleton.find_bone("Head")
	mat.set_shader_parameter("pts", out)
	mat.set_shader_parameter("abre", abre)
	mat.set_shader_parameter("m_peito", base * f.skeleton.get_bone_global_pose(bone) * rest_inv)
	mat.set_shader_parameter("m_head", base * f.skeleton.get_bone_global_pose(hb) * f.skeleton.get_bone_global_rest(hb).affine_inverse())
