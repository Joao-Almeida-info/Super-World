extends Node3D
# Cena dublada: planos, foco, luz, rosto, boca e corpo numa linha do tempo só. Sem caixa de texto.
# Lado A em -X, lado B em +X; a câmera fica sempre em +Z (não cruza a linha do olhar).
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
const Manpu = preload("res://scripts/manpu.gd")
var raios := 0.0
var sub_t := 0.0
var sub_fala := 0.0
var branco := 0.0
var tinta_t := 0.0
var branco_v := 5.0
var tranco := 0.0
var anda: Array = []
var pele: Array = []
signal fim
var main
var on := false
var t := 0.0
var R: Dictionary = {}       # roteiro
var bocas: Dictionary = {}
var A := {}                  # atores: "j", "i"
var st := {}                 # estado de cada um: rosto agora, cabeça agora, olhar
var said: Array = []         # [ator, id, começo]
var done := {}
var shot := -1
var cam: Camera3D
var tela: MeshInstance3D
var lente := ShaderMaterial.new()
var bars: Array = []
var foco := 1.0
var anc := {}                # âncoras amaciadas: a lente não treme com a cabeça
var fills: Array = []
var bits: Array = []
var hidden: Array = []
var hora0 := 0.4
var vento0 := 0.0
var pular: Label
var alto := {}        # quem está em cima de alguma coisa
var maos := {}
var toque := -1.0             # há quanto tempo o dedo está segurando para pular
var layer: CanvasLayer
var sub: RichTextLabel              # legenda, só para quem pediu

# pálpebra E e D, aperto, sobrancelha: altura, raiva, uma só; boca: largura, sorriso, abertura, torta; dente, corado
const CARA := {
	"neutro": [1.0, 1.0, 0.10, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"culpa": [0.92, 0.92, 0.20, 0.55, -0.62, 0.0, 0.94, -0.22, 0.0, 0.25, 0.0, 0.0],
	"amarelo": [1.05, 1.02, 0.30, 0.62, -0.50, 0.0, 1.16, 0.40, 0.10, 0.35, 0.0, 0.0],
	"terno": [0.74, 0.74, 0.35, 0.36, -0.46, 0.0, 0.98, 0.14, 0.0, 0.0, 0.0, 0.0],
	"engole": [1.08, 1.08, 0.0, 0.50, -0.55, 0.0, 0.88, -0.30, 0.0, 0.0, 0.0, 0.0],
	"indignado": [1.12, 1.10, 0.0, 0.70, 0.26, 0.15, 1.05, -0.15, 0.06, 0.0, 0.0, 0.0],
	"esperanca": [1.04, 1.04, 0.28, 0.62, -0.28, 0.0, 1.14, 0.62, 0.08, 0.0, 0.0, 0.0],
	"conta": [0.96, 0.78, 0.30, 0.22, 0.22, 0.65, 0.86, -0.10, 0.05, 0.45, 0.0, 0.0],
	"alivio": [0.88, 0.88, 0.55, 0.75, -0.30, 0.0, 1.22, 0.95, 0.30, 0.0, 0.0, 0.0],
	"seca": [0.78, 0.78, 0.18, -0.12, 0.10, 0.0, 0.94, -0.14, 0.0, 0.0, 0.0, 0.0],
	"desconfia": [0.70, 0.60, 0.40, -0.10, 0.20, 0.80, 0.92, -0.18, 0.0, 0.30, 0.0, 0.0],
	"le": [0.62, 0.62, 0.10, 0.10, 0.05, 0.0, 0.94, -0.10, 0.0, 0.0, 0.0, 0.0],
	# caras de anime: passam do ponto de propósito
	"susto": [1.32, 1.32, 0.0, 1.0, -0.20, 0.0, 0.70, -0.40, 0.30, 0.0, 0.0, 0.0],
	"berro": [1.30, 1.24, 0.0, 0.95, 0.75, 0.0, 1.30, -0.10, 0.30, 0.0, 0.0, 0.0],
	"pidao": [1.12, 1.12, 0.42, 0.95, -1.00, 0.0, 0.84, 0.42, 0.0, 0.0, 0.0, 0.0],
	"morta": [0.62, 0.62, 0.0, -0.10, 0.0, 0.0, 0.80, 0.0, 0.0, 0.0, 0.0, 0.0],
	"furia": [0.84, 0.80, 0.35, -0.55, 1.10, 0.0, 1.05, -0.55, 0.0, 0.0, 0.0, 0.0],
	"arco": [0.02, 0.02, 0.30, 1.0, -0.35, 0.0, 1.28, 1.00, 0.45, 0.0, 0.0, 0.0],
	# drama: nada passa do ponto
	"dor": [0.62, 0.66, 0.75, 0.10, 0.10, 0.0, 1.16, -0.35, 0.16, 0.0, 0.0, 0.0],
	"aperta": [0.10, 0.10, 0.90, -0.30, 0.30, 0.0, 1.20, -0.40, 0.14, 0.0, 0.0, 0.0],
	"forca": [0.80, 0.76, 0.60, -0.40, 0.90, 0.0, 1.22, -0.45, 0.20, 0.0, 0.0, 0.0],
	"entende": [1.16, 1.16, 0.0, 0.62, -0.55, 0.0, 0.88, -0.22, 0.14, 0.0, 0.0, 0.0],
	"medo": [1.18, 1.18, 0.0, 0.80, -0.60, 0.0, 1.05, -0.40, 0.10, 0.0, 0.0, 0.0],
	"chora": [0.46, 0.46, 0.80, 0.52, -0.95, 0.0, 1.14, -0.62, 0.14, 0.0, 0.0, 0.0],
	"desespero": [0.86, 0.86, 0.45, 0.78, -1.00, 0.0, 1.12, -0.60, 0.18, 0.0, 0.0, 0.0],
	"raiva": [0.98, 0.94, 0.25, -0.35, 1.05, 0.0, 1.16, -0.45, 0.16, 0.0, 0.0, 0.0],
	"adeus": [0.94, 0.94, 0.34, 0.55, -0.75, 0.0, 1.22, 0.92, 0.10, 0.0, 0.0, 0.0],
	"morto": [0.0, 0.0, 0.0, 0.06, -0.10, 0.0, 1.02, 0.20, 0.03, 0.0, 0.0, 0.0],
	"urro": [0.74, 0.74, 0.60, 0.95, -1.10, 0.0, 1.20, -0.60, 0.95, 0.0, 0.0, 0.0],
	# frio: ele nunca demonstra nada
	"frio": [0.74, 0.74, 0.12, -0.10, 0.06, 0.0, 0.94, -0.06, 0.0, 0.0, 0.0, 0.0],
	# anjo caído: o olhar pesa por baixo da sobrancelha, a boca meio aberta, sem força
	"anjo": [0.66, 0.66, 0.10, -0.42, 0.46, 0.0, 0.92, -0.16, 0.10, 0.0, 0.0, 0.0],
	"deboche": [0.62, 0.70, 0.25, 0.10, 0.10, 0.55, 1.06, 0.42, 0.0, 0.16, 0.0, 0.0],
	"cansada": [0.50, 0.50, 0.10, 0.22, -0.20, 0.0, 0.92, -0.32, 0.0, 0.0, 0.0, 0.0],
}


# sem gravação ainda: a boca se vira com as letras da fala
func _chute(s: String, estica := 1.0) -> Dictionary:
	var v: Array = []
	for c in s.to_lower():
		var q := [0, 50, 0, 0, 0, 0, 0]
		var n := 4
		if c in "aáãâà": q = [85, 55, 0, 0, 0, 0, 85]; n = 6
		elif c in "eéê": q = [52, 78, 0, 0, 0, 0, 75]; n = 5
		elif c in "ií": q = [28, 95, 0, 0, 0, 0, 65]; n = 5
		elif c in "oóôõ": q = [60, 18, 0, 0, 0, 0, 75]; n = 6
		elif c in "uú": q = [32, 5, 0, 0, 0, 0, 65]; n = 5
		elif c in "mbp": q = [0, 50, 99, 0, 0, 0, 25]
		elif c in "fv": q = [12, 55, 0, 99, 0, 0, 25]
		elif c in "ltdnr": q = [24, 55, 0, 0, 80, 0, 35]; n = 3
		elif c in "szxçj": q = [14, 72, 0, 0, 0, 80, 35]
		elif c in "!?.\n": q = [0, 50, 0, 0, 0, 0, 0]; n = 16
		elif c == " ": n = 1
		if q[0] > 45:
			n = int(n * estica)
		for i in n:
			v.append_array(q)
	# amacia: a boca desliza de um som para o outro
	var w := v.duplicate()
	var m := v.size() / 7
	for i in m:
		for q in 7:
			var a := 0.0
			for d in range(-3, 4):
				a += float(v[clampi(i + d, 0, m - 1) * 7 + q])
			w[i * 7 + q] = a / 7.0
	return {"fps": 60.0, "v": w, "dur": m / 60.0}


const RUGA := {"urro": 1.0, "berro": 0.8, "raiva": 0.85, "furia": 0.7, "forca": 0.8, "aperta": 0.9, "dor": 0.55, "chora": 0.7, "desespero": 0.45}


func _ready() -> void:
	process_priority = 900      # depois de todo mundo


func roda(r: Dictionary, at: Vector3, yaw: float) -> void:
	R = r
	bocas = JSON.parse_string(FileAccess.get_file_as_string(r["boca"])) if r["boca"] != "" and FileAccess.file_exists(r["boca"]) else {}
	for id in r["texto"]:
		if not bocas.has(id):
			bocas[id] = _chute(r["texto"][id], r.get("segura", {}).get(id, 1.0))
	seed(7)
	if r.has("palco"):
		# o palco fica por cima do relevo inteiro, nunca atravessado por ele
		for x in range(-15, 16, 3):
			for z in range(-7, 20, 3):
				var q := at + Basis(Vector3.UP, yaw) * Vector3(x, 0, z)
				at.y = maxf(at.y, main.world.ground(q.x, q.z) + 0.10)
	at.y += r.get("sobe", 0.0)      # interior: longe do poço e das casas da vila de verdade
	global_position = at
	rotation.y = yaw
	t = 0.0
	shot = -1
	done = {}
	said = []
	for k in r["gente"]:
		var g: Array = r["gente"][k]
		var a = Ator.new()
		add_child(a)
		a.build_body()
		var base: Dictionary = Look.DEFAULTS[g[0].get("race", "Humano")].duplicate()
		base.merge(g[0], true)
		a.apply_look(base)
		a.grounded = not r.get("palco", false)
		a.position = g[1]
		a.rotation.y = g[2]
		a.play("g/calm", 0.62, true, 0.0)
		a.still_head = 0.88
		a.anim.seek(g[3], true)
		A[k] = a
		st[k] = {"cara": CARA["neutro"].duplicate(), "quer": CARA["neutro"], "vel": 6.0, "cab": Vector3.ZERO, "cabq": Vector3.ZERO, "olha": "", "voz": AudioStreamPlayer.new(), "env": 0.0, "bate": 0.0, "iris": 1.0, "vida": 1.0, "pavor": 0.0, "corado": 0.0, "arco": 0.0, "alvo": {"iris": 1.0, "vida": 1.0, "pavor": 0.0, "corado": 0.0, "arco": 0.0}, "sinal": Manpu.new(), "estalo": 9.0}
		a.face_node.get_parent().add_child(st[k]["sinal"])
		st[k]["voz"].bus = "Voz"
		add_child(st[k]["voz"])
	cam = Camera3D.new()
	cam.near = 0.04
	cam.far = 15000.0
	add_child(cam)
	lente.shader = load("res://shaders/cine.gdshader")
	lente.render_priority = 127
	tela = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	tela.mesh = q
	tela.material_override = lente
	tela.extra_cull_margin = 16000.0
	tela.position.z = -1.0
	cam.add_child(tela)
	hora0 = main.world.clock
	vento0 = main.fx.loops["suga"].volume_db
	lente.set_shader_parameter("amostras", [8, 12, 26][clampi(main.gfx, 0, 2)])
	layer = CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
		layer.add_child(b)
		bars.append(b)
	sub = RichTextLabel.new()
	sub.bbcode_enabled = true
	sub.scroll_active = false
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.add_theme_font_size_override("normal_font_size", 27)
	sub.add_theme_font_size_override("italics_font_size", 27)
	sub.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	sub.add_theme_constant_override("outline_size", 9)
	sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sub.offset_top = -118
	sub.offset_bottom = -30
	layer.add_child(sub)
	pular = Label.new()
	pular.text = "Segure para pular"
	pular.add_theme_font_size_override("font_size", 20)
	pular.add_theme_color_override("font_outline_color", Color.BLACK)
	pular.add_theme_constant_override("outline_size", 6)
	pular.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pular.position += Vector2(-230, 14)
	pular.modulate.a = 0.0
	layer.add_child(pular)
	for i in 2:
		var l := OmniLight3D.new()
		l.add_to_group("lampada")
		l.omni_range = 5.5
		l.omni_attenuation = 0.8
		add_child(l)
		fills.append(l)
	for c in [main.player, main.hud, main.marker, main.vida]:
		if c.visible:
			hidden.append(c)
			c.visible = false
	if r.has("monta"):
		r["monta"].call(self)
	main.fx.lugar(r.get("fundo", {}))
	main.fx.caverna(r.get("eco", 0.0))
	on = true


func _input(ev: InputEvent) -> void:
	if not on:
		return
	if ev is InputEventScreenTouch or ev is InputEventMouseButton or ev is InputEventJoypadButton:
		if espera_i >= 0 or parando:
			segurando = ev.pressed
			if ev.pressed and not _e_de_segurar():
				_aperta()
			toque = -1.0          # com o botão na tela, segurar não pula a cena
			get_viewport().set_input_as_handled()
			return
		elif not ev.pressed and toque >= 0.0 and toque < 0.35:
			_adianta()
		toque = 0.0 if ev.pressed else -1.0
	get_viewport().set_input_as_handled()


# gente da vila que está no caminho some enquanto a cena passa, inclusive quem chega depois que ela começou
var sumiu: Array = []
var limpa := 4.0
var quem := ""
var varre := 0.0

func esvazia(at: Vector3) -> void:
	for c in main.places.find_children("*", "CharacterBody3D", true, false):
		if "who" in c and c.process_mode != Node.PROCESS_MODE_DISABLED and (c.who == quem or c.global_position.distance_to(at) < limpa):
			sumiu.append([c, c.visible])
			c.visible = false
			c.process_mode = Node.PROCESS_MODE_DISABLED


func volta_gente() -> void:
	for c in sumiu:
		if is_instance_valid(c[0]):
			c[0].visible = c[1]
			c[0].process_mode = Node.PROCESS_MODE_INHERIT
	sumiu.clear()


# ---------- a cena que se joga com um botão só ----------
# R["botoes"]: [tempo, "bate"] o relógio espera o toque; [tempo, "para"] só anda quando a pessoa para de apertar
var espera_i := -1
var parando := false
var quieto := 0.0
var teimou := 0
var feitos := {}
var botao: Control
var bot_pulso := 0.0
var trava := 0.0          # o golpe segura a imagem: ninguém se mexe

var segurando := false
var aperto := 0.0         # quanto já aguentou, 0 a 1

func _e_de_segurar() -> bool:
	return espera_i >= 0 and R["botoes"][espera_i][1] == "segura"


func _aperta() -> void:
	bot_pulso = 1.0
	main.ajustes.buzz(28)
	if parando:
		quieto = 0.0
		teimou += 1
		if R.has("teima"):
			R["teima"].call(self, teimou)
		return
	feitos[espera_i] = true
	espera_i = -1


func _para_em() -> float:
	for b in R["botoes"]:
		if b[1] == "para":
			return b[0]
	return 0.0


func _botao(delta: float) -> void:
	bot_pulso = maxf(0.0, bot_pulso - delta * 4.0)
	var quer: bool = espera_i >= 0 or parando
	if botao == null:
		if not quer:
			return
		botao = Control.new()
		botao.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		botao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		botao.position += Vector2(-150, -150)
		botao.modulate.a = 0.0
		botao.draw.connect(_desenha_botao)
		layer.add_child(botao)
	botao.modulate.a = move_toward(botao.modulate.a, 1.0 if quer else 0.25 * float(espera_i < 0 and not feitos.is_empty() and feitos.size() < R["botoes"].size()), delta * 5.0)
	botao.queue_redraw()


func _desenha_botao() -> void:
	# o mesmo punho do botão de atacar, batendo como um coração
	var bate := 0.5 + 0.5 * sin(t * 0.0 + Time.get_ticks_msec() * 0.0065)
	var raio := 62.0 + 5.0 * bate - 12.0 * bot_pulso
	var c := Color(0.95, 0.30, 0.20)
	if parando:
		c = c.lerp(Color(0.62, 0.62, 0.66), clampf(quieto / 2.4, 0.0, 1.0))
	botao.draw_circle(Vector2.ZERO, raio, Color(0.05, 0.03, 0.05, 0.62))
	botao.draw_arc(Vector2.ZERO, raio, 0.0, TAU, 48, c, 5.0, true)
	if espera_i >= 0:
		botao.draw_arc(Vector2.ZERO, raio + 10.0 + 16.0 * bate, 0.0, TAU, 48, Color(c, 0.5 * (1.0 - bate)), 3.0, true)
	if _e_de_segurar():
		botao.draw_arc(Vector2.ZERO, raio + 12.0, -PI * 0.5, -PI * 0.5 + TAU * aperto, 64, Color(1.0, 0.93, 0.85), 9.0, true)
		var fo := ThemeDB.fallback_font
		var tx := "AGUENTAR"
		var lg := fo.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		botao.draw_string_outline(fo, Vector2(-lg * 0.5, -raio - 30.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0, 0, 0, 0.9))
		botao.draw_string(fo, Vector2(-lg * 0.5, -raio - 30.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1))
	var ic: Texture2D = punho
	if ic:
		botao.draw_texture_rect(ic, Rect2(-raio * 0.95, -raio * 0.95, raio * 1.9, raio * 1.9), false, Color(1, 1, 1, 0.95))

var punho: Texture2D


# farpas de madeira quando o pau quebra
func _farpas(at: Vector3, dir: Vector3) -> void:
	for i in 16:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(randf_range(0.008, 0.024), randf_range(0.05, 0.20), randf_range(0.006, 0.018))
		m.mesh = b
		var k := StandardMaterial3D.new()
		k.albedo_color = Color(0.60, 0.43, 0.26).darkened(randf() * 0.35)
		k.roughness = 1.0
		m.material_override = k
		add_child(m)
		m.global_position = at + Vector3(randf_range(-0.1, 0.1), randf_range(-0.12, 0.12), randf_range(-0.1, 0.1))
		m.rotation = Vector3(randf(), randf(), randf()) * TAU
		bits.append([m, global_transform.basis * (dir * randf_range(0.6, 3.2) + Vector3(randf_range(-1.3, 1.3), randf_range(0.5, 3.0), randf_range(-1.0, 1.6))), Vector3(randf(), randf(), randf()) * 16.0, 0])


# um toque passa para a próxima fala; segurar pula a cena
func _adianta() -> void:
	for m in R.get("marcos", []):
		if m > t + 0.05:
			t = m
			return


func acaba() -> void:
	on = false
	main.fx.lugar({})
	main.fx.caverna(0.0)
	main.fx.loop_sound("suga", false)
	main.fx.loops["suga"].volume_db = vento0
	main.world.clock = hora0
	main.comic = ""
	for c in get_children():
		c.queue_free()
	for c in hidden:
		c.visible = true
	hidden.clear()
	for k in A:
		A[k].guia = null
	S = null
	S_ordem = []
	A.clear()
	main.camera.make_current()
	fim.emit()


func head(k: String) -> Vector3:
	var a = A[k]
	return to_local(a.bone_at("Head")) + Vector3(0, 0.075, 0.0) * a.model.scale.y


func point(n: String) -> Vector3:
	if A.has(n):
		return anc.get(n, head(n))
	if n.length() == 2 and A.has(n[0]) and n[1] in "ud":
		# mão esquerda (u) ou direita (d) de alguém
		return to_local(A[n[0]].bone_at("hand_l" if n[1] == "u" else "hand_r"))
	if n.length() == 2 and n[1] == "b" and n != "cb" and A.has(n[0]):
		return to_local(A[n[0]].bone_at("spine_02"))      # a barriga
	if n.length() == 2 and n[0] == "c" and A.has(n[1]):
		var a = A[n.substr(1)]
		return to_local(a.carry.global_position) if is_instance_valid(a.carry) else head(n.substr(1)) + Vector3(0, -0.5, 0.0)
	return Vector3.ZERO


func _process(delta: float) -> void:
	if not on:
		return
	if trava > 0.0:
		# a pancada segura tudo por um instante
		trava -= delta
		for k in A:
			A[k].anim.speed_scale = 0.0
		if trava <= 0.0:
			for k in A:
				A[k].anim.speed_scale = 0.0 if st[k].get("congela", false) else 1.0
	else:
		t += delta
	if R.has("botoes"):
		if punho == null:
			punho = load("res://icons/atk.svg")
		if espera_i < 0 and not parando:
			for i in R["botoes"].size():
				if not feitos.has(i) and t >= R["botoes"][i][0]:
					if R["botoes"][i][1] == "para":
						parando = true
						quieto = 0.0
						feitos[i] = true
					else:
						espera_i = i
					break
		if _e_de_segurar():
			t = R["botoes"][espera_i][0]
			aperto = clampf(aperto + (delta / float(R["botoes"][espera_i][2]) if segurando else -delta * 0.30), 0.0, 1.0)
			tranco = maxf(tranco, 0.10 + 0.42 * aperto * aperto if segurando else 0.0)
			if segurando and randf() < delta * 5.0:
				main.ajustes.buzz(int(12 + 40 * aperto))
			if aperto >= 1.0:
				feitos[espera_i] = true
				espera_i = -1
				segurando = false
		elif espera_i >= 0:
			t = R["botoes"][espera_i][0]
		elif parando:
			quieto += delta
			t = minf(t, _para_em() + 0.0)
			if quieto > 2.6 or teimou >= 9:
				parando = false
				t = _para_em() + 0.01
		_botao(delta)
	sub_t -= delta
	varre -= delta
	if varre < 0.0 and limpa > 4.0:
		varre = 0.4
		esvazia(global_position)
	if R.has("hora"):
		main.world.clock = R["hora"]
	if toque >= 0.0:
		toque += delta
		pular.modulate.a = minf(1.0, toque * 5.0)
		pular.text = "Segure para pular" + ".".repeat(int(toque * 3.0))
		if toque > 1.3:
			acaba()
			return
	else:
		pular.modulate.a = maxf(0.0, pular.modulate.a - delta * 1.2)
	if sub_t <= 0.0 and sub:
		sub.text = ""
	_luz()
	# acontecimentos
	for i in R["fatos"].size():
		var e: Array = R["fatos"][i]
		if t >= e[0] and not done.has(i):
			done[i] = true
			_fato(e)
	for m in anda.duplicate():
		# [ator, de, até, começo, duração]
		var u := clampf((t - m[3]) / m[4], 0.0, 1.0)
		if m[5]:
			u = u * u * (3.0 - 2.0 * u)
		if m[2] is Vector3:
			A[m[0]].position = (m[1] as Vector3).lerp(m[2], u)
		else:
			A[m[0]].rotation.y = lerp_angle(m[1], m[2], u)
		if u >= 1.0:
			anda.erase(m)
	for m in pele.duplicate():
		var u := clampf((t - m[4]) / m[5], 0.0, 1.0)
		A[m[0]].face_mat.set_shader_parameter(m[1], lerpf(m[2], m[3], u))
		if u >= 1.0:
			pele.erase(m)
	if R.has("quadro"):
		R["quadro"].call(self, delta)
	if R.get("pisa", false):
		# cena no chão de verdade: cada um pisa na altura do terreno onde está
		for k in A:
			var g: Vector3 = A[k].global_position
			A[k].global_position.y = main.world.ground(g.x, g.z) + alto.get(k, 0.0)
	for k in A:
		_pessoa(k, delta)
	if S != null:
		# dois corpos presos um no outro: primeiro quem apanha, depois quem bate, no mesmo quadro
		if trava <= 0.0:
			S.passo(delta)
		for k in S_ordem:
			A[k]._body_layers()
			A[k]._soft(delta)      # cara, olhos, cabelo, cauda e pano vão atrás do corpo guiado
	_camera(delta)
	if t > R["dura"]:
		acaba()


func _fato(e: Array) -> void:
	var a = A.get(e[1])
	match e[2]:
		"fala":
			var s: Dictionary = st[e[1]]
			if ResourceLoader.exists("res://filmes/%s.ogg" % e[3]):
				s["voz"].stream = load("res://filmes/%s.ogg" % e[3])
				s["voz"].volume_db = e[4] if e.size() > 4 else 0.0
				s["voz"].play()
			s["id"] = e[3]
			s["ini"] = e[0]
			if (main.ajustes.v["legenda_cena"] > 0.5 or R.get("legenda", false)) and R["texto"].has(e[3]):
				# como em cinema de jogo: nome em cor, fala em branco, embaixo e sem caixa
				var nm: Array = R["nomes"][e[1]]
				sub.text = "[center][color=#%s]%s[/color]   %s[/center]" % [(nm[1] as Color).to_html(false), nm[0], R.get("texto", {}).get(e[3], "")]
				sub_t = maxf(float(bocas[e[3]]["dur"]) + 0.35, R.get("tempo", {}).get(e[3], 0.0))
				sub_fala = float(bocas[e[3]]["dur"])
		"pensa":
			# pensamento: em itálico, sem nome e sem boca
			sub.text = "[center][i][color=#bfe4ff]%s[/color][/i][/center]" % R["texto"][e[3]]
			sub_t = R["tempo"][e[3]]
			sub_fala = sub_t
		"mao":
			# mão que vai até um lugar: [lado, onde (nome ou ponto), força, desvio, dedos]; sem lugar, solta
			if e.size() < 5 or e[4] == null:
				if maos.has(e[1]) and maos[e[1]].has(e[3]):
					maos[e[1]][e[3]][1] = 0.0
			else:
				if not maos.has(e[1]):
					maos[e[1]] = {}
				var antes: Array = maos[e[1]].get(e[3], [null, 0.0, Vector3.ZERO, 0.0, 0.0])
				maos[e[1]][e[3]] = [e[4], e[5] if e.size() > 5 else 1.0, e[6] if e.size() > 6 else Vector3.ZERO, e[7] if e.size() > 7 else 0.3, antes[4]]
		"alto":
			alto[e[1]] = e[3]
		"trava":
			trava = e[3]
		"afunda":
			# [quanto, em quanto tempo, para que lado]
			fundos[e[1]] = [e[3], maxf(e[4], 0.01), e[5] if e.size() > 5 else Vector3.RIGHT, (fundos.get(e[1], [0, 0, 0, 0.0]) as Array)[3]]
		"farpas":
			_farpas(to_global(point(e[3]) if e[3] is String else e[3]), e[4])
		"tranco":
			tranco = e[3]
		"chama":
			(e[3] as Callable).call(self)
		"congela":
			# para na pose, no instante pedido da animação
			a.play(e[3], 1.0, true, 0.0)
			a.anim.seek(e[4], true)
			a.anim.speed_scale = 0.0
			a.still_head = 0.0
			st[e[1]]["congela"] = true
		"corpo":
			if st[e[1]].get("congela", false):
				st[e[1]]["congela"] = false
				a.anim.speed_scale = 1.0
			a.play(e[3], (e[4] if e.size() > 4 else 1.0) * (0.62 if e[3] == "g/calm" else 1.0), true, e[5] if e.size() > 5 else 0.45)
			if e.size() > 5 and e[5] < 0.05:
				a.anim.advance(0.0)      # corte seco: a pose nova já no primeiro quadro
			a.still_head = 0.88 if (e[3] as String).begins_with("g/") else 0.0
		"vai":
			for m in anda.duplicate():
				if m[0] == e[1] and m[2] is Vector3:
					anda.erase(m)
			anda.append([e[1], a.position, e[3], e[0], e[4], e.size() > 5 and e[5]])
		"vira":
			anda.append([e[1], a.rotation.y, e[3], e[0], e[4], true])
		"poe":
			for m in anda.duplicate():
				if m[0] == e[1]:
					anda.erase(m)
			a.position = e[3]
			a.rotation.y = e[4]
			a.visible = true
			a.reach.clear()
		"ritmo":
			a.anim.speed_scale = e[3]
		"pele":
			# lágrima e sangue: [nome, de, até, quanto demora]
			pele.append([e[1], e[3], e[4], e[5], e[0], e[6]])
		"cara":
			st[e[1]]["quer"] = CARA[e[3]]
			st[e[1]]["nome"] = e[3]
			st[e[1]]["vel"] = e[4] if e.size() > 4 else 7.0
		"sinal":
			st[e[1]]["sinal"].faz(e[3], e[4] if e.size() > 4 else 1.0)
			# cada sinal tem a sua voz; o som entra junto do estalo do desenho
			var sm: Array = {"gota": ["an_gota", -4.0], "gotona": ["an_gota", -2.0], "veia": ["an_veia", -2.0], "brilho": ["an_brilho", -5.0], "flores": ["an_flor", -4.0], "contas": ["an_conta", -7.0], "suspiro": ["vapor", -14.0]}.get(e[3], [])
			if not sm.is_empty():
				main.fx.sound(sm[0], 1.0, sm[1])
		"efeito":
			# {iris, vida, pavor, corado, arco}: o que não vier volta ao normal
			var d := {"iris": 1.0, "vida": 1.0, "pavor": 0.0, "corado": 0.0, "arco": 0.0}
			d.merge(e[3], true)
			st[e[1]]["alvo"] = d
		"estalo":
			st[e[1]]["estalo"] = 0.0
		"raios":
			raios = e[3]
		"tinta":
			tinta_t = 0.17
		"aura":
			a._aura_filme(e[3], e[4])
		"clarao":
			branco = e[3]
		"olha":
			st[e[1]]["olha"] = e[3]
		"cabeca":
			st[e[1]]["cabq"] = e[3]
		"encara":
			a.blink_t = e[3]          # segundos sem piscar
		"pisca":
			a.blink_t = -0.001
		"pega":
			var o: Node3D = main.Objetos.make(e[3])
			a.give(o, e.size() > 4 and e[4])
			# texto entra no passo opaco: a lente só enxerga o que é sólido
			for l in o.find_children("*", "Label3D", true, false):
				l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		"larga":
			if e.size() > 3 and is_instance_valid(a.carry):
				_quebra(a.carry.global_position)
			a.let_go()
		"som":
			main.fx.sound(e[3], e[4], e[5])
		"musica":
			main.comic = e[3]
		"some":
			a.visible = false


# os cacos escapam da mão e caem
func _quebra(at: Vector3) -> void:
	for i in 7:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = randf_range(0.022, 0.045)
		c.bottom_radius = c.top_radius * 0.9
		c.height = 0.008
		c.radial_segments = 3
		m.mesh = c
		var k := StandardMaterial3D.new()
		k.albedo_color = Color(0.93, 0.92, 0.88)
		k.roughness = 0.35
		m.material_override = k
		add_child(m)
		m.global_position = at + Vector3(randf_range(-0.06, 0.06), randf_range(0, 0.04), randf_range(-0.06, 0.06))
		bits.append([m, global_transform.basis * Vector3(randf_range(-0.4, 0.9), randf_range(0.6, 1.5), randf_range(-0.2, 0.9)), Vector3(randf(), randf(), randf()) * 11.0, 0])


var fundos := {}
var S = null               # surra.gd: corpos guiados
var S_ordem: Array = []
func _pessoa(k: String, delta: float) -> void:
	var a = A[k]
	if fundos.has(k):
		var q: Array = fundos[k]
		q[3] = move_toward(q[3], q[0], delta * 0.16 / q[1])
		a.afunda(q[3], global_transform.basis * (q[2] as Vector3))
	for sd in maos.get(k, {}).keys():
		var q: Array = maos[k][sd]
		q[4] = move_toward(q[4], q[1], delta * R.get("mao_vel", 2.6))
		if q[4] <= 0.0 and q[1] <= 0.0:
			maos[k].erase(sd)
			a.reach.erase(sd)
			continue
		var onde: Vector3 = (q[0] if q[0] is Vector3 else point(q[0])) + q[2]
		var f: float = q[4] * q[4] * (3.0 - 2.0 * q[4])
		a.reach[sd] = [to_global(onde), f, null, null, q[3]]
	var s: Dictionary = st[k]
	# rosto: chega na expressão aos poucos; sobrancelha vai na frente, boca depois
	for i in 12:
		var v: float = s["vel"] * (1.25 if i in [3, 4, 5] else 0.85 if i in [6, 7, 9] else 1.0)
		s["cara"][i] = lerpf(s["cara"][i], s["quer"][i], 1.0 - exp(-v * delta))
	a.expr = s["cara"]
	for q in s["alvo"]:
		s[q] = lerpf(s[q], s["alvo"][q], 1.0 - exp(-16.0 * delta))
	a.iris_k = s["iris"]
	a.eye_life = s["vida"]
	a.body_mat.set_shader_parameter("pavor", s["pavor"])
	a.body_mat.set_shader_parameter("corado", s["corado"])
	a.face_mat.set_shader_parameter("arco", s["arco"])
	# força, dor e grito enrugam a cara inteira, não só a boca
	s["ruga"] = lerpf(s.get("ruga", 0.0), RUGA.get(s.get("nome", ""), 0.0), 1.0 - exp(-7.0 * delta))
	a.face_mat.set_shader_parameter("esforco", s["ruga"])
	# estalo: a cabeça achata e estica num piscar, como desenho
	s["estalo"] += delta
	var sq: float = 0.10 * exp(-s["estalo"] * 9.0) * cos(s["estalo"] * 34.0) if s["estalo"] < 1.0 else 0.0
	var hb: int = a.skeleton.find_bone("Head")
	if not s.has("tam"):
		s["tam"] = a.skeleton.get_bone_pose_scale(hb)
	a.skeleton.set_bone_pose_scale(hb, s["tam"] * Vector3(1.0 + sq * 0.7, 1.0 - sq, 1.0 + sq * 0.7))
	# boca pela voz
	var en := 0.0
	a.lip = Vector2(-1, 0)
	a.press_now = 0.0
	a.bite_now = 0.0
	a.tongue_now = 0.0
	a.hiss_now = 0.0
	if s.has("id"):
		var b: Dictionary = bocas[s["id"]]
		var x: float = (t - s["ini"]) * b["fps"]
		var n: int = b["v"].size() / 7
		if x < n - 1:
			var i := int(x)
			var f := x - i
			var r: Array = []
			for q in 7:
				r.append(lerpf(b["v"][i * 7 + q], b["v"][i * 7 + 7 + q], f) / 99.0)
			a.lip = Vector2(minf(r[0] * 1.45, 1.25), r[1])
			if R.get("berro", {}).has(s["id"]):
				# grito de verdade: a boca rasga mais do que na fala
				var g: Array = R["berro"][s["id"]]
				a.lip = Vector2(r[0] * g[0], lerpf(r[1], g[1], minf(r[0] * 1.5, 1.0)))
			a.press_now = r[2]
			a.bite_now = r[3]
			a.tongue_now = r[4]
			a.hiss_now = r[5]
			en = r[6]
	# a cabeça marca a sílaba forte
	s["env"] = lerpf(s["env"], en, 1.0 - exp(-9.0 * delta))
	s["cab"] = (s["cab"] as Vector3).lerp(s["cabq"], 1.0 - exp(-4.5 * delta))
	var tt := t + float(k.hash() % 50)
	a.head_add = s["cab"] + Vector3(0.050 * (s["env"] - 0.45) * minf(1.0, s["env"] * 4.0), 0.012 * sin(tt * 0.9) * (0.15 + s["env"]), 0.012 * sin(tt * 0.6 + 1.0) * (0.15 + s["env"]))
	# olhar
	match s["olha"] if s["olha"] is String else "ponto":
		"ponto": a.gaze = to_global(s["olha"])
		"": a.gaze = Vector3.INF
		"longe": a.gaze = a.global_position + global_transform.basis * Vector3(1.0 if k == "j" else -1.0, 1.9, 2.2)
		"alto": a.gaze = a.global_position + global_transform.basis * Vector3(1.6 if k == "j" else -1.6, 2.7, 0.9)
		"chao": a.gaze = a.global_position + global_transform.basis * Vector3(0.9 if k == "j" else -0.9, 0.2, 0.35)
		_: a.gaze = to_global(point(s["olha"])) - Vector3(0, 0.02, 0)
	# âncora macia
	var h := head(k)
	anc[k] = (anc[k] as Vector3).lerp(h, 1.0 - exp(-3.0 * delta)) if anc.has(k) else h
	if k == A.keys()[0]:
		for b in bits:
			if b[3] < 3:
				b[1].y -= 9.8 * delta
				b[0].global_position += b[1] * delta
				b[0].rotation += b[2] * delta
				if b[0].global_position.y < global_position.y + 0.012:
					b[0].global_position.y = global_position.y + 0.012
					b[1] = b[1] * Vector3(0.45, -0.32, 0.45)
					b[2] *= 0.4
					b[3] += 1
					if b[3] == 3:
						b[0].rotation = Vector3(0, b[0].rotation.y, 0)


# contraluz de fim de tarde: o sol pega por trás, um rebatedor levanta o rosto do lado da câmera
func _luz() -> void:
	var w = main.world
	if R.has("sol"):
		w.sun.global_transform.basis = global_transform.basis * Basis.looking_at((R["sol"][0] as Vector3).normalized(), Vector3.UP)
		w.sun.light_color = R["sol"][1]
		w.sun.light_energy = R["sol"][2]
		return
	w.sun.global_transform.basis = global_transform.basis * Basis.looking_at(Vector3(0.12, -0.55, 0.90).normalized(), Vector3.UP)
	w.sun.light_color = Color(1.0, 0.87, 0.72)
	w.sun.light_energy = 0.98


func _camera(delta: float) -> void:
	var P: Array = R["planos"]
	var i := shot
	while i + 1 < P.size() and t >= P[i + 1]["t"]:
		i += 1
	var p: Dictionary = P[i]
	var cut := i != shot
	if cut:
		shot = i
		if sub_t < 0.45:
			sub_t = 0.0      # a legenda não passa para o rosto de quem está calado
		for k in A:
			anc[k] = head(k)
		if p.has("luz"):
			pass
	var end: float = P[i + 1]["t"] if i + 1 < P.size() else R["dura"]
	var u := clampf((t - p["t"]) / (end - p["t"]), 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	var from: Vector3 = p["cam"]
	var to: Vector3 = p.get("cam2", p["cam"])
	var c0 := point(p.get("de", ""))
	var pos: Vector3 = c0 + from.lerp(to, lerpf(u, e, 0.6))
	var la: Vector3 = point(p["alvo"]) + p.get("fora", Vector3.ZERO)
	if p.has("alvo2"):
		var k := smoothstep(p["vira"][0], p["vira"][1], t - p["t"])
		la = la.lerp(point(p["alvo2"]) + p.get("fora2", Vector3.ZERO), k)
	# mão no ombro: respiro da câmera
	var hd: float = p.get("mao", 0.0011)
	tranco = maxf(0.0, tranco - delta * 1.6)
	hd += 0.010 * tranco * tranco + 0.0
	pos += Vector3(sin(t * 31.0), sin(t * 37.0 + 1.0), 0.0) * 0.022 * tranco * tranco
	pos += Vector3(sin(t * 1.13) + 0.5 * sin(t * 2.7 + 1.0), sin(t * 0.97 + 2.0) + 0.5 * sin(t * 2.3), 0.0) * hd
	cam.global_position = to_global(pos)
	cam.look_at(to_global(la), Vector3.UP)
	cam.rotate_object_local(Vector3.FORWARD, p.get("torta", 0.0))
	cam.fov = lerpf(p["fov"], p.get("fov2", p["fov"]), lerpf(u, e, 0.6))
	cam.make_current()
	var fp: Vector3 = p["foco"] if p.get("foco") is Vector3 else point(p.get("foco", p["alvo"]))
	if p.has("foco2"):
		fp = fp.lerp(point(p["foco2"]), smoothstep(p["puxa"][0], p["puxa"][1], t - p["t"]))
	var fd := maxf(0.12, (to_global(fp) - cam.global_position).dot(-cam.global_transform.basis.z) - 0.05)
	foco = fd if cut else lerpf(foco, fd, 1.0 - exp(-10.0 * delta))
	lente.set_shader_parameter("foco", foco)
	lente.set_shader_parameter("abre", p.get("abre", 1.0))
	lente.set_shader_parameter("cor", lerpf(p.get("cor", 0.90), p.get("cor2", p.get("cor", 0.90)), u))
	lente.set_shader_parameter("exposicao", p.get("expo", R.get("expo", 0.87)))
	lente.set_shader_parameter("contraste", p.get("contraste", 1.0))
	branco = maxf(0.0, branco - delta * branco_v)
	lente.set_shader_parameter("branco", branco)
	tinta_t = maxf(0.0, tinta_t - delta)
	lente.set_shader_parameter("tinta", 1.0 if tinta_t > 0.085 else (-1.0 if tinta_t > 0.0 else 0.0))
	lente.set_shader_parameter("raios", raios)
	lente.set_shader_parameter("escuro", maxf(1.0 - smoothstep(0.0, 0.9, t), smoothstep(R["dura"] - 0.9, R["dura"] - 0.1, t)))
	# rebatedor quente do lado da câmera e céu frio do outro
	var mid := (point(p["alvo"]) if A.has(p["alvo"]) else pos.lerp(la, 0.8))
	fills[0].position = mid + (pos - mid).normalized() * 1.4 + Vector3(0.5, 0.35, 0.3)
	fills[0].light_color = Color(1.0, 0.92, 0.84)
	fills[0].light_energy = p.get("rebate", 0.30) * 0.42
	fills[1].position = mid + Vector3(-1.2, 0.7, -0.9)
	fills[1].light_color = Color(0.55, 0.72, 1.0)
	fills[1].light_energy = p.get("frio", 0.35) * 0.45
	var vs := get_viewport().get_visible_rect().size
	var bh := maxf(0.0, (vs.y - vs.x / 2.39) * 0.5)
	bars[0].offset_bottom = bh
	bars[1].offset_top = -bh
