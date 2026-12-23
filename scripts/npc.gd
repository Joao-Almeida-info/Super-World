extends "res://scripts/fighter.gd"
# Morador: anda perto de casa, olha para quem chega e conversa.
var home := Vector2.ZERO   # posição no planeta
var roam := 8.0
var who := ""
var goal := Vector2.ZERO
var wait := 0.0
var fixed := {}
var sd := 0
var greeted := false
var habit := "Idle_Loop"
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = sd
	build_body()
	var d: Dictionary = fixed
	if d.is_empty():
		d = Look.preset(Look.RACES[rng.randi() % Look.RACES.size()])
		for k in ["hair", "hairc", "cut", "c1", "c2", "c3", "iris", "height", "beard", "brows", "nose", "mouth"]:
			d[k] = rng.randi() % int(Look.SIZES[k])
		d["build"] = rng.randi() % 2
		d["eyes"] = [0, 3, 6, 7][rng.randi() % 4]
		d["mood"] = [0, 0, 1, 3, 6][rng.randi() % 5]
		d["marks"] = [0, 0, 4][rng.randi() % 3]
		if d["cut"] == 5:
			d["cut"] = 7
		d["acc"] = [0, 0, 2, 4, 6][rng.randi() % 5]
	if fixed.is_empty():
		# nome de mulher, corpo de mulher; cada um com o seu rosto
		d["sex"] = 1 if who.ends_with("a") or who in ["Odete", "Pilar", "Nadir", "Flor"] else 0
		d["face"] = rng.randi() % 7
		if d["sex"] == 1:
			d["beard"] = 0
	apply_look(d)
	goal = home
	if roam > 0.0:
		habit = ["Idle_Loop", "Idle_Loop", "p/fold", "Dance_Loop"][rng.randi() % 4]
	wait = rng.randf_range(1.0, 6.0)
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true


func anim_set() -> Array:
	return ["Idle_Loop", "Walk_Loop", "Idle_Talking_Loop", "Dance_Loop", "wave", "fold"]


func _physics_process(delta: float) -> void:
	var main = get_parent().get_parent()
	var w = main.world
	var here: Vector2 = w.to_abs(global_position)
	var p: Vector3 = main.player.global_position - global_position
	velocity = Vector3.ZERO
	gaze = Vector3.INF
	feel = "happy" if anim.assigned_animation == "p/wave" else ("talk" if lip.x >= 0.0 else "")
	if p.length() > 90.0:
		anim.pause()
		return
	if p.length() < 5.0:
		turn(p, delta, 9.0 if main.talking else 6.0)
		gaze = main.player.global_position + Vector3(0, 1.5, 0)
		if main.talking and anim.assigned_animation == "p/wave":
			play("Idle_Loop", 1.0, false, 0.5)
			greeted = true
		elif not greeted and not main.talking:
			greeted = true
			play("p/wave", 1.0, true, 0.2)
		elif anim.assigned_animation != "p/wave" or not anim.is_playing():
			play("Idle_Talking_Loop" if lip.x >= 0.0 else "Idle_Loop", 1.0, false, 0.45)
	elif here.distance_to(goal) > 0.6 and roam > 0.0 and habit == "Idle_Loop":
		greeted = greeted and p.length() < 25.0
		var d := (goal - here).normalized()
		turn(Vector3(d.x, 0, d.y), delta, 5.0)
		velocity = Vector3(d.x, 0, d.y) * 0.97
		global_position += velocity * delta
		play("Walk_Loop", 1.0, false, 0.3)
	else:
		play(habit, 1.0, false, 0.3)
		wait -= delta
		if wait <= 0.0:
			wait = rng.randf_range(3.0, 9.0)
			goal = home + Vector2(rng.randf_range(-roam, roam), rng.randf_range(-roam, roam))
	if not anim.is_playing():
		anim.play()
	global_position.y = w.ground(global_position.x, global_position.z)
