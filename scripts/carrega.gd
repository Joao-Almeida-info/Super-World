extends Node
# A tela de carregar: paisagens do próprio jogo passando devagar enquanto o mundo é montado por trás.
# O jogo mora em scenes/jogo.tscn; esta cena só o traz para dentro, um pedaço por quadro.
const FOTOS := [["lago", "O Lago da Cerejeira"], ["bambuzal", "O Bambuzal"], ["encosta", "Os Degraus de Arroz"], ["templo", "O Templo dos Cedros"], ["susuki", "As Colinas de Susuki"], ["alagado", "O Arrozal do Vale"], ["bordos", "A Serra dos Bordos"]]
const CADA := 2.8            # segundos de cada paisagem
const TROCA := 0.8
const PESADO := ["models/arvores/a0_0.res", "models/arvores/a2_0.res", "models/arvores/a5_0.res", "models/arvores/a1_0.res", "models/arvores/a0_1.res", "models/arvores/a2_1.res", "models/arvores/a5_1.res", "texturas/cascas.png", "texturas/chao.png", "texturas/obra.png", "texturas/vultos.png", "sky/nuvens.png", "sky/ruido3d.png", "models/passos.res"]
var jogo: Node
var capa := CanvasLayer.new()
var tela := Control.new()
var a := TextureRect.new()
var b := TextureRect.new()
var nome := Label.new()
var fio := ColorRect.new()
var i := 0
var era := 0
var t := 0.0
var fase := 0
var aberto := 0.0
var segue: Array = []        # quem está com o disco: mantém lido o que o jogo vai pedir
var mostra := 0.0


func _ready() -> void:
	capa.layer = 120
	add_child(capa)
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_STOP
	capa.add_child(tela)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.04, 0.06)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(fundo)
	for x in [a, b]:
		x.set_anchors_preset(Control.PRESET_FULL_RECT)
		x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		x.modulate.a = 0.0
		tela.add_child(x)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0, 0, 0, 0.62))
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
	tela.add_child(som)
	nome.add_theme_font_size_override("font_size", 30)
	nome.add_theme_color_override("font_color", Color(1, 1, 1, 0.94))
	nome.anchor_top = 1.0
	nome.anchor_bottom = 1.0
	nome.offset_left = 56
	nome.offset_top = -92
	nome.offset_bottom = -46
	nome.offset_right = 800
	tela.add_child(nome)
	fio.color = Color(1.0, 0.80, 0.84, 0.9)
	fio.anchor_top = 1.0
	fio.anchor_bottom = 1.0
	fio.offset_top = -5
	tela.add_child(fio)
	_poe(a, 0)
	nome.text = FOTOS[0][1]
	for q in PESADO:
		if ResourceLoader.exists("res://" + q):
			ResourceLoader.load_threaded_request("res://" + q)
			segue.append("res://" + q)


func _poe(x: TextureRect, k: int) -> void:
	var f := "res://filmes/%s.foto" % FOTOS[k][0]
	if FileAccess.file_exists(f):
		var im := Image.new()
		if im.load_webp_from_buffer(FileAccess.get_file_as_bytes(f)) == OK:
			x.texture = ImageTexture.create_from_image(im)


func _process(d: float) -> void:
	var ag := Time.get_ticks_msec()
	d = minf((ag - era) / 1000.0 if era > 0 else d, 0.45)            # uma peça pesada segura a imagem um instante; o relógio anda, sem dar salto grande
	era = ag
	t += d
	# cada paisagem se aproxima bem devagar; a próxima nasce por cima
	var s := get_viewport().get_visible_rect().size
	for x in [a, b]:
		x.pivot_offset = s * Vector2(0.55, 0.45)
	a.scale = Vector2.ONE * (1.03 + 0.012 * t)
	a.modulate.a = minf(1.0, a.modulate.a + d * 1.6)
	if t > CADA:
		if b.modulate.a <= 0.0:
			i = (i + 1) % FOTOS.size()
			_poe(b, i)
		var k := clampf((t - CADA) / TROCA, 0.001, 1.0)
		b.modulate.a = k * k * (3.0 - 2.0 * k)
		b.scale = Vector2.ONE * (1.03 + 0.012 * (t - CADA))
		nome.modulate.a = absf(k * 2.0 - 1.0)
		if k > 0.5:
			nome.text = FOTOS[i][1]
		if k >= 1.0:
			a.texture = b.texture
			b.modulate.a = 0.0
			t -= CADA
	_monta(d)
	fio.offset_right = s.x * mostra


func _monta(d: float) -> void:
	match fase:
		0:      # primeiro a imagem na tela, e o disco trabalhando sem travar nada
			mostra = lerpf(mostra, 0.18, 0.02)
			for q in segue:
				if ResourceLoader.load_threaded_get_status(q) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					if aberto < 6.0:
						aberto += d
						return
			if a.modulate.a < 1.0:
				return
			for k in segue.size():
				segue[k] = ResourceLoader.load_threaded_get(segue[k])
			fase = 1
			aberto = 0.0
		1:
			jogo = load("res://scenes/jogo.tscn").instantiate()
			jogo.devagar = true
			jogo.process_mode = Node.PROCESS_MODE_DISABLED
			fase = 2
			add_child(jogo)
		2:
			mostra = lerpf(mostra, 0.18 + 0.62 * jogo.feito, 0.15)
			if jogo.montado:
				jogo.process_mode = Node.PROCESS_MODE_INHERIT
				fase = 3
		3:      # o mapa em volta e as pinturas da placa, ainda com a paisagem na frente
			aberto += d
			var falta: int = jogo.elenco.falta()
			mostra = lerpf(mostra, 1.0 if falta == 0 else 0.92, 0.04)
			if falta > 0 and aberto < 5.0:
				jogo.elenco.adianta()
			elif jogo.world.missing() <= 0 or aberto > 7.0:
				fase = 4
				tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		4:
			mostra = 1.0
			tela.modulate.a -= minf(d, 0.1) * 1.8
			if tela.modulate.a <= 0.0:
				capa.queue_free()
				segue.clear()
				set_process(false)
