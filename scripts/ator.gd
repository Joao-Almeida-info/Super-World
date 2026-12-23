extends "res://scripts/fighter.gd"
# Boneco de cena: só anima, sem mente própria.
var reach := {}      # lado -> [ponto no mundo, força]: mão que vai até um lugar
var air := false


func in_air() -> bool:
	return air


func _process(delta: float) -> void:
	update_aura(delta)


func on(yes: bool) -> void:
	visible = yes
	process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED
	if not yes:
		reach.clear()


func _hands(delta: float) -> void:
	if reach.is_empty():
		super(delta)
		return
	var inv := skeleton.global_transform.affine_inverse()
	for sd in reach:
		_arm(sd, inv * (reach[sd][0] as Vector3), reach[sd][1], null)


func bone_at(n: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(n)).origin
