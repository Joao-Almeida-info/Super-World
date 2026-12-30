extends Node
# JOGAR JUNTO: uma sala com código de seis números. Cada celular conta onde o seu herói está e o que ele faz; o outro desenha.
# Passa pelo canal em tempo real do Supabase, que não guarda nada: fechou a sala, acabou.
const URL := "wss://croemtmpeadihjgkjjgs.supabase.co/realtime/v1/websocket?apikey=sb_publishable_o8eZD9ySjgHkUJ4TLZlJMQ_ubh4E2or&vsn=1.0.0"
const V := 2                 # muda quando a conversa entre os celulares muda
const RITMO := 0.11          # de quanto em quanto tempo conta onde está
const VAGAS := 4
const CORES := [Color(0.35, 0.85, 1.0), Color(1.0, 0.78, 0.30), Color(0.55, 1.0, 0.55), Color(1.0, 0.55, 0.85)]
var main
var ws: WebSocketPeer = null
var estado := ""             # "", "ligando", "sala"
var codigo := ""
var eu := ""
var aliados := {}            # id -> {nome, nivel, look, corpo, visto, planeta, hp, lugar, dentro}
var aviso := ""
var entrou := false
var t_bate := 0.0
var t_conta := 0.0
var t_volta := 0.0
var tenta := 0
var era: Array = []          # último estado contado
var era_t := 0.0
var anim_n := 0              # sobe a cada animação nova, para o mesmo soco duas vezes valer dois
var anim_era := ""
var anim_pos := 0.0
var duelo := ""              # id de quem está lutando comigo
var pedido := ""             # quem me chamou
var pedi := ""               # quem eu chamei
var url := URL
var hud: Control
var mudou := Callable()      # o painel se redesenha
var inimigo_era = null       # inimigo meu que os aliados estão vendo
var bonecos := {}            # inimigos dos outros: id do dono -> corpo


func _ready() -> void:
	eu = "%08x" % (randi() & 0xffffffff)
	hud = load("res://scripts/aliados.gd").new()
	hud.on = self
	main.hud.add_child(hud)
	if OS.has_environment("SW_REDE"):
		url = OS.get_environment("SW_REDE")


func ligado() -> bool:
	return estado == "sala"


func cor(id: String) -> Color:
	var l := aliados.keys()
	l.sort()
	return CORES[maxi(l.find(id), 0) % CORES.size()]


# ------------------------------------------------------------------ entrar e sair
func cria() -> void:
	entra("%06d" % (randi() % 1000000))


func entra(c: String) -> void:
	sai(false)
	codigo = c
	estado = "ligando"
	aviso = "Entrando na sala..."
	tenta = 0
	_liga()
	_mudou()


func _liga() -> void:
	entrou = false
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 1 << 18
	ws.outbound_buffer_size = 1 << 17
	if ws.connect_to_url(url) != OK:
		ws = null
		t_volta = 3.0


func sai(avisa := true) -> void:
	if avisa and ligado():
		_manda("tchau", {})
	acaba_duelo("")
	if ws != null:
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.poll()
			ws.close()
		ws = null
	for id in aliados.keys():
		_some(id)
	estado = ""
	codigo = ""
	aviso = ""
	era = []
	pedido = ""
	pedi = ""
	_mudou()


func _mudou() -> void:
	if mudou.is_valid():
		mudou.call()


# ------------------------------------------------------------------ o fio
func _topico() -> String:
	return "realtime:superworld-" + codigo


func _cru(ev: String, carga: Dictionary, topico: String) -> void:
	if ws != null and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify({"topic": topico, "event": ev, "payload": carga, "ref": "1", "join_ref": "1"}))


func _manda(ev: String, d: Dictionary) -> void:
	if not entrou:
		return
	d["i"] = eu
	_cru("broadcast", {"type": "broadcast", "event": ev, "payload": d}, _topico())


func _process(delta: float) -> void:
	if estado == "":
		return
	if ws == null:
		t_volta -= delta
		if t_volta <= 0.0:
			_liga()
		return
	ws.poll()
	var s := ws.get_ready_state()
	if s == WebSocketPeer.STATE_CLOSED:
		# internet de celular cai: volta sozinho, cada vez esperando um pouco mais
		ws = null
		entrou = false
		tenta += 1
		t_volta = minf(1.0 + tenta * 1.5, 10.0)
		aviso = "Sem conexão. Tentando de novo..."
		estado = "ligando"
		_mudou()
		return
	if s != WebSocketPeer.STATE_OPEN:
		return
	if not entrou and not has_meta("pediu"):
		set_meta("pediu", ws)
		_cru("phx_join", {"config": {"broadcast": {"self": false, "ack": false}, "presence": {"key": eu, "enabled": false}, "postgres_changes": [], "private": false}}, _topico())
	elif has_meta("pediu") and get_meta("pediu") != ws:
		remove_meta("pediu")
	for n in 60:
		if ws == null or ws.get_available_packet_count() == 0:
			break
		var txt := ws.get_packet().get_string_from_utf8()
		if txt.length() < 60000:
			var m = JSON.parse_string(txt)
			if m is Dictionary:
				_chegou(m)
	if ws == null or not entrou:
		return
	t_bate += delta
	if t_bate > 24.0:
		t_bate = 0.0
		_cru("heartbeat", {}, "phoenix")
	_conta(delta)
	_conta_inimigo(delta)
	var agora := Time.get_ticks_msec() * 0.001
	for id in aliados.keys():
		if agora - float(aliados[id]["visto"]) > 14.0:
			main._msg("%s caiu da sala" % aliados[id]["nome"], 2.5)
			_some(id)
	for id in bonecos.keys():
		if not is_instance_valid(bonecos[id]) or agora - bonecos[id].visto > 4.0:
			_tira_boneco(id)
	_junta_briga()


func _chegou(m: Dictionary) -> void:
	var p = m.get("payload", {})
	match str(m.get("event", "")):
		"phx_reply":
			if not entrou and str(m.get("topic", "")) == _topico():
				if p is Dictionary and p.get("status", "") == "ok":
					entrou = true
					tenta = 0
					estado = "sala"
					aviso = ""
					era = []
					_oi(true)
				else:
					estado = ""
					aviso = "A sala não abriu. Tente de novo."
				_mudou()
		"phx_error", "phx_close":
			if ws != null and entrou:
				ws.close()
		"broadcast":
			if p is Dictionary and p.get("payload") is Dictionary:
				_ouve(str(p.get("event", "")), p["payload"])


static func num(v, a: float, b: float, padrao := 0.0) -> float:
	if (v is float or v is int) and is_finite(float(v)):
		return clampf(float(v), a, b)
	return padrao


# ------------------------------------------------------------------ quem é quem
func _oi(pergunta: bool) -> void:
	var l := {}
	for k in main.player.look:
		var v = main.player.look[k]
		if v is int or v is float or v is String:
			l[k] = v
	_manda("oi", {"v": V, "n": main.creator.hero_name(), "l": l, "nv": main.progress.level, "q": pergunta})


func trocou_roupa() -> void:
	if ligado():
		_oi(false)


func _ouve(ev: String, d: Dictionary) -> void:
	var id := str(d.get("i", "")).left(8)
	if id == "" or id == eu:
		return
	if ev == "oi":
		if int(num(d.get("v"), 0, 9999)) != V:
			if not has_meta("velho"):
				set_meta("velho", 1)
				main._msg("Seu amigo está com outra versão do jogo.\nAtualizem os dois.", 5.0)
			return
		var novo := not aliados.has(id)
		if novo and aliados.size() >= VAGAS - 1:
			return
		var look = d.get("l", {})
		var visual: Dictionary = main.Look.limpo(look) if look is Dictionary else {}
		if visual.is_empty():
			visual = main.Look.full(main.Look.preset("Humano"))
		var a: Dictionary = aliados.get(id, {"planeta": -1, "hp": 1.0, "lugar": Vector2.ZERO, "alto": 0.0, "dentro": false, "corpo": null})
		a["nome"] = str(d.get("n", "Amigo")).strip_edges().left(14)
		a["nivel"] = int(num(d.get("nv"), 1, 999, 1))
		a["look"] = visual
		a["visto"] = Time.get_ticks_msec() * 0.001
		aliados[id] = a
		if is_instance_valid(a["corpo"]):
			a["corpo"].troca(visual, a["nome"])
		if novo:
			main._msg("%s entrou no seu mundo!" % a["nome"], 3.0)
			main.fx.sound("bipe", 1.4, -4.0)
		if d.get("q", false):
			_oi(false)
			era = []
		_mudou()
		return
	if not aliados.has(id):
		# falou antes de se apresentar: pede o nome
		if not has_meta("perg" + id):
			set_meta("perg" + id, 1)
			_oi(true)
		return
	var al: Dictionary = aliados[id]
	al["visto"] = Time.get_ticks_msec() * 0.001
	match ev:
		"p": _anda(id, al, d)
		"tiro": _tiro(id, al, d)
		"golpe": _golpe(id, al, d)
		"duelo": _duelo(id, al, str(d.get("o", "")))
		"ini": _inimigo(id, al, d)
		"ini_g": _ajuda(al, d)
		"ini_b": _troco(id, al, d)
		"tchau":
			main._msg("%s saiu" % al["nome"], 2.5)
			_some(id)


func _some(id: String) -> void:
	if duelo == id:
		acaba_duelo("")
	if aliados.has(id) and is_instance_valid(aliados[id]["corpo"]):
		aliados[id]["corpo"].queue_free()
	aliados.erase(id)
	_tira_boneco(id)
	if pedido == id:
		pedido = ""
	if pedi == id:
		pedi = ""
	_mudou()


# ------------------------------------------------------------------ onde eu estou
func _conta(delta: float) -> void:
	t_conta += delta
	era_t += delta
	var pl = main.player
	var an: String = pl.anim.assigned_animation
	var pos: float = pl.anim.current_animation_position if pl.anim.is_playing() else 0.0
	var pulou: bool = an != anim_era or pos + 0.05 < anim_pos and pl.anim.get_animation(an) != null and pl.anim.get_animation(an).loop_mode == Animation.LOOP_NONE
	anim_era = an
	anim_pos = pos
	if pulou:
		anim_n = (anim_n + 1) % 1000
	# golpe novo não espera a vez, mas também não atropela
	if t_conta < (0.045 if pulou or anim_n != int(era[7] if era.size() > 7 else -1) else RITMO):
		return
	var at: Vector2 = main.world.to_abs(pl.global_position)
	var q: Quaternion = pl.model.basis.orthonormalized().get_rotation_quaternion()
	var fl := int(pl.flying or pl.falling) | int(pl.grounded) << 1 | int(pl.aura_goal > 0.0) << 2 | int(pl.dead) << 3 | int(escondido()) << 4 | int(main.masmorra != null or main.in_room) << 5
	var e := [main.world.planet, snappedf(at.x, 0.01), snappedf(pl.global_position.y, 0.01), snappedf(at.y, 0.01), snappedf(pl.rotation.y, 0.01),
		[snappedf(q.x, 0.01), snappedf(q.y, 0.01), snappedf(q.z, 0.01), snappedf(q.w, 0.01)], an, anim_n, snappedf(pl.anim.speed_scale, 0.05), fl, snappedf(pl.hp / maxf(pl.max_hp, 1.0), 0.01), pl.form]
	if e == era and era_t < 1.5:
		return       # parado não gasta
	t_conta = 0.0
	era_t = 0.0
	era = e
	_manda("p", {"e": e, "s": snappedf(pos, 0.01)})


# em cena ou no menu inicial ninguém me vê
func escondido() -> bool:
	return not main.started or main.watching or main.corte.kind != "" or get_tree().get_first_node_in_group("filme_on") != null


func _anda(id: String, al: Dictionary, d: Dictionary) -> void:
	var e = d.get("e")
	if not (e is Array) or e.size() < 12 or not (e[5] is Array) or e[5].size() != 4:
		return
	al["planeta"] = int(num(e[0], 0, 99))
	al["lugar"] = Vector2(num(e[1], -1e6, 1e6), num(e[3], -1e6, 1e6))
	al["alto"] = num(e[2], -500, 20000)
	al["hp"] = num(e[10], 0, 1, 1)
	var fl := int(num(e[9], 0, 255))
	al["dentro"] = (fl & 32) != 0
	al["some"] = (fl & 16) != 0
	if not is_instance_valid(al["corpo"]):
		if al["planeta"] != main.world.planet or al["some"] or not main.started or main.talking:
			return
		al["corpo"] = _corpo(id, al["look"], al["nome"], cor(id))
	al["corpo"].chega(e, num(d.get("s"), 0, 600), fl)


func _corpo(id: String, visual: Dictionary, nome: String, c: Color) -> Node3D:
	var x = load("res://scripts/parca.gd").new()
	x.on = self
	x.dono = id
	x.visual = visual
	x.nome = nome
	x.cor_nome = c
	main.add_child(x)
	return x


# ------------------------------------------------------------------ rajadas
func atirei(origem: Vector3, dir: Vector3, grande: float, vermelha: bool) -> void:
	if not ligado() or aliados.is_empty():
		return
	var at: Vector2 = main.world.to_abs(origem)
	_manda("tiro", {"o": [snappedf(at.x, 0.01), snappedf(origem.y, 0.01), snappedf(at.y, 0.01)], "d": [snappedf(dir.x, 0.001), snappedf(dir.y, 0.001), snappedf(dir.z, 0.001)], "g": snappedf(grande, 0.1), "r": vermelha})


func onda(origem: Vector3, dir: Vector3) -> void:
	if ligado() and not aliados.is_empty():
		var at: Vector2 = main.world.to_abs(origem)
		_manda("tiro", {"o": [snappedf(at.x, 0.01), snappedf(origem.y, 0.01), snappedf(at.y, 0.01)], "d": [snappedf(dir.x, 0.001), snappedf(dir.y, 0.001), snappedf(dir.z, 0.001)], "g": 9.0})


func _tiro(id: String, al: Dictionary, d: Dictionary) -> void:
	var o = d.get("o")
	var r = d.get("d")
	if not (o is Array and o.size() == 3 and r is Array and r.size() == 3) or not is_instance_valid(al["corpo"]) or not al["corpo"].visible or get_tree().get_nodes_in_group("blast").size() > 60:
		return
	var p := Vector3(num(o[0], -1e6, 1e6) - main.world.ox, num(o[1], -500, 20000), num(o[2], -1e6, 1e6) - main.world.oz)
	var v := Vector3(num(r[0], -1, 1), num(r[1], -1, 1), num(r[2], -1, 1))
	if v.length() < 0.1:
		return
	if num(d.get("g"), 0, 9) == 9.0:
		main.onda_de_fora(p, v.normalized(), al["corpo"].aura_color)
		return
	# só desenho: quem conta se acertou é o celular de quem atirou
	main.spawn_blast(p, v.normalized(), 0.0, false, num(d.get("g"), 0.5, 4, 1), d.get("r", false) == true, true)


# ------------------------------------------------------------------ duelo
# o golpe vale pelo tipo, não pelo nível: vinte pancadas boas derrubam qualquer um dos dois
func acertei(id: String, forca: float, smash: bool, blow: Dictionary) -> void:
	_manda("golpe", {"f": snappedf(forca, 0.01), "s": smash, "n": str(blow.get("n", "")), "p": snappedf(float(blow.get("power", 1.0)), 0.01)})


func _golpe(id: String, al: Dictionary, d: Dictionary) -> void:
	if duelo != id or not is_instance_valid(al["corpo"]) or main.player.dead:
		return
	var pl = main.player
	var de: Vector3 = al["corpo"].global_position
	var smash: bool = d.get("s", false) == true
	var b: Dictionary = pl.plain_blow(de, num(d.get("p"), 0.3, 1.8, 1.0))
	pl.take_hit(num(d.get("f"), 0.05, 4.0, 1.0) * pl.max_hp * 0.032 / maxf(pl.armor, 0.05), de, smash, b)


func chama(id: String) -> void:
	if duelo != "" or not aliados.has(id):
		return
	if pedido == id:
		aceita()
		return
	pedi = id
	_manda("duelo", {"o": "chama:" + id})
	main._msg("Chamou %s pro X1" % aliados[id]["nome"], 2.0)
	_mudou()


func aceita() -> void:
	if pedido == "" or not aliados.has(pedido):
		return
	_manda("duelo", {"o": "sim:" + pedido})
	_comeca(pedido)


func _duelo(id: String, al: Dictionary, o: String) -> void:
	if not o.ends_with(":" + eu):
		return
	match o.get_slice(":", 0):
		"chama":
			if duelo == "":
				pedido = id
				main._msg("%s te chamou pro X1!\nToque no botão para aceitar" % al["nome"], 5.0)
				main.fx.sound("bipe", 1.8, -2.0)
				_mudou()
		"sim":
			if pedi == id and duelo == "":
				_comeca(id)
		"perdi":
			if duelo == id:
				acaba_duelo("ganhou")
		"parou":
			if duelo == id:
				acaba_duelo("parou")


func _comeca(id: String) -> void:
	pedido = ""
	pedi = ""
	var c = aliados[id]["corpo"]
	if not is_instance_valid(c) or not c.visible or c.global_position.distance_to(main.player.global_position) > 90.0:
		main._msg("Cheguem perto um do outro primeiro", 2.5)
		_manda("duelo", {"o": "parou:" + id})
		_mudou()
		return
	if is_instance_valid(main.enemy):
		main._remove_enemy()
	main.fight = {}
	duelo = id
	var pl = main.player
	pl.hp = pl.max_hp
	pl.ki = pl.max_ki
	pl.stamina = pl.max_stamina
	c.luta(true)
	main.enemy = c
	main.locked = true
	# três segundos para os dois se olharem: ninguém leva golpe na contagem
	pl.invul = 3.0
	for k in 4:
		get_tree().create_timer(0.75 * k + 0.01).timeout.connect(func():
			if duelo == id:
				main._msg(["3", "2", "1", "X1!"][k], 0.7)
				main.fx.sound("boom" if k == 3 else "bipe", 1.2, -4.0))
	_mudou()


# chamado quando a minha vida acaba: no duelo ninguém morre
func perdi() -> bool:
	if duelo == "":
		return false
	_manda("duelo", {"o": "perdi:" + duelo})
	acaba_duelo("perdeu")
	return true


func placar(al: Dictionary) -> String:
	return "Você %d x %d %s" % [al.get("eu_v", 0), al.get("ele_v", 0), al.get("nome", "")]


func acaba_duelo(como: String) -> void:
	if duelo == "":
		return
	var id := duelo
	duelo = ""
	var al: Dictionary = aliados.get(id, {})
	var c = al.get("corpo")
	if is_instance_valid(c):
		c.luta(false)
		if main.enemy == c:
			main.enemy = null
	var pl = main.player
	match como:
		"ganhou":
			al["eu_v"] = al.get("eu_v", 0) + 1
			main._msg("VOCÊ VENCEU O X1!\n%s" % placar(al), 3.5)
			main.fx.slowmo(0.35, 0.7)
			pl.cheer()
		"perdeu":
			al["ele_v"] = al.get("ele_v", 0) + 1
			main._msg("%s venceu o X1.\n%s" % [al.get("nome", ""), placar(al)], 3.5)
			pl.hp = 1.0
			pl.dead = false
			pl.start_action("hurt", 1.6)
			pl.play("Hit_Knockback", 0.9, true, 0.05)
			get_tree().create_timer(2.2).timeout.connect(func():
				if is_instance_valid(pl):
					pl.hp = pl.max_hp)
		"parou":
			main._msg("O X1 parou", 2.0)
	if como != "perdeu":
		pl.hp = pl.max_hp
	_mudou()


# larguei a luta no meio (viajei, me afastei, abri uma cena)
func larga() -> void:
	if duelo != "":
		_manda("duelo", {"o": "parou:" + duelo})
		acaba_duelo("parou")


# ------------------------------------------------------------------ briga dividida: o inimigo de um aparece para o outro, e os dois batem
var t_ini := 0.0
var ini_n := 0
var ini_anim := ""
func _conta_inimigo(delta: float) -> void:
	var e = main.enemy
	if not is_instance_valid(e) or e.get("remoto") == true:
		if inimigo_era != null:
			inimigo_era = null
			_manda("ini", {"o": "some"})
		return
	if aliados.is_empty():
		return
	if inimigo_era != e:
		inimigo_era = e
		ini_n += 1
		var l := {}
		var fonte: Dictionary = e.boss["look"] if not e.boss.is_empty() and e.boss.has("look") else e.visual_pronto
		for k in fonte:
			if fonte[k] is int or fonte[k] is float or fonte[k] is String:
				l[k] = fonte[k]
		_manda("ini", {"o": "novo", "l": l, "n": str(e.boss.get("name", "Cobrador")), "t": snappedf(e.model.scale.y, 0.01), "k": ini_n})
	t_ini += delta
	var an: String = e.anim.assigned_animation
	var pos: float = e.anim.current_animation_position if e.anim.is_playing() else 0.0
	if t_ini < (0.06 if an != ini_anim else 0.15):
		return
	t_ini = 0.0
	if an != ini_anim:
		ini_anim = an
		anim_n = (anim_n + 1) % 1000
	var at: Vector2 = main.world.to_abs(e.global_position)
	var q: Quaternion = e.model.basis.orthonormalized().get_rotation_quaternion()
	var fl := int(e.in_air()) | int(e.grounded) << 1 | int(e.aura_goal > 0.0) << 2 | int(e.dead) << 3 | int(escondido()) << 4 | int(main.masmorra != null or main.in_room) << 5
	_manda("ini", {"o": "p", "k": ini_n, "s": snappedf(pos, 0.01), "e": [main.world.planet, snappedf(at.x, 0.01), snappedf(e.global_position.y, 0.01), snappedf(at.y, 0.01), snappedf(e.rotation.y, 0.01),
		[snappedf(q.x, 0.01), snappedf(q.y, 0.01), snappedf(q.z, 0.01), snappedf(q.w, 0.01)], an, anim_n, snappedf(e.anim.speed_scale, 0.05), fl, snappedf(e.hp / maxf(e.max_hp, 1.0), 0.005), 0]})


func _inimigo(id: String, al: Dictionary, d: Dictionary) -> void:
	match str(d.get("o", "")):
		"novo":
			_tira_boneco(id)
			al["ini"] = d
		"some":
			al.erase("ini")
			if bonecos.has(id) and is_instance_valid(bonecos[id]):
				bonecos[id].visto = -99.0 if not bonecos[id].dead else Time.get_ticks_msec() * 0.001 - 2.0
		"p":
			var e = d.get("e")
			if not (e is Array) or e.size() < 12 or not (e[5] is Array) or e[5].size() != 4 or not al.has("ini"):
				return
			if not is_instance_valid(bonecos.get(id)):
				var onde := Vector2(num(e[1], -1e6, 1e6), num(e[3], -1e6, 1e6))
				if int(num(e[0], 0, 99)) != main.world.planet or not main.started or main.talking or onde.distance_to(main.world.to_abs(main.player.global_position)) > 160.0:
					return
				var look = al["ini"].get("l", {})
				var visual: Dictionary = main.Look.limpo(look) if look is Dictionary else {}
				if visual.is_empty():
					visual = main.Look.full(main.Look.preset("Humano"))
				var c := _corpo(id, visual, str(al["ini"].get("n", "Cobrador")).left(24), Color(1.0, 0.45, 0.40))
				c.bicho = true
				c.model.scale = Vector3.ONE * num(al["ini"].get("t"), 0.5, 4.0, 1.38)
				c.boss = {}
				bonecos[id] = c
			bonecos[id].visto = Time.get_ticks_msec() * 0.001
			bonecos[id].chega(e, num(d.get("s"), 0, 600), int(num(e[9], 0, 255)))
			bonecos[id].hp = maxf(num(e[10], 0, 1, 1) * bonecos[id].max_hp, 0.01)


func _tira_boneco(id: String) -> void:
	if not bonecos.has(id):
		return
	var c = bonecos[id]
	bonecos.erase(id)
	if is_instance_valid(c):
		if main.enemy == c:
			main.enemy = null
		c.queue_free()


# perto da briga do amigo, sem briga minha: o inimigo dele vira meu alvo também
func _junta_briga() -> void:
	if main.talking or main.masmorra != null and bonecos.is_empty():
		return
	var e = main.enemy
	if is_instance_valid(e):
		if e.get("remoto") == true and e.bicho and (e.global_position.distance_to(main.player.global_position) > 60.0 or not e.visible or e.dead):
			main.enemy = null
		return
	if main.player_dead or main.fight.size() > 0:
		return
	for id in bonecos:
		var c = bonecos[id]
		if is_instance_valid(c) and c.visible and not c.dead and c.global_position.distance_to(main.player.global_position) < 32.0:
			main.enemy = c
			if not has_meta("ajuda"):
				set_meta("ajuda", 1)
				main._msg("Ajude %s na briga!" % aliados[id]["nome"], 2.5)
			return


func ajudei(id: String, dano: float, smash: bool, blow: Dictionary) -> void:
	_manda("ini_g", {"p": id, "f": snappedf(dano, 0.1), "s": smash, "w": snappedf(float(blow.get("power", 1.0)), 0.01)})


func _ajuda(al: Dictionary, d: Dictionary) -> void:
	if str(d.get("p", "")) != eu or not is_instance_valid(main.enemy) or main.enemy.get("remoto") == true or main.enemy.dead or main.talking:
		return
	var de: Vector3 = al["corpo"].global_position if is_instance_valid(al["corpo"]) else main.player.global_position
	# cada pancada vale no máximo um sexto da vida: amigo forte ajuda, não acaba a sua luta sozinho
	main.enemy.provoca(al["corpo"])
	main.enemy.take_damage(num(d.get("f"), 0.0, main.enemy.max_hp / 6.0), d.get("s", false) == true, "", main.enemy.plain_blow(de, num(d.get("w"), 0.3, 1.8, 1.0)))


# quem ajuda também se arrisca: a força vai em pedaços da vida de quem apanha, para nível diferente não virar uma pancada só
func bateu_no_amigo(id: String, dano: float, forte: bool, blow: Dictionary) -> void:
	_manda("ini_b", {"p": id, "f": snappedf(dano / maxf(main.enemy.dmg if is_instance_valid(main.enemy) else 8.0, 1.0), 0.01), "s": forte, "w": snappedf(float(blow.get("power", 1.0)), 0.01)})


func _troco(id: String, _al: Dictionary, d: Dictionary) -> void:
	var c = bonecos.get(id)
	if str(d.get("p", "")) != eu or not is_instance_valid(c) or main.talking or main.player.dead or c.global_position.distance_to(main.player.global_position) > 14.0:
		return
	var pl = main.player
	pl.take_hit(num(d.get("f"), 0.0, 3.0, 1.0) * pl.max_hp * 0.07, c.global_position, d.get("s", false) == true, pl.plain_blow(c.global_position, num(d.get("w"), 0.3, 1.8, 1.0)))


# ------------------------------------------------------------------ achar o amigo
func vai_ate(id: String) -> void:
	if not aliados.has(id):
		return
	var al: Dictionary = aliados[id]
	if al["planeta"] < 0 or al.get("some", false):
		main._msg("%s está vendo uma cena. Espere um pouco." % al["nome"], 2.5)
		return
	if al["dentro"]:
		main._msg("%s está num lugar fechado agora" % al["nome"], 2.5)
		return
	if main.masmorra != null or main.in_room or duelo != "" or main.player_dead:
		main._msg("Agora não dá: saia daqui primeiro", 2.0)
		return
	if al["planeta"] != main.world.planet:
		if al["planeta"] > main.progress.chapter:
			main._msg("%s está num planeta que você ainda não abriu" % al["nome"], 3.0)
			return
		main.change_planet(al["planeta"])
	main.travel((al["lugar"] as Vector2) + Vector2(2.5, 2.5))
	main._msg("Você está com %s" % al["nome"], 2.0)
