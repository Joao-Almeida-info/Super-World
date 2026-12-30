extends SceneTree
# joga a história sozinho e conta o tempo de cada coisa
var main; var f := 0; var P; var T := 0.0; var cat := {}; var ult := ""; var ult_t := 0.0; var usado := {}; var cd := 0.0; var bot := 0.0
var perdeu := 0.0; var hp0 := -1.0; var luta_t := 0.0; var parado := 0.0; var fim := false; var luta_id = null; var pos_v := Vector3.ZERO; var quedas := 0; var sem_meta := 0.0; var marca := ""
const D := 1.0 / 30.0
func soma(c: String, x := D): cat[c] = cat.get(c, 0.0) + x
func diz(s: String): print("# %5.1f min  %s" % [T / 60.0, s])
func anda(alvo: Vector3, v: float) -> bool:
	var d: Vector3 = alvo - P.global_position; d.y = 0.0
	if d.length() < 0.35: return true
	P.global_position += d.normalized() * minf(v * D, d.length()); P.face(d)
	return false
func _process(_d):
	f += 1
	if f == 1:
		var fl = FileAccess.open("user://progresso.json", FileAccess.WRITE); fl.store_string(JSON.stringify({"level": 5, "chapter": int(OS.get_environment("CAP")), "step": 0, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}})); fl.close()
		main = load("res://scenes/jogo.tscn").instantiate(); root.add_child(main); return false
	if f == 20: main.intro.stop(); main._begin(false); main.set_gfx(0)
	if f < 40: return false
	if f == 41 and OS.get_environment("CAP") == "1" and main.world.planet != 0: main.change_planet(0)
	P = main.player; T += D; cd -= D; bot -= D
	var pg = main.progress
	var estado := "cap %d passo %d nivel %d | caso %s p%d | %s" % [pg.chapter + 1, pg.step, pg.level, str(pg.n.get("caso_em", "-")), int(pg.n.get("caso_passo", 0)), main.goal_label.text.replace("\n", " / ").left(110)]
	var chave: String = "%d%d%s%d%s" % [pg.chapter, pg.step, str(pg.n.get("caso_em", "")), int(pg.n.get("caso_passo", 0)), str(main.masmorra != null)]
	if chave != ult: diz("%s   (o trecho anterior levou %.0f s, apanhou %.0f)" % [estado, T - ult_t, perdeu]); ult = chave; ult_t = T; perdeu = 0.0; usado = {}
	if T - ult_t > 400.0: diz("PRESO em " + estado + " use=" + str(main.use_now.get("kind", "")) + " talking=" + str(main.talking) + " pos " + str(P.global_position)); fim = true
	if main.player_dead: soma("caido"); return false
	if hp0 >= 0 and P.hp < hp0: perdeu += hp0 - P.hp
	if P.hp < P.max_hp * 0.35: P.hp = P.max_hp; quedas += 1
	hp0 = P.hp; P.ki = P.max_ki; P.stamina = P.max_stamina
	if main.talk.visible:
		soma("conversa")
		if main.talk.opts.get_child_count() > 0:
			if cd <= 0.0: cd = 1.5; main.talk.chosen.emit(0)
		elif main.talk.text_l.visible_ratio >= 1.0 and main.talk.full_t > 0.5 and not main.talk.cut_short: main.talk.advanced.emit()
		return fim
	if get_nodes_in_group("filme_on").size() > 0:
		soma("filme"); var F = get_nodes_in_group("filme_on")[0]
		if F.espera_i >= 0:
			if F._e_de_segurar(): F.segurando = true
			elif cd <= 0.0: cd = 0.5; F._aperta()
		else: F.segurando = false
		return fim
	if main.talking or main.agindo: soma("transicao"); return fim
	var e = main.enemy
	if is_instance_valid(e) and not e.dead:
		if e != luta_id: luta_id = e; luta_t = T; diz("   luta: " + str(e.boss.get("name", "capanga")) + " vida %.0f" % e.max_hp)
		soma("luta"); main.locked = true
		if T - luta_t > 45.0 and int((T - luta_t) * 30) % 150 == 0 and T - luta_t < 75.0: diz("   LONGA: foe %s/%s t%.1f hp%.0f em %s partido %.1f | eu %s t%.1f em %s voa %s chao %.1f" % [e.state, e.move, e.t, e.hp, e.global_position, e.partido_t, P.action, P.t, P.global_position, P.flying, main.world.ground(e.global_position.x, e.global_position.z)])
		if T - luta_t > 80.0: usado = {}; diz("   DESISTO, derrubo"); e.take_damage(9999, true)
		var d: Vector3 = e.global_position - P.global_position
		if d.length() > 3.0 and P.action == "": P.global_position += d.normalized() * minf(11.0 * D, d.length() - 2.0)
		if bot <= 0.0: bot = 0.28; P.on_button("atk")
		return fim
	if luta_id != null: diz("   acabou em %.0f s" % (T - luta_t)); luta_id = null
	var u: Dictionary = main.use_now
	if main.masmorra != null: return _dentro(u) or fim
	var bom: bool = u.get("kind", "") in ["guilda", "rastro", "descer", "caso", "caso_noite", "mentor", "saga"] or u.get("kind", "") == "espada"
	if bom and cd <= 0.0 and P.grounded and int(usado.get(str(u.get("kind")) + str(u.get("id")), 0)) < 4:
		usado[str(u.get("kind")) + str(u.get("id"))] = int(usado.get(str(u.get("kind")) + str(u.get("id")), 0)) + 1; cd = 2.0; main._use(); return fim
	var g: Vector2 = main.casos.alvo() if main.casos.aberto() else main.goal_abs()
	if not main.casos.aberto() and main.goal.get("id", "") == "" and main.progress.hunt == "": g = main.casos.alvo()
	if g.x == INF:
		sem_meta += D; soma("sem meta")
		if sem_meta > 60.0: diz("SEM META ha 60 s: " + estado); fim = true
		return fim
	sem_meta = 0.0
	var et: Dictionary = main.casos._etapa(main.casos.atual()) if main.casos.aberto() else {}
	if et.get("t", "") == "acha" and not main.casos.coisas.is_empty(): soma("procurando"); P.flying = false; anda(main.casos.coisas[0][0].global_position, 5.0); _pisa(); return fim
	var a: Vector2 = main.world.to_abs(P.global_position); var dist := a.distance_to(g)
	var al := Vector3(g.x - main.world.ox, 0, g.y - main.world.oz)
	if dist > 40.0:
		soma("viagem"); P.flying = true; var dd: Vector3 = (al - P.global_position); dd.y = 0
		P.global_position += dd.normalized() * 45.0 * D; P.velocity = Vector3.ZERO
		P.global_position.y = lerpf(P.global_position.y, main.world.ground(P.global_position.x, P.global_position.z) + 25.0, 0.1)
	else:
		P.flying = false
		if dist > 1.6: soma("andando"); anda(al, 5.0)
		elif et.get("noite", false) and main.world.night < 0.55 and cd < -8.0:
			var falta := fposmod(0.79 - main.world.clock, 1.0) * 900.0; soma("esperando a noite", falta); T += falta; diz("   ESPERA A NOITE: %.0f s" % falta); main.world.clock = 0.80; cd = 1.0
		else: soma("parado no lugar"); parado += D
		_pisa()
	return fim
func _pisa(): pass
func _pisa0(): P.global_position.y = maxf(P.global_position.y, main.world.ground(P.global_position.x, P.global_position.z)) if P.global_position.y < main.world.ground(P.global_position.x, P.global_position.z) + 0.1 else P.global_position.y - 6.0 * D
var alvos := []
func _dentro(u: Dictionary) -> bool:
	var M = main.masmorra; soma("dentro"); P.flying = false
	var k := str(u.get("o", "")) + str(u.get("i", ""))
	var guilda: bool = M.has_method("_tem_beto")
	if not u.is_empty() and cd <= 0.0 and not u["o"] in ["sobe", "mural"] and not (u["o"] == "sai" and M._tem_beto()) and not (u["o"] == "fala" and guilda) and int(usado.get(k, 0)) < (1 if not M.get("chave") else 2):
		usado[k] = int(usado.get(k, 0)) + 1; cd = 1.5; diz("   usa " + k + " " + str(u.get("label"))); main._use(); return false
	if guilda:
		anda(M.to_global(Vector3(1.75, 0, -0.4) if M._tem_beto() else Vector3(0, 0, 4.6)), 3.0); return false
	var L: Vector3 = M.to_local(P.global_position); var ir := Vector3(0, 0, -60)
	if M.portao_y <= 0.5:
		var faltam: Array = M.gente.filter(func(g): return g["vivo"])
		if not faltam.is_empty(): ir = faltam[0]["em"]
		else: ir = Vector3(0, 0, -43.8)
	# passa pelos corredores do meio
	if absf(ir.z - L.z) > 5.0 and absf(L.x) > 0.6 and M.sala(Vector3(0, 0, L.z)) >= 0 and absf(ir.x - L.x) > 0.0: ir = Vector3(0, 0, L.z)
	elif absf(ir.z - L.z) > 1.2 and absf(L.x) <= 0.8: ir = Vector3(0, 0, ir.z)
	anda(M.to_global(ir), 5.0)
	return false
func _finalize():
	print("# ---- TOTAL %.1f min, quase caiu %d vezes" % [T / 60.0, quedas])
	var ks := cat.keys(); ks.sort_custom(func(a, b): return cat[a] > cat[b])
	for k in ks: print("# %-20s %6.1f min" % [k, cat[k] / 60.0])
