extends RefCounted
# A sombra é a silhueta: não precisa do contorno (que era desenhado de novo na sombra) nem da pintura.
# Cada peça ganha um molde invisível que só faz sombra, e o contorno para de pesar duas vezes.
static var tinta: StandardMaterial3D


static func poe(raiz: Node) -> void:
	if tinta == null:
		tinta = StandardMaterial3D.new()
		tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for m in raiz.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("sombra"):
			var q: MeshInstance3D = m.get_meta("sombra")
			q.mesh = _uma(m.mesh)
			q.skin = m.skin
			continue
		if m.has_meta("molde") or m.get_script() != null or m.mesh == null or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			continue
		var tem: bool = m.material_override != null and m.material_override.next_pass != null
		for i in m.mesh.get_surface_count():
			var x: Material = m.get_surface_override_material(i)
			tem = tem or x != null and x.next_pass != null
		if not tem:
			continue
		var c := MeshInstance3D.new()
		c.set_meta("molde", true)
		c.mesh = _uma(m.mesh)
		c.material_override = tinta
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		c.custom_aabb = m.custom_aabb
		m.add_child(c)
		var sk: Node = m.get_node_or_null(m.skeleton) if m.skin != null else null
		if sk is Skeleton3D:
			c.skin = m.skin
			c.skeleton = c.get_path_to(sk)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.set_meta("sombra", c)


# peça de várias tintas (o rosto tem 8) eram vários desenhos para a mesma sombra: aqui vira uma só, sem expressão
static var juntas := {}
static func _uma(m: Mesh) -> Mesh:
	if not (m is ArrayMesh) or m.get_surface_count() < 2 and m.get_blend_shape_count() == 0:
		return m
	if juntas.has(m):
		return juntas[m]
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var bo := PackedInt32Array()
	var we := PackedFloat32Array()
	var osso: bool = (m.surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES) != 0
	for i in m.get_surface_count():
		if m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES or ((m.surface_get_format(i) & Mesh.ARRAY_FORMAT_BONES) != 0) != osso or (m.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS) != 0:
			return m
		var a := m.surface_get_arrays(i)
		var base := v.size()
		v.append_array(a[Mesh.ARRAY_VERTEX])
		if a[Mesh.ARRAY_INDEX] == null or a[Mesh.ARRAY_INDEX].is_empty():
			return m
		for k in a[Mesh.ARRAY_INDEX]:
			ix.append(k + base)
		if osso:
			bo.append_array(a[Mesh.ARRAY_BONES])
			we.append_array(PackedFloat32Array(a[Mesh.ARRAY_WEIGHTS]))
	var r: Array = []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = v
	r[Mesh.ARRAY_INDEX] = ix
	if osso:
		r[Mesh.ARRAY_BONES] = bo
		r[Mesh.ARRAY_WEIGHTS] = we
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
	if juntas.size() > 60:
		juntas.clear()
	juntas[m] = o
	return o


static func liga(m: GeometryInstance3D, on: bool) -> void:
	if m.has_meta("sombra"):
		m.get_meta("sombra").visible = on
	else:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
