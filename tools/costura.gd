extends SceneTree
# Ponte entre o corpo e a costura das roupas (tools/costura.py).
# corpo -> json:  godot --headless --path . -s tools/costura.gd -- medir /tmp/corpo.json
# json -> malha:  godot --headless --path . -s tools/costura.gd -- costurar /tmp/roupas.json
func _init():
	var a := OS.get_cmdline_user_args()
	if a[0] == "medir":
		var m = load("res://models/body.scn").instantiate()
		var A: Array = m.find_child("SuperHero_Male", true, false).mesh.surface_get_arrays(0)
		var v := []
		for p in A[Mesh.ARRAY_VERTEX]:
			v.append_array([p.x, p.y, p.z])
		var f := FileAccess.open(a[1], FileAccess.WRITE)
		f.store_string(JSON.stringify({"v": v, "i": Array(A[Mesh.ARRAY_INDEX]), "b": Array(A[Mesh.ARRAY_BONES]), "w": Array(A[Mesh.ARRAY_WEIGHTS])}))
	else:
		DirAccess.make_dir_recursive_absolute("res://models/roupas")
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[1]))
		for k in d:
			var g: Dictionary = d[k]
			var o := []
			o.resize(Mesh.ARRAY_MAX)
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var uv := PackedVector2Array()
			var uv2 := PackedVector2Array()
			var col := PackedColorArray()
			for i in g["v"].size() / 3:
				v.append(Vector3(g["v"][i * 3], g["v"][i * 3 + 1], g["v"][i * 3 + 2]))
				n.append(Vector3(g["n"][i * 3], g["n"][i * 3 + 1], g["n"][i * 3 + 2]))
				uv.append(Vector2(g["edge"][i], g["ease"][i]))
				uv2.append(Vector2(v[i].x, v[i].y))
				col.append(Color(g["fold"][i], v[i].z * 2.0 + 0.5, g["kind"][i] / 8.0, g["side"][i]))
			o[Mesh.ARRAY_VERTEX] = v
			o[Mesh.ARRAY_NORMAL] = n
			o[Mesh.ARRAY_TEX_UV] = uv
			o[Mesh.ARRAY_TEX_UV2] = uv2
			o[Mesh.ARRAY_COLOR] = col
			o[Mesh.ARRAY_BONES] = PackedInt32Array(g["b"])
			o[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(g["w"])
			o[Mesh.ARRAY_INDEX] = PackedInt32Array(g["i"])
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
			ResourceSaver.save(am, "res://models/roupas/%s.res" % k, ResourceSaver.FLAG_COMPRESS)
			print(k, " v ", v.size(), " t ", o[Mesh.ARRAY_INDEX].size() / 3)
	quit()
