extends Node
# Ajustes do jogador e trilha sonora.
const FILE := "user://ajustes.json"
var v := {"musica": 0.7, "efeitos": 0.9, "voz": 0.9, "camera": 1.0, "botoes": 1.0, "vibrar": 1.0, "fps": 0.0, "legendas": 1.0, "legenda_cena": -1.0, "caca": 0.0, "lab": 0.0, "adapta": 1.0,
	"pessoal": 0.0, "g_res": 1.0, "g_hor": 0.0, "g_som": 0.0, "g_arv": 0.0, "g_cap": 1.0, "g_nuv": 0.0, "g_bor": 0.0, "g_det": 0.0, "g_mar": 0.0, "g_fps": 1.0, "fps_auto": 1.0, "degrau": -1.0, "degrau_de": -1.0, "degrau_b": 0.0}   # legendas: nome nos botões; legenda_cena: -1 ainda não escolheu
var players: Array = []
var now := ""


func _init() -> void:
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			for k in v:
				v[k] = float(d.get(k, v[k]))
	for b in ["Musica", "Efeitos", "Voz"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	apply()


func apply() -> void:
	for p in [["Musica", "musica"], ["Efeitos", "efeitos"], ["Voz", "voz"]]:
		var i := AudioServer.get_bus_index(p[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, v[p[1]])))
		AudioServer.set_bus_mute(i, v[p[1]] < 0.02)


func save() -> void:
	apply()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(v))


# a permissão de vibrar só existe em APK 0.7 ou mais novo
func can_buzz() -> bool:
	return int(ProjectSettings.get_setting("application/config/build", 0)) >= 7


func buzz(ms: int) -> void:
	if v["vibrar"] > 0.5 and can_buzz():
		Input.vibrate_handheld(ms)


# troca de música com passagem suave
var calada := false      # filme com trilha própria: nenhuma outra música entra por cima
func music(n: String, fade := 1.2, level := -5.0) -> void:
	if calada and n != "" or n == now:
		return
	now = n
	for p in players:
		var tw := create_tween()
		tw.tween_property(p, "volume_db", -50.0, fade)
		tw.tween_callback(p.queue_free)
	players.clear()
	if n == "":
		return
	var a := AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://music/%s.ogg" % n)
	s.loop = true
	a.stream = s
	a.bus = "Musica"
	a.volume_db = -40.0
	add_child(a)
	a.play()
	create_tween().tween_property(a, "volume_db", level, fade * 0.7)
	players.append(a)
