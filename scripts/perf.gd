extends Control
# Contador de desempenho e teste automático de voo pelo mapa.

const SECONDS := 40.0
var main
var label: Label
var panel: PanelContainer
var text: Label
var running := false
var t := 0.0
var clock_us := 0
var times: Array = []
var waits := 0
var peak_mem := 0.0
var tick := 0.0
var recent: Array = []


# três tempos de verdade, na média: contas (o jogo pensando), envio (mandar desenhar) e placa (o que sobra: ela trabalhando)
class Inicio extends Node:
	var us := 0
	func _init() -> void:
		process_priority = -9999
		process_physics_priority = -9999
	func _physics_process(_d: float) -> void:
		if us == 0:
			us = Time.get_ticks_usec()
	func _process(_d: float) -> void:
		if us == 0:
			us = Time.get_ticks_usec()
var ini := Inicio.new()
var pre := 0
var soma := [0, 0, 0, 0]      # contas, envio, quadro inteiro, quantos
func _antes() -> void:
	pre = Time.get_ticks_usec()
	gasto = pre - ini.us if ini.us > 0 else 0
	if ini.us > 0:
		soma[0] += pre - ini.us
		main.lab.soma[0] += pre - ini.us
	ini.us = 0
# FÔLEGO (tools/folego): conta ao Android quanto cada quadro gastou, para ele não baixar a marcha do processador no meio do jogo.
# Só existe no APK que traz a peça, e só no Android 13 em diante. Sem ela, nada muda
var folego: Object = null
var folego_r := 0            # 1: o sistema aceitou
var folego_meta := 0.0
func _folego(us: int) -> void:
	if folego_meta != main.meta:
		folego_meta = main.meta
		if folego == null and ClassDB.class_exists("Folego"):
			folego = ClassDB.instantiate("Folego")
		if folego != null:
			# a metade do quadro é das contas; a outra metade é da placa
			folego_r = folego.call("comeca", int(1000000000.0 / main.meta * 0.55))
	if folego_r == 1:
		folego.call("gastou", us * 1000)


var gasto := 0
func _depois() -> void:
	if gasto > 0:
		_folego(gasto + Time.get_ticks_usec() - pre)
	soma[1] += Time.get_ticks_usec() - pre
	main.lab.soma[1] += Time.get_ticks_usec() - pre


func _ready() -> void:
	add_child(ini)
	RenderingServer.frame_pre_draw.connect(_antes)
	RenderingServer.frame_post_draw.connect(_depois)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	label = Label.new()
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	label.set_anchors_preset(PRESET_CENTER_BOTTOM)      # embaixo: no alto ele cobria os avisos
	label.offset_top = -30
	label.offset_bottom = -4
	label.offset_left = -620
	label.offset_right = 620
	panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.13, 0.95)
	sb.set_content_margin_all(24)
	sb.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	text = Label.new()
	text.add_theme_font_size_override("font_size", 22)
	v.add_child(text)
	var b := Button.new()
	b.text = "Fechar"
	b.custom_minimum_size = Vector2(200, 60)
	b.pressed.connect(func(): panel.visible = false)
	v.add_child(b)
	panel.add_child(v)
	panel.visible = false
	var mid := CenterContainer.new()
	mid.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(mid)
	mid.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mid.add_child(panel)


func start() -> void:
	running = true
	t = -3.0  # primeiros segundos não contam
	times.clear()
	waits = 0
	peak_mem = 0.0


func _process(_delta: float) -> void:
	var real := 1.0 / maxf(1.0, Engine.get_frames_per_second())
	# relógio de verdade: a câmera lenta do impacto não conta como travada
	var now := Time.get_ticks_usec()
	var dt := (now - clock_us) / 1000000.0 if clock_us > 0 else 0.016
	clock_us = now
	soma[2] += int(dt * 1000000.0)
	soma[3] += 1
	recent.append(dt)
	if recent.size() > 60:
		recent.pop_front()
	tick += dt
	if tick > 0.5:
		tick = 0.0
		var n := maxf(soma[3], 1.0) * 1000.0
		var c: float = soma[0] / n
		var e: float = soma[1] / n
		label.text = "%d FPS  |  pior %.0f ms  |  contas %.0f  envio %.0f  placa %.0f ms  |  nitidez %d%%  |  %d desenhos  %d mil  |  %d MB" % [roundi(1.0 / real), recent.max() * 1000.0, c, e, maxf(soma[2] / n - c - e, 0.0), roundi(main.nitidez * 100.0), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
		soma = [0, 0, 0, 0]
	if not running:
		return
	t += dt
	if t < 0.0:
		return
	times.append(dt)
	waits = maxi(waits, main.world.missing())
	peak_mem = maxf(peak_mem, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
	if t >= SECONDS:
		_finish()


func _finish() -> void:
	running = false
	var total := 0.0
	for x in times:
		total += x
	var avg := times.size() / total
	var s := times.duplicate()
	s.sort()
	var slow := 0.0
	var n := maxi(1, s.size() / 100)
	for i in n:
		slow += s[s.size() - 1 - i]
	var low := n / slow
	var verdict := "FOLGA: dá para aumentar detalhes e distância."
	if avg < 28.0 or low < 14.0:
		verdict = "PESADO: use gráficos no Baixo antes de crescer."
	elif avg < 50.0 or low < 24.0:
		verdict = "NO LIMITE: roda bem assim, sem aumentar detalhes."
	text.text = "RESULTADO DO TESTE\n\nMédia: %.0f FPS\n1%% piores: %.0f FPS\nPior quadro: %.0f ms\nMemória de vídeo: %.0f MB\nObjetos desenhados: %d\nTriângulos: %d mil\nGráficos: %s\n\n%s\n" % [avg, low, s[-1] * 1000.0, peak_mem, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, ["Baixo", "Médio", "Alto", "Anime"][main.gfx], verdict]
	panel.visible = true
	print(text.text)
	main.test_done()
