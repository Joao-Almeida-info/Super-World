extends SceneTree
# bateria: cada linha é uma prova. ok/falhou, e no fim o total
var ok := 0; var ruins: Array = []; var main; var f := 0; var et := 0; var q: Array = []; var F = null; var t0 := 0; var cena := ""; var P := load("res://scripts/progress.gd"); var andar := 0; var M; var rng := RandomNumberGenerator.new(); var maxt := 0.0
var nq := {}
func prova(n: String, c: bool): 
	if c: ok += 1
	else: ruins.append(n); print("# FALHOU ", n)
func _filme():
	for c in main.get_children():
		if c.has_method("acaba") and c.has_method("roda") and is_instance_valid(c): return c
	return null
func save(d): var fl = FileAccess.open("user://progresso.json", FileAccess.WRITE); fl.store_string(JSON.stringify(d)); fl.close()
func _process(_d):
	f += 1
	if f == 1:
		save({"level": 15, "chapter": 0, "step": 0, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}})
		main = load("res://scenes/jogo.tscn").instantiate(); root.add_child(main); return false
	if f == 20: main.intro.stop(); main._begin(false)
	if f < 60: return false
	match et:
		0:
			# sons: todas as tomadas existem, têm duração e não estouram
			for n in main.fx.streams:
				var s = main.fx.streams[n]
				for x in (s if s is Array else [s]): prova("som " + n, x != null and x.get_length() > 0.02 and x.get_length() < 60.0)
			for n in main.fx.TOMADAS:
				if main.fx.TOMADAS[n] > 1:
					var a = main.fx._tomada(n); var b = main.fx._tomada(n); prova("tomada repetida " + n, a != b)
			# saves de várias épocas
			for c in [[{"chapter": 3, "step": 2, "n": {}}, 0, 0], [{"chapter": 1, "step": 0, "n": {"hist2": 1}}, 0, 0], [{"chapter": 0, "step": 3, "n": {"hist2": 1}}, 0, 0], [{"chapter": 1, "step": 0, "n": {"hist2": 1, "hist3": 1}}, 1, 0], [{"chapter": 0, "step": 3, "n": {"hist2": 1, "hist3": 1}}, 0, 3]]:
				save(c[0].merged({"level": 15, "cleared": {}})); var p = P.new(); p.load_file()
				prova("save %s -> %d/%d nivel %d" % [c[0], p.chapter, p.step, p.level], p.chapter == c[1] and p.step == c[2] and p.level == 15)
			q = ["infancia", "jantar", "contrato", "reencontro", "faixa", "masmorra", "lista", "volta", "mesa"]; et = 1
		1:
			if F != null and is_instance_valid(F) and F.on:
				if F._e_de_segurar(): F.segurando = true
				elif F.espera_i >= 0: F._aperta()
				maxt = maxf(maxt, F.t)
				for k in F.A:
					var h: Vector3 = F.A[k].bone_at("Head")
					if not h.is_finite() or h.distance_to(F.global_position) > 60.0: prova("cabeça perdida em %s/%s" % [cena, k], false); F.acaba()
				return false
			if F != null:
				prova("cena %s até o fim (%.1f s)" % [cena, maxt], maxt > 10.0); F = null; maxt = 0.0
			if main.talking: return false
			if q.is_empty(): et = 2; return false
			cena = q.pop_front(); main.cenas([cena], 0); t0 = f
			et = 11
		11:
			F = _filme()
			if F != null and F.on: et = 1
			elif f - t0 > 400: prova("cena %s abre" % cena, false); F = null; et = 1
		2:
			if main.talking: return false
			main.progress.step = 3; main.goal_key = ""; main._goal_update(); main.travel(main.goal["pos"]); main._desce(); et = 3
		3:
			if main.talking or main.masmorra == null: return false
			M = main.masmorra
			var bem := 0
			for i in 400:
				var p := Vector3(rng.randf_range(-13, 13), 0, rng.randf_range(-65, 3))
				if M.dentro(p, -0.4) and M.sala(p) >= 0: bem += 1
			prova("planta tem lugar para andar", bem > 80)
			for i in 9: prova("bandido %d dentro" % i, M.dentro(M.NOVE[i][2], -0.3)); prova("bandido %d com casa" % i, M.gente[i]["vivo"])
			for x in M.PRESOS: prova("preso dentro " + x[0], M.dentro(x[1], -0.3))
			for x in M.PISTAS: prova("pista dentro " + x["pensa"].left(12), M.dentro(x["em"], 0.0))
			for x in M.TOCHAS: prova("tocha na parede %s" % x, M.dentro(x, 0.0) and not M.dentro(x, -0.5))
			prova("nove", M.gente.size() == 9)
			for g in M.gente: g["vivo"] = false
			main.player.max_hp = 9999; main.player.hp = 9999; M._poe(Vector3(0, 0, -5)); andar = 0; et = 4
		4:
			# empurra o herói para todo lado, rápido, por 1500 quadros: nunca pode sair das paredes
			andar += 1
			if andar % 25 == 0: 
				var a := rng.randf() * TAU; main.joy_vec = Vector2(cos(a), sin(a))
			if andar % 90 == 0: main.player.velocity += Vector3(rng.randf_range(-30, 30), 6, rng.randf_range(-30, 30))
			var p: Vector3 = M.to_local(main.player.global_position)
			if not M.dentro(p, 0.35) or p.y > 5.1 or p.y < -0.5: prova("saiu da parede em %s" % p, false); andar = 9999
			if andar == 1500: prova("1500 quadros sem atravessar parede", true)
			if andar >= 1500: main.joy_vec = Vector2.ZERO; main.on_player_defeated(); t0 = f; et = 5
		5:
			if f - t0 < 1300: return false
			prova("volta da queda", not main.player_dead and M.sala(M.to_local(main.player.global_position)) == 0)
			M.sai(); et = 6; t0 = f
		6:
			if f - t0 < 120: return false
			prova("chão do mundo voltou", main.world.chao_fixo == -INF and absf(main.player.global_position.y - main.world.ground(main.player.global_position.x, main.player.global_position.z)) < 3.0)
			prova("câmera voltou", main.camera.far > 1000.0); prova("eco desligado", main.fx.eco.wet == 0.0)
			var K = load("res://scripts/look.gd")
			for r in K.RACES:
				var d = K.preset(r); d["acess"] = K.ACESS.find("Capuz"); main.player.set_look(K.full(d)); prova("capuz em " + r, main.player.tem_capuz)
				d["acess"] = 0; main.player.set_look(K.full(d)); prova("sem capuz em " + r, not main.player.tem_capuz)
			for g in 3: main.set_gfx(g); prova("gráfico %d" % g, main.gfx == g)
			for k in ["equipar", "ajustes"]:
				main.painel.open_it(); main.painel._aba(k); prova("menu " + k, main.painel.visible); main.painel._fecha(); prova("menu fecha " + k, not main.talking)
			for pt in main.painel.PARTES:
				main.painel.open_it(); main.painel.parte = pt[0]; main.painel._veste(pt[0], 1); prova("veste " + pt[0], int(main.player.look[pt[0]]) == 1); main.painel._veste(pt[0], 0); main.painel._fecha()
			# espada no ar: puxa, e a rajada vira corte de verdade
			main.player.set_look(K.full(K.preset("Abissal"))); main.progress.espadas = ["velha"]; main.progress.n["lamina"] = 0; main.player.armado = false; main.player.action = ""
			main.player.flying = true; main.player.global_position.y += 25.0; main.player.ki = 100.0; main.player.alterna_espada()
			prova("puxa a espada voando", main.player.porte.ends_with("saca")); main.player.on_button("blast")
			prova("corte de ki voando", main.player.anim.assigned_animation.begins_with("p/lam_")); main.progress.n["lamina"] = 0; main.player.armado = false
			for q in ["i", "saca", "guarda", "1", "2", "3", "4", "c", "x"]:
				for l in ["v", "g", "f", "m", "s", "b", "q"]:
					if not main.player.anim.has_animation("p/lam_" + l + q): prova("animação lam_" + l + q, false)
			var For = load("res://scripts/forja.gd"); var Est = load("res://scripts/estilos.gd"); var Pod = load("res://scripts/poder.gd")
			for id in load("res://scripts/espadas.gd").L:
				prova("espada %s: lâmina e bainha próprias" % id, For.pecas(id).size() > 4 and For.casa(id).size() > 1 and Est.SEQ.has(Est.LETRA[id]))
				main.progress.espada = id; main.player.prancha.veste(id)
				var po = Pod.solta(main.player, null, Est.LETRA[id], Color.CYAN, func(_x): pass) if id != "nanquim" else null
				if po: 
					for k in 30: po._process(0.05)
				Pod.marca(main, main.player.global_position, Vector3.FORWARD, Est.LETRA[id], Color.CYAN)
			main.progress.espada = ""; main.player.prancha.veste("")
			prova("poder das espadas roda até o fim", true)
			# chuva: encharca, espirra em vez de levantar pó, não entra na masmorra, e seca
			var mo = main.molhado; main.player.flying = false; main.player.global_position.y = main.world.ground(main.player.global_position.x, main.player.global_position.z); main.set_gfx(2); main.vida.weather = 1.0; mo.nivel = 0.0
			for i in 400: mo.tick(0.05)
			prova("chuva encharca", mo.nivel > 0.95 and mo.molhou() and float(main.world.ground_mat.get_shader_parameter("molha")) > 0.9)
			var px: int = mo.prox; main.fx.dust(main.player.global_position, 5, 1.0); prova("queda no molhado espirra", mo.prox != px)
			main.vida.weather = 0.0
			for i in 3200: mo.tick(0.05)
			prova("depois seca", mo.nivel < 0.01 and float(main.world.ground_mat.get_shader_parameter("molha")) < 0.01)
			t0 = f; et = 7; andar = 0; main.travel(main.world.sitios[0]["pos"] + Vector2(900, 0)); main.player.flying = true
		7:
			# chegar voando nos lugares de parar e olhar: a obra em pedaços tem que terminar
			var s: Dictionary = main.world.sitios[andar]
			var at: Vector2 = main.world.to_abs(main.player.global_position)
			var falta: Vector2 = s["pos"] - at
			main.player.velocity = Vector3.ZERO; main.talking = false
			if falta.length() > 4.0:
				var q2: Vector2 = falta.normalized() * minf(5.0, falta.length()); main.player.global_position += Vector3(q2.x, 0, q2.y); t0 = f
				main.player.global_position.y = main.world.ground(main.player.global_position.x, main.player.global_position.z) + 25.0; return false
			if f - t0 < 300: return false
			var no = main.places.live.get(s["id"]); prova("construiu " + s["tipo"], no != null and no.get_node("corpo").get_child_count() > 15)
			andar += 1; t0 = f
			if andar < main.world.sitios.size(): return false
			main.travel(main.world.spawn + Vector2(-90, -60)); main.player.flying = false; main.fight_wait = 99.0; et = 8; andar = 0; t0 = f
		8:
			# a Nanquim: emprestada no treino, três golpes, carga, risco, e volta para o dono
			var P = main.player; var E2 = main.enemy
			if f - t0 == 60:
				P.action = ""; P.hp = P.max_hp; main.progress.espadas = ["velha"]; main.progress.espada = "velha"; P.max_ki = maxf(P.max_ki, 100.0)
				main.livre.comeca(); main.espadas.empresta(true); P.armado = true; main.locked = true
			if f - t0 < 90: return false
			P.ki = P.max_ki; P.stamina = P.max_stamina
			if f - t0 == 90: prova("Nanquim emprestada", P.pesada() and P.tem_espada()); prova("oponente do treino", is_instance_valid(E2)); return not is_instance_valid(E2)
			if f - t0 == 91: E2.global_position = P.global_position - P.global_transform.basis.z * 2.2; P.on_button("atk")
			if f - t0 in [99, 107, 115, 123]: P.on_button("atk")
			if f - t0 > 91 and f - t0 < 360 and P.action == "atk": nq[P.chain[P.combo]] = 1
			if f - t0 == 359: prova("três golpes pesados %s" % [nq.keys()], nq.size() == 3)
			if f - t0 == 480:
				E2.global_position = P.global_position - P.global_transform.basis.z * 2.4; E2.hp = E2.max_hp; main.btn["pes"] = true; P.action = ""; P.on_button("pes"); nq = {}
			if f - t0 > 480 and f - t0 < 760: nq[P.action] = 1; nq["hp"] = minf(E2.hp / E2.max_hp, nq.get("hp", 1.0))
			if f - t0 == 580: main.btn["pes"] = false
			if f - t0 == 760:
				prova("carrega e solta %s" % nq, nq.has("nq_carga") and nq.has("nq_solta") and nq["hp"] < 0.95)
			if f - t0 == 900:
				prova("ninguém preso depois %s %s" % [P.action, E2.state], P.action != "nq_solta" and E2.state != "preso")
				P.action = ""; P.start_action("nq_carga", 9.0); main.btn["atk"] = false
			if f - t0 == 1105:
				# sem missão nenhuma, o jogo aponta algo; e o próximo é de outro tipo
				var R = main.rumo; var pg = main.progress; var gch = pg.chapter; var gn = pg.n.duplicate(); var gg = main.goal
				pg.chapter = 1; main.goal = {}; pg.hunt = ""; pg.job = {}
				for c in main.casos.CASOS: pg.n["caso_" + c["id"]] = 1
				pg.n["caso_em"] = ""; R.planeta = main.world.planet; R.tipo = ""; R.tick(0.1); R.tick(0.1); var t1: String = R.tipo
				prova("rumo aponta algo: %s" % R.texto(), t1 != "" and R.alvo().x != INF); R._troca(); prova("rumo muda de tipo: %s" % R.tipo, R.tipo != t1)
				pg.n["caso_sanfona"] = 1; pg.n.erase("caso_sanfona"); pg.n["caso_em"] = "sanfona"; pg.n["caso_passo"] = 2; main.world.night = 0.0; main.casos.conversa(); prova("toque repetido não quebra o caso", int(pg.n["caso_passo"]) == 2 and not main.talking)
				pg.n = gn; pg.chapter = gch; main.goal = gg; nq = {}
				# o menu no ar: não abre voando, abre no chão sem parar o mundo, e o toque da tela vira toque na folha
				main.livre.para(); P.action = ""; P.flying = true; main.painel.open_it(); prova("menu não abre voando", not main.painel.visible)
				P.flying = false; P.falling = false; P.global_position.y = main.world.ground(P.global_position.x, P.global_position.z); P.grounded = true; main.painel.open_it()
				prova("menu abre no chão e o mundo segue", main.painel.visible and not main.talking); main.painel.t = 1.0; main.painel.frame(0.03)
				var hh = main.painel.holo; var bb: Button = main.painel.bolas[6]; main.painel._process(0.01); main.painel.frame(0.03)
				var uu: Vector2 = (bb.position + bb.size * 0.5) / main.painel.TAM; var pp: Vector2 = main.camera.unproject_position(hh.no_mundo(uu))
				prova("raio acha o mesmo ponto na curva", main.painel._uv(pp).distance_to(uu) < 0.004)
				main.painel._desce(3, pp); main.painel._sobe(3, pp); prova("tocar na folha troca de aba: %s" % main.painel.aba, main.painel.aba == "ajustes"); prova("o dedo dele vai junto", P.dedo_em != Vector3.INF or main.painel.solta_t < 0.1)
				var jy: float = main.painel.get_viewport_rect().size.y * 0.95; main.painel._desce(4, Vector2(2, jy)); main.painel._arrasta(4, Vector2(2, jy - 60)); prova("anda com o menu aberto", main.joy_vec.y < -0.5 and main.painel.andando()); main.painel._sobe(4, Vector2(2, jy - 60))
				main.painel._aba("equipar"); main.painel._process(0.01); main.painel.frame(0.03); var p7: Vector2 = main.camera.unproject_position(hh.no_mundo(Vector2(0.7, 0.8))); var ac0: int = int(P.look["acess"])
				main.painel._desce(5, p7); prova("encostou: ainda não sabe", main.painel.modo == "?"); main.painel._arrasta(5, p7 - Vector2(0, 40)); main.painel._arrasta(5, p7 - Vector2(0, 80)); prova("arrastar vira palma", main.painel.modo == "palma"); main.painel._mao(P); prova("a mão abre", P.mao_abre == 1.0); prova("a mão fica na lista, longe do espelho", main.camera.unproject_position(P.dedo_em).x < main.camera.unproject_position(hh.no_mundo(Vector2(0.75, 0.5))).x); main.painel._sobe(5, p7 - Vector2(0, 80)); prova("rolar não veste nada", int(P.look["acess"]) == ac0)
				main.painel._desce(5, p7); main.painel._arrasta(5, p7 - Vector2(0, 60)); main.painel._sobe(5, p7 - Vector2(0, 60)); main.painel._desce(5, p7); main.painel._mao(P); prova("entre um puxão e outro a mão continua aberta", main.painel.modo == "?" and P.mao_abre == 1.0); main.painel._arrasta(5, p7 - Vector2(0, 40)); main.painel._sobe(5, p7 - Vector2(0, 40))
				var RO = main.painel; var p6: Vector2 = main.camera.unproject_position(hh.no_mundo(Vector2(0.6, 0.75))); RO.solta_t = 9.0; RO.l_v = 0.0; RO.lista = null; for q6 in 4:      # aqui tudo roda num quadro só: arruma as caixas na hora
					for x6 in hh.sv.find_children("*", "Container", true, false): x6.notification(Container.NOTIFICATION_SORT_CHILDREN)
				RO._desce(8, p6); RO._arrasta(8, p6 - Vector2(0, 20)); RO._desliza(0.016); prova("achou a lista debaixo do dedo", RO.lista != null and RO._fim_lista() > 100.0)
				prova("empurrar para cima começa com o punho dobrado", RO.g_lado == -1 and RO.g_curso > 0.5)
				for q6 in 4: RO._arrasta(8, p6 - Vector2(0, 40 + q6 * 20)); RO._desliza(0.016)
				var l6: float = RO.l_pos; var c6: float = RO.g_curso; var v6: int = int(P.look["acess"]); prova("a lista desce junto com o dedo: %.0f %.2f" % [l6, c6], l6 > 20.0 and c6 < 0.75)
				RO._sobe(8, p6 - Vector2(0, 100)); for q6 in 3: RO._desliza(0.016)
				prova("soltou, ela desliza", RO.l_pos > l6 and RO.l_v > 50.0); RO._desce(8, p6); var l7: float = RO.l_pos; for q6 in 5: RO._desliza(0.016)
				prova("encostou, ela para no lugar", RO.pegou and RO.l_pos == l7 and RO.modo == "palma"); RO._sobe(8, p6); prova("segurar não é clicar", int(P.look["acess"]) == v6 and RO.l_v == 0.0)
				RO._desce(8, p6); RO._arrasta(8, p6 - Vector2(0, 20)); RO._arrasta(8, p6 - Vector2(0, 90)); for q6 in 12: RO._desliza(0.016)
				RO._sobe(8, p6 - Vector2(0, 90)); prova("parou o dedo antes de soltar: não joga a lista", RO.l_v == 0.0)
				RO.l_pos = -80.0; for q6 in 90: RO._desliza(0.016)
				prova("passou da beirada, volta", RO.l_pos == 0.0); RO.lista = null
				main.painel._desce(6, Vector2(2, 2)); var cy0: float = main.painel.cy; main.painel._arrasta(6, Vector2(152, 2)); prova("fora da folha gira a câmera", absf(main.painel.cy - cy0) > 0.5 and main.joy_vec == Vector2.ZERO)
				main.painel._sobe(6, Vector2(152, 2)); var ry: float = P.rotation.y; main.painel._vira(P, 0.1); prova("e o corpo vira atrás", absf(wrapf(P.rotation.y - ry, -PI, PI)) > 0.05)
				main.painel._aba("livro"); prova("livro abre na segunda folha, a primeira fica", main.painel.visible and main.painel.seg == "livro" and main.painel.aba == "equipar" and not main.livro.visible)
				for q8 in 30: main.painel._passo_segunda(0.03)
				main.painel.t = 1.0; main.painel.cy = P.rotation.y; main.painel.cp = 0.0; main.painel._poe_folha(1.0); main.painel.frame(0.03); var pag8: int = main.painel.livro2.page; var p8: Vector2 = main.camera.unproject_position(main.painel.holo2.no_mundo(Vector2(0.6, 0.6)))
				var cb: Vector2 = main.camera.unproject_position(main.painel.holo.no_mundo(Vector2(0.03, 0.5))); prova("a segunda não tampa os botões da primeira", main.painel._qual(cb) == main.painel.holo and main.painel._qual(p8) == main.painel.holo2)
				main.painel._desce(7, p8); main.painel._arrasta(7, p8 - Vector2(60, 0)); main.painel._arrasta(7, p8 - Vector2(200, 0)); main.painel._sobe(7, p8 - Vector2(200, 0)); prova("palma vira a página", main.painel.livro2.page == mini(pag8 + 1, 4) and main.progress.hunt == "")
				main.painel._aba("mapa"); prova("mapa vem para a folha", main.bigmap.get_parent() == main.painel.mapa2 and not main.map_open)
				var sp0: float = main.bigmap.span; var tg0: Vector2 = main.bigmap.target; main.painel._desce(7, p8); main.painel._desce(8, p8 - Vector2(40, 0)); main.painel._arrasta(8, p8 - Vector2(80, 0)); main.painel._sobe(8, p8); main.painel._sobe(7, p8); prova("dois dedos aproximam sem marcar destino", main.bigmap.span < sp0 * 0.7 and main.bigmap.target == tg0)
				main.painel.livro2.tab = 4; main.progress.espadas = ["geada"]; main.painel.livro2.page = main.espadas.ORDEM.find("geada"); main.painel.livro2.fill()
				for id9 in main.espadas.ORDEM: prova("história da espada %s" % id9, String(main.espadas.HISTORIA[id9]).length() > 40)
				var pag9: int = main.painel.livro2.page; main.painel._desce(7, p8); main.painel._arrasta(7, p8 - Vector2(0, 30)); main.painel._arrasta(7, p8 - Vector2(0, 120)); main.painel._sobe(7, p8 - Vector2(0, 120)); prova("rolar o texto não vira a página", main.painel.livro2.page == pag9)
				main.painel._aba("mapa"); for q9 in 30: main.painel._passo_segunda(0.03)
				prova("tocou de novo: ela some e o mapa volta para casa", main.painel.seg == "" and main.bigmap.get_parent() == main.map_panel and main.painel.visible)
				main.painel._aba("mapa")
				var nv = main.nuvens; nv.ceu_tem = true; var tm: Vector2i = nv.ceu_p.size; var g9: int = nv.gfx; nv.size(0 if g9 != 0 else 2); prova("trocar a qualidade não apaga o céu da tela", nv.ceu_p.size == tm and nv.ceu.size.x == nv.tam_c); nv.size(g9)
				var es0: Array = [main.degrau, main.cansou, main.leve, main.escolhido, main.ajustes.v["adapta"], P.velocity]; main.escolhido = 3; main.ajustes.v["adapta"] = 1.0; P.velocity = Vector3.ZERO; main.degrau = 7; main.veio = -1; main.cansou = 40.0; main.leve = [6, 58.0]; main.aperto = 1; main._escada(40.0 * main.meta / 60.0, 1.2); prova("pior do que no leve: volta para o leve na hora", main.degrau == 6 and main.cansou <= 0.0); main.degrau = es0[0]; main.cansou = es0[1]; main.leve = []; main.escolhido = es0[3]; main.ajustes.v["adapta"] = es0[4]
				for vv in [1.5, 5.0, 11.0, 21.0]:
					var pr = load("res://scripts/parada.gd").new(P); pr.comeca(Vector2(0, -vv), false); var dd := 0.0; var n0 := 0; var salto := 0.0; var va: float = vv
					while pr.on and n0 < 200:
						var vz: Vector3 = pr.vel(0.0167); dd += vz.length() * 0.0167; salto = maxf(salto, absf(va - vz.length())); va = vz.length(); n0 += 1
					prova("parada a %.1f m/s: jeito, distância, sem tranco, com pose" % vv, pr.jeito == ("a" if vv < 2.4 else ("c" if vv < 8.0 else "d")) and absf(dd - pr.D) < 0.05 and salto < vv * 0.12 + 0.05 and va < 0.2 and n0 * 0.0167 < 1.5 and P.anim.has_animation(pr.pose()))
				for jt in 2:
					P.anim.play("p/fold"); P.anim.seek(0.5, true); P.jeito = 1 - jt; P.novo_cruz = true; P.cruz = 0.99
					for vz2 in 60: P.anim.seek(0.5, true); P._cruza(0.02)
					var ol: float = P._ponto("upperarm_l").y - P._ponto("lowerarm_l").y; var oR: float = P._ponto("upperarm_r").y - P._ponto("lowerarm_r").y
					prova("braço cruzado %d: os dois cotovelos caídos e na mesma altura" % jt, ol > 0.12 and oR > 0.12 and absf(ol - oR) < 0.07)
				main.painel._fecha(); prova("menu fecha e devolve tudo", not main.painel.visible and main.joy_vec == Vector2.ZERO and P.dedo_em == Vector3.INF)
				# alguém na estrada: vem andando, bate o ombro, conversa, roda, e só então briga
				main.livre.para(); P.action = ""; P.flying = false; var B = main.tromba
				for e in main.world.trilhas(main.world.spawn, 1200.0):
					if (e[1] - e[0]).length() > 400.0 and not B.on():
						var q = main.world.trilha_em(e, 200.0); main.travel(q[0]); P.face(Vector3(q[1].x, 0, q[1].y)); P.global_position.y = main.world.ground(P.global_position.x, P.global_position.z); P.grounded = true; B.chama()
				prova("alguém vem pela estrada", B.on() and B.foe != null and main.enemy == null); main.fight_wait = 99.0
				if B.on(): B.foe.global_position = P.global_position - P.global_transform.basis.z * 3.0; B.estr = []; B.rumo = Vector2(P.global_transform.basis.z.x, P.global_transform.basis.z.z)
				P.action = ""; 
				R.tipo = ""; R.ativo = false
			if f - t0 == 1100: prova("carga larga sozinha", P.action not in ["nq_carga", "nq_solta"]); main.livre.para(); prova("devolve a Nanquim", main.progress.espada == "velha" and not P.pesada() and not main.espadas.tem("nanquim"))
			if f - t0 <= 1105: return false
			if not nq.has("ok"):
				var B = main.tromba; nq[B.fase] = 1
				if main.talk.visible: main.talk.advanced.emit()
				if B.fase == "" or f - t0 > 2600:
					nq["ok"] = 1; prova("trombo inteiro %s" % [nq.keys()], nq.has("bate") and nq.has("conversa") and nq.has("ronda") and is_instance_valid(main.enemy) and main.enemy.roteiro == null and P.action != "tromba" and main.camera.current)
				return false
			main.travel(main.world.spawn + Vector2(-90, -60)); main.fight_wait = 99.0; et = 9; t0 = f; nq = {}
		9:
			# o mundo de dentro: só o Humano, só com a vida por um fio; ninguém morre lá, e o mundo volta como era
			var P = main.player; var D = load("res://scripts/dentro.gd"); var W = main.world
			if f - t0 == 60:
				P.set_look(load("res://scripts/look.gd").full(load("res://scripts/look.gd").preset("Humano"))); main.fight = {}; main._remove_enemy(); main._spawn_enemy(); P.action = ""; P.flying = false; P.hp = P.max_hp; P.ki = P.max_ki; main.progress.level = 30; main.progress.n["lamina"] = 0; P.armado = false
				prova("terreiro fechado com vida cheia", D.motivo(main) != "")
				P.hp = P.max_hp * 0.3
				prova("terreiro abre com a vida por um fio '%s'" % D.motivo(main), D.motivo(main) == "")
				nq["vis"] = W.get_children().filter(func(c): return c is Node3D and c.visible).size(); nq["far"] = main.camera.far; main.dentro_cd = 0.0; main.key_down("mundo")
				prova("abriu", main.dentro != null); return main.dentro == null
			if f - t0 < 62: return false
			if main.dentro != null and main.dentro.fase == "luta":
				if not nq.has("luta"):
					nq["luta"] = f; prova("dentro do papel", main.masmorra == main.dentro and W.chao_fixo > -INF); P.on_button("blast"); P.hp = P.max_hp * 0.3
				P.invul = 1.0
				if f - nq["luta"] == 90: P.on_button("beam")
				if f - nq["luta"] == 200: nq["foe"] = main.enemy; main.enemy.take_damage(99999.0, true); prova("ninguém morre no papel", is_instance_valid(main.enemy) and not main.enemy.dead)
			if main.dentro == null and nq.has("foe"):
				prova("o último golpe cai fora", not is_instance_valid(nq["foe"]) or nq["foe"].dead)
				prova("mundo de fora voltou", main.masmorra == null and W.chao_fixo == -INF and main.camera.far == nq["far"] and W.get_children().filter(func(c): return c is Node3D and c.visible).size() >= nq["vis"] - 2)
				prova("herói no chão e solto", absf(P.global_position.y - W.ground(P.global_position.x, P.global_position.z)) < 2.0 and P.action != "mundo")
			elif f - t0 > 2400: prova("terreiro travou em " + (main.dentro.fase if main.dentro else "?"), false)
			else: return false
			main.progress.espadas = ["folha"]; main.espadas.todas()
			prova("atalho das espadas", main.progress.espadas.size() == 7 and main.progress.espada == "nanquim" and main.player.tem_espada())
			for g in main.player.HITS:
				if g.begins_with("lam_"): prova("golpe %s completo" % g, load("res://scripts/poses.gd").times.has(g) and main.player.LIMB.has(g) and main.player.ARMA.has(g) and main.player.anim.has_animation("p/" + g))
			for g in main.player.NO_PASSO + ["p/lam_ar", "p/lam_par", "p/lam_mergulha", "p/lam_crava"]: prova("pose " + g, main.player.anim.has_animation(g))
			main.progress.n["lamina"] = 1; main.agua.swim = false; main._hud_state()
			prova("botões da espada na tela", main.esp_on and main.buttons["pes"].visible and main.buttons["est"].visible)
			var vis: Array = ["atk", "pulo", "blk", "dodge", "fly", "ki", "blast", "beam", "tp", "pes", "est", "espada", "forma"]
			for i in vis.size():
				for j in i:
					var b1 = main.buttons[vis[i]]; var b2 = main.buttons[vis[j]]
					if b1.get_rect().get_center().distance_to(b2.get_rect().get_center()) < (b1.size.x + b2.size.x) * 0.5 - 6.0: prova("botões %s e %s não se cobrem" % [vis[i], vis[j]], false)
			main.progress.n["lamina"] = 0; main._hud_state()
			prova("botões da espada somem com ela guardada", not main.buttons["pes"].visible)
			print("# TOTAL %d provas ok, %d ruins" % [ok, ruins.size()]); return true
	return f > 200000
