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
var aura_color := Color(1.0, 0.8, 0.12)
var run := 1.0
var dodge_cost := 18.0
var dodge_dir := Vector3.ZERO
var turbo := 0.0
var was_charging := false
var look := {}

var action := ""  # atk, blast, beam, hurt, teleport, takeoff, dash
var t := 0.0
var dur := 0.0
var combo := 0
var queued := false
var did_hit := false
var invul := 0.0
var tp_cd := 0.0
var beam: Node3D
var push := Vector3.ZERO
var charge_t := 0.0


func _ready() -> void:
	build_body()
	set_look(Look.load_saved())


func set_look(d: Dictionary) -> void:
	look = d
	race = d["race"]
	var st: Array = Look.STATS[race]
	max_hp = st[0]
	max_stamina = st[1]
	dmg = st[2]
	ki_charge_rate = st[3]
	run = st[4]
	dodge_cost = st[5]
	aura_color = Look.AURAS[d["aura"]]
	apply_look(d)
	hp = max_hp
	stamina = max_stamina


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
		turbo = 0.0
	else:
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
		"dodge":
			_dodge()


# esquiva: lado do direcional; no meio dela nenhum golpe acerta
func _dodge() -> void:
	if stamina < dodge_cost or action in ["hurt", "beam", "dodge", "takeoff"]:
		return
	var main = get_parent()
	stamina -= dodge_cost
	var h: Vector3 = main.move_dir()
	h.y = 0.0
	if h.length() < 0.2:
		h = global_transform.basis.z  # sem direção: pula para trás
	dodge_dir = h.normalized()
	invul = maxf(invul, 0.36)
	start_action("dodge", 0.48)
	main.fx.sound("dodge")
	if not flying:
		main.fx.dust(global_position, 5, 1.0)
	var lv := global_transform.basis.inverse() * dodge_dir
	if flying or absf(lv.x) > absf(lv.z) * 0.9 or lv.z > 0.0:
		if lv.z > absf(lv.x):
			play("p/dodge_l" if randf() < 0.5 else "p/dodge_r", 1.0, true, 0.04)
		else:
			play("p/dodge_r" if lv.x > 0.0 else "p/dodge_l", 1.0, true, 0.04)
	else:
		face(dodge_dir)
		play("Roll", anim.get_animation("Roll").length / 0.55, true, 0.05)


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
		face(e.global_position - global_position)
		if e.altitude() > 1.0:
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
		"dodge":
			velocity += dodge_dir * lerpf(13.0, 1.5, smoothstep(0.1, 1.0, t / dur)) * run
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
				if e.altitude() > 1.0:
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


func altitude() -> float:
	return global_position.y - float(get_parent().world.ground(global_position.x, global_position.z))


func _physics_process(delta: float) -> void:
	var main = get_parent()
	if not main.started or main.map_open:
		update_aura(delta)
		return
	if dead:
		velocity = Vector3(0, 0.0 if grounded else velocity.y - GRAV * delta, 0)
		move_on_world(main.world)
		update_aura(delta)
		return
	if hp <= 0.0:
		dead = true
		_stop_beam()
		flash(Color(0, 0, 0, 0))
		set_aura(false)
		effort(false)
		main.fx.loop_sound("charge", false)
		main.fx.loop_sound("wind", false)
		play("Death01", 1.0, true)
		main.on_player_defeated()
		return

	invul = maxf(0.0, invul - delta)
	tp_cd = maxf(0.0, tp_cd - delta)
	var h: Vector3 = main.move_dir()
	var stick: float = main.joy_vec.length()
	var free := not busy()
	var charging: bool = main.btn["ki"] and free and not main.clash
	var foe: Node3D = _target(60.0) if main.locked else null
	# no ar, sem inimigo na mira, Bloquear serve para descer
	var blocking: bool = main.btn["blk"] and stamina > 0.0 and free and not charging and not (flying and foe == null)
	var was_air := not grounded
	var fall := velocity.y
	var pitch_goal := 0.0

	if not free:
		turbo = maxf(0.0, turbo - delta)
		_update_action(delta)
	elif flying:
		_fly(main, delta, h, stick, foe, charging, blocking)
		if anim.assigned_animation == "p/fly" and velocity.length() > 1.0:
			pitch_goal = -asin(clampf(velocity.y / velocity.length(), -0.95, 0.95)) * 0.9
	else:
		var speed := SPEED * run / gravity_mult * (0.35 if blocking else 1.0)
		if charging:
			speed = 0.0
		# acelera e freia aos poucos, dá peso ao corpo
		var k := 1.0 - exp(-12.0 * delta)
		velocity.x = lerpf(velocity.x, h.x * speed, k)
		velocity.z = lerpf(velocity.z, h.z * speed, k)
		if foe:
			turn(foe.global_position - global_position, delta)
		else:
			turn(h, delta)
		if charging:
			ki = minf(max_ki, ki + ki_charge_rate * delta)
			play("p/charge")
		elif blocking:
			play("p/block")
		elif not grounded:
			play("Jump_Loop")
		elif foe:
			play_guard_step()
		elif stick > 0.15:
			play("Sprint_Loop" if stick > 0.6 else "Jog_Fwd_Loop", 1.0, false, 0.2)
		else:
			play("p/idle", 1.0, false, 0.22)
	pitch_extra = lerpf(pitch_extra, pitch_goal, 1.0 - exp(-8.0 * delta))

	if action in ["beam", "dash", "takeoff"] or (flying and free):
		pass
	elif flying:
		velocity.y = lerpf(velocity.y, 0.0, 1.0 - exp(-7.0 * delta))
	elif grounded:
		velocity.y = 0.0
		if main.btn["pulo"] and free and not charging:
			velocity.y = 8.0 / sqrt(gravity_mult)
			grounded = false
	else:
		velocity.y = maxf(velocity.y - GRAV * delta, -70.0)

	push = push.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	velocity.x += push.x
	velocity.z += push.z
	move_on_world(main.world)
	velocity.x -= push.x
	velocity.z -= push.z

	# aterrissagem forte quebra o chão
	if was_air and grounded:
		if fall < -13.0:
			main.fx.smash_ground(global_position, 1.3 if fall > -35.0 else 2.4)
			play("Jump_Land", 1.4, true, 0.05)
		if flying and action == "" and not main.btn["pulo"] and (fall < -2.0 or stick < 0.1):
			flying = false
			turbo = 0.0

	if charging and not was_charging:
		main.fx.sound("kistart")
		main.fx.ring(global_position + Vector3(0, 0.3, 0), aura_color, 4.5, 0.5)
		main.fx.shake(0.3)
	was_charging = charging
	if charging:
		charge_t += delta
		if charge_t > 0.35:
			charge_t = 0.0
			if grounded:
				main.fx.debris(global_position, 4, 5.0, 1.4)
				main.fx.dust(global_position, 4, 1.8)
			main.fx.shake(0.05)
	var fast := flying and velocity.length() > 7.0
	set_aura(charging or fast or action in ["dash", "beam", "takeoff"], aura_color, 1.0 if charging else 0.72)
	effort(charging or action in ["beam", "atk", "hurt", "takeoff"])
	main.fx.loop_sound("charge", charging)
	main.fx.loop_sound("wind", fast or action == "dash")
	apply_lean(delta, 0.2 if flying else 1.0)
	update_aura(delta)

	if not charging:
		ki = minf(max_ki, ki + 2.5 * delta)
	if not blocking and not action in ["atk", "dodge"]:
		stamina = minf(max_stamina, stamina + 24.0 * delta)


# voo livre: não gasta ki e não tem teto; segue para onde a câmera aponta
func _fly(main, delta: float, h: Vector3, stick: float, foe: Node3D, charging: bool, blocking: bool) -> void:
	var want := Vector3.ZERO
	var j: Vector2 = main.joy_vec
	if charging:
		ki = minf(max_ki, ki + ki_charge_rate * delta)
		play("p/charge")
		turbo = 0.0
	elif foe:
		turbo = 0.0
		want = h * FLY_SPEED * (0.4 if blocking else 1.0)
		var dy: float = foe.global_position.y - global_position.y
		if j.y < -0.4 and absf(dy) > 0.5:
			want.y = clampf(dy * 1.5, -9.0, 9.0)
		turn(foe.global_position - global_position, delta)
	else:
		if stick > 0.15:
			var c: Basis = main.camera.global_transform.basis
			var dir := (c.z * j.y + c.x * j.x)
			# direcional todo para a frente por um tempo liga o turbo
			turbo = minf(1.0, turbo + delta * 0.3) if stick > 0.9 and j.y < -0.5 else maxf(0.0, turbo - delta * 1.5)
			want = dir * lerpf(FLY_SPEED, main.TURBO_SPEED, turbo * turbo)
			turn(dir, delta, 7.0)
		else:
			turbo = maxf(0.0, turbo - delta * 2.0)
	if main.btn["pulo"]:
		want.y += lerpf(11.0, 60.0, turbo)
	if main.btn["blk"] and foe == null:
		want.y -= lerpf(13.0, 60.0, turbo)
	velocity = velocity.lerp(want, 1.0 - exp(-4.5 * delta))
	if charging:
		return
	if blocking:
		play("p/block")
	elif velocity.length() > 5.0 and (foe == null or j.y < 0.3) and stick > 0.3:
		play("p/fly", 1.0, false, 0.3)
	else:
		play("p/hover", 1.0, false, 0.3)
