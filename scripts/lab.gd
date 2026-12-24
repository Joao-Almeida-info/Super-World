extends Node
# Laboratório: o celular mede sozinho quanto cada parte do desenho custa e manda o resultado.
# Só funciona com o botão ligado nos ajustes (ou quando a pessoa manda rodar o Raio-X). Só números de desempenho, nada pessoal.
const Anime = preload("res://scripts/anime.gd")
const URL := "https://croemtmpeadihjgkjjgs.supabase.co/rest/v1/"
const CHAVE := "sb_publishable_o8eZD9ySjgHkUJ4TLZlJMQ_ubh4E2or"      # chave pública: só deixa enviar medida e ler ajuste
const PARTES := ["nitidez", "sombra", "nuvem", "serra", "arvore", "grama", "contorno", "gente", "lugar", "msaa", "tela", "chao_longe", "corpo", "fisica"]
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
var painel: Label
var volta := {}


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


func _process(_d: float) -> void:
	var agora := Time.get_ticks_usec()
	if ult > 0:
		soma[2] += agora - ult
		soma[3] += 1
	ult = agora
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


func _tira() -> Dictionary:
	var n := maxf(soma[3], 1.0) * 1000.0
	var m := {"ms": snappedf(soma[2] / n, 0.01), "contas": snappedf(soma[0] / n, 0.01), "envio": snappedf(soma[1] / n, 0.01), "des": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "tri": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)}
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
			Anime.sem_traco = not sim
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
		"fisica":
			Engine.physics_ticks_per_second = 60 if sim else 30


func raio_x() -> void:
	if rodando:
		return
	rodando = true
	var w = main.world
	volta = {"p": w.to_abs(main.player.global_position), "g": main.gfx, "f": main.player.flying}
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
	for cena in ["vila", "mato"]:
		var alvo: Vector2 = w.nearest("vila", w.spawn)["pos"] + Vector2(-4.5, 12) if cena == "vila" else w.spawn + Vector2(700, 300)
		main.travel(alvo)
		main.player.flying = false
		main.cam_yaw = 0.6
		main.cam_pitch = -0.12
		painel.text = "RAIO-X: preparando %s... pode largar o celular" % ("a vila" if cena == "vila" else "o mato")
		await get_tree().create_timer(5.0, true, false, true).timeout
		var r := {"base": await _mede()}
		var i := 0
		for k in PARTES:
			i += 1
			painel.text = "RAIO-X %d de %d: medindo sem %s" % [i + (PARTES.size() if cena == "mato" else 0), PARTES.size() * 2, k.replace("_", " ")]
			parte(k, false, 0.0)
			r[k] = await _mede()
			parte(k, true, 1.0)
		r["base2"] = await _mede()
		tudo[cena] = r
		resumo += "%s: %.0f FPS. " % [cena.capitalize(), 1000.0 / maxf(r["base"]["ms"], 1.0)]
	manda("raiox", tudo)
	DisplayServer.clipboard_set("RAIOX " + JSON.stringify(tudo))
	var f := FileAccess.open("user://raiox.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(tudo))
	painel.text = resumo + "\nPronto! Resultado enviado (e copiado, se a internet falhar)."
	main.set_gfx(volta["g"])
	main.travel(volta["p"])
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
