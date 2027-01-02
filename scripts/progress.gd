extends RefCounted
# Tudo o que fica salvo entre partidas.
const FILE := "user://progresso.json"
var lv := {"vida": 0, "stamina": 0, "forca": 0, "ki": 0, "veloz": 0, "defesa": 0}
var level := 1
var xp := 0
var points := 0
var gym := {}           # treinos já feitos em cada peso
var found := {}         # segredos do espaço e do mapa
var honor := 0
var n := {}             # contadores: brigas, km voados, baús...
var wanted := {}        # procurados já pegos
var hunt := ""          # procurado escolhido
var titles: Array = []
var title := ""         # título em uso
var flasks := 3
var chapter := 0
var step := 0
var ended := ""
var spared: Array = []
var cleared := {}
var rest := {}          # último santuário: planeta, x, z
var lost := {}          # essência caída: planeta, x, z, valor
var espadas: Array = []  # as que ele achou pelo mundo
var espada := ""         # a que está em uso ("" = a dele)
var dons: Array = []     # transformações e poderes ganhos de chefe (dons.gd)
var forma := ""          # a transformação do botão
var poder := "onda"      # o poder do botão
var solto := ""          # caiu de um chefe e ainda não foi recolhido
var job := {}           # pedido de vila em andamento


func max_flasks() -> int:
	return 3 + maxi(chapter, int(n.get("cap_era", 0)))


const PER_LEVEL := 3
const TOP := 99

# experiência para o próximo nível: cresce, mas nunca trava
func need() -> int:
	return int(90 + 38 * level + 5.2 * pow(level, 1.75))


# soma experiência; devolve quantos níveis subiu
func add_xp(v: int) -> int:
	xp += v
	var up := 0
	while xp >= need() and level < TOP:
		xp -= need()
		level += 1
		points += PER_LEVEL
		up += 1
	return up


# efeito de cada atributo, com retorno que diminui para ninguém ficar imortal
func mult(k: String) -> float:
	var q: float = lv[k]
	match k:
		"forca":
			return 1.0 + 0.055 * q
		"veloz":
			return 1.0 + 0.75 * q / (q + 45.0)
		"defesa":
			return 1.0 - 0.62 * q / (q + 38.0)
	return 1.0


func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"lv": lv, "level": level, "xp": xp, "points": points, "gym": gym, "found": found, "n": n, "wanted": wanted, "hunt": hunt, "titles": titles, "title": title, "honor": honor, "flasks": flasks, "chapter": chapter, "step": step, "ended": ended, "spared": spared, "cleared": cleared, "rest": rest, "lost": lost, "job": job, "espadas": espadas, "espada": espada, "dons": dons, "forma": forma, "poder": poder, "solto": solto}))


func load_file() -> void:
	if not FileAccess.file_exists(FILE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not d is Dictionary:
		return
	for k in lv:
		lv[k] = int(d.get("lv", {}).get(k, 0))
	level = clampi(int(d.get("level", 0)), 0, TOP)
	xp = int(d.get("xp", 0))
	points = int(d.get("points", 0))
	gym = d.get("gym", {})
	found = d.get("found", {})
	n = d.get("n", {})
	wanted = d.get("wanted", {})
	hunt = str(d.get("hunt", ""))
	titles = d.get("titles", [])
	title = str(d.get("title", ""))
	if level == 0:
		# partida antiga: cada melhoria comprada na fonte vira um terço de nível, e o treino guardado vira experiência
		var had := 0
		for k in lv:
			had += int(lv[k])
		level = 1 + ceili(had / float(PER_LEVEL))
		points = (level - 1) * PER_LEVEL - had
		add_xp(int(d.get("essence", 0)))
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
	espadas = d.get("espadas", [])
	dons = d.get("dons", [])
	forma = str(d.get("forma", ""))
	if not dons.has(forma):
		forma = ""
	poder = str(d.get("poder", "onda"))
	if not dons.has(poder):
		poder = "onda"
	solto = str(d.get("solto", ""))
	espada = str(d.get("espada", ""))
	if espada == "nanquim" and not "nanquim" in d.get("espadas", []):
		espada = ""          # era emprestada do treino
	if not n.has("hist2"):
		# a história foi trocada: recomeça no capítulo 1, e tudo que é do corpo fica (nível, pontos, achados, bolinhos)
		if chapter > 0 or step > 0 or ended != "":
			n["cap_era"] = chapter if ended == "" else 4
		n["hist2"] = 1
		chapter = 0
		step = 0
		ended = ""
		spared = []
	if not n.has("hist3"):
		# o capítulo 1 agora se joga: quem só tinha assistido começa de novo, com o mesmo corpo
		n["hist3"] = 1
		if chapter <= 1 and ended == "":
			chapter = 0
			step = 0


func reset() -> void:
	lv = {"vida": 0, "stamina": 0, "forca": 0, "ki": 0, "veloz": 0, "defesa": 0}
	level = 1
	xp = 0
	points = 0
	gym = {}
	found = {}
	n = {"hist2": 1, "hist3": 1}
	wanted = {}
	hunt = ""
	titles = []
	title = ""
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
	espadas = []
	espada = ""
	dons = []
	forma = ""
	poder = "onda"
	solto = ""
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
