extends SceneTree
# transforma os .bin de tools/arvores.py em malhas do motor. uso: IN=pasta OUT=pasta
func _init():
	for k in 8:
		for d in 3:
			var f := FileAccess.open(OS.get_environment("IN") + "/a%d_%d.bin" % [k, d], FileAccess.READ)
			var nv := f.get_32(); var ni := f.get_32()
			var A := []; A.resize(Mesh.ARRAY_MAX)
			var v := f.get_buffer(nv * 12).to_float32_array(); var n := f.get_buffer(nv * 12).to_float32_array(); var c := f.get_buffer(nv * 16).to_float32_array()
			var u := f.get_buffer(nv * 8).to_float32_array(); var w := f.get_buffer(nv * 8).to_float32_array(); var ix := f.get_buffer(ni * 4).to_int32_array()
			var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var W := PackedVector2Array()
			for i in nv:
				V.append(Vector3(v[i * 3], v[i * 3 + 1], v[i * 3 + 2])); N.append(Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2])); C.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
				U.append(Vector2(u[i * 2], u[i * 2 + 1])); W.append(Vector2(w[i * 2], w[i * 2 + 1]))
			A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = W; A[Mesh.ARRAY_INDEX] = ix
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			m.custom_aabb = m.get_aabb().grow(0.5)
			print("# ", ResourceSaver.save(m, OS.get_environment("OUT") + "/a%d_%d.res" % [k, d], ResourceSaver.FLAG_COMPRESS))
	quit()
