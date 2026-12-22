extends Control
# Abre antes do jogo: procura versão nova, baixa só os dados e inicia.
# Não pode carregar nenhum script do jogo aqui, senão a versão antiga fica na memória.

const PACK := "user://jogo.pck"
const TEMP := "user://baixando.pck"
const INFO := "user://atualizacao.json"
var base := "https://joao-almeida-info.github.io/Super-World/"
var label: Label
var bar: ProgressBar
var http: HTTPRequest
var installed := 0
var loading := false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.14)
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(PRESET_FULL_RECT)
	add_child(mid)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	mid.add_child(box)
	var title := Label.new()
	title.text = "SUPER WORLD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	box.add_child(title)
	label = Label.new()
	label.text = "Procurando atualização..."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	box.add_child(label)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(520, 26)
	bar.modulate.a = 0.0
	box.add_child(bar)
	if OS.has_environment("SW_BASE"):  # usado só nos testes
		base = OS.get_environment("SW_BASE")

	installed = int(ProjectSettings.get_setting("application/config/build", 0))
	if OS.has_feature("web"):
		_start.call_deferred({})
		return
	http = HTTPRequest.new()
	add_child(http)
	_update()


func _info() -> Dictionary:
	if FileAccess.file_exists(INFO):
		var d = JSON.parse_string(FileAccess.get_file_as_string(INFO))
		if d is Dictionary:
			if not FileAccess.file_exists(PACK):
				d.erase("build")
			return d
	return {}


func _save(d: Dictionary) -> void:
	var f := FileAccess.open(INFO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func _discard() -> void:
	for p in [PACK, INFO, TEMP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _update() -> void:
	var local := _info()
	# "ok" falso: a atualização foi aberta e o jogo não chegou ao menu. Volta para a versão do APK.
	var bad := 0
	if local.has("build") and local.get("tried", false) and not local.get("ok", false):
		bad = int(local.get("build", 0))
		_discard()
		local = {"bad": bad}
		_save(local)  # não baixar de novo a mesma versão com defeito
	else:
		bad = int(local.get("bad", 0))
	if int(local.get("build", 0)) <= installed and local.has("build"):
		_discard()  # o APK instalado já é mais novo
		local = {}
	var have := maxi(installed, int(local.get("build", 0)))

	http.timeout = 7.0
	var r := await _fetch("versao.json?t=%d" % int(Time.get_unix_time_from_system()), "")
	var remote = JSON.parse_string(r.get_string_from_utf8()) if not r.is_empty() else null
	if remote is Dictionary and int(remote.get("build", 0)) > have and int(remote.get("build", 0)) != bad:
		if int(remote.get("apk_min", 0)) > installed:
			label.text = "Esta atualização precisa de um APK novo.\nAbrindo a versão que você já tem..."
			await get_tree().create_timer(3.0).timeout
		else:
			label.text = "Baixando a versão %s..." % str(remote.get("name", ""))
			bar.modulate.a = 1.0
			loading = true
			http.timeout = 180.0
			await _fetch("index.pck?b=%d" % int(remote["build"]), TEMP)
			loading = false
			if FileAccess.file_exists(TEMP) and FileAccess.get_sha256(TEMP) == str(remote.get("sha256", "")):
				_discard_old_and_use(remote)
				local = _info()
			else:
				label.text = "Não deu para baixar agora. Abrindo a versão atual..."
				if FileAccess.file_exists(TEMP):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP))
				await get_tree().create_timer(1.5).timeout
	_start(local)


func _discard_old_and_use(remote: Dictionary) -> void:
	var to := ProjectSettings.globalize_path(PACK)
	if FileAccess.file_exists(PACK):
		DirAccess.remove_absolute(to)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP), to)
	_save({"build": int(remote["build"]), "name": str(remote.get("name", "")), "tried": false, "ok": false})


func _fetch(path: String, file: String) -> PackedByteArray:
	http.download_file = file
	if http.request(base + path) != OK:
		return PackedByteArray()
	var res: Array = await http.request_completed
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		if file != "" and FileAccess.file_exists(file):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		return PackedByteArray()
	return res[3]


func _process(_d: float) -> void:
	if loading and http.get_body_size() > 0:
		bar.max_value = http.get_body_size()
		bar.value = http.get_downloaded_bytes()


func _start(local: Dictionary) -> void:
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	var build := installed
	if int(local.get("build", 0)) > installed:
		local["tried"] = true
		local["ok"] = false
		_save(local)
		if ProjectSettings.load_resource_pack(PACK, true):
			ver = str(local.get("name", ver))
			build = int(local["build"])
	Engine.set_meta("sw_version", ver)
	Engine.set_meta("sw_build", build)
	Engine.set_meta("sw_base", base)
	label.text = "Abrindo..."
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/main.tscn")
