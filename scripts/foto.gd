extends Control
# MODO FOTO: a câmera sai das costas do herói. Um dedo gira, dois dedos aproximam e movem, e chega até a boca.
const C = preload("res://scripts/creator.gd")
const POSES := [["Natural", ""], ["Braços cruzados", "p/fold"], ["Mão na cintura", "p/hip"], ["Vitória", "p/vitoria"], ["Provocar", "p/provoca"], ["Acenar", "p/wave"], ["Rir", "p/ri"], ["Sentar", "p/senta"], ["Deitar", "p/deita"], ["Meditar", "p/medita"], ["Reverência", "p/reverencia"], ["Dançar", "Dance_Loop"]]
const CARAS := [["Natural", ""], ["Alegre", "happy"], ["Sorriso", "smile"], ["Concentrado", "focus"], ["Raiva", "rage"], ["Grito", "yell"], ["Susto", "wow"], ["Triste", "sad"], ["Dor", "dor"]]
var main
var on := false
var parado := false            # o tempo está congelado
var olhar := true              # ele olha para a câmera
var perto := 1                 # presa no corpo (0), no rosto (1) ou na boca (2)
var giro := 0.0                # em volta dele
var alto := 0.0
var dist := 1.0
var desvio := Vector2.ZERO     # quanto o quadro foi arrastado, em metros
var centro := Vector3.ZERO
var pose := 0
var cara := 0
var dedos := {}                # toque -> posição
var toque_t := 0
var toque_d := 0.0
var varios := false
var barra: VBoxContainer
var fim: VBoxContainer
var dica: Label
var nome: Label
var clarao: ColorRect
var b_olhar: Button
var b_para: Button
var tirando := false
var ultima := 0                # relógio de verdade: com o tempo parado o do jogo não anda


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	process_priority = 200      # depois de todo mundo: quem manda na câmera agora é ela
	barra = VBoxContainer.new()
	barra.position = Vector2(26, 26)
	barra.add_theme_constant_override("separation", 9)
	add_child(barra)
	for b in [["ROSTO", func(): _quadro(1)], ["BOCA", func(): _quadro(2)], ["CORPO", func(): _quadro(0)], ["POSE", _pose], ["CARA", _cara]]:
		barra.add_child(C.btn(b[0], Vector2(190, 58), b[1]))
	b_olhar = C.btn("", Vector2(190, 58), func():
		olhar = not olhar
		_nomes())
	barra.add_child(b_olhar)
	b_para = C.btn("", Vector2(190, 58), _congela)
	barra.add_child(b_para)
	fim = VBoxContainer.new()
	fim.add_theme_constant_override("separation", 14)
	add_child(fim)
	fim.anchor_left = 1.0
	fim.anchor_right = 1.0
	fim.anchor_top = 1.0
	fim.anchor_bottom = 1.0
	fim.grow_horizontal = GROW_DIRECTION_BEGIN
	fim.grow_vertical = GROW_DIRECTION_BEGIN
	fim.offset_right = -26
	fim.offset_bottom = -26
	fim.offset_left = -236
	fim.offset_top = -184
	fim.add_child(C.btn("SAIR", Vector2(210, 58), fecha))
	var t := C.btn("TIRAR FOTO", Vector2(210, 86), tira)
	t.add_theme_font_size_override("font_size", 25)
	for q in ["normal", "hover"]:
		t.add_theme_stylebox_override(q, C.style(Color(0.93, 0.43, 0.08)))
	fim.add_child(t)
	nome = _letra(22, Color(1.0, 0.85, 0.4))
	nome.position = Vector2(236, 34)
	dica = _letra(17, Color(0.92, 0.95, 1.0))
	dica.anchor_top = 1.0
	dica.anchor_bottom = 1.0
	dica.offset_left = 236
	dica.offset_top = -46
	dica.text = "Um dedo gira. Dois dedos dão zoom e movem. Um toque esconde os botões."
	clarao = ColorRect.new()
	clarao.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clarao.mouse_filter = MOUSE_FILTER_IGNORE
	clarao.color = Color(1, 1, 1, 0)
	add_child(clarao)


func _letra(px: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.add_theme_constant_override("outline_size", 7)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.1))
	l.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func abre() -> void:
	var p = main.player
	if on or p.dead or main.talking or main.corte.kind != "" or main.espaco.on or main.ceu.ride:
		main._msg("Agora não dá para fotografar", 1.4)
		return
	main._free_touch()
	for k in main.btn:
		main.btn[k] = false
	on = true
	visible = true
	barra.visible = true
	fim.visible = true
	dica.visible = true
	nome.text = ""
	pose = 0
	cara = 0
	dedos.clear()
	desvio = Vector2.ZERO
	# em briga ou em pleno voo o tempo para: a foto é daquele instante
	parado = false
	if _briga() or p.velocity.length() > 3.0 or p.falling or p.busy():
		_congela()
	giro = _frente() + 0.35
	_quadro(0 if parado else 1)
	ultima = Time.get_ticks_msec()
	_nomes()
	main.fx.sound("dodge", 1.4, -8.0)


func fecha() -> void:
	if not on:
		return
	on = false
	visible = false
	dedos.clear()
	Engine.time_scale = 1.0
	parado = false
	var p = main.player
	p.gaze = Vector3.INF
	if CARAS[cara][1] != "":
		p.act_feel = ""
	main.camera.near = 0.1
	main.camera.h_offset = 0.0
	main.camera.v_offset = 0.0
	main._aplica_nitidez()
	main.cam_focus = p.global_position + Vector3(0, 1.35, 0)
	main.fight_wait = maxf(main.fight_wait, 2.0)


func _briga() -> bool:
	return is_instance_valid(main.enemy) and not main.enemy.dead


func _congela() -> void:
	if parado and _briga():
		nome.text = "Em briga o tempo fica parado"
		return
	parado = not parado
	Engine.time_scale = 0.0 if parado else 1.0
	_nomes()


func _nomes() -> void:
	b_olhar.text = "OLHA PARA MIM" if olhar else "OLHAR LIVRE"
	b_para.text = "SOLTAR TEMPO" if parado else "PARAR TEMPO"


func _frente() -> float:
	var f: Vector3 = -main.player.global_transform.basis.z
	return atan2(f.x, f.z)


func _quadro(q: int) -> void:
	perto = q
	desvio = Vector2.ZERO
	alto = [0.05, 0.05, -0.06][q]
	dist = [3.6, 0.62, 0.29][q]
	if q > 0:
		giro = _frente() + (0.35 if q == 1 else 0.14)
	centro = _alvo()


func _solta() -> bool:
	if parado:
		if _briga():
			nome.text = "Em briga o tempo fica parado"
			return false
		_congela()
	return true


func _pose() -> void:
	if not _solta():
		return
	var p = main.player
	if not p.grounded or p.flying:
		nome.text = "Pose só com os pés no chão"
		return
	pose = (pose + 1) % POSES.size()
	nome.text = "Pose: " + POSES[pose][0]
	if POSES[pose][1] == "":
		p.gesto = ""
		p.depois = ""
		p.play("p/calm", 1.0, false, 0.35)
	else:
		p.gesture(POSES[pose][1])


func _cara() -> void:
	if not _solta():
		return
	cara = (cara + 1) % CARAS.size()
	nome.text = "Cara: " + CARAS[cara][0]
	if CARAS[cara][1] == "":
		main.player.act_feel = ""


# o ponto que fica no meio do quadro
func _alvo() -> Vector3:
	var p = main.player
	var s: float = p.model.scale.y
	if perto > 0:
		return p.bone_at("Head") + (p.skeleton.global_transform.basis * p.skeleton.get_bone_global_pose(p.skeleton.find_bone("Head")).basis).y.normalized() * (0.060 if perto == 1 else -0.036) * s
	return p.bone_at("pelvis") + Vector3(0, 0.02, 0)


func _process(_d: float) -> void:
	if not on:
		return
	var agora := Time.get_ticks_msec()
	var d := minf((agora - ultima) * 0.001, 0.1)
	ultima = agora
	clarao.color.a = maxf(0.0, clarao.color.a - d * 2.6)
	var p = main.player
	if p.dead or main.talking or main.corte.kind != "":
		fecha()
		return
	main.fight_wait = maxf(main.fight_wait, 3.0)
	if not parado and _briga():
		_congela()
	# outros efeitos mexem no relógio do jogo: aqui quem manda é o botão
	Engine.time_scale = 0.0 if parado else 1.0
	if CARAS[cara][1] != "":
		p.act_feel = CARAS[cara][1]
	var cam: Camera3D = main.camera
	p.gaze = cam.global_position if olhar else Vector3.INF
	if get_viewport().scaling_3d_scale < 0.99:
		get_viewport().scaling_3d_scale = 1.0        # a foto sai na nitidez inteira da tela, em qualquer gráfico
	centro = centro.lerp(_alvo(), 1.0 - exp(-(5.0 if perto > 0 else 9.0) * d)) if centro.distance_to(_alvo()) < 1.5 else _alvo()
	var a := giro
	var dir := Vector3(sin(a) * cos(alto), sin(alto), cos(a) * cos(alto))
	var lado := Vector3(cos(a), 0, -sin(a))
	var cima := dir.cross(lado).normalized()
	var alvo := centro + lado * desvio.x + cima * desvio.y
	var pos := alvo + dir * dist
	pos.y = maxf(pos.y, main.world.ground(pos.x, pos.z) + 0.10)
	cam.near = 0.03 if dist < 1.4 else 0.1
	cam.fov = lerpf(34.0, 50.0, smoothstep(1.0, 5.0, dist))
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	cam.global_position = pos
	main.olha(alvo, Vector3.UP)


func _em_botao(pos: Vector2) -> bool:
	if not barra.visible:
		return false
	for g in [barra, fim]:
		for b in g.get_children():
			if (b as Control).get_global_rect().grow(6.0).has_point(pos):
				return true
	return false


func _input(e: InputEvent) -> void:
	if not on or tirando:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if _em_botao(e.position):
				return
			if dedos.is_empty():
				toque_t = Time.get_ticks_msec()
				toque_d = 0.0
				varios = false
			dedos[e.index] = e.position
			varios = varios or dedos.size() > 1
		elif dedos.has(e.index):
			dedos.erase(e.index)
			if dedos.is_empty() and not varios and toque_d < 14.0 and Time.get_ticks_msec() - toque_t < 350:
				_mostra(not barra.visible)
	elif e is InputEventScreenDrag and dedos.has(e.index):
		if dedos.size() == 1:
			toque_d += e.relative.length()
			var k: float = main.ajustes.v["camera"]
			giro = wrapf(giro - e.relative.x * 0.0065 * k, -PI, PI)
			alto = clampf(alto + e.relative.y * 0.0050 * k, -1.35, 1.45)
			dedos[e.index] = e.position
		elif dedos.size() == 2:
			var antes: Array = dedos.values()
			dedos[e.index] = e.position
			var depois: Array = dedos.values()
			var d0: float = (antes[0] as Vector2).distance_to(antes[1])
			var d1: float = (depois[0] as Vector2).distance_to(depois[1])
			dist = clampf(dist * clampf(d0 / maxf(d1, 1.0), 0.8, 1.25), 0.17, 14.0)
			# o que está debaixo dos dedos anda junto com eles
			var m: Vector2 = ((depois[0] as Vector2) + depois[1] - antes[0] - antes[1]) * 0.5
			var metro: float = 2.0 * dist * tan(deg_to_rad(main.camera.fov) * 0.5) / get_viewport_rect().size.y
			desvio = (desvio + Vector2(-m.x, m.y) * metro).limit_length(4.0)


func _mostra(v: bool) -> void:
	barra.visible = v
	fim.visible = v
	dica.visible = v
	nome.visible = v


# fotografa sem os botões e guarda nas imagens do celular
func tira() -> void:
	if tirando:
		return
	tirando = true
	_mostra(false)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var onde := _guarda(im)
	clarao.color.a = 0.9
	main.fx.sound("dodge", 2.0, -6.0)
	_mostra(true)
	nome.text = "Foto guardada em " + onde if onde != "" else "O celular não deixou guardar. Toque na tela para esconder os botões e use o print."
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
			return "%s, com o nome %s" % [q[1], arq]
	return ""
