extends SceneTree
# godot --headless -s tools/corpo_liso.gd -- PASTA sai|entra : corpo sem músculo esculpido (ver corpo_liso.py)
func _v(p: String) -> PackedVector3Array:
	var f := FileAccess.get_file_as_bytes(p).to_float32_array()
	var o := PackedVector3Array()
	for i in f.size() / 3:
		o.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
	return o


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var b = load("res://models/body.scn").instantiate()
	var m: ArrayMesh = b.find_child("SuperHero_Male", true, false).mesh
	var A: Array = m.surface_get_arrays(0)
	if a[1] == "sai":
		var f := FileAccess.open(a[0] + "/v.bin", FileAccess.WRITE)
		f.store_buffer((A[0] as PackedVector3Array).to_byte_array())
		f = FileAccess.open(a[0] + "/i.bin", FileAccess.WRITE)
		f.store_buffer((A[12] as PackedInt32Array).to_byte_array())
		f = FileAccess.open(a[0] + "/u.bin", FileAccess.WRITE)
		f.store_buffer((A[4] as PackedVector2Array).to_byte_array())
		f = FileAccess.open(a[0] + "/u2.bin", FileAccess.WRITE)
		f.store_buffer((A[5] as PackedVector2Array).to_byte_array())
	else:
		A[0] = _v(a[0] + "/nv.bin")
		A[1] = _v(a[0] + "/nn.bin")
		A[2] = null
		var o := ArrayMesh.new()
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, m.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		ResourceSaver.save(o, "res://models/corpo_liso.res", ResourceSaver.FLAG_COMPRESS)
	b.free()
	quit()
