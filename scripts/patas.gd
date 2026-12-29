extends Node3D
# PATA NO AR: o Ferino não flutua, ele corre. Cada patada amassa o ar, deixa a marca e empurra o corpo.
const N := 14
const GALOPE := [[0.19, "foot_l"], [0.24, "foot_r"], [0.63, "hand_l"], [0.68, "hand_r"]]
const PISOTEIO := [[0.02, "hand_l"], [0.25, "foot_l"], [0.50, "hand_r"], [0.75, "foot_r"]]
static var malha: ArrayMesh
var f
var marcas := []      # [nó, material, vida]
var prox := 0
var antes := 0.0
var qual := ""


func monta(dono) -> void:
	f = dono
	top_level = true
	if malha == null:
		malha = _pata()
	for i in N:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.mesh = malha
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		marcas.append([mi, m, 0.0])


# almofada e quatro dedos, com a pontinha da garra
static func _pata() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var partes := [[Vector2(0, -0.05), Vector2(0.105, 0.080), 0.0]]
	for d in [[-0.115, 0.055, 0.35], [-0.042, 0.115, 0.10], [0.042, 0.115, -0.10], [0.115, 0.055, -0.35]]:
		partes.append([Vector2(d[0], d[1]), Vector2(0.030, 0.046), d[2]])
	for q in partes:
		var c: Vector2 = q[0]
		for i in 12:
			var tri := [c]
			for j in [i, i + 1]:
				var a: float = TAU * j / 12.0
				var r: Vector2 = q[1] * Vector2(cos(a), sin(a) * (1.0 if sin(a) > 0.0 or q[2] != 0.0 else 0.72))
				tri.append(c + r.rotated(float(q[2])))
			for v in tri:
				st.add_vertex(Vector3(v.x, 0, v.y))
	return st.commit()


func _process(delta: float) -> void:
	if f == null or not is_instance_valid(f):
		return
	for q in marcas:
		if q[2] > 0.0:
			q[2] -= delta * 1.7
			var v: float = maxf(q[2], 0.0)
			q[0].visible = v > 0.0
			q[1].albedo_color.a = v * v * 0.9
			q[0].scale = Vector3.ONE * (1.0 + (1.0 - v) * 0.9) * 1.5
	var n: String = f.anim.current_animation
	if not n.begins_with("p/fer_") or not f.is_visible_in_tree():
		antes = 0.0
		return
	var lista: Array = GALOPE if n in ["p/fer_voa", "p/fer_vel"] else PISOTEIO if n == "p/fer_par" else []
	var u: float = f.anim.current_animation_position / maxf(f.anim.current_animation_length, 0.01)
	if n != qual:
		qual = n
		antes = u
	for e in lista:
		if antes < e[0] and u >= e[0] or u < antes and (e[0] > antes or e[0] <= u):
			_bate(e[1], n)
	antes = u


func _bate(osso: String, n: String) -> void:
	var g: Transform3D = f.skeleton.global_transform
	var p: Vector3 = g * f.skeleton.get_bone_global_pose(f.skeleton.find_bone(osso)).origin
	var b := g.basis.orthonormalized()
	p += -b.y * 0.09 + b.z * (0.10 if osso.begins_with("foot") else 0.05)
	var q: Array = marcas[prox]
	prox = (prox + 1) % N
	q[0].global_transform = Transform3D(b, p)
	var au = f.get("aura_color")
	var cor: Color = (au if au is Color else Color(0.8, 0.9, 1.0)).lerp(Color.WHITE, 0.35)
	q[1].albedo_color = Color(cor.r, cor.g, cor.b, 0.9)
	q[2] = 1.0
	q[0].visible = true
	var m = f.get_parent()
	if m and m.get("fx") and osso in ["foot_l", "hand_l"]:
		var perto: bool = m.get("player") == f
		if n != "p/fer_par":
			m.fx.ring_facing(p, b.y, Color(1, 1, 1, 0.30), 0.9)
		if perto:
			m.fx.sound("dodge", 0.62 if osso == "foot_l" else 0.78, -13.0 if n != "p/fer_par" else -19.0)
