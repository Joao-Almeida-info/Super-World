extends SceneTree
# refina a malha dos dedos: havia triângulos compridos que iam da base à ponta pulando a junta do meio. Com o punho fechado
# eles atravessavam o dedo e o contorno preto vazava. Aqui a aresta longa ganha pontos no meio, cada um preso ao osso certo.
# Já foi rodado; rodar de novo não estraga (não há mais aresta longa).  godot --headless --path . -s tools/dedos.gd  (e --import)
const LONGA := 0.011
const MEIA := 0.0045
var f := 0
var main
var J := {}          # "ring_r" -> [j1, j2, j3, ponta]
var idx := {}        # osso -> índice na pele
var nome := {}
var np: int

func _process(_d):
	f += 1
	if f == 1:
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
		return false
	if f < 30:
		return false
	var sk: Skeleton3D = main.player.skeleton
	var pele: Skin
	for m in sk.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is ArrayMesh and m.skin and m.skin.get_bind_count() > 40 and pele == null and not m.get_active_material(0) is StandardMaterial3D:
			pele = m.skin
	for b in pele.get_bind_count():
		var n: String = pele.get_bind_name(b)
		if n == "":
			n = sk.get_bone_name(pele.get_bind_bone(b))
		idx[n] = b
		nome[b] = n
	for sd in ["l", "r"]:
		for d in ["index", "middle", "ring", "pinky"]:      # o polegar já dobra bem
			var l := []
			for q in 3:
				l.append(sk.get_bone_global_rest(sk.find_bone("%s_0%d_%s" % [d, q + 1, sd])).origin)
			l.append(l[2] + (l[2] - l[1]) * 0.9)
			J[d + "_" + sd] = l
	for g in ["m", "f"]:
		var cam := "res://models/anime/corpo_%s.res" % g
		var m: ArrayMesh = load(cam)
		var o := ArrayMesh.new()
		o.resource_name = m.resource_name
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var antes: int = a[Mesh.ARRAY_INDEX].size() / 3
			var v0: int = a[Mesh.ARRAY_VERTEX].size()
			for volta in 4:
				if not _racha(a):
					break
			var fmt := m.surface_get_format(s) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT))
			o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt)
			o.surface_set_name(s, m.surface_get_name(s))
			o.surface_set_material(s, m.surface_get_material(s))
			print("# ", g, " ", m.surface_get_name(s), " triângulos ", antes, " -> ", a[Mesh.ARRAY_INDEX].size() / 3, "  pontos ", v0, " -> ", a[Mesh.ARRAY_VERTEX].size(), " formas ", m.get_blend_shape_count())
		print("# salvo ", ResourceSaver.save(o, cam, ResourceSaver.FLAG_COMPRESS))
	return true


# de que dedo é o ponto ("" se é da palma)
func _dedo(a: Array, v: int) -> String:
	var soma := {}
	for q in np:
		var w: float = a[Mesh.ARRAY_WEIGHTS][v * np + q]
		if w <= 0.0:
			continue
		var n: String = nome[a[Mesh.ARRAY_BONES][v * np + q]]
		var p := n.split("_")
		if p.size() == 3 and J.has(p[0] + "_" + p[2]):
			soma[p[0] + "_" + p[2]] = soma.get(p[0] + "_" + p[2], 0.0) + w
	for k in soma:
		if soma[k] >= 0.5:
			return k
	return ""


func _racha(a: Array) -> bool:
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	np = a[Mesh.ARRAY_BONES].size() / V.size()
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ded := []
	var lugar := []          # em que osso do dedo ele está, de 0 (palma) a 3 (ponta)
	for v in V.size():
		ded.append(_dedo(a, v))
		var l := 0.0
		for q in np:
			var n: String = nome[a[Mesh.ARRAY_BONES][v * np + q]]
			if "_0" in n:
				l += a[Mesh.ARRAY_WEIGHTS][v * np + q] * int(n.split("_")[1])
		lugar.append(l)
	var novo := {}
	var saida := PackedInt32Array()
	var alvo := func(x: int, y: int) -> int:
		if ded[x] == "" or ded[x] != ded[y] or V[x].distance_to(V[y]) < LONGA or absf(lugar[x] - lugar[y]) < 0.45:
			return -1
		var k := Vector2i(mini(x, y), maxi(x, y))
		if not novo.has(k):
			novo[k] = _meio(a, k.x, k.y, ded[x])
		return novo[k]
	for t in range(0, I.size(), 3):
		var p := [I[t], I[t + 1], I[t + 2]]
		var m := [alvo.call(p[0], p[1]), alvo.call(p[1], p[2]), alvo.call(p[2], p[0])]
		var n := 0
		for x in m:
			n += 1 if x >= 0 else 0
		if n == 0:
			saida.append_array(p)
		elif n == 3:
			saida.append_array([p[0], m[0], m[2], m[0], p[1], m[1], m[2], m[1], p[2], m[0], m[1], m[2]])
		else:
			# gira até o corte ficar no lugar conhecido
			var r := 0
			while not (m[r] >= 0 and (n == 1 or m[(r + 1) % 3] >= 0)):
				r += 1
			var A: int = p[r]
			var B: int = p[(r + 1) % 3]
			var C: int = p[(r + 2) % 3]
			var ab: int = m[r]
			if n == 1:
				saida.append_array([A, ab, C, ab, B, C])
			else:
				var bc: int = m[(r + 1) % 3]
				saida.append_array([ab, B, bc])
				var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				if P[A].distance_to(P[bc]) < P[ab].distance_to(P[C]):
					saida.append_array([A, ab, bc, A, bc, C])
				else:
					saida.append_array([A, ab, C, ab, bc, C])
	a[Mesh.ARRAY_INDEX] = saida
	return not novo.is_empty()


func _meio(a: Array, x: int, y: int, d: String) -> int:
	var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tot := P.size()
	var p := (P[x] + P[y]) * 0.5
	for k in Mesh.ARRAY_MAX:
		if a[k] == null or k in [Mesh.ARRAY_INDEX, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			continue
		var r = a[k]
		var por: int = r.size() / tot
		if k == Mesh.ARRAY_NORMAL:
			r.append((r[x] + r[y]).normalized())
		elif k == Mesh.ARRAY_TANGENT:
			for q in 4:
				r.append(r[x * 4 + q])
		else:
			for q in por:
				if r is PackedByteArray:
					r.append((r[x * por + q] + r[y * por + q]) / 2)
				else:
					r.append((r[x * por + q] + r[y * por + q]) * 0.5)
		a[k] = r
	# peso: o osso do lugar onde ele está ao longo do dedo, misturado só em volta da junta
	var l: Array = J[d]
	var eixo: Vector3 = (l[3] - l[0]).normalized()
	var t: float = (p - l[0]).dot(eixo)
	var w := {}
	var mao := 0.0
	for v in [x, y]:
		for q in np:
			if nome[a[Mesh.ARRAY_BONES][v * np + q]].begins_with("hand"):
				mao += a[Mesh.ARRAY_WEIGHTS][v * np + q] * 0.5
	var pt := d.split("_")
	var s2: float = smoothstep(-MEIA, MEIA, t - (l[1] - l[0]).dot(eixo))
	var s3: float = smoothstep(-MEIA, MEIA, t - (l[2] - l[0]).dot(eixo))
	mao *= 1.0 - s2
	w["hand_" + pt[1]] = mao
	w["%s_01_%s" % [pt[0], pt[1]]] = (1.0 - mao) * (1.0 - s2)
	w["%s_02_%s" % [pt[0], pt[1]]] = (1.0 - mao) * s2 * (1.0 - s3)
	w["%s_03_%s" % [pt[0], pt[1]]] = (1.0 - mao) * s2 * s3
	var ks := w.keys()
	ks.sort_custom(func(m, n): return w[m] > w[n])
	var B = a[Mesh.ARRAY_BONES]
	var W = a[Mesh.ARRAY_WEIGHTS]
	for q in np:
		B.append(idx[ks[q]] if q < 4 and w[ks[q]] > 0.001 else 0)
		W.append(w[ks[q]] if q < 4 and w[ks[q]] > 0.001 else 0.0)
	a[Mesh.ARRAY_BONES] = B
	a[Mesh.ARRAY_WEIGHTS] = W
	return tot
