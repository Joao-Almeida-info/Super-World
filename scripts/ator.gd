extends "res://scripts/fighter.gd"
# Boneco de cena: só anima, sem mente própria.
var reach := {}      # lado -> [ponto no mundo, força]: mão que vai até um lugar
var air := false
var eyes_to := Vector2.INF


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
			_wrist(sd, 48.0)
		return
	var inv := skeleton.global_transform.affine_inverse()
	for sd in ["l", "r"]:
		if not reach.has(sd):
			_wrist(sd, 48.0)
			continue
		var q: Array = reach[sd]
		var hand = null
		if q.size() > 3 and q[2] != null:
			hand = _palm(sd, inv.basis.orthonormalized() * (q[2] as Vector3), inv.basis.orthonormalized() * (q[3] as Vector3))
		_arm(sd, inv * (q[0] as Vector3), q[1], hand)
		# sem direção pedida, a mão continua a linha do antebraço
		_wrist(sd, lerpf(48.0, 62.0 if hand != null else 14.0, q[1]))
		if q.size() > 4 and q[4] >= 0.0:
			_fingers(sd, q[4])


# punho de gente: dobra até um limite, nunca fica virado para trás
func _wrist(sd: String, most: float) -> void:
	var i := skeleton.find_bone("hand_" + sd)
	var r := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	var q := skeleton.get_bone_pose_rotation(i)
	var a := rad_to_deg(r.angle_to(q))
	if a > most:
		skeleton.set_bone_pose_rotation(i, r.slerp(q, most / a))


# fecha ou abre os dedos de uma mão só
func _fingers(sd: String, curl: float) -> void:
	for f in ["index", "middle", "ring", "pinky", "thumb"]:
		for j in 3:
			var i := skeleton.find_bone("%s_0%d_%s" % [f, j + 1, sd])
			if i < 0:
				continue
			var pr := skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized()
			var c := Basis(Vector3(1, 0, 0), (0.95 if j == 0 else 0.55) * curl) if f == "thumb" else Basis(Vector3(0, 0, 1), (-1.35 if sd == "l" else 1.35) * curl * (0.75 if j == 0 else 1.0))
			skeleton.set_bone_pose_rotation(i, (pr.inverse() * c * pr * skeleton.get_bone_rest(i).basis.orthonormalized()).get_rotation_quaternion())


func bone_at(n: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(n)).origin


# vira múmia: some roupa, cabelo e acessório; fica a faixa e os olhos
func wrap_up() -> void:
	for c in cloth:
		c.visible = false
	for x in panos + tails + extras:
		if x is Node3D:
			x.visible = false
	for c in skeleton.get_children():
		if c is BoneAttachment3D and not c.has_meta("fixed"):
			c.visible = false
	body_mat.set_shader_parameter("pattern", 5.0)
	body_mat.set_shader_parameter("bulk", 0.022)
	line_mat.set_shader_parameter("bulk", 0.022)
	face_mat.set_shader_parameter("mummy", 1.0)


# dentro de uma fantasia: o tronco some, ficam a cabeça e as pernas
func in_costume() -> void:
	for c in cloth:
		c.visible = false
	for x in panos + tails + extras:
		if x is Node3D:
			x.visible = false
	for b in skeleton.get_children():
		if b is BoneAttachment3D and not b.has_meta("fixed") and not b.bone_name in ["Head", "neck_01"]:
			b.visible = false
	body_mat.next_pass = null
	body_mat.set_shader_parameter("pattern", 6.0)
