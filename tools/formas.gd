extends SceneTree
# FILMA as transformações e os poderes pela câmera do jogo. QUAL=quente|...|pulso|... PASTA=onde CADA=de quantos em quantos quadros CHEFE=1 FIM=quadros CAPA=1
# XDG_DATA_HOME=$(mktemp -d) godot --path . --fixed-fps 30 -s tools/formas.gd
var main
var f := 0
var g := -1
var n := 0
var qual := OS.get_environment("QUAL")
var cada := maxi(int(OS.get_environment("CADA")), 1)
var fim := int(OS.get_environment("FIM"))
func _process(_d: float) -> bool:
	f += 1
	if f == 1:
		var fl := FileAccess.open("user://progresso.json", FileAccess.WRITE)
		fl.store_string(JSON.stringify({"level": 40, "chapter": 0, "step": 3, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}, "dons": main_dons(), "forma": "presenca"}))
		fl.close()
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
		return false
	if f == 20:
		main.intro.stop()
		main._begin(false)
		main.testing = false
		main.world.clock = 0.40
	if f == 60:
		main.travel(main.world.spawn + Vector2(-90, -60))
	if f == 90 and OS.get_environment("CAPA") != "":
		var K = load("res://scripts/look.gd")
		var d: Dictionary = main.player.look.duplicate()
		d["acess"] = K.ACESS.find("Capuz")
		main.player.set_look(d)
		main.espadas.todas()
		main.progress.n["lamina"] = 0
		main.player.armado = false
	if f < 130:
		main.fight_wait = 99.0
		return false
	var P = main.player
	if f == 130:
		P.ki = P.max_ki
		P.rotation.y = 0.6
		if OS.get_environment("SOLO") == "":
			main._spawn_enemy({"name": "Teste", "look": main.Story.CH[0]["look"], "hp": 9.0, "style": "muralha"} if OS.get_environment("CHEFE") != "" else {})
			main.enemy.global_position = P.global_position - P.global_transform.basis.z * (3.0 if main.Dons.e_forma(qual) else 8.0)
			main.locked = true
	if f < 150:
		if is_instance_valid(main.enemy): main.enemy.cooldown = 2.0
		return false
	if f == 150:
		P.action = ""
		P.ki = P.max_ki
		if main.Dons.e_forma(qual): main.progress.forma = qual; P.on_button("forma")
		else: main.progress.poder = qual; P.on_button("beam")
		g = 0
	g += 1
	if g % cada == 0:
		root.get_texture().get_image().save_jpg("%s/%03d.jpg" % [OS.get_environment("PASTA"), n], 0.9)
		n += 1
	if g % 60 == 0:
		print("# g=%d cara=%s act=%s boca=%s" % [g, P.feel, P.act_feel, P.bocav])
		if is_instance_valid(main.enemy): print("#   ele g=%d %s %s %s" % [g, main.enemy.anim.assigned_animation, main.enemy.roteiro, main.enemy.state])
	if g == fim:
		print("# %s acao=%s id=%s ki=%.0f inimigo=%s" % [qual, P.action, P.formas.id, P.ki, [main.enemy.hp / main.enemy.max_hp, main.enemy.state] if is_instance_valid(main.enemy) else "-"])
	return g > fim
func main_dons() -> Array:
	return load("res://scripts/dons.gd").FILA
