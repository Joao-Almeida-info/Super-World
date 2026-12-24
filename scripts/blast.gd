extends MeshInstance3D

var dir := Vector3.FORWARD
var damage := 10.0
var from_player := true
var life := 3.2
var speed := 24.0
var age := 0.0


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


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	if is_queued_for_deletion():
		return
	var main = get_parent()
	age += delta
	if from_player:
		# teleguiada: procura o peito do inimigo, prevendo para onde ele vai; solta a curva depois de sair da mão
		var foe = main.enemy
		if is_instance_valid(foe) and not foe.dead:
			var to: Vector3 = foe.global_position + Vector3(0, 1.1, 0) - global_position
			var lead: float = minf(to.length() / speed, 0.6)
			to = (to + foe.velocity * lead).normalized()
			var ang := dir.angle_to(to)
			if ang > 0.001:
				var ax := dir.cross(to)
				if ax.length() < 0.001:
					ax = Vector3.UP
				dir = dir.rotated(ax.normalized(), minf(ang, (2.5 + 9.0 * minf(age / 0.35, 1.0)) * delta)).normalized()
			speed = move_toward(speed, 34.0, 22.0 * delta)
	global_position += dir * (speed if from_player else 22.0) * delta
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
		if global_position.distance_to(target.global_position + Vector3(0, 1.0, 0)) < (1.0 if from_player else 0.8):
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
