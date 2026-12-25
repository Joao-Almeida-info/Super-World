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
		var feito: bool = code in [200, 201] or code >= 400 and code < 500      # recusado não adianta insistir: trancava a fila
		if feito and not fila.is_empty():
			fila.pop_front()
		if feito:
			_solta())
	pede = HTTPRequest.new()
	pede.timeout = 8.0
	add_child(pede)
	pede.request_completed.connect(_ordem)


func ligado() -> bool:
	return main.ajustes.v["lab"] > 0.5


func manda(tipo: String, d: Dictionary) -> void:
	fila.append(JSON.stringify({"sessao": sessao, "tipo": tipo, "dados": d}))
	if fila.size() > 60:
		fila.pop_front()
	_solta()


func _solta() -> void:
	if envia == null or fila.is_empty() or envia.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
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
	quadro.clear()
	for k in medindo:
		if k == "_quadros":
			continue
		var d: int = medindo[k] - visto.get(k, 0)
		visto[k] = medindo[k]
		pico[k] = maxi(pico.get(k, 0), d)
		if d > 0:
			quadro[k] = d


# ---------------------------------------------------------------- GRAVADOR: a pessoa joga normal e o celular anota tudo
# Por segundo: tempo do quadro dividido em contas, envio e placa, onde ele está, o que está na tela.
# Por travada: quanto durou, quem gastou, e o que tinha acabado de acontecer.
var gravando := 0.0          # segundos que faltam
var grav_total := 0.0
var grav_ini := 0
var seg := {}                # o segundo sendo somado
var segs: Array = []
var trav: Array = []
var fita: Array = []         # acontecimentos com hora
var geral := {}
var media := 25.0
var parte_n := 0
var teste_t := 20.0          # de vez em quando meia nitidez por um instante: diz quanto do peso é da placa
var teste := 0
var teste_soma := [0.0, 0, 0.0, 0]
var tag: Label
var bloco_n := 0
var gfx_era := -1


func nota(n: String) -> void:
	if gravando > 0.0:
		fita.append([Time.get_ticks_msec() - grav_ini, n])
		if fita.size() > 40:
			fita.pop_front()


var teste_q := 2
var ab := {}                 # teste -> [antes, durante, quadros]: quanto cada coisa pesa de verdade neste celular
var ab_antes := 0.0
func _fino(v: float) -> void:
	for m in [main.world.ground_mat, main.world.mid_mat, main.world.far_mat]:
		m.set_shader_parameter("fino", v)


func grava(minutos: float) -> void:
	if rodando or gravando > 0.0:
		return
	gravando = minutos * 60.0
	grav_total = gravando
	grav_ini = Time.get_ticks_msec()
	seg = {}
	segs = []
	trav = []
	fita = []
	geral = {"n": 0, "us": 0, "lentos": 0, "travas": 0, "pior": 0.0, "quem": {}, "onde": {}}
	parte_n = 0
	teste_t = 20.0
	teste = 0
	teste_soma = [0.0, 0, 0.0, 0]
	ab = {}
	media = 25.0
	gfx_era = main.gfx
	prof = {}
	pico = {}
	visto = {}
	medindo = prof
	soma = [0, 0, 0, 0]
	if tag == null:
		tag = Label.new()
		tag.add_theme_font_size_override("font_size", 20)
		tag.add_theme_constant_override("outline_size", 6)
		tag.add_theme_color_override("font_outline_color", Color.BLACK)
		tag.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
		main.ui.add_child(tag)
		tag.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		tag.offset_top = -34
		tag.offset_left = 18
	tag.visible = true
	var w = main.world
	manda("gravacao_ini", {"modelo": OS.get_model_name(), "build": Engine.get_meta("sw_build", 0), "tela": "%dx%d" % [get_viewport().size.x, get_viewport().size.y], "gfx": main.gfx, "escolhido": main.escolhido, "adapta": main.ajustes.v["adapta"], "planeta": w.planet, "minutos": minutos, "hz": DisplayServer.screen_get_refresh_rate()})


func _onde() -> String:
	var p = main.player
	if main.talking or main.corte.kind != "":
		return "cena"
	if is_instance_valid(main.enemy):
		return "luta voando" if p.flying else "luta"
	if p.flying:
		return "voo rápido" if p.velocity.length() > 60.0 else "voo"
	if p.lua != null and p.lua.fase > 0:
		return "salto"
	return "correndo" if p.velocity.length() > 6.0 else ("andando" if p.velocity.length() > 0.6 else "parado")


func _anota(us: int) -> void:
	var ms := us / 1000.0
	var contas: float = soma[0] / 1000.0
	var envio: float = soma[1] / 1000.0
	soma[0] = 0
	soma[1] = 0
	if Time.get_ticks_msec() - grav_ini < 2500 and geral["n"] == 0:
		return      # a chegada ao mapa não é o jogo
	gravando -= us / 1000000.0
	var p = main.player
	# mudanças que explicam travada
	if main.gfx != gfx_era:
		nota("gráfico %d para %d" % [gfx_era, main.gfx])
		gfx_era = main.gfx
	var nb: int = main.world.chunks.size() + main.world.pending.size()
	if nb != bloco_n:
		nota("blocos %d" % nb)
		bloco_n = nb
	var o := _onde()
	# o segundo
	if seg.is_empty():
		seg = {"n": 0, "ms": 0.0, "pior": 0.0, "c": 0.0, "e": 0.0, "m": {}}
	seg["n"] += 1
	seg["ms"] += ms
	seg["pior"] = maxf(seg["pior"], ms)
	seg["c"] += contas
	seg["e"] += envio
	for k in quadro:
		seg["m"][k] = seg["m"].get(k, 0) + quadro[k]
	geral["n"] += 1
	geral["us"] += us
	geral["pior"] = maxf(geral["pior"], ms)
	if ms > 20.0:
		geral["lentos"] += 1
	var g: Array = geral["onde"].get(o, [0, 0.0])
	geral["onde"][o] = [g[0] + 1, g[1] + ms]
	# travada: muito acima do que vinha sendo
	if ms > maxf(media * 1.8, 45.0) and geral["n"] > 20 and teste == 0:
		var quem := {}
		var maior := ""
		var mv := 0.0
		for k in quadro:
			var v: float = quadro[k] / 1000.0
			if v > 1.5:
				quem[k] = snappedf(v, 0.1)
			if v > mv:
				mv = v
				maior = k
		var resto: float = ms - contas - envio
		var culpa := "envio" if envio > maxf(contas, resto) else ("placa" if resto > contas else (maior if mv > contas * 0.4 else "contas soltas"))
		geral["travas"] += 1
		geral["quem"][culpa] = geral["quem"].get(culpa, 0.0) + ms - media
		var t := Time.get_ticks_msec() - grav_ini
		var antes: Array = []
		for i in range(fita.size() - 1, -1, -1):
			var f: Array = fita[i]
			if t - f[0] < 1500 and antes.size() < 8:
				antes.append("%d ms antes: %s" % [t - f[0], f[1]])
		if trav.size() < 60:
			trav.append({"t": snappedf(t / 1000.0, 0.01), "ms": snappedf(ms, 0.1), "c": snappedf(contas, 0.1), "e": snappedf(envio, 0.1), "culpa": culpa, "quem": quem, "fita": antes, "onde": o, "nos": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "vid": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)})
	media = lerpf(media, minf(ms, 120.0), 0.05)
	# meia nitidez por meio segundo, a cada 25: a diferença é o peso da pintura
	teste_t -= us / 1000000.0
	if teste_t <= 0.0:
		if teste == 0 and not main.talking:
			teste = 1
			teste_t = 0.6
			teste_q = (teste_q + 1) % 3
			teste_soma[0] += media
			teste_soma[1] += 1
			ab_antes = media
			match teste_q:
				0:
					get_viewport().scaling_3d_scale = main.NITIDEZ[main.gfx] * main.nitidez * 0.6
				1:
					_fino(0.0)
				2:
					main.world.sun.shadow_enabled = false
		else:
			teste = 0
			teste_t = 12.0
			main._aplica_nitidez()
			_fino(1.0)
			main.world.sun.shadow_enabled = main.gfx > 0
	elif teste == 1 and teste_t < 0.45:
		if teste_q == 0:
			teste_soma[2] += ms
			teste_soma[3] += 1
		var k3: String = ["meia_nitidez", "chao_simples", "sem_sombra"][teste_q]
		var a3: Array = ab.get(k3, [0.0, 0.0, 0])
		ab[k3] = [a3[0] + ab_antes, a3[1] + ms, a3[2] + 1]
	if seg["ms"] >= 1000.0:
		var n: float = seg["n"]
		var l: Array = []
		for k in seg["m"]:
			if k != "_quadros" and seg["m"][k] / n > 400.0:
				l.append([k, snappedf(seg["m"][k] / n / 1000.0, 0.1)])
		l.sort_custom(func(x, y): return x[1] > y[1])
		var a: Vector2 = main.world.to_abs(p.global_position)
		segs.append([int(n), snappedf(seg["ms"] / n, 0.1), snappedf(seg["pior"], 0.1), snappedf(seg["c"] / n, 0.1), snappedf(seg["e"] / n, 0.1), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), o, int(p.velocity.length()), int(p.altitude()), main.gfx, snappedf(main.nitidez, 0.01), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), int(a.x), int(a.y), l.slice(0, 5)])
		seg = {}
		tag.text = "● GRAVANDO  %d:%02d" % [int(maxf(gravando, 0.0)) / 60, int(maxf(gravando, 0.0)) % 60]
		if segs.size() >= 15:
			_despacha()
	if gravando <= 0.0:
		_fim_grava()


func _despacha() -> void:
	parte_n += 1
	manda("gravacao", {"parte": parte_n, "col": "quadros,ms,pior,contas,envio,desenhos,mil_tri,onde,vel,alt,gfx,nitidez,video_mb,x,z,maiores", "seg": segs})
	# a tabela só aceita 6 mil letras por linha: as travadas vão em punhados
	var l: Array = []
	for x in trav:
		if not l.is_empty() and JSON.stringify(l).length() + JSON.stringify(x).length() > 4800:
			manda("gravacao_trava", {"parte": parte_n, "trav": l})
			l = []
		l.append(x)
	if not l.is_empty():
		manda("gravacao_trava", {"parte": parte_n, "trav": l})
	segs = []
	trav = []


func _fim_grava() -> void:
	gravando = 0.0
	if teste == 1:
		teste = 0
		main._aplica_nitidez()
	_despacha()
	prof = null
	medindo = null
	tag.visible = false
	var fps: float = 1000000.0 * geral["n"] / maxf(geral["us"], 1.0)
	var quem: Array = []
	for k in geral["quem"]:
		quem.append([k, int(geral["quem"][k])])
	quem.sort_custom(func(x, y): return x[1] > y[1])
	var onde := {}
	for k in geral["onde"]:
		onde[k] = snappedf(geral["onde"][k][1] / geral["onde"][k][0], 0.1)
	var testes := {}
	for k in ab:
		testes[k] = [snappedf(ab[k][0] / ab[k][2], 0.1), snappedf(ab[k][1] / ab[k][2], 0.1)]
	_fino(1.0)
	main.world.sun.shadow_enabled = main.gfx > 0
	var r := {"ab": testes, "fps": snappedf(fps, 0.1), "travadas": geral["travas"], "pior": snappedf(geral["pior"], 0.1), "lentos": snappedf(100.0 * geral["lentos"] / maxf(geral["n"], 1), 0.1), "culpa_ms": quem, "onde_ms": onde, "normal_ms": snappedf(teste_soma[0] / maxf(teste_soma[1], 1), 0.1), "meia_nitidez_ms": snappedf(teste_soma[2] / maxf(teste_soma[3], 1), 0.1)}
	manda("gravacao_fim", r)
	var f := FileAccess.open("user://gravacao.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(r))
	var nomes := {"envio": "mandar desenhar", "placa": "a placa de vídeo", "corpo": "os corpos", "mundo": "montar o mapa", "f_lugares": "montar lugar novo", "f_gente": "gente da vila", "serra": "os pilares", "f_heroi": "o herói"}
	painel_diz("GRAVADO E ENVIADO\nMédia %.0f FPS, %d travadas, a pior de %.0f ms%s" % [fps, geral["travas"], geral["pior"], "\nO que mais travou: " + nomes.get(quem[0][0], quem[0][0]) if not quem.is_empty() else ""], 10.0)


func painel_diz(t: String, dura: float) -> void:
	_painel()
	painel.text = t
	painel.visible = true
	await get_tree().create_timer(dura, true, false, true).timeout
	if not rodando:
		painel.visible = false


var quadro := {}             # quem gastou o quê neste quadro (microssegundos)
func _process(_d: float) -> void:
	if medindo != null:
		_picos()
	var agora := Time.get_ticks_usec()
	if gravando > 0.0 and ult > 0:
		if main.started and not rodando:
			_anota(agora - ult)
		ult = agora
		return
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
					if x is GeometryInstance3D and x.material_override in [w.tree_mat, w.mata_mat]:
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
			_plano([w.tree_mat, w.mata_mat], sim)
		"p_tufo":
			_plano([w.tuft_mat, w.campo.mat, w.campo.perto_mat], sim)
		"p_ceu":
			w.env.background_mode = Environment.BG_SKY if sim else Environment.BG_COLOR
		"fisica":
			Engine.physics_ticks_per_second = 30 if sim else 15


func _plano(l: Array, sim: bool) -> void:
	for m in l:
		if not pintura.has(m):
			pintura[m] = m.shader
		m.shader = pintura[m] if sim else PLANO


func _painel() -> void:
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


func raio_x() -> void:
	if rodando or gravando > 0.0:
		return
	rodando = true
	var w = main.world
	volta = {"p": w.to_abs(main.player.global_position), "g": main.escolhido, "f": main.player.flying}
	main.locked = true
	main.joy_vec = Vector2.ZERO
	_painel()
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
