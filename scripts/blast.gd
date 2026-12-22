extends MeshInstance3D

var dir := Vector3.FORWARD
var damage := 10.0
var from_player := true
var life := 2.5


func _ready() -> void:
	add_to_group("blast")
	var s := SphereMesh.new()
	s.radius = 0.25
	s.height = 0.5
	s.radial_segments = 10
	s.rings = 5
	mesh = s
	var c := Color(1.0, 0.6, 0.15) if from_player else Color(1.0, 0.3, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c.lightened(0.6)
	material_override = m
	var halo := MeshInstance3D.new()
	var h := SphereMesh.new()
	h.radius = 0.45
	h.height = 0.9
	h.radial_segments = 10
	h.rings = 5
	halo.mesh = h
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.albedo_color = Color(c.r, c.g, c.b, 0.45)
	halo.material_override = hm
	add_child(halo)


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	var main = get_parent()
	global_position += dir * 22.0 * delta
	life -= delta
	# choque entre esferas de ki
	for other in get_tree().get_nodes_in_group("blast"):
		if other != self and not other.is_queued_for_deletion() and other.from_player != from_player and global_position.distance_to(other.global_position) < 0.9:
			main.fx.explosion((global_position + other.global_position) * 0.5, Color(0.8, 0.6, 1.0), 0.7)
			other.queue_free()
			queue_free()
			return
	var target = main.enemy if from_player else main.player
	if is_instance_valid(target) and not target.dead:
		if global_position.distance_to(target.global_position + Vector3(0, 1.0, 0)) < 0.8:
			if from_player:
				target.take_damage(damage, false)
			else:
				target.take_hit(damage, global_position - dir * 2.0, false)
			main.fx.explosion(global_position, Color(1.0, 0.7, 0.3), 0.4)
			queue_free()
			return
	if life <= 0.0 or global_position.y < main.world.ground(global_position.x, global_position.z):
		if life > 0.0:
			main.fx.smash_ground(global_position, 0.8)
		queue_free()
