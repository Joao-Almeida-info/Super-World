extends Control
const Tema = preload("res://scripts/tema.gd")
# O menu de dentro do jogo: uma folha curva de luz na frente do herói (holo.gd). O mundo não para e ele anda com ela aberta.
# Onde a pessoa toca, o dedo dele encosta. Só abre com o pé no chão. A criança do quintal não tem isso: tem bolso, numa folha comum.
const Holo = preload("res://scripts/holo.gd")
const TAM := Holo.TAM
const C = preload("res://scripts/creator.gd")
const Look = preload("res://scripts/look.gd")
# a folha de luz é CLARA (pedido do João): vidro branco, letra grafite, laranja no que está escolhido. A folha de tinta fica só no bolso
const TINTA := Color(0.17, 0.19, 0.24)        # a cor da letra
const AMBAR := Color(0.98, 0.58, 0.07)
const VIDRO := Color(0.965, 0.975, 0.99)
const Arsenal = preload("res://scripts/arsenal.gd")
const ABAS := [["equipar", "m_equipar", "Equipar"], ["arsenal", "m_arsenal", "Arsenal"], ["status", "m_status", "Status"], ["livro", "m_livro", "Livro"], ["mapa", "m_mapa", "Mapa"], ["online", "m_online", "Jogar junto"], ["ajustes", "m_ajustes", "Ajustes"], ["sair", "m_sair", "Sair"]]
# parte do corpo -> [nome, lista]
const PARTES := [["acess", "Rosto"], ["acess2", "Mais um"], ["extra", "Cabeça"], ["pescoco", "Pescoço"], ["acc", "Costas"], ["cinto", "Cinto"], ["luva", "Braços"]]
var main
var t := 0.0             # tempo desde que abriu
var saindo := false
var aba := "equipar"
var parte := "acess"
var ars := "espadas"     # o lado aberto do Arsenal
var ars_sel := "?"
var bolas: Array = []    # botões redondos da coluna
var caixa: PanelContainer
var corpo: VBoxContainer
var linha: Control
var nome: Label
var varre := 9.0


static func nomes(k: String) -> Array:
	return {"acess": Look.ACESS, "acess2": Look.ACESS, "extra": Look.EXTRAS, "pescoco": Look.PESCOCOS, "acc": Look.ACCS, "cinto": Look.CINTOS, "luva": Look.LUVAS}[k]


var holo
var chapa: TextureRect        # a mesma tela, deitada na tela do celular: só no bolso da criança
var esp: TextureRect
var esp_f: Panel
var joy := -1                 # dedo no direcional
var joy_o := Vector2.ZERO
var dedo := -1                # dedo na folha
var dedo_uv := Vector2(-1, -1)
var era_palma := false        # já estava rolando: o próximo toque não vira dedo antes da hora
var uv_o := Vector2.ZERO
var modo := ""                # "?" ainda não se sabe; "ponta" clique; "palma" rolar
var toque_o := Vector2.ZERO
var toque_a := Vector2.ZERO
var toque_t := 0.0
var desl := Vector2.ZERO      # quanto a palma já empurrou, em alturas de tela
var emp := Vector2.ZERO       # e a que velocidade
# ROLAR: a lista gruda no dedo, solta desliza e freia sozinha, e encostar segura ela onde estiver
var lista: ScrollContainer = null
var l_pos := 0.0              # onde ela está, com vírgula; fora de 0..fim é o elástico da beirada
var l_v := 0.0                # a que velocidade desliza sozinha
var l_k := 900.0              # quanto de lista cabe em uma altura de tela, na inclinação da folha
var l_rast: Array = []        # por onde o dedo passou no último décimo de segundo
var relogio := 0.0
var pegou := false            # encostou com ela andando: segura, não clica
var g_lado := 0               # 1 puxando para baixo, -1 empurrando para cima
var g_curso := 0.0            # onde a mão está dentro do gesto, de 0 a 1
var enviou := Vector2.ZERO
const L_FREIO := 0.40         # segundos: a velocidade cai para um terço nesse tempo
const G_CURSO := 0.24         # alturas de tela para o punho dobrar inteiro
var olho_i := -1              # dedo na câmera
var cy := 0.0                 # para onde a câmera olha: ela vai na frente, o corpo vira atrás
var cp := 0.0
var solta_t := 9.0            # há quanto tempo ninguém toca
var ult := Vector2(0.5, 0.5)
var longe := 0.0              # 0 por cima do ombro, 1 corpo inteiro andando
var yaw := 0.0
var pe := Vector3.ZERO        # onde a folha acha que ele está: ela segue com um tiquinho de atraso


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	draw.connect(_desenha_joy)
	holo = Holo.new()
	holo.main = main
	main.add_child(holo)
	var raiz: Control = holo.raiz
	for i in ABAS.size():
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(76, 76)
		b.size = Vector2(76, 76)
		b.icon = load("res://icons/%s.svg" % ABAS[i][1])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(_aba.bind(ABAS[i][0]))
		raiz.add_child(b)
		bolas.append(b)
	esp = TextureRect.new()
	esp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	esp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	esp.mouse_filter = MOUSE_FILTER_IGNORE
	esp.position = Vector2(702, 60)       # na ponta: o braço dele trabalha na lista e nunca passa na frente do espelho
	esp.size = Vector2(214, 500)
	esp.visible = false
	esp_f = Panel.new()
	esp_f.mouse_filter = MOUSE_FILTER_IGNORE
	esp_f.position = esp.position
	esp_f.size = esp.size
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(VIDRO, 0.80)
	fs.set_corner_radius_all(6)
	fs.set_border_width_all(1)
	fs.border_color = Color.WHITE
	esp_f.add_theme_stylebox_override("panel", fs)
	raiz.add_child(esp_f)
	raiz.add_child(esp)
	caixa = PanelContainer.new()
	raiz.add_child(caixa)
	_veste_caixa()
	corpo = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 9)
	caixa.add_child(corpo)
	linha = Control.new()
	linha.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	linha.mouse_filter = MOUSE_FILTER_IGNORE
	linha.draw.connect(_desenha)
	raiz.add_child(linha)
	chapa = TextureRect.new()
	chapa.texture = holo.sv.get_texture()
	chapa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chapa.stretch_mode = TextureRect.STRETCH_SCALE
	chapa.mouse_filter = MOUSE_FILTER_IGNORE
	chapa.visible = false
	add_child(chapa)


func _veste_caixa() -> void:
	caixa.add_theme_stylebox_override("panel", Tema.painel(Color(Tema.TINTA, 0.93), 26.0) if bolso else vidro())


func vidro() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(VIDRO, 0.88)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(18)
	sb.content_margin_top = 10
	sb.set_border_width_all(1)
	sb.border_color = Color(1, 1, 1, 1)
	return sb


# ---------- a segunda folha: Livro e Mapa. Sai de trás da primeira, puxada pela mão; a primeira encosta do lado e continua valendo
const Livro = preload("res://scripts/livro.gd")
const MAPA_R := Rect2(28, 74, 640, 480)
var holo2 = null
var seg := ""                 # "", "livro", "mapa"
var seg_v := 0.0              # quanto ela já saiu
var seg_t := 9.0
var livro2
var mapa2: Panel
var mapa_n: Label
var mapa_i: Label
var ir_b: Button
var toca_h                    # a folha em que o dedo está
var dedo2 := -1               # segundo dedo no mapa: abre e fecha, como em qualquer mapa
var dedo2_p := Vector2.ZERO
var calma := 0.0


func _faz_segunda() -> void:
	holo2 = Holo.new()
	holo2.main = main
	main.add_child(holo2)
	holo2.mat.render_priority = 41
	livro2 = Livro.new()
	livro2.main = main
	livro2.folha = self
	holo2.raiz.add_child(livro2)
	mapa2 = Panel.new()
	mapa2.add_theme_stylebox_override("panel", vidro())
	mapa2.position = Vector2(11, 14)
	mapa2.size = TAM - Vector2(22, 28)
	holo2.raiz.add_child(mapa2)
	mapa_n = _l("", 27)
	Tema.letra(mapa_n, 31, TINTA, "titulo")
	mapa_n.position = Vector2(28, 14)
	mapa2.add_child(mapa_n)
	var x := _b("X", Vector2(52, 46), false, fecha_segunda)
	x.position = Vector2(mapa2.size.x - 70, 14)
	mapa2.add_child(x)
	mapa_i = _l("", 18, Color(TINTA, 0.8))
	mapa_i.position = Vector2(28, 566)
	mapa2.add_child(mapa_i)
	var col := VBoxContainer.new()
	col.position = Vector2(684, 74)
	col.size = Vector2(196, 0)
	col.add_theme_constant_override("separation", 7)
	mapa2.add_child(col)
	var zz := HBoxContainer.new()
	zz.add_theme_constant_override("separation", 7)
	col.add_child(zz)
	for q in [["+", 0.5], ["−", 2.0]]:
		var b := _b(q[0], Vector2(0, 48), false, func(): main.bigmap.zoom(q[1]))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		zz.add_child(b)
	col.add_child(_b("Onde estou", Vector2(0, 46), false, _aqui))
	col.add_child(_b("Planeta todo", Vector2(0, 46), false, func():
		main.bigmap.center = Vector2.ZERO
		main.bigmap.span = main.world.HALF * 2.0 * MAPA_R.size.aspect()))
	ir_b = _b("Ir até lá", Vector2(0, 52), true, func():
		if main.bigmap.target.x != INF:
			_fecha()
			main._map_go())
	col.add_child(ir_b)
	for i in 5:
		col.add_child(_b(main.World.Planets.LIST[i]["name"], Vector2(0, 40), false, func():
			if i == main.world.planet:
				_aqui()
				return
			calma = 1.2
			main.change_planet(i)
			_aqui()))


func _aqui() -> void:
	main._map_here()
	main.bigmap.span = 12000.0


# o livro marcou alguém ou uma largada: a folha vira o mapa e mostra onde é
func marcou(p: Vector2) -> void:
	if p.x == INF:
		livro2.fill()
		return
	_segunda.call_deferred("mapa")
	(func():
		main.bigmap.center = (p + main.world.to_abs(main.player.global_position)) * 0.5
		main.bigmap.span = clampf(p.distance_to(main.world.to_abs(main.player.global_position)) * 1.8, 2400.0, main.world.HALF * 4.0)).call_deferred()


func _segunda(k: String) -> void:
	if saindo or not visible or bolso:
		return
	if k == seg:
		fecha_segunda()
		return
	if holo2 == null:
		_faz_segunda()
	var nova := seg == ""
	seg = k
	if nova:
		seg_t = 0.0
		holo2.acende(true)
		main.fx.sound("an_brilho", 1.7, -10.0)
	_mapa_casa(k != "mapa")
	livro2.visible = k == "livro"
	mapa2.visible = k == "mapa"
	if k == "livro":
		livro2.tab = 0
		livro2.page = livro2._here()
		livro2.fill()
	else:
		_aqui()
	_pinta_bolas()


# o mapa grande é um só: mora na tela cheia e vem emprestado para a folha
func _mapa_casa(volta: bool) -> void:
	var m = main.bigmap
	var casa: Node = main.map_panel if volta else mapa2
	if m.get_parent() == casa:
		return
	m.muda = true            # troca de casa sem perder o desenho
	m.get_parent().remove_child(m)
	casa.add_child(m)
	m.muda = false
	m.claro = not volta
	m.pressing = false
	if volta:
		casa.move_child(m, 0)
		m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	else:
		m.set_anchors_preset(PRESET_TOP_LEFT)
		m.position = MAPA_R.position
		m.size = MAPA_R.size


func fecha_segunda() -> void:
	if seg == "":
		return
	seg = ""
	seg_t = 0.0
	dedo2 = -1
	main.fx.sound("bipe", 1.1, -12.0)
	_pinta_bolas()


func _passo_segunda(delta: float) -> void:
	calma -= delta
	if holo2 == null or not holo2.ligado:
		return
	seg_t += delta
	seg_v = move_toward(seg_v, 1.0 if seg != "" else 0.0, delta / 0.42)
	holo2.passo(delta, (clampf(seg_t / 0.40, 0.0, 1.0) if seg != "" else 1.0 - clampf(seg_t / 0.22, 0.0, 1.0)) if not saindo else 1.0 - clampf(t / 0.24, 0.0, 1.0), _cor(), (1.0 if dedo >= 0 else clampf(1.0 - solta_t * 5.0, 0.0, 1.0)) * (0.30 if modo == "palma" else 1.0) if toca_h == holo2 else 0.0)
	# a que ficou de lado não precisa se redesenhar a cada quadro
	var ativo: bool = toca_h == holo and (dedo >= 0 or solta_t < 0.8)
	var m := SubViewport.UPDATE_ALWAYS if ativo or seg == "" else (SubViewport.UPDATE_ONCE if Engine.get_process_frames() % 4 == 0 else SubViewport.UPDATE_DISABLED)
	holo.sv.render_target_update_mode = m
	if holo.espelho and aba in ["equipar", "arsenal"]:
		holo.espelho.render_target_update_mode = m
	if seg == "" and seg_v <= 0.0:
		_apaga_segunda()
	elif seg == "mapa":
		var w = main.world
		mapa_n.text = w.data["name"]
		var tem: bool = main.bigmap.target.x != INF
		ir_b.disabled = not tem
		mapa_i.text = "Destino a %.1f km." % (main.bigmap.target.distance_to(w.to_abs(main.player.global_position)) / 1000.0) if tem else "Toque para marcar um destino. Empurre para mover."


func _apaga_segunda() -> void:
	seg = ""
	seg_v = 0.0
	dedo2 = -1
	toca_h = holo
	if holo2:
		_mapa_casa(true)
		holo2.acende(false)


func _pinta_bolas() -> void:
	for i in ABAS.size():
		_estilo(bolas[i], ABAS[i][0] == aba or ABAS[i][0] == seg, true)


func _exit_tree() -> void:
	for h in [holo, holo2]:
		if is_instance_valid(h):
			h.queue_free()


# na tela de carregar: a folha e o espelho aparecem um instante, para a placa já conhecer os dois.
# Sem isto, a primeira vez que se abria o menu travava um segundo e meio
func aquece() -> void:
	if holo2 == null:
		_faz_segunda()
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	holo.espelha(true)
	holo.esp_cam.global_position = main.player.global_position + Vector3(0, 1.0, 2.6)
	for h in [holo, holo2]:
		h.acende(true)
		h.global_transform = c.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, -2.0))
		h.passo(0.01, 1.0, Color.WHITE, 1.0)
	holo.espelha(true)
	for i in 3:
		await get_tree().process_frame
	for h in [holo, holo2]:
		h.acende(false)


# aberto como folha de luz, com ele livre para andar
func andando() -> bool:
	return visible and not bolso


# criança não tem capuz, espada nem mapa: tem bolso
var bolso := false
func open_it() -> void:
	if visible:
		return
	bolso = main.masmorra != null and main.masmorra.has_method("so_bolso")
	if bolso and not main.masmorra.so_bolso():
		return
	if main.talking or main.player_dead or main.clash or is_instance_valid(main.enemy):
		main._msg("Agora não: tem briga!", 1.2)
		return
	var pl = main.player
	if not bolso and (pl.flying or pl.falling or not pl.grounded or main.agua.swim or main.espaco.on or main.ceu.ride):
		main._msg("Voando não dá. Pouse primeiro." if not main.agua.swim else "Nadando não dá.", 1.6)
		main.fx.sound("bipe", 0.7, -10.0)
		return
	if bolso:
		main.talking = true
	main._free_touch()
	main.hud.visible = false
	t = 0.0
	saindo = false
	joy = -1
	dedo = -1
	solta_t = 9.0
	longe = 0.0
	modo = ""
	toca_h = holo
	calma = 0.0
	olho_i = -1
	cp = 0.0
	pl.mao_abre = 0.0
	visible = true
	main.fx.sound("an_brilho", 1.5, -9.0)
	main.fx.sound("bipe", 1.7, -10.0)
	# a mão risca o ar de cima para baixo, e é desse risco que a folha abre
	pl.velocity = Vector3.ZERO
	pl.gesture("p/menu")
	_veste_caixa()
	yaw = pl.rotation.y
	cy = yaw
	pe = pl.global_position
	holo.acende(true)
	chapa.visible = bolso
	holo.folha.visible = not bolso
	_poe_folha(1.0)
	for i in bolas.size():
		bolas[i].visible = not bolso or i == 0
	_aba("equipar" if bolso else (aba if aba in ["equipar", "arsenal", "ajustes", "online", "status"] else "equipar"), false)


func close_it() -> void:
	if saindo or not visible:
		return
	saindo = true
	t = 0.0
	main.fx.sound("bipe", 1.1, -10.0)
	main.fx.sound("an_brilho", 0.9, -14.0)


func _fecha() -> void:
	if not visible:
		return
	visible = false
	saindo = false
	if main.player.formas.provando:
		main.player.formas.prova("")
	_apaga_segunda()
	if bolso:
		main.talking = false
	if joy >= 0:
		main.joy_vec = Vector2.ZERO
	joy = -1
	dedo = -1
	olho_i = -1
	holo.acende(false)
	main.player.dedo_em = Vector3.INF
	main.hud.visible = main.started
	if not bolso:
		# a câmera de sempre continua de onde esta parou
		main.cam_yaw = cy
		main.cam_pitch = 0.16 + cp * 0.5
		main.cam_focus = main.player.global_position + Vector3(0, 1.4, 0)
	main.progress.save()


func _process(delta: float) -> void:
	_desliza(delta)
	if not visible:
		return
	t += delta
	varre += delta
	solta_t += delta
	main.hud.visible = false
	var pl = main.player
	if not bolso and not saindo:
		# o mundo não parou: se alguém chega, se ele cai ou se começa uma conversa, a folha se apaga sozinha
		if calma <= 0.0 and (main.talking or pl.dead or main.player_dead or is_instance_valid(main.enemy) or pl.flying or pl.falling or pl.altitude() > 1.6 or pl.action == "hurt" or main.agua.swim or main.corte.kind != ""):
			_fecha()
			return
	# a folha nasce do risco: a luz desce junto com os dois dedos (p/menu, de 0,31 a 0,54)
	var abre := clampf((t - 0.29) / 0.50, 0.0, 1.0) if not saindo else 1.0 - clampf(t / 0.24, 0.0, 1.0)
	var foco_e: bool = aba in ["equipar", "arsenal"] and not bolso
	var x0 := 104.0
	caixa.position = Vector2(x0, 14)
	caixa.size = Vector2(586.0 if foco_e else TAM.x - x0 - 14.0, TAM.y - 28.0)
	esp.visible = foco_e
	esp_f.visible = foco_e
	for i in bolas.size():
		# a coluna desce de uma vez, uma bola depois da outra
		var u := clampf((t - 0.58 - 0.035 * i) / 0.22, 0.0, 1.0) if not saindo else 1.0
		u = 1.0 - pow(1.0 - u, 3.0)
		var passo := minf(86.0, (TAM.y - 40.0) / bolas.size())
		var y0 := TAM.y * 0.5 - passo * (bolas.size() - 1) * 0.5
		bolas[i].position = Vector2(12.0, lerpf(y0 - 60.0, y0 + passo * i, u) - 38.0)
		bolas[i].modulate.a = u
	var w := clampf((t - 0.64) / 0.20, 0.0, 1.0) if not saindo else 1.0
	w = 1.0 - pow(1.0 - w, 3.0)
	caixa.modulate.a = w
	esp.self_modulate.a = w
	esp_f.modulate.a = w
	linha.queue_redraw()
	queue_redraw()
	if bolso:
		var tela := get_viewport_rect().size
		var a := tela.y * 0.88
		chapa.size = Vector2(a * TAM.x / TAM.y, a)
		chapa.position = Vector2(tela.x - chapa.size.x - 20.0, tela.y * 0.06)
		chapa.modulate.a = abre
		if saindo and t > 0.18:
			_fecha()
		return
	if joy >= 0 or main.joy_vec.length() > 0.05:
		pl.gesto = ""
	_vira(pl, delta)
	_passo_segunda(delta)
	_poe_folha(delta)
	if dedo >= 0:
		toque_t += delta
		if modo == "?" and toque_t > 0.24:
			modo = "ponta"        # segurou sem mexer: está apontando
	holo.passo(delta, abre, _cor(), (1.0 if dedo >= 0 else clampf(1.0 - solta_t * 5.0, 0.0, 1.0)) * (0.30 if modo == "palma" else 1.0) if toca_h != holo2 or holo2 == null else 0.0)
	_mao(pl)
	if saindo and t > 0.26:
		_fecha()


# a câmera vai na frente e o corpo vai atrás: olha um pouco para o lado sem sair do lugar; se insiste, ou solta, os pés viram
func _vira(pl, delta: float) -> void:
	if olho_i < 0:
		cp = lerpf(cp, 0.0, 1.0 - exp(-1.2 * delta))
	if main.joy_vec.length() > 0.15:
		if olho_i < 0:
			cy = lerp_angle(cy, pl.rotation.y, 1.0 - exp(-3.0 * delta))
		return
	var dif := wrapf(cy - pl.rotation.y, -PI, PI)
	if pl.action == "" and (absf(dif) > 0.60 or olho_i < 0 and absf(dif) > 0.01):
		pl.rotation.y += signf(dif) * minf(absf(dif), clampf(absf(dif) * 6.0, 0.4, 3.6) * delta)


# a luz é a dele: a cor da aura, clareada para dar leitura
func _cor() -> Color:
	var c: Color = main.player.aura_color
	return c.lerp(Color.WHITE, 0.18)


# a folha acompanha o corpo como coisa que flutua: chega um instante depois, e balança de leve
func _poe_folha(delta: float) -> void:
	var pl = main.player
	yaw = lerp_angle(yaw, pl.rotation.y, 1.0 - exp(-(4.5 if delta < 0.5 else 99.0) * delta))
	var alvo: Vector3 = pl.global_position
	pe = alvo if delta > 0.5 or pe.distance_to(alvo) > 1.2 else pe.lerp(alvo, 1.0 - exp(-13.0 * delta))
	var k: float = pl.model.scale.y / 1.0
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var r := f.cross(Vector3.UP)
	var tt := Time.get_ticks_msec() * 0.001
	var v := smoothstep(0.0, 1.0, seg_v)
	_poe_uma(holo, f, r, k, lerpf(0.66, SEG_A.x, v), lerpf(0.66, SEG_A.y, v), lerpf(-0.16, SEG_A.z, v), 0.008 * sin(tt * 1.7), lerpf(1.0, 0.85, v))
	if holo2 and holo2.ligado:
		# nasce atrás da primeira e desliza para a frente dele
		_poe_uma(holo2, f, r, k, lerpf(0.72, SEG_B.x, v), lerpf(0.72, SEG_B.y, v), lerpf(-0.16, SEG_B.z, v), 0.008 * sin(tt * 1.7 + 1.1), lerpf(1.0, 1.15, v))


# frente, lado e giro de cada folha quando as duas estão abertas
const SEG_A := Vector3(0.40, 2.02, -0.80)
const SEG_B := Vector3(0.56, 0.72, -0.04)
func _poe_uma(h, f: Vector3, r: Vector3, k: float, fr_d: float, lado: float, vira: float, sobe: float, tam: float) -> void:
	var c := pe + f * fr_d * k + r * lado * k + Vector3(0, (1.29 + sobe) * k, 0)
	# virada para ele, com o alto um pouco para trás, como estante de leitura
	var fr := f.rotated(Vector3.UP, vira)
	var b := Basis(fr.cross(Vector3.UP), Vector3.UP, -fr).rotated(fr.cross(Vector3.UP).normalized(), -0.10)
	h.global_transform = Transform3D(b.scaled(Vector3.ONE * k * tam), c)


# a mão tem dois gestos. CLIQUE: o indicador encosta no ponto, cutuca e recua. ROLAR: dois dedos varrem o ar puxados pelo punho, perto da folha,
# e não tampam o que está passando. Sem ninguém mexendo, ela desce para a frente do peito e depois solta.
func _mao(pl) -> void:
	if t < 0.72 and not saindo or saindo or pl.gesto == "p/menu" and dedo < 0:
		if saindo:
			pl.dedo_em = Vector3.INF
		return
	if dedo >= 0 and dedo_uv.x >= 0.0:
		ult = dedo_uv
	elif main.joy_vec.length() > 0.1:
		pl.dedo_em = Vector3.INF      # andando, o braço volta a ser dele
		holo.fio.visible = false
		return
	var k: float = pl.model.scale.y
	var dt := get_process_delta_time()
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var r := f.cross(Vector3.UP)
	var descansa: Vector3 = pe + (f * 0.33 + r * 0.25 + Vector3(0, 1.33 + 0.006 * sin(relogio * 1.6), 0)) * k      # menu parado: a mão espera no ar, solta, na altura do peito
	pl.mao_para = 0.0
	if seg != "" and seg_t < 0.50 and dedo < 0:
		# puxa a folha nova para a frente: a mão vai junto com a beira dela
		pl.mao_abre = 0.8
		holo.fio.visible = false
		pl.dedo_em = holo2.no_mundo(Vector2(0.80, 0.55)) + holo2.global_transform.basis.z.normalized() * 0.07
		solta_t = minf(solta_t, 0.5)
		return
	if dedo < 0 and (modo == "" or solta_t > (1.3 if modo == "palma" else 0.75)):
		pl.mao_para = 1.0
		pl.mao_abre = 1.0
		pl.mao_gancho = 0.0
		pl.mao_fase = 0.16
		pl.mao_v = pl.mao_v.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
		holo.fio.visible = false
		pl.dedo_em = (pl.dedo_em as Vector3).lerp(descansa, 1.0 - exp(-5.0 * dt)) if pl.dedo_em != Vector3.INF else descansa
		return
	var rola: bool = modo == "palma" or modo == "?" and era_palma
	pl.mao_v = pl.mao_v.lerp(emp if rola else Vector2.ZERO, 1.0 - exp(-12.0 * dt))
	if rola:
		pl.mao_abre = 1.0
		# segurando: a mão fica onde o dedo dele está. Soltou: termina o gesto, curva os dedos, volta e espera pronta
		if dedo >= 0:
			pl.mao_gancho = 0.0
			pl.mao_fase = g_curso
		elif solta_t < 0.24:
			pl.mao_fase = clampf(g_curso + g_lado * minf(absf(l_v) / 900.0, 1.0), 0.0, 1.0)
		elif solta_t < 0.62:
			pl.mao_gancho = 1.0
			pl.mao_fase = 0.35
		else:
			pl.mao_gancho = 0.45
			pl.mao_fase = 0.22 if g_lado >= 0 else 0.60
		holo.fio.visible = false
		if dedo < 0:
			desl += emp * 0.8 * dt      # o embalo leva a mão mais um pouco
		emp *= exp(-5.0 * dt)
		desl = desl.limit_length(0.30)
		# em cima do que está rolando, na linha do dedo de quem joga, com um palmo de ar até a folha
		var hp = toca_h if toca_h != null else holo
		var e: Vector3 = _alcanca(pl, hp.no_mundo(uv_o.lerp(ult, 0.70)) + hp.global_transform.basis.z.normalized() * 0.14 * k + (r * desl.x - Vector3(0, desl.y, 0)) * k, -0.17)
		pl.dedo_em = e.lerp(descansa, smoothstep(0.9, 2.0, solta_t) if dedo < 0 else 0.0)
		return
	pl.mao_abre = 0.35 if modo == "?" else smoothstep(0.35, 0.8, solta_t)      # clicou, recuou, a mão relaxa
	var h = toca_h if toca_h != null else holo
	var p: Vector3 = h.no_mundo(ult)
	var n: Vector3 = h.global_transform.basis.z.normalized()
	var toca: bool = modo == "ponta" and (dedo >= 0 or solta_t < 0.15)
	var off := 0.004 if toca else (0.055 if dedo >= 0 else lerpf(0.02, 0.10, smoothstep(0.15, 0.40, solta_t)))
	pl.dedo_em = _alcanca(pl, p + n * off, 0.30)
	if dedo < 0:
		pl.dedo_em = (pl.dedo_em as Vector3).lerp(descansa, smoothstep(0.45, 1.1, solta_t))
	holo.liga(pl.ponta_dedo(), p, 1.0 if toca and pl.dedo_w > 0.8 else 0.0)


# longe demais para o braço: em vez de parar no meio do caminho, a mão fica entre os olhos de quem joga e o ponto tocado.
# Na tela ela cai em cima do dedo, e não de outra parte da folha
func _alcanca(pl, alvo: Vector3, mao: float) -> Vector3:
	var k: float = pl.model.scale.y
	var f := Vector3(-sin(pl.rotation.y), 0, -cos(pl.rotation.y))
	var om: Vector3 = pl.global_position + (f * 0.12 + f.cross(Vector3.UP) * 0.22 + Vector3(0, 1.40, 0)) * k
	var raio: float = (pl._arm_len() + mao) * k
	if alvo.distance_to(om) <= raio:
		return alvo
	var o: Vector3 = main.camera.global_position
	var d := (alvo - o).normalized()
	var m := (om - o).dot(d)
	var perto := (o + d * m).distance_to(om)
	var s := m + sqrt(maxf(raio * raio - perto * perto, 0.0))
	return o + d * minf(s, o.distance_to(alvo))


# para onde ele olha: o ponto tocado, ou o caminho quando anda
func olho(stick: float) -> Vector3:
	var pl = main.player
	if stick > 0.15 and dedo < 0 and solta_t > 0.8:
		return pl.global_position - pl.global_transform.basis.z * 6.0 + Vector3(0, 1.2, 0)
	return (toca_h if toca_h != null else holo).no_mundo(ult if solta_t < 3.0 or dedo >= 0 else Vector2(0.45, 0.4))


# ---------- toque
func _uv(pos: Vector2) -> Vector2:
	if bolso:
		var q := (pos - chapa.position) / chapa.size
		return q if q.x >= 0.0 and q.x <= 1.0 and q.y >= 0.0 and q.y <= 1.0 else Vector2(-1, -1)
	return toca_h.acerta(main.camera.project_ray_origin(pos), main.camera.project_ray_normal(pos))


# qual das folhas está debaixo do dedo
func _qual(pos: Vector2):
	if seg != "" and seg_v > 0.5 and holo2.acerta(main.camera.project_ray_origin(pos), main.camera.project_ray_normal(pos)).x >= 0.0:
		return holo2
	return holo


func _input(e: InputEvent) -> void:
	if not visible or saindo or main.controle.on and e is InputEventMouse and e.device != -7:
		return
	# o toque e o mouse que o celular imita chegam os dois: vale o primeiro de cada tipo
	if e is InputEventScreenTouch:
		if e.pressed:
			_desce(e.index, e.position)
		else:
			_sobe(e.index, e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		_arrasta(e.index, e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_desce(90, e.position)
			else:
				_sobe(90, e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and dedo == 90:
		_arrasta(90, e.position)


func _desce(i: int, pos: Vector2) -> void:
	var tela := get_viewport_rect().size
	if dedo >= 0 and i != dedo and toca_h == holo2 and seg == "mapa" and _uv(pos).x >= 0.0:
		dedo2 = i
		dedo2_p = pos
		main.bigmap.dragged = 99.0       # dois dedos nunca marcam destino
		return
	if dedo < 0:
		toca_h = _qual(pos)
	var uv := _uv(pos)
	if uv.x >= 0.0 and dedo < 0 and t > 0.62:
		dedo = i
		dedo_uv = uv
		era_palma = modo == "palma" and solta_t < 1.8
		pegou = false
		if is_instance_valid(lista):
			pegou = (absf(l_v) > 50.0 or l_pos != clampf(l_pos, 0.0, _fim_lista())) and _lista(uv) == lista
			if not pegou:
				l_pos = clampf(l_pos, 0.0, _fim_lista())
				_poe_lista()
				lista = null
		l_v = 0.0
		l_rast = []
		enviou = uv
		uv_o = uv
		solta_t = 0.0
		modo = "?"
		toque_o = pos
		toque_a = pos
		toque_t = 0.0
		desl = Vector2.ZERO
		emp = Vector2.ZERO
		toca_h.toca(uv)
		if pegou:
			modo = "palma"
			g_curso = 0.52        # freou com a mão no meio do caminho
			if not bolso:
				main.ajustes.buzz(16)
			return
		toca_h.manda(uv, "desce")
		if era_palma:
			g_curso = 0.0 if g_lado >= 0 else 1.0      # já arma a próxima puxada
		if not bolso:
			main.ajustes.buzz(8)
	elif uv.x < 0.0 and bolso:
		if t > 0.4:
			close_it()
	elif uv.x < 0.0 and joy < 0 and pos.x < tela.x * 0.34 and pos.y > tela.y * 0.42:
		joy = i
		joy_o = pos
	elif uv.x < 0.0 and olho_i < 0 and i != dedo:
		olho_i = i
		toque_c = pos


var toque_c := Vector2.ZERO
func _arrasta(i: int, pos: Vector2) -> void:
	if i == joy:
		main.joy_vec = ((pos - joy_o) / 80.0).limit_length(1.0)
	elif i == olho_i:
		var d := pos - toque_c
		toque_c = pos
		cy -= d.x * 0.0065 * main.ajustes.v["camera"]
		cp = clampf(cp + d.y * 0.0035 * main.ajustes.v["camera"], -0.30, 0.45)
	elif i == dedo2 or i == dedo and dedo2 >= 0:
		# abrir e fechar os dois dedos aproxima e afasta o mapa
		var a := toque_a.distance_to(dedo2_p)
		if i == dedo2:
			dedo2_p = pos
		else:
			toque_a = pos
		main.bigmap.zoom(clampf(maxf(a, 20.0) / maxf(toque_a.distance_to(dedo2_p), 20.0), 0.5, 2.0))
		solta_t = 0.0
		modo = "palma"
	elif i == dedo:
		var d := (pos - toque_a) / get_viewport_rect().size.y
		if modo == "?" and pos.distance_to(toque_o) > 14.0:
			# barra dos ajustes se puxa com a ponta do dedo; lista se empurra com a mão
			var em_pe: bool = absf(pos.y - toque_o.y) > absf(pos.x - toque_o.x)
			modo = "ponta" if aba == "ajustes" and toca_h == holo and not em_pe or bolso else "palma"
			if modo == "palma":
				main.fx.sound("dodge", 1.7, -20.0)
				_pega_lista(uv_o, em_pe)
				g_lado = (1 if pos.y > toque_o.y else -1) if em_pe else 0
				g_curso = [1.0, 0.35, 0.0][g_lado + 1]
		if modo == "palma":
			desl += d
			if pegou and g_lado == 0 and absf(d.y) > 0.0:
				g_lado = 1 if d.y > 0.0 else -1
			if g_lado != 0:
				if absf(d.y) > 0.002:
					g_lado = 1 if d.y > 0.0 else -1
				g_curso = clampf(g_curso + d.y / G_CURSO, 0.0, 1.0)
			if is_instance_valid(lista):
				l_pos -= d.y * l_k
				l_rast.append([relogio, l_pos])
				_poe_lista()
			emp = emp.lerp(d / maxf(get_process_delta_time(), 0.004) * 0.5, 0.5).limit_length(1.4)
		toque_a = pos
		var uv := _uv(pos)
		if uv.x < 0.0:
			return
		if modo != "?" and not is_instance_valid(lista) and not (toca_h == holo2 and seg == "livro"):
			toca_h.manda(uv, "move", uv - enviou)
			enviou = uv
		dedo_uv = uv
		solta_t = 0.0


# a lista que está debaixo do ponto (nenhuma: null)
func _lista(uv: Vector2) -> ScrollContainer:
	if toca_h == holo2:
		return livro2.rolo if seg == "livro" and is_instance_valid(livro2.rolo) else null
	# em cima do título também rola: a lista daquela tela é uma só
	var p := uv * Holo.TAM * Holo.NIT
	for x in holo.sv.find_children("*", "ScrollContainer", true, false):
		var sc: ScrollContainer = x
		if sc.is_visible_in_tree():
			var q := sc.get_global_transform().affine_inverse() * p
			if q.x >= 0.0 and q.x <= sc.size.x:
				return sc
	return null


func _pega_lista(uv: Vector2, em_pe: bool) -> void:
	lista = _lista(uv) if em_pe else null
	if lista == null:
		if toca_h == holo2 and seg == "livro":
			toca_h.manda(Vector2(-1, -1), "sobe")      # larga o botão que estava debaixo: isto é virar a página
		return
	# larga o que estava debaixo do dedo: rolar não é clicar
	lista.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	toca_h.manda(Vector2(-1, -1), "move")
	toca_h.manda(Vector2(-1, -1), "sobe")
	lista.propagate_notification(Control.NOTIFICATION_SCROLL_END)
	l_pos = lista.scroll_vertical
	# a folha é inclinada: a lista tem que andar o mesmo que o dedo anda NA FOLHA
	var h := get_viewport_rect().size.y
	var b := _uv(toque_o + Vector2(0, -h * 0.05))
	var c := _uv(toque_o + Vector2(0, h * 0.05))
	l_k = 900.0
	if b.x >= 0.0 and c.x >= 0.0:
		l_k = clampf((c.y - b.y) * Holo.TAM.y / 0.10, 400.0, 2400.0)


func _fim_lista() -> float:
	var b := lista.get_v_scroll_bar()
	return maxf(b.max_value - b.page, 0.0)


# põe a lista no lugar; passou da beirada, ela cede cada vez menos, como elástico
func _poe_lista() -> void:
	var fim := _fim_lista()
	var certo := clampf(l_pos, 0.0, fim)
	lista.scroll_vertical = roundi(certo)
	var x := l_pos - certo
	for q in lista.get_children():
		if q is Control and not q is ScrollBar:
			q.position.y = -lista.scroll_vertical - signf(x) * (1.0 - 1.0 / (absf(x) * 0.40 / lista.size.y + 1.0)) * lista.size.y


# ela anda sozinha: freia macio, e na beirada volta
func _desliza(dt: float) -> void:
	relogio += dt
	while l_rast.size() > 2 and relogio - l_rast[0][0] > 0.10:
		l_rast.pop_front()
	if lista == null:
		return
	if not is_instance_valid(lista):
		lista = null
		l_v = 0.0
		return
	if dedo >= 0 and modo == "palma":
		return
	var fora := l_pos - clampf(l_pos, 0.0, _fim_lista())
	if l_v == 0.0 and fora == 0.0:
		return
	l_pos += l_v * L_FREIO * (1.0 - exp(-dt / L_FREIO))
	l_v *= exp(-dt / (L_FREIO if fora == 0.0 else 0.06))
	if absf(l_v) < 14.0:
		l_v = 0.0
	if fora != 0.0:
		l_pos -= fora * (1.0 - exp(-11.0 * dt))
		if absf(fora) < 0.6 and l_v == 0.0:
			l_pos = clampf(l_pos, 0.0, _fim_lista())
	_poe_lista()


func _sobe(i: int, pos: Vector2) -> void:
	if i == joy:
		joy = -1
		main.joy_vec = Vector2.ZERO
	elif i == olho_i:
		olho_i = -1
	elif i == dedo2:
		dedo2 = -1
	elif i == dedo:
		dedo2 = -1
		var uv := _uv(pos)
		if uv.x >= 0.0:
			dedo_uv = uv
		dedo = -1
		solta_t = 0.0
		desl = Vector2.ZERO
		if modo == "?":
			modo = "ponta"            # soltou sem arrastar: era clique, e agora ele cutuca
		if toca_h == holo2 and seg == "livro" and modo == "palma" and not is_instance_valid(lista):
			var dx := (pos.x - toque_o.x) / get_viewport_rect().size.y
			var b: Button = livro2.next if dx < 0.0 else livro2.prev
			if absf(dx) > 0.10 and absf(dx) > absf(pos.y - toque_o.y) / get_viewport_rect().size.y and b.visible and not b.disabled:
				main.fx.sound("bipe", 2.0, -10.0)
				b.pressed.emit()
			return
		if modo == "palma" and is_instance_valid(lista):
			# a velocidade é a do último décimo de segundo: quem parou o dedo antes de soltar não joga a lista
			if l_rast.size() > 1 and relogio - l_rast[-1][0] < 0.06:
				l_v = clampf((l_rast[-1][1] - l_rast[0][1]) / maxf(relogio - l_rast[0][0], 0.016), -4200.0, 4200.0)
			if absf(l_v) < 60.0:
				l_v = 0.0
			l_rast = []
			pegou = false
			return
		pegou = false
		toca_h.manda(dedo_uv, "sobe")


# o direcional é o mesmo de sempre, no mesmo canto
func _desenha_joy() -> void:
	if bolso or saindo:
		return
	var s := get_viewport_rect().size
	var c := joy_o if joy >= 0 else Vector2(130, s.y - 130)
	var a := clampf(t * 3.0, 0.0, 1.0)
	draw_circle(c, 90.0, Color(1, 1, 1, 0.13 * a))
	draw_arc(c, 90.0, 0.0, TAU, 48, Color(_cor(), 0.55 * a), 2.5, true)
	draw_circle(c + main.joy_vec * 60.0, 35.0, Color(1, 1, 1, 0.5 * a))


# o fio que liga a bola escolhida ao painel
func _desenha() -> void:
	if saindo or t < 0.7:
		return
	var i := 0
	for q in ABAS.size():
		if ABAS[q][0] == aba:
			i = q
	var b: Button = bolas[i]
	var a: Vector2 = b.position + Vector2(76, 38)
	var x1 := caixa.position.x
	linha.draw_line(a + Vector2(3, 0), Vector2(x1, a.y), Color(AMBAR, 0.9), 3.0, true)
	linha.draw_colored_polygon(PackedVector2Array([Vector2(x1 - 12, a.y - 10), Vector2(x1 + 1, a.y), Vector2(x1 - 12, a.y + 10)]), AMBAR)


func _estilo(b: Button, ligado: bool, redondo := false) -> void:
	if not bolso:
		_estilo_claro(b, ligado, redondo)
		return
	for s in ["normal", "hover", "pressed", "disabled"]:
		var lig: bool = ligado or s == "pressed"
		if redondo:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Tema.VERM if lig else Color(Tema.TINTA, 0.88)
			sb.set_corner_radius_all(38)
			sb.set_content_margin_all(18)
			sb.set_border_width_all(3)
			sb.border_color = Tema.OURO if lig else Color(Tema.PAPEL, 0.55)
			b.add_theme_stylebox_override(s, sb)
		elif lig:
			b.add_theme_stylebox_override(s, Tema.lamina(Tema.VERM, 0.12, Tema.OURO))
		else:
			b.add_theme_stylebox_override(s, Tema.lamina(Color(Tema.FUNDO, 0.95 if s != "disabled" else 0.4), 0.12, Color(Tema.OURO, 0.5 if s != "disabled" else 0.0)))
	for s in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(s, Tema.PAPEL)
	b.add_theme_color_override("font_disabled_color", Color(Tema.APAGA, 0.5))
	for s in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		b.add_theme_color_override(s, Tema.PAPEL)


# cartão branco que se solta do vidro; escolhido, acende em laranja
func _estilo_claro(b: Button, ligado: bool, redondo: bool) -> void:
	for s in ["normal", "hover", "pressed", "disabled"]:
		var lig: bool = ligado or s == "pressed"
		var sb := StyleBoxFlat.new()
		sb.bg_color = AMBAR if lig else Color(1, 1, 1, 0.94 if s != "disabled" else 0.35)
		sb.anti_aliasing = true
		if redondo:
			sb.set_corner_radius_all(38)
			sb.set_content_margin_all(19)
			sb.set_border_width_all(4)
			sb.border_color = Color(1, 1, 1, 1) if lig else Color(0.80, 0.83, 0.88)
		else:
			sb.set_corner_radius_all(4)
			sb.set_content_margin_all(7)
			sb.content_margin_left = 12
			sb.content_margin_right = 12
			sb.border_width_bottom = 2
			sb.border_color = AMBAR.darkened(0.16) if lig else Color(0.80, 0.83, 0.88, 1.0 if s != "disabled" else 0.4)
		b.add_theme_stylebox_override(s, sb)
	var c := Color.WHITE if ligado else TINTA
	b.add_theme_color_override("font_color", c)
	b.add_theme_color_override("font_hover_color", c)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(TINTA, 0.42))
	var ci := Color.WHITE if ligado else Color(0.36, 0.40, 0.47)
	b.add_theme_color_override("icon_normal_color", ci)
	b.add_theme_color_override("icon_hover_color", ci)
	b.add_theme_color_override("icon_pressed_color", Color.WHITE)


func _l(txt: String, tam: int, cor := TINTA) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _b(txt: String, tam: Vector2, ligado: bool, f: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = tam
	b.mouse_filter = MOUSE_FILTER_PASS
	b.add_theme_font_size_override("font_size", 19)
	b.clip_text = true
	_estilo(b, ligado)
	b.pressed.connect(f)
	return b


func _aba(k: String, som := true) -> void:
	if saindo:
		return
	if som:
		main.fx.sound("bipe", 2.0, -10.0)
	match k:
		"livro", "mapa":
			_segunda(k)
			return
		"sair":
			_fecha()
			main._to_menu()
			return
	aba = k
	holo.espelha(k in ["equipar", "arsenal"] and not bolso)
	esp.modulate = Color.WHITE
	if k != "arsenal":
		if main.player.formas.provando:
			main.player.formas.prova("")
	if holo.espelho:
		esp.texture = holo.espelho.get_texture()
	_pinta_bolas()
	_enche()


func _enche() -> void:
	for c in corpo.get_children():
		c.queue_free()
	if aba == "arsenal" and not bolso:
		Arsenal.enche(self)
		return
	var topo := HBoxContainer.new()
	corpo.add_child(topo)
	nome = _l({"equipar": "Equipar" if not bolso else "Bolso", "online": "Jogar junto", "status": main.creator.hero_name()}.get(aba, "Ajustes"), 27)
	Tema.letra(nome, 31, Tema.PAPEL if bolso else TINTA, "titulo")
	nome.size_flags_horizontal = SIZE_EXPAND_FILL
	topo.add_child(nome)
	topo.add_child(_b("X", Vector2(52, 46), false, close_it))
	if bolso:
		for q in [["Três bolinhas de gude", "Uma lascada. É a que ganha."], ["Um barbante", "Serve para tudo, quando dá certo."], ["Uma moeda", "A Ione deu. Ainda não gastou."]]:
			var c := PanelContainer.new()
			c.add_theme_stylebox_override("panel", Tema.lamina(Color(Tema.FUNDO, 0.95), 0.0, Color(Tema.OURO, 0.5)))
			var cv := VBoxContainer.new()
			c.add_child(cv)
			cv.add_child(Tema.rotulo(q[0], 24, Tema.PAPEL, "titulo"))
			cv.add_child(Tema.rotulo(q[1], 18, Tema.APAGA))
			corpo.add_child(c)
		return
	var risco := ColorRect.new()
	risco.color = Color(TINTA, 0.25)
	risco.custom_minimum_size.y = 2
	corpo.add_child(risco)
	if aba == "equipar":
		_equipar()
	elif aba == "online":
		_online()
	elif aba == "status":
		_status()
	else:
		_ajustes()


func _equipar() -> void:
	var d: Dictionary = main.player.look
	# o capuz tem botão próprio: põe e tira sem procurar
	var cap: int = Look.ACESS.find("Capuz")
	var com: bool = int(d["acess"]) == cap or int(d.get("acess2", 0)) == cap
	var bc := _b("Tirar o capuz" if com else "Pôr o capuz", Vector2(0, 50), com, func(): _capuz(cap, com))
	corpo.add_child(bc)
	var fila := HFlowContainer.new()
	fila.add_theme_constant_override("h_separation", 6)
	fila.add_theme_constant_override("v_separation", 6)
	corpo.add_child(fila)
	for p in PARTES:
		fila.add_child(_b(p[1], Vector2(112, 44), p[0] == parte, func():
			parte = p[0]
			main.fx.sound("bipe", 2.2, -12.0)
			_enche.call_deferred()))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(sc)
	var g := GridContainer.new()
	g.columns = 4
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	sc.add_child(g)
	var L := nomes(parte)
	var arq := "res://texturas/minis/%s.webp" % ("acess" if parte == "acess2" else parte)
	var fotos: Texture2D = load(arq) if ResourceLoader.exists(arq) else null
	# o que está vestido vem primeiro, depois o que é dele, e por último o que ainda está com alguém
	var ordem: Array = []
	for i in range(1, L.size()):
		if L[i] == "Capuz":
			continue
		var dono: String = main.aventura.owner_of("acess:%d" % i) if parte.begins_with("acess") else ""
		ordem.append([(0 if int(d.get(parte, 0)) == i else 1) if dono == "" else 2, i, dono])
	ordem.sort()
	for q in ordem:
		var i: int = q[1]
		var dono: String = q[2]
		var tem: bool = int(d.get(parte, 0)) == i
		var b := _b(L[i] if dono == "" else "Com %s" % dono, Vector2(0, 56), tem, func(): _veste(parte, 0 if tem else i))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.disabled = dono != ""
		if fotos != null and dono == "":
			var at := AtlasTexture.new()
			at.atlas = fotos
			at.region = Rect2(i % 8 * 132, i / 8 * 132, 132, 132)
			b.icon = at
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.text = ""
			b.tooltip_text = L[i]
			for q2 in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
				b.add_theme_color_override(q2, Color.WHITE)
		else:
			var tx := _l(b.text, 16, Color(TINTA, 0.5 if dono != "" else 1.0))
			b.text = ""
			tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tx.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tx.mouse_filter = MOUSE_FILTER_IGNORE
			tx.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
			b.add_child(tx)
		b.custom_minimum_size = Vector2(0, 112)
		g.add_child(b)


func _status() -> void:
	var p = main.progress
	var F = main.ficha
	corpo.add_child(_l("Nível %d" % p.level, 22, Color(0.74, 0.38, 0.0)))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	bar.add_theme_stylebox_override("background", C.style(Color(0.80, 0.83, 0.88), 3))
	bar.add_theme_stylebox_override("fill", C.style(AMBAR, 3))
	bar.max_value = p.need()
	bar.value = p.xp
	corpo.add_child(bar)
	corpo.add_child(_l("%d de %d de experiência.  %s" % [p.xp, p.need(), ("%d ponto%s para usar" % [p.points, "" if p.points == 1 else "s"]) if p.points > 0 else "Sem pontos agora"], 17))
	var now: Dictionary = F.valores()
	for r in F.ROWS:
		var h := HBoxContainer.new()
		h.size_flags_vertical = SIZE_EXPAND_FILL
		h.add_theme_constant_override("separation", 10)
		corpo.add_child(h)
		var c := ColorRect.new()
		c.color = (r[2] as Color).darkened(0.12)
		c.custom_minimum_size = Vector2(5, 0)
		h.add_child(c)
		var a := _l("%s  %d" % [r[1], p.lv[r[0]]], 21)
		a.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(_l(now[r[0]], 21, Color(TINTA, 0.75)))
		var k: String = r[0]
		var b := _b("+", Vector2(64, 44), p.points > 0, func():
			F._add(k)
			_enche.call_deferred())
		b.disabled = p.points <= 0
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(b)


func _capuz(cap: int, com: bool) -> void:
	var d: Dictionary = main.player.look
	if com:
		_veste("acess" if int(d["acess"]) == cap else "acess2", 0)
	else:
		# entra no lugar vazio; com os dois cheios, sai o segundo
		_veste("acess" if int(d["acess"]) == 0 else "acess2", cap)


func _veste(k: String, i: int) -> void:
	var pl = main.player
	var d: Dictionary = pl.look.duplicate()
	d[k] = i
	var v: float = pl.hp
	var s: float = pl.stamina
	pl.set_look(d)
	main.online.trocou_roupa()
	holo.marca.call_deferred()
	pl.hp = v
	pl.stamina = s
	main.creator.d = d
	Look.save(d)
	varre = 0.0
	main.fx.sound("pano", 1.1, -2.0)
	main.fx.sound("bipe", 2.4, -12.0)
	main.fx.ring(pl.global_position + Vector3(0, 0.15, 0), Color(1.0, 0.82, 0.45, 0.9), 1.6, 0.5)
	main.ajustes.buzz(18)
	_enche.call_deferred()


# ---------- jogar junto: criar sala, digitar o código, e a lista de aliados
var digita := false
var codigo := ""
func _online() -> void:
	var o = main.online
	o.mudou = func():
		if visible and aba == "online" and not saindo:
			_enche.call_deferred()
	if o.estado == "":
		if digita:
			_teclado()
			return
		corpo.add_child(_texto("Um cria a sala e passa o código. O outro digita. Os dois ficam no mesmo mundo."))
		corpo.add_child(_b("Criar sala", Vector2(0, 64), true, func(): o.cria()))
		corpo.add_child(_b("Entrar com código", Vector2(0, 64), false, func():
			digita = true
			codigo = ""
			_enche.call_deferred()))
		if o.aviso != "":
			corpo.add_child(_texto(o.aviso))
		return
	digita = false
	var c := _l("Sala  %s %s" % [o.codigo.left(3), o.codigo.right(3)], 34)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(c)
	if not o.ligado():
		corpo.add_child(_texto(o.aviso))
	elif o.aliados.is_empty():
		corpo.add_child(_texto("Passe esse número para o seu amigo. Ele abre este menu, toca em Entrar com código e digita."))
	for id in o.aliados:
		var al: Dictionary = o.aliados[id]
		var topo := HBoxContainer.new()
		var cor := ColorRect.new()
		cor.color = o.cor(id)
		cor.custom_minimum_size = Vector2(8, 34)
		topo.add_child(cor)
		topo.add_child(_l("  %s   nível %d%s" % [al["nome"], al["nivel"], "" if al.get("eu_v", 0) + al.get("ele_v", 0) == 0 else "     X1: você %d x %d" % [al.get("eu_v", 0), al.get("ele_v", 0)]], 21))
		corpo.add_child(topo)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 7)
		corpo.add_child(fila)
		var ir := _b("Ir até ele", Vector2(0, 54), false, func():
			_fecha()
			o.vai_ate(id))
		var du := _b("Parar o X1" if o.duelo == id else ("Aceitar X1" if o.pedido == id else ("Esperando..." if o.pedi == id else "Chamar pro X1")), Vector2(0, 54), o.pedido == id, func():
			_fecha()
			if o.duelo == id:
				o.larga()
			else:
				o.chama(id))
		for b in [ir, du]:
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			fila.add_child(b)
	corpo.add_child(_b("Sair da sala", Vector2(0, 50), false, func(): o.sai()))


func _texto(s: String) -> Label:
	var l := _l(s, 18, Color(TINTA, 0.8))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _teclado() -> void:
	var v := _l((codigo + "______").left(6).insert(3, " "), 40)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(v)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	corpo.add_child(g)
	for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Voltar", "0", "Apagar"]:
		var b := _b(k, Vector2(0, 56), false, func():
			match k:
				"Voltar": digita = false
				"Apagar": codigo = codigo.left(-1)
				_: codigo = (codigo + k).left(6)
			if codigo.length() == 6:
				digita = false
				main.online.entra(codigo)
			_enche.call_deferred())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		g.add_child(b)


static var pino: ImageTexture
var toques := 0
var atalho := false       # sete toques na versão: aparece a troca de raça
func _ajustes() -> void:
	var a = main.ajustes
	if atalho:
		corpo.add_child(_l("Raça", 22))
		var rf := GridContainer.new()
		rf.columns = 4
		rf.add_theme_constant_override("h_separation", 7)
		rf.add_theme_constant_override("v_separation", 7)
		corpo.add_child(rf)
		for r in Look.RACES:
			var b := _b(Look.RACE_NAME[r], Vector2(0, 46), main.player.race == r, func():
				main.player.troca_raca(r)
				holo.marca.call_deferred()
				main.fx.sound("ki_abre", 1.1, -4.0)
				_enche.call_deferred())
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			rf.add_child(b)
	for r in [] if atalho else [["Música", "musica", 0.0, 1.0], ["Efeitos", "efeitos", 0.0, 1.0], ["Vozes", "voz", 0.0, 1.0], ["Câmera", "camera", 0.4, 2.0]]:
		var h := HBoxContainer.new()
		var l := _l(r[0], 20)
		l.custom_minimum_size.x = 120
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = r[2]
		s.max_value = r[3]
		s.step = 0.05
		s.value = a.v[r[1]]
		s.custom_minimum_size = Vector2(0, 46)
		s.size_flags_horizontal = SIZE_EXPAND_FILL
		for q in [["slider", Color(0.74, 0.77, 0.83)], ["grabber_area", AMBAR], ["grabber_area_highlight", AMBAR]]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = q[1]
			sb.set_corner_radius_all(3)
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
			s.add_theme_stylebox_override(q[0], sb)
		if pino == null:
			pino = Tema.bola(30, AMBAR)
		for q in ["grabber", "grabber_highlight"]:
			s.add_theme_icon_override(q, pino)
		s.value_changed.connect(func(x):
			a.v[r[1]] = x
			a.save()
			main._layout())
		h.add_child(s)
		corpo.add_child(h)
	corpo.add_child(_l("Gráficos", 22))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 7)
	corpo.add_child(fila)
	for i in 4:
		var b := _b(["Baixo", "Médio", "Alto", "Ultra"][i], Vector2(0, 52), not main.pessoal() and main.escolhido == i, func():
			main.set_gfx(i)
			_enche.call_deferred())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		fila.add_child(b)
	corpo.add_child(_l("Quadros por segundo", 22))
	var fq := HBoxContainer.new()
	fq.add_theme_constant_override("separation", 7)
	corpo.add_child(fq)
	for i in 3:
		var b := _b(["30", "60", "Máximo da tela"][i], Vector2(0, 52), main.quadros() == i, func():
			main.poe_quadros(i)
			_enche.call_deferred())
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		fq.add_child(b)
	corpo.add_child(_l("O resto dos ajustes fica no menu inicial.", 16, Color(TINTA, 0.65)))
	corpo.add_child(_b("Versão " + str(ProjectSettings.get_setting("application/config/version", "")), Vector2(180, 40), false, func():
		toques += 1
		if toques == 7:
			toques = 0
			main.espadas.todas()
			main.fx.sound("lam_saca", 0.8, 2.0)
			main.dons.tudo()
			atalho = true
			_enche.call_deferred()
			main._msg("Todas as espadas, poderes e transformações estão no Arsenal.", 4.0)))


# a câmera: por cima do ombro para ler; andando, recua e mostra o corpo inteiro com a folha na frente
func frame(delta: float) -> bool:
	if not visible:
		return false
	var pl = main.player
	var c: Camera3D = main.camera
	var k: float = pl.model.scale.y
	if bolso:
		var fb: Vector3 = -pl.global_transform.basis.z
		var mid: Vector3 = pl.global_position + Vector3(0, 1.0 * k, 0)
		c.global_position = mid + fb * 4.4
		c.look_at(mid - fb.cross(Vector3.UP) * 1.3, Vector3.UP)
		c.fov = 42.0
		return true
	var anda: bool = main.joy_vec.length() > 0.15 and dedo < 0 and solta_t > 0.35
	longe = move_toward(longe, 1.0 if anda else 0.0, delta * (1.5 if anda else 2.4))
	var u := smoothstep(0.0, 1.0, longe)
	var f := Vector3(-sin(cy), 0, -cos(cy))
	var r := f.cross(Vector3.UP)
	var o := pe
	var de := o + (Vector3(0, 1.50, 0) - f * 1.02 + r * 0.76) * k
	var pa := o + (Vector3(0, 1.255, 0) + f * 0.66 + r * 0.33) * k
	de = de.lerp(o + (Vector3(0, 1.72, 0) - f * 2.35 + r * 0.66) * k, u)
	pa = pa.lerp(o + (Vector3(0, 1.10, 0) + f * 0.9 + r * 0.34) * k, u)
	# com as duas abertas a câmera recua e abre para caberem
	var v := smoothstep(0.0, 1.0, seg_v)
	de += (SEG_DE.x * f + SEG_DE.y * r) * k * v
	pa += (SEG_PA.x * f + SEG_PA.y * r) * k * v
	de.y += cp * lerpf(0.75, 1.6, u) * k
	pa.y -= cp * 0.55 * k
	# parede ou barranco atrás: a câmera chega mais perto
	var ini: Vector3 = o + (Vector3(0, 1.45, 0) + r * 0.25) * k
	var q := PhysicsRayQueryParameters3D.create(ini, de, 1)
	q.exclude = [pl.get_rid()]
	var hit: Dictionary = pl.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		de = ini.lerp(hit["position"], 0.90)
	de.y = maxf(de.y, main.world.ground(de.x, de.z) + 0.35)
	var ab := smoothstep(0.0, 0.40, t) if not saindo else 1.0
	if t <= delta * 1.5 and not saindo:
		cam0 = c.global_transform
		fov0 = c.fov
	if ab < 1.0:
		# dá a volta por fora: em linha reta a câmera passava por dentro da cabeça dele
		var a0: Vector3 = cam0.origin - o
		var a1 := de - o
		var g := lerp_angle(atan2(a0.x, a0.z), atan2(a1.x, a1.z), ab)
		var raio := lerpf(Vector2(a0.x, a0.z).length(), Vector2(a1.x, a1.z).length(), ab) + sin(ab * PI) * 0.35
		de = o + Vector3(sin(g) * raio, lerpf(a0.y, a1.y, ab), cos(g) * raio)
		pa = (o + Vector3(0, 1.35 * k, 0)).lerp(pa, ab)
	c.global_transform = Transform3D(Basis.IDENTITY, de).looking_at(pa, Vector3.UP)
	# tela menos comprida: abre a lente para a folha caber inteira de lado
	var tl := get_viewport_rect().size
	var fv := rad_to_deg(2.0 * atan(tan(deg_to_rad(20.5)) * maxf(1.0, 2.12 * tl.y / maxf(tl.x, 1.0))))
	c.fov = lerpf(fov0, lerpf(fv, maxf(50.0, fv), u), ab)
	c.h_offset = 0.0
	c.v_offset = 0.0
	# é daqui que sai "para a frente" do direcional
	main.cam_yaw = cy
	if aba == "equipar" or aba == "arsenal" and ars == "formas":
		_espelho(pl, k)
		if seg == "":
			holo.espelho.render_target_update_mode = SubViewport.UPDATE_ONCE if Engine.get_process_frames() % 2 == 0 else SubViewport.UPDATE_DISABLED
	return true


const SEG_DE := Vector2(-0.52, 0.26)
const SEG_PA := Vector2(0.0, 0.73)
var cam0 := Transform3D.IDENTITY
var fov0 := 65.0
# o rosto dele na folha: de perto quando a peça é de rosto, de costas quando é de costas
func _espelho(pl, k: float) -> void:
	var perto := 1.0 if parte in ["acess", "acess2", "extra", "pescoco"] and aba == "equipar" else 0.0
	foco = lerpf(foco, perto, 0.12)
	giro = lerp_angle(giro, PI if parte == "acc" and aba == "equipar" else 0.0, 0.10)
	var f: Vector3 = (-pl.global_transform.basis.z).rotated(Vector3.UP, giro)
	var mid: Vector3 = pl.global_position + Vector3(0, lerpf(0.98, 1.46, foco) * k, 0)
	holo.esp_cam.fov = 40.0
	holo.esp_cam.global_position = mid + f * lerpf(2.75, 1.25, foco) * k + Vector3(0, 0.05, 0)
	holo.esp_cam.look_at(mid, Vector3.UP)

var foco := 0.0
var giro := 0.0
