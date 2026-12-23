extends RefCounted
# Anota o que estava acontecendo. Se o jogo fechar sozinho, o menu mostra a última anotação.
const FILE := "user://sessao.json"
var last := ""      # texto do fechamento inesperado, se houve
var wait := 0.0
var began := 0


func _init() -> void:
	began = Time.get_ticks_msec()
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary and d.get("aberto", false):
			last = "O jogo fechou sozinho: %s, %d min de jogo, %d fps, memória %d MB, vídeo %d MB, versão %s" % [d.get("onde", "?"), int(d.get("min", 0)), int(d.get("fps", 0)), int(d.get("mem", 0)), int(d.get("vid", 0)), str(d.get("v", ""))]


func tick(main, delta: float) -> void:
	wait -= delta
	if wait <= 0.0:
		wait = 3.0
		note(main, true)


func note(main, open: bool) -> void:
	var at: String = main.mode
	if main.mode == "jogo":
		at = "conversando" if main.talking else ("no mapa" if main.map_open else ("lutando" if is_instance_valid(main.enemy) else ("voando" if main.player.flying else "andando")))
		at += " no planeta %d" % (main.world.planet + 1)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"aberto": open, "onde": at, "min": (Time.get_ticks_msec() - began) / 60000, "fps": Engine.get_frames_per_second(), "mem": OS.get_static_memory_usage() / 1048576, "vid": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), "v": str(Engine.get_meta("sw_version", ""))}))
