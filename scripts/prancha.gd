extends Node3D
# A ESPADA QUE CARREGA: humano não voa com o corpo, voa em pé na lâmina.
# Ela mora nas costas. Quando ele sobe, ela sai girando, passa por trás e entra embaixo do pé. Quando ele pisa no chão, ela volta.
const Look = preload("res://scripts/look.gd")
static var malhas := []
var f                       # de quem é
var k := 0.0                # 0 nas costas, 1 embaixo do pé
var v_mola := Vector3.ZERO  # o peso dele afunda a lâmina, e ela devolve
var afunda := 0.0
var af_v := 0.0
var ligada := false
var antes := 0.0
var longe := true          # na primeira vez ela não está nas costas: atende ao chamado e vem do céu
var pe_l := -1
var pe_r := -1
var costas := -1
var atras := Vector3.ZERO   # onde ela está quando ele é arrancado de cima
var desvio := Vector3.ZERO
var brilho: StandardMaterial3D
# --- na mão: menor, do tamanho de quem segura. Só cresce quando precisa carregar alguém
const NA_MAO := 0.78
const Rastro = preload("res://scripts/rastro_lamina.gd")
const Poses = preload("res://scripts/poses.gd")
var mao := 0.0              # 1 na mão direita
var tam := NA_MAO
var pesada := false
var mao_r := -1
var rastro: MeshInstance3D
var partes: Array = []


func monta(dono) -> void:
	f = dono
	pe_l = f.skeleton.find_bone("foot_l")
	pe_r = f.skeleton.find_bone("foot_r")
	costas = f.skeleton.find_bone("spine_03")
	mao_r = f.skeleton.find_bone("hand_r")
	rastro = Rastro.new()
	add_child(rastro)
	top_level = true
	var id := ""
	var pai = f.get_parent()
	if pai and pai.get("player") == f and pai.get("progress"):
		id = pai.progress.espada
	brilho = StandardMaterial3D.new()
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilho.cull_mode = BaseMaterial3D.CULL_DISABLED
	veste(id)


var corpo_e: Node3D
var luz_e := Color(0.62, 0.90, 1.0)
func veste(id: String) -> void:
	if corpo_e:
		corpo_e.queue_free()
	corpo_e = modelo(id, f, brilho)
	add_child(corpo_e)
	luz_e = Espadas.de(id)["luz"]
	pesada = Espadas.de(id).get("pesada", false)
	tam = NA_MAO * float(Espadas.de(id).get("tam", 1.0))
	rastro.tinta(pesada)
	brilho.albedo_color = luz_e


# a espada pronta, para ficar na mão de alguém ou cravada no chão
const Espadas = preload("res://scripts/espadas.gd")
static func modelo(id: String, quem, sulco: StandardMaterial3D = null) -> Node3D:
	var e: Dictionary = Espadas.de(id)
	var n := Node3D.new()
	var k: Array = [e["larg"], e["curva"]]
	var lam := _lamina(k[0], k[1])
	if malhas.is_empty():
		malhas = [_tubo([[-0.44, 0.030, 0.012], [-0.45, 0.100, 0.021], [-0.468, 0.118, 0.022], [-0.486, 0.100, 0.022], [-0.500, 0.026, 0.018]]),
			_tubo([[-0.495, 0.018, 0.016], [-0.56, 0.0205, 0.018], [-0.62, 0.018, 0.016], [-0.70, 0.0205, 0.018], [-0.79, 0.017, 0.015]]), _tubo([[-0.785, 0.006, 0.006], [-0.795, 0.027, 0.024], [-0.815, 0.030, 0.027], [-0.835, 0.020, 0.018], [-0.842, 0.002, 0.002]]), _sulco()]
	var cor: Array = e["cor"]
	quem._part(n, lam, quem._plain(cor[0], 0.0, false, 0.0))
	quem._part(n, malhas[0], quem._plain(cor[1], 0.0, false, 0.0))
	quem._part(n, malhas[1], quem._plain(cor[2], 0.0, false, 0.0))
	quem._part(n, malhas[2], quem._plain(cor[1], 0.0, false, 0.0))
	preload("res://scripts/objetos.gd").funde(n)
	if sulco == null:
		sulco = StandardMaterial3D.new()
		sulco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sulco.cull_mode = BaseMaterial3D.CULL_DISABLED
		sulco.albedo_color = e["luz"]
	if e.get("pesada", false):
		# só o fio dela tem luz
		var s := MeshInstance3D.new()
		s.mesh = _fio(k[0], k[1])
		s.material_override = sulco
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(s)
	if float(e["curva"]) == 0.0:
		var s := MeshInstance3D.new()
		s.mesh = malhas[3]
		s.material_override = sulco
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(s)
	return n


static func _lamina(larg := 1.0, curva := 0.0) -> ArrayMesh:
	# ponta em +Z. Corte: fio, bisel, dorso alto com um sulco no meio
	var perfil := [Vector2(-1, 0), Vector2(-0.70, 0.62), Vector2(-0.14, 1.0), Vector2(0.14, 1.0), Vector2(0.70, 0.62), Vector2(1, 0), Vector2(0.70, -0.62), Vector2(0.14, -1.0), Vector2(-0.14, -1.0), Vector2(-0.70, -0.62)]
	var fatias: Array = []
	for i in 7:
		var u := i / 6.0
		fatias.append([lerpf(1.0, 0.80, u), 0.064 * pow(sin(u * PI * 0.5), 0.8), 0.010 * minf(1.0, u * 1.5 + 0.1)])
	for z in ([0.5, 0.2, -0.1] if curva != 0.0 else [0.2]):
		fatias.append([z, 0.061, 0.011])
	fatias.append([-0.46, 0.057, 0.012])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := perfil.size()
	for i in fatias.size() - 1:
		for j in n:
			var q := []
			for par in [[i, j], [i, (j + 1) % n], [i + 1, (j + 1) % n], [i + 1, j]]:
				var a: Array = fatias[par[0]]
				var p: Vector2 = perfil[par[1]]
				var t: float = (float(a[0]) + 0.46) / 1.46
				q.append(Vector3(p.x * maxf(a[1] * larg, 0.0005) + curva * t * t, p.y * a[2] * (0.6 + 0.4 * larg), a[0]))
			for t in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[t])
	st.generate_normals()
	return st.commit()


static func _fio(larg: float, curva: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 33:
		var z := lerpf(-0.42, 0.995, i / 32.0)
		var u := clampf((1.0 - z) / 0.20, 0.0, 1.0)
		var w: float = (0.064 * pow(sin(u * PI * 0.5), 0.8) if z > 0.8 else lerpf(0.057, 0.064, (z + 0.46) / 1.26)) * larg
		var t := (z + 0.46) / 1.46
		var x := -w + curva * t * t
		for v in 2:
			st.add_vertex(Vector3(x + (-0.0035 if v == 0 else 0.0095), 0.0, z))
	return st.commit()


static func _tubo(pts: Array) -> ArrayMesh:      # [z, raio de lado, raio de altura]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		for j in 12:
			var q := []
			for par in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var a: float = TAU * par[1] / 12.0
				q.append(Vector3(cos(a) * pts[par[0]][1], sin(a) * pts[par[0]][2], pts[par[0]][0]))
			for t in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[t])
	st.generate_normals()
	return st.commit()


static func _sulco() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in [0.0128, -0.0128]:
		var q := [Vector3(-0.0045, y, -0.40), Vector3(0.0045, y, -0.40), Vector3(0.0015, y * 0.92, 0.72), Vector3(-0.0015, y * 0.92, 0.72)]
		for t in ([0, 2, 1, 0, 3, 2] if y < 0.0 else [0, 1, 2, 0, 2, 3]):
			st.add_vertex(q[t])
	st.generate_normals()
	return st.commit()


func _process(delta: float) -> void:
	if f == null or not is_instance_valid(f):
		return
	visible = f.is_visible_in_tree() and f.visible
	var em_pe: bool = String(f.anim.assigned_animation).begins_with("p/esp_")
	var no_ar: bool = em_pe or f.get("flying") == true and f.get("race") in ["Humano", null] and not f.dead
	if f.get("action") == "takeoff" and float(f.t) > 0.12:
		no_ar = true            # ele ainda está agachando e ela já vem
	ligada = no_ar
	var onde: float = f.anim.current_animation_position if f.anim.current_animation == "p/esp_monta" else 0.0
	if onde >= 0.24 and antes < 0.24:
		af_v = -2.6             # o peso chega na lâmina: ela cede, o metal reclama
		var m = f.get_parent()
		if m and m.get("fx"):
			m.fx.sound("pano", 0.75, -3.0)
			m.fx.ring(f.global_position, Color(0.75, 0.93, 1.0, 0.5), 2.2, 0.35)
			if m.get("player") == f:
				m.ajustes.buzz(22)
	antes = onde
	k = move_toward(k, 1.0 if ligada else 0.0, delta * ((3.0 if longe else 4.2) if ligada else 3.0))
	if k >= 1.0:
		longe = false
	elif longe and k <= 0.0:
		visible = false
	var an := String(f.anim.assigned_animation)
	var na_mao: bool = an.begins_with("p/lam_") or f.armado and not no_ar and f.get("action") in [null, "", "atk", "dodge", "dash", "hurt", "saca", "brake", "land", "leap"]
	if na_mao:
		visible = f.is_visible_in_tree() and f.visible
		longe = false
	var gesto: String = an if an in ["p/lam_saca", "p/lam_guarda"] else f.porte
	var gt: float = f.anim.current_animation_position if gesto == an else f.porte_t
	if gesto == "p/lam_saca" and mao <= 0.0 and gt < 0.15:
		na_mao = false           # a mão ainda está indo buscar
	elif gesto == "p/lam_guarda" and not no_ar:
		na_mao = gt < 0.24       # só larga quando chega no ombro
	mao = move_toward(mao, 1.0 if na_mao else 0.0, delta * (9.0 if na_mao else 4.5))
	af_v += (-afunda * 190.0 - af_v * 11.0) * delta
	afunda += af_v * delta
	var g: Transform3D = f.skeleton.global_transform
	var esc: float = g.basis.y.length()
	var b := g.basis.orthonormalized()
	# embaixo do pé: entre os dois tornozelos, na direção em que ele olha
	var meio: Vector3 = g * Vector3(0.0, -0.013, 0.0)      # no meio de um golpe o pé sai, ela espera no lugar
	if em_pe and k > 0.8:
		meio = meio.lerp((g * f.skeleton.get_bone_global_pose(pe_l).origin + g * f.skeleton.get_bone_global_pose(pe_r).origin) * 0.5 - b.y * 0.100 * esc - b.z * 0.04 * esc, 0.5)
	# pancada: ele sai da lâmina, ela fica para trás e corre atrás dele
	if em_pe or k < 1.0:
		desvio = desvio * exp(-12.0 * delta) if desvio.length() < 9.0 else Vector3.ZERO
		atras = meio + desvio
	else:
		atras = atras.lerp(meio, 1.0 - exp(-5.0 * delta))
		desvio = atras - meio
	var pe := Transform3D(b, atras + b.y * afunda)
	# nas costas: atravessada, cabo por cima do ombro direito
	var e: Transform3D = g * f.skeleton.get_bone_global_pose(costas) * f.skeleton.get_bone_global_rest(costas).affine_inverse()
	var eb := e.basis.orthonormalized()
	var alvo := tam             # tamanho nas costas e na mão
	var nas := Transform3D(eb * Basis(Vector3.BACK, 0.62) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, 0.0), e * Vector3(0.05, 1.16, -0.205))
	if k <= 0.0:
		global_transform = nas.scaled_local(Vector3.ONE * esc * alvo)
	elif k >= 1.0:
		global_transform = pe.scaled_local(Vector3.ONE * esc)
	else:
		# no caminho ela dá a volta por fora, girando
		var u := k * k * (3.0 - 2.0 * k)
		var fora := b * Vector3(-0.55, 0.05, -0.75) * sin(u * PI)
		if longe:
			nas = Transform3D(pe.basis, g * Vector3(-7.0, 11.0, -17.0))
			fora = Vector3.ZERO
		var rb := Basis(nas.basis.get_rotation_quaternion().slerp(pe.basis.get_rotation_quaternion(), u)) * Basis(Vector3.UP, TAU * (1.0 - u))
		global_transform = Transform3D(rb, nas.origin.lerp(pe.origin, u) + fora).scaled_local(Vector3.ONE * esc * lerpf(1.0 if longe else alvo, 1.0, u))
	var corta := false
	if mao > 0.0:
		var m := pega()
		var us := mao * mao * (3.0 - 2.0 * mao)
		if mao >= 1.0:
			global_transform = m.scaled_local(Vector3.ONE * esc * alvo)
		else:
			var g0 := global_transform
			var s0 := g0.basis.x.length()
			global_transform = Transform3D(Basis(g0.basis.orthonormalized().get_rotation_quaternion().slerp(m.basis.get_rotation_quaternion(), us)), g0.origin.lerp(m.origin, us)).scaled_local(Vector3.ONE * lerpf(s0, esc * alvo, us))
		var n := an.trim_prefix("p/")
		if mao >= 0.9 and n.begins_with("lam_") and Poses.times.has(n) and f.anim.is_playing():
			var tm: Array = Poses.times[n]
			var x: float = f.anim.current_animation_position
			corta = not n in ["lam_6", "lam_n6"] and x > tm[0] + (tm[1] - tm[0]) * 0.25 and x < tm[2] + 0.02
	if corta or not rastro.pts.is_empty():
		rastro.cor(cor_corte())
		rastro.anda(global_transform, corta, (0.16 if pesada else 0.30) * esc * alvo, (1.38 if pesada else 1.0) * esc * alvo, 0.0 if f.hold > 0.0 else delta)
	brilho.albedo_color = luz_e * (0.35 + 0.75 * maxf(k, 1.6 if corta else 0.0))


func cor_corte() -> Color:
	if not pesada:
		return tinta(luz_e)      # cada espada corta com a luz dela
	return tinta(f.aura_color if f.get("aura_color") is Color else Color(0.35, 0.7, 1.0))


static func tinta(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s, 0.35, 0.85), maxf(c.v, 0.85))


# o lugar da espada dentro da mão direita fechada
func pega() -> Transform3D:
	var sk: Skeleton3D = f.skeleton
	var h: Transform3D = sk.global_transform * sk.get_bone_global_pose(mao_r)
	var esc: float = sk.global_transform.basis.y.length()
	var b: Basis = h.basis.orthonormalized() * sk.get_bone_global_rest(mao_r).basis.orthonormalized().inverse()
	return Transform3D(b, h.origin + b * Vector3(-0.082, -0.030, 0.010) * esc + b.z * 0.575 * tam * esc)
