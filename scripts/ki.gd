extends Node3D
# Aura de ki em 3D: bolha com pontas na borda, em volta do corpo; de pé quando parado, deitada no voo.
const BONES := ["Head", "spine_03", "spine_01", "pelvis", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "calf_l", "calf_r", "foot_l", "foot_r"]
static var quad: ArrayMesh
var f
var ids: Array = []
var shells: Array = []
var flames := MultiMeshInstance3D.new()
var pool := MeshInstance3D.new()
var lamp := OmniLight3D.new()
var mats: Array = []
var dir := Vector3.UP
var size := 0.0


static var egg: ArrayMesh


# malha da bolha: 96 lados por 60 alturas; o formato vem do shader
static func _egg() -> ArrayMesh:
	if egg:
		return egg
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in 61:
		for i in 97:
			var a := TAU * i / 96.0
			v.append(Vector3(sin(a), j * 0.045, cos(a)))
			u.append(Vector2(i / 96.0, j / 60.0))
			if i < 96 and j < 60:
				var k := j * 97 + i
				idx.append_array([k, k + 97, k + 1, k + 1, k + 97, k + 98])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = v
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_INDEX] = idx
	egg = ArrayMesh.new()
	egg.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return egg


func setup(fighter) -> void:
	f = fighter
	for b in BONES:
		ids.append(f.skeleton.find_bone(b))
	for layer in 2:
		var m := MeshInstance3D.new()
		m.mesh = _egg()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mt := _mat("res://shaders/ki_bolha.gdshader")
		mt.set_shader_parameter("layer", float(layer))
		mt.render_priority = -1 - layer
		m.material_override = mt
		m.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
		add_child(m)
		shells.append(m)
	if quad == null:
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(-1, 1, 0)])
		A[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		A[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		quad = ArrayMesh.new()
		quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = 22
	for i in 22:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	flames.multimesh = mm
	flames.material_override = _mat("res://shaders/ki_chama.gdshader")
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
	if f.aura_b.a > 0.0:
		mats[1].set_shader_parameter("color", f.aura_b)
		mats[2].set_shader_parameter("color", f.aura_b)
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
	for s in shells:
		s.visible = on
	if sparks:
		sparks.emitting = on


func update(delta: float, s: float, grounded: bool, slope: Vector3) -> void:
	size = s
	if s < 0.04:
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
	# vista por trás ou de frente a bolha vira um anel em cima do herói: some quase toda
	var cam := get_viewport().get_camera_3d()
	if cam and sp > 4.0:
		var al := absf(dir.dot((cam.global_position - f.global_position).normalized()))
		power *= lerpf(1.0, 0.05, smoothstep(0.50, 0.93, al))
	# a bolha se deita na direção do voo: cabeça redonda na frente, pontas para trás
	var y := local
	var x := (Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).cross(y).normalized()
	var hip: Vector3 = f.model.transform * f.skeleton.transform * f.skeleton.get_bone_global_pose(ids[3]).origin
	var k := (0.62 + 0.4 * s) * float(f.model.scale.x)
	for sh in shells:
		sh.transform = Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * k), hip - y * 1.0 * k)
	for m in mats:
		m.set_shader_parameter("power", power)
		m.set_shader_parameter("reach", reach)
	var pts := PackedVector3Array()
	var xf: Transform3D = f.model.transform * f.skeleton.transform
	for i in ids:
		pts.append(xf * f.skeleton.get_bone_global_pose(i).origin)
	var fm: ShaderMaterial = flames.material_override
	fm.set_shader_parameter("body", pts)
	fm.set_shader_parameter("dir", local)
	flames.multimesh.visible_instance_count = int(clampf(8.0 + s * 12.0, 8.0, 22.0))
	pool.visible = grounded and sp < 9.0
	if pool.visible:
		pool.position = Vector3(0, 0.05, 0)
		pool.basis = inv * Basis(Quaternion(Vector3.UP, slope))
		pool.scale = Vector3.ONE * (0.6 + 0.5 * s)
	lamp.light_energy = power * 0.4 * (0.9 + 0.25 * sin(Time.get_ticks_msec() * 0.031) + 0.15 * sin(Time.get_ticks_msec() * 0.053))
