extends CharacterBody3D
# Base comum: boneco, animações, cabelo, aura e brilho de aviso.

const BODY = preload("res://models/body.scn")
const ANIMS = preload("res://models/anims.res")
const Poses = preload("res://scripts/poses.gd")
const AURA = preload("res://scripts/aura.gdshader")

var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var body_mesh: MeshInstance3D
var aura: MeshInstance3D
var aura_mat: ShaderMaterial
var aura_in: MeshInstance3D
var aura_in_mat: ShaderMaterial
var glow := StandardMaterial3D.new()
var lean := Vector2.ZERO
var pitch_extra := 0.0


func build_body() -> void:
	model = BODY.instantiate()
	model.rotation.y = PI  # o modelo olha para +Z; o jogo usa -Z
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	body_mesh = model.find_child("SuperHero_Male", true, false)
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.add_animation_library("", ANIMS)
	anim.add_animation_library("p", Poses.library(skeleton))
	anim.play("p/idle")

	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)

	aura = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.0
	c.bottom_radius = 1.0
	c.height = 3.0
	c.radial_segments = 48
	c.rings = 24
	c.cap_top = false
	c.cap_bottom = false
	aura.mesh = c
	aura.position.y = 1.25
	aura_mat = ShaderMaterial.new()
	aura_mat.shader = AURA
	aura.material_override = aura_mat
	aura.visible = false
	add_child(aura)
	# segunda camada, mais fina e clara
	aura_in = MeshInstance3D.new()
	aura_in.mesh = c
	aura_in.scale = Vector3(0.72, 0.8, 0.72)
	aura_in.position.y = -0.25
	aura_in_mat = ShaderMaterial.new()
	aura_in_mat.shader = AURA
	aura_in_mat.set_shader_parameter("phase", 3.7)
	aura_in.material_override = aura_in_mat
	aura.add_child(aura_in)

	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func set_aura(on: bool, color := Color(1.0, 0.82, 0.15), size := 1.0) -> void:
	aura.visible = on
	if on:
		aura_mat.set_shader_parameter("color", color)
		aura_in_mat.set_shader_parameter("color", color.lightened(0.45))
		aura.scale = Vector3.ONE * size
		# no voo a chama deita e fica para trás, como um cometa
		var lying := anim.assigned_animation == "p/fly"
		aura.rotation.x = lerp_angle(aura.rotation.x, PI * 0.5 if lying else 0.0, 0.25)
		aura.position = aura.position.lerp(Vector3(0, 0.95, 0.35) if lying else Vector3(0, 1.4 * size, 0), 0.25)


func play(n: String, speed := 1.0, restart := false, blend := 0.16) -> void:
	if restart:
		anim.stop(true)
	if restart or anim.assigned_animation != n or not anim.is_playing():
		# animação sem repetição que já terminou fica parada na última pose
		if not restart and anim.assigned_animation == n and anim.get_animation(n).loop_mode == Animation.LOOP_NONE:
			return
		anim.play(n, blend, speed)


func flash(color: Color) -> void:
	if color.a <= 0.0:
		body_mesh.material_overlay = null
	else:
		glow.albedo_color = color
		body_mesh.material_overlay = glow


# inclina o corpo conforme a velocidade: sem isso parece um boneco deslizando
func apply_lean(delta: float, strength := 1.0) -> void:
	var lv := global_transform.basis.inverse() * velocity
	var want := Vector2(clampf(-lv.z * 0.018, -0.25, 0.25), clampf(lv.x * 0.022, -0.3, 0.3)) * strength
	lean = lean.lerp(want, 1.0 - exp(-10.0 * delta))
	model.rotation = Vector3(lean.x + pitch_extra, PI, lean.y)


func face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.05:
		rotation.y = atan2(-dir.x, -dir.z)


# gira suavemente em vez de virar de uma vez
func turn(dir: Vector3, delta: float, rate := 14.0) -> void:
	dir.y = 0.0
	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


# Troca as cores pintadas no boneco: pele, uniforme e detalhes
func recolor(skin: Color, gi: Color, detail: Color) -> void:
	var src: ArrayMesh = body_mesh.mesh
	var arrays := src.surface_get_arrays(0)
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in cols.size():
		var c := cols[i]
		if c.b > c.r:
			cols[i] = detail
		elif c.g < 0.6:
			cols[i] = gi
		else:
			cols[i] = skin
	arrays[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, src.surface_get_material(0))
	body_mesh.mesh = out


# Mechas curvas e afinadas: [raiz, direção, curvatura, largura, comprimento]
func add_hair(locks: Array, color: Color) -> void:
	var head := skeleton.find_bone("Head")
	var att := BoneAttachment3D.new()
	att.bone_name = "Head"
	skeleton.add_child(att)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(head).affine_inverse()
	att.add_child(holder)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for l in locks:
		_lock(st, l[0], l[1].normalized(), l[2], l[3], l[4])
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55
	mat.rim_enabled = true
	mat.rim = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	holder.add_child(mi)

	# couro cabeludo
	var cap := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.102
	s.height = 0.175
	cap.mesh = s
	cap.material_override = mat
	cap.position = Vector3(0, 1.755, -0.028)
	holder.add_child(cap)


func _lock(st: SurfaceTool, root: Vector3, dir: Vector3, bend: Vector3, width: float, length: float) -> void:
	var rings := 7
	var sides := 7
	var prev: Array = []
	for r in rings + 1:
		var t := float(r) / rings
		var center := root + dir * length * t + bend * length * t * t
		var tangent := (dir + bend * 2.0 * t).normalized()
		var ref := Vector3.UP if absf(tangent.y) < 0.9 else Vector3.BACK
		var x := tangent.cross(ref).normalized()
		var y := x.cross(tangent).normalized()
		var rad := width * (1.0 - pow(t, 1.7)) * (0.85 + 0.35 * sin(t * PI))
		var cur: Array = []
		for k in sides:
			var a := TAU * k / sides
			cur.append(center + x * cos(a) * rad + y * sin(a) * rad * 0.65)
		if r > 0:
			for k in sides:
				var n := (k + 1) % sides
				for v in [prev[k], cur[k], cur[n], prev[k], cur[n], prev[n]]:
					st.add_vertex(v)
		prev = cur


# Cachecol com duas pontas nas costas: marca visual dos lutadores do Super World
func add_scarf(color: Color) -> void:
	var bone := skeleton.find_bone("spine_03")
	var att := BoneAttachment3D.new()
	att.bone_name = "spine_03"
	skeleton.add_child(att)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(bone).affine_inverse()
	att.add_child(holder)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wrap := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.065
	t.outer_radius = 0.135
	t.rings = 18
	t.ring_segments = 8
	wrap.mesh = t
	wrap.material_override = mat
	wrap.position = Vector3(0, 1.53, -0.03)
	wrap.rotation.x = 0.25
	holder.add_child(wrap)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lock(st, Vector3(0.05, 1.52, -0.13), Vector3(0.1, -0.7, -0.6).normalized(), Vector3(0.1, -0.4, 0.1), 0.07, 0.6)
	_lock(st, Vector3(-0.05, 1.52, -0.13), Vector3(-0.15, -0.6, -0.7).normalized(), Vector3(-0.1, -0.4, 0.1), 0.06, 0.48)
	st.generate_normals()
	var tails := MeshInstance3D.new()
	tails.mesh = st.commit()
	tails.material_override = mat
	holder.add_child(tails)
