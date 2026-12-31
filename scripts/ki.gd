extends Node3D
# A AURA. Luz, não tinta: a chama nasce colada na silhueta (`ki_chama.gdshader` conhece os ossos), riscos sobem em volta em 3D, o chão acende
# em ondas, e ao ligar ela estoura antes de assentar. De pé quando parado; no voo a chama fica para trás.
const BONES := ["Head", "spine_03", "spine_01", "pelvis", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "calf_l", "calf_r", "foot_l", "foot_r"]
const L = preload("res://scripts/luz_ki.gd")
var f
var ids: Array = []
var folhas: Array = []
var corre := 0.0
var era := 0.0
var flames := MultiMeshInstance3D.new()
var pool := MeshInstance3D.new()
var lamp := OmniLight3D.new()
var mats: Array = []
var dir := Vector3.UP
var size := 0.0


func setup(fighter) -> void:
	f = fighter
	for b in BONES:
		ids.append(f.skeleton.find_bone(b))
	# a chama colada no corpo: uma folha atrás e outra, quase vazia, na frente
	for vez in 2:
		var m := _mat("res://shaders/ki_chama.gdshader")
		m.set_shader_parameter("frente", float(vez))
		m.render_priority = -1 if vez == 0 else 2
		var mi := L.no(L.quad(), m, 4.0)
		mi.top_level = true
		add_child(mi)
		folhas.append(mi)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = L.fio()
	mm.instance_count = 26
	for i in 26:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	flames.multimesh = mm
	flames.material_override = _mat("res://shaders/ki_risco.gdshader")
	flames.custom_aabb = AABB(Vector3(-4, -3, -4), Vector3(8, 8, 8))
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	var pl := PlaneMesh.new()
	pl.size = Vector2(5.4, 5.4)
	pool.mesh = pl
	pool.material_override = _mat("res://shaders/ki_chao.gdshader")
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pool)
	lamp.omni_range = 5.0
	lamp.add_to_group("lampada")
	lamp.omni_attenuation = 1.4
	lamp.position = Vector3(0, 1.1, 0)
	add_child(lamp)
	show_all(false)


func _mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	mats.append(m)
	return m


func color(c: Color) -> void:
	for m in mats:
		m.set_shader_parameter("color", c)
	var c2: Color = f.aura_b if f.aura_b.a > 0.0 else c
	for k in 2:
		mats[k].set_shader_parameter("color2", c2)
	mats[2].set_shader_parameter("color", c2)
	if f.embers and sparks == null:
		_embers()
	if sparks:
		sparks.visible = f.embers
		(sparks.mesh.material as StandardMaterial3D).albedo_color = (f.aura_b if f.aura_b.a > 0.0 else c).lightened(0.35)
	lamp.light_color = c.lerp(Color.WHITE, 0.25)


var sparks: CPUParticles3D

# brasas que sobem em volta do corpo
func _embers() -> void:
	sparks = CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.022, 0.022, 0.022)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material = m
	sparks.mesh = b
	sparks.amount = 22
	sparks.lifetime = 1.1
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = 0.6
	sparks.emission_ring_inner_radius = 0.25
	sparks.emission_ring_height = 0.6
	sparks.direction = Vector3.UP
	sparks.spread = 14.0
	sparks.gravity = Vector3(0, 1.5, 0)
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 2.2
	sparks.angular_velocity_min = -200.0
	sparks.angular_velocity_max = 200.0
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 1.3
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(1, 0))
	sparks.scale_amount_curve = cv
	sparks.position.y = 0.5
	sparks.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	add_child(sparks)


func show_all(on: bool) -> void:
	visible = on
	if sparks:
		sparks.emitting = on


func update(delta: float, s: float, grounded: bool, slope: Vector3) -> void:
	size = s
	if s < 0.04:
		era = 0.0
		if visible:
			show_all(false)
		return
	if not visible:
		show_all(true)
	var sp: float = f.velocity.length()
	# parado sobe; em movimento o fluxo fica para trás, com atraso nas curvas
	var want: Vector3 = (Vector3.UP * maxf(0.12, 1.0 - sp / 9.0) - f.velocity / maxf(sp, 0.01) * minf(sp / 7.0, 1.6)).normalized()
	var on_foot: bool = grounded or (f.get("flying") != null and not f.flying and sp < 14.0)
	if on_foot:
		# no chão a chama sobe; correndo, só se inclina um pouco para trás
		var flat := Vector3(f.velocity.x, 0, f.velocity.z)
		want = (Vector3.UP - flat.limit_length(12.0) * 0.032).normalized()
		sp = minf(sp, 3.5)
	dir = dir.lerp(want, 1.0 - exp(-11.0 * delta))
	if dir.length() < 0.1:
		dir = want
	dir = dir.normalized()
	var inv: Basis = f.global_transform.basis.inverse()
	var local := (inv * dir).normalized()
	var reach := clampf(0.55 + s * 0.65 + sp / 26.0, 0.6, 2.4)
	var power := clampf(s * 1.25, 0.0, 1.0)
	for m in mats:
		m.set_shader_parameter("power", power)
		m.set_shader_parameter("reach", reach)
	var pts := PackedVector3Array()
	var xf: Transform3D = f.model.transform * f.skeleton.transform
	for i in ids:
		pts.append(xf * f.skeleton.get_bone_global_pose(i).origin)
	flames.material_override.set_shader_parameter("body", pts)
	flames.material_override.set_shader_parameter("dir", local)
	flames.multimesh.visible_instance_count = int(clampf(6.0 + s * 16.0, 6.0, 26.0))
	_chama(delta, pts, cam_de())
	if era < 0.05 and s >= 0.05:
		_acende()
	era = s
	pool.visible = grounded and sp < 9.0
	if pool.visible:
		pool.position = Vector3(0, 0.05, 0)
		pool.basis = inv * Basis(Quaternion(Vector3.UP, slope))
		pool.scale = Vector3.ONE * (0.6 + 0.5 * s)
	lamp.light_energy = power * 0.85 * (0.9 + 0.25 * sin(Time.get_ticks_msec() * 0.031) + 0.15 * sin(Time.get_ticks_msec() * 0.053))


func cam_de() -> Camera3D:
	return get_viewport().get_camera_3d()


# a folha fica de frente para a câmera e recebe os ossos já no plano dela
func _chama(delta: float, pts: PackedVector3Array, cam: Camera3D) -> void:
	if cam == null:
		return
	var esc: float = f.model.scale.y
	corre += delta * (1.0 + 0.35 * size)
	var g: Transform3D = f.global_transform
	var meio: Vector3 = g * pts[3]
	var z := (cam.global_position - meio).normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.05 else cam.global_transform.basis.x
	var y := z.cross(x)
	var j := PackedVector2Array()
	for p in pts:
		var d: Vector3 = (g * p - meio) / esc
		j.append(Vector2(d.dot(x), d.dot(y)))
	var fl := Vector2(dir.dot(x), dir.dot(y))
	var alt := 1.45 + 0.75 * size
	for k in 2:
		var m: ShaderMaterial = mats[k]
		m.set_shader_parameter("j", j)
		m.set_shader_parameter("flui", fl)
		m.set_shader_parameter("corre", corre)
		# o plano: atrás do corpo, ou um palmo na frente. A malha é esticada, então o shader recebe metros
		folhas[k].global_transform = Transform3D(Basis(x * esc, y * esc, z * esc), meio + z * (-0.42 if k == 0 else 0.55) * esc)
		m.set_shader_parameter("tam", Vector2(alt, alt * 1.18))
		m.set_shader_parameter("sobe_c", fl * 0.55)
	var mn = f.get_parent()
	folhas[1].visible = visible and size > 0.35 and (mn == null or mn.get("gfx") == null or mn.gfx >= 2)


# ligou: estoura primeiro, assenta depois
func _acende() -> void:
	var m = f.get_parent()
	if m == null or m.get("fx") == null or not is_inside_tree():
		return
	var c := Color(lamp.light_color)
	var o: Vector3 = f.global_position + Vector3(0, 1.0, 0) * f.model.scale.y
	var cl := L.clarao(c, 0.6, 1.0, 0.5, false)
	m.fx.add_child(cl)
	cl.global_position = o
	var tw := cl.create_tween()
	tw.tween_property(cl, "scale", Vector3.ONE * 3.4, 0.07)
	tw.tween_method(func(k: float): cl.material_override.set_shader_parameter("forca", k), 1.0, 0.0, 0.26)
	tw.tween_callback(cl.queue_free)
	for i in 2:
		m.fx.ring(f.global_position + Vector3(0, 0.12 + 0.75 * i, 0), c, 2.7 - 1.0 * i, 0.42 - 0.08 * i)
