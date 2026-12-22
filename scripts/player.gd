extends CharacterBody3D

const FV = preload("res://scripts/fighter_visual.gd")
const SPEED := 6.0
const FLY_SPEED := 12.0
const JUMP_VEL := 6.0
const GRAV := 9.8

var race := "Terráqueo"
var max_hp := 100.0
var hp := 100.0
var max_ki := 100.0
var ki := 100.0
var max_stamina := 100.0
var stamina := 100.0
var ki_charge_rate := 20.0
var dmg := 10.0
var dmg_bonus := 0.0
var gravity_mult := 1.0
var flying := false
var attack_cd := 0.0
var dead := false
var legs: Array = []
var arms: Array = []
var anim_t := 0.0
var takeoff := 0.0


func _ready() -> void:
	var parts: Dictionary = FV.build(self, Color(1, 0.5, 0), Color(0.15, 0.2, 0.5), Color(0.95, 0.78, 0.62), Color(0.05, 0.05, 0.05), true)
	legs = parts["legs"]
	arms = parts["arms"]
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)


func set_race(r: String) -> void:
	race = r
	match r:
		"Saiyajin":
			dmg = 13.0
			ki_charge_rate = 20.0
		"Namekuseijin":
			max_hp = 110.0
			hp = 110.0
			ki_charge_rate = 30.0
		_:
			dmg = 10.0


func take_hit(amount: float) -> void:
	if get_parent().btn["blk"] and stamina > 0.0:
		amount *= 0.2
	hp -= amount


func _animate(delta: float, moving_speed: float, blocking: bool) -> void:
	anim_t += delta * 10.0
	var swing: float = sin(anim_t) * clampf(moving_speed / SPEED, 0.0, 1.0) * 0.8
	legs[0].rotation.x = swing
	legs[1].rotation.x = -swing
	var target_l: float = -swing
	var target_r: float = swing
	if blocking:
		target_l = 1.2
		target_r = 1.2
	elif attack_cd > 0.3:
		target_l = -0.3
		target_r = 1.5
	arms[0].rotation.x = lerp(arms[0].rotation.x, target_l, 0.3)
	arms[1].rotation.x = lerp(arms[1].rotation.x, target_r, 0.3)


func _physics_process(delta: float) -> void:
	var main = get_parent()
	if not main.started or dead:
		return
	if hp <= 0.0:
		dead = true
		main.on_player_defeated()
		return

	var j: Vector2 = main.joy_vec
	var charging: bool = main.btn["ki"] and not flying
	var blocking: bool = main.btn["blk"] and stamina > 0.0
	var speed := SPEED / gravity_mult
	if flying:
		speed *= 1.8

	# Movimento relativo à câmera
	var move_dir: Vector3 = Basis(Vector3.UP, main.cam_yaw) * Vector3(j.x, 0, j.y)
	var h := Vector3(move_dir.x, 0, move_dir.z)

	if charging:
		ki = min(max_ki, ki + ki_charge_rate * delta)
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		ki = min(max_ki, ki + 3.0 * delta)
		velocity.x = h.x * speed
		velocity.z = h.z * speed
		if h.length() > 0.1:
			look_at(global_position + h, Vector3.UP)

	if blocking:
		stamina = max(0.0, stamina - 15.0 * delta)
	else:
		stamina = min(max_stamina, stamina + 12.0 * delta)

	if flying:
		if ki > 0.0:
			ki -= 6.0 * gravity_mult * delta
			# Segurar Pular sobe; soltar faz ele flutuar
			takeoff -= delta
			if main.btn["pulo"]:
				velocity.y = FLY_SPEED / gravity_mult
			elif takeoff > 0.0:
				velocity.y = 6.0
			else:
				velocity.y = 0.0
		else:
			flying = false
	elif is_on_floor():
		velocity.y = 0.0
		if main.btn["pulo"]:
			velocity.y = JUMP_VEL
	else:
		velocity.y -= GRAV * delta

	attack_cd = max(0.0, attack_cd - delta)
	if main.btn["atk"] and attack_cd <= 0.0 and stamina >= 10.0 and not charging:
		attack_cd = 0.5
		stamina -= 10.0
		var e = main.enemy
		if is_instance_valid(e) and global_position.distance_to(e.global_position) < 2.5:
			e.take_damage(dmg * (1.0 + dmg_bonus))

	_animate(delta, Vector2(velocity.x, velocity.z).length(), blocking)
	move_and_slide()
