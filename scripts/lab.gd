extends Node
# Laboratório: o celular mede sozinho quanto cada parte do desenho custa e manda o resultado.
# Só funciona com o botão ligado nos ajustes (ou quando a pessoa manda rodar o Raio-X). Só números de desempenho, nada pessoal.
static var medindo = null      # o mesmo dicionário, visto de qualquer boneco
const URL := "https://croemtmpeadihjgkjjgs.supabase.co/rest/v1/"
const CHAVE := "sb_publishable_o8eZD9ySjgHkUJ4TLZlJMQ_ubh4E2or"      # chave pública: só deixa enviar medida e ler ajuste
const PARTES := ["nitidez", "sombra", "nuvem", "serra", "arvore", "grama", "contorno", "gente", "lugar", "msaa", "tela", "chao_longe", "corpo", "fisica", "lente", "meio", "p_chao", "p_longe", "p_mar", "p_obra", "p_serra", "p_arvore", "p_tufo", "p_ceu"]
# as do Raio-X: "p_" troca a pintura por cor chapada, e a diferença é o preço dela
const RAIOX := ["nitidez", "msaa", "nuvem", "lente", "meio", "p_chao", "p_longe", "p_mar", "p_obra", "p_serra", "p_arvore", "p_tufo", "p_ceu", "gente", "corpo", "tela"]
# paisagem e vila levam a bateria inteira; o resto mede o essencial, com tudo em movimento
const CURTO := ["nitidez", "msaa", "nuvem", "meio"]
const CENAS := [["vila", "a vila", true], ["paisagem", "a paisagem", true], ["mato", "o mato", false], ["voo", "o voo", false], ["luta", "a luta", false]]
var piloto := ""
var golpe_t := 0
const PLANO = preload("res://shaders/plano.gdshader")
var pintura := {}
var main
var fora := {}              # o que está desligado agora
var rodando := false
var sessao := ""
var envia: HTTPRequest
var pede: HTTPRequest
var fila: Array = []
var versao := -1
var junta := 0.0
var t_pede := 0.0
var soma := [0, 0, 0, 0]
var ult := 0
var pior := 0
var painel: Label
var volta := {}
var prof = null            # dicionário só durante a medida; nulo não custa nada
var marco_t := 0
func marca(n: String) -> void:
	var a := Time.get_ticks_usec()
	if n != "":
		prof[n] = prof.get(n, 0) + a - marco_t
	marco_t = a


func _ready() -> void:
	sessao = "%08x" % (randi() & 0xffffffff)
	envia = HTTPRequest.new()
	envia.timeout = 10.0
	add_child(envia)
	envia.request_completed.connect(func(_r, code, _h, _b):
		if code in [200, 201] and not fila.is_empty():
			fila.pop_front()
		if code in [200, 201]:
			_solta())
	pede = HTTPRequest.new()
	pede.timeout = 8.0
	add_child(pede)
	pede.request_completed.connect(_ordem)


func ligado() -> bool:
	return main.ajustes.v["lab"] > 0.5


func manda(tipo: String, d: Dictionary) -> void:
	fila.append(JSON.stringify({"sessao": sessao, "tipo": tipo, "dados": d}))
	if fila.size() > 12:
		fila.pop_front()
	_solta()


func _solta() -> void:
	if fila.is_empty() or envia.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	envia.request(URL + "sw_medidas", ["apikey: " + CHAVE, "Content-Type: application/json", "Prefer: return=minimal"], HTTPClient.METHOD_POST, fila[0])


# ajuste mandado de fora: só nomes conhecidos, só números, só enquanto o jogo está aberto
func _ordem(_r: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
	var v = JSON.parse_string(b.get_string_from_utf8()) if code == 200 else null
	if not v is Array or v.is_empty() or int(v[0].get("versao", 0)) == versao:
		return
	var primeira := versao < 0
	versao = int(v[0]["versao"])
	var o = v[0].get("ordens", {})
	if not o is Dictionary or rodando:
		return
	for k in PARTES:
		if o.has(k):
			parte(k, float(o[k]) > 0.0, float(o[k]))
	if not primeira and float(o.get("raiox", 0)) > 0.0:
		raio_x()


# o engasgo de cada parte: média boa esconde o quadro ruim
var pico := {}
var visto := {}
func _picos() -> void:
	for k in medindo:
		if k == "_quadros":
			continue
		var d: int = medindo[k] - visto.get(k, 0)
		visto[k] = medindo[k]
		pico[k] = maxi(pico.get(k, 0), d)


func _process(_d: float) -> void:
	if medindo != null:
		_picos()
	var agora := Time.get_ticks_usec()
	if ult > 0:
		soma[2] += agora - ult
		pior = maxi(pior, agora - ult)
		soma[3] += 1
	ult = agora
	if rodando:
		_pilota()
	if not ligado() or rodando or not main.started:
		return
	var dt: float = (agora - int(junta)) / 1000000.0
	if dt > 10.0:
		if junta > 0.0:
			var m := _tira()
			m["onde"] = "voo" if main.player.flying else ("luta" if is_instance_valid(main.enemy) else "chao")
			m["nitidez"] = main.nitidez
			m["gfx"] = main.gfx
			manda("jogo", m)
		else:
			_tira()
		junta = agora
		if pede.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
			pede.request(URL + "sw_ajustes?id=eq.1&select=versao,ordens", ["apikey: " + CHAVE])


# no teste ninguém segura o celular: o jogo voa e luta sozinho, e ninguém morre
func _pilota() -> void:
	var p = main.player
	p.hp = p.max_hp
	p.ki = p.max_ki
	p.stamina = p.max_stamina
	if piloto == "voo":
		p.velocity = p.velocity.lerp(Vector3(-55, 0, 24), 0.08)
		if p.altitude() < 45.0:
			p.velocity.y = 14.0
		main.joy_vec = Vector2(0, -1)
	elif piloto == "luta" and is_instance_valid(main.enemy):
		main.enemy.hp = main.enemy.max_hp
		main.joy_vec = Vector2(0, -0.4)
		if Time.get_ticks_msec() - golpe_t > 420:
			golpe_t = Time.get_ticks_msec()
			p.on_button("atk" if randf() < 0.75 else "blast")
	else:
		main.joy_vec = Vector2.ZERO


func _tira() -> Dictionary:
	var n := maxf(soma[3], 1.0) * 1000.0
	var m := {"ms": snappedf(soma[2] / n, 0.01), "contas": snappedf(soma[0] / n, 0.01), "envio": snappedf(soma[1] / n, 0.01), "des": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "tri": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)}
	m["pior"] = snappedf(pior / 1000.0, 0.1)
	pior = 0
	soma = [0, 0, 0, 0]
	return m


# liga ou desliga uma parte do desenho
func parte(k: String, sim: bool, valor := 1.0) -> void:
	if sim:
		fora.erase(k)
	else:
		fora[k] = true
	var w = main.world
	match k:
		"nitidez":
			main.nitidez = clampf(valor, 0.35, 1.0) if valor > 0.0 else 0.5
			main._aplica_nitidez()
		"sombra":
			w.sun.shadow_enabled = sim and main.gfx > 0
		"arvore":
			for c in w.chunks.values():
				for x in c.get_children():
					if x is GeometryInstance3D and x.material_override == w.tree_mat:
						x.visible = sim
		"grama":
			w.campo.visible = sim
			for c in w.chunks.values():
				for x in c.get_children():
					if x is GeometryInstance3D and x.material_override == w.tuft_mat:
						x.visible = sim
		"contorno":
			load("res://scripts/anime.gd").sem_traco = not sim
			if main.player.an:
				main.player.an.perto = -1
				main.player.an.longe(0)
		"gente":
			for c in main.places.find_children("*", "CharacterBody3D", true, false):
				c.visible = sim
				c.process_mode = Node.PROCESS_MODE_INHERIT if sim else Node.PROCESS_MODE_DISABLED
		"lugar":
			for c in main.places.get_children():
				if c is Node3D and not c is CharacterBody3D:
					c.visible = sim
		"msaa":
			get_viewport().msaa_3d = Viewport.MSAA_2X if sim else Viewport.MSAA_DISABLED
		"tela":
			main.hud.modulate.a = 1.0 if sim else 0.0
			main.hud.visible = sim
		"chao_longe":
			w.mid_mesh.visible = sim
			w.far_mesh.visible = sim
		"corpo":
			main.player.model.visible = sim
		"lente":
			main.lens.modulate.a = 1.0 if sim else 0.0
		"meio":
			get_viewport().disable_3d = not sim
		"p_chao":
			_plano([w.ground_mat], sim)
		"p_longe":
			_plano([w.mid_mat, w.far_mat], sim)
		"p_mar":
			_plano([w.sea_mat], sim)
		"p_obra":
			_plano([w.prop_mat], sim)
		"p_serra":
			_plano([main.serra.mat], sim)
		"p_arvore":
			_plano([w.tree_mat], sim)
		"p_tufo":
			_plano([w.tuft_mat, w.campo.mat], sim)
		"p_ceu":
			w.env.background_mode = Environment.BG_SKY if sim else Environment.BG_COLOR
		"fisica":
			Engine.physics_ticks_per_second = 30 if sim else 15


func _plano(l: Array, sim: bool) -> void:
	for m in l:
		if not pintura.has(m):
			pintura[m] = m.shader
		m.shader = pintura[m] if sim else PLANO


func raio_x() -> void:
	if rodando:
		return
	rodando = true
	var w = main.world
	volta = {"p": w.to_abs(main.player.global_position), "g": main.escolhido, "f": main.player.flying}
	main.locked = true
	main.joy_vec = Vector2.ZERO
	if painel == null:
		painel = Label.new()
		painel.add_theme_font_size_override("font_size", 26)
		painel.add_theme_constant_override("outline_size", 8)
		painel.add_theme_color_override("font_outline_color", Color.BLACK)
		painel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		main.ui.add_child(painel)
		painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		painel.offset_left = -600
		painel.offset_right = 600
		painel.offset_top = 230
	painel.visible = true
	main.set_gfx(3)
	var tudo := {"modelo": OS.get_model_name(), "placa": RenderingServer.get_video_adapter_name(), "versao": str(ProjectSettings.get_setting("application/config/version", "")), "build": Engine.get_meta("sw_build", 0), "tela": "%dx%d" % [get_viewport().size.x, get_viewport().size.y], "hz": DisplayServer.screen_get_refresh_rate(), "nucleos": OS.get_processor_count()}
	var resumo := ""
	var total := 0
	for q in CENAS:
		total += (RAIOX.size() if q[2] else CURTO.size())
	var i := 0
	for q in CENAS:
		var cena: String = q[0]
		var lista: Array = RAIOX if q[2] else CURTO
		piloto = ""
		main._remove_enemy()
		var alvo: Vector2 = w.nearest("vila", w.spawn)["pos"] + Vector2(-4.5, 12) if cena == "vila" else w.spawn + Vector2(700, 300)
		main.travel(alvo)
		main.player.flying = cena in ["paisagem", "voo"]
		if main.player.flying:
			main.player.global_position.y += 70.0
		main.cam_yaw = 0.6
		main.cam_pitch = -0.12
		painel.text = "RAIO-X: preparando %s... pode largar o celular" % q[1]
		if cena == "luta":
			main.fight = {"kind": "emboscada", "left": 0, "id": ""}
			main._spawn_enemy()
		if cena in ["voo", "luta"]:
			piloto = cena
		await get_tree().create_timer(5.0 if q[2] else 4.0, true, false, true).timeout
		var r := {"base": await _mede()}
		for k in lista:
			i += 1
			painel.text = "RAIO-X %d de %d, %s: medindo sem %s" % [i, total, q[1], k.replace("_", " ")]
			parte(k, false, 0.0)
			r[k] = await _mede()
			parte(k, true, 1.0)
		r["base2"] = await _mede()
		# no processador: quem gasta o quê, por quadro
		prof = {}
		pico = {}
		visto = {}
		medindo = prof
		await get_tree().create_timer(1.5, true, false, true).timeout
		var pp: Dictionary = prof
		prof = null
		medindo = null
		var nq := maxf(pp.get("_quadros", 1), 1.0)
		for k in pp:
			pp[k] = snappedf(pp[k] / nq / 1000.0, 0.01) if k != "_quadros" else pp[k]
		var pk := {}
		for k in pico:
			if pico[k] > 1500:
				pk[k] = snappedf(pico[k] / 1000.0, 0.1)
		pp["pico"] = pk
		pp["fis"] = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		pp["passos"] = Engine.physics_ticks_per_second
		r["prof"] = pp
		# a mesma cena no Alto: é nele que a meta é 60
		painel.text = "RAIO-X: %s no gráfico Alto" % q[1]
		main.set_gfx(2)
		await get_tree().create_timer(1.2, true, false, true).timeout
		r["alto"] = await _mede()
		parte("nitidez", false, 0.0)
		r["alto_meia"] = await _mede()
		parte("nitidez", true, 1.0)
		main.set_gfx(3)
		tudo[cena] = r
		manda("raiox", {"cena": cena, "modelo": tudo["modelo"], "build": tudo["build"], "tela": tudo["tela"], "r": r})
		resumo += "%s: %.0f FPS. " % [cena.capitalize(), 1000.0 / maxf(r["base"]["ms"], 1.0)]
	piloto = ""
	main._remove_enemy()
	main.fight = {}
	DisplayServer.clipboard_set("RAIOX " + JSON.stringify(tudo))
	var f := FileAccess.open("user://raiox.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(tudo))
	painel.text = resumo + "\nPronto! Resultado enviado (e copiado, se a internet falhar)."
	main.set_gfx(volta["g"])
	main.travel(volta["p"])
	main.player.flying = volta["f"]
	main.locked = false
	rodando = false
	junta = 0.0
	await get_tree().create_timer(7.0, true, false, true).timeout
	painel.visible = false


func _mede() -> Dictionary:
	main.nitidez = main.nitidez if fora.has("nitidez") else 1.0
	main._aplica_nitidez()
	main.fight_wait = 99.0
	await get_tree().create_timer(0.7, true, false, true).timeout
	_tira()
	await get_tree().create_timer(1.1, true, false, true).timeout
	return _tira()
