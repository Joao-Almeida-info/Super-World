extends SceneTree
const HEAD := 6      # osso "Head"
# Malha fina em volta da boca, para o lábio e o queixo mexerem de verdade. Roda uma vez:
# godot --headless --path . -s tools/boca_fina.gd
func inside(a: Vector3) -> bool:
	return a.z > 0.045 and absf(a.x) < 0.036 and a.y > 1.592 and a.y < 1.645

func fine(m: Mesh, q_of: Callable) -> ArrayMesh:
	var A := m.surface_get_arrays(0)
	for lv in 2:
		var V: PackedVector3Array = A[0]
		var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
		if I.is_empty():
			for i in V.size(): I.append(i)
		var bw := 0
		if A[Mesh.ARRAY_BONES] != null: bw = A[Mesh.ARRAY_BONES].size() / V.size()
		var J := PackedInt32Array()
		var mids := {}
		var n0 := V.size()
		for t in range(0, I.size(), 3):
			var e := [-1, -1, -1]
			for k in 3:
				var a := I[t + k]
				var b := I[t + (k + 1) % 3]
				if not (inside(q_of.call(A, a)) and inside(q_of.call(A, b))): continue
				if q_of.call(A, a).distance_to(q_of.call(A, b)) < 0.0034: continue
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mids.has(key):
					mids[key] = A[0].size()
					for c in [0, 1, 4, 5, 3]:
						if A[c] == null: continue
						var x = (A[c][a] + A[c][b]) * 0.5
						if c == 1: x = x.normalized()
						A[c].append(x)
					if A[2] != null:
						for q in 4: A[2].append(A[2][a * 4 + q])
					if bw > 0:
						# mistura os pesos dos dois lados e fica com os maiores
						var w := {}
						for s in [a, b]:
							for q in bw: w[A[10][s * bw + q]] = w.get(A[10][s * bw + q], 0.0) + A[11][s * bw + q] * 0.5
						var ks := w.keys()
						ks.sort_custom(func(p, r): return w[p] > w[r])
						var tot := 0.0
						for q in bw: tot += w[ks[q]] if q < ks.size() else 0.0
						for q in bw:
							A[10].append(ks[q] if q < ks.size() else 0)
							A[11].append(w[ks[q]] / tot if q < ks.size() else 0.0)
				e[k] = mids[key]
			var v := [I[t], I[t + 1], I[t + 2]]
			var n := int(e[0] >= 0) + int(e[1] >= 0) + int(e[2] >= 0)
			if n == 0: J.append_array([v[0], v[1], v[2]])
			elif n == 3: J.append_array([v[0], e[0], e[2], e[0], v[1], e[1], e[2], e[1], v[2], e[0], e[1], e[2]])
			elif n == 1:
				var k: int = 0 if e[0] >= 0 else (1 if e[1] >= 0 else 2)
				J.append_array([v[k], e[k], v[(k + 2) % 3], e[k], v[(k + 1) % 3], v[(k + 2) % 3]])
			else:
				var k: int = 0 if e[0] < 0 else (1 if e[1] < 0 else 2)   # lado inteiro
				var a: int = v[k]; var b: int = v[(k + 1) % 3]; var c: int = v[(k + 2) % 3]
				var bc: int = e[(k + 1) % 3]; var ca: int = e[(k + 2) % 3]
				J.append_array([a, b, bc, a, bc, ca, ca, bc, c])
		A[Mesh.ARRAY_INDEX] = J
		print("  +", A[0].size() - n0, " vértices, faces ", J.size() / 3)
	# o rosto é osso do crânio: nada de meio pescoço puxando a boca
	if A[Mesh.ARRAY_BONES] != null:
		var bw2: int = A[10].size() / A[0].size()
		var n := 0
		for i in A[0].size():
			var q: Vector3 = q_of.call(A, i)
			if q == Vector3.ZERO: continue
			var k := smoothstep(1.565, 1.592, q.y) * smoothstep(-0.01, 0.035, q.z)
			if q.y > 1.66: k = 1.0
			if k <= 0.0: continue
			n += 1
			var slot := -1
			for s in bw2:
				if A[10][i * bw2 + s] == HEAD: slot = s
			if slot < 0:
				slot = bw2 - 1
				A[10][i * bw2 + slot] = HEAD
				A[11][i * bw2 + slot] = 0.0
			for s in bw2: A[11][i * bw2 + s] = lerpf(A[11][i * bw2 + s], 1.0 if s == slot else 0.0, k)
		print("  presos no crânio: ", n)
	var o := ArrayMesh.new()
	var fl := 0
	if A[10] != null and A[10].size() / A[0].size() == 8: fl = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, fl)
	o.resource_name = m.resource_name
	if m.surface_get_material(0): o.surface_set_material(0, m.surface_get_material(0))
	return o

func _init():
	var body_q := func(A, i): return Vector3(A[4][i].x, A[4][i].y, A[5][i].x) if A[5][i].y > 0.5 else Vector3.ZERO
	print("salvo ", ResourceSaver.save(fine(load("res://models/corpo_liso.res"), body_q), "res://models/corpo_liso.res", ResourceSaver.FLAG_COMPRESS))
	print("salvo ", ResourceSaver.save(fine(load("res://models/face.res"), func(A, i): return Vector3(A[4][i].x, A[4][i].y, A[0][i].z)), "res://models/face.res", ResourceSaver.FLAG_COMPRESS))
	var root = load("res://models/body.scn").instantiate()
	var mi: MeshInstance3D = root.find_child("SuperHero_Male", true, false)
	mi.mesh = fine(mi.mesh, body_q)
	for c in root.find_children("*", "", true, false): c.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	print("salvo ", ResourceSaver.save(ps, "res://models/body.scn", ResourceSaver.FLAG_COMPRESS))
	quit()
