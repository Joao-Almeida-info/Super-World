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
var sai := 0.0              # guardada: quantos metros da lâmina já estão fora da bainha (ameaça de saque)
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
	medido.clear()
	for q in tiras.values():
		q.queue_free()
	tiras.clear()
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
	# a forma dela em fatias: o manto precisa saber por onde passa
	fl = _fatias("l" + id, Forja.pecas(id))
	fc = _fatias("c" + id, Forja.casa(id))
	vai = [fl[0][0].z, fl[fl.size() - 1][0].z, fc[fc.size() - 1][0].z]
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
		if tiras.has(1.0 if i == 0 else -1.0):
			tiras[1.0 if i == 0 else -1.0].visible = vis and not f.tem_capuz      # debaixo do manto ninguém vê a correia
		if vis:
			var ti = tiras.get(1.0 if i == 0 else -1.0)
			if ti:
				var ob: int = bacia
				ti.global_transform = f.skeleton.global_transform * f.skeleton.get_bone_global_pose(ob) * f.skeleton.get_bone_global_rest(ob).affine_inverse()
			casas[i].global_transform = (nas if i == 0 else descansa(-1.0)).scaled_local(Vector3.ONE * esc * alvo)
	if k <= 0.0:
		global_transform = nas.translated_local(Vector3(0, 0, -sai * esc)).scaled_local(Vector3.ONE * esc * alvo)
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


# a espada e a bainha em pedaços, para o manto saber por onde passar: [lugar, folga, lado]
var sob := {}
var vai := [-0.9, 1.0, 1.05]
func coisas(o: Vector3) -> Array:
	var l := []
	var lado := -1 if dorme == "costas" else (2 if dorme == "quadril" and not f.tem_capuz else 1)
	var t: float = f.skeleton.global_transform.basis.y.length() * tam      # o corpo já andou neste quadro: a conta é com o lugar de agora
	var fora: bool = mao > 0.0 and visible and k <= 0.0
	for i in casas.size():
		if f.model.visible and f.visible:
			var d: Transform3D = descansa(1.0 if i == 0 else -1.0).scaled_local(Vector3.ONE * t)
			_pedacos(l, d, o, fc, -9.0, lado)
			if visible and not fora:
				_pedacos(l, d, o, fl.slice(0, 5), -9.0, lado)
	if fora and mao > 0.6:
		for sd in (["r", "l"] if par else ["r"]):
			# a mão que foi para trás está debaixo do manto, e a lâmina junto: ele cai por cima dela. Na frente, a lâmina corre por fora
			var m: float = f.skeleton.get_bone_global_pose(f.skeleton.find_bone("hand_" + sd)).origin.z
			sob[sd] = m < (0.10 if sob.get(sd, false) else 0.02)
			_pedacos(l, (pega() if sd == "r" else pega_e()).scaled_local(Vector3.ONE * t), o, fl, -0.64, 1 if sob[sd] else -1)
	return l


var fl: Array = []
var fc: Array = []
static var fatiadas := {}
# o meio e a grossura da peça, do cabo à ponta
static func _fatias(ch: String, pecas: Array) -> Array:
	if fatiadas.has(ch):
		return fatiadas[ch]
	var v := PackedVector3Array()
	for p in pecas:
		if p[0] is Mesh:
			for i in p[0].get_surface_count():
				v.append_array(p[0].surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	var lo := INF
	var hi := -INF
	for p in v:
		lo = minf(lo, p.z)
		hi = maxf(hi, p.z)
	var r := []
	for i in 14:
		var z := lerpf(lo, hi, i / 13.0)
		var a := Vector2(INF, INF)
		var b := Vector2(-INF, -INF)
		for p in v:
			if absf(p.z - z) < (hi - lo) / 20.0:
				a = Vector2(minf(a.x, p.x), minf(a.y, p.y))
				b = Vector2(maxf(b.x, p.x), maxf(b.y, p.y))
		if b.x > -INF:
			r.append([Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, z), maxf(b.x - a.x, b.y - a.y) * 0.5])
	fatiadas[ch] = r
	return r


func _pedacos(l: Array, t: Transform3D, o: Vector3, q: Array, z0: float, lado: int) -> void:
	var e := t.basis.x.length()
	for p in q:
		if p[0].z >= z0:
			l.append([t * p[0] - o, p[1] * e, lado])


# onde ela dorme no corpo. lado -1: a segunda, cruzada por cima da primeira
var bacia := -1
func descansa(lado: float) -> Transform3D:
	var sk: Skeleton3D = f.skeleton
	if bacia < 0:
		bacia = sk.find_bone("pelvis")
	var osso := costas if dorme == "costas" else bacia
	var e: Transform3D = sk.global_transform * sk.get_bone_global_pose(osso) * sk.get_bone_global_rest(osso).affine_inverse()
	var r := _no_corpo(lado)
	return Transform3D(e.basis.orthonormalized() * r.basis, e * r.origin)


# de manto: o quanto ela desce em pé para caber inteira entre a gola e o chão
func _cai() -> float:
	return clampf(1.02 / ((vai[2] - vai[0]) * tam), 0.0, 0.88)


# o lugar dela no corpo parado, já encostado na roupa. Cada corpo tem a sua cintura: quem diz a distância é a malha, não um número
var medido := {}
func _no_corpo(lado: float) -> Transform3D:
	var l: Dictionary = f.look if f.get("look") is Dictionary else {}
	var ch := "%s %s %s %s %s %s" % [dorme, letra, lado, l.get("cut", 0), l.get("build", 1), l.get("baixo", 0)] + (" manto" if f.tem_capuz else " %d" % l.get("acc", 0))
	if medido.has(ch):
		return medido[ch]
	medido.erase(medido.keys().filter(func(q): return q.begins_with("%s %s %s" % [dorme, letra, lado])).front() if not medido.is_empty() else null)      # trocou de corpo ou de roupa: as tiras são outras
	var t := Transform3D()
	var extra := 0.0
	if dorme == "costas":
		t = Transform3D(Basis(Vector3.BACK, 0.62) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.05, 1.16, -0.2))
		extra = 0.012 + (0.028 if letra == "b" else 0.0)
	else:
		var z: Vector3           # para onde a ponta olha
		var x := Vector3(0.0, -1.0, 0.0)           # o dorso
		var o: Vector3           # a boca da bainha
		if dorme == "quadril":
			z = Vector3(0.16, -0.50 if letra != "n" else -0.34, -0.86).normalized()
			o = Vector3(0.20, 1.03, 0.10)
			extra = -0.014          # ela aperta a calça
			if f.tem_capuz:
				# debaixo do manto ela desce em pé, rente à perna, e só a ponteira aparece embaixo da barra
				var cai := _cai()
				z = Vector3(0.10, -cai, -sqrt(maxf(1.0 - cai * cai - 0.01, 0.0))).normalized()
				o = Vector3(0.20, 1.15 - (-0.44 - vai[0]) * tam * cai, -0.11)
		else:
			z = Vector3(0.93 * lado, -0.36, -0.02).normalized() if not f.tem_capuz else Vector3(0.50 * lado, -_cai(), -0.06).normalized()
			o = Vector3((-0.235 if not f.tem_capuz else -0.13) * lado, 1.09 if not f.tem_capuz else 1.15 - (-0.44 - vai[0]) * tam * _cai(), -0.185)
			extra = 0.058 * tam if lado < 0.0 else 0.0
		x = (x - z * x.dot(z)).normalized()
		t = Transform3D(Basis(x, z.cross(x), z), o + z * 0.44 * tam)
	# a face que olha para fora do corpo
	var n := t.basis.y
	if n.dot(Vector3(t.origin.x, 0, t.origin.z) if dorme != "costas" else Vector3.FORWARD) < 0.0:
		n = -n
	var maior := -INF
	var pertos := [[t * Vector3(0, 0, -0.34 * tam), INF, Vector3.ZERO], [t * Vector3(0, 0, 0.16 * tam), INF, Vector3.ZERO]]      # onde cada tira sai do cinto
	var inv := t.affine_inverse()
	for m in f.skeleton.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null or not m.visible or m.mesh == null or m.is_queued_for_deletion():
			continue
		for i in m.mesh.get_surface_count():
			for v in (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				if absf(v.x) > 0.27 or v.y < 0.62 or v.y > 1.46:
					continue
				if v.y > 1.00 and v.y < 1.08:
					for c in pertos:
						var dd := Vector2(v.x - c[0].x, v.z - c[0].z).length()
						if dd < c[1]:
							c[1] = dd
							c[2] = v
				if dorme == "quadril" and v.y < 0.80:
					continue
				var q := inv * v
				if absf(q.x) < 0.085 * tam / NA_MAO and q.z > -0.44 * tam and q.z < tam:
					maior = maxf(maior, v.dot(n))
	if dorme == "costas":
		# a capa e a mochila também são corpo: a espada vai por cima delas
		for p in f.panos:
			if p.chest and not p.has_method("molde"):
				for i in p.rest.size():
					var v: Vector3 = p.rest_inv.affine_inverse() * p.rest[i]
					var q := inv * v
					if absf(q.x) < 0.16 and q.z > -0.95 * tam and q.z < tam:
						maior = maxf(maior, v.dot(n) + 0.03)
		var sk: Skeleton3D = f.skeleton
		var de: Transform3D = sk.get_bone_global_rest(costas) * sk.get_bone_global_pose(costas).affine_inverse() * sk.global_transform.affine_inverse()
		for p in f.atras:
			if not is_instance_valid(p) or p.is_queued_for_deletion():
				continue
			for mi in p.find_children("*", "MeshInstance3D", true, false):
				if mi.skin == null and mi.mesh and not mi in f.panos:
					var ao: Transform3D = de * mi.global_transform
					for v0 in mi.mesh.get_faces():
						var v: Vector3 = ao * v0
						var q := inv * v
						if absf(q.x) < 0.085 * tam / NA_MAO and q.z > -0.44 * tam and q.z < tam:
							maior = maxf(maior, v.dot(n))
	if f.tem_capuz and dorme == "costas":
		# de manto, ela vai por cima dele: o pano também é corpo
		for mt in f.panos:
			if mt.has_method("quer_abrir"):
				for i in 26:
					for j in 30:
						var v: Vector3 = mt.ponto(i / 25.0, lerpf(1.86, 0.62, j / 29.0), 0.0) * Vector3(mt.larga if j > 9 else 1.0, 1, mt.larga if j > 9 else 1.0)
						var q := inv * v
						if absf(q.x) < 0.085 * tam / NA_MAO and q.z > -0.95 * tam and q.z < tam:
							maior = maxf(maior, v.dot(n) + 0.012)
	if maior > -INF:
		var gordo: float = maxf(0.0, f.thick - 0.020)
		t.origin += n * (maior + gordo + 0.032 * tam + extra - t.origin.dot(n))
	medido[ch] = t
	_tiras(t, n, pertos, lado)
	return t


# as tiras de couro: saem do cinto, dão a volta na bainha e seguram o peso dela
var tiras := {}
func _tiras(t: Transform3D, n: Vector3, pertos: Array, lado: float) -> void:
	if tiras.has(lado):
		tiras[lado].queue_free()
		tiras.erase(lado)
	if dorme == "costas" or pertos[0][1] == INF:
		return
	var pecas := []
	var l: float = {"f": 0.118}.get(letra, 0.088) * tam
	var h := 0.040 * tam
	for i in 2:
		var z: float = [-0.30, 0.16][i] * tam
		var meio := t * Vector3(0.24 * pow(z / tam + 0.44, 2.0) / 2.07 * tam if letra == "m" else 0.0, 0, z)
		var x := t.basis.x
		var volta := []
		for k in 13:
			var a := TAU * k / 12.0
			volta.append(meio + x * cos(a) * l * 0.95 + n * sin(a) * h)
		pecas.append([Forja.cano(volta, volta.map(func(_q): return [0.006, 0.006]), 5), 0])
		var topo := meio - x * l * 0.95      # o dorso olha para baixo: a beirada de cima é a outra
		var cinto: Vector3 = pertos[i][2] + Vector3(pertos[i][2].x, 0, pertos[i][2].z).normalized() * (maxf(0.0, f.thick - 0.020) + 0.002)
		cinto.y = 1.045
		pecas.append([Forja.cano([cinto - Vector3(pertos[i][2].x, 0, pertos[i][2].z).normalized() * 0.03, cinto, cinto.lerp(topo, 0.5) - Vector3(0, 0.006, 0), topo], [0.0065, 0.0065, 0.0065, 0.0065], 6), 0])
	var couro := Color(0.34, 0.20, 0.12)
	var cor_t := Forja.junta(f, pecas, [couro, couro, couro], brilho)
	add_child(cor_t)
	cor_t.top_level = true
	tiras[lado] = cor_t
