extends "res://scripts/fighter.gd"
# Lutador de passagem: gente do planeta que também voa. Corpo inclinado na curva, rastro de luz atrás.
var main
var who := ""
var trail: MeshInstance3D
var tail: Array = []
var im := ImmediateMesh.new()
var hue := Color(0.6, 0.9, 1.0)
var roll := 0.0
var yaw := 0.0


func setup(m, n: String) -> void:
	monta(m)
	veste(n)


func monta(m) -> void:
	main = m
	build_body()


func veste(n: String) -> void:
	who = n
	var r := RandomNumberGenerator.new()
	r.randomize()
	var d: Dictionary = load("res://scripts/npc.gd").face_of(r, who)
	d["corpo"] = [0, 1, 1, 2][r.randi() % 4]
	apply_look(d)
	hue = Color.from_hsv(r.randf(), 0.45, 1.0)
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true
	collision_layer = 0
	collision_mask = 0
	play("p/fly_fast", 1.0, true, 0.0)
	trail = MeshInstance3D.new()
	trail.mesh = im
	var t := ShaderMaterial.new()
	t.shader = load("res://shaders/vapor.gdshader")
	t.set_shader_parameter("grain", main.world.ground_mat.get_shader_parameter("grain"))
	t.set_shader_parameter("tint", hue.lerp(Color.WHITE, 0.6))
	trail.material_override = t
	trail.top_level = true
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.extra_cull_margin = 500.0
	add_child(trail)


func in_air() -> bool:
	return true


func anim_set() -> Array:
	return ["fly", "fly_fast", "hover", "Idle_Loop"]


func fly(want: Vector3, delta: float, p, spin_now: bool) -> void:
	var old := velocity
	velocity = velocity.lerp(want, 1.0 - exp(-2.6 * delta))
	global_position += velocity * delta
	var g: float = main.world.ground(global_position.x, global_position.z) + 4.0
	global_position.y = maxf(global_position.y, g)
	var f := velocity.normalized() if velocity.length() > 1.0 else -global_transform.basis.z
	# inclina na curva como quem empurra o vento
	var side := f.cross(Vector3.UP).normalized()
	var acc := (velocity - old).dot(side) / maxf(delta, 0.001)
	bank = lerpf(bank, clampf(acc * 0.022, -0.95, 0.95), 1.0 - exp(-3.5 * delta))
	roll = roll + delta * 7.6 if spin_now else lerpf(fposmod(roll + PI, TAU) - PI, 0.0, 1.0 - exp(-4.0 * delta))
	var yw := atan2(-f.x, -f.z)
	rotation = Vector3(0, lerp_angle(rotation.y, yw, 1.0 - exp(-6.0 * delta)), 0)
	pitch_extra = lerpf(pitch_extra, -asin(clampf(f.y, -0.9, 0.9)) * 0.9, 1.0 - exp(-5.0 * delta))
	spin = roll
	apply_lean(delta, 0.4)
	play("p/fly_fast" if velocity.length() > 26.0 else "p/fly", 1.0, false, 0.5)
	gaze = p.global_position + Vector3(0, 1.2, 0) if global_position.distance_to(p.global_position) < 12.0 and not spin_now else Vector3.INF
	feel = "happy"
	_streamer()


func _streamer() -> void:
	var a := global_position + Vector3(0, 0.95, 0) - velocity.normalized() * 0.8
	var off := Vector3(main.world.ox, 0, main.world.oz)
	tail.push_front(a + off)
	if tail.size() > 44:
		tail.pop_back()
	im.clear_surfaces()
	trail.global_transform = Transform3D.IDENTITY
	if tail.size() < 3:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var cam: Vector3 = main.camera.global_position
	var run := 0.0
	for i in tail.size():
		var k := float(i) / (tail.size() - 1)
		var p: Vector3 = tail[i] - off
		var d: Vector3 = tail[maxi(i - 1, 0)] - tail[mini(i + 1, tail.size() - 1)]
		var side := d.cross(p - cam).normalized()
		run += d.length() * 0.5
		var w := 0.05 + 0.42 * sqrt(k)
		for s in [-1.0, 1.0]:
			im.surface_set_color(Color(1, k, 0, 0.55 * (1.0 - k) * smoothstep(0.0, 0.08, k)))
			im.surface_set_uv(Vector2(0.5 + 0.5 * s, run))
			im.surface_add_vertex(p + side * w * s)
	im.surface_end()
