extends Node3D
# A PEDRA QUE CARREGA: o Rochoso arranca um pedaço do chão com o pé e fica em cima.
# Ela é pesada: demora para acompanhar, lasca quando ele apanha e se desfaz quando ele desce.
var f
var corpo: MeshInstance3D
var inteira := false        # existe pedra embaixo dele agora
var vem := 0.0              # 1 longe lá embaixo, 0 no pé
var onde := Vector3.ZERO
var desvio := Vector3.ZERO   # quanto ela ainda está fora do pé dele
var giro := Quaternion.IDENTITY
var golpes := 0
var antes_acao := ""
var solta_t := 0.0


func monta(dono) -> void:
	f = dono
	top_level = true
	corpo = MeshInstance3D.new()
	add_child(corpo)
	corpo.visible = false


# topo chato com a cor do chão de onde saiu, por baixo pontas de rocha
func _faz(topo: Color) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + int(absf(f.global_position.x * 3.0)) % 50
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := 13
	var aneis := []
	for q in [[0.0, 1.0, 0.0], [-0.13, 1.06, 0.03], [-0.42, 0.84, 0.10], [-0.74, 0.52, 0.16], [-1.02, 0.20, 0.20]]:
		var a := []
		for i in n:
			var w := TAU * i / n + (0.12 if aneis.size() % 2 else 0.0)
			var r: float = q[1] * (0.80 + 0.13 * sin(i * 2.4 + rng.seed) + rng.randf_range(-0.07, 0.07))
			a.append(Vector3(cos(w) * r, q[0] + rng.randf_range(-1.0, 1.0) * q[2], sin(w) * r * 1.05))
		aneis.append(a)
	var rocha := Color(0.46, 0.41, 0.36, 0.5)
	for i in n:
		var j := (i + 1) % n
		for v in [Vector3.ZERO, aneis[0][i], aneis[0][j]]:
			st.set_color(Color(topo.r, topo.g, topo.b, 0.5))
			st.add_vertex(v)
		for k in 4:
			var c := rocha.lerp(Color(topo.r, topo.g, topo.b, 0.5), 0.55 if k == 0 else 0.0) * rng.randf_range(0.80, 1.12)
			c.a = 0.5
			for v in [aneis[k][i], aneis[k + 1][i], aneis[k + 1][j], aneis[k][i], aneis[k + 1][j], aneis[k][j]]:
				st.set_color(c)
				st.add_vertex(v)
		for v in [aneis[4][i], Vector3(0.05, -1.22, 0.0), aneis[4][j]]:
			st.set_color(rocha * 0.8)
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func arranca(de_baixo: bool) -> void:
	var m = f.get_parent()
	var topo := Color(0.42, 0.40, 0.30)
	var mat: Material = null
	if m and m.get("world"):
		var p: Vector3 = f.global_position
		topo = m.world.color_at(p.x, p.z, m.world.ground(p.x, p.z), 1.0)
		mat = m.world.prop_mat
	corpo.mesh = _faz(topo)
	corpo.material_override = mat if mat else f._plain(Color(0.45, 0.41, 0.36), 0.0, false, 0.0)
	corpo.visible = true
	inteira = true
	golpes = 0
	vem = 1.0 if de_baixo else 0.0
	onde = f.skeleton.global_transform.origin
	desvio = Vector3.ZERO
	giro = f.skeleton.global_transform.basis.orthonormalized().get_rotation_quaternion()


func _quebra(forca: float) -> void:
	inteira = false
	corpo.visible = false
	var m = f.get_parent()
	if m and m.get("fx"):
		m.fx.debris(onde + Vector3(0, -0.5, 0), 12, forca, 0.7)
		m.fx.dust(onde + Vector3(0, -0.3, 0), 7, 1.9)
		m.fx.sound("pedrao", 1.0, -4.0)


func _process(delta: float) -> void:
	if f == null or not is_instance_valid(f):
		return
	var n := String(f.anim.assigned_animation)
	var em_pe := n.begins_with("p/roc_")
	var voa: bool = f.flying if "flying" in f else em_pe
	voa = voa and not f.dead
	var acao := String(f.get("action"))
	if voa and not inteira and (em_pe or solta_t > 0.5):
		arranca(n != "p/roc_monta")
	solta_t = 0.0 if inteira else solta_t + delta
	if not inteira:
		antes_acao = acao
		return
	if not voa and acao != "takeoff":
		_quebra(3.0)
		return
	if acao == "hurt" and antes_acao != "hurt":
		golpes += 1
		var m = f.get_parent()
		if golpes >= 4:
			antes_acao = acao
			solta_t = 0.0
			_quebra(5.0)      # a pedra não aguenta para sempre: racha inteira, e outra tem que subir
			return
		if m and m.get("fx"):
			m.fx.debris(onde + Vector3(0, -0.2, 0), 4, 3.0, 0.8)
	antes_acao = acao
	var g: Transform3D = f.skeleton.global_transform
	var esc: float = g.basis.y.length()
	vem = move_toward(vem, 0.0, delta * 2.6)
	var alvo := g.origin + Vector3(0, -16.0 * vem * vem, 0)
	# no pé ela acompanha junto; se ele saiu de cima num golpe, ela vem atrás no peso dela
	if em_pe:
		desvio = desvio * exp(-9.0 * delta) if desvio.length() < 20.0 else Vector3.ZERO
		onde = alvo + desvio
	else:
		onde = onde.lerp(alvo, 1.0 - exp(-4.0 * delta))
		desvio = onde - alvo
	var ab := g.basis.orthonormalized().get_rotation_quaternion()
	giro = giro.slerp(ab, 1.0 - exp(-(30.0 if em_pe else 4.0) * delta))
	corpo.global_transform = Transform3D(Basis(giro).scaled(Vector3.ONE * esc * (1.0 - 0.06 * golpes)), onde)
