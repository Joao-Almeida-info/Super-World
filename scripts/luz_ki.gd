extends RefCounted
# PEÇAS DE LUZ que o soco, a rajada, a onda e a aura dividem.
static var folha: ArrayMesh      # quadrado de -1 a 1
static var risca: ArrayMesh      # tira para faísca e risco: x de -1 a 1, y de 0 a 1
static var aro: ArrayMesh        # anel aberto em cone raso: uv.y 0 na frente
static var tintas := {}


static func quad() -> ArrayMesh:
	if folha == null:
		folha = _tira([Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)], [Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 0)])
	return folha


static func fio() -> ArrayMesh:
	if risca == null:
		var v := []
		var u := []
		for i in 7:
			for x in 2:
				v.append(Vector2(x * 2.0 - 1.0, i / 6.0))
				u.append(Vector2(x, i / 6.0))
		risca = _tira(v, u)
	return risca


static func _tira(v: Array, u: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, v.size() - 2, 2):
		for k in [i, i + 1, i + 3, i, i + 3, i + 2]:
			st.set_uv(u[k])
			st.add_vertex(Vector3(v[k].x, v[k].y, 0))
	return st.commit()


static func anel() -> ArrayMesh:
	if aro == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 48:
			for j in 3:
				for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					var a: float = TAU * q[0] / 48.0
					var y: float = q[1] / 3.0
					st.set_uv(Vector2(q[0] / 48.0, y))
					st.add_vertex(Vector3(cos(a) * (1.0 - 0.34 * y), 0.16 * sin(y * PI) , sin(a) * (1.0 - 0.34 * y)))
		aro = st.commit()
	return aro


static func tinta(nome: String, par: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nome)
	for k in par:
		m.set_shader_parameter(k, par[k])
	return m


# a mesma tinta para todos que pedirem igual: rajada nasce doze vezes por segundo
static func dividida(nome: String, par: Dictionary) -> ShaderMaterial:
	var ch := nome + str(par)
	if not tintas.has(ch):
		tintas[ch] = tinta(nome, par)
	return tintas[ch]


static func no(malha: Mesh, m: Material, folga := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = folga
	return mi


static func clarao(c: Color, tam: float, forca := 1.0, riscos := 0.0, junto := true) -> MeshInstance3D:
	var p := {"cor": c, "forca": forca, "riscos": riscos}
	var mi := no(quad(), dividida("brilho", p) if junto else tinta("brilho", p), tam)
	mi.scale = Vector3.ONE * tam
	return mi


# lista: [direção com força (Vector3), grossura]
static func faiscas(lista: Array, c: Color, vida: float, dentro := false, peso := 5.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = fio()
	mm.instance_count = lista.size()
	for i in lista.size():
		var v: Vector3 = lista[i][0]
		var x := v.cross(Vector3(0.31, 0.87, 0.38)).normalized() * float(lista[i][1])
		mm.set_instance_transform(i, Transform3D(Basis(x, v, x.cross(v).normalized()), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(0, randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = tinta("faisca", {"cor": c, "vida": vida, "dentro": 1.0 if dentro else 0.0, "peso": peso})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)
	return mi


# um clarão que acende e some sozinho: bater, nascer, recolher
static func pisca(onde: Node, at: Vector3, c: Color, tam: float, tempo := 0.25) -> void:
	var b := clarao(c, tam, 1.0, 0.7, false)
	onde.add_child(b)
	b.global_position = at
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * tam * 0.05, tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(b.queue_free)
