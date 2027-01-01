extends "res://scripts/fighter.gd"
# Boneco de cena: só anima, sem mente própria.
var who := ""
var reach := {}      # lado -> [ponto no mundo, força]: mão que vai até um lugar
var air := false
var flying := false
var solta_braco := false      # o manto abre na frente para o braço sair
var eyes_to := Vector2.INF
var guia = null      # corpo guiado: quando existe, é ele quem manda em todos os ossos
var guia_f := Callable()


func _body_layers() -> void:
	if guia == null or not guia_f.is_valid():
		super()
		return
	guia.comeca()
	guia_f.call(guia)


func in_air() -> bool:
	return air


func _process(delta: float) -> void:
	update_aura(delta)


# olhar mandado pela cena
func _face(delta: float) -> void:
	super(delta)
	if eyes_to != Vector2.INF:
		look_now = look_now.lerp(eyes_to, 1.0 - exp(-14.0 * delta))
		face_mat.set_shader_parameter("look", look_now)


func on(yes: bool) -> void:
	visible = yes
	process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED
	if not yes:
		reach.clear()


# lado -> [ponto, força, direção dos dedos (mundo) ou null, costas da mão (mundo) ou null, dedos: 0 aberto, 1 punho, -1 deixa]
func _hands(delta: float) -> void:
	if reach.is_empty():
		super(delta)
		for sd in ["l", "r"]:
			if not is_instance_valid(carry) or not carry.has_meta("grip"):
				_wrist(sd, 48.0 if ato_w < 0.3 else 78.0)
		return
	var inv := skeleton.global_transform.affine_inverse()
	for sd in ["l", "r"]:
		if not reach.has(sd):
			_wrist(sd, 48.0 if ato_w < 0.3 else 78.0)
			continue
		var q: Array = reach[sd]
		var hand = null
		if q.size() > 3 and q[2] != null:
			hand = _palm(sd, inv.basis.orthonormalized() * (q[2] as Vector3), inv.basis.orthonormalized() * (q[3] as Vector3))
		_arm(sd, inv * (q[0] as Vector3), q[1], hand, inv.basis * (q[6] as Vector3) if q.size() > 6 else Vector3.ZERO)
		# sem direção pedida, a mão continua a linha do antebraço
		_wrist(sd, lerpf(48.0, 62.0 if hand != null else 14.0, q[1]))
		if q.size() > 4 and q[4] == 4.0:
			_quatro(sd)
		elif q.size() > 4 and q[4] >= 0.0:
			_fingers(sd, q[4], q.size() > 5 and q[5])


# quatro dedos abertos, o polegar dobrado
func _quatro(sd: String) -> void:
	_fingers(sd, 0.0)
	for j in 3:
		var i := skeleton.find_bone("thumb_0%d_%s" % [j + 1, sd])
		var pr := skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized()
		skeleton.set_bone_pose_rotation(i, (pr.inverse() * Poses.polegar(skeleton, sd, j, 0.95) * pr * skeleton.get_bone_rest(i).basis.orthonormalized()).get_rotation_quaternion())


func _aura_filme(cor: Color, tam: float) -> void:
	set_aura(tam > 0.0, cor, tam)


# ---------- alguém segura a camisa
const Garra := preload("res://scripts/garra.gd")
var garra_p := Vector3.ZERO         # o ponto do pano, no corpo parado
var garra_m: Array = []             # pano e traço dele
func prepara_garra(perto: Vector3) -> void:
	garra_m.clear()
	for g in find_children("*", "MeshInstance3D", true, false):
		if g.mesh == null or g.mesh.get_surface_count() != 1:
			continue
		var m = g.get_active_material(0)
		if not (m is ShaderMaterial and m.shader and m.shader.resource_path.ends_with("anime_roupa.gdshader")) or float(m.get_shader_parameter("peca")) > 2.5:
			continue
		var r: Array = Garra.refina(g.mesh, perto)
		if r.is_empty():
			continue
		g.mesh = r[0]
		g.set_surface_override_material(0, m)
		garra_p = r[1]
		garra_m.append(m)
		if m.next_pass:
			garra_m.append(m.next_pass)


# para onde o pano vai, no mundo, e quanto (1 = dentro da mão, 0 = solto)
func agarra(para: Vector3, k: float, amassado := 0.0) -> void:
	if garra_m.is_empty():
		return
	var i := skeleton.find_bone("spine_03")
	var pose := skeleton.get_bone_global_pose(i) * skeleton.get_bone_global_rest(i).affine_inverse()
	var v := skeleton.global_transform.affine_inverse() * para - pose * garra_p
	var b := pose.basis.orthonormalized()
	for m in garra_m:
		m.set_shader_parameter("garra", Vector4(garra_p.x, garra_p.y, garra_p.z, k))
		m.set_shader_parameter("garra_v", v)
		m.set_shader_parameter("garra_b", b)
		m.set_shader_parameter("amassado", amassado)


# o punho entra: a barriga e a roupa por cima afundam juntas
var mats_corpo: Array = []
func afunda(k: float, para: Vector3) -> void:
	if mats_corpo.is_empty():
		for g in find_children("*", "GeometryInstance3D", true, false):
			var L: Array = [g.material_override]
			if g is MeshInstance3D and g.mesh:
				for i in g.mesh.get_surface_count():
					L.append(g.get_active_material(i))
			for m in L:
				while m is ShaderMaterial and m.shader:
					var n: String = m.shader.resource_path
					if (n.ends_with("anime_pele.gdshader") or n.ends_with("anime_roupa.gdshader") or n.ends_with("anime_traco.gdshader")) and not m in mats_corpo:
						mats_corpo.append(m)
					m = m.next_pass
	var d := (skeleton.global_transform.basis.inverse() * para).normalized()
	for m in mats_corpo:
		m.set_shader_parameter("soco", Vector4(0.0, 1.13, 0.12, k))
		m.set_shader_parameter("soco_d", d)
