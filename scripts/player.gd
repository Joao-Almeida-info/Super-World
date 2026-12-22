extends "res://scripts/fighter.gd"

const SPEED := 6.5
const FLY_SPEED := 14.0
const GRAV := 16.0
# combo: animação, duração, momento do acerto, dano, avanço
const COMBO := [
	["p/jab", 0.36, 0.15, 1.0, 4.0],
	["p/cross", 0.42, 0.19, 1.2, 4.0],
	["p/kick", 0.52, 0.23, 1.5, 4.0],
	["p/hammer", 0.66, 0.30, 2.4, 5.0],
]

var race := ""
var max_hp := 100.0
var hp := 100.0
var max_ki := 100.0
var ki := 100.0
var max_stamina := 100.0
var stamina := 100.0
var ki_charge_rate := 24.0
var dmg := 10.0
var dmg_bonus := 0.0
var gravity_mult := 1.0
var flying := false
var dead := false
var aura_color := Color(1.0, 0.55, 0.15)

var action := ""  # atk, blast, beam, hurt, teleport, takeoff, dash
var t := 0.0
var dur := 0.0
var combo := 0
var queued := false
var did_hit := false
var invul := 0.0
var tp_cd := 0.0
var beam: Node3D
var original_mesh: Mesh
var push := Vector3.ZERO
var charge_t := 0.0


func _ready() -> void:
	build_body()
	original_mesh = body_mesh.mesh
	set_race("Humano")


func set_race(r: String) -> void:
	race = r
	for c in skeleton.get_children():
		if c is BoneAttachment3D:
			c.queue_free()
	body_mesh.mesh = original_mesh
	max_hp = 100.0
	dmg = 10.0
	ki_charge_rate = 24.0
	match r:
		"Áureo":
			dmg = 13.0
			aura_color = Color(1.0, 0.35, 0.2)
			recolor(Color(0.72, 0.47, 0.33), Color(0.5, 0.06, 0.12), Color(0.14, 0.13, 0.17))
			# cabelo longo jogado para trás
			add_hair([
				[Vector3(0, 1.80, 0.05), Vector3(0, 0.45, -0.9), Vector3(0, -0.15, -0.25), 0.075, 0.30],
				[Vector3(0.05, 1.79, 0.03), Vector3(0.3, 0.3, -0.9), Vector3(0.05, -0.3, -0.1), 0.065, 0.32],
				[Vector3(-0.05, 1.79, 0.03), Vector3(-0.3, 0.3, -0.9), Vector3(-0.05, -0.3, -0.1), 0.065, 0.32],
				[Vector3(0.08, 1.74, -0.01), Vector3(0.3, 0.0, -0.95), Vector3(0.0, -0.4, 0.05), 0.055, 0.30],
				[Vector3(-0.08, 1.74, -0.01), Vector3(-0.3, 0.0, -0.95), Vector3(0.0, -0.4, 0.05), 0.055, 0.30],
				[Vector3(0, 1.76, -0.08), Vector3(0, -0.2, -0.95), Vector3(0, -0.6, 0.15), 0.085, 0.38],
				[Vector3(0.05, 1.70, -0.09), Vector3(0.15, -0.6, -0.7), Vector3(0, -0.4, 0.2), 0.06, 0.32],
				[Vector3(-0.05, 1.70, -0.09), Vector3(-0.15, -0.6, -0.7), Vector3(0, -0.4, 0.2), 0.06, 0.32],
			], Color(0.88, 0.88, 0.92))
			add_scarf(Color(0.95, 0.75, 0.25))
		"Cristalino":
			max_hp = 115.0
			ki_charge_rate = 34.0
			aura_color = Color(0.3, 0.9, 0.85)
			recolor(Color(0.35, 0.5, 0.68), Color(0.12, 0.16, 0.24), Color(0.3, 0.8, 0.78))
			# crista de cristal
			add_hair([
				[Vector3(0, 1.80, 0.03), Vector3(0, 0.9, -0.3), Vector3.ZERO, 0.035, 0.16],
				[Vector3(0, 1.80, -0.05), Vector3(0, 0.8, -0.6), Vector3.ZERO, 0.045, 0.22],
				[Vector3(0, 1.76, -0.1), Vector3(0, 0.4, -0.9), Vector3.ZERO, 0.04, 0.18],
			], Color(0.35, 0.9, 0.88))
			add_scarf(Color(0.9, 0.9, 0.95))
		_:
			aura_color = Color(0.35, 0.65, 1.0)
			recolor(Color(0.93, 0.7, 0.54), Color(0.06, 0.36, 0.4), Color(0.12, 0.13, 0.2))
			# cabelo curto de lado
			add_hair([
				[Vector3(-0.04, 1.80, 0.04), Vector3(0.8, 0.35, 0.35), Vector3(0.1, -0.35, 0), 0.055, 0.17],
				[Vector3(-0.03, 1.81, 0.0), Vector3(0.85, 0.35, 0.0), Vector3(0.1, -0.35, 0), 0.055, 0.17],
				[Vector3(-0.02, 1.80, -0.05), Vector3(0.7, 0.2, -0.5), Vector3(0, -0.35, 0), 0.055, 0.16],
				[Vector3(-0.06, 1.78, 0.0), Vector3(-0.5, 0.1, -0.4), Vector3(0, -0.5, 0), 0.05, 0.12],
			], Color(0.24, 0.11, 0.06))
			add_scarf(Color(0.95, 0.45, 0.15))
	hp = max_hp


func busy() -> bool:
	return action != ""


func start_action(a: String, d: float) -> void:
	if action == "beam" and a != "beam":
		_stop_beam()
	action = a
	t = 0.0
	dur = d
	did_hit = false
	queued = false


func _stop_beam() -> void:
	if is_instance_valid(beam):
		beam.queue_free()
	beam = null


func _target(radius: float) -> Node3D:
	var e = get_parent().enemy
	if is_instance_valid(e) and not e.dead and global_position.distance_to(e.global_position) < radius:
		return e
	return null


func _start_hit(i: int) -> void:
	combo = i
	stamina = maxf(0.0, stamina - 7.0)
	start_action("atk", COMBO[i][1])
	var e := _target(6.0)
	if e:
		face(e.global_position - global_position)
	play(COMBO[i][0], 1.0, true, 0.07)
	get_parent().fx.sound("whoosh", 1.2 - i * 0.12)


func toggle_fly() -> void:
	if dead or action in ["hurt", "beam"]:
		return
	if flying:
		flying = false
	elif ki > 10.0:
		start_action("takeoff", 0.45)
		play("p/takeoff", 1.0, true, 0.08)


func on_button(key: String) -> void:
	var main = get_parent()
	if dead or not main.started or main.clash:
		return
	match key:
		"atk":
			if action == "atk":
				queued = true
			elif not busy() and stamina >= 7.0:
				var e := _target(30.0)
				if e and main.locked and global_position.distance_to(e.global_position) > 3.2 and ki >= 6.0:
					# investida até o inimigo travado
					ki -= 6.0
					start_action("dash", 1.2)
					play("p/fly", 1.4, true, 0.1)
					main.fx.sound("teleport", 0.6, -4.0)
					main.fx.ring(global_position + Vector3(0, 1, 0), aura_color, 2.0)
				else:
					_start_hit(0)
		"blast":
			if not busy() and ki >= 12.0:
				ki -= 12.0
				start_action("blast", 0.34)
				var e := _target(60.0)
				if e:
					face(e.global_position - global_position)
				play("p/cross", 1.3, true, 0.07)
		"beam":
			if not busy() and ki >= 35.0:
				ki -= 35.0
				start_action("beam", 1.9)
				play("p/beam_charge", 0.85, true, 0.12)
				main.fx.sound("beamcharge")
				if is_instance_valid(main.enemy):
					face(main.enemy.global_position - global_position)
					main.enemy.on_player_beam()
		"tp":
			_teleport()


func _teleport() -> void:
	if ki < 15.0 or tp_cd > 0.0 or action in ["hurt", "beam"]:
		return
	ki -= 15.0
	tp_cd = 0.9
	invul = 0.45
	var fx = get_parent().fx
	fx.flash(global_position + Vector3(0, 1, 0), aura_color, 2.0)
	var e := _target(18.0)
	if e:
		global_position = e.global_position + e.global_transform.basis.z * 1.5
		global_position.y = maxf(global_position.y, 0.0)
		face(e.global_position - global_position)
		if e.global_position.y > 1.0:
			flying = true
	else:
		global_position -= global_transform.basis.z * 6.0
	fx.flash(global_position + Vector3(0, 1, 0), aura_color, 2.0)
	fx.sound("teleport")
	start_action("teleport", 0.14)
	play("p/glide", 1.0, true, 0.03)


func take_hit(amount: float, from: Vector3, unblockable: bool) -> void:
	var main = get_parent()
	if dead or invul > 0.0 or main.clash:
		return
	var to := from - global_position
	to.y = 0.0
	to = to.normalized()
	if main.btn["blk"] and not busy() and stamina > 0.0 and (-global_transform.basis.z).dot(to) > 0.0:
		stamina = maxf(0.0, stamina - amount * 1.6)
		hp -= amount * (0.6 if unblockable else 0.12)
		push = -to * 5.0
		main.fx.flash(global_position + to * 0.6 + Vector3(0, 1.2, 0), Color(0.5, 0.8, 1.0), 1.2)
		main.fx.sound("block")
		return
	hp -= amount
	invul = 0.35
	var heavy := amount >= 15.0 or unblockable
	main.fx.impact(global_position + Vector3(0, 1.2, 0), heavy)
	main.fx.sound("heavy" if heavy else "hit")
	main.fx.shake(0.3 if heavy else 0.12)
	main.fx.hitstop(0.1 if heavy else 0.05)
	push = -to * (13.0 if heavy else 4.0)
	start_action("hurt", 0.6 if heavy else 0.3)
	play("Hit_Knockback" if heavy else "Hit_Chest", 1.3, true, 0.05)


func revive() -> void:
	hp = max_hp
	ki = max_ki
	stamina = max_stamina
	velocity = Vector3.ZERO
	push = Vector3.ZERO
	flying = false
	dead = false
	action = ""
	play("p/idle", 1.0, true)


func _do_hit() -> void:
	did_hit = true
	var main = get_parent()
	if action == "blast":
		var origin := global_position + Vector3(0, 1.3, 0) - global_transform.basis.z * 0.8
		var dir := -global_transform.basis.z
		var foe := _target(60.0)
		if foe:
			dir = (foe.global_position + Vector3(0, 1.1, 0) - origin).normalized()
		main.spawn_blast(origin, dir, dmg * 0.9 * (1.0 + dmg_bonus), true)
		main.fx.sound("blast", 1.2)
		return
	var target := _target(2.6)
	if target:
		var to: Vector3 = target.global_position - global_position
		to.y = 0.0
		if (-global_transform.basis.z).dot(to.normalized()) > 0.2:
			target.take_damage(dmg * COMBO[combo][3] * (1.0 + dmg_bonus), combo == 3)


func _update_action(delta: float) -> void:
	var main = get_parent()
	t += delta
	velocity = Vector3(0, velocity.y, 0)
	match action:
		"atk":
			var c: Array = COMBO[combo]
			if t < c[2] and _target(1.3) == null:
				velocity += -global_transform.basis.z * float(c[4])
			if not did_hit and t >= c[2]:
				_do_hit()
			if queued and t >= c[2] + 0.1 and combo < 3 and stamina >= 7.0:
				_start_hit(combo + 1)
		"blast":
			if not did_hit and t >= 0.14:
				_do_hit()
		"dash":
			var e := _target(60.0)
			if e == null:
				action = ""
				return
			var to: Vector3 = e.global_position - global_position
			face(to)
			velocity = to.normalized() * 30.0
			if to.length() < 2.0:
				velocity = Vector3.ZERO
				if e.global_position.y > 1.0:
					flying = true
				_start_hit(0)
				return
		"takeoff":
			if not did_hit and t >= 0.2:
				did_hit = true
				flying = true
				main.fx.smash_ground(global_position, 1.7)
			if did_hit:
				velocity.y = lerpf(16.0, 3.0, clampf((t - 0.2) / 0.25, 0.0, 1.0))
		"beam":
			velocity = Vector3.ZERO
			if not did_hit and t >= 0.55:
				did_hit = true
				play("p/beam_fire", 1.0, true, 0.06)
				beam = main.spawn_beam(self, true, dmg * 3.6 * (1.0 + dmg_bonus))
			if main.clash:
				t = 0.6  # a disputa segura os dois no lugar
			elif did_hit and not is_instance_valid(beam):
				action = ""
				return
	if t >= dur:
		action = ""


func _physics_process(delta: float) -> void:
	var main = get_parent()
	if not main.started:
		return
	if dead:
		velocity = Vector3(0, 0.0 if is_on_floor() else velocity.y - GRAV * delta, 0)
		move_and_slide()
		return
	if hp <= 0.0:
		dead = true
		_stop_beam()
		flash(Color(0, 0, 0, 0))
		set_aura(false)
		main.fx.loop_sound("charge", false)
		main.fx.loop_sound("wind", false)
		play("Death01", 1.0, true)
		main.on_player_defeated()
		return

	invul = maxf(0.0, invul - delta)
	tp_cd = maxf(0.0, tp_cd - delta)
	var j: Vector2 = main.joy_vec
	var h: Vector3 = Basis(Vector3.UP, main.cam_yaw) * Vector3(j.x, 0, j.y)
	var free := not busy()
	var charging: bool = main.btn["ki"] and free and (flying or is_on_floor()) and not main.clash
	var blocking: bool = main.btn["blk"] and stamina > 0.0 and free and not charging
	var foe: Node3D = _target(60.0) if main.locked else null
	var was_air := not is_on_floor()
	var fall := velocity.y
	pitch_extra = lerpf(pitch_extra, 0.0, 1.0 - exp(-10.0 * delta))

	if not free:
		_update_action(delta)
	else:
		var speed := (FLY_SPEED if flying else SPEED) / gravity_mult * (0.35 if blocking else 1.0)
		if charging:
			speed = 0.0
		# acelera e freia aos poucos, dá peso ao corpo
		var want := h * speed
		var k := 1.0 - exp(-(5.0 if flying else 12.0) * delta)
		velocity.x = lerpf(velocity.x, want.x, k)
		velocity.z = lerpf(velocity.z, want.z, k)
		if foe and not (flying and h.length() > 0.5 and j.y < 0.3):
			turn(foe.global_position - global_position, delta)
		else:
			turn(h, delta, 7.0 if flying else 14.0)

		if charging:
			ki = minf(max_ki, ki + ki_charge_rate * delta)
			play("p/charge")
		elif blocking:
			play("p/block")
		elif flying:
			if h.length() > 0.35 and (foe == null or j.y < 0.3):
				play("p/fly", 1.0, false, 0.3)
				pitch_extra = lerpf(pitch_extra, -velocity.y * 0.04, 0.2)
			else:
				play("p/hover", 1.0, false, 0.3)
		elif not is_on_floor():
			play("Jump_Loop")
		elif h.length() > 0.15:
			var fwd := -global_transform.basis.z.dot(h)
			play("Sprint_Loop" if fwd < 0.0 or foe == null else "p/glide")
			if anim.assigned_animation == "Sprint_Loop":
				anim.speed_scale = clampf(h.length() / gravity_mult, 0.5, 1.0)
		else:
			play("p/idle", 1.0, false, 0.22)
	if anim.assigned_animation != "Sprint_Loop":
		anim.speed_scale = 1.0

	# altura
	if action == "beam" or action == "dash" or action == "takeoff":
		pass
	elif flying:
		ki -= 3.5 * gravity_mult * delta
		var up := 0.0
		if main.btn["pulo"]:
			up = 9.0 / gravity_mult
		elif foe and main.btn["atk"] == false and absf(foe.global_position.y - global_position.y) > 0.6:
			up = clampf((foe.global_position.y - global_position.y) * 1.5, -6.0, 6.0) if h.length() > 0.35 else 0.0
		velocity.y = lerpf(velocity.y, up, 1.0 - exp(-7.0 * delta))
		if ki <= 0.0:
			ki = 0.0
			flying = false
	elif is_on_floor():
		velocity.y = 0.0
		if main.btn["pulo"] and free and not charging:
			velocity.y = 8.0 / sqrt(gravity_mult)
	else:
		velocity.y -= GRAV * delta

	push = push.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	velocity.x += push.x
	velocity.z += push.z
	move_and_slide()
	velocity.x -= push.x
	velocity.z -= push.z

	# aterrissagem forte quebra o chão
	if was_air and is_on_floor() and fall < -13.0:
		main.fx.smash_ground(global_position, 1.3)
	if flying and is_on_floor() and action == "" and velocity.y <= 0.0 and not main.btn["pulo"] and h.length() < 0.1:
		flying = false

	if charging:
		charge_t += delta
		if charge_t > 0.35:
			charge_t = 0.0
			if is_on_floor():
				main.fx.debris(global_position, 4, 5.0, 1.4)
				main.fx.dust(global_position, 4, 1.8)
			main.fx.shake(0.05)
	var fast := flying and velocity.length() > 5.0
	set_aura(charging or fast or action in ["dash", "beam", "takeoff"], aura_color, 1.15 if charging else 0.85)
	main.fx.loop_sound("charge", charging)
	main.fx.loop_sound("wind", fast or action == "dash")
	apply_lean(delta, 0.3 if flying else 1.0)

	if not charging:
		ki = minf(max_ki, ki + 2.5 * delta)
	if not blocking and action != "atk":
		stamina = minf(max_stamina, stamina + 20.0 * delta)
