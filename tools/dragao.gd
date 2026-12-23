extends SceneTree
func _init():
	var d = JSON.parse_string(FileAccess.get_file_as_string("/home/claude/tmpw/drg/dragao.json"))
	for k in ["cabeca", "mandibula", "lingua", "pata"]:
		var a := []; a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
		for i in d[k]["v"].size() / 3:
			v.append(Vector3(d[k]["v"][i*3], d[k]["v"][i*3+1], d[k]["v"][i*3+2])); n.append(Vector3(d[k]["n"][i*3], d[k]["n"][i*3+1], d[k]["n"][i*3+2])); c.append(Color(d[k]["c"][i*4], d[k]["c"][i*4+1], d[k]["c"][i*4+2], d[k]["c"][i*4+3]))
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = PackedInt32Array(d[k]["i"])
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		ResourceSaver.save(m, "/home/claude/super-world/models/dragao/%s.res" % k, ResourceSaver.FLAG_COMPRESS)
	quit()
