extends SceneTree
# dois celulares de mentira na mesma sala: QUEM=a ou b
var main; var f := 0; var et := 0; var esp := 0.0; var q; var o; var outro; var ini := 0; var nf := 0; var cont := {}
func diz(s): print("# ", q, " ", snappedf(Time.get_ticks_msec() * 0.001 - ini, 0.1), " ", s)
func al(): return o.aliados.values()[0] if o.aliados.size() else null
func _process(d):
	f += 1
	if f == 1:
		q = OS.get_environment("QUEM"); Engine.max_fps = 30
		var fl = FileAccess.open("user://progresso.json", FileAccess.WRITE); fl.store_string(JSON.stringify({"level": 15 if q == "a" else 3, "chapter": 1, "step": 0, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1, "vitorias": 9}})); fl.close()
		main = load("res://scenes/jogo.tscn").instantiate(); root.add_child(main); return false
	if f == 20: main.intro.stop(); main._begin(false); o = main.online; main.creator.d["name"] = "João" if q == "a" else "Parça"
	if f < 60: return false
	if f == 60: ini = int(Time.get_ticks_msec() * 0.001); main.travel(main.world.spawn + (Vector2(260, 330) if q == "a" else Vector2(900, 200))); o.entra(OS.get_environment("SALA")); et = 1
	esp += d
	if OS.has_environment("FOTO") and et > 1 and f % 25 == 0 and nf < 60: root.get_texture().get_image().save_jpg("user://rd_%02d_%d.jpg" % [nf, et], 0.85); nf += 1
	var x = al()
	match et:
		1: if x != null and x["planeta"] >= 0: diz("vejo %s nv %d a %s" % [x["nome"], x["nivel"], o.hud.longe(o.hud.distancia(x))]); et = 2; esp = 0.0
		2:
			if esp > 3.0:
				if q == "b" and OS.has_environment("FOTO"): main.painel.open_it(); main.painel._aba("online")
				pass
				if q == "b" and OS.has_environment("FOTO"): root.get_texture().get_image().save_jpg("user://rd_menu.jpg"); main.painel._fecha()
				if q == "b": o.vai_ate(o.aliados.keys()[0]); diz("fui ate ele: %.1f m" % o.hud.distancia(x))
				et = 3; esp = 0.0
		3:
			# o a anda em círculo; o b mede se o corpo acompanha
			if q == "a": main.joy_vec = Vector2(sin(esp), -0.8) if esp < 5.0 else Vector2.ZERO
			if q == "b" and is_instance_valid(x["corpo"]):
				var g: float = Vector2(x["corpo"].global_position.x + main.world.ox, x["corpo"].global_position.z + main.world.oz).distance_to(x["lugar"])
				cont["erro"] = maxf(cont.get("erro", 0.0), g); cont["anims"] = cont.get("anims", {}); cont["anims"][x["corpo"].anim.assigned_animation] = 1
			if esp > 8.0:
				if q == "b": diz("corpo %s visivel %s longe do aviso %.2f anims %s" % [x["corpo"] != null, x["corpo"].visible, cont["erro"], cont["anims"].keys()])
				if q == "a": o.vai_ate(o.aliados.keys()[0])
				et = 4; esp = 0.0
		4:
			if esp > 3.0:
				if q == "a": o.chama(o.aliados.keys()[0])
				et = 5; esp = 0.0
		5:
			if q == "b" and o.pedido != "": diz("chamado, botao %s" % main.use_now); main._use() if main.use_now.get("kind", "") == "duelo" else o.aceita()
			if o.duelo != "": diz("duelo com %s, alvo %s" % [o.duelo, main.enemy != null]); et = 6; esp = 0.0
		6:
			if q == "a" and is_instance_valid(main.enemy) and o.duelo != "":
				var e = main.enemy
				if e.global_position.distance_to(main.player.global_position) > 1.6: main.player.global_position = e.global_position + (main.player.global_position - e.global_position).normalized() * 1.3
				main.player.face(e.global_position - main.player.global_position); main.player.stamina = 100; main.player.on_button("atk")
				if int(esp * 2) % 9 == 8: main.player.ki = 100; main.player.on_button("blast")
			if q == "b": cont["hp"] = minf(cont.get("hp", 999.0), main.player.hp)
			if o.duelo == "": diz("acabou em %.1f s: %s | menor vida %s" % [esp, main.msg_label.text.replace("\n", " "), cont.get("hp")]); et = 7; esp = 0.0
			if esp > 50.0: diz("duelo nao acabou, hp %s" % main.player.hp); et = 7; esp = 0.0
		7:
			if esp > 4.0:
				diz("vida %s morto %s" % [main.player.hp, main.player_dead])
				if q == "a": main._spawn_enemy(); cont["eh"] = main.enemy.hp
				et = 8; esp = 0.0
		8:
			if q == "b" and main.enemy != null and main.enemy.get("remoto"):
				if not cont.has("viu"): cont["viu"] = 1; diz("vejo o inimigo dele a %.1f m" % main.enemy.global_position.distance_to(main.player.global_position))
				if esp > 2.0 and cont.get("bati", 0) < 4 and int(esp / 4.0) > cont.get("bati", 0) - 1: cont["bati"] = cont.get("bati", 0) + 1; main.enemy.take_damage(30.0, false)
			if q == "a" and is_instance_valid(main.enemy): cont["virou"] = cont.get("virou", 0) + (1 if main.enemy.rival != null else 0); main.player.invul = 1.0
			if q == "b": cont["hp2"] = minf(cont.get("hp2", 999.0), main.player.hp)
			if esp > 22.0:
				diz("inimigo virou para o amigo %s quadros, menor vida de quem ajuda %s" % [cont.get("virou"), cont.get("hp2")])
				if q == "a": diz("inimigo levou %.0f do amigo" % (cont["eh"] - (main.enemy.hp if is_instance_valid(main.enemy) else 0.0)))
				if q == "a": main._remove_enemy()
				et = 9; esp = 0.0
		9:
			if esp > 5.0:
				if q == "b": diz("sobrou boneco %d alvo %s" % [o.bonecos.size(), main.enemy]); o.sai()
				et = 10; esp = 0.0
		10:
			if esp > 3.0: diz("aliados no fim %d" % o.aliados.size()); return true
	if Time.get_ticks_msec() * 0.001 - ini > 150: diz("PAROU na etapa %d estado %s aviso %s aliados %s" % [et, o.estado, o.aviso, o.aliados.size()]); return true
	return false
