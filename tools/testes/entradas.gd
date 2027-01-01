extends SceneTree
# as três entradas do jogo sem abertura: CASO=novo (cria e cai no jogo), heroi (já tem herói, vê o menu), volta (já jogava)
var main
var f := 0
var visto := false
func _process(_d: float) -> bool:
	f += 1
	var c := OS.get_environment("CASO")
	if f == 1:
		if c == "heroi":
			FileAccess.open("user://personagem.json", FileAccess.WRITE).store_string("{}")
		elif c == "volta":
			for n in [4, 6]:
				FileAccess.open("user://viu_abertura_%d.txt" % n, FileAccess.WRITE).store_string("1")
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
	if f > 5 and (main.mode == "abertura" or main.intro.visible and main.intro.get("playing") == true):
		visto = true
	if f == 120:
		print("# ", c, " antes: modo ", main.mode, " criar ", main.creator.visible, " menu ", main.menu.visible)
		if c == "novo":
			main.creator.done.emit()
	if f == 260:
		print("# ", c, " depois: modo ", main.mode, " criar ", main.creator.visible, " menu ", main.menu.visible, " comecou ", main.started, " marca ", FileAccess.file_exists("user://viu_abertura_4.txt"), " abertura apareceu ", visto)
		return true
	return false
