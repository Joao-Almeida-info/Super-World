extends SceneTree
# junta os movimentos gravados (CMU Graphics Lab Motion Capture Database, uso livre) em models/gente.res
func _init() -> void:
	_run()
	quit()

func _run() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/home/claude/tmpw/gente/gente.json"))
	var lib := AnimationLibrary.new()
	for nm in d:
		var c: Dictionary = d[nm]
		var a := Animation.new()
		a.length = float(c["n"]) / c["fps"]
		a.loop_mode = Animation.LOOP_LINEAR if int(c["loop"]) == 1 else Animation.LOOP_NONE
		for b in c["rot"]:
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, "Armature/Skeleton3D:" + b)
			var i := 0
			for q in c["rot"][b]:
				a.rotation_track_insert_key(t, i / float(c["fps"]), Quaternion(q[0], q[1], q[2], q[3]).normalized())
				i += 1
		var p := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(p, "Armature/Skeleton3D:pelvis")
		for i in c["pos"].size():
			var v: Array = c["pos"][i]
			a.position_track_insert_key(p, i / float(c["fps"]), Vector3(v[0], v[1], v[2]))

		lib.add_animation(nm, a)
	print("salvo ", ResourceSaver.save(lib, "res://models/gente.res", ResourceSaver.FLAG_COMPRESS))
	quit()
