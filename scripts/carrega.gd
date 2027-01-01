extends Node
# A abertura: paisagens vivas do próprio jogo enquanto o mundo é montado por trás.
# O jogo mora em scenes/jogo.tscn; esta cena só o traz para dentro, um pedaço por quadro.
# O disco e os scripts vêm por outra linha; o que só pode ser feito aqui é feito em pedaços, e o relógio das
# paisagens espera em vez de pular quando um pedaço demora.
const CENAS := [
	{"f": "lagoa", "nome": "O Lago da Cerejeira", "cam": Vector2(0.034, 0.008), "zoom": Vector2(0.92, 0.84), "ceu": Vector2(0.050, 0.004), "vento": 0.011, "agua": Vector3(2.12, 0.01313, 1.0),
		"solta": {"n": 0, "forma": 0, "a": Color(1.0, 0.70, 0.80), "b": Color(0.96, 0.52, 0.66)}},
	{"f": "nuvens", "nome": "Acima das Nuvens", "cam": Vector2(-0.030, 0.012), "zoom": Vector2(0.92, 0.86), "corte": 1.0, "ceu": Vector2.ZERO, "voo": Vector3(0.742, 0.40, 0.20), "capa": 0.0085, "sol": Vector3(0.742, 0.27, 0.50),
		"bruma": Color(1.0, 0.84, 0.76, 0.42), "bruma_v": Vector2(-0.10, 0.035), "bruma_y": 0.84},
	{"f": "bambuzal", "nome": "O Bambuzal", "cam": Vector2(0.045, 0.008), "zoom": Vector2(0.94, 0.84), "ceu": Vector2(0.040, 0.0), "vento": 0.018, "tremor": 0.25, "raios": Color(1.0, 0.93, 0.62, 0.34), "bruma": Color(0.86, 0.92, 0.74, 0.20), "bruma_y": 0.55,
		"solta": {"n": 46, "forma": 1, "a": Color(0.72, 0.80, 0.26), "b": Color(0.46, 0.62, 0.16), "tam": 0.050, "rumo": Vector2(0.045, 0.085)}},
	{"f": "temploa", "nome": "O Templo dos Cedros", "cam": Vector2(-0.050, 0.008), "zoom": Vector2(0.90, 0.85), "ceu": Vector2(-0.055, 0.0), "vento": 0.013, "chama": 0.9, "bruma": Color(0.98, 0.78, 0.62, 0.36), "bruma_y": 0.56,
		"solta": {"n": 40, "forma": 2, "a": Color(1.0, 0.36, 0.10), "b": Color(0.86, 0.16, 0.06), "tam": 0.046, "rumo": Vector2(-0.055, 0.075)}},
	{"f": "susuki", "nome": "As Colinas de Susuki", "cam": Vector2(0.040, 0.008), "zoom": Vector2(0.92, 0.85), "ceu": Vector2(0.060, 0.0), "vento": 0.015, "bruma": Color(1.0, 0.76, 0.52, 0.22), "bruma_y": 0.50,
		"solta": {"n": 60, "forma": 3, "a": Color(1.0, 0.90, 0.72, 0.9), "b": Color(1.0, 0.80, 0.56, 0.8), "tam": 0.020, "rumo": Vector2(0.10, -0.018)}},
]
const DICAS := ["No terceiro golpe, segure o direcional: frente empurra, trás joga para o alto, lado gira.", "Disputa de força? Toque Atacar sem parar.", "Voando, puxe para trás para frear no ar.", "Abra o mapa e toque num lugar para marcar o destino.", "Segure o Ki para recuperar energia."]
const CADA := 5.2            # segundos de cada paisagem
const TROCA := 1.3
# o que o jogo pede ao disco enquanto se monta: chega antes, por outra linha, um de cada vez
const PESADO := ["scenes/jogo.tscn", "models/arvores/a0_0.res", "texturas/cascas.png", "texturas/chao.png", "texturas/obra.png", "texturas/vultos.png", "sky/nuvens.png", "sky/ruido3d.png", "sky/ruido3d_mini.png", "sky/ondas.png", "sky/espuma.png", "sky/respingo.png", "sky/tempo.png", "models/passos.res"]
const PASTAS := ["scripts", "shaders", "models/arvores", "models/anime", "texturas/anime", "models/roupas", "icons", "sounds"]
const FORA := ["scripts/boot.gd", "scripts/carrega.gd"]
const S_VIVA = preload("res://shaders/abertura.gdshader")
const S_SOLTA = preload("res://shaders/solta.gdshader")
var jogo: Node
var capa := CanvasLayer.new()
var tela := Control.new()
var lados: Array = []        # as duas paisagens que se revezam: {q, m, s, sm, k, t, pronta}
var vez := 0
var primeira := true
var texto := Control.new()
var nome := Label.new()
var dica := Label.new()
var fio := Panel.new()
var trilho := Panel.new()
var faz := Label.new()          # o que está acontecendo
var conta := Label.new()        # quantos por cento
var ruido: ImageTexture
var i := 0
var era := 0
var t := 0.0                 # tempo da paisagem da frente
var fase := 0
var aberto := 0.0
var fila: Array = []
var total := 1
var poses: Thread            # as poses do corpo são quase dois segundos de conta: feitas fora daqui
var pega: Array = []         # mantém lido o que o jogo vai pedir
var disco: Thread
var lidos := 0
var linha: Thread
var lido: Array = []
var mostra := 0.0
var veu := ColorRect.new()
var alvo := 0.0
var fps_jogo := 60


func _ready() -> void:
	get_viewport().disable_3d = true          # o mundo ainda está pela metade: não se desenha o que ninguém vê
	Engine.max_fps = 0                        # aqui a tela manda: 60, 90, 120 ou 144
	capa.layer = 120
	add_child(capa)
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_STOP
	capa.add_child(tela)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.04, 0.06)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(fundo)
	ruido = ImageTexture.create_from_image(_abre("ruido"))
	for n in 2:
		var q := ColorRect.new()
		q.set_anchors_preset(Control.PRESET_FULL_RECT)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = S_VIVA
		m.set_shader_parameter("ruido", ruido)
		q.material = m
		q.visible = false
		tela.add_child(q)
		var s := MultiMeshInstance2D.new()
		var sm := ShaderMaterial.new()
		sm.shader = S_SOLTA
		s.material = sm
		q.add_child(s)
		lados.append({"q": q, "m": m, "s": s, "sm": sm, "k": -1})
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0, 0, 0, 0.66))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	var som := TextureRect.new()
	som.texture = gt
	som.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	som.stretch_mode = TextureRect.STRETCH_SCALE
	som.anchor_top = 0.62
	som.anchor_right = 1.0
	som.anchor_bottom = 1.0
	som.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(som)
	texto.set_anchors_preset(Control.PRESET_FULL_RECT)
	texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(texto)
	for l in [[nome, 32, -128, -82, 0.96], [dica, 20, -78, -40, 0.80]]:
		l[0].add_theme_font_size_override("font_size", l[1])
		l[0].add_theme_color_override("font_color", Color(1, 1, 1, l[4]))
		l[0].add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l[0].add_theme_constant_override("shadow_offset_y", 2)
		l[0].anchor_top = 1.0
		l[0].anchor_bottom = 1.0
		l[0].anchor_right = 1.0
		l[0].offset_left = 56
		l[0].offset_right = -56
		l[0].offset_top = l[2]
		l[0].offset_bottom = l[3]
		texto.add_child(l[0])
	# a barrinha e a porcentagem: as mesmas para baixar e para abrir
	for q in [trilho, fio]:
		q.anchor_top = 1.0
		q.anchor_bottom = 1.0
		q.offset_left = 56
		q.offset_top = -26
		q.offset_bottom = -18
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tela.add_child(q)
	trilho.anchor_right = 1.0
	trilho.offset_right = -56
	for w in [[trilho, Color(1, 1, 1, 0.20)], [fio, Color(1.0, 0.80, 0.84, 0.95)]]:
		var b := StyleBoxFlat.new()
		b.bg_color = w[1]
		b.set_corner_radius_all(4)
		w[0].add_theme_stylebox_override("panel", b)
	for l in [[faz, 20, -56, 0.86], [conta, 34, -72, 1.0]]:
		l[0].add_theme_font_size_override("font_size", l[1])
		l[0].add_theme_color_override("font_color", Color(1, 1, 1, l[3]))
		l[0].add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l[0].add_theme_constant_override("shadow_offset_y", 2)
		l[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l[0].vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		l[0].anchor_left = 0.5
		l[0].anchor_right = 1.0
		l[0].anchor_top = 1.0
		l[0].anchor_bottom = 1.0
		l[0].offset_right = -56 if l[0] == conta else -146
		l[0].offset_top = l[2] - 24
		l[0].offset_bottom = -32 if l[0] == conta else -37
		tela.add_child(l[0])
	veu.color = Color(0.03, 0.04, 0.06, 0.0)
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(veu)
	# cada vez que o jogo abre, começa numa paisagem diferente
	var ja := FileAccess.get_file_as_string("user://abertura.txt")
	i = (ja.to_int() + 1) % CENAS.size() if ja.is_valid_int() else 0
	var gv := FileAccess.open("user://abertura.txt", FileAccess.WRITE)
	if gv:
		gv.store_string(str(i))
		gv.close()
	_veste(0, i, _fotos(i))
	lados[0].q.visible = true
	_escreve(i)
	_pede_foto((i + 1) % CENAS.size())
	await _atualiza()
	_comeca()


# daqui em diante o jogo é lido do disco. Só começa depois da atualização: o que já foi lido não se troca
func _comeca() -> void:
	faz.text = "Abrindo"
	fila = PESADO.duplicate()
	for p in PASTAS:
		for f in DirAccess.get_files_at("res://" + p):
			var a := String(f).trim_suffix(".import").trim_suffix(".remap").replace(".gdc", ".gd")
			if a.get_extension() in ["svg", "wav", "png", "gd", "gdshader", "res"] and not (p + "/" + a) in fila and not (p + "/" + a) in FORA:
				fila.append(p + "/" + a)
	total = fila.size()
	disco = Thread.new()
	disco.start(_le_tudo)


# ---------- ATUALIZAÇÃO, com a paisagem andando na frente
# Quem abre o APK (boot.gd, que só muda com APK novo) também sabe atualizar, mas numa tela parada. Somando CASA ao número guardado,
# ele entende que já está em dia e passa direto; quem compara de verdade é daqui.
const CASA := 100000
const PACK := "user://jogo.pck"
const TEMP := "user://baixando.pck"
const INFO := "user://atualizacao.json"
var http: HTTPRequest
var baixa := 0.0             # megas da atualização; 0: não está baixando
func _guarda(d: Dictionary) -> void:
	var g := FileAccess.open(INFO, FileAccess.WRITE)
	if g:
		g.store_string(JSON.stringify(d))


func _atualiza() -> void:
	if OS.has_feature("web") or not Engine.has_meta("sw_build") or not Engine.has_meta("sw_base"):
		return
	var tenho := int(Engine.get_meta("sw_build")) % CASA
	Engine.set_meta("sw_build", tenho)
	var eu = JSON.parse_string(FileAccess.get_file_as_string(INFO)) if FileAccess.file_exists(INFO) else null
	if eu is Dictionary and int(eu.get("build", 0)) % CASA == tenho and int(eu.build) < CASA:
		eu["build"] = tenho + CASA
		_guarda(eu)
	faz.text = "Procurando atualização"
	http = HTTPRequest.new()
	http.use_threads = true
	http.timeout = 5.0
	add_child(http)
	var r := await _pede("versao.json?t=%d" % int(Time.get_unix_time_from_system()), "")
	var la = JSON.parse_string(r.get_string_from_utf8()) if not r.is_empty() else null
	var ruim := int(eu.get("bad", 0)) % CASA if eu is Dictionary else 0
	if la is Dictionary and int(la.get("build", 0)) > tenho and int(la.build) != ruim and int(la.get("apk_min", 0)) <= int(ProjectSettings.get_setting("application/config/build", 0)):
		await _baixa(la)
	http.queue_free()
	http = null
	baixa = 0.0
	alvo = 0.0
	mostra = 0.0


func _baixa(la: Dictionary) -> void:
	var nova := str(la.get("name", ""))
	baixa = maxf(float(la.get("size", 0)) / 1048576.0, 0.1)
	http.timeout = 900.0
	http.download_chunk_size = 262144
	for vez_n in 2:
		await _pede("index.pck?b=%d&n=%d" % [int(la.build), vez_n], TEMP)
		if FileAccess.file_exists(TEMP):
			break
	if FileAccess.file_exists(TEMP):
		# conferir sessenta megas leva meio segundo: em outra linha, para a paisagem não parar
		faz.text = "Conferindo a versão " + nova
		var c := Thread.new()
		c.start(func() -> String: return FileAccess.get_sha256(TEMP))
		while c.is_alive():
			await get_tree().process_frame
		if c.wait_to_finish() == str(la.get("sha256", "")):
			while linha:             # ninguém pode estar lendo do jogo velho na hora da troca
				await get_tree().process_frame
			var para := ProjectSettings.globalize_path(PACK)
			if FileAccess.file_exists(PACK):
				DirAccess.remove_absolute(para)
			if DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP), para) == OK:
				_guarda({"build": int(la.build) + CASA, "name": nova, "tried": true, "ok": false})
				if ProjectSettings.load_resource_pack(PACK, true):
					Engine.set_meta("sw_version", nova)
					Engine.set_meta("sw_build", int(la.build))
					return
		if FileAccess.file_exists(TEMP):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))
	# não deu: abre a que já está aqui, e tenta de novo da próxima vez
	baixa = 0.0
	faz.text = "Não deu para baixar agora. Abrindo a versão que você já tem"
	await get_tree().create_timer(1.6).timeout


func _pede(caminho: String, arquivo: String) -> PackedByteArray:
	http.download_file = arquivo
	if http.request(str(Engine.get_meta("sw_base")) + caminho) != OK:
		return PackedByteArray()
	var res: Array = await http.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		if arquivo != "" and FileAccess.file_exists(arquivo):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))
		return PackedByteArray()
	return res[3]


static func _abre(n: String) -> Image:
	var im := Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://filmes/%s.foto" % n))
	return im


static func _fotos(k: int) -> Array:
	var f: String = CENAS[k].f
	var l := [_abre(f), _abre(f + "_f"), _abre(f + "_m")]
	if CENAS[k].has("capa"):
		l.append(_abre(f + "_c"))
	return l


# abrir uma imagem custa caro: outra linha abre a próxima paisagem com folga
func _pede_foto(k: int) -> void:
	lido = []
	linha = Thread.new()
	linha.start(_fotos.bind(k))


func _veste(l: int, k: int, fotos: Array) -> void:
	var c: Dictionary = CENAS[k]
	var x: Dictionary = lados[l]
	x.k = k
	var m: ShaderMaterial = x.m
	for n in fotos.size():
		m.set_shader_parameter(["cor", "fundo", "mapa", "pano"][n], ImageTexture.create_from_image(fotos[n]))
	m.set_shader_parameter("corte", c.get("corte", 0.62))
	for p in [["ceu", Vector2(0.05, 0.0)], ["voo", Vector3.ZERO], ["vento", 0.0], ["tremor", 1.0], ["capa", 0.0], ["agua", Vector3.ZERO], ["bruma_v", Vector2(0.02, 0.0)], ["bruma_y", 0.6], ["sol", Vector3.ZERO], ["chama", 0.0]]:
		m.set_shader_parameter(p[0], c.get(p[0], p[1]))
	for p in ["raios", "bruma"]:
		var q: Color = c.get(p, Color(0, 0, 0, 0))
		m.set_shader_parameter(p, Vector4(q.r, q.g, q.b, q.a))
	var s: MultiMeshInstance2D = x.s
	s.visible = c.has("solta")
	if not s.visible:
		return
	var o: Dictionary = c.solta
	var sm: ShaderMaterial = x.sm
	sm.set_shader_parameter("agua", c.get("agua", Vector3.ZERO))
	sm.set_shader_parameter("forma", o.forma)
	sm.set_shader_parameter("cor_a", o.a)
	sm.set_shader_parameter("cor_b", o.b)
	sm.set_shader_parameter("tam", o.get("tam", 0.03))
	sm.set_shader_parameter("rumo", o.get("rumo", Vector2.ZERO))
	var quais: Array = []
	if o.n == 0:                 # as da água têm lugar marcado, igual ao dos anéis
		for z in range(1, 10):
			for w in range(-7, 7):
				quais.append(Color(w, z, 0, 0))
	else:
		var r := RandomNumberGenerator.new()
		r.seed = 11 + k
		for n in o.n:
			quais.append(Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	mm.mesh = qm
	mm.instance_count = quais.size()
	for n in quais.size():
		mm.set_instance_transform_2d(n, Transform2D.IDENTITY)
		mm.set_instance_custom_data(n, quais[n])
	s.multimesh = mm


func _escreve(k: int) -> void:
	nome.text = CENAS[k].nome
	dica.text = DICAS[randi() % DICAS.size()]


func _pinta(l: int, tt: float, op: float) -> void:
	var x: Dictionary = lados[l]
	var c: Dictionary = CENAS[x.k]
	var s := get_viewport().get_visible_rect().size
	var asp := s.x / maxf(s.y, 1.0)
	var u := clampf(tt / (CADA + TROCA), 0.0, 1.0)
	var e := lerpf(u, u * u * (3.0 - 2.0 * u), 0.55)
	var z := lerpf(c.zoom.x, c.zoom.y, e)
	var cobre := Vector2(minf(asp / 2.2222, 1.0), minf(2.2222 / asp, 1.0)) * z
	var vista := Vector4(cobre.x, cobre.y, 0.0, (1.0 - cobre.y) * -0.10)
	var cam: Vector2 = c.cam * (e - 0.5) * 2.0
	var agora := 40.0 + tt
	for p in [x.m, x.sm]:
		p.set_shader_parameter("agora", agora)
		p.set_shader_parameter("vista", vista)
		p.set_shader_parameter("cam", cam)
		p.set_shader_parameter("opaco", op)
	x.sm.set_shader_parameter("tela", s)


func _process(d: float) -> void:
	if Engine.max_fps != 0:
		fps_jogo = Engine.max_fps
		Engine.max_fps = 0
	var ag := Time.get_ticks_usec()
	var real := (ag - era) / 1000000.0 if era > 0 else d
	era = ag
	d = minf(real, 0.034)          # um pedaço pesado segura a paisagem um instante; ela continua de onde parou, sem salto
	t += d
	if linha and not linha.is_alive():
		lido = linha.wait_to_finish()
		linha = null
		_veste(1 - vez, (i + 1) % CENAS.size(), lido)
	if fase == 5:
		_monta(minf(real, 0.45))
		return
	var op := 0.0
	if t > CADA and fase < 4 and lados[1 - vez].k == (i + 1) % CENAS.size():
		op = clampf((t - CADA) / TROCA, 0.001, 1.0)
	elif t > CADA and fase < 4:
		t = CADA                   # a próxima ainda está abrindo
	_pinta(vez, t, minf(1.0, t * 1.4) if primeira else 1.0)
	texto.modulate.a = minf(1.0, t * 1.6) if op == 0.0 else absf(op * 2.0 - 1.0)
	if op > 0.0:
		var o: Dictionary = lados[1 - vez]
		if not o.q.visible:
			tela.move_child(o.q, 2)
			o.q.visible = true
		_pinta(1 - vez, t - CADA, op)
		if op > 0.5 and nome.text != CENAS[o.k].nome:
			_escreve(o.k)
		if op >= 1.0:
			lados[vez].q.visible = false
			vez = 1 - vez
			primeira = false
			i = lados[vez].k
			t -= CADA
			_pede_foto((i + 1) % CENAS.size())
	_monta(minf(real, 0.45))
	if http and baixa > 0.0:
		var ja := http.get_downloaded_bytes() / 1048576.0
		if ja > 0.0 and faz.text.begins_with("Conferindo") == false:
			alvo = clampf(ja / baixa, 0.0, 1.0)
			faz.text = "Baixando a atualização   %d de %d MB" % [int(ja), ceili(baixa)]
	mostra = lerpf(mostra, alvo, 1.0 - exp(-d * (9.0 if baixa > 0.0 else 3.5)))
	fio.offset_right = 56.0 + maxf((get_viewport().get_visible_rect().size.x - 112.0) * mostra, 8.0)
	conta.text = "%d%%" % roundi(mostra * 100.0)
	conta.visible = disco != null or baixa > 0.0


func _monta(d: float) -> void:
	if disco == null and fase == 0:
		return                     # ainda vendo se há versão nova
	match fase:
		0:      # as outras linhas leem e calculam; aqui só se olha se acabou
			alvo = 0.70 * lidos / float(total)
			if lidos >= 1 and not poses:
				poses = Thread.new()
				poses.start(_poses)
			if disco.is_alive() or poses == null or poses.is_alive():
				return
			disco.wait_to_finish()
			poses.wait_to_finish()
			fase = 1
			aberto = 0.0
		1:
			jogo = load("res://scenes/jogo.tscn").instantiate()
			jogo.devagar = true
			jogo.process_mode = Node.PROCESS_MODE_DISABLED
			fase = 2
			add_child(jogo)
		2:
			alvo = 0.70 + 0.20 * jogo.feito
			if jogo.montado:
				jogo.process_mode = Node.PROCESS_MODE_INHERIT
				fase = 3
		3:      # o mapa em volta e as pinturas da placa, ainda com a paisagem na frente
			aberto += d
			var falta: int = jogo.elenco.falta()
			alvo = 1.0 if falta == 0 else 0.94
			if falta > 0 and aberto < 5.0:
				jogo.elenco.adianta()
			elif jogo.world.missing() <= 0 or aberto > 7.0:
				fase = 4
		4:      # escurece antes de o mundo ser desenhado pela primeira vez: é o trecho que engasga, e no escuro ninguém vê
			alvo = 1.0
			veu.color.a = minf(veu.color.a + minf(d, 0.034) * 2.2, 1.0)
			if veu.color.a >= 1.0:
				lados[vez].q.visible = false
				lados[1 - vez].q.visible = false
				get_viewport().disable_3d = false
				set_meta("n", 0)
				jogo.painel.aquece()
				fase = 5
		5:
			set_meta("n", int(get_meta("n")) + 1)
			if int(get_meta("n")) > 14:
				tela.modulate.a -= minf(d, 0.05) * 1.8
				if tela.modulate.a <= 0.0:
					if linha:
						linha.wait_to_finish()
						linha = null
					capa.queue_free()
					pega.clear()
					jogo._trava()
					_anota("ok", true)          # o mundo abriu inteiro: esta versão está boa
					fim = true
					set_process(false)


# Quem fecha ou troca de aplicativo enquanto carrega não derrubou nada: sem isto, a versão nova era tida por estragada
# e o jogo voltava para a antiga. Queda de verdade não avisa ninguém, e continua valendo como queda.
func _notification(o: int) -> void:
	if o in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		_anota("tried", false)


func _anota(k: String, v: bool) -> void:
	if fim or not Engine.has_meta("sw_build") or not FileAccess.file_exists(INFO):
		return
	var u = JSON.parse_string(FileAccess.get_file_as_string(INFO))
	if u is Dictionary and u.has("build"):
		u[k] = v
		var f := FileAccess.open(INFO, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(u))


var fim := false
func _le_tudo() -> void:
	for q in fila:
		if ResourceLoader.exists("res://" + q):
			pega.append(load("res://" + q))
		lidos += 1


static func _poses() -> void:
	var f = load("res://scripts/fighter.gd")
	var m: Node = f.BODY.instantiate()
	f.Poses.library(m.find_children("*", "Skeleton3D", true, false)[0])
	m.free()
