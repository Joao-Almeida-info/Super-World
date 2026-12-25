extends SceneTree
# passadas gravadas de gente de verdade (CMU Graphics Lab Motion Capture Database, uso livre) -> models/passos.res
const Poses = preload("res://scripts/poses.gd")
func _init() -> void:
	# dedos e o que a gravação não tem vêm da passada antiga
	var m = load("res://models/body.scn").instantiate()
	root.add_child(m)
	var full: AnimationLibrary = Poses.library(m.find_children("*", "Skeleton3D", true, false)[0])
	var anims: AnimationLibrary = load("res://scripts/fighter.gd").ANIMS
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("/home/claude/tmpw/passo/passos.json"))
	var lib := AnimationLibrary.new()
	for nm in d:
		var c: Dictionary = d[nm]
		var a := Animation.new()
		a.length = float(c["dur"])
		a.loop_mode = Animation.LOOP_LINEAR
		var p := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(p, "Armature/Skeleton3D:pelvis")
		for i in c["pos"].size():
			var v: Array = c["pos"][i]
			a.position_track_insert_key(p, a.length * i / float(c["n"]), Vector3(v[0], v[1], v[2]))
		for b in c["rot"]:
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, "Armature/Skeleton3D:" + b)
			for i in c["rot"][b].size():
				var q: Array = c["rot"][b][i]
				a.rotation_track_insert_key(t, a.length * i / float(c["n"]), Quaternion(q[0], q[1], q[2], q[3]).normalized())
		var de: Animation = anims.get_animation("Walk_Loop") if nm in ["anda", "calma"] else full.get_animation("trote" if nm.begins_with("trota") else "run")
		for t in de.get_track_count():
			var o := str(de.track_get_path(t)).get_slice(":", 1)
			if de.track_get_type(t) != Animation.TYPE_ROTATION_3D or c["rot"].has(o) or o == "root":
				continue
			var n := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(n, "Armature/Skeleton3D:" + o)
			for i in 9:
				a.rotation_track_insert_key(n, a.length * i / 8.0, de.rotation_track_interpolate(t, de.length * i / 8.0))
		lib.add_animation(nm, a)
	print("salvo ", ResourceSaver.save(lib, OS.get_environment("OUT") + "passos.res", ResourceSaver.FLAG_COMPRESS))
	quit()
