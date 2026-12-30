extends SceneTree
# grava os fios de barba e de cabeça raspada em arquivo. Criados na hora, custavam até um terço de segundo na primeira pessoa que aparecia.
# Rode de novo se mexer em barba.gd ou nos rostos:  godot --headless --path . -s tools/pelos.gd   (e depois --import)
func _init() -> void:
	var B = load("res://scripts/barba.gd")
	B.do_zero = true
	for r in ["m1", "m2", "f1", "f2", "f3"]:
		var rosto: ArrayMesh = load("res://models/anime/rosto_%s.res" % r)
		var l := [B.raspado(rosto, load("res://models/anime/corpo_%s.res" % r[0]), r)]
		var n := [r + "raspa"]
		if r[0] == "m":
			for t in [2, 3, 4]:
				l.append(B.malha(rosto, t, r))
				n.append(r + str(t))
		for i in l.size():
			if l[i] != null:
				ResourceSaver.save(l[i], "res://models/anime/pelo_%s.res" % n[i], ResourceSaver.FLAG_COMPRESS)
				print("# ", n[i], " ", l[i].get_faces().size() / 3)
	quit()
