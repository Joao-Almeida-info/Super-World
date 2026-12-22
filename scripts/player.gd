extends "res://scripts/fighter.gd"

const SPEED := 6.0
const FLY_SPEED := 12.0
const JUMP_VEL := 6.0
const GRAV := 9.8
# golpes do combo: animação, duração, momento do acerto, multiplicador de dano, avanço
const COMBO := [
	["Punch_Jab", 0.36, 0.16, 1.0, 3.0],
	["Punch_Cross", 0.42, 0.20, 1.2, 3.0],
	["Melee_Hook", 0.55, 0.30, 2.0, 4.5],
]

var race := "Terráqueo"
var max_hp := 100.0
var hp := 100.0
var max_ki := 100.0
var ki := 100.0
var max_stamina := 100.0
var stamina := 100.0
var ki_charge_rate := 22.0
var dmg := 10.0
var dmg_bonus := 0.0
var gravity_mult := 1.0
var flying := false
var takeoff := 0.0
var dead := false

var action := ""  # "", "atk", "blast", "hurt", "teleport"
var t := 0.0
var dur := 0.0
var combo := 0
var queued := false
var did_hit := false
var invul := 0.0
var tp_cd := 0.0
var original_mesh: Mesh


func _ready() -> void:
	build_body()
	original_mesh = body_mesh.mesh
	set_race("Saiyajin")


func set_race(r: String) -> void:
	race = r
	for c in skeleton.get_children():
		if c is BoneAttachment3D:
			c.queue_free()
	body_mesh.mesh = original_mesh
	var black := Color(0.02, 0.02, 0.03)
	match r:
		"Saiyajin":
			dmg = 13.0
			add_hair([
				[Vector3(0, 1.79, 0.02), Vector3(0.1, 1, 0.45), 0.075, 0.27],
				[Vector3(0.05, 1.78, -0.02), Vector3(0.75, 1, 0.1), 0.075, 0.3],
				[Vector3(-0.05, 1.78, -0.02), Vector3(-0.8, 0.8, 0.0), 0.075, 0.28],
				[Vector3(0.07, 1.73, -0.06), Vector3(1, 0.15, -0.35), 0.065, 0.24],
				[Vector3(-0.07, 1.73, -0.06), Vector3(-1, 0.3, -0.3), 0.065, 0.25],
				[Vector3(0, 1.78, -0.06), Vector3(0.15, 0.8, -0.8), 0.085, 0.3],
				[Vector3(0, 1.71, -0.09), Vector3(-0.2, -0.1, -1), 0.08, 0.24],
				[Vector3(0.025, 1.77, 0.07), Vector3(0.45, -0.35, 1), 0.035, 0.14],
				[Vector3(-0.03, 1.77, 0.065), Vector3(-0.7, -0.1, 0.8), 0.035, 0.13],
			], black)
		"Namekuseijin":
			max_hp = 110.0
			hp = 110.0
			ki_charge_rate = 32.0
			recolor(Color(0.3, 0.68, 0.22), Color(0.3, 0.12, 0.45), Color(0.75, 0.15, 0.15))
		_:
			add_hair([[Vector3(0, 1.74, -0.02), Vector3(0, 1, -0.2), 0.12, 0.13]], Color(0.2, 0.1, 0.03))


func busy() -> bool:
	return action != ""


func start_action(a: String, d: float) -> void:
	action = a
	t = 0.0
	dur = d
	did_hit = false
	queued = false


func _enemy_near(radius: float) -> Node3D:
	var e = get_parent().enemy
	if is_instance_valid(e) and not e.dead and global_position.distance_to(e.global_position) < radius:
		return e
	return null


func _start_hit(i: int) -> void:
	combo = i
	stamina -= 8.0
	start_action("atk", COMBO[i][1])
	var e := _enemy_near(6.0)
	if e:
		face(e.global_position - global_position)
	play(COMBO[i][0], COMBO[i][1], true)


func on_button(key: String) -> void:
	if dead or not get_parent().started:
		return
	match key:
		"atk":
			if action == "atk":
				queued = true
			elif not busy() and stamina >= 8.0:
				_start_hit(0)
		"blast":
			if not busy() and ki >= 18.0:
				ki -= 18.0
				start_action("blast", 0.5)
				var e := _enemy_near(40.0)
				if e:
					face(e.global_position - global_position)
				play("Spell_Simple_Shoot", 0.5, true)
		"tp":
			_teleport()


func _teleport() -> void:
	if ki < 20.0 or tp_cd > 0.0 or action == "hurt":
		return
	ki -= 20.0
	tp_cd = 1.0
	invul = 0.45
	var main = get_parent()
	main.spawn_flash(global_position)
	var e := _enemy_near(14.0)
	if e:
		# aparece nas costas do inimigo
		global_position = e.global_position + e.global_transform.basis.z * 1.4
		face(e.global_position - global_position)
	else:
		global_position -= global_transform.basis.z * 6.0
	reset_physics_interpolation()
	main.spawn_flash(global_position)
	start_action("teleport", 0.12)


func take_hit(amount: float, from: Vector3, unblockable: bool) -> void:
	if dead or invul > 0.0:
		return
	var main = get_parent()
	var front := -global_transform.basis.z
	var to := from - global_position
	to.y = 0.0
	if main.btn["blk"] and not busy() and stamina > 0.0 and front.dot(to.normalized()) > 0.0:
		stamina = maxf(0.0, stamina - amount * 1.6)
		hp -= amount * (0.6 if unblockable else 0.12)
		main.spawn_flash(global_position + front * 0.6, Color(0.4, 0.7, 1.0))
		return
	hp -= amount
	invul = 0.3
	main.spawn_flash(global_position, Color(1.0, 0.3, 0.2))
	var heavy := amount >= 15.0 or unblockable
	start_action("hurt", 0.6 if heavy else 0.3)
	play("Hit_Knockback" if heavy else "Hit_Chest", dur, true)


func revive() -> void:
	hp = max_hp
	ki = max_ki
	stamina = max_stamina
	velocity = Vector3.ZERO
	flying = false
	dead = false
	action = ""


func _do_hit() -> void:
	did_hit = true
	var main = get_parent()
	if action == "blast":
		var e = main.enemy
		var origin := global_position + Vector3(0, 1.2, 0) - global_transform.basis.z * 0.8
		var dir := -global_transform.basis.z
		if is_instance_valid(e):
			dir = (e.global_position + Vector3(0, 1.1, 0) - origin).normalized()
		main.spawn_blast(origin, dir, dmg * 1.6 * (1.0 + dmg_bonus), true)
		return
	var target := _enemy_near(2.4)
	if target:
		var to: Vector3 = target.global_position - global_position
		to.y = 0.0
		if (-global_transform.basis.z).dot(to.normalized()) > 0.3:
			target.take_damage(dmg * COMBO[combo][3] * (1.0 + dmg_bonus), combo == 2)


func _physics_process(delta: float) -> void:
	var main = get_parent()
	if not main.started or dead:
		return
	if hp <= 0.0:
		dead = true
		flash(Color(0, 0, 0, 0))
		aura.visible = false
		play("Death01", 0.0, true)
		main.on_player_defeated()
		return

	invul = maxf(0.0, invul - delta)
	tp_cd = maxf(0.0, tp_cd - delta)
	var j: Vector2 = main.joy_vec
	var h: Vector3 = Basis(Vector3.UP, main.cam_yaw) * Vector3(j.x, 0, j.y)
	var charging: bool = main.btn["ki"] and not flying and not busy() and is_on_floor()
	var blocking: bool = main.btn["blk"] and stamina > 0.0 and not busy()
	var speed := SPEED / gravity_mult
	if flying:
		speed *= 1.8

	if action != "":
		t += delta
		velocity.x = 0.0
		velocity.z = 0.0
		if action == "atk":
			var c: Array = COMBO[combo]
			if t < c[2] and _enemy_near(1.3) == null:
				var fwd := -global_transform.basis.z * float(c[4])
				velocity.x = fwd.x
				velocity.z = fwd.z
			if not did_hit and t >= c[2]:
				_do_hit()
			# encadeia o próximo golpe
			if queued and t >= c[2] + 0.08 and combo < 2 and stamina >= 8.0:
				_start_hit(combo + 1)
		elif action == "blast" and not did_hit and t >= 0.25:
			_do_hit()
		if t >= dur:
			action = ""
	elif charging:
		velocity.x = 0.0
		velocity.z = 0.0
		ki = minf(max_ki, ki + ki_charge_rate * delta)
		play("Spell_Simple_Idle_Loop")
	else:
		var mv := speed * (0.35 if blocking else 1.0)
		velocity.x = h.x * mv
		velocity.z = h.z * mv
		if blocking:
			var e := _enemy_near(8.0)
			face(e.global_position - global_position if e else h)
			play("Idle_Shield_Loop")
		else:
			face(h)
			if flying:
				play("Swim_Fwd_Loop" if h.length() > 0.2 else "Jump_Loop")
			elif not is_on_floor():
				play("Jump_Loop")
			elif h.length() > 0.15:
				play("Sprint_Loop")
				anim.speed_scale = clampf(h.length() / gravity_mult, 0.5, 1.0)
			else:
				play("Idle_Loop")
	if anim.assigned_animation != "Sprint_Loop":
		anim.speed_scale = 1.0

	aura.visible = charging or flying
	if not charging:
		ki = minf(max_ki, ki + 3.0 * delta)
	if not blocking:
		stamina = minf(max_stamina, stamina + 18.0 * delta)

	if flying:
		ki -= 6.0 * gravity_mult * delta
		takeoff -= delta
		if main.btn["pulo"]:
			velocity.y = FLY_SPEED / gravity_mult
		elif takeoff > 0.0:
			velocity.y = 6.0
		else:
			velocity.y = 0.0
		if ki <= 0.0:
			flying = false
	elif is_on_floor():
		velocity.y = 0.0
		if main.btn["pulo"] and not busy():
			velocity.y = JUMP_VEL
	else:
		velocity.y -= GRAV * delta

	move_and_slide()
