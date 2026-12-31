extends Node3D
# A ESPADA QUE CARREGA: humano não voa com o corpo, voa em pé na lâmina.
# Ela mora nas costas. Quando ele sobe, ela sai girando, passa por trás e entra embaixo do pé. Quando ele pisa no chão, ela volta.
const Forja = preload("res://scripts/forja.gd")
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
var rastro2: MeshInstance3D
var partes: Array = []


func monta(dono) -> void:
	f = dono
	pe_l = f.skeleton.find_bone("foot_l")
	pe_r = f.skeleton.find_bone("foot_r")
	costas = f.skeleton.find_bone("spine_03")
	mao_r = f.skeleton.find_bone("hand_r")
	rastro = Rastro.new()
	add_child(rastro)
	rastro2 = Rastro.new()
	add_child(rastro2)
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
var par: Node3D              # a segunda lâmina, de quem luta com duas
var casas: Array = []        # as bainhas: ficam no corpo mesmo com a lâmina fora
var dorme := "costas"
var letra := "v"
const Estilos = preload("res://scripts/estilos.gd")
var luz_e := Color(0.62, 0.90, 1.0)
func veste(id: String) -> void:
	if corpo_e:
		corpo_e.queue_free()
	corpo_e = modelo(id, f, brilho)
	add_child(corpo_e)
	for q in casas + [par]:
		if q:
			q.queue_free()
	casas.clear()
	par = null
	dorme = Forja.DORME.get(id, "costas")
	letra = Estilos.LETRA.get(id, "v")
	if letra == "f":
		par = modelo(id, f, brilho)
		add_child(par)
		par.top_level = true
	for i in (2 if par else 1):
		var c := Forja.junta(f, Forja.casa(id), Espadas.de(id)["cor"], brilho)
		add_child(c)
		c.top_level = true
		casas.append(c)
	luz_e = Espadas.de(id)["luz"]
	pesada = Espadas.de(id).get("pesada", false)
	tam = NA_MAO * float(Espadas.de(id).get("tam", 1.0))
	for q in [rastro, rastro2]:
		q.tinta(letra)
	brilho.albedo_color = luz_e


# a espada pronta, para ficar na mão de alguém ou cravada no chão
const Espadas = preload("res://scripts/espadas.gd")
static func modelo(id: String, quem, sulco: StandardMaterial3D = null) -> Node3D:
	return Forja.junta(quem, Forja.pecas(id), Espadas.de(id)["cor"], sulco if sulco else _luz(Espadas.de(id)["luz"]))


static func _luz(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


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
	var gesto: String = an if an.begins_with("p/lam_") and (an.ends_with("saca") or an.ends_with("guarda")) else f.porte
	var gt: float = f.anim.current_animation_position if gesto == an else f.porte_t
	if gesto.ends_with("saca") and mao <= 0.0 and gt < 0.15:
		na_mao = false           # a mão ainda está indo buscar
	elif gesto.ends_with("guarda") and not no_ar:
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
	var alvo := tam             # tamanho guardada e na mão
	var nas := descansa(1.0)
	var vis: bool = f.is_visible_in_tree() and f.visible and f.model.visible
	for i in casas.size():
		casas[i].visible = vis
		if vis:
			casas[i].global_transform = (nas if i == 0 else descansa(-1.0)).scaled_local(Vector3.ONE * esc * alvo)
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
	if par:
		var pl: Transform3D = descansa(-1.0).scaled_local(Vector3.ONE * esc * alvo)
		if k > 0.0:
			pl = pl.interpolate_with(global_transform * Transform3D(Basis(), Vector3(0.12, 0, -0.04)), k)
		if mao > 0.0:
			pl = pl.interpolate_with(pega_e().scaled_local(Vector3.ONE * esc * alvo), mao * mao * (3.0 - 2.0 * mao))
		par.visible = visible
		par.global_transform = pl
		if corta or not rastro2.pts.is_empty():
			rastro2.cor(cor_corte())
			rastro2.anda(pl, corta, 0.20 * esc * alvo, esc * alvo, 0.0 if f.hold > 0.0 else delta)
	if corta or not rastro.pts.is_empty():
		rastro.cor(cor_corte())
		rastro.anda(global_transform, corta, (0.16 if pesada else 0.30) * esc * alvo, (1.38 if pesada else 1.0) * esc * alvo, 0.0 if f.hold > 0.0 else delta)
	brilho.albedo_color = luz_e * (0.35 + 0.75 * maxf(k, 1.6 if corta else 0.0))


func cor_corte() -> Color:
	return tinta(luz_e)      # cada espada corta com a luz dela


static func tinta(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s, 0.35, 0.85), maxf(c.v, 0.85))


# o lugar da espada dentro da mão direita fechada
func pega() -> Transform3D:
	var sk: Skeleton3D = f.skeleton
	var h: Transform3D = sk.global_transform * sk.get_bone_global_pose(mao_r)
	var esc: float = sk.global_transform.basis.y.length()
	var b: Basis = h.basis.orthonormalized() * sk.get_bone_global_rest(mao_r).basis.orthonormalized().inverse()
	return Transform3D(b, h.origin + b * Vector3(-0.082, -0.030, 0.010) * esc + b.z * 0.575 * tam * esc)


func pega_e() -> Transform3D:
	var sk: Skeleton3D = f.skeleton
	var i := sk.find_bone("hand_l")
	var h: Transform3D = sk.global_transform * sk.get_bone_global_pose(i)
	var esc: float = sk.global_transform.basis.y.length()
	var b: Basis = h.basis.orthonormalized() * sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
	return Transform3D(b * Basis(Vector3.BACK, PI), h.origin + b * Vector3(0.082, -0.030, 0.010) * esc + b.z * 0.575 * tam * esc)


# onde ela dorme no corpo. lado -1: a segunda, cruzada por cima da primeira
var bacia := -1
func descansa(lado: float) -> Transform3D:
	var sk: Skeleton3D = f.skeleton
	if bacia < 0:
		bacia = sk.find_bone("pelvis")
	var osso := costas if dorme == "costas" else bacia
	var e: Transform3D = sk.global_transform * sk.get_bone_global_pose(osso) * sk.get_bone_global_rest(osso).affine_inverse()
	var eb := e.basis.orthonormalized()
	var g: float = f.thick
	if dorme == "costas":
		var fora := 0.028 if letra == "b" else 0.0
		return Transform3D(eb * Basis(Vector3.BACK, 0.62) * Basis(Vector3.RIGHT, PI * 0.5), e * Vector3(0.05, 1.16, -0.205 - g * 0.6 - fora))
	var z: Vector3           # para onde a ponta olha
	var x: Vector3           # o dorso
	var o: Vector3           # a boca da bainha
	if dorme == "quadril":
		z = Vector3(0.16, -0.50 if letra != "n" else -0.34, -0.86).normalized()
		x = Vector3(0.0, -1.0, 0.0)
		o = Vector3(0.200 + g * 1.4, 1.00, 0.13)
	else:
		z = Vector3(0.93 * lado, -0.36, -0.02).normalized()
		x = Vector3(0.0, -1.0, 0.0)
		o = Vector3(-0.235 * lado, 1.09, -0.185 - g * 1.2 - (0.045 if lado < 0.0 else 0.0))
	x = (x - z * x.dot(z)).normalized()
	return Transform3D(eb * Basis(x, z.cross(x), z), e * (o + z * 0.44 * tam))
