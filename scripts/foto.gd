extends Control
# MODO FOTO: câmera solta, de drone. O jogo congela e ela sai voando de onde estava.
# Metade esquerda da tela voa para onde se olha; a direita olha; pinça dá zoom; dois dedos na vertical sobem e descem.
# Nada de menu: só o disparo e o X, que somem sozinhos.
const LONGE := 70.0            # até onde ela pode ir do herói
var main
var on := false
var parado := true
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var yaw_q := 0.0               # para onde o dedo mandou: a câmera chega macio
var pitch_q := 0.0
var fov := 60.0
var fov_q := 60.0
var voa := -1                  # dedo que voa
var voa_o := Vector2.ZERO
var voa_v := Vector2.ZERO
var olha := {}                 # dedos da direita
var toque_i := -1
var toque_t := 0
var toque_d := 0.0
var ult_toque := -9999
var viva := 0.0                # segundos que o disparo e o X ainda ficam na tela
var aviso := ""
var aviso_t := 0.0
var luz := 0.0                 # clarão da foto
var tirando := false
var ultima := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	process_priority = 200      # depois de todo mundo: quem manda na câmera agora é ela


func _disparo() -> Vector2:
	return Vector2(size.x - 74.0, size.y * 0.5)


func _sai() -> Vector2:
	return Vector2(size.x - 48.0, 48.0)


func abre() -> void:
	var p = main.player
	if on or p.dead or main.talking or main.corte.kind != "" or main.espaco.on or main.ceu.ride:
		main._msg("Agora não dá para fotografar", 1.4)
		return
	main._free_touch()
	for k in main.btn:
		main.btn[k] = false
	var cam: Camera3D = main.camera
	pos = cam.global_position
	var f := -cam.global_transform.basis.z
	yaw = atan2(-f.x, -f.z)
	pitch = asin(clampf(f.y, -1.0, 1.0))
	yaw_q = yaw
	pitch_q = pitch
	fov = cam.fov
	fov_q = clampf(fov, 12.0, 80.0)
	vel = Vector3.ZERO
	voa = -1
	voa_v = Vector2.ZERO
	olha.clear()
	toque_i = -1
	on = true
	visible = true
	parado = true
	viva = 4.5
	_avisa("Esquerda voa.  Direita olha.  Pinça dá zoom.  Dois toques soltam o tempo.", 4.5)
	ultima = Time.get_ticks_msec()
	main.fx.sound("dodge", 1.4, -8.0)


func fecha() -> void:
	if not on:
		return
	on = false
	visible = false
	Engine.time_scale = 1.0
	var p = main.player
	main.camera.near = 0.1
	main.camera.h_offset = 0.0
	main.camera.v_offset = 0.0
	main._aplica_nitidez()
	main.cam_focus = p.global_position + Vector3(0, 1.35, 0)
	main.fight_wait = maxf(main.fight_wait, 2.0)


func _briga() -> bool:
	return is_instance_valid(main.enemy) and not main.enemy.dead


func _avisa(t: String, s: float) -> void:
	aviso = t
	aviso_t = s


func _tempo() -> void:
	if parado and _briga():
		_avisa("Em briga o tempo fica parado", 1.8)
		return
	parado = not parado
	_avisa("Tempo parado" if parado else "Tempo solto", 1.2)


func _process(_d: float) -> void:
	if not on:
		return
	# relógio de verdade: com o jogo congelado o dele não anda
	var agora := Time.get_ticks_msec()
	var d := minf((agora - ultima) * 0.001, 0.1)
	ultima = agora
	var p = main.player
	if p.dead or main.talking or main.corte.kind != "":
		fecha()
		return
	if _briga():
		parado = true
	main.fight_wait = maxf(main.fight_wait, 3.0)
	Engine.time_scale = 0.0 if parado else 1.0      # outros efeitos mexem no relógio: aqui quem manda é a foto
	viva = maxf(0.0, viva - d)
	aviso_t = maxf(0.0, aviso_t - d)
	luz = maxf(0.0, luz - d * 2.6)
	if get_viewport().scaling_3d_scale < 0.99:
		get_viewport().scaling_3d_scale = 1.0        # nitidez inteira da tela, em qualquer gráfico
	# ---- controle de verdade, se houver um
	var ir := Vector3(voa_v.x, 0.0, voa_v.y)
	if main.controle.on:
		var dv: int = main.controle.dev
		var e := Vector2(Input.get_joy_axis(dv, JOY_AXIS_LEFT_X), Input.get_joy_axis(dv, JOY_AXIS_LEFT_Y))
		var r := Vector2(Input.get_joy_axis(dv, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dv, JOY_AXIS_RIGHT_Y))
		if e.length() > 0.15:
			ir += Vector3(e.x, 0, e.y)
		if r.length() > 0.15:
			_mira(-r * d * 1.9 * fov / 60.0)
		ir.y += Input.get_joy_axis(dv, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(dv, JOY_AXIS_TRIGGER_LEFT)
	yaw = lerp_angle(yaw, yaw_q, 1.0 - exp(-16.0 * d))
	pitch = lerpf(pitch, pitch_q, 1.0 - exp(-16.0 * d))
	fov = lerpf(fov, fov_q, 1.0 - exp(-12.0 * d))
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	# de longe ela corre, colada nele ela anda em centímetros: dá para cruzar a praça e parar na frente da boca
	var cabeca: Vector3 = p.bone_at("Head") + Vector3(0, 0.05, 0)
	var perto: float = Geometry3D.get_closest_point_to_segment(pos, p.global_position, cabeca).distance_to(pos)
	var v := clampf(perto * 1.05, 0.22, 16.0)
	var quer := b * Vector3(ir.x, 0, ir.z) + Vector3(0, ir.y, 0)
	if quer.length() > 1.0:
		quer = quer.normalized()
	quer *= v * quer.length()              # empurrou pouco, vai devagar
	vel = vel.lerp(quer, 1.0 - exp(-(7.0 if quer != Vector3.ZERO else 5.0) * d))
	_leva(pos + vel * d, cabeca)
	var cam: Camera3D = main.camera
	cam.near = 0.03 if perto < 1.6 else 0.1
	cam.fov = fov
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.global_transform = Transform3D(b, pos)
	queue_redraw()


# não atravessa o chão, a parede, nem a cabeça dele; e não some no mapa
func _leva(ate: Vector3, cabeca: Vector3) -> void:
	if not ate.is_finite():
		return
	if ate.distance_to(pos) > 0.0005:
		var ray := PhysicsRayQueryParameters3D.create(pos, ate + (ate - pos).normalized() * 0.12)
		ray.collision_mask = 1 | 4
		var hit := main.get_world_3d().direct_space_state.intersect_ray(ray) as Dictionary
		if not hit.is_empty() and hit["collider"] is StaticBody3D:
			ate = pos + (ate - pos).slide(hit["normal"])       # escorrega na parede
			vel = vel.slide(hit["normal"])
	ate.y = maxf(ate.y, main.world.ground(ate.x, ate.z) + 0.10)
	var dc := ate - cabeca
	if dc.length() < 0.17:
		ate = cabeca + (dc.normalized() if dc.length() > 0.001 else Vector3.BACK) * 0.17
	# nem o corpo: do pescoço para baixo ela contorna
	var meio: Vector3 = main.player.global_position
	var no_eixo := Geometry3D.get_closest_point_to_segment(ate, meio, cabeca - Vector3(0, 0.22, 0))
	var dl := ate - no_eixo
	if dl.length() < 0.30 and ate.y < cabeca.y - 0.12:
		ate = no_eixo + (dl.normalized() if dl.length() > 0.001 else Vector3.BACK) * 0.30
	if ate.distance_to(meio) > LONGE:
		ate = meio + (ate - meio).normalized() * LONGE
	pos = ate


func _mira(r: Vector2) -> void:
	yaw_q += r.x
	pitch_q = clampf(pitch_q + r.y, -1.54, 1.54)


func _input(e: InputEvent) -> void:
	if not on or tirando:
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse:
		get_viewport().set_input_as_handled()      # o toque é da câmera: atrás dela tem botão do jogo
	if e is InputEventScreenTouch:
		if e.pressed:
			if viva > 0.0 and e.position.distance_to(_disparo()) < 62.0:
				tira()
				return
			if viva > 0.0 and e.position.distance_to(_sai()) < 50.0:
				fecha()
				return
			if voa == -1 and olha.is_empty():
				toque_i = e.index
				toque_t = Time.get_ticks_msec()
				toque_d = 0.0
			else:
				toque_i = -1
			if e.position.x < size.x * 0.45 and voa == -1:
				voa = e.index
				voa_o = e.position
				voa_v = Vector2.ZERO
			else:
				olha[e.index] = e.position
		else:
			if e.index == voa:
				voa = -1
				voa_v = Vector2.ZERO
			olha.erase(e.index)
			var agora := Time.get_ticks_msec()
			if e.index == toque_i and toque_d < 16.0 and agora - toque_t < 350:
				if agora - ult_toque < 420:
					_tempo()
					ult_toque = -9999
				else:
					ult_toque = agora
				viva = 3.5
			toque_i = -1
	elif e is InputEventScreenDrag:
		toque_d += e.relative.length()
		if e.index == voa:
			voa_v = ((e.position - voa_o) / 95.0).limit_length(1.0)
		elif olha.has(e.index):
			if olha.size() == 1:
				var k: float = 0.0042 * main.ajustes.v["camera"] * fov / 60.0      # com zoom o dedo fica fino
				_mira(-e.relative * k)
				olha[e.index] = e.position
			else:
				var antes: Array = olha.values()
				olha[e.index] = e.position
				var depois: Array = olha.values()
				var d0: float = (antes[0] as Vector2).distance_to(antes[1])
				var d1: float = (depois[0] as Vector2).distance_to(depois[1])
				fov_q = clampf(fov_q * clampf(d0 / maxf(d1, 1.0), 0.85, 1.18), 12.0, 80.0)
				# os dois juntos para cima ou para baixo: a câmera sobe e desce
				var m: float = ((depois[0] as Vector2).y + depois[1].y - antes[0].y - antes[1].y) * 0.5
				var cabeca: Vector3 = main.player.bone_at("Head") + Vector3(0, 0.05, 0)
				_leva(pos + Vector3(0, m / size.y * clampf(pos.distance_to(cabeca) * 1.2, 0.25, 20.0), 0), cabeca)


# o controle: A fotografa, B sai, Y solta o tempo
func tecla(k: String) -> void:
	if tirando:
		return
	match k:
		"pulo":
			tira()
		"dodge", "menu":
			fecha()
		"blast":
			_tempo()


func _draw() -> void:
	if tirando:
		return
	var a := clampf(viva * 1.6, 0.0, 1.0)
	if a > 0.0:
		var c := _disparo()
		draw_circle(c, 37.0, Color(0, 0, 0, 0.22 * a))
		draw_arc(c, 34.0, 0.0, TAU, 56, Color(1, 1, 1, 0.92 * a), 4.0, true)
		draw_circle(c, 26.0, Color(1, 1, 1, 0.92 * a))
		var s := _sai()
		draw_circle(s, 23.0, Color(0, 0, 0, 0.28 * a))
		for q in [Vector2(1, 1), Vector2(1, -1)]:
			draw_line(s - q * 8.5, s + q * 8.5, Color(1, 1, 1, 0.92 * a), 3.5, true)
	if voa != -1 and voa_v.length() > 0.04:
		# o analógico só aparece debaixo do dedo
		draw_arc(voa_o, 60.0, 0.0, TAU, 56, Color(1, 1, 1, 0.20), 2.5, true)
		draw_circle(voa_o + voa_v * 60.0, 17.0, Color(1, 1, 1, 0.28))
	if aviso_t > 0.0:
		var f := get_theme_default_font()
		var w := f.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var o := Vector2((size.x - w) * 0.5, size.y - 40.0)
		var t := clampf(aviso_t * 2.0, 0.0, 1.0)
		draw_string_outline(f, o, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 7, Color(0.02, 0.03, 0.08, 0.8 * t))
		draw_string(f, o, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, t))
	if luz > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, luz))


# fotografa a tela limpa e guarda nas imagens do celular
func tira() -> void:
	if tirando:
		return
	tirando = true
	queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var onde := _guarda(im)
	luz = 0.9
	main.fx.sound("dodge", 2.0, -6.0)
	_avisa("Foto guardada em " + onde if onde != "" else "O celular não deixou guardar. Espere a tela limpar e use o print.", 3.5)
	viva = 3.5
	tirando = false


# cada Android libera uma pasta diferente: tenta da melhor para a pior e só diz que guardou depois de conferir o arquivo
func _guarda(im: Image) -> String:
	var t := Time.get_datetime_dict_from_system()
	var arq := "SuperWorld_%04d%02d%02d_%02d%02d%02d.jpg" % [t["year"], t["month"], t["day"], t["hour"], t["minute"], t["second"]]
	var dados := im.save_jpg_to_buffer(0.95)
	if dados.is_empty():
		return ""
	for q in [[OS.SYSTEM_DIR_PICTURES, "Imagens"], [OS.SYSTEM_DIR_DCIM, "Câmera"], [OS.SYSTEM_DIR_DOWNLOADS, "Downloads"], [OS.SYSTEM_DIR_DOCUMENTS, "Documentos"]]:
		var pasta := OS.get_system_dir(q[0])
		if pasta == "":
			continue
		var f := FileAccess.open(pasta.path_join(arq), FileAccess.WRITE)
		if f == null:
			continue
		f.store_buffer(dados)
		f.close()
		var l := FileAccess.open(pasta.path_join(arq), FileAccess.READ)
		if l != null and l.get_length() == dados.size():
			return q[1]
	return ""
