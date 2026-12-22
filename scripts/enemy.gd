extends CharacterBody3D

const SPEED := 4.5
const GRAV := 9.8

var max_hp := 150.0
var hp := 150.0
var dmg := 8.0
var attack_cd := 0.0
var dead := false


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.8
	mi.mesh = cap
	mi.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.1, 0.1)
	mi.material_override = mat
	add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)


func _physics_process(delta: float) -> void:
	var main = get_parent()
	if dead or not main.started or not is_instance_valid(main.player):
		return
	var p = main.player
	if p.dead:
		return

	var to: Vector3 = p.global_position - global_position
	to.y = 0.0
	var dist := to.length()

	if dist < 25.0 and dist > 1.8:
		var dir := to.normalized()
		velocity.x = dir.x * SPEED
		velocity.z = dir.z * SPEED
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if dist > 0.01:
		look_at(global_position + to, Vector3.UP)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAV * delta

	attack_cd -= delta
	if dist <= 2.2 and attack_cd <= 0.0:
		attack_cd = 1.5
		p.take_hit(dmg)

	move_and_slide()


func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	if hp <= 0.0:
		dead = true
		get_parent().on_enemy_defeated()
		queue_free()
