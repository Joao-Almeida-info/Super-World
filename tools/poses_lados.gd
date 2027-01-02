extends SceneTree
# UMA POSE DE TODOS OS LADOS. ANIM=p/forma_5 T=0.3,1.0,4.0 PASTA=onde CARA=berro
# linhas: cada tempo. colunas: frente, direita, costas, esquerda, cima, mão direita, mão esquerda
var main
var f := 0
var cam: Camera3D
var ts: PackedStringArray = OS.get_environment("T").split(",")
func _process(_d: float) -> bool:
	f += 1
	if f == 1:
		var fl := FileAccess.open("user://progresso.json", FileAccess.WRITE)
		fl.store_string(JSON.stringify({"level": 40, "chapter": 0, "step": 3, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}}))
		fl.close()
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
		return false
	if f == 20:
		main.intro.stop()
		main._begin(false)
		main.testing = false
		main.world.clock = 0.40
		cam = Camera3D.new()
		root.add_child(cam)
	if f == 60:
		main.travel(main.world.spawn + Vector2(-90, -60))
	if f < 120: return false
	var P = main.player
	main.fight_wait = 99.0
	main.hud.visible = false
	var i := (f - 120) / 42
	var c := (f - 120) % 42
	if i >= ts.size(): return true
	if OS.get_environment("ARMA") != "":
		if f == 120: main.espadas.todas(); main.espadas.usa_esta(OS.get_environment("ARMA"))
		P.armado = true
		P.arm_t = 9.0
	if c == 0 or P.anim.assigned_animation != OS.get_environment("ANIM"):
		P.start_action("posa", 99.0)
		P.play(OS.get_environment("ANIM"), 1.0, true, 0.0)
		P.anim.seek(float(ts[i]), true)
		P.anim.speed_scale = 0.0
	P.action = "posa"
	P.feel = OS.get_environment("CARA")
	P.anim.speed_scale = 0.0
	P.anim.seek(float(ts[i]), true)
	main.msg_label.visible = false
	if c >= 14:
		var k := (c - 14) / 4
		var o: Vector3 = P.global_position + Vector3(0, 0.95, 0)
		var r: Basis = P.global_transform.basis.orthonormalized()
		var de: Vector3 = [o - r.z * 2.9, o + r.x * 2.9, o + r.z * 2.9, o - r.x * 2.9, o + Vector3(0, 3.0, 0) - r.z * 0.3, P.bone_at("hand_r") - r.z * 0.5 + Vector3(0, 0.1, 0) + r.x * 0.15, P.bone_at("hand_l") - r.z * 0.5 + Vector3(0, 0.1, 0) - r.x * 0.15][k]
		if OS.get_environment("MAO") != "":
			# a mão direita, no sentido dela mesma: costas, palma, polegar, mindinho, ponta, punho, costas de perto
			var hb: Transform3D = P.skeleton.global_transform * P.skeleton.get_bone_global_pose(P.skeleton.find_bone("middle_01_r"))
			var wr: Vector3 = P.bone_at("hand_r")
			var fr: Vector3 = (hb.origin - wr).normalized()
			var la: Vector3 = (P.bone_at("index_01_r") - P.bone_at("pinky_01_r")).normalized()
			var co: Vector3 = fr.cross(la).normalized()
			de = hb.origin + [co, -co, la, -la, fr, (la + fr).normalized(), (la - co).normalized()][k] * 0.34
			cam.global_position = de
			cam.look_at(hb.origin, fr if absf(fr.dot((hb.origin - de).normalized())) < 0.9 else la)
			cam.fov = 38.0
			cam.near = 0.02
			cam.make_current()
			if (c - 14) % 4 == 3:
				var im2 := root.get_texture().get_image()
				im2.get_region(Rect2i(im2.get_width() / 2 - 150, 0, 300, im2.get_height())).save_jpg("%s/%03d.jpg" % [OS.get_environment("PASTA"), i * 7 + k], 0.9)
			return false
		if OS.get_environment("ROSTO") != "":
			var hd: Vector3 = P.bone_at("Head") + Vector3(0, 0.06, 0)
			de = hd + [-r.z, (-r.z + r.x).normalized(), r.x, -r.x, (-r.z - r.y * 0.8).normalized(), (-r.z + r.y * 0.8).normalized(), (-r.z - r.x).normalized()][k] * 0.62
			cam.global_position = de
			cam.look_at(hd)
			cam.near = 0.03
			cam.fov = 34.0
			cam.make_current()
			if (c - 14) % 4 == 3:
				var im3 := root.get_texture().get_image()
				im3.get_region(Rect2i(im3.get_width() / 2 - 150, 0, 300, im3.get_height())).save_jpg("%s/%03d.jpg" % [OS.get_environment("PASTA"), i * 7 + k], 0.9)
			return false
		cam.global_position = de
		cam.look_at(o if k < 5 else P.bone_at("hand_r" if k == 5 else "hand_l"), Vector3.UP if k != 4 else -r.z)
		cam.fov = 42.0
		cam.make_current()
		if c == 41:
			var ix: int = P.skeleton.find_bone("index_02_r")
			var an: Animation = P.anim.get_animation(OS.get_environment("ANIM"))
			for tn in ["thumb_01_r", "thumb_02_r", "thumb_03_r"]:
				var tk := an.find_track("Armature/Skeleton3D:" + tn, Animation.TYPE_ROTATION_3D)
				print("# %s pista=%d difere=%.2f" % [tn, tk, an.rotation_track_interpolate(tk, float(ts[i])).angle_to(P.skeleton.get_bone_pose_rotation(P.skeleton.find_bone(tn))) if tk >= 0 else -1.0])
			print("# boca ", P.bocav, " cara ", P.feel, " lip ", P.lip, " expr ", P.expr)
			print("# t=%s dedo=%.2f solto=%.2f ato=%s/%.2f" % [ts[i], P.skeleton.get_bone_pose_rotation(ix).angle_to(P.skeleton.get_bone_rest(ix).basis.get_rotation_quaternion()), P.solto_w, P.ato, P.ato_w])
		if (c - 14) % 4 == 3:
			var im := root.get_texture().get_image()
			im.get_region(Rect2i(im.get_width() / 2 - 150, 0, 300, im.get_height())).save_jpg("%s/%03d.jpg" % [OS.get_environment("PASTA"), i * 7 + k], 0.9)
	return false
