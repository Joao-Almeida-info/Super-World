extends RefCounted
# Tudo o que fica salvo entre partidas.
const FILE := "user://progresso.json"
var lv := {"vida": 0, "stamina": 0, "forca": 0, "ki": 0}
var essence := 0
var honor := 0
var flasks := 3
var chapter := 0
var step := 0
var ended := ""
var spared: Array = []
var cleared := {}
var rest := {}          # último santuário: planeta, x, z
var lost := {}          # essência caída: planeta, x, z, valor
var job := {}           # pedido de vila em andamento


func max_flasks() -> int:
	return 3 + chapter


func cost() -> int:
	var n := 0
	for k in lv:
		n += int(lv[k])
	return 60 + n * 35


func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lv": lv, "essence": essence, "honor": honor, "flasks": flasks, "chapter": chapter, "step": step, "ended": ended, "spared": spared, "cleared": cleared, "rest": rest, "lost": lost, "job": job}))


func load_file() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not d is Dictionary:
		return
	for k in lv:
		lv[k] = int(d.get("lv", {}).get(k, 0))
	essence = int(d.get("essence", 0))
	honor = int(d.get("honor", 0))
	flasks = int(d.get("flasks", 3))
	chapter = clampi(int(d.get("chapter", 0)), 0, 4)
	step = clampi(int(d.get("step", 0)), 0, 5)
	ended = str(d.get("ended", ""))
	spared = d.get("spared", [])
	cleared = d.get("cleared", {})
	rest = d.get("rest", {})
	lost = d.get("lost", {})
	job = d.get("job", {})


func reset() -> void:
	lv = {"vida": 0, "stamina": 0, "forca": 0, "ki": 0}
	essence = 0
	honor = 0
	flasks = 3
	chapter = 0
	step = 0
	ended = ""
	spared = []
	cleared = {}
	rest = {}
	lost = {}
	job = {}
	save()


func honor_name() -> String:
	if honor >= 40:
		return "Lenda"
	if honor >= 12:
		return "Estrela"
	if honor > -12:
		return "Novato"
	if honor > -40:
		return "Encrenqueiro"
	return "Terror da Vizinhança"
