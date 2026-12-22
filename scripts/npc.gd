extends "res://scripts/fighter.gd"
# Morador: anda perto de casa, olha para quem chega e conversa.
var home := Vector2.ZERO   # posição no planeta
var roam := 8.0
var who := ""
var goal := Vector2.ZERO
var wait := 0.0
var fixed := {}
var sd := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = sd
	build_body()
	var d: Dictionary = fixed
	if d.is_empty():
		d = Look.preset(Look.RACES[rng.randi() % Look.RACES.size()])
		for k in ["hair", "hairc", "suit", "iris"]:
			d[k] = rng.randi() % int(Look.SIZES[k])
		d["build"] = rng.randi() % 2
		d["eyes"] = [0, 3][rng.randi() % 2]
		d["marks"] = [0, 0, 4][rng.randi() % 3]
		d["scarf"] = rng.randi() % 2
	apply_look(d)
	goal = home
	wait = rng.randf_range(1.0, 6.0)
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true


func _physics_process(delta: float) -> void:
	var main = get_parent().get_parent()
	var w = main.world
	var here: Vector2 = w.to_abs(global_position)
	var p: Vector3 = main.player.global_position - global_position
	velocity = Vector3.ZERO
	if p.length() > 90.0:
		anim.pause()
		return
	if p.length() < 5.0:
		turn(p, delta, 6.0)
		play("Idle_Loop", 1.0, false, 0.3)
	elif here.distance_to(goal) > 0.6 and roam > 0.0:
		var d := (goal - here).normalized()
		turn(Vector3(d.x, 0, d.y), delta, 5.0)
		velocity = Vector3(d.x, 0, d.y) * 1.35
		global_position += velocity * delta
		play("Walk_Loop", 1.0, false, 0.3)
	else:
		play("Idle_Loop", 1.0, false, 0.3)
		wait -= delta
		if wait <= 0.0:
			wait = rng.randf_range(3.0, 9.0)
			goal = home + Vector2(rng.randf_range(-roam, roam), rng.randf_range(-roam, roam))
	if not anim.is_playing():
		anim.play()
	global_position.y = w.ground(global_position.x, global_position.z)
