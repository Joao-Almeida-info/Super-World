extends MeshInstance3D

var dir := Vector3.FORWARD
var damage := 10.0
var from_player := true
var life := 2.5


func _ready() -> void:
	var s := SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	s.radial_segments = 10
	s.rings = 5
	mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.45, 0.85, 1.0) if from_player else Color(1.0, 0.3, 0.9)
	material_override = m


func _physics_process(delta: float) -> void:
	var main = get_parent()
	global_position += dir * 18.0 * delta
	life -= delta
	var target = main.enemy if from_player else main.player
	if is_instance_valid(target) and not target.dead:
		if global_position.distance_to(target.global_position + Vector3(0, 1.0, 0)) < 0.8:
			if from_player:
				target.take_damage(damage, false)
			else:
				target.take_hit(damage, global_position - dir * 2.0, false)
			main.spawn_flash(global_position - Vector3(0, 1, 0), Color(0.6, 0.8, 1.0))
			queue_free()
			return
	if life <= 0.0 or global_position.y < 0.0:
		queue_free()
