extends Node3D
# A MONTANHA CORTADA DE VERDADE (abertura). A malha de longe é aberta por um plano: o que fica, o bico, e a face cortada dos dois.
# No golpe a linha corre SÓ na pedra. No clique o bico solta, escorrega pelo corte, ganha velocidade, passa da beira e tomba para o lado.
# O plano cai para a direita e um pouco para a câmera: por isso a face aparece quando o bico sai de cima dela.
const Luz := preload("res://scripts/luz_ki.gd")
const ALTO := 452.0          # altura do corte no meio da montanha
const RAIO := 1000.0
var w
var centro := Vector3.ZERO
var n := Vector3.UP
var d := Vector3.RIGHT       # para onde o bico cai
var desce := Vector3.RIGHT   # o mesmo, deitado no plano
var toco: ArrayMesh          # a malha de longe sem o bico
var inteira: Mesh
var bico := Node3D.new()
var linha: MeshInstance3D
var faces: Array = []
var po: MultiMeshInstance3D
var largo := 500.0
var gira_em := Vector3.ZERO


func _tri(st: Array, a: Array) -> void:
	for v in a:
		st[0].append(v[0])
		st[1].append(v[1])
		st[2].append(v[2])
		st[3].append(v[3])


static func _meio(a: Array, b: Array, k: float) -> Array:
	return [a[0].lerp(b[0], k), (a[1] as Vector3).lerp(b[1], k).normalized(), (a[2] as Color).lerp(b[2], k), (a[3] as Vector2).lerp(b[3], k)]


static func _malha(st: Array) -> ArrayMesh:
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = st[0]
	r[Mesh.ARRAY_NORMAL] = st[1]
	r[Mesh.ARRAY_COLOR] = st[2]
	r[Mesh.ARRAY_TEX_UV] = st[3]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
	return m


# `longe` é a malha do anel de longe e `onde` a posição dela; `o` é para onde a câmera olha e `lado` a direita da tela
func monta(world, longe: ArrayMesh, onde: Vector3, o: Vector3, lado: Vector3) -> void:
	w = world
	inteira = longe
	d = lado
	centro = Vector3(w.fuji0.x - w.ox, 0, w.fuji0.y - w.oz)
	n = (Vector3.UP - o * 0.25 + d * 0.19).normalized()
	desce = (d - n * d.dot(n)).normalized()
	var p0 := centro + Vector3(0, ALTO, 0) - onde
	var a: Array = longe.surface_get_arrays(0)
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var C: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var U: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var S := PackedFloat32Array()
	S.resize(V.size())
	for i in V.size():
		var v := V[i] - p0
		S[i] = v.dot(n) if Vector2(v.x, v.z).length() < RAIO else -1.0
	var fica := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var sai := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	var beira: Array = []
	for i in range(0, I.size(), 3):
		var q := [I[i], I[i + 1], I[i + 2]]
		var cima := int(S[q[0]] > 0.0) + int(S[q[1]] > 0.0) + int(S[q[2]] > 0.0)
		var t := []
		for j in 3:
			t.append([V[q[j]], N[q[j]], C[q[j]], U[q[j]]])
		if cima == 0:
			_tri(fica, t)
		elif cima == 3:
			_tri(sai, t)
		else:
			# o vértice sozinho de um lado vem para a frente
			var so := 0
			for j in 3:
				if (S[q[j]] > 0.0) == (cima == 1):
					so = j
			var A: Array = t[so]
			var B: Array = t[(so + 1) % 3]
			var D: Array = t[(so + 2) % 3]
			var sa := S[q[so]]
			var ab := _meio(A, B, sa / (sa - S[q[(so + 1) % 3]]))
			var ad := _meio(A, D, sa / (sa - S[q[(so + 2) % 3]]))
			_tri(sai if cima == 1 else fica, [A, ab, ad])
			_tri(fica if cima == 1 else sai, [ab, B, D])
			_tri(fica if cima == 1 else sai, [ab, D, ad])
			beira.append([ab[0], ad[0]])
	toco = _malha(fica)
	# tudo daqui em diante é medido a partir do meio do corte
	add_child(bico)
	global_position = centro + Vector3(0, ALTO, 0)
	var dif := onde - global_position
	bico.position = Vector3.ZERO
	var mb := MeshInstance3D.new()
	for i in sai[0].size():
		sai[0][i] += dif
	mb.mesh = _malha(sai)
	mb.material_override = w.far_mat
	mb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bico.add_child(mb)
	largo = 0.0
	for s in beira:
		for j in 2:
			s[j] += dif
			largo = maxf(largo, (s[j] as Vector3).dot(d))
	for k in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in beira:
			for v in [[Vector3.ZERO, 0.0], [s[0], 1.0], [s[1], 1.0]]:
				st.set_color(Color(v[1], 0, 0))
				st.set_normal(n)
				st.set_uv(Vector2((v[0] as Vector3).dot(desce), (v[0] as Vector3).dot(n.cross(desce))) * 0.01)
				st.add_vertex(v[0])
		var f := MeshInstance3D.new()
		f.mesh = st.commit()
		f.material_override = Luz.tinta("face_corte", {"baixo": float(k)})
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(self if k == 0 else bico).add_child(f)
		faces.append(f)
	# a linha: uma fita em cima da beira, só na pedra
	var sl := SurfaceTool.new()
	sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in beira:
		for v in [[0, -1.0], [1, -1.0], [1, 1.0], [0, -1.0], [1, 1.0], [0, 1.0]]:
			var p: Vector3 = s[v[0]]
			sl.set_normal(n)
			sl.set_uv(Vector2(0.5 + 0.5 * p.dot(d) / largo, v[1]))
			sl.add_vertex(p - o * 28.0 + n * 3.0)
	linha = MeshInstance3D.new()
	linha.mesh = sl.commit()
	linha.material_override = Luz.tinta("linha_corte", {})
	linha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	linha.extra_cull_margin = 400.0
	add_child(linha)
	# o pó de pedra que o bico levanta ao escorregar e ao tombar
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Luz.quad()
	mm.instance_count = 64
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in 64:
		var e: Vector3 = beira[r.randi() % beira.size()][0]
		var nasce := r.randf_range(0.0, 0.8)
		if i >= 12:      # na beira por onde ele sai, e encosta abaixo
			nasce = r.randf_range(2.6, 6.5)
			e = desce * largo * r.randf_range(0.75, 1.35) - o * r.randf_range(0.0, 260.0) + Vector3(0, -largo * 0.25 * r.randf_range(0.2, 1.6), 0)
		elif e.dot(o) > 0.0:
			e -= o * 2.0 * e.dot(o)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, e - o * 30.0))
		mm.set_instance_custom_data(i, Color(nasce, r.randf(), r.randf_range(45.0, 90.0) if i < 12 else r.randf_range(90.0, 190.0), 0))
	po = MultiMeshInstance3D.new()
	po.multimesh = mm
	po.material_override = Luz.tinta("po_serra", {"quando": -1.0, "vai": desce})
	po.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	po.custom_aabb = AABB(Vector3(-1500, -900, -1500), Vector3(3000, 1800, 3000))
	add_child(po)
	visible = false


# troca a montanha inteira pela partida (e de volta)
func liga(sim: bool) -> void:
	visible = sim
	w.far_mesh.mesh = toco if sim else inteira
	w.bosque.visible = not sim      # senão as árvores de papel da encosta ficam de pé na face cortada


# golpe: segundos desde o corte. clique: segundos desde a bainha
func anda(golpe: float, clique: float) -> void:
	var t := maxf(clique, 0.0)
	# solta com um tranco, segura um instante, e o peso leva
	var s := 16.0 * (1.0 - exp(-7.0 * t)) + 34.0 * pow(maxf(t - 1.4, 0.0), 2.15)
	var passa := maxf(0.0, s - largo * 0.72)       # quanto já passou da beira
	var g := minf(passa * 0.0019, 1.05)
	var eixo := n.cross(desce).normalized()
	var b := Basis(eixo, g)
	bico.transform = Transform3D(b, desce * s - Vector3(0, 0.00075 * passa * passa, 0))
	linha.material_override.set_shader_parameter("golpe", golpe)
	linha.material_override.set_shader_parameter("clique", clique)
	for f in faces:
		f.material_override.set_shader_parameter("quente", exp(-t * 0.55) if clique > 0.0 else 0.0)
		f.visible = clique > 0.0
	po.visible = clique > 0.0
	po.material_override.set_shader_parameter("quando", clique)
