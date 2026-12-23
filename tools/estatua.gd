extends SceneTree
# Bonecos do jogo posando para virar estátua: solta os triângulos de cada pose em json,
# tools/estatua.py simplifica, e este mesmo script grava as malhas.
#   posar:   OUT=/tmp/est/ godot --headless --path . -s tools/estatua.gd
#   gravar:  IN=/tmp/est/pronto.json godot --headless --path . -s tools/estatua.gd
var main
var f := 0
var men := []
var P := {}

func look(d: Dictionary) -> Dictionary:
	var b: Dictionary = main.Look.preset("Humano")
	for k in ["marks", "tail", "extra", "beard", "acc", "acess"]:
		b[k] = 0
	b["race"] = "Humano"
	b.merge(d, true)
	return main.Look.full(b)


func _initialize() -> void:
	if OS.get_environment("IN") != "":
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("IN")))
		DirAccess.make_dir_recursive_absolute("res://models/estatuas")
		for k in d:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			for i in d[k]["v"].size() / 3:
				v.append(Vector3(d[k]["v"][i * 3], d[k]["v"][i * 3 + 1], d[k]["v"][i * 3 + 2]))
				n.append(Vector3(d[k]["n"][i * 3], d[k]["n"][i * 3 + 1], d[k]["n"][i * 3 + 2]))
			a[Mesh.ARRAY_VERTEX] = v
			a[Mesh.ARRAY_NORMAL] = n
			a[Mesh.ARRAY_INDEX] = PackedInt32Array(d[k]["i"])
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			ResourceSaver.save(m, "res://models/estatuas/%s.res" % k, ResourceSaver.FLAG_COMPRESS)
			print(k, " ", d[k]["i"].size() / 3)
		quit()


func _process(_d) -> bool:
	f += 1
	if OS.get_environment("IN") != "":
		return true
	if f == 1:
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
	if f == 20:
		main.intro.stop()
		main._begin(false)
	if f == 30:
		var L := {
			"prato_ele": [{"hair": 4, "cut": 5, "build": 3, "beard": 2, "face": 2}, "p/calm", [Vector3(-0.17, 1.98, 0.62), Vector3(0.17, 1.98, 0.62)]],
			"prato_ela": [{"sex": 1, "hair": 11, "cut": 6, "build": 2, "face": 1}, "p/calm", [Vector3(-0.17, 1.98, 0.62), Vector3(0.17, 1.98, 0.62)]],
			"guardiao": [{"hair": 21, "cut": 3, "build": 3, "acc": 1, "face": 2}, "p/fold", []],
			"monge": [{"hair": 7, "cut": 6, "build": 1, "beard": 2, "face": 4}, "p/senta", []],
			"lutadora": [{"sex": 1, "hair": 5, "cut": 1, "build": 1, "acc": 2}, "p/upper", []],
			"vigia": [{"hair": 2, "cut": 7, "build": 1, "acc": 1}, "p/scout", []],
		}
		for k in L:
			var x = load("res://scripts/ator.gd").new()
			root.add_child(x)
			x.build_body()
			x.apply_look(look(L[k][0]))
			x.grounded = false
			x.play(L[k][1], 1.0, true, 0.0)
			x.global_position = Vector3(0, 3000, 0)
			if not L[k][2].is_empty():
				var s: float = x.model.scale.y
				var b: Basis = x.global_transform.basis * Basis(Vector3.UP, PI)
				x.reach = {"r": [x.global_position + b * (L[k][2][0] * s), 1.0, b * Vector3(0.25, 0.2, 0.95), b * Vector3(0, -1, 0.1), 0.15], "l": [x.global_position + b * (L[k][2][1] * s), 1.0, b * Vector3(-0.25, 0.2, 0.95), b * Vector3(0, -1, 0.1), 0.15]}
			men.append([k, x])
	if f == 62:
		for q in men:
			dump(q[0], q[1])
		return true
	return false


func dump(k: String, x) -> void:
	var v := []
	var sk: Skeleton3D = x.skeleton
	var inv: Transform3D = x.global_transform.affine_inverse()
	var stack: Array = [x]
	while not stack.is_empty():
		var n = stack.pop_back()
		stack.append_array(n.get_children())
		if not n is MeshInstance3D or n.mesh == null or not n.visible or n.get_script() != null:
			continue
		for si in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(si)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var pts := PackedVector3Array()
			if n.skin != null and a[Mesh.ARRAY_BONES] != null:
				var B = a[Mesh.ARRAY_BONES]
				var W = a[Mesh.ARRAY_WEIGHTS]
				var per: int = B.size() / V.size()
				var mats := []
				for i in n.skin.get_bind_count():
					var bi: int = n.skin.get_bind_bone(i)
					if bi < 0:
						bi = sk.find_bone(n.skin.get_bind_name(i))
					mats.append(inv * sk.global_transform * sk.get_bone_global_pose(bi) * n.skin.get_bind_pose(i))
				for i in V.size():
					var p := Vector3.ZERO
					var ws := 0.0
					for j in per:
						if W[i * per + j] > 0.0:
							p += (mats[B[i * per + j]] * V[i]) * W[i * per + j]
							ws += W[i * per + j]
					pts.append(p / maxf(ws, 0.0001))
			else:
				for p in V:
					pts.append(inv * (n.global_transform * p))
			var I = a[Mesh.ARRAY_INDEX]
			for i in (I.size() if I != null else V.size()):
				var p: Vector3 = pts[I[i] if I != null else i]
				v.append_array([snappedf(p.x, 0.0001), snappedf(p.y, 0.0001), snappedf(p.z, 0.0001)])
	var o := FileAccess.open(OS.get_environment("OUT") + k + ".json", FileAccess.WRITE)
	o.store_string(JSON.stringify(v))
	print(k, " ", v.size() / 9)
