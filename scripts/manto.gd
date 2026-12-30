extends "res://scripts/pano.gd"
# O MANTO DO TRAILER: preto azulado, cobre os ombros e o corpo inteiro, capuz baixo sobre os olhos.
# Parado e andando ele fecha em volta do corpo; na briga, no voo e na corrida ele é jogado para trás e solta os braços.
const S_MANTO = preload("res://shaders/manto.gdshader")
const S_VULTO = preload("res://shaders/manto_miragem.gdshader")
const GW := 11
const GH := 8
const NU := 56
const NV := 74
# perfil do molde, de cima para baixo: altura, largura, fundo na frente, fundo atrás, centro, abertura da frente em graus
const Z := [1.893, 1.885, 1.86, 1.82, 1.76, 1.68, 1.60, 1.545, 1.505, 1.470, 1.435, 1.36, 1.20, 0.80, 0.40, 0.09]
const RX := [0.012, 0.045, 0.088, 0.122, 0.142, 0.147, 0.135, 0.132, 0.184, 0.230, 0.262, 0.290, 0.318, 0.355, 0.41, 0.46]
const RY := [0.014, 0.055, 0.108, 0.150, 0.176, 0.178, 0.160, 0.142, 0.142, 0.152, 0.165, 0.185, 0.220, 0.285, 0.35, 0.40]
const RB := [0.014, 0.055, 0.108, 0.150, 0.176, 0.190, 0.200, 0.206, 0.210, 0.204, 0.200, 0.204, 0.225, 0.285, 0.35, 0.40]
const CY := [0.030, 0.028, 0.022, 0.012, 0.004, 0.004, 0.012, 0.022, 0.030, 0.036, 0.036, 0.034, 0.03, 0.02, 0.02, 0.02]
const TZ := [1.9, 1.634, 1.627, 1.619, 1.610, 1.598, 1.582, 1.562, 1.540, 1.505, 1.47, 0.05]
const TH := [0.0, 0.0, 14.0, 30.0, 45.0, 55.0, 57.0, 46.0, 26.0, 8.0, 2.5, 1.0]
const FILAS := [1.42, 1.33, 1.17, 0.97, 0.76, 0.54, 0.31, 0.09]
static var malha: ArrayMesh
var fechado := PackedVector3Array()
var aberto := PackedVector3Array()
var abre := 0.0
var suja := 0.0
var larga := 1.0            # ombro de gente grande pede manto maior
var barra := 0.0
var vulto_m: ShaderMaterial = null


static func _em(zs: Array, l: Array, z: float) -> float:
	if z >= zs[0]:
		return l[0]
	for i in range(1, zs.size()):
		if z >= zs[i]:
			return lerpf(l[i], l[i - 1], (z - zs[i]) / (zs[i - 1] - zs[i]))
	return l[l.size() - 1]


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
	return Vector3(s * (rx + d), z, c * (r + d) - _em(Z, CY, z))


static func _faz() -> ArrayMesh:
	if malha:
		return malha
	var zs := []
	for j in NV:
		# metade das fileiras no capuz e no ombro, onde a forma é que manda
		zs.append(lerpf(1.893, 1.42, pow(j / 38.0, 0.9)) if j <= 38 else lerpf(1.42, 0.09, (j - 38) / float(NV - 1 - 38)))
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
			aberto.append(ponto(u, FILAS[j], 1.0, false) * esc)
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
			len_h[a] = fechado[a].distance_to(fechado[a + 1]) * f.model.scale.y if i < GW - 1 else 0.0


func quer_abrir() -> float:
	var sp := Vector2(f.velocity.x, f.velocity.z).length()
	if f.get("dead") == true or f.get("caido") == true:
		return 1.0
	if str(f.get("action") if f.get("action") != null else "") != "" or f.no_vento() or f.aura_size > 0.25 or f.get("armado") == true or f.get("guard_up") == true:
		return 1.0
	var pose: String = f.anim.assigned_animation
	if pose.begins_with("p/idle") or pose.begins_with("p/side_") or pose == "p/back" or pose.begins_with("p/lam_") or pose == "p/menu" or pose == "p/nada" or pose == "p/boia":
		return 1.0
	if pose in ["p/senta", "p/medita", "p/baixa", "p/deita"]:
		return 0.7      # sentado, o pano abre no joelho e escorre para trás
	return 0.75 * smoothstep(2.6, 6.0, sp)


func step(delta: float, caps: Array, air: Vector3, push: Vector3, gust: float, floor_y: float, hang := -9.0, gn := Vector3.UP) -> void:
	var quer := quer_abrir()
	if absf(quer - abre) > 0.002:
		abre = move_toward(abre, quer, delta * (4.5 if quer > abre else 1.4))
		_molda(abre)
	super(delta, caps, air, push, gust, floor_y, hang, gn)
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
	send(f.global_transform.basis)
	mat.set_shader_parameter("vento", f.wind)
	mat.set_shader_parameter("fase", gust)
	_suja(delta)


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


# vira vulto junto com o dono
func vira_vulto(m: ShaderMaterial) -> void:
	if mat.shader != S_VULTO:
		mat.shader = S_VULTO
	mat.set_shader_parameter("forca", m.get_shader_parameter("forca"))
	mat.set_shader_parameter("noite", m.get_shader_parameter("noite"))
