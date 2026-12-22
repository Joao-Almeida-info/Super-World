extends CharacterBody3D
# Base comum: boneco com esqueleto, animações, aura e brilho de aviso.

const BODY = preload("res://models/body.scn")
const ANIMS = preload("res://models/anims.res")

var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var body_mesh: MeshInstance3D
var aura: MeshInstance3D
var glow := StandardMaterial3D.new()


func build_body() -> void:
	model = BODY.instantiate()
	model.rotation.y = PI  # o modelo olha para +Z; o jogo usa -Z
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	body_mesh = model.find_child("SuperHero_Male", true, false)
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.add_animation_library("", ANIMS)
	anim.play("Idle_Loop")

	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)

	aura = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 0.8
	cone.height = 2.8
	cone.cap_top = false
	cone.cap_bottom = false
	aura.mesh = cone
	aura.position.y = 1.3
	var am := StandardMaterial3D.new()
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	am.albedo_color = Color(1.0, 0.85, 0.3, 0.3)
	aura.material_override = am
	aura.visible = false
	add_child(aura)

	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


# duration > 0 ajusta a velocidade para a animação durar exatamente esse tempo
func play(n: String, duration := 0.0, restart := false) -> void:
	var speed := 1.0
	if duration > 0.0:
		speed = anim.get_animation(n).length / duration
	if restart:
		anim.stop()
	if restart or anim.assigned_animation != n or not anim.is_playing():
		anim.play(n, 0.12, speed)


func flash(color: Color) -> void:
	if color.a <= 0.0:
		body_mesh.material_overlay = null
	else:
		glow.albedo_color = color
		body_mesh.material_overlay = glow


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


# Cabelo preso ao osso da cabeça (posições em coordenadas do modelo)
func add_hair(spikes: Array, color: Color) -> void:
	var head := skeleton.find_bone("Head")
	var att := BoneAttachment3D.new()
	att.bone_name = "Head"
	skeleton.add_child(att)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(head).affine_inverse()
	att.add_child(holder)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	for s in spikes:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = s[2]
		c.height = s[3]
		c.radial_segments = 8
		c.rings = 0
		mi.mesh = c
		mi.material_override = mat
		var dir: Vector3 = s[1].normalized()
		mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), s[0] + dir * s[3] * 0.4)
		holder.add_child(mi)


func face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.05:
		look_at(global_position + dir, Vector3.UP)
