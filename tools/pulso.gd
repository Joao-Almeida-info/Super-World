extends SceneTree
# mede o pulso em toda pose de espada: dobra (antebraço x mão) e giro contra a natureza (a lâmina tem que nascer do lado em que o cotovelo dobra)
var f := 0; var F
func _process(_d):
	f += 1
	if f == 1:
		F = load("res://scripts/fighter.gd").new(); root.add_child(F); F.build_body(); var K = load("res://scripts/look.gd"); F.apply_look(K.full(K.preset("Humano"))); F.set_physics_process(false); return false
	if f < 4: return false
	var sk: Skeleton3D = F.skeleton
	for n in F.anim.get_animation_list():
		if not String(n).begins_with("p/lam_"): continue
		var a: Animation = F.anim.get_animation(n); var pior := 0.0; var pd := 0.0; var qt := 0.0; var s := ""
		for i in 13:
			var x := a.length * i / 12.0
			for t in a.get_track_count():
				if a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					var b := sk.find_bone(str(a.track_get_path(t).get_concatenated_subnames()))
					if b >= 0: sk.set_bone_pose_rotation(b, a.rotation_track_interpolate(t, x))
			var S := sk.get_bone_global_pose(sk.find_bone("upperarm_r")).origin; var E := sk.get_bone_global_pose(sk.find_bone("lowerarm_r")).origin; var hh := sk.get_bone_global_pose(sk.find_bone("hand_r"))
			var b2 := hh.basis.orthonormalized() * sk.get_bone_global_rest(sk.find_bone("hand_r")).basis.orthonormalized().inverse()
			var fo := (hh.origin - E).normalized(); var de := b2 * Vector3(-1, 0, 0); var L := b2 * Vector3(0, 0, 1)
			var u := (S - E).normalized(); var flex := PI - u.angle_to(fo); u = (u - fo * u.dot(fo)).normalized(); var tl := (L - fo * L.dot(fo)).normalized()
			var phi := rad_to_deg(u.angle_to(tl)); var dob := rad_to_deg(fo.angle_to(de)); pd = maxf(pd, dob)
			if phi > pior: pior = phi; qt = x; s = "cot %d" % int(rad_to_deg(flex))
		print("# ", n, " giro ", int(pior), " (", snappedf(qt, 0.01), "s ", s, ") dobra ", int(pd))
	return true
