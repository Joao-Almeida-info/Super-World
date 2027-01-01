extends SceneTree
# o que toca junto com a abertura, entrando por todos os caminhos
var main; var f := 0; var passo := 0; var t0 := 0
func toca() -> String:
	var l := []
	for a in root.find_children("*", "AudioStreamPlayer", true, false):
		if a.playing and a.volume_db > -45.0 and a.stream and (a.bus == "Musica" or a in main.fx.loops.values()): l.append("%s %d" % [str(a.stream.resource_path).get_file(), int(a.volume_db)])
	return str(l) + " calada=" + str(main.ajustes.calada) + " modo=" + main.mode
func _process(_d):
	f += 1
	if f == 1:
		var c = OS.get_environment("CASO")
		if c != "novo":
			var fl = FileAccess.open("user://personagem.json", FileAccess.WRITE); var K = load("res://scripts/look.gd"); fl.store_string(JSON.stringify(K.full(K.preset("Humano")))); fl.close()
		if c == "menu":
			for n in [4, 6]: FileAccess.open("user://viu_abertura_%d.txt" % n, FileAccess.WRITE).store_string("1")
		main = load("res://scenes/jogo.tscn").instantiate(); root.add_child(main); return false
	if main.intro == null: return false
	if passo == 0 and f > 90:
		print("# ANTES  ", toca()); passo = 1
		if OS.get_environment("CASO") == "menu": main.play_intro()
		if OS.get_environment("CASO") == "novo": main.creator.done.emit()
		t0 = f
	if passo == 1 and main.intro.t > 2.0: print("# DURANTE ", toca()); passo = 2
	if passo == 2 and main.intro.t > 20.0: print("# 20 s    ", toca()); passo = 3; main.ajustes.music("estrada"); main.intro.stop(); t0 = f
	if passo == 3 and f == t0 + 2: print("# PULOU   ", toca())
	if passo == 3 and f == t0 + 120: print("# DEPOIS  ", toca()); return true
	return f > 6000
