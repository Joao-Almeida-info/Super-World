extends Control
# Caixa de diálogo: toque para avançar; pode terminar com escolhas.
signal advanced
signal chosen(i: int)
var box: PanelContainer
var name_l: Label
var text_l
const Fala = preload("res://scripts/fala.gd")
var opts: VBoxContainer
var full := ""
var shown := 0.0
var speed := 55.0
var main
var who_now := ""        # "@" = protagonista, "" = locutor
var voice: AudioStreamPlayer
var queue: Array = []    # frases gravadas a tocar
var lips := ""
var tone_now := 1.0
var clock := 0.0
var full_t := 0.0         # há quanto tempo a frase está inteira na tela
var cut_short := false    # fala interrompida: a próxima entra por cima, sem toque
const Story = preload("res://scripts/story.gd")
const Bocas = preload("res://scripts/bocas.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.13, 0.93)
	sb.border_color = Color(1.0, 0.75, 0.25)
	sb.border_width_top = 4
	sb.set_content_margin_all(20)
	sb.set_corner_radius_all(12)
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	voice = AudioStreamPlayer.new()
	voice.bus = "Voz"
	add_child(voice)
	voice.finished.connect(_next_voice)
	box.anchor_left = 0.12
	box.anchor_right = 0.88
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_bottom = -22
	box.offset_top = -170
	box.grow_vertical = GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	name_l = Label.new()
	name_l.add_theme_font_size_override("font_size", 24)
	name_l.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	v.add_child(name_l)
	text_l = Fala.new()
	text_l.bleep.connect(func(): main.fx.sound("bipe", 1.0, -9.0))
	text_l.add_theme_font_size_override("font_size", 24)
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_l.custom_minimum_size.y = 72
	v.add_child(text_l)
	opts = VBoxContainer.new()
	opts.add_theme_constant_override("separation", 7)
	v.add_child(opts)


func _put(who: String, t: String) -> void:
	var tone := int(main.player.look.get("voice", 1))
	# "{moleque|moleca}": segue a voz do personagem criado
	t = t.replace("{nome}", main.creator.hero_name())
	while t.contains("{"):
		var i := t.find("{")
		var j := t.find("}", i)
		var two := t.substr(i + 1, j - i - 1).split("|")
		t = t.substr(0, i) + two[1 if tone == 2 else 0] + t.substr(j + 1)
	var ids: Array = Story.babble(who, t, tone)
	who_now = who
	queue.clear()
	voice.stop()
	tone_now = 1.0
	lips = ""
	if t.begins_with("@"):
		who = main.creator.hero_name()
		who_now = "@"
		t = t.substr(1)
		tone_now = 0.93 if tone == 0 else 1.0
	for id in ids:
		if Bocas.B.has(id):
			queue.append(id)
	for c in opts.get_children():
		c.queue_free()
	name_l.text = who
	name_l.visible = who != ""
	full = t.replace("*", "")
	text_l.set_line(t)
	shown = -0.28 * 30.0      # a câmera corta primeiro, a fala vem logo depois
	full_t = 0.0
	text_l.visible_ratio = 0.0
	visible = true
	clock = 0.0
	speed = 30.0
	if not queue.is_empty():
		var secs := 0.0
		for q in queue:
			secs += Bocas.B[q].length() / 50.0
		speed = maxf(t.length() / maxf(secs, 0.5), 16.0)
		_next_voice()


func _next_voice() -> void:
	lips = ""
	if queue.is_empty() or not visible:
		return
	var q: String = queue.pop_front()
	var f := "res://vozes/%s.ogg" % q
	if ResourceLoader.exists(f):
		lips = Bocas.B[q]
		voice.stream = load(f)
		voice.pitch_scale = tone_now * randf_range(0.975, 1.025)
		voice.play()


# boca neste instante: pela gravação; sem gravação, pelas letras que estão aparecendo
func lip() -> Vector2:
	if not visible:
		return Vector2(-1, 0)
	if voice.playing and lips != "":
		var at := voice.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		var i := clampi(int(at * 25.0), 0, lips.length() / 2 - 1)
		return Vector2(lips.unicode_at(i * 2) - 48, lips.unicode_at(i * 2 + 1) - 48) / 9.0
	if text_l.visible_ratio < 1.0 and full != "":
		var c := full[clampi(int(clock * 13.0), 0, full.length() - 1)].to_lower()
		if c in "aáàãâ":
			return Vector2(0.85, 0.5)
		if c in "oóôõuú":
			return Vector2(0.55, 0.05)
		if c in "eéêií":
			return Vector2(0.4, 0.95)
		return Vector2(0.0, 0.5) if c in "mbp .,!?" else Vector2(0.18, 0.5)
	return Vector2(-1, 0)


func _process(delta: float) -> void:
	clock += delta
	if not visible and voice.playing:
		voice.stop()
	if visible and text_l.visible_ratio < 1.0:
		shown += delta * speed
		text_l.visible_ratio = clampf(shown / maxf(1.0, full.length()), 0.0, 1.0)
	elif visible:
		full_t += delta
		# cortado no meio, mas com tempo de ler
		if cut_short and full_t > maxf(0.75, full.length() / 24.0):
			cut_short = false
			advanced.emit()


func say(who: String, lines: Array) -> void:
	for l in lines:
		if l.begins_with("%"):
			main.prop(l.substr(1), who)
			continue
		if l.begins_with("#"):
			# "#nome" corta para outra cena; "#" sozinho volta
			if l in ["#graca", "#silencio", "#ninar"]:
				# música boba entra, ou para seca na hora do tombo
				main.comic = l.substr(1)
			elif l in ["#some", "#volta", "#bebe"]:
				visible = false
				main.dash_gag(l)
				await get_tree().create_timer(0.85 if l == "#some" else 0.25).timeout
			elif l.begins_with("#fase"):
				# o tempo passa sem ninguém falar
				visible = false
				main.corte.phase(int(l.substr(5)))
				await get_tree().create_timer(main.corte.wait(int(l.substr(5))) + 0.6).timeout
			elif l == "#soco":
				visible = false
				await main.punch_gag()
			elif l == "#ataca":
				main.pounce = true
			elif l == "#":
				main.corte.stop()
			else:
				main.corte.start(l.substr(1))
			continue
		# "<gesto|reação>fala": o corpo de quem fala e o de quem ouve; mais de um gesto com "+"
		var tag := ""
		if l.begins_with("<"):
			tag = l.substr(1, l.find(">") - 1)
			l = l.substr(l.find(">") + 1)
		# "[Nome]fala" troca quem fala só nesta linha
		var by := who
		if l.begins_with("["):
			by = l.substr(1, l.find("]") - 1)
			l = l.substr(l.find("]") + 1)
		# "~" = sem fôlego, letra por letra
		var slow: bool = l.contains("~")
		_put(by, l.replace("~", ""))
		main.perform(by, l, tag)
		if slow:
			speed = 9.0
		cut_short = l.ends_with("-")
		await advanced
		main.focus = null
	main.clear_props()
	main.corte.stop()
	main.comic = ""
	visible = false


func ask(who: String, t: String, choices: Array) -> int:
	_put(who, t)
	text_l.visible_ratio = 1.0
	for i in choices.size():
		var b := Button.new()
		b.text = choices[i]
		b.custom_minimum_size = Vector2(0, 54)
		b.focus_mode = FOCUS_NONE
		b.add_theme_font_size_override("font_size", 21)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.2, 0.24, 0.42)
		s.set_corner_radius_all(9)
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.pressed.connect(func(): chosen.emit(i))
		opts.add_child(b)
	var r: int = await chosen
	for c in opts.get_children():
		c.queue_free()
	visible = false
	return r


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and opts.get_child_count() == 0:
		if text_l.visible_ratio < 1.0:
			text_l.visible_ratio = 1.0
			shown = 9999.0
			full_t = 0.0
		elif full_t > 0.35 and not cut_short:
			advanced.emit()
