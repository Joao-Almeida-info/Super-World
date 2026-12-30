extends Node3D
# A TARDE NO TERREIRO: o jogador é criança e aprende a jogar brincando com os irmãos.
# Cada gesto tem um motivo dentro da brincadeira, e ninguém aqui diz o que cada um vai virar.
signal acabou
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
const Cap = preload("res://scripts/capitulo1.gd")
const Palcos = preload("res://scripts/mundo_palcos.gd")
const Dedo = preload("res://scripts/dedo.gd")
const PISO := "passo_mato"
const LENHA := Vector3(-6.4, 0, 1.2)
const ARVORE := Vector3(-1.2, 0, 7.6)
const PORTA := Vector3(0, 0, -8.0)
const COR := {"caio": Color(1.0, 0.60, 0.48), "treme": Color(0.80, 0.92, 1.0), "calmo": Color(0.86, 0.82, 0.74), "lenta": Color(0.70, 0.86, 0.95), "ri": Color(1.0, 0.88, 0.45), "cola": Color(0.82, 0.90, 0.78), "prato": Color(0.92, 0.82, 1.0), "ione": Color(0.84, 0.76, 1.0)}
# quem é quem: raça, altura, roupa, onde começa, o que faz parado
const GENTE := {
	"treme": ["Ferino", 132, Vector3(-3.2, 0, -1.0), "p/a_susto", {"c1": 12, "voice": 2}],
	"calmo": ["Rochoso", 146, Vector3(1.8, 0, 0.4), "p/fold", {"c1": 30}],
	"lenta": ["Abissal", 136, Vector3(-4.6, 0, 3.6), "p/calm", {"sex": 1, "c1": 9}],
	"ri": ["Áureo", 138, Vector3(5.6, 1.0, 3.6), "Dance_Loop", {"c1": 3}],
	"cola": ["Autômato", 140, Vector3(3.95, 0, -6.25), "Sitting_Idle_Loop", {"c1": 22}],
	"prato": ["Astral", 134, Vector3(3.2, 0, -5.0), "p/a_conta", {"sex": 1, "c1": 14}],
}
var main
var on := false
var passo := ""
var G := {}                    # nome -> ator
var M := {}                    # nome -> movimento {alvo, vel, para, pose}
var O := Vector3.ZERO          # centro do terreiro, em coordenada do planeta
var pl
var look0 := {}
var estado := {}
var dedo: Control
var camada: CanvasLayer
var fala_l: Label
var pula: Button
var boca = null
var boca_t := 0.0
var meta := ""
var usa_agora := {}
var livres: Array = []         # botões que já foram ensinados
var andou := 0.0
var virou := 0.0
var ultimo := Vector3.ZERO
var yaw0 := 0.0
var pegos := {}
var pancadas := 0
var bateu := false
var abriu := false
var fim := false
var foge_t := 0.0
var fugas := 0
var lenha: Node3D
var pau: Node3D
var sumiu: Array = []
var olho: Camera3D
var olho_de := Vector3.ZERO
var olho_ate := Vector3.ZERO
var olho_alvo := Vector3.ZERO
var olho_t := 0.0
var vez := 0                   # muda quando a brincadeira é encerrada: quem estava esperando desiste


func entra(m) -> void:
	main = m
	pl = main.player
	process_priority = 901
	main.talking = true
	main._curtain()
	main.curtain.color = Color.BLACK
	main.curtain.visible = true
	main.curtain.modulate.a = 1.0
	look0 = pl.look.duplicate(true)
	estado = {"hp": pl.hp, "st": pl.stamina, "ki": pl.ki, "andar": main.progress.n.get("andar", 0), "yaw": main.cam_yaw, "pos": main.world.to_abs(pl.global_position), "clima": main.vida.weather, "bt": {}, "mapa": main.minimap.visible}
	for k in main.buttons:
		estado["bt"][k] = main.buttons[k].visible
	main.progress.n["andar"] = 0
	_acha_lugar()
	for i in 40:
		await get_tree().process_frame
	_alinha()
	_monta()
	await get_tree().process_frame
	pl.set_look(Cap._menor(look0))
	_poe(Vector3(0.3, 0, 2.2), Vector3(0, 0, -1))
	for k in GENTE:
		var q: Array = GENTE[k]
		var d: Dictionary = Look.preset(q[0])
		d.merge({"kid": 1, "alt": q[1], "build": 0, "beard": 0, "acc": 0, "marks": 0, "acess": 0, "corpo": 2 if q[0] != "Rochoso" else 0}, true)
		d.merge(q[4], true)
		_gente(k, d, q[2], q[3])
		await get_tree().process_frame
	_gente("caio", Cap.CAIO_MENINO, Vector3(0.6, 0, -1.2), "p/hip")
	await get_tree().process_frame
	_gente("ione", main.Story.CH[0]["mlook"], Vector3(-5.6, 0, -5.4), "p/check")
	_tela()
	main.masmorra = self
	on = true
	await get_tree().process_frame
	main.talking = false
	main.hud.visible = true
	main.lift(1.2)
	_roteiro()


# o pedaço mais plano num raio curto, longe da vila
func _acha_lugar() -> void:
	var w = main.world
	var a: Vector2 = w.spawn
	var melhor := 1e9
	for i in 260:
		var v := Vector2.from_angle(i * 2.4) * (270.0 + i * 1.2)
		var p := a + v
		var h: float = w.height(p.x, p.y)
		if h < 4.0 or h > 90.0:
			continue
		var pior := 0.0
		for k in 16:
			var r: float = 6.0 if k % 2 == 0 else 12.0
			pior = maxf(pior, absf(w.height(p.x + cos(k * 0.785) * r, p.y + sin(k * 0.785) * r) - h))
		pior += i * 0.003
		if not main.places.inside(Vector3(p.x - w.ox, h, p.y - w.oz), 60.0).is_empty():
			pior += 25.0
		if pior < melhor:
			melhor = pior
			O = Vector3(p.x, h, p.y)
	main.travel(Vector2(O.x, O.z))
	pl.flying = false
	pl.velocity = Vector3.ZERO


func _alinha() -> void:
	var w = main.world
	global_position = Vector3(O.x - w.ox, O.y, O.z - w.oz)


func _chao(p: Vector3) -> float:
	return main.world.ground(p.x, p.z)


func _monta() -> void:
	for q in [["quintal", Vector3.ZERO], ["arvore_conta", ARVORE], ["lenha", LENHA]]:
		var n := Node3D.new()
		add_child(n)
		n.position = q[1]
		n.global_position.y = _chao(n.global_position)
		Palcos.new()._faz(q[0], n)
		if q[0] == "lenha":
			lenha = n
			n.rotation.y = 1.25
	var c := StaticBody3D.new()
	c.collision_layer = 1
	c.collision_mask = 0
	add_child(c)
	for q in [[Vector3(0, 1.5, -11.6), Vector3(8.0, 4.0, 5.0), 0.0], [Vector3(4.6, 0.4, -5.4), Vector3(2.4, 0.9, 1.1), 0.0], [Vector3(5.95, 0.45, 3.6), Vector3(4.8, 1.05, 0.55), 0.0], [LENHA + Vector3(0, 0.6, 0), Vector3(2.4, 1.3, 1.0), 1.25], [ARVORE + Vector3(0, 1.5, 0), Vector3(0.7, 3.4, 0.7), 0.0]]:
		var b := BoxShape3D.new()
		b.size = q[1]
		var s := CollisionShape3D.new()
		s.shape = b
		s.position = q[0]
		s.rotation.y = q[2]
		c.add_child(s)
	pau = Node3D.new()
	add_child(pau)
	Palcos.new()._faz("pau_solto", pau)
	pau.visible = false


func _gente(k: String, d: Dictionary, at: Vector3, pose: String) -> void:
	var a = Ator.new()
	add_child(a)
	a.build_body()
	a.apply_look(main.saga._look({"look": d, "ch": 0}))
	a.who = k
	for c in a.get_children():
		if c is CollisionShape3D:
			c.disabled = true      # ninguém trava o caminho de ninguém
	a.position = at
	a.global_position.y = _chao(a.global_position) + at.y
	a.grounded = true
	a.play(pose, 1.0, true, 0.0)
	a.anim.seek(randf() * 1.5, true)
	G[k] = a
	M[k] = {"alvo": Vector3.INF, "vel": 0.0, "pose": pose, "alto": at.y, "olha": true}


func _poe(p: Vector3, frente: Vector3) -> void:
	pl.global_position = to_global(p)
	pl.global_position.y = _chao(pl.global_position)
	pl.velocity = Vector3.ZERO
	pl.flying = false
	pl.falling = false
	pl.action = ""
	pl.face(frente)
	main.cam_yaw = atan2(-frente.x, -frente.z)
	main.cam_pitch = 0.18
	main.cam_focus = pl.global_position + Vector3(0, 1.0, 0)


# ---------------------------------------------------------------- tela
func _tela() -> void:
	camada = CanvasLayer.new()
	camada.layer = 12
	add_child(camada)
	dedo = Dedo.new()
	camada.add_child(dedo)
	fala_l = Label.new()
	fala_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fala_l.add_theme_font_size_override("font_size", 27)
	fala_l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06))
	fala_l.add_theme_constant_override("outline_size", 10)
	fala_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(fala_l)
	fala_l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fala_l.offset_top = -92
	fala_l.offset_bottom = -44
	pula = Button.new()
	pula.text = "Já sei jogar"
	pula.add_theme_font_size_override("font_size", 19)
	pula.custom_minimum_size = Vector2(150, 48)
	pula.position = Vector2(18, 16)
	var toques := [0]
	pula.pressed.connect(func():
		toques[0] += 1
		if toques[0] == 1:
			pula.text = "Pular mesmo?"
			get_tree().create_timer(3.0).timeout.connect(func():
				toques[0] = 0
				if is_instance_valid(pula):
					pula.text = "Já sei jogar")
		else:
			_acaba())
	camada.add_child(pula)


# fala solta no ar, sem parar o jogo. A boca mexe em quem falou
func fala(k: String, tx: String, cauda := 0.55) -> void:
	var v := vez
	fala_l.text = tx
	fala_l.add_theme_color_override("font_color", COR.get(k, Color.WHITE))
	boca = G.get(k)
	boca_t = 0.35 + tx.length() / 17.0
	main.fx.sound("bipe", 0.9 + 0.12 * (COR.keys().find(k) % 6), -16.0)
	await get_tree().create_timer(boca_t + cauda).timeout
	if v == vez and fala_l.text == tx:
		fala_l.text = ""


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _botao(k: String) -> Vector2:
	var b: Control = main.buttons[k]
	return b.position + b.size * 0.5


func ensina(modo: String, tx: String, botao := "") -> void:
	var s := get_viewport().get_visible_rect().size
	var at := s * 0.5
	var r := 60.0
	if botao != "":
		if not botao in livres:
			livres.append(botao)
		at = _botao(botao)
		r = main.buttons[botao].size.x * 0.5
	elif modo == "joystick":
		at = main.joy_base.position + main.joy_base.size * 0.5
	elif modo == "arrasta":
		at = Vector2(s.x * 0.68, s.y * 0.42)
	elif modo == "risco":
		at = Vector2(s.x * 0.62, 34.0)
	dedo.mostra(modo, at, r, tx)


func cala() -> void:
	dedo.mostra("")


# ---------------------------------------------------------------- quem anda
# casa, mesa, muro, lenha, tronco e varal: [x0, z0, x1, z1], já com a folga do ombro
const CHEIOS := [[-4.4, -14.5, 4.4, -8.75], [3.0, -6.75, 6.2, -4.05], [3.1, 2.95, 8.8, 4.25], [-7.5, -0.4, -5.3, 2.8], [-1.9, 6.9, -0.5, 8.3], [-7.7, -4.85, -2.8, -4.35]]


func _corta(a: Vector2, b: Vector2, r: Array) -> bool:
	if a.x > r[0] and a.x < r[2] and a.y > r[1] and a.y < r[3] or b.x > r[0] and b.x < r[2] and b.y > r[1] and b.y < r[3]:
		return false      # sai de dentro, ou vai para dentro (banco da mesa, degrau): essa coisa não barra
	for i in range(1, 24):
		var p := a.lerp(b, i / 24.0)
		if p.x > r[0] and p.x < r[2] and p.y > r[1] and p.y < r[3]:
			return true
	return false


# quinas por onde passar até chegar sem atravessar nada
func _rota(a: Vector2, b: Vector2, funda := 0) -> Array:
	for r in CHEIOS:
		if _corta(a, b, r) and funda < 4:
			var melhor := []
			var nota := INF
			for q in [Vector2(r[0] - 0.1, r[1] - 0.1), Vector2(r[2] + 0.1, r[1] - 0.1), Vector2(r[0] - 0.1, r[3] + 0.1), Vector2(r[2] + 0.1, r[3] + 0.1)]:
				if _corta(a, q, r):
					continue
				var n: float = a.distance_to(q) + q.distance_to(b) + (6.0 if _corta(q, b, r) else 0.0)
				if n < nota:
					nota = n
					melhor = [q]
			if melhor.is_empty():
				break
			return _rota(a, melhor[0], funda + 1) + _rota(melhor[0], b, funda + 1)
	return [b]


func vai(k: String, alvo: Vector3, vel: float, pose := "") -> void:
	var rota := _rota(Vector2(G[k].position.x, G[k].position.z), Vector2(alvo.x, alvo.z))
	M[k]["rota"] = rota.slice(1).map(func(q): return Vector3(q.x, 0, q.y))
	alvo = Vector3(rota[0].x, 0, rota[0].y)
	M[k]["alvo"] = alvo
	M[k]["vel"] = vel
	if pose != "":
		M[k]["pose"] = pose


func faz(k: String, pose: String, ritmo := 1.0) -> void:
	M[k]["alvo"] = Vector3.INF
	M[k]["rota"] = []
	M[k]["pose"] = pose
	G[k].play(pose, ritmo, true, 0.15)


func _anda(delta: float) -> void:
	for k in G:
		var a = G[k]
		var m: Dictionary = M[k]
		if m.has("solto"):
			continue
		if m["alvo"] != Vector3.INF:
			var d: Vector3 = m["alvo"] - a.position
			d.y = 0.0
			if d.length() < 0.12 and not m.get("rota", []).is_empty():
				m["alvo"] = m["rota"].pop_front()
			elif d.length() < 0.12:
				m["alvo"] = Vector3.INF
				a.velocity = Vector3.ZERO
				a.play(m["pose"], 1.0, false, 0.25)
			else:
				var v: float = m["vel"]
				a.velocity = d.normalized() * v
				a.position += d.limit_length(v * delta)
				a.turn(d.normalized(), delta, 10.0)
				var n: String = "c/calma" if v < 1.8 else ("c/trota" if v < 3.9 else "Jog_Fwd_Loop")
				a.play(n, v / float(a.STRIDE[n]) * 1.25, false, 0.2)      # perna curta, passo ligeiro
		else:
			a.velocity = Vector3.ZERO
			if m["olha"] and a.position.distance_to(to_local(pl.global_position)) < 7.0 and not str(m["pose"]).begins_with("Sit"):
				a.turn((pl.global_position - a.global_position) * Vector3(1, 0, 1), delta, 4.0)
			if not a.anim.is_playing():
				a.play(m["pose"], 1.0, false, 0.3)
		a.gaze = pl.global_position + Vector3(0, 1.0, 0) if m["olha"] and a.global_position.distance_to(pl.global_position) < 8.0 else Vector3.INF
		a.global_position.y = _chao(a.global_position) + float(m["alto"])
		if str(m["pose"]) == "Sitting_Idle_Loop" and m["alvo"] == Vector3.INF:
			var sk: Skeleton3D = a.skeleton
			var q: float = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis"))).origin.y - a.global_position.y
			a.global_position.y += 0.53 - q
	if boca != null and is_instance_valid(boca):
		boca_t -= delta
		boca.lip = Vector2(0.35 + 0.35 * sin(boca_t * 21.0), 0.45) if boca_t > 0.0 else Vector2(-1, 0)
		if boca_t <= 0.0:
			boca = null


func _perto(k: String) -> float:
	var d: Vector3 = G[k].global_position - pl.global_position
	d.y = 0.0
	return d.length()


# ---------------------------------------------------------------- a brincadeira
func _roteiro() -> void:
	var v := vez
	await _espera(1.0)
	if v != vez: return
	pl.face(G["caio"].global_position - pl.global_position)
	faz("caio", "p/palm", 0.9)
	await _espera(0.35)
	main.fx.sound("tapa", 1.2, -8.0)
	await fala("caio", "Tá com você!", 0.1)
	if v != vez: return
	vai("caio", ARVORE + Vector3(1.6, 0, -0.6), 4.6, "p/ri")
	vai("treme", Vector3(-5.0, 0, -2.0), 4.4)
	vai("lenta", Vector3(-3.6, 0, 4.4), 0.9)
	passo = "anda"
	meta = "Pega-pega"
	andou = 0.0
	ensina("joystick", "Arraste aqui para andar")
	if not await _ate(func(): return andou > 3.5): return
	virou = 0.0
	ensina("arrasta", "Arraste deste lado para olhar em volta")
	if not await _ate(func(): return virou > 1.3): return
	# ---- pega: a lenta, o que treme, o do muro
	passo = "pega"
	ensina("", "Encoste em três. Empurre tudo para correr")
	foge_t = 1.0
	if not await _ate(func(): return pegos.size() >= 1): return
	await _espera(1.6)
	if v != vez: return
	if not pegos.has("ri"):
		fala("ri", "Aqui em cima ninguém pega!")
		ensina("toque", "Encoste no muro e pule", "pulo")
	if not await _ate(func(): return pegos.size() >= 3): return
	cala()
	await _espera(1.6)
	if v != vez: return
	# ---- o calmo
	passo = "bate"
	meta = "O que não correu"
	faz("calmo", "p/fold")
	await fala("calmo", "Eu não corri. Você nem viu.")
	await fala("calmo", "Pode empurrar. Três vezes.")
	if v != vez: return
	pancadas = 0
	ensina("toque", "Chegue perto e toque em Atacar", "atk")
	if not await _ate(func(): return pancadas >= 3): return
	cala()
	await _espera(1.3)
	if v != vez: return
	passo = "defende"
	await fala("calmo", "Agora eu. Tudo de uma vez.")
	while v == vez:
		ensina("segura", "Fique de frente e segure Defesa", "blk")
		if not await _ate(func(): return main.btn["blk"] and _perto("calmo") < 6.0): return
		await _empurrao()
		if v != vez: return
		if bateu:
			break
	cala()
	await fala("calmo", "Segurou.")
	if v != vez: return
	# ---- esquiva
	passo = "esquiva"
	meta = "Lá vem lenha"
	M["ri"]["alto"] = 0.0      # pulou do muro
	main.fx.sound("pisada", 1.1, -6.0)
	G["ri"].position.z = 2.85
	vai("ri", Vector3(-3.6, 0, 1.0), 4.6, "p/a_ri")
	await fala("ri", "Ei, menor! Pensa rápido!")
	while v == vez:
		ensina("toque", "Quando a lenha vier, toque em Esquiva", "dodge")
		await _espera(0.9)
		if v != vez: return
		if await _arremesso():
			break
	cala()
	await fala("ri", "Errei de propósito!")
	if v != vez: return
	# ---- esconde
	passo = "conta"
	meta = "Esconde-esconde"
	vai("caio", ARVORE + Vector3(0.0, 0, -0.72), 3.0, "p/a_testa")
	M["caio"]["olha"] = false
	await fala("caio", "Agora eu conto. Quem fizer barulho, eu acho.")
	if v != vez: return
	vai("treme", Vector3(6.6, 0, 5.0), 3.2, "p/agacha")
	vai("lenta", Vector3(-7.0, 0, -6.0), 1.0, "p/senta")
	vai("ri", Vector3(4.6, 0, -7.4), 4.2, "p/agacha")
	vai("calmo", Vector3(1.8, 0, 0.4), 1.4, "p/fold")
	G["caio"].turn(ARVORE - G["caio"].position, 1.0, 50.0)
	_conta()
	ensina("toque", "Ligue o Andar e vá para trás da lenha", "andar")
	if not await _ate(func(): return passo == "escondido"): return
	ensina("", "Fique quieto")
	await _procura()
	if v != vez: return
	# ---- jantar
	passo = "chama"
	meta = "A Ione chamou"
	cala()
	main.progress.n["andar"] = 0
	vai("ione", PORTA + Vector3(-0.9, 0, 0.5), 1.4, "g/calm")
	main.fx.sound("panela", 1.0, -4.0)
	await fala("ione", "Vem comer!")
	if v != vez: return
	for k in ["treme", "ri", "calmo", "lenta"]:
		vai(k, Vector3([5.2, 3.95, 5.2, 3.4][["treme", "ri", "calmo", "lenta"].find(k)], 0, [-4.55, -4.55, -6.25, -6.6][["treme", "ri", "calmo", "lenta"].find(k)]), 4.0 if k != "lenta" else 1.0, "Sitting_Idle_Loop" if k != "lenta" else "p/calm")
	vai("caio", Vector3(1.9, 0, -5.0), 3.6, "p/hip")
	await fala("ione", "Menor, vê se não perdeu nada correndo.")
	if v != vez: return
	passo = "menu"
	abriu = false
	ensina("risco", "Puxe o dedo de cima para baixo: abre o menu")
	if not await _ate(func(): return abriu): return
	cala()
	if not await _ate(func(): return not main.talking): return
	passo = "porta"
	meta = "Vá até a Ione, na porta"
	ensina("", "Chegue perto da Ione")
	if not await _ate(func(): return usa_agora.has("kind")): return
	ensina("toque", "Toque para falar", "use")
	if not await _ate(func(): return passo == "fim"): return
	await _despedida()


# espera a condição; devolve falso se a brincadeira foi encerrada
func _ate(f: Callable) -> bool:
	var v := vez
	while v == vez:
		if f.call():
			return true
		await get_tree().process_frame
	return false


func _pegou(k: String) -> void:
	if pegos.has(k):
		return
	pegos[k] = 1
	main.fx.sound("tapa", 1.3, -7.0)
	main.ajustes.buzz(20)
	match k:
		"treme":
			faz("treme", "p/a_recua")
			fala(k, "Eu... eu deixei.")
		"lenta":
			faz("lenta", "p/calm")
			fala(k, "Pegou. Cansou?")
		"ri":
			# a cauda derruba a lenha: quem ri alto também esbarra
			faz("ri", "p/ri")
			main.fx.sound("pau", 0.9, -3.0)
			fala(k, "Trapaça! Você voou!")
	ensina("", "Encoste em três. Empurre tudo para correr" if pegos.size() < 3 else "")


func _pega(delta: float) -> void:
	foge_t -= delta
	# perto dela, a perna pesa. Ninguém repara
	if _perto("lenta") < 3.0:
		pl.stamina = maxf(8.0, pl.stamina - 22.0 * delta)
	if not pegos.has("lenta") and _perto("lenta") < 1.05:
		_pegou("lenta")
	if not pegos.has("treme"):
		var d := _perto("treme")
		if d < 1.05:
			_pegou("treme")
		elif d < 3.6 and foge_t <= 0.0:
			# ele some para o lado antes de você decidir. Duas vezes. Na terceira a perna trava
			fugas += 1
			foge_t = 1.3
			if fugas <= 2:
				var f: Vector3 = (G["treme"].position - to_local(pl.global_position)) * Vector3(1, 0, 1)
				var p: Vector3 = G["treme"].position + f.normalized().rotated(Vector3.UP, 0.9 if fugas == 1 else -0.9) * 5.0
				if Vector2(p.x, p.z).length() > 7.5 or p.z < -4.0:
					p = Vector3(1.5, 0, 1.5) if fugas == 1 else Vector3(-2.5, 0, -1.5)
				vai("treme", p, 7.5, "p/a_susto")
				fala("treme", "Não, não, não!" if fugas == 1 else "Eu não quero ser o pego!")
			else:
				faz("treme", "p/hurt_down" if false else "p/a_joelho")
	if not pegos.has("ri") and _perto("ri") < 1.55 and pl.global_position.y > _chao(pl.global_position) + 0.35:
		_pegou("ri")


func on_bate() -> void:
	if passo != "bate" or _perto("calmo") > 2.3:
		return
	await _espera(0.16)
	pancadas += 1
	faz("calmo", "p/fold")
	G["calmo"].position += ((G["calmo"].global_position - pl.global_position) * Vector3(1, 0, 1)).normalized() * 0.10
	main.fx.sound("corpo", 1.2, -5.0)
	fala("calmo", ["Uma.", "Duas.", "Três."][mini(pancadas, 3) - 1], 0.8)


# ele devolve tudo de uma vez. Avisa com o corpo antes
func _empurrao() -> void:
	bateu = false
	var c = G["calmo"]
	var v := vez
	var d: Vector3 = (pl.global_position - c.global_position) * Vector3(1, 0, 1)
	if d.length() > 1.3:
		vai("calmo", to_local(pl.global_position - d.normalized() * 1.0), 2.4, "p/calm")
		await _espera(minf(2.2, d.length() / 2.4))
		if v != vez: return
	faz("calmo", "p/palm", 0.55)
	main.fx.sound("warn", 0.9, -12.0)
	await _espera(0.62)
	if v != vez: return
	d = ((pl.global_position - c.global_position) * Vector3(1, 0, 1)).normalized()
	bateu = main.btn["blk"]
	main.fx.shake(0.15)
	main.ajustes.buzz(45)
	pl.push = d * (4.5 if bateu else 9.0)
	if bateu:
		main.fx.sound("block", 1.0)
		main.fx.flash(pl.global_position + Vector3(0, 0.9, 0) - d * 0.4, Color(0.5, 0.8, 1.0), 1.0)
	else:
		main.fx.sound("corpo", 0.8)
		pl.start_action("hurt", 1.0)
		pl.play("Hit_Knockback", 1.1, true, 0.03)
		await _espera(1.1)
		if v != vez: return
		faz("calmo", "p/a_oferece")
		await fala("calmo", "Levanta. De novo.")


# um pedaço de lenha pelo ar. Verdadeiro se a criança saiu do caminho
func _arremesso() -> bool:
	var a = G["ri"]
	var v := vez
	a.turn((pl.global_position - a.global_position) * Vector3(1, 0, 1), 1.0, 50.0)
	faz("ri", "OverhandThrow", 1.0)
	await _espera(0.45)
	if v != vez: return false
	pau.visible = true
	var de: Vector3 = a.global_position + Vector3(0, 1.25, 0)
	var ate: Vector3 = pl.global_position + Vector3(0, 0.95, 0)
	var lado0: Vector3 = pl.global_position
	main.fx.sound("whoosh", 1.0, -4.0)
	var t := 0.0
	var saiu := false
	while t < 1.0 and v == vez:
		t += get_process_delta_time() / 0.85
		pau.global_position = de.lerp(ate, t) + Vector3(0, 0.9 * sin(minf(t, 1.0) * PI), 0)
		pau.rotation = Vector3(t * 9.0, t * 4.0, t * 13.0)
		saiu = saiu or pl.action == "dodge"
		await get_tree().process_frame
	if v != vez: return false
	var fora: bool = saiu or ((pl.global_position - lado0) * Vector3(1, 0, 1)).length() > 0.9 and pl.action == "dodge"
	if fora:
		main.fx.sound("pau", 1.1, -3.0)
		main.fx.sound("dodge", 1.2, -6.0)
	else:
		main.fx.sound("pau", 1.3, -1.0)
		main.fx.shake(0.1)
		pl.start_action("hurt", 0.36)
		pl.play("p/hurt_head", 1.0, true, 0.03)
		fala("ri", "Na testa! De novo, de novo!")
	# o pau quica e para no chão
	var p0: Vector3 = pau.global_position
	var dir := (ate - de) * Vector3(1, 0, 1)
	var fim_p: Vector3 = p0 + dir.normalized() * (2.0 if fora else -0.7)
	fim_p.y = _chao(fim_p) + 0.06
	var tw := create_tween()
	tw.tween_method(func(k: float):
		pau.global_position = p0.lerp(fim_p, k) + Vector3(0, 0.25 * sin(k * PI), 0)
		pau.rotation = pau.rotation.lerp(Vector3(0, 0.7, 0), k * 0.3), 0.0, 1.0, 0.4)
	await _espera(1.4)
	return fora


func _conta() -> void:
	var v := vez
	var n := 1
	var N := ["", "Um...", "Dois...", "Três...", "Quatro...", "Cinco...", "Seis...", "Sete...", "Oito...", "Nove...", "Dez!"]
	while v == vez and passo == "conta":
		await fala("caio", N[n], 0.75)
		if v != vez or passo != "conta":
			return
		var rapido: bool = pl.velocity.length() > 2.6
		if rapido and n > 1:
			# ouviu passo: vira a cabeça e começa outra vez
			M["caio"]["olha"] = true
			main.fx.sound("an_susto", 1.0, -10.0)
			await fala("caio", "Ouvi pé correndo! De novo!", 0.5)
			if v != vez: return
			M["caio"]["olha"] = false
			G["caio"].turn(ARVORE - G["caio"].position, 1.0, 50.0)
			ensina("toque", "Correndo ele ouve. Ligue o Andar", "andar")
			n = 1
			continue
		if _atras_lenha():
			passo = "escondido"
			return
		n += 1
		if n > 10:
			await fala("caio", "Ainda te vejo. Vai logo, menor!", 0.4)
			n = 1


func _atras_lenha() -> bool:
	var p: Vector3 = to_local(pl.global_position) - LENHA
	return Vector2(p.x, p.z).length() < 2.6 and p.x < -0.2


func _procura() -> void:
	var v := vez
	M["caio"]["olha"] = true
	await fala("caio", "Dez! Lá vou eu!", 0.2)
	if v != vez: return
	for q in [["treme", Vector3(5.6, 0, 4.9), "Achei."], ["ri", Vector3(3.9, 0, -7.0), "Achei. Dá para ouvir você rindo."], ["lenta", Vector3(-5.9, 0, -5.4), "Achei."]]:
		vai("caio", q[1], 5.2, "p/a_aponta")
		if not await _ate(func(): return M["caio"]["alvo"] == Vector3.INF): return
		faz(q[0], "p/a_ombros")
		await fala("caio", q[2], 0.2)
		if v != vez: return
	# o menor, ninguém acha. Ele passa a um metro
	vai("caio", LENHA + Vector3(1.6, 0, 0.6), 1.5, "p/scout")
	fala("caio", "Cadê o menor?", 0.6)
	if not await _ate(func(): return M["caio"]["alvo"] == Vector3.INF): return
	await _espera(1.4)
	if v != vez: return
	await fala("caio", "Menor?", 1.0)
	await fala("caio", "Você não faz barulho nenhum.", 0.8)


func _plano(de: Vector3, alvo: Vector3, fov: float, de2 := Vector3.INF) -> void:
	if olho == null:
		olho = Camera3D.new()
		olho.near = 0.05
		olho.far = main.camera.far
		add_child(olho)
	olho.current = true
	olho.fov = fov
	olho_de = de
	olho_ate = de2 if de2 != Vector3.INF else de
	olho_alvo = alvo
	olho_t = 0.0


func _despedida() -> void:
	var v := vez
	main.talking = true
	main._free_touch()
	cala()
	await main.veil(Color.BLACK, 0.25)
	main.hud.visible = false
	pula.visible = false
	var i = G["ione"]
	i.position = PORTA + Vector3(-0.9, 0, 0.5)
	M["ione"]["alvo"] = Vector3.INF
	G["caio"].position = Vector3(2.0, 0, -7.3)
	M["caio"]["alvo"] = Vector3.INF
	_poe(Vector3(-0.25, 0, -6.55), Vector3(-0.65, 0, -0.95))
	pl.gaze = i.global_position + Vector3(0, 1.5, 0)
	i.turn((pl.global_position - i.global_position) * Vector3(1, 0, 1), 1.0, 50.0)
	faz("caio", "p/fold")
	faz("ione", "p/a_inclina")
	_plano(Vector3(-3.3, 1.10, -5.2), Vector3(-0.3, 0.95, -7.0), 36.0, Vector3(-2.9, 1.10, -5.3))
	main.lift(0.4)
	await fala("ione", "Deixa eu ver essas mãos.")
	if v != vez: return
	await fala("ione", "Correu a tarde toda e não reclamou de nada.")
	if v != vez: return
	faz("ione", "p/carinho")
	_plano(Vector3(1.05, 1.25, -8.15), Vector3(-0.65, 1.02, -6.95), 38.0, Vector3(0.90, 1.22, -8.05))
	await fala("ione", "O seu prato é o primeiro.", 0.9)
	if v != vez: return
	# quem ouviu
	faz("caio", "p/calm")
	G["caio"].feel = "focus"
	M["caio"]["olha"] = false
	G["caio"].turn((i.global_position - G["caio"].global_position) * Vector3(1, 0, 1), 1.0, 50.0)
	_plano(Vector3(0.35, 1.18, -6.25), Vector3(2.0, 1.12, -7.3), 30.0, Vector3(0.50, 1.18, -6.35))
	await _espera(0.7)
	await fala("caio", "Eu também não chorei.", 1.0)
	if v != vez: return
	# ela responde sem olhar para ele
	_plano(Vector3(3.0, 1.35, -6.75), Vector3(-0.6, 1.05, -7.2), 34.0, Vector3(2.9, 1.35, -6.75))
	await fala("ione", "Você já é grande, Caio.", 1.5)
	if v != vez: return
	_acaba()


# ---------------------------------------------------------------- o que o jogo pergunta
func objetivo() -> String:
	return meta


# o bolso só abre depois que a Ione manda olhar
func so_bolso() -> bool:
	return passo in ["menu", "porta"]


func recomeca() -> void:
	_poe(Vector3(0.3, 0, 2.2), Vector3(0, 0, -1))


func tick(_delta: float) -> void:
	usa_agora = {}
	if passo == "porta" and _perto("ione") < 2.4:
		usa_agora = {"kind": "masmorra", "o": "ione", "npc": G["ione"], "label": "Ione"}
	main.use_now = usa_agora
	if not usa_agora.is_empty():
		main.buttons["use"].set_caption("Ione")


func usa(_u: Dictionary) -> void:
	passo = "fim"


func _process(delta: float) -> void:
	if not on:
		return
	_alinha()
	if passo == "menu" and main.painel.visible:
		abriu = true
	camada.visible = not main.painel.visible
	var w = main.world
	w.sun.global_transform.basis = Basis.looking_at(Vector3(-0.62, -0.50, -0.45).normalized(), Vector3.UP)
	w.sun.light_color = Color(1.0, 0.84, 0.62)
	if pl.flying:
		pl.flying = false
	pl.hp = pl.max_hp
	# conta o que o dedo já fez
	var p: Vector3 = to_local(pl.global_position)
	andou += ((p - ultimo) * Vector3(1, 0, 1)).length() if ultimo != Vector3.ZERO else 0.0
	ultimo = p
	virou += absf(wrapf(main.cam_yaw - yaw0, -PI, PI))
	yaw0 = main.cam_yaw
	# a cerca é o limite
	var r := Vector2(p.x / 12.3, p.z / 10.3).length()
	if r > 1.0:
		pl.global_position = to_global(Vector3(p.x / r, p.y, p.z / r))
	_anda(delta)
	if olho != null:
		olho_t += delta
		olho.position = olho_de.lerp(olho_ate, smoothstep(0.0, 5.0, olho_t))
		olho.look_at(to_global(olho_alvo))
		main.hud.visible = false
	if passo == "pega":
		_pega(delta)
	if passo == "bate" and pl.action == "atk" and not pl.has_meta("q_bate"):
		pl.set_meta("q_bate", 1)
		on_bate()
	elif pl.action != "atk" and pl.has_meta("q_bate"):
		pl.remove_meta("q_bate")
	# só o que já foi ensinado aparece na tela
	main.minimap.visible = false
	for k in main.buttons:
		main.buttons[k].visible = k in livres and (k != "use" or not usa_agora.is_empty())


func _acaba() -> void:
	if fim:
		return
	fim = true
	vez += 1
	main.talking = true
	main._free_touch()
	await main.veil(Color.BLACK, 0.7)
	on = false
	main.masmorra = null
	main.in_room = false
	main.use_now = {}
	for k in main.buttons:
		main.buttons[k].visible = estado["bt"][k]
	main.minimap.visible = estado["mapa"]
	main.progress.n["andar"] = estado["andar"]
	pl.set_look(look0)
	pl.hp = minf(estado["hp"], pl.max_hp)
	pl.ki = estado["ki"]
	pl.action = ""
	pl.velocity = Vector3.ZERO
	main.travel(estado["pos"])
	pl.flying = false
	pl.global_position.y = main.world.ground(pl.global_position.x, pl.global_position.z)
	main.cam_yaw = estado["yaw"]
	main._msg("", 0.05)
	visible = false
	camada.visible = false
	main.camera.current = true
	acabou.emit()
	queue_free()
