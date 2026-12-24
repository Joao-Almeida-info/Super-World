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
			q.mesh = m.mesh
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
		c.mesh = m.mesh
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


static func liga(m: GeometryInstance3D, on: bool) -> void:
	if m.has_meta("sombra"):
		m.get_meta("sombra").visible = on
	else:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
