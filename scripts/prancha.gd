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


func monta(dono) -> void:
	f = dono
	pe_l = f.skeleton.find_bone("foot_l")
	pe_r = f.skeleton.find_bone("foot_r")
	costas = f.skeleton.find_bone("spine_03")
	top_level = true
	if malhas.is_empty():
		malhas = [_lamina(), _tubo([[-0.44, 0.030, 0.012], [-0.45, 0.100, 0.021], [-0.468, 0.118, 0.022], [-0.486, 0.100, 0.022], [-0.500, 0.026, 0.018]]),
			_tubo([[-0.495, 0.018, 0.016], [-0.56, 0.0205, 0.018], [-0.62, 0.018, 0.016], [-0.70, 0.0205, 0.018], [-0.79, 0.017, 0.015]]), _tubo([[-0.785, 0.006, 0.006], [-0.795, 0.027, 0.024], [-0.815, 0.030, 0.027], [-0.835, 0.020, 0.018], [-0.842, 0.002, 0.002]]), _sulco()]
	var cor := [Color(0.62, 0.68, 0.76), Color(0.78, 0.55, 0.22), Color(0.22, 0.13, 0.10), Color(0.78, 0.55, 0.22)]
	for i in 4:
		f._part(self, malhas[i], f._plain(cor[i], 0.0, false, 0.0))
	preload("res://scripts/objetos.gd").funde(self)
	brilho = StandardMaterial3D.new()
	brilho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	brilho.albedo_color = Color(0.62, 0.90, 1.0)
	var s := MeshInstance3D.new()
	s.mesh = malhas[4]
	s.material_override = brilho
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)


static func _lamina() -> ArrayMesh:
	# ponta em +Z. Corte: fio, bisel, dorso alto com um sulco no meio
	var perfil := [Vector2(-1, 0), Vector2(-0.70, 0.62), Vector2(-0.14, 1.0), Vector2(0.14, 1.0), Vector2(0.70, 0.62), Vector2(1, 0), Vector2(0.70, -0.62), Vector2(0.14, -1.0), Vector2(-0.14, -1.0), Vector2(-0.70, -0.62)]
	var fatias: Array = []
	for i in 7:
		var u := i / 6.0
		fatias.append([lerpf(1.0, 0.80, u), 0.064 * pow(sin(u * PI * 0.5), 0.8), 0.010 * minf(1.0, u * 1.5 + 0.1)])
	fatias.append([0.2, 0.061, 0.011])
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
				q.append(Vector3(p.x * maxf(a[1], 0.0005), p.y * a[2], a[0]))
			for t in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[t])
	st.generate_normals()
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
	var no_ar: bool = em_pe or f.get("flying") == true and not f.dead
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
	var nas := Transform3D(eb * Basis(Vector3.BACK, 0.62) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, 0.0), e * Vector3(0.05, 1.16, -0.205))
	if k <= 0.0:
		global_transform = nas.scaled_local(Vector3.ONE * esc)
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
		global_transform = Transform3D(rb, nas.origin.lerp(pe.origin, u) + fora).scaled_local(Vector3.ONE * esc)
	brilho.albedo_color = Color(0.62, 0.90, 1.0) * (0.35 + 0.75 * k)
