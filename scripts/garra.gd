extends RefCounted
# Pano fino precisa de ponto para dobrar: a malha do peito ganha triângulos menores em volta da mão. O resto da roupa fica como é.
const RAIOS := [0.20, 0.17, 0.11]
static var prontas := {}


static func refina(m: ArrayMesh, perto: Vector3) -> Array:
	if prontas.has(m):
		return prontas[m]
	var a: Array = m.surface_get_arrays(0)
	var V: Array = Array(a[Mesh.ARRAY_VERTEX])
	var N: Array = Array(a[Mesh.ARRAY_NORMAL])
	var U: Array = Array(a[Mesh.ARRAY_TEX_UV])
	var C := PackedFloat32Array(a[Mesh.ARRAY_CUSTOM0])
	var B := Array(a[Mesh.ARRAY_BONES])
	var W := Array(a[Mesh.ARRAY_WEIGHTS])
	var I: Array = Array(a[Mesh.ARRAY_INDEX])
	var nw := B.size() / V.size()
	var R: Array = []
	var melhor := 9.0
	var ponto := Vector3.ZERO
	for i in V.size():
		var r := Vector3(C[i * 3], C[i * 3 + 1], C[i * 3 + 2])
		R.append(r)
		if r.z > 0.0 and Vector2(r.x - perto.x, r.y - perto.y).length() < melhor:
			melhor = Vector2(r.x - perto.x, r.y - perto.y).length()
			ponto = r
	if melhor > 0.06:
		return []
	for raio in RAIOS:
		var meio := {}
		var novo: Array = []
		var corta := func(i: int, j: int) -> int:
			# o ponto do meio é o mesmo para os dois triângulos vizinhos; costura (mesmo lugar, outro índice) corta igual dos dois lados
			var p: Vector3 = (R[i] + R[j]) * 0.5
			if p.z < -0.01 or Vector2(p.x - ponto.x, p.y - ponto.y).length() > raio:
				return -1
			var ch := Vector2i(mini(i, j), maxi(i, j))
			if meio.has(ch):
				return meio[ch]
			var id := V.size()
			V.append((V[i] + V[j]) * 0.5)
			N.append((N[i] + N[j]).normalized())
			U.append((U[i] + U[j]) * 0.5)
			R.append(p)
			var peso := {}
			for q in [i, j]:
				for k in nw:
					peso[B[q * nw + k]] = peso.get(B[q * nw + k], 0.0) + float(W[q * nw + k]) * 0.5
			var l := peso.keys()
			l.sort_custom(func(x, y): return peso[x] > peso[y])
			var soma := 0.0
			for k in mini(nw, l.size()):
				soma += peso[l[k]]
			for k in nw:
				B.append(l[k] if k < l.size() else 0)
				W.append(peso[l[k]] / soma if k < l.size() else 0.0)
			meio[ch] = id
			return id
		for t in range(0, I.size(), 3):
			var x: int = I[t]
			var y: int = I[t + 1]
			var z: int = I[t + 2]
			var xy: int = corta.call(x, y)
			var yz: int = corta.call(y, z)
			var zx: int = corta.call(z, x)
			var n := int(xy >= 0) + int(yz >= 0) + int(zx >= 0)
			if n == 0:
				novo.append_array([x, y, z])
			elif n == 3:
				novo.append_array([x, xy, zx, xy, y, yz, zx, yz, z, xy, yz, zx])
			else:
				# gira até o corte cair no primeiro lado
				for g in 3:
					if (n == 1 and xy >= 0) or (n == 2 and xy >= 0 and yz >= 0):
						break
					var tv := x
					x = y
					y = z
					z = tv
					var te := xy
					xy = yz
					yz = zx
					zx = te
				if n == 1:
					novo.append_array([x, xy, z, xy, y, z])
				else:
					novo.append_array([xy, y, yz, x, xy, yz, x, yz, z])
		I = novo
	var T := []
	T.resize(Mesh.ARRAY_MAX)
	T[Mesh.ARRAY_VERTEX] = PackedVector3Array(V)
	T[Mesh.ARRAY_NORMAL] = PackedVector3Array(N)
	T[Mesh.ARRAY_TEX_UV] = PackedVector2Array(U)
	var c := PackedFloat32Array()
	for r in R:
		c.append_array([r.x, r.y, r.z])
	T[Mesh.ARRAY_CUSTOM0] = c
	T[Mesh.ARRAY_BONES] = PackedInt32Array(B)
	T[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(W)
	T[Mesh.ARRAY_INDEX] = PackedInt32Array(I)
	var o := ArrayMesh.new()
	var fmt := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if nw == 8:
		fmt |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, T, [], {}, fmt)
	prontas[m] = [o, ponto]
	return prontas[m]
