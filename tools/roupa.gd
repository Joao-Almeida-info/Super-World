extends SceneTree
# Molde das roupas: tira uma casca do corpo, alisa os músculos e guarda como pano com os mesmos ossos.
# Uso: godot --headless --path . -s tools/roupa.gd
func _init():
	var m = load("res://models/body.scn").instantiate()
	var mi = m.find_child("SuperHero_Male", true, false)
	var A: Array = mi.mesh.surface_get_arrays(0)
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	# junta vértices repetidos
	var key := {}
	var weld := PackedInt32Array()
	var src := PackedInt32Array()
	for i in V.size():
		var k := Vector3i((V[i] * 20000.0).round())
		if not key.has(k):
			key[k] = src.size()
			src.append(i)
		weld.append(key[k])
	print("vertices ", V.size(), " -> ", src.size())
	var out := ArrayMesh.new()
	for part in ["cima", "baixo"]:
		var tris := PackedInt32Array()
		for t in range(0, I.size(), 3):
			var c := (V[I[t]] + V[I[t + 1]] + V[I[t + 2]]) / 3.0
			var ax := absf(c.x)
			var hd: float = maxf(A[Mesh.ARRAY_TEX_UV2][I[t]].y, A[Mesh.ARRAY_TEX_UV2][I[t + 1]].y)
			var ok: bool
			if part == "cima":
				ok = hd < 0.5 and ((c.y > 0.84 and ax < 0.24) or (c.y > 1.2 and ax < 0.70))
			else:
				ok = c.y > 0.14 and c.y < 1.09 and ax < 0.24
			if ok:
				for j in 3:
					tris.append(weld[I[t + j]])
		var P := {}
		var nb := {}
		var edge := {}
		for t in range(0, tris.size(), 3):
			for j in 3:
				var a := tris[t + j]
				var b := tris[t + (j + 1) % 3]
				P[a] = V[src[a]]
				if not nb.has(a): nb[a] = {}
				if not nb.has(b): nb[b] = {}
				nb[a][b] = 1
				nb[b][a] = 1
				var e := Vector2i(mini(a, b), maxi(a, b))
				edge[e] = edge.get(e, 0) + 1
		var rim := {}
		for e in edge:
			if edge[e] == 1:
				rim[e.x] = 1
				rim[e.y] = 1
		var orig := P.duplicate()
		for it in 14:
			var Q := {}
			for a in P:
				var s := Vector3.ZERO
				var c := 0
				for b in nb[a]:
					if not rim.has(a) or rim.has(b):
						s += P[b]
						c += 1
				Q[a] = P[a].lerp(s / c, 0.5 if not rim.has(a) else 0.35)
			P = Q
		var nor := func(pos: Dictionary) -> Dictionary:
			var N := {}
			for a in pos: N[a] = Vector3.ZERO
			for t in range(0, tris.size(), 3):
				var n: Vector3 = (pos[tris[t + 2]] - pos[tris[t]]).cross(pos[tris[t + 1]] - pos[tris[t]])
				for j in 3: N[tris[t + j]] += n
			for a in pos: N[a] = N[a].normalized()
			return N
		var N: Dictionary = nor.call(P)
		# nunca para dentro da pele
		for it in 3:
			for a in P:
				var d: float = (P[a] - orig[a]).dot(N[a])
				if d < 0.005:
					P[a] += N[a] * (0.005 - d)
			N = nor.call(P)
		var idx := {}
		var o := []
		o.resize(Mesh.ARRAY_MAX)
		var ov := PackedVector3Array()
		var on := PackedVector3Array()
		var u1 := PackedVector2Array()
		var u2 := PackedVector2Array()
		var bo := PackedInt32Array()
		var we := PackedFloat32Array()
		for a in P:
			idx[a] = ov.size()
			ov.append(P[a])
			on.append(N[a])
			var s := src[a]
			# coordenada do molde = posição alisada, para as barras saírem retas
			u1.append(Vector2(P[a].x, P[a].y))
			u2.append(Vector2(P[a].z, A[Mesh.ARRAY_TEX_UV2][s].y))
			for j in 4:
				bo.append(A[Mesh.ARRAY_BONES][s * 4 + j])
				we.append(A[Mesh.ARRAY_WEIGHTS][s * 4 + j])
		var ii := PackedInt32Array()
		for a in tris: ii.append(idx[a])
		o[Mesh.ARRAY_VERTEX] = ov
		o[Mesh.ARRAY_NORMAL] = on
		o[Mesh.ARRAY_TEX_UV] = u1
		o[Mesh.ARRAY_TEX_UV2] = u2
		o[Mesh.ARRAY_BONES] = bo
		o[Mesh.ARRAY_WEIGHTS] = we
		o[Mesh.ARRAY_INDEX] = ii
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
		ResourceSaver.save(am, "res://models/roupa_%s.res" % part, ResourceSaver.FLAG_COMPRESS)
		print(part, " v ", ov.size(), " t ", tris.size() / 3, " aabb ", am.get_aabb())
	print("normal check corpo: ", A[Mesh.ARRAY_NORMAL][100], V[100], " uv ", A[Mesh.ARRAY_TEX_UV][100], A[Mesh.ARRAY_TEX_UV2][100])
	quit()
