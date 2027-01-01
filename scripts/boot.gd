extends Control
# Abre antes do jogo: escolhe entre a versão do APK e a baixada, e passa para o carrossel (carrega.gd), que procura e baixa a nova.
# ESTE ARQUIVO SÓ MUDA NO CELULAR COM APK NOVO.
# Não pode carregar nenhum script do jogo aqui, senão a versão antiga fica na memória.

const PACK := "user://jogo.pck"
const TEMP := "user://baixando.pck"
const INFO := "user://atualizacao.json"
const CASA := 100000     # somado ao número por carrega.gd; ver lá
var base := "https://joao-almeida-info.github.io/Super-World/"
var label: Label
var installed := 0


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
	label.text = "Abrindo..."
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	box.add_child(label)
	if OS.has_environment("SW_BASE"):  # usado só nos testes
		base = OS.get_environment("SW_BASE")

	installed = int(ProjectSettings.get_setting("application/config/build", 0))
	if OS.has_feature("web"):
		_start.call_deferred({})
		return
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
		bad = int(local.get("build", 0)) % CASA
		_discard()
		local = {"bad": bad}
		_save(local)  # não baixar de novo a mesma versão com defeito
	else:
		bad = int(local.get("bad", 0))
	if int(local.get("build", 0)) % CASA <= installed and local.has("build"):
		_discard()  # o APK instalado já é mais novo
		local = {}
	_start(local)


func _start(local: Dictionary) -> void:
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	var build := installed
	if int(local.get("build", 0)) % CASA > installed:
		local["tried"] = true
		local["ok"] = false
		_save(local)
		if ProjectSettings.load_resource_pack(PACK, true):
			ver = str(local.get("name", ver))
			build = int(local["build"]) % CASA
	Engine.set_meta("sw_version", ver)
	Engine.set_meta("sw_build", build)
	Engine.set_meta("sw_base", base)
	label.text = "Abrindo..."
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/main.tscn")
