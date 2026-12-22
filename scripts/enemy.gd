extends "res://scripts/fighter.gd"

const SPEED := 4.2
const YELLOW := Color(1.0, 0.9, 0.1, 0.45)  # dá para bloquear
const RED := Color(1.0, 0.05, 0.05, 0.55)   # teleporte ou saia de perto
# golpes: preparo (aviso), acertos, recuperação (janela para punir)
const MOVES := {
	"sequencia": {"anims": ["Punch_Jab", "Punch_Cross"], "windup": 0.45, "swing": 0.4, "recover": 0.55, "reach": 2.3, "mult": 1.0, "red": false},
	"gancho": {"anims": ["Melee_Hook"], "windup": 0.95, "swing": 0.35, "recover": 1.1, "reach": 2.7, "mult": 2.6, "red": true},
	"investida": {"anims": ["Shield_Dash"], "windup": 0.6, "swing": 0.6, "recover": 0.9, "reach": 1.8, "mult": 1.8, "red": true},
	"rajada": {"anims": ["Spell_Simple_Shoot"], "windup": 0.7, "swing": 0.35, "recover": 0.8, "reach": 60.0, "mult": 1.5, "red": false},
}

var max_hp := 180.0
var hp := 180.0
var dmg := 8.0
var dead := false
var state := "chase"  # chase, windup, swing, recover, stagger
var move := ""
var t := 0.0
var hits := 0
var second := false
var cooldown := 1.0
var poise := 0.0


func _ready() -> void:
	build_body()
	recolor(Color(0.92, 0.9, 0.95), Color(0.16, 0.13, 0.2), Color(0.55, 0.1, 0.65))


func _set_state(s: String) -> void:
	state = s
	t = 0.0


func _start(m: String) -> void:
	move = m
	hits = 0
	second = false
	_set_state("windup")
	var d: Dictionary = MOVES[m]
	flash(RED if d["red"] else YELLOW)
	# preparo: começa a animação em câmera lenta, para dar para ler o golpe
	play(d["anims"][0], d["windup"] * 4.0, true)


func _choose(dist: float) -> void:
	if dist > 9.0:
		_start("rajada" if randf() < 0.6 else "investida")
	elif dist > 3.5:
		_start("investida")
	else:
		_start("sequencia" if randf() < 0.62 else "gancho")


func _physics_process(delta: float) -> void:
	var main = get_parent()
	if dead or not main.started:
		return
	var p = main.player
	if p.dead:
		play("Idle_FoldArms_Loop")
		flash(Color(0, 0, 0, 0))
		return

	var to: Vector3 = p.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	t += delta
	cooldown -= delta
	poise = maxf(0.0, poise - delta * 8.0)
	velocity.x = 0.0
	velocity.z = 0.0
	# o inimigo também voa quando você está no alto
	if p.global_position.y > 1.5 or global_position.y > 0.1:
		velocity.y = clampf(to.y * 3.0, -7.0, 7.0)
	else:
		velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta

	var d: Dictionary = MOVES.get(move, {})
	match state:
		"chase":
			face(flat)
			if cooldown <= 0.0 and (dist < 2.6 or (randf() < delta * 1.2)):
				_choose(dist)
			elif dist > 2.0:
				velocity.x = flat.normalized().x * SPEED
				velocity.z = flat.normalized().z * SPEED
				play("Sprint_Loop")
			else:
				play("Idle_Loop")
		"windup":
			# para de mirar no fim do preparo: dá para esquivar
			if t < d["windup"] * 0.75:
				face(flat)
			if t >= d["windup"]:
				_set_state("swing")
				flash(Color(0, 0, 0, 0))
				play(d["anims"][0], d["swing"], true)
		"swing":
			if move == "investida":
				velocity = -global_transform.basis.z * 14.0
				if dist < 1.0:
					velocity.x = 0.0
					velocity.z = 0.0
				if hits == 0:
					_strike(p, d)
			elif hits == 0 and t >= d["swing"] * 0.5:
				hits = 1
				if move == "rajada":
					var origin := global_position + Vector3(0, 1.2, 0) - global_transform.basis.z * 0.8
					main.spawn_blast(origin, (p.global_position + Vector3(0, 1.1, 0) - origin).normalized(), dmg * d["mult"], false)
				else:
					_strike(p, d)
			if t >= d["swing"]:
				if move == "sequencia" and not second:
					# segundo soco da sequência
					second = true
					hits = 0
					_set_state("swing")
					face(flat)
					play(d["anims"][1], d["swing"], true)
				else:
					_set_state("recover")
					play("Idle_Loop")
		"recover":
			if t >= d["recover"]:
				cooldown = randf_range(0.3, 1.2)
				_set_state("chase")
		"stagger":
			if t >= 0.6:
				cooldown = 0.4
				_set_state("chase")

	aura.visible = state == "windup" and move == "rajada"
	move_and_slide()


func _strike(p, d: Dictionary) -> void:
	var to: Vector3 = p.global_position - global_position
	if to.length() > d["reach"]:
		return
	to.y = 0.0
	if (-global_transform.basis.z).dot(to.normalized()) < 0.2:
		return
	p.take_hit(dmg * d["mult"], global_position, d["red"])
	hits = 1


func take_damage(amount: float, heavy: bool) -> void:
	if dead:
		return
	var main = get_parent()
	# golpear na recuperação dá dano extra
	if state == "recover":
		amount *= 1.5
	hp -= amount
	poise += amount
	main.spawn_flash(global_position, Color(1.0, 0.8, 0.3))
	if hp <= 0.0:
		dead = true
		flash(Color(0, 0, 0, 0))
		aura.visible = false
		play("Death01", 0.0, true)
		main.on_enemy_defeated(self)
		return
	# só interrompe se o golpe for forte o bastante; o gancho e a investida aguentam
	var armored := state in ["windup", "swing"] and move in ["gancho", "investida"]
	if not armored and (heavy or poise > 30.0 or state in ["chase", "stagger"]):
		poise = 0.0
		flash(Color(0, 0, 0, 0))
		move = ""
		_set_state("stagger")
		play("Hit_Knockback" if heavy else "Hit_Chest", 0.6, true)
