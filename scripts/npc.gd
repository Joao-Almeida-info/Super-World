extends "res://scripts/fighter.gd"
# Morador: anda perto de casa, olha para quem chega e conversa.
var home := Vector2.ZERO   # posição no planeta
var roam := 8.0
var who := ""
var goal := Vector2.ZERO
var wait := 0.0
var fixed := {}
var sd := 0
var greeted := false
var habit := "Idle_Loop"
var rng := RandomNumberGenerator.new()
var jeito_anda := "c/calma"


static func face_of(rng: RandomNumberGenerator, who: String) -> Dictionary:
	var d: Dictionary = Look.preset(Look.RACES[rng.randi() % Look.RACES.size()])
	for k in ["hair", "hairc", "cut", "c1", "c2", "c3", "iris", "height", "beard", "brows", "nose", "mouth"]:
		d[k] = rng.randi() % (13 if k == "brows" else int(Look.SIZES[k]))      # raio, farpada e as outras chamativas ficam para quem escolhe
	d["build"] = rng.randi() % 2
	d["eyes"] = [0, 3, 6, 7][rng.randi() % 4]
	d["mood"] = [0, 0, 1, 3, 6][rng.randi() % 5]
	d["marks"] = [0, 0, 4][rng.randi() % 3]
	if d["cut"] == 5:
		d["cut"] = 7
	d["acc"] = [0, 0, 2, 4, 6][rng.randi() % 5]
	d["acess"] = [0, 0, 0, 0, 5, 6, 13, 14, 15, 3][rng.randi() % 10]
	# nome de mulher, corpo de mulher; cada um com o seu rosto
	d["sex"] = 1 if who.ends_with("a") or who in ["Odete", "Pilar", "Nadir", "Flor"] else 0
	d["face"] = rng.randi() % 7
	# gente comum: um ou outro gordinho, um ou outro idoso, a maioria no meio
	d["corpo"] = [0, 0, 0, 1, 1, 1, 1, 2, 2, 5, 5, 0, 1, 3, 4][rng.randi() % 15]
	if d["corpo"] == 5:
		d["face"] = 4
		d["hairc"] = [3, 11, 3][rng.randi() % 3]
	if d["sex"] == 1:
		d["beard"] = 0
	if d["sex"] == 0 and rng.randf() < 0.3:
		d["beard"] = 1 + rng.randi() % 4
	d["build"] = [0, 1, 1, 2][rng.randi() % 4]
	d["cut"] = [0, 0, 2, 6, 6, 7, 1][rng.randi() % 7]
	# o tom da pele e do cabelo de gente; cor forte é exceção
	if d["race"] in ["Humano", "Áureo", "Ferino"]:
		d["skin"] = [0, 1, 2, 3, 4, 5, 12, 13, 14, 15, 16, 17][rng.randi() % 12]
	if rng.randf() < 0.75 and d["corpo"] != 5:
		d["hairc"] = [0, 1, 2, 11, 18, 19, 20, 21, 22, 13, 0, 18][rng.randi() % 12]
	Look.traje(d)
	Look.pinta(d, rng.randi())
	# cada morador com o seu detalhe
	for q in [["pescoco", 3, 0.25], ["mechas", 31, 0.06], ["est2", 18, 0.10], ["luva", 6, 0.12], ["batom", 6, 0.35 if d["sex"] == 1 else 0.0], ["faixa", 2, 0.15], ["cinto", 4, 0.3], ["est", 18, 0.35], ["pes", 4, 0.3]]:
		if rng.randf() < q[2]:
			d[q[0]] = rng.randi() % int(q[1])
	for k in Look.AJUSTE:
		d[k] = clampi(5 + int(rng.randfn(0.0, 1.6)), 0, 10)
	# barriga de fora não combina com todo corpo
	if int(d["corpo"]) in [3, 4, 5] and int(d.get("cima", 1)) in [10, 17, 6]:
		d["cima"] = 5
	return d


func _ready() -> void:
	rng.seed = sd
	jeito_anda = "c/anda" if sd % 2 == 0 else "c/calma"      # cada um tem o seu passo
	acts_on = true
	build_body()
	if devagar:
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
	else:
		termina()


var devagar := false         # corpo num quadro, roupa em outro
func termina() -> void:
	var d: Dictionary = fixed if not fixed.is_empty() else face_of(rng, who)
	apply_look(d)
	if d.has("kid"):
		# criança: menor, com a cabeça maior em proporção
		model.scale = Vector3.ONE * 0.64
		skeleton.set_bone_pose_scale(skeleton.find_bone("Head"), Vector3.ONE * 1.48)
	goal = home
	if roam > 0.0:
		habit = ["Idle_Loop", "Idle_Loop", "p/fold", "Dance_Loop", "p/senta", "p/hip", "p/stretch", "p/varre", "p/scout"][rng.randi() % 9]
	if habit == "p/varre":
		var h := _holder("hand_r")
		var st := CylinderMesh.new()
		st.top_radius = 0.014
		st.bottom_radius = 0.014
		st.height = 1.35
		st.radial_segments = 7
		broom = Node3D.new()
		h.add_child(broom)
		_part(broom, st, _plain(Color(0.62, 0.44, 0.28), 0.0, false, 0.0))
		var br := CylinderMesh.new()
		br.top_radius = 0.04
		br.bottom_radius = 0.13
		br.height = 0.28
		br.radial_segments = 9
		_part(broom, br, _plain(Color(0.88, 0.72, 0.36), 0.0, false, 0.0)).position.y = -0.78
	if not via.is_empty():
		habit = "Idle_Loop"
	wait = rng.randf_range(1.0, 6.0)
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true
	if devagar:
		visible = true
		process_mode = Node.PROCESS_MODE_INHERIT


func anim_set() -> Array:
	return ["Idle_Loop", "Walk_Loop", "Idle_Talking_Loop", "Dance_Loop", "wave", "fold", "senta", "ri", "reverencia", "provoca", "scout", "stretch", "hip", "varre", "deita"]


# escolhe para onde passear, sem parede no meio. Preso? fica onde está
func _novo_rumo(w, here: Vector2) -> void:
	var esp := get_world_3d().direct_space_state
	var de := global_position + Vector3(0, 0.9, 0)
	for i in 6:
		var g := home + Vector2(rng.randf_range(-roam, roam), rng.randf_range(-roam, roam))
		var d := g - here
		if d.length() < 1.0:
			continue
		var ate := Vector3(g.x - w.ox, 0, g.y - w.oz)
		ate.y = w.ground(ate.x, ate.z) + 0.9
		var lado := Vector3(-d.y, 0, d.x).normalized() * 0.35
		var livre := true
		for s in [lado, -lado]:
			var alem := Vector3(d.x, 0, d.y).normalized() * 0.5
			if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(de + s, ate + s + alem, 1 | 2 | 4)).is_empty():
				livre = false
				break
		if livre:
			goal = g
			return
	goal = here


# calçada, degrau e piso são mais altos que a terra: o pé vai em cima deles
var piso_y := 0.0
var piso_em := Vector2(INF, INF)
func _pe_no_chao(w, longe: float) -> float:
	var y: float = w.ground(global_position.x, global_position.z)
	if longe > 38.0:
		return y
	var aqui := Vector2(global_position.x, global_position.z)
	if aqui.distance_to(piso_em) > 0.18:
		piso_em = aqui
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(aqui.x, y + 0.75, aqui.y), Vector3(aqui.x, y - 0.1, aqui.y), 1))
		piso_y = h["position"].y - y if not h.is_empty() and h["normal"].y > 0.7 else 0.0
		on_solid = piso_y > 0.02
	return y + maxf(piso_y, 0.0)


var broom: Node3D
var fixo := ""
var via: Array = []        # estrada por onde ele viaja
var via_s := 0.0
var via_d := 1.0
var reply := ""
var reply_t := 0.0

func answer(a: String) -> void:
	reply = {"p/wave": "p/wave", "Dance_Loop": "Dance_Loop", "p/reverencia": "p/reverencia", "p/provoca": "p/provoca", "p/ri": "p/ri", "p/vitoria": "p/wave", "p/senta": "p/senta" if roam > 0.0 else "p/hip"}.get(a, "")
	reply_t = 0.0
	if reply != "":
		reply_t = {"Dance_Loop": 14.0, "p/senta": 12.0}.get(reply, 2.6)
		get_tree().create_timer(randf_range(0.0, 0.5)).timeout.connect(func(): wait = randf_range(1.0, 4.0))


# de longe ninguém vê o contorno nem a sombra dele: some, e a vila fica pela metade do peso
var lod := 0
var lod_t := 0.0
var lines: Array = []

func _lod(delta: float) -> void:
	lod_t -= delta
	if lod_t > 0.0:
		return
	lod_t = 0.25 + rng.randf() * 0.1
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var d := c.global_position.distance_to(global_position)
	var atras: bool = (-c.global_transform.basis.z).dot(global_position + Vector3(0, 1, 0) - c.global_position) < -1.5
	var falando: bool = get_parent().get_parent().talking
	var leve: bool = get_parent().get_parent().gfx == 0
	passo_q = 1 if falando or (d < 6.0 and not atras) else (5 if atras or d > 45.0 else (2 if d < 20.0 else 3))
	if leve and passo_q > 1:          # no Baixo, quem está longe pensa ainda menos vezes
		passo_q = {2: 3, 3: 5, 5: 9}[passo_q]
	if an:
		an.rosto_longe(d > (14.0 if leve else 22.0) and not falando)
	var modo := AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE if passo_q == 1 else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if anim.callback_mode_process != modo:
		anim.callback_mode_process = modo
	var want := 0 if d < 9.0 else (1 if d < 85.0 else 2)
	if want == lod and not lines.is_empty():
		return
	if lines.is_empty():
		for m in find_children("*", "MeshInstance3D", true, false):
			if m.material_override and m.material_override.next_pass:
				lines.append([m, m.material_override, m.material_override.next_pass, m.cast_shadow])
	lod = want
	if an:
		an.longe(want)
	for q in lines:
		if is_instance_valid(q[0]):
			q[1].next_pass = q[2] if want == 0 else null
			if q[0].has_meta("sombra"):
				q[0].get_meta("sombra").visible = want == 0
			else:
				q[0].cast_shadow = q[3] if want == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# de longe ou atrás da câmera ele pensa e se mexe em menos quadros: ninguém percebe e o celular agradece
var junta_d := 0.0
var vez := 0
var passo_q := 1
func _enter_tree() -> void:
	add_to_group("anda")


# atrás de uma casa ninguém vê: não se desenha nem mexe osso por osso. Três raios (cabeça e um metro para cada lado):
# basta um passar para ele voltar, então ele já está lá quando você dobra a esquina
var tapado := false
var tapa_t := 0.0
func _tapado() -> void:
	var agora := Time.get_ticks_msec() * 0.001
	if agora < tapa_t:
		return
	tapa_t = agora + (0.1 if tapado else 0.3)
	var c := get_viewport().get_camera_3d()
	var main = get_parent().get_parent()
	var novo := false
	if c != null and passo_q > 1 and not main.talking and main.corte.kind == "":
		var de := c.global_position
		var d := de.distance_to(global_position)
		if d > 14.0 and d < 90.0:
			var lado := (global_position - de).cross(Vector3.UP).normalized() * 1.1
			var esp := get_world_3d().direct_space_state
			novo = true
			for p in [Vector3(0, 1.75, 0), lado + Vector3(0, 1.3, 0), -lado + Vector3(0, 1.3, 0)]:
				if esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, global_position + p, 1)).is_empty():
					novo = false
					break
	if novo != tapado:
		tapado = novo
		show_body(not tapado)


func _passo(delta: float) -> void:
	if Lab.medindo == null:
		_passo_f(delta)
		return
	var a := Time.get_ticks_usec()
	_passo_f(delta)
	Lab.medindo["f_gente"] = Lab.medindo.get("f_gente", 0) + Time.get_ticks_usec() - a


func _passo_f(delta: float) -> void:
	_lod(delta)
	junta_d += delta
	vez += 1
	if vez % passo_q != 0:
		return
	delta = junta_d
	junta_d = 0.0
	_tapado()
	if passo_q > 1 and not tapado and anim.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL and anim.is_playing():
		anim.advance(delta)
	var main = get_parent().get_parent()
	var w = main.world
	var here: Vector2 = w.to_abs(global_position)
	var p: Vector3 = main.player.global_position - global_position
	velocity = Vector3.ZERO
	gaze = Vector3.INF
	feel = "happy" if anim.assigned_animation == "p/wave" else ("talk" if lip.x >= 0.0 else "")
	if p.length() > 90.0:
		anim.pause()
		return
	if fixo != "":
		# sentado na roda: ninguém levanta para falar
		gaze = main.player.global_position + Vector3(0, 0.9, 0) if p.length() < 9.0 and fixo != "p/deita" else Vector3.INF
		play(fixo, 1.0, false, 0.3)
		global_position.y = w.ground(global_position.x, global_position.z)
		return
	if main.talking and p.length() > 9.0:
		# no fundo da conversa: fica à toa, sem gastar conta
		if anim.assigned_animation != "Idle_Loop":
			play("Idle_Loop", 0.8, false, 0.3)
		return
	if main.talking and main.use_now.get("npc") == self and p.length() < 9.0:
		greeted = true
		if broom:
			broom.visible = false
		talk_body(delta, main.player, w.ground(global_position.x, global_position.z))
		return
	reply_t -= delta
	if reply_t > 0.0 and p.length() < 16.0:
		# responde ao gesto do herói
		turn(p, delta, 6.0)
		gaze = main.player.global_position + Vector3(0, 1.4, 0)
		feel = "happy" if reply != "p/provoca" else "focus"
		play(reply, 1.0, false, 0.3)
	elif p.length() < 5.0:
		turn(p, delta, 9.0 if main.talking else 6.0)
		gaze = main.player.global_position + Vector3(0, 1.5, 0)
		if main.talking and anim.assigned_animation == "p/wave":
			play("Idle_Loop", 1.0, false, 0.5)
			greeted = true
		elif not greeted and not main.talking:
			greeted = true
			play("p/wave", 1.0, true, 0.2)
		elif anim.assigned_animation != "p/wave" or not anim.is_playing():
			play("Idle_Talking_Loop" if lip.x >= 0.0 else "Idle_Loop", 1.0, false, 0.45)
	elif reply_t > 0.0:
		play(reply, 1.0, false, 0.3)
	elif not via.is_empty():
		greeted = greeted and p.length() < 25.0
		var l: float = via[0].distance_to(via[1])
		via_s += via_d * 1.25 * delta
		var q: Array = w.trilha_em(via, via_s, 0.72 * via_d)
		if via_s < 24.0 or via_s > l - 24.0 or w.height(q[0].x + q[1].x * via_d * 3.0, q[0].y + q[1].y * via_d * 3.0) < 2.6:
			via_d = -via_d
		var d: Vector2 = q[0] - here
		velocity = Vector3(d.x, 0, d.y).limit_length(1.9 * delta) / maxf(delta, 0.001)
		global_position += velocity * delta
		if velocity.length() > 0.2:
			turn(velocity.normalized(), delta, 4.0)
		get_parent().set_meta("pos", w.to_abs(global_position))
		play(jeito_anda, 1.25 / float(STRIDE[jeito_anda]), false, 0.3)
	elif here.distance_to(goal) > 0.6 and roam > 0.0 and habit == "Idle_Loop":
		greeted = greeted and p.length() < 25.0
		var d := (goal - here).normalized()
		turn(Vector3(d.x, 0, d.y), delta, 5.0)
		velocity = Vector3(d.x, 0, d.y) * 0.97
		global_position += velocity * delta
		play(jeito_anda, 0.97 / float(STRIDE[jeito_anda]), false, 0.3)
	else:
		play(habit, 1.0, false, 0.3)
		wait -= delta
		if wait <= 0.0:
			wait = rng.randf_range(3.0, 9.0)
			_novo_rumo(w, here)
	if not anim.is_playing():
		anim.play()
	global_position.y = _pe_no_chao(w, p.length())
	if broom and p.length() < 40.0:
		# o cabo passa pelas duas mãos e a palha encosta no chão
		var a := bone_at("hand_r")
		var b := bone_at("hand_l")
		var up := (a - b) if a.y > b.y else (b - a)
		broom.visible = habit == anim.assigned_animation and up.length() > 0.05
		if broom.visible:
			up = up.normalized()
			var x := up.cross(global_transform.basis.z).normalized()
			broom.global_transform = Transform3D(Basis(x, up, x.cross(up)), (a + b) * 0.5 - up * 0.30)
