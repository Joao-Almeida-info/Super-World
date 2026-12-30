extends Node
# Laboratório: o celular mede sozinho quanto cada parte do desenho custa e manda o resultado.
# Só funciona com o botão ligado nos ajustes (ou quando a pessoa manda rodar o Raio-X). Só números de desempenho, nada pessoal.
static var medindo = null      # o mesmo dicionário, visto de qualquer boneco
const URL := "https://croemtmpeadihjgkjjgs.supabase.co/rest/v1/"
const CHAVE := "sb_publishable_o8eZD9ySjgHkUJ4TLZlJMQ_ubh4E2or"      # chave pública: só deixa enviar medida e ler ajuste
const PARTES := ["nitidez", "nitidez_70", "capim", "capim_perto", "mato", "p_capim", "serra_some", "mar_some", "panos", "vazio", "conta_gente", "conta_mundo", "sombra", "nuvem", "serra", "arvore", "grama", "contorno", "gente", "lugar", "msaa", "tela", "chao_longe", "corpo", "fisica", "lente", "meio", "p_chao", "p_longe", "p_mar", "p_obra", "p_serra", "p_arvore", "p_tufo", "p_ceu", "chao_velho", "chao_luz", "nuvem_conta"]
# RAIO-X. Cada teste liga e desliga a mesma coisa várias vezes no mesmo lugar (liga, desliga, desliga, liga) e fica com o quadro do meio.
# "p_" troca a pintura por cor chapada: a diferença é o preço da pintura. Sem o "p_" a coisa some: é o preço dela inteira.
const RAIOX := ["nitidez", "nitidez_70", "msaa", "sombra", "nuvem", "lente", "tela", "meio", "vazio",
	"p_chao", "p_longe", "chao_longe", "p_mar", "mar_some", "p_serra", "serra_some", "p_obra", "lugar", "p_arvore", "arvore",
	"p_capim", "capim", "capim_perto", "mato", "p_ceu", "contorno", "panos", "corpo", "gente", "conta_gente", "conta_mundo", "fisica"]
# com tudo em movimento o lugar muda a cada instante: só o que pesa mais
# trocar o tamanho da imagem no meio da corrida travou o Note 70: nitidez e bordas só se medem parado
const CURTO := ["nuvem", "sombra", "capim", "arvore", "p_chao", "serra_some", "corpo"]
const SOZINHO := false
const CENAS := [["paisagem", "o campo", true], ["vila", "a vila", true], ["corrida", "a corrida", false], ["voo", "o voo", false], ["luta", "a luta", false]]
const NOMES := {"nitidez": "nitidez da imagem", "nitidez_70": "nitidez da imagem", "msaa": "suavizar serrilhado", "sombra": "sombra", "nuvem": "nuvens", "lente": "lente", "tela": "botões e mapa", "meio": "todo o 3D", "vazio": "tudo menos o céu",
	"p_chao": "pintura do chão", "p_longe": "pintura do chão de longe", "chao_longe": "chão de longe", "p_mar": "pintura do mar", "mar_some": "mar", "p_serra": "pintura dos pilares", "serra_some": "pilares", "p_obra": "pintura das casas", "lugar": "casas e lugares", "p_arvore": "pintura das árvores", "arvore": "árvores",
	"p_capim": "pintura da grama", "capim": "grama", "capim_perto": "grama de perto", "mato": "moitas soltas", "p_ceu": "céu", "contorno": "traço preto", "panos": "roupa e cabelo mexendo", "corpo": "o herói", "gente": "moradores", "conta_gente": "contas dos moradores", "conta_mundo": "contas do mapa", "fisica": "física"}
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
	_caixa_antiga.call_deferred()


# CAIXA-PRETA: a cada dois segundos, e a cada passo do Raio-X, fica anotado no aparelho onde o jogo está e quanta memória usa.
# Se ele cair, na próxima abertura a anotação vai junto com as medidas
const CAIXA := "user://caixa.txt"
var caixa_l: Array = []
var caixa_t := 0.0
func _mem() -> Array:
	var o := [0, 0, 0]
	for q in [["/proc/self/status", {"VmRSS": 0, "VmSwap": 1}], ["/proc/meminfo", {"MemAvailable": 2}]]:
		var a := FileAccess.open(q[0], FileAccess.READ)
		if a == null:
			continue
		for i in 40:
			var l := a.get_line()
			var k := l.get_slice(":", 0)
			if q[1].has(k):
				o[q[1][k]] = l.get_slice(":", 1).to_int() / 1024
	return o


func caixa(onde: String) -> void:
	caixa_l.append([Time.get_ticks_msec() / 1000, onde] + _mem())
	if caixa_l.size() > 14:
		caixa_l.pop_front()
	var a := FileAccess.open(CAIXA, FileAccess.WRITE)
	if a:
		a.store_string(JSON.stringify({"build": Engine.get_meta("sw_build", 0), "l": caixa_l}))
		a.close()


func _caixa_antiga() -> void:
	if not FileAccess.file_exists(CAIXA):
		return
	var v = JSON.parse_string(FileAccess.get_file_as_string(CAIXA))
	if v is Dictionary and v.get("l", []) is Array and not v["l"].is_empty() and v["l"][-1][1] != "saiu":
		manda("queda", v)


func _notification(q: int) -> void:
	if q in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST] and main != null:
		caixa("saiu")
	elif q == NOTIFICATION_APPLICATION_RESUMED and main != null:
		caixa("voltou")


func ligado() -> bool:
	return main.ajustes.v["lab"] > 0.5


func manda(tipo: String, d: Dictionary) -> void:
	fila.append(JSON.stringify({"sessao": sessao, "tipo": tipo, "dados": d}))
	if fila.size() > 60:
		fila.pop_front()
	_solta()


func _solta() -> void:
	if DisplayServer.get_name() == "headless":      # teste de bancada não suja as medidas de verdade
		return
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
var ab_l := {}               # teste -> lista de [sem o teste (antes e depois), com o teste, onde]
var ab_n := 0
var ab_soma := 0.0
var ab_depois := 0.0
var ab_dn := 0
var ultimos: Array = []
var ab := {}                 # teste -> [antes, durante, quadros]: quanto cada coisa pesa de verdade neste celular
var ab_antes := 0.0
func _fino(v: float) -> void:
	for m in [main.world.ground_mat, main.world.liso_mat, main.world.mid_mat, main.world.far_mat]:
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
	ab_l = {}
	ultimos = []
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
	manda("gravacao_ini", {"modelo": OS.get_model_name(), "build": Engine.get_meta("sw_build", 0), "tela": "%dx%d" % [get_viewport().size.x, get_viewport().size.y], "gfx": main.gfx, "escolhido": main.escolhido, "adapta": main.ajustes.v["adapta"], "planeta": w.planet, "minutos": minutos, "hz": DisplayServer.screen_get_refresh_rate(), "folego": main.perf.folego_r})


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
	# desligado: mexer na imagem de quem está jogando dava um tranco a cada oito segundos. Isso agora é só do Raio-X
	if teste == 0:
		ultimos.append(ms)
		if ultimos.size() > 14:
			ultimos.pop_front()
	teste_t -= us / 1000000.0
	if teste_t <= 0.0:
		if teste == 2:
			teste = 0
			teste_t = 7.0
			if ab_n > 3 and ab_dn > 3:
				var k4: String = ["meia_nitidez", "chao_simples", "sem_sombra"][teste_q]
				var l4: Array = ab_l.get(k4, [])
				l4.append([snappedf((ab_antes + ab_depois / ab_dn) * 0.5, 0.1), snappedf(ab_soma / ab_n, 0.1), _onde()])
				ab_l[k4] = l4
			ab_n = 0
			ab_soma = 0.0
		elif teste == 0 and not main.talking and SOZINHO:
			teste = 1
			teste_t = 0.6
			teste_q = (teste_q + 1) % 3
			teste_soma[0] += media
			teste_soma[1] += 1
			ab_antes = 0.0
			for x in ultimos:
				ab_antes += x / maxf(ultimos.size(), 1)
			match teste_q:
				0:
					get_viewport().scaling_3d_scale = main.escala() * 0.6
				1:
					_fino(0.0)
				2:
					main.world.sun.shadow_enabled = false
		else:
			teste = 2          # agora o depois: o mesmo trecho sem o teste
			teste_t = 0.6
			ab_depois = 0.0
			ab_dn = 0
			main._aplica_nitidez()
			_fino(1.0)
			main.world.sun.shadow_enabled = main.world.som_q > 0
	elif teste == 2 and teste_t < 0.45:
		ab_depois += ms
		ab_dn += 1
	elif teste == 1 and teste_t < 0.45:
		if teste_q == 0:
			teste_soma[2] += ms
			teste_soma[3] += 1
		var k3: String = ["meia_nitidez", "chao_simples", "sem_sombra"][teste_q]
		var a3: Array = ab.get(k3, [0.0, 0.0, 0])
		ab[k3] = [a3[0], a3[1] + ms, a3[2] + 1]
		ab_n += 1
		ab_soma += ms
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
	testes = ab_l
	_fino(1.0)
	main.world.sun.shadow_enabled = main.world.som_q > 0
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


var colhe := false
var amostra: Array = []      # cada quadro da medida, para tirar o do meio: um engasgo não estraga a conta
var amostra_c: Array = []
var amostra_e: Array = []
var amostra_g: Array = []
var cont_era := [0, 0]
var quadro := {}             # quem gastou o quê neste quadro (microssegundos)
func _process(_d: float) -> void:
	caixa_t -= _d
	if caixa_t <= 0.0:
		caixa_t = 2.0
		caixa("%s g%d %s" % [_onde(), main.gfx, main.mode])
	if medindo != null:
		_picos()
	var agora := Time.get_ticks_usec()
	if gravando > 0.0 and ult > 0:
		if main.started and not rodando:
			_anota(agora - ult)
		ult = agora
		return
	if ult > 0:
		if colhe:
			amostra.append(agora - ult)
			amostra_c.append(soma[0] - cont_era[0])
			amostra_e.append(soma[1] - cont_era[1])
			var vp := get_viewport().get_viewport_rid()
			amostra_g.append(int(RenderingServer.viewport_get_measured_render_time_gpu(vp) * 1000.0))
		cont_era = [soma[0], soma[1]]
		soma[2] += agora - ult
		pior = maxi(pior, agora - ult)
		soma[3] += 1
	if ligado() and main.started and soma[3] > 0 and not rodando:
		var esta: int = soma[0] - conta_ant
		conta_ant = soma[0]
		pesados = pesados + 1 if esta > 70000 else maxi(pesados - 1, 0)
		if pesados >= 6:
			pesados = 0
			exame("jogando: conta de %d ms" % (esta / 1000))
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
			m["folego"] = main.perf.folego_r
			m["modelo"] = OS.get_model_name()
			manda("jogo", m)
			if m["contas"] > 45.0 or m["tri"] > 800:
				exame("jogando: contas %d, %d mil tri" % [m["contas"], m["tri"]])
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
	if piloto == "corrida":
		main.joy_vec = Vector2(0, -1)
	elif piloto == "voo":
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
	if k.begins_with("c:"):
		_chao_sem("" if sim else k.substr(2))
		return
	match k:
		"nitidez_70":
			main.nitidez = 1.0 if sim else 0.7
			main._aplica_nitidez()
		"capim":
			w.campo.some = not sim
		"capim_perto":
			_camadas(k, [w.campo.perto_i], sim)
		"p_capim":
			_plano([w.campo.mat, w.campo.perto_mat], sim)
		"mato":
			for c in w.chunks.values():
				for x in c.get_children():
					if x is GeometryInstance3D and x.material_override == w.tuft_mat:
						x.visible = sim
		"serra_some":
			_camadas(k, main.serra.find_children("*", "GeometryInstance3D", true, false), sim)
		"mar_some":
			_camadas(k, [w.sea], sim)
		"panos":
			main.player.sem_pano = not sim
		"vazio":
			_camadas(k, main.find_children("*", "GeometryInstance3D", true, false), sim)
		"conta_gente":
			for c in main.places.find_children("*", "CharacterBody3D", true, false):
				c.process_mode = Node.PROCESS_MODE_INHERIT if sim else Node.PROCESS_MODE_DISABLED
				for a in c.find_children("*", "AnimationPlayer", true, false):
					a.active = sim
		"conta_mundo":
			w.parado = not sim
		"nitidez":
			main.nitidez = clampf(valor, 0.35, 1.0) if valor > 0.0 else 0.5
			main._aplica_nitidez()
		"sombra":
			w.sun.shadow_enabled = sim and w.som_q > 0
		"arvore":
			_camadas(k, w.perto_mm, sim)
			for c in w.chunks.values():
				for x in c.get_children():
					if x is GeometryInstance3D and x.material_override in [w.tree_mat, w.foto_mat]:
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
			_plano([w.ground_mat, w.liso_mat], sim)
		"chao_velho":
			w.pinta_chao(sim)
		"chao_luz":
			w.pinta_chao(true, sim)
		"p_longe":
			_plano([w.mid_mat, w.far_mat], sim)
		"p_mar":
			_plano([w.sea_mat], sim)
		"p_obra":
			_plano([w.prop_mat], sim)
		"p_serra":
			_plano([main.serra.mat], sim)
		"p_arvore":
			_plano([w.tree_mat, w.mata_mat, w.foto_mat], sim)
		"p_tufo":
			_plano([w.tuft_mat, w.campo.mat, w.campo.perto_mat], sim)
		"p_ceu":
			w.env.background_mode = Environment.BG_SKY if sim else Environment.BG_COLOR
		"parado":
			# o jogo inteiro congela e a tela continua sendo mandada: o que sobra é o preço de mandar
			process_mode = Node.PROCESS_MODE_ALWAYS
			main.perf.process_mode = Node.PROCESS_MODE_ALWAYS
			main.process_mode = Node.PROCESS_MODE_INHERIT if sim else Node.PROCESS_MODE_DISABLED
		"nuvem_conta":
			main.nuvens.process_mode = Node.PROCESS_MODE_INHERIT
			main.nuvens.para = not sim
		"tudo":
			parte("vazio", sim)
			parte("tela", sim)
			parte("parado", sim)
		"fisica":
			Engine.physics_ticks_per_second = 30 if sim else 15


var some_l := {}
func _camadas(k: String, l: Array, sim: bool) -> void:
	if sim:
		for x in some_l.get(k, []):
			if is_instance_valid(x[0]):
				x[0].layers = x[1]
		some_l.erase(k)
		return
	var g: Array = []
	for x in l:
		g.append([x, x.layers])
		x.layers = 0
	some_l[k] = g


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
		painel.offset_top = 150


# EXAME: quando a conta explode, o jogo diz como está: o herói, o que há em volta dele, a memória e quem tem mais triângulos
var exame_t := 0
var conta_ant := 0
var pesados := 0
func exame(motivo: String) -> void:
	if Time.get_ticks_msec() - exame_t < 20000 and exame_t > 0:
		return
	exame_t = Time.get_ticks_msec()
	var p = main.player
	var w = main.world
	var d := {"motivo": motivo, "nos": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "obj": Performance.get_monitor(Performance.OBJECT_COUNT), "soltos": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), "mem_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), "video_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), "ativos": Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), "pares": Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), "livre_mb": int(OS.get_memory_info().get("available", 0) / 1048576.0)}
	var a: Vector2 = w.to_abs(p.global_position)
	d["heroi"] = {"morto": p.dead, "acao": p.action, "anim": p.anim.assigned_animation, "toca": p.anim.is_playing(), "ritmo": p.anim.speed_scale, "preso": p.hold, "voa": p.flying, "cai": p.falling, "chao": p.grounded, "lua": p.lua.fase if p.lua else -1, "vel": str(p.velocity.snappedf(0.1)), "pos": str(p.global_position.snappedf(0.1)), "abs": str(a.snappedf(1.0)), "solo": snappedf(w.ground(p.global_position.x, p.global_position.z), 0.1), "raca": p.look.get("race", "") if p.look is Dictionary else "", "mapa": main.map_open, "fala": main.talking, "corte": main.corte.kind, "seguro": is_instance_valid(main.enemy)}
	# quanto custa uma pergunta à física, e quem está por perto
	var esp: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var t := Time.get_ticks_usec()
	for i in 5:
		esp.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3(0, 0.6, 0), p.global_position - Vector3(0, 0.6, 0), 7))
	d["raio_us"] = (Time.get_ticks_usec() - t) / 5
	var q := PhysicsShapeQueryParameters3D.new()
	var bola := SphereShape3D.new()
	bola.radius = 3.0
	q.shape = bola
	q.transform = Transform3D(Basis.IDENTITY, p.global_position)
	var perto := {}
	for h in esp.intersect_shape(q, 256):
		var c = h.get("collider")
		var n := "?"
		if c is Node:
			n = String(c.get_parent().name).rstrip("0123456789@").left(18) + "/" + c.get_class()
			for f in c.get_children():
				if f is CollisionShape3D and f.shape:
					n += ":" + f.shape.get_class().trim_suffix("3D")
					break
		perto[n] = perto.get(n, 0) + 1
	d["perto"] = perto
	var corpos := {}
	for c in main.find_children("*", "CollisionObject3D", true, false):
		var n: String = c.get_class() + " " + String(c.get_parent().name).rstrip("0123456789@").left(14)
		corpos[n] = corpos.get(n, 0) + c.get_child_count()
	var lc: Array = corpos.keys()
	lc.sort_custom(func(x, y): return corpos[x] > corpos[y])
	d["formas"] = lc.slice(0, 7).map(func(x): return [x, corpos[x]])
	d["tri"] = quem_tri()
	# quem tem mais filhos: coisa criada repetida aparece aqui
	var cheios: Array = []
	var pilha: Array = [get_tree().root]
	while not pilha.is_empty():
		var x: Node = pilha.pop_back()
		var nf := x.get_child_count(true)
		if nf > 14:
			cheios.append([String(x.name).left(16), nf, x.get_script().resource_path.get_file() if x.get_script() else x.get_class()])
		pilha.append_array(x.get_children(true))
	cheios.sort_custom(func(x, y): return x[1] > y[1])
	d["cheios"] = cheios.slice(0, 8)
	var en = main.enemy
	if is_instance_valid(en):
		d["inimigo"] = {"pos": str(en.global_position.snappedf(0.1)), "vel": str(en.velocity.snappedf(0.1)), "estado": str(en.get("state")), "anim": en.anim.assigned_animation, "morto": en.dead, "dist": snappedf(en.global_position.distance_to(p.global_position), 0.1), "voa": str(en.get("flying")), "luta": str(main.fight)}
		var tt := Time.get_ticks_usec()
		en.test_move(en.global_transform, Vector3(0.1, 0, 0))
		d["inimigo"]["move_us"] = Time.get_ticks_usec() - tt
	t = Time.get_ticks_usec()
	p.test_move(p.global_transform, Vector3(0.1, 0, 0))
	d["heroi"]["move_us"] = Time.get_ticks_usec() - t
	t = Time.get_ticks_usec()
	for i in 20:
		w.ground(p.global_position.x + i, p.global_position.z)
	d["solo_us"] = (Time.get_ticks_usec() - t) / 20
	d["escala"] = Engine.time_scale
	d["heroi"]["nos"] = p.find_children("*", "", true, false).size()
	d["cache"] = [w.cache.size(), w.chunks.size(), w.pending.size(), main.places.live.size(), main.serra.solid.size(), fita.size(), fila.size()]
	manda("exame", d)


# mil triângulos por dono, do que está ligado agora (sem descontar o que a câmera não vê)
func quem_tri() -> Array:
	var g := {}
	for x in main.find_children("*", "GeometryInstance3D", true, false):
		if not x.is_visible_in_tree():
			continue
		var m: Mesh = null
		var n := 1
		if x is MeshInstance3D:
			m = x.mesh
		elif x is MultiMeshInstance3D and x.multimesh:
			m = x.multimesh.mesh
			n = x.multimesh.visible_instance_count if x.multimesh.visible_instance_count >= 0 else x.multimesh.instance_count
		if m == null:
			continue
		var tri := 0
		for i in m.get_surface_count():
			var ix: int = m.surface_get_array_index_len(i) if m is ArrayMesh else 0
			tri += (ix if ix > 0 else (m.surface_get_array_len(i) if m is ArrayMesh else 36)) / 3
		var mt = x.material_override if x.material_override else m.surface_get_material(0) if m.get_surface_count() > 0 else null
		var nome: String = (mt.shader.resource_path.get_file().get_basename() if mt is ShaderMaterial and mt.shader else x.get_class()) + "@" + String(x.get_parent().name).rstrip("0123456789@").left(12)
		var o: Array = g.get(nome, [0.0, 0])
		g[nome] = [o[0] + tri * n / 1000.0, o[1] + 1]
	var l: Array = g.keys()
	l.sort_custom(func(x, y): return g[x][0] > g[y][0])
	return l.slice(0, 9).map(func(x): return [x, int(g[x][0]), g[x][1]])


const DONOS := {"fio_solto": "moitas", "fio": "grama", "arvore": "árvores", "obra": "casas", "pedra": "estátuas", "terra": "chão", "terra_longe": "chão de longe", "serra": "pilares", "MeshInstance3D": "outros", "anime_roupa": "roupas", "anime_pele": "pele", "anime_cabelo": "cabelo", "anime_traco": "traço"}
# RAIO-X CURTO, um minuto: só a placa, no lugar em que a pessoa está. A imagem sobe acima do normal de propósito,
# para o quadro passar da trava da tela e cada diferença aparecer
const CURTINHO := ["p_chao", "nuvem", "p_ceu", "arvore", "p_arvore", "capim", "lugar", "corpo", "contorno", "tela", "meio"]
# com a imagem bem pequena a placa sobra, e o que resta no quadro é só o processador
const CURTO_CPU := ["tela", "meio", "corpo", "panos", "contorno", "gente", "conta_gente", "conta_mundo", "nuvem_conta", "arvore", "capim", "mato", "lugar", "serra_some", "parado"]
var chao_t := {}
# o chão com um pedaço da pintura a menos
func _chao_sem(k: String) -> void:
	var w = main.world
	if k == "":
		w.pinta_chao(true)
		for m in [w.ground_mat, w.liso_mat]:
			m.set_shader_parameter("chao_l", w.tex["chao"])
		return
	if k == "T_ETC":
		var t = load("res://texturas/chao_etc.res")
		for m in [w.ground_mat, w.liso_mat]:
			m.set_shader_parameter("chao_l", t)
		return
	if not chao_t.has(k):
		var d := ""
		for q in k.split(" "):
			d += "#define %s\n" % q
		var par: Array = []
		for simples in [false, true]:
			var sh := Shader.new()
			sh.code = "shader_type spatial;\nrender_mode unshaded%s;\n%s%s#define SEMLUZ\n#include \"res://shaders/terra_leve.gdshaderinc\"\n" % [", fog_disabled" if k == "T_FOG" else "", d, "#define SIMPLES\n" if simples or k != "" else ""]
			par.append(sh)
		chao_t[k] = par
	w.ground_mat.shader = chao_t[k][0]
	w.liso_mat.shader = chao_t[k][1]


func raio_curto() -> void:
	if rodando or gravando > 0.0:
		return
	rodando = true
	var w = main.world
	volta = {"a": main.ajustes.v["adapta"], "n": main.nitidez}
	main.ajustes.v["adapta"] = 0.0
	main.locked = true
	main.joy_vec = Vector2.ZERO
	_painel()
	painel.visible = true
	painel.text = "RAIO-X CURTO: preparando... pode largar o celular"
	await _espera(1.5)
	var hora: float = w.clock
	var r := {"modelo": OS.get_model_name(), "build": Engine.get_meta("sw_build", 0), "gfx": main.gfx, "onde": str(w.to_abs(main.player.global_position).round()), "alt": snappedf(main.player.global_position.y, 0.1), "yaw": snappedf(main.cam_yaw, 0.01)}
	var comum := 0
	var raro := 0
	for c in w.chunks.values():
		for x in c.get_children():
			if x is MeshInstance3D and x.mesh and x.get_surface_override_material_count() > 0:
				for i in x.mesh.get_surface_count():
					if x.get_surface_override_material(i) == w.liso_mat:
						comum += x.mesh.surface_get_array_index_len(i)
					elif x.get_surface_override_material(i) == w.ground_mat:
						raro += x.mesh.surface_get_array_index_len(i)
	r["comum"] = [comum / 3, raro / 3]
	var hz := DisplayServer.screen_get_refresh_rate()
	r["hz"] = hz if is_finite(hz) else 0.0
	r["teto"] = Engine.max_fps
	r["des"] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	r["normal"] = await _colhe(1.5)
	var teto := Engine.max_fps
	Engine.max_fps = 0 if teto != 0 else 60
	r["outro_teto"] = await _colhe(1.5)
	Engine.max_fps = 0
	main.nitidez = 0.3
	main._aplica_nitidez()
	await _espera(0.5)
	r["miuda"] = await _colhe(1.5)
	var tc := {}
	for k in CURTO_CPU:
		painel.text = "RAIO-X CURTO, primeira parte: %d de %d" % [tc.size() + 1, CURTO_CPU.size()]
		w.clock = hora
		tc[k] = await _compara(k, 0.35, 10)
	r["cpu"] = tc
	r["prof"] = await _quem_gasta()
	Engine.max_fps = teto
	main.nitidez = 1.45
	main._aplica_nitidez()
	# a primeira vez de cada pintura trava: aparece uma antes, sem contar
	for k in CURTINHO:
		if k.begins_with("c:"):
			_chao_sem(k.substr(2))
			await _espera(0.12)
	_chao_sem("")
	r["base"] = await _colhe(1.0)
	var t := {}
	var n := 0
	for k in CURTINHO:
		n += 1
		painel.text = "RAIO-X CURTO %d de %d" % [n, CURTINHO.size()]
		w.clock = hora
		if k == "nitidez_70":
			var a := await _colhe(0.5, 10)
			main.nitidez = 1.0
			main._aplica_nitidez()
			var b := await _colhe(0.5, 10)
			main.nitidez = 1.45
			main._aplica_nitidez()
			t[k] = [a[0], b[0]]
		else:
			t[k] = await _compara(k, 0.35, 10)
	r["t"] = t
	r["fim"] = await _colhe(1.0)
	main.nitidez = volta["n"]
	main._aplica_nitidez()
	manda("raiox_curto", r)
	painel.text = "Raio-X curto pronto e enviado."
	main.ajustes.v["adapta"] = volta["a"]
	main.locked = false
	rodando = false
	junta = 0.0
	await _espera(6.0)
	painel.visible = false


var raio := []                # [nome, ganho em ms] de tudo que foi medido, somando as cenas
func raio_x() -> void:
	if rodando or gravando > 0.0:
		return
	rodando = true
	raio = []
	var w = main.world
	var g: int = main.gfx       # no gráfico em que a pessoa joga
	volta = {"p": w.to_abs(main.player.global_position), "g": main.escolhido, "f": main.player.flying, "a": main.ajustes.v["adapta"]}
	main.ajustes.v["adapta"] = 0.0
	main.locked = true
	main.joy_vec = Vector2.ZERO
	_painel()
	painel.visible = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var tudo := {"modelo": OS.get_model_name(), "placa": RenderingServer.get_video_adapter_name(), "build": Engine.get_meta("sw_build", 0), "tela": "%dx%d" % [get_viewport().size.x, get_viewport().size.y], "hz": DisplayServer.screen_get_refresh_rate(), "nucleos": OS.get_processor_count(), "gfx": g, "escala": main.escala()}
	manda("raiox_ini", tudo)
	var total := 0
	for q in CENAS:
		total += (RAIOX.size() if q[2] else CURTO.size())
	var i := 0
	var resumo := ""
	var primeiro := 0.0
	var parcial := {}
	var donos := {}
	for q in CENAS:
		var cena: String = q[0]
		var lista: Array = RAIOX if q[2] else CURTO
		piloto = ""
		main._remove_enemy()
		main.travel(w.nearest("vila", w.spawn)["pos"] + Vector2(-4.5, 12) if cena == "vila" else w.spawn + Vector2(230, 190))
		main.player.flying = cena == "voo"
		if main.player.flying:
			main.player.global_position.y += 70.0
		main.cam_yaw = 0.6
		main.cam_pitch = 0.05 if cena == "paisagem" else -0.12
		w.clock = 0.42
		_heroi_inteiro()
		painel.text = "RAIO-X: preparando %s... pode largar o celular" % q[1]
		if cena == "luta":
			main.fight = {"kind": "emboscada", "left": 0, "id": ""}
			main._spawn_enemy()
		if not q[2]:
			piloto = cena
		await _espera(5.0 if q[2] else 3.5)
		var r := {"base": await _colhe(1.0)}
		exame_t = 0
		caixa("exame " + cena)
		exame("chegou: " + cena)
		if primeiro == 0.0:
			primeiro = r["base"][0]
		r["desenhos"] = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		r["mil_tri"] = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)
		var t := {}
		for k in lista:
			i += 1
			painel.text = "RAIO-X %d de %d, %s: %s" % [i, total, q[1], NOMES.get(k, k)]
			w.clock = 0.42
			caixa("raiox %s %s" % [cena, k])
			t[k] = await _compara(k, 0.35, 0)
			parcial[k] = t[k]
			if contas_max > 90.0:
				exame("%s: %s contas %d" % [cena, k, contas_max])
				_heroi_inteiro()
			if parcial.size() >= 8:
				manda("raiox_parte", {"cena": cena, "t": parcial, "mem_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), "livre_mb": int(OS.get_memory_info().get("available", 0) / 1048576.0)})
				parcial = {}
		# segunda passada: os seis suspeitos, com calma. Conta por quadros, não por tempo: celular lento ganha mais tempo
		var sus: Array = t.keys().filter(func(x): return not x in ["meio", "vazio", "nitidez_70"])
		sus.sort_custom(func(x, y): return t[x][0] > t[y][0])
		var serio := {}
		for k in sus.slice(0, 6 if q[2] else 0):
			painel.text = "RAIO-X, %s: medindo com calma %s" % [q[1], NOMES.get(k, k)]
			w.clock = 0.42
			caixa("raiox calma %s %s" % [cena, k])
			serio[k] = await _compara(k, 0.6, 30)
			var v: Array = serio[k]
			# certeza: o ganho é pelo menos o dobro do que a própria medida balança
			if v[0] > 0.4:
				raio.append([k, v[0], q[1], v[0] >= v[1] * 2.0])
		if not serio.is_empty():
			r["serio"] = serio
		r["t"] = t
		r["fim"] = await _colhe(1.0)
		r["prof"] = await _quem_gasta()
		manda("raiox", {"cena": cena, "build": tudo["build"], "r": r})
		resumo += "%s: %.0f FPS, %d mil triângulos\n" % [str(q[1]).capitalize(), 1000.0 / maxf(r["base"][0], 1.0), r["mil_tri"]]
		for x in quem_tri():
			donos[x[0].get_slice("@", 0)] = maxi(donos.get(x[0].get_slice("@", 0), 0), x[1])
	piloto = ""
	main._remove_enemy()
	main.fight = {}
	# aqueceu? A primeira cena de novo, no fim de tudo: se piorou, o celular freou por calor
	painel.text = "RAIO-X: vendo se o celular esquentou"
	main.player.flying = false
	main.travel(w.spawn + Vector2(230, 190))
	main.cam_yaw = 0.6
	main.cam_pitch = 0.05
	w.clock = 0.42
	await _espera(4.0)
	var quente: Array = await _colhe(1.5)
	manda("raiox_fim", {"antes": primeiro, "depois": quente[0]})
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)
	raio.sort_custom(func(x, y): return x[1] > y[1])
	var topo := ""
	var ja := {}
	for x in raio:
		if ja.has(x[0]) or ja.size() >= 6:
			continue
		ja[x[0]] = true
		topo += "\n%s: %.1f ms (%s) %s" % [NOMES.get(x[0], x[0]), x[1], x[2], "certeza" if x[3] else "dúvida"]
	var ld: Array = donos.keys()
	ld.sort_custom(func(x, y): return donos[x] > donos[y])
	var tri := ""
	for x in ld.slice(0, 5):
		tri += "%s %d mil   " % [DONOS.get(x, x), donos[x]]
	painel.text = resumo + "Triângulos carregados: " + tri + "\nO que mais pesa:" + topo + "\nPronto, enviado."
	main.ajustes.v["adapta"] = volta["a"]
	main.set_gfx(volta["g"])
	main.travel(volta["p"])
	main.player.flying = volta["f"]
	main.locked = false
	rodando = false
	junta = 0.0
	await _espera(14.0)
	painel.visible = false


# o teste começa com ele de pé, parado e respirando, venha de onde vier
func _heroi_inteiro() -> void:
	var p = main.player
	if p.dead or main.player_dead:
		p.revive()
		main.player_dead = false
	p.hold = 0.0
	p.action = ""
	p.velocity = Vector3.ZERO
	p.falling = false
	if p.lua and p.lua.fase > 0:
		p.lua.pousa()


func _espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


static func _meio(l: Array) -> float:
	if l.is_empty():
		return 0.0
	var q := l.duplicate()
	q.sort()
	# média do miolo: joga fora o quarto mais rápido e o quarto mais lento
	var a := q.size() / 4
	var n := 0.0
	var m := 0.0
	for i in range(a, q.size() - a):
		m += q[i]
		n += 1.0
	return m / maxf(n, 1.0) / 1000.0


# liga, desliga, desliga, liga: o que esquenta ou muda no caminho pesa igual dos dois lados.
# volta: ganho, quanto a própria medida balança, contas, envio, placa, quadro com a coisa ligada
var contas_max := 0.0
func _compara(k: String, dura: float, quadros: int) -> Array:
	var a := await _colhe(dura, quadros)
	parte(k, false, 0.0)
	var b := await _colhe(dura, quadros)
	var c := await _colhe(dura, quadros)
	parte(k, true, 1.0)
	var d := await _colhe(dura, quadros)
	contas_max = maxf(a[1], d[1])
	var com: float = (a[0] + d[0]) * 0.5
	var sem: float = (b[0] + c[0]) * 0.5
	return [snappedf(com - sem, 0.1), snappedf(maxf(absf(a[0] - d[0]), absf(b[0] - c[0])), 0.1), snappedf((a[1] + d[1] - b[1] - c[1]) * 0.5, 0.1), snappedf((a[2] + d[2] - b[2] - c[2]) * 0.5, 0.1), snappedf((a[3] + d[3] - b[3] - c[3]) * 0.5, 0.1), snappedf(com, 0.1)]


# [quadro, contas, envio, placa] do miolo dos quadros, em milésimos
func _colhe(dura: float, quadros := 0) -> Array:
	main.fight_wait = 99.0
	main.calm = 0.0             # emboscada no meio do teste estragava a medida: inimigo só na cena de luta
	if piloto != "luta" and is_instance_valid(main.enemy):
		main._remove_enemy()
		main.fight = {}
	await _espera(0.15)         # deixa a mudança assentar
	amostra = []
	amostra_c = []
	amostra_e = []
	amostra_g = []
	colhe = true
	await _espera(dura)
	var ate := Time.get_ticks_msec() + 4000
	while amostra.size() < quadros and Time.get_ticks_msec() < ate:
		await get_tree().process_frame
	colhe = false
	return [snappedf(_meio(amostra), 0.01), snappedf(_meio(amostra_c), 0.01), snappedf(_meio(amostra_e), 0.01), snappedf(_meio(amostra_g), 0.01)]


# no processador: quem gasta o quê, por quadro
func _quem_gasta() -> Dictionary:
	prof = {}
	pico = {}
	visto = {}
	medindo = prof
	await _espera(1.5)
	var pp: Dictionary = prof
	prof = null
	medindo = null
	var nq := maxf(pp.get("_quadros", 1), 1.0)
	for k in pp.keys():
		if k != "_quadros":
			pp[k] = snappedf(pp[k] / nq / 1000.0, 0.01)
			if pp[k] < 0.05:
				pp.erase(k)
	return pp
