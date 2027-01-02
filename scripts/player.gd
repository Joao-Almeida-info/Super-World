extends "res://scripts/fighter.gd"

const Parada = preload("res://scripts/parada.gd")
const Poder = preload("res://scripts/poder.gd")
const Pagina = preload("res://scripts/pagina.gd")
const Estilos = preload("res://scripts/estilos.gd")
const SPEED := 6.5
const ANDAR := 1.5      # o passo do botão Andar
var calmo := false
const FLY_SPEED := 14.0
const GRAV := 24.0
var chao_t := 0.0            # há quanto tempo está sem chão
var pulo_t := 9.0            # há quanto tempo apertou pular
var pulo_was := false
var pulando := false         # ainda subindo com o botão segurado
var freia := 0.0             # planta o pé para virar de costas
# golpe: animação, duração, momento do acerto, dano, avanço, inclinação do rastro
static var HITS := _golpes({
	# boxe
	"jab": ["p/jab", 6.0, 0, 1.3, 4.0, 0.1], "cross": ["p/cross", 8.0, 0, 1.9, 4.2, -0.1],
	"hook": ["p/hook", 9.0, 0, 2.1, 3.0, 0.0], "body": ["p/body", 9.0, 0, 2.1, 3.4, 0.3],
	"upper": ["p/upper", 11.0, 0, 2.8, 3.2, 1.5],
	# taekwondo: knee = ap chagi, kick = dollyo chagi, palm = yop chagi, hammer = naeryo chagi, spin = dwi huryeo chagi
	"knee": ["p/knee", 10.0, 0, 2.3, 4.0, 1.4], "kick": ["p/kick", 12.0, 0, 2.8, 3.2, 0.5],
	"palm": ["p/palm", 14.0, 0, 3.8, 4.4, 0.0], "hammer": ["p/hammer", 15.0, 0, 4.2, 3.2, 1.4],
	"spin": ["p/spin", 15.0, 0, 3.8, 2.6, 0.15],
	# espada: mais longe e mais pesada que o punho, e por isso mais lenta de armar
	"lam_1": ["p/lam_1", 9.0, 0, 2.3, 3.6, 0.6], "lam_2": ["p/lam_2", 9.0, 0, 2.3, 3.0, 0.0], "lam_3": ["p/lam_3", 11.0, 0, 3.0, 3.4, 1.2],
	"lam_n1": ["p/lam_n1", 13.0, 0, 3.9, 3.4, 0.6], "lam_n2": ["p/lam_n2", 13.0, 0, 4.1, 3.0, 1.0], "lam_n3": ["p/lam_n3", 20.0, 0, 7.0, 3.2, 1.5],
	"lam_4": ["p/lam_4", 15.0, 0, 4.2, 2.8, 0.1], "lam_5": ["p/lam_5", 16.0, 0, 4.8, 3.2, 1.5], "lam_6": ["p/lam_6", 14.0, 0, 4.2, 5.0, 0.0],
	"lam_r": ["p/lam_r", 10.0, 0, 3.4, 7.0, 0.4], "lam_rp": ["p/lam_rp", 17.0, 0, 6.2, 6.0, 1.4], "lam_n6": ["p/lam_n6", 16.0, 0, 5.8, 5.4, 0.0],
}, func(q, g): return ["p/lam_" + q, g[0], 0, g[1], g[2], g[3]])


static func _golpes(d: Dictionary, faz: Callable) -> Dictionary:
	for q in Estilos.GOLPES:
		var v = faz.call(q, Estilos.GOLPES[q])
		if v != null:
			d["lam_" + q] = v
	return d


# quantas vezes mais rápido o corpo arma: golpe leve sai no reflexo, pesado ainda se vê chegando
static var ARMA := _golpes({"jab": 1.9, "cross": 1.85, "hook": 1.75, "body": 1.75, "upper": 1.65, "knee": 1.75, "kick": 1.6, "palm": 1.4, "hammer": 1.35, "spin": 1.5,
	"lam_n1": 1.0, "lam_n2": 1.0, "lam_n3": 1.0, "lam_1": 1.5, "lam_2": 1.5, "lam_3": 1.4, "lam_4": 1.25, "lam_5": 1.3, "lam_6": 1.4,
	"lam_r": 1.25, "lam_rp": 1.05, "lam_n6": 1.0}, func(_q, g): return g[4])
# de quão longe o golpe ainda busca o outro, e a que velocidade o corpo vai junto
static var BUSCA := _golpes({"lam_r": [8.5, 36.0], "lam_rp": [8.5, 28.0], "lam_6": [6.2, 26.0], "lam_n6": [5.8, 19.0], "lam_5": [4.4, 12.0], "lam_n3": [4.4, 12.0]}, func(_q, g): return g[9] if g.size() > 9 else null)
static var FECHA := ["lam_4", "lam_5", "lam_6", "lam_n3", "lam_n6", "lam_rp"] + Estilos.nomes(Estilos.FECHAM)      # depois destes o corpo precisa voltar para a guarda
static var FORTES := Estilos.nomes(Estilos.FORTES)
const VOLTA := 1.08          # e quanto a volta à guarda é mais curta
const FIM_DIR := {"frente": "palm", "tras": "upper", "lado": "spin", "baixo": "hammer"}
const FLURRY_T := 1.72
const FLURRY_GAP := 0.22
# sequências que se alternam; o último golpe arremessa
const COMBOS := [
	["jab", "cross", "hook", "kick"],
	["jab", "body", "upper", "hammer"],
	["cross", "hook", "knee", "palm"],
	["knee", "kick", "spin"],
]

# jeitos de lutar que dá para escolher na criação
const SETS := [COMBOS,
	[["jab", "jab", "cross", "hook"], ["jab", "cross", "body", "upper"], ["body", "hook", "cross", "upper"], ["cross", "body", "hook"]],
	[["knee", "kick", "palm"], ["kick", "palm", "spin"], ["knee", "knee", "kick", "hammer"], ["palm", "spin", "hammer"]],
	[["cross", "hammer"], ["body", "upper", "hammer"], ["palm", "spin"], ["hook", "palm"]],
]
const CHEER := ["", "p/vitoria", "p/reverencia", "p/fold", "Dance_Loop", "p/ri", "p/medita", "p/provoca"]
const STAND := ["p/calm", "p/fold", "p/hip_l", "p/idle", "p/flutua"]

var race := ""
var max_hp := 100.0
var hp := 100.0
var max_ki := 100.0
var ki := 100.0
var max_stamina := 100.0
var stamina := 100.0
var ki_charge_rate := 24.0
var dmg := 10.0
var dmg_bonus := 0.0
var gravity_mult := 1.0
var flying := false
var dead := false
var aura_color := Color(1.0, 0.8, 0.12)
var run := 1.0
var dodge_cost := 18.0
var dodge_dir := Vector3.ZERO
var turbo := 0.0
var top_speed := 0.0
var yell_t := 0.0            # grito ao soltar o ki
var fuga := 0.0
var regua := 0.0             # só os testes: prende a velocidade do chão
var rush := 0.0              # 0 corrida normal, 1 disparada
var step_t := 0.0
var spin_t := 1.0
var was_charging := false
var look := {}

var action := ""  # atk, blast, beam, hurt, teleport, takeoff, dash
var t := 0.0
var dur := 0.0
var combo := 0
var queued := false
var buf := ""               # botão apertado cedo demais: sai assim que o corpo puder
var buf_t := 0.0
var blk_t := 9.0            # há quanto tempo a defesa foi apertada
var blk_gap := 9.0          # e há quanto tempo foi a vez anterior (apertar sem parar não apara nada)
var blk_was := false
var some_t := 0.0           # janela para responder a um sumiço
var some_n := 0
var fim_k := 1.0            # golpe de misericórdia: multiplica o dano
var stored := ""            # esquiva pedida no meio do golpe: sai assim que o corpo solta
var falling := false
var cast_shot := true
var did_hit := false
var invul := 0.0
var tp_cd := 0.0
var beam: Node3D
var push := Vector3.ZERO
var charge_t := 0.0
var chain: Array = COMBOS[0]
var chain_i := 0
var charge_time := 0.0
var tp_to := Vector3.ZERO
var last_yaw := 0.0
var was_turbo := false
var boost := false          # ki queimando no voo
var boost_t := 0.0
var boost_k := 0.0
var ghost_t := 0.0


func _ready() -> void:
	acts_on = true
	build_body()
	set_look(Look.load_saved())
	passo.connect(_pisa)


func set_look(d: Dictionary) -> void:
	look = d
	race = d["race"]
	stats()
	aura_color = Look.AURAS[d["aura"]]
	stand_pose = STAND[int(d.get("parado", 0))]
	rest_pick = ""
	apply_look(d)
	hp = max_hp
	stamina = max_stamina


# atalho do João: troca o sangue e deixa a cara, o nível e tudo que foi ganho
func troca_raca(r: String) -> void:
	if r == race or not Look.DEFAULTS.has(r):
		return
	var main = get_parent()
	formas.zera()
	if flying:
		toggle_fly()
	if apoio:
		apoio.queue_free()       # o que segurava a raça antiga no ar
		apoio = null
	var d: Dictionary = look.duplicate()
	d["race"] = r
	d["nasceu"] = r
	d["tail"] = Look.DEFAULTS[r]["tail"]
	set_look(d)
	if not tem_espada() and prancha:
		armado = false
		main.progress.n["lamina"] = 0
		prancha.queue_free()
		prancha = null
	main.creator.d = d
	Look.save(d)
	main.online.trocou_roupa()


# raça + atributos
var gym := ""            # exercício no ritmo, dentro da câmara
var armor := 1.0
var swift := 1.0

var folego_k := 1.0
func stats() -> void:
	var st: Array = Look.STATS[race]
	max_hp = st[0]
	max_stamina = st[1]
	dmg = st[2]
	ki_charge_rate = st[3]
	run = st[4]
	dodge_cost = st[5]
	var pr = get_parent().progress if get_parent() else null
	if pr:
		max_hp += pr.lv["vida"] * 12.0
		max_stamina += pr.lv["stamina"] * 8.0
		dmg *= pr.mult("forca")
		max_ki = 100.0 + pr.lv["ki"] * 8.0
		ki_charge_rate *= 1.0 + pr.lv["ki"] * 0.03
		run *= 1.0 + (pr.mult("veloz") - 1.0) * 0.6
		swift = pr.mult("veloz")
		armor = pr.mult("defesa")
		# o que cada um dos Sete ensinou
		dodge_cost *= 0.82 if pr.n.has("irm_Medo") else 1.0
		folego_k = 1.25 if pr.n.has("irm_Alegria") else 1.0
		armor *= 0.93 if pr.n.has("irm_Culpa") else 1.0
		max_stamina += 20.0 if pr.n.has("irm_Tristeza") else 0.0
		dmg *= 1.06 if pr.n.has("irm_Raiva") else 1.0
		max_hp += 25.0 if pr.n.has("irm_Saudade") else 0.0


# cada raça voa do seu jeito. O humano não voa com o corpo: a espada carrega
const NA_ESPADA := {"p/hover": "p/esp_par", "p/fly": "p/esp_voa", "p/fly_1": "p/esp_voa", "p/fly_2": "p/esp_voa", "p/fly_3": "p/esp_voa", "p/fly_up": "p/esp_voa", "p/plana": "p/esp_voa", "p/fly_go": "p/esp_voa",
	"p/fly_fast": "p/esp_vel", "p/fly_fast_1": "p/esp_vel", "p/fly_fast_2": "p/esp_vel", "p/fly_fast_3": "p/esp_vel", "p/fly_spin": "p/esp_vel", "p/fly_brake": "p/esp_freia", "p/pousa_ar": "p/esp_par", "p/retoma": "p/esp_monta"}
const NA_PATA := {"p/hover": "p/fer_par", "p/fly": "p/fer_voa", "p/fly_1": "p/fer_voa", "p/fly_2": "p/fer_voa", "p/fly_3": "p/fer_voa", "p/fly_up": "p/fer_voa", "p/plana": "p/fer_voa", "p/fly_go": "p/fer_voa",
	"p/fly_fast": "p/fer_vel", "p/fly_fast_1": "p/fer_vel", "p/fly_fast_2": "p/fer_vel", "p/fly_fast_3": "p/fer_vel", "p/fly_spin": "p/fer_vel", "p/fly_brake": "p/fer_freia", "p/pousa_ar": "p/fer_par", "p/retoma": "p/fer_voa"}
const NA_PEDRA := {"p/hover": "p/roc_par", "p/fly": "p/roc_voa", "p/fly_1": "p/roc_voa", "p/fly_2": "p/roc_voa", "p/fly_3": "p/roc_voa", "p/fly_up": "p/roc_voa", "p/plana": "p/roc_voa", "p/fly_go": "p/roc_voa",
	"p/fly_fast": "p/roc_vel", "p/fly_fast_1": "p/roc_vel", "p/fly_fast_2": "p/roc_vel", "p/fly_fast_3": "p/roc_vel", "p/fly_spin": "p/roc_vel", "p/fly_brake": "p/roc_freia", "p/pousa_ar": "p/roc_par", "p/retoma": "p/roc_voa"}
const PREF := {"Cristalino": "cri", "Abissal": "abi", "Astral": "ast", "Autômato": "aut"}
var na_raca := {}
func _na_raca() -> Dictionary:
	if na_raca.get("r", "") != race:
		na_raca = {"r": race}
		for k in NA_PEDRA:
			na_raca[k] = String(NA_PEDRA[k]).replace("roc_", PREF[race] + "_")
	return na_raca


# o quanto a raça corre no ar: vem do que segura ela lá em cima
func ritmo_raca() -> float:
	if race == "Rochoso":
		return 0.82
	if race == "Áureo":
		return 1.0 + 0.16 * turbo      # o corpo inteiro é ki: em linha reta ninguém pega, mas ele paga por isso
	if apoio != null and apoio.has_method("ritmo"):
		return apoio.ritmo()
	return 1.0


func na_espada() -> bool:
	return race == "Humano"


# cada raça voa do seu jeito; quem não está aqui ainda voa com o corpo
func jeito_ar() -> Dictionary:
	return NA_ESPADA if race == "Humano" else NA_PATA if race == "Ferino" else NA_PEDRA if race == "Rochoso" else _na_raca() if PREF.has(race) else {}


func play(n: String, speed := 1.0, restart := false, blend := 0.16) -> void:
	if flying and jeito_ar().has(n):
		n = jeito_ar()[n]
		if n != "p/esp_monta" and not n.ends_with("_freia"):
			restart = false
			if (anim.assigned_animation.ends_with("_freia") or anim.assigned_animation.ends_with("_sobe") or anim.assigned_animation in ["p/esp_monta", "p/esp_freia", "p/fer_salta", "p/fer_freia", "p/roc_monta", "p/roc_freia"]) and anim.is_playing() and anim.current_animation_position < anim.current_animation_length - 0.08:
				return          # termina de se ajeitar na lâmina antes de mudar
			blend = maxf(blend, 0.30)
	super(n, speed, restart, blend)


# animação de voo do jeito escolhido
func air_name(fast_one: bool) -> String:
	var k := int(look.get("voo", 0))
	return ("p/fly_fast" if fast_one else "p/fly") + ("" if k == 0 else "_%d" % k)


# depois de uma luta grande, comemora do seu jeito
func cheer() -> void:
	var a: String = CHEER[int(look.get("festa", 0))]
	if a != "" and grounded and not busy() and not flying:
		gesture(a)


func second_color() -> Color:
	var k := int(look.get("aura2", 0))
	return aura_color if k == 0 else Look.AURAS[k - 1]


var gesto := ""

# depois deste, vem este: ninguém aparece sentado, primeiro abaixa
var depois := ""
func gesture(a: String) -> void:
	depois = ""
	if a in ["p/senta", "p/deita", "p/medita", "p/fonte"]:
		depois = a
		a = "p/baixa"
	gesto = a
	idle_t = 0.0
	rest_pick = ""
	play(a, 1.0, true, 0.35 if a != "p/menu" else 0.10)
	var main = get_parent()
	if a in ["p/vitoria", "p/provoca"]:
		main.fx.voice("voz_golpe3", tone, -4.0)
	# vira de frente para a câmera, menos quando é para alguém
	if a in ["p/vitoria", "p/ri", "Dance_Loop"] or depois in ["p/medita", "p/senta"]:
		var d: Vector3 = main.camera.global_position - global_position
		d.y = 0.0
		if d.length() > 0.5:
			face(d)


func busy() -> bool:
	return action != ""


func start_action(a: String, d: float) -> void:
	if action == "beam" and a != "beam":
		_stop_beam()
	action = a
	t = 0.0
	dur = d
	did_hit = false
	queued = false
	ramo = ""


func _stop_beam() -> void:
	if is_instance_valid(beam):
		beam.queue_free()
	beam = null


func _target(radius: float) -> Node3D:
	var e = get_parent().enemy
	if is_instance_valid(e) and not e.dead and global_position.distance_to(e.global_position) < radius:
		return e
	return null


func power() -> float:
	return (1.0 + dmg_bonus) * formas.forca()


var volta := VOLTA
var ramo := ""               # botão pesado ou estocada apertado no meio da sequência
var chegou_v := 0.0            # a velocidade com que ele chegou
func _start_hit(i: int, pronta: Array = []) -> void:
	if not pronta.is_empty():
		chain = pronta
		armado = true
		arm_t = 0.0
	elif i == 0:
		if quer_espada():
			armado = true
			arm_t = 0.0
		var mine: Array = Estilos.SEQ[lam_letra()].map(Estilos.nomes) if armado else SETS[int(look.get("luta", 0))]
		chain_i = (chain_i + 1) % mine.size()
		chain = mine[chain_i]
	fim_k = 1.0
	if i >= 2 and pronta.is_empty() and not (armado and lam_letra() == "n"):
		# do terceiro golpe em diante, o direcional escolhe como termina
		var fim := _fim_dir()
		if fim != "":
			chain = chain.slice(0, i) + [fim]
	combo = i
	var c: Array = HITS[chain[i]]
	stamina = maxf(0.0, stamina - float(c[1]) * (float(lamina()["folego"]) if armado else 1.0))
	stored = ""
	var tm: Array = Poses.times[c[0].trim_prefix("p/")]   # armado, contato, fim do contato, fim
	var arma: float = ARMA[chain[i]] * (float(lamina()["arma"]) if armado else 1.0)
	if armado:
		# tocou, cortou: da ponta do dedo até a lâmina chegar nunca passa disto (o João sentiu a espada lerda e apanhava armando)
		var pes: bool = i == 0 and chain[0] in ["lam_n3", "lam_%s4" % lam_letra()]
		arma = maxf(arma, (tm[1] - 0.015) / ((0.42 if pes else (0.28 if i == 0 else 0.33)) if pesada() else (0.36 if pes else (0.19 if i == 0 else 0.23))))
	volta = 1.45 if armado else VOLTA
	hit_at = (tm[1] - 0.015) / arma
	arm_at = tm[0] / arma
	chain_at = hit_at + (tm[2] - tm[1]) / volta + 0.02
	get_parent().treino.did("hit")
	start_action("atk", hit_at + (tm[3] - tm[1]) / volta - 0.10)
	solto = false
	var e := _target(6.0)
	foe_hit = e
	if e:
		face(e.global_position - global_position)
	play(c[0], arma, true, 0.05)
	if e and i == 0 and not e.state in ["launched", "caido"]:
		pursuits = 0
	if e:
		e.read_strike(hit_at, i == chain.size() - 1)
	var fx = get_parent().fx
	wooshed = false
	if i == chain.size() - 1:
		fx.voice("voz_golpe3", tone)
	elif randf() < 0.45:
		fx.voice("voz_golpe%d" % [1, 2, 4].pick_random(), tone, -3.0)


var pers_voava := false
var solto := false            # o golpe já encostou e o corpo voltou ao tempo normal

# lado do direcional visto por quem luta: para o inimigo, para longe ou de lado
func _fim_nome(i: int, n: String) -> String:
	return "lam_" + String(Estilos.FIM[lam_letra()][i]) if armado else FIM_DIR[n]


func _fim_dir() -> String:
	var main = get_parent()
	if main.joy_vec.length() < 0.55:
		return ""
	var h: Vector3 = main.move_dir()
	var e := _target(8.0)
	if e == null or h.length() < 0.2:
		return ""
	var to: Vector3 = e.global_position - global_position
	to.y = 0.0
	var k := h.normalized().dot(to.normalized())
	if k > 0.6:
		return _fim_nome(0, "frente")
	if k < -0.6:
		return _fim_nome(3 if flying else 1, "baixo" if flying else "tras")
	return _fim_nome(2, "lado")


# guarda o botão por um instante em vez de jogar fora
func _guarda_botao(key: String) -> void:
	buf = key
	buf_t = 0.30


# responde ao sumiço do outro: some de volta. Cada troca é mais rápida que a anterior
func _troca_sumico() -> bool:
	var main = get_parent()
	var foe = main.enemy
	if some_t <= 0.0 or not is_instance_valid(foe) or foe.dead or ki < 5.0:
		return false
	ki -= 5.0
	some_t = 0.0
	some_n += 1
	invul = 0.6
	main.fx.ghost(self, aura_color, 0.35)
	main.fx.ink(global_position, aura_color)
	global_position = foe.global_position + foe.global_transform.basis.z * 1.45
	global_position.y = maxf(global_position.y, main.world.ground(global_position.x, global_position.z))
	face(foe.global_position - global_position)
	main.fx.ink(global_position, aura_color)
	main.fx.sound("teleport", 1.0 + 0.14 * some_n)
	main.ajustes.buzz(25)
	start_action("appear", 0.12)
	play("p/appear", 1.0, true, 0.0)
	main._msg("SUMIÇO x%d" % some_n, 0.8)
	foe.responde_sumico(some_n)
	return true


# aparar: defesa apertada na hora exata
# O golpe passa na frente do rosto. De vez em quando a câmera chega perto para ver; quase sempre ele só some, como antes
var quase_t := 0.0
func _quase(from: Vector3) -> bool:
	var main = get_parent()
	var foe = main.enemy
	var d := from - global_position
	d.y = 0.0
	if Time.get_ticks_msec() < quase_t or flying or not grounded or d.length() > 3.2 or d.length() < 0.2 or foe.get("remoto") == true or main.testing:
		return false
	quase_t = Time.get_ticks_msec() + 9000
	invul = 1.2
	velocity = Vector3.ZERO
	face(d)
	d = d.normalized()
	# perto o bastante para a mão dele cruzar o lugar onde o rosto estava
	foe.global_position = global_position + d * 1.06
	foe.face(-d)
	foe.velocity = Vector3.ZERO
	start_action("quase", 0.10)
	play("p/quase", 1.0, true, 0.015)
	main.fx.slowmo(0.20, 0.52)
	main.fx.sound("whoosh", 0.6, 3.0)
	main.fx.sound("an_vacuo", 1.5, -6.0)
	main.ajustes.buzz(20)
	var k: float = model.scale.y
	var ld := global_transform.basis.x
	var rosto := global_position + Vector3(0, 1.50 * k, 0) - d * 0.20
	raiva.corta(rosto + ld * 1.15 + d * 0.30 + Vector3(0, 0.05, 0), rosto + d * 0.16, 40.0, 0.48)
	return true


# lâmina com lâmina, punho com punho: um plano de perfil, curto, e os pés dos dois cavam o chão
var perfil_t := 0.0
func _perfil(at: Vector3, from: Vector3) -> bool:
	var main = get_parent()
	var foe = main.enemy
	var d := from - global_position
	d.y = 0.0
	if d.length() > 0.2 and is_instance_valid(foe):
		d = d.normalized()
		push = -d * 9.0
	if Time.get_ticks_msec() < perfil_t or flying or not grounded or main.testing or not is_instance_valid(foe) or foe.get("remoto") == true:
		return false
	perfil_t = Time.get_ticks_msec() + 8000
	var ld := global_transform.basis.x
	raiva.corta(at + ld * 1.7 - d * 0.35 + Vector3(0, -0.15, 0), at + Vector3(0, 0.05, 0), 44.0, 0.42)
	return true


func _apara(from: Vector3, blow: Dictionary) -> void:
	var main = get_parent()
	var foe = main.enemy
	var at: Vector3 = blow["at"] if blow.has("at") else global_position + Vector3(0, 1.3, 0) - global_transform.basis.z * 0.5
	invul = 0.55
	ki = minf(max_ki, ki + 16.0)
	stamina = minf(max_stamina, stamina + 22.0)
	var perto := _perfil(at, from)      # visto de perto, o clarão encolhe para não tampar os dois
	main.fx.flash(at, Color(1.0, 1.0, 1.0), 0.7 if perto else 2.4)
	main.fx.impact(at, not perto, global_position.direction_to(from))
	if perto:
		main.fx.fio(at, Vector3(0.2, 1, 0), Color(1.0, 0.86, 0.55), 1.1)
	else:
		main.fx.ring_facing(at, global_position.direction_to(from), Color(0.75, 0.92, 1.0, 0.95), 3.2)
	main.fx.sound("lam_toque" if armado else "block", 1.2 if armado else 1.7, 5.0)
	main.fx.sound("an_brilho", 1.25, -2.0)
	main.fx.shake(0.22)
	main.fx.slowmo(0.28, 0.32)
	main.ajustes.buzz(45)
	main.soco_fov(5.0)
	play("p/lam_block" if armado and not flying else "p/block", 1.6, true, 0.02)
	main._msg("APAROU!", 0.8)
	if is_instance_valid(foe) and not foe.partido():
		var dd: Vector3 = foe.global_position - global_position
		foe.slide = Vector3(dd.x, 0, dd.z).normalized() * 7.0
	if armado:
		main.fx.lascas(at, 5, Color(1.0, 0.72, 0.25))
	if is_instance_valid(foe):
		foe.postura(46.0)
		if not foe.partido():
			foe.open_up()
	buf = ""


var ki_show := 0.0
var hit_at := 0.2
var chain_at := 0.3
var arm_at := 0.1
var wooshed := false
var leap_dir := Vector3.FORWARD
var leap_go := Vector3.FORWARD
var hold_t := 0.0            # atacar segurado
var flurry_n := 0
var pursuits := 0
var warned := {}


# no menu, o herói reage ao que foi trocado
func pose_preview(k: String) -> void:
	var n: String = {"hero": "p/palmfist", "race": "p/palmfist", "build": "p/show", "cut": "p/check", "c1": "p/check", "c2": "p/check", "c3": "p/check", "acc": "p/check"}.get(k, "")
	if k == "luta":
		var mv: Array = SETS[int(look.get("luta", 0))]
		n = HITS[mv[randi() % mv.size()][-1]][0]
	elif k == "parado":
		n = STAND[int(look.get("parado", 0))]
	elif k == "voo":
		n = air_name(true)
	elif k == "queda":
		n = CAIR[mini(int(look.get("queda", 0)), CAIR.size() - 1)][0]
	elif k == "festa":
		n = CHEER[int(look.get("festa", 0))]
	if k in ["aura", "aura2", "aurat"]:
		ki_show = 2.6
		rest_pick = ""
	elif n != "" and (rest_pick != n or k == "luta"):
		rest_pick = n
		idle_t = 0.0
		play(n, 1.0, true, 0.3)
		vento_de = n if k in ["voo", "queda"] else ""
		vento_falso = Vector3(0, -58, 0) if k == "queda" else (-global_transform.basis.z * 30.0 if k == "voo" else Vector3.ZERO)


# ---------------------------------------------------------------- voo de caça
# O corpo aponta para onde a câmera aponta, sem trava: dá para fazer looping, parafuso e voar de cabeça para baixo.
var jet := false
var caca := false                 # botão Caça: a câmera rola junto, com parafuso e voo de cabeça para baixo
var roll_k := 0.0                  # quanto o corpo deita na curva
var roll_v := 0.0
var fly_b := Basis.IDENTITY      # nariz em -Z, costas em +Y
var body_b := Basis.IDENTITY     # o corpo chega um tiquinho depois do nariz
var jet_yaw := 0.0
var jet_pitch := 0.0
var jet_idle := 0.0
var jet_w := 0.0
var coil_cd := 0.0
var settle := 0.0

func _jet(main, delta: float) -> void:
	var was := jet
	jet = flying and not dead and not main.ceu.ride and not main.in_room and not (main.locked and is_instance_valid(main.enemy) and not main.enemy.dead)
	coil_cd = maxf(0.0, coil_cd - delta)
	var drag: Vector2 = main.jet_drag
	main.jet_drag = Vector2.ZERO
	if not jet:
		jet_w = 0.0
		roll_k = 0.0
		roll_v = 0.0
		# pousou olhando para baixo: a câmera volta para trás dele
		if was and not flying:
			settle = 0.7
		settle = maxf(0.0, settle - delta)
		if settle > 0.0:
			main.cam_pitch = lerpf(main.cam_pitch, clampf(main.cam_pitch, -0.2, 0.35), 1.0 - exp(-7.0 * delta))
		return
	settle = 0.0
	# entrou no voo agora, ou alguém virou a câmera por fora
	if not was or absf(wrapf(main.cam_yaw - jet_yaw, -PI, PI)) > 0.0005 or absf(main.cam_pitch - jet_pitch) > 0.0005:
		fly_b = Basis(Vector3.UP, main.cam_yaw) * Basis(Vector3.RIGHT, -main.cam_pitch)
		if not was:
			body_b = Basis(Vector3.UP, rotation.y)
	var j: Vector2 = main.joy_vec
	var sp := velocity.length()
	var x := signf(j.x) * clampf((absf(j.x) - 0.26) / 0.74, 0.0, 1.0)
	if caca:
		_caca(main, delta, drag, j, x, sp)
		return
	# nariz: dedo na tela ou analógico direito. O lado gira em volta do céu, não do corpo: o horizonte não entorta
	var up_k := 1.0 if fly_b.y.y >= 0.0 else -1.0
	if drag != Vector2.ZERO:
		fly_b = Basis(Vector3.UP, -drag.x * up_k) * fly_b * Basis(Vector3.RIGHT, -drag.y)
	# asa: o direcional faz a curva; quem deita é o corpo, a câmera só acompanha um pouco
	roll_v = lerpf(roll_v, x * absf(x), 1.0 - exp(-5.0 * delta))
	if absf(roll_v) > 0.002:
		fly_b = Basis(Vector3.UP, -roll_v * up_k * lerpf(1.35, 0.85, clampf(sp / 180.0, 0.0, 1.0)) * delta) * fly_b
	var turn_rate := clampf(drag.x / maxf(delta, 0.001) * 0.22, -1.0, 1.0)
	roll_k = lerpf(roll_k, clampf(roll_v * 1.05 + turn_rate * 0.7, -1.25, 1.25), 1.0 - exp(-4.0 * delta))
	jet_idle = jet_idle + delta if absf(drag.y) < 0.0005 else 0.0
	# passou da vertical (looping) e soltou: ele desvira sozinho, sem tranco
	if absf(fly_b.z.y) < 0.96 and (fly_b.y.y >= 0.0 or jet_idle > 0.30):
		var flat_x := Vector3.UP.cross(fly_b.z).normalized()
		var level := Basis(flat_x, fly_b.z.cross(flat_x), fly_b.z).orthonormalized()
		fly_b = fly_b.slerp(level, 1.0 - exp(-(4.0 if fly_b.y.y >= 0.0 else 2.4) * delta))
	fly_b = fly_b.orthonormalized()
	main.cam_yaw = atan2(fly_b.z.x, fly_b.z.z)
	main.cam_pitch = asin(clampf(fly_b.z.y, -1.0, 1.0))
	jet_yaw = main.cam_yaw
	jet_pitch = main.cam_pitch
	jet_w = move_toward(jet_w, smoothstep(4.0, 15.0, -velocity.dot(fly_b.z)), delta * 3.0)


# modo caça: o direcional rola o corpo e a câmera, e corpo inclinado faz a curva sozinho
func _caca(main, delta: float, drag: Vector2, j: Vector2, x: float, sp: float) -> void:
	# segundo analógico: fino perto do centro, forte na ponta
	var d2: Vector2 = main.joy2_vec
	if d2.length() > 0.10:
		drag += d2 * lerpf(0.35, 1.0, d2.length()) * Vector2(1.5, 1.8) * main.ajustes.v["camera"] * delta
	roll_v = 0.0
	roll_k = lerpf(roll_k, 0.0, 1.0 - exp(-6.0 * delta))
	if drag != Vector2.ZERO:
		fly_b = fly_b * Basis(Vector3.UP, -drag.x) * Basis(Vector3.RIGHT, -drag.y)
	if x != 0.0:
		fly_b = fly_b * Basis(Vector3.BACK, -x * absf(x) * 2.9 * delta)
	var tilt: float = fly_b.x.y
	var up_k := clampf(fly_b.y.y * 3.0, -1.0, 1.0)
	fly_b = Basis(Vector3.UP, tilt * up_k * 1.15 * clampf(sp / 26.0, 0.0, 1.0) * delta) * fly_b
	jet_idle = jet_idle + delta if drag.length() < 0.0005 and absf(x) < 0.01 else 0.0
	var slow := sp < 8.0 and j.length() < 0.15
	if jet_idle > (0.35 if slow else 0.12) and absf(fly_b.z.y) < 0.93:
		# de pé ele se endireita aos poucos; de cabeça para baixo fica, até você parar no ar
		var flat_x := Vector3.UP.cross(fly_b.z).normalized()
		var level := Basis(flat_x, fly_b.z.cross(flat_x), fly_b.z).orthonormalized()
		if slow or fly_b.y.y > 0.25:
			fly_b = fly_b.slerp(level, 1.0 - exp(-(3.2 if slow else 1.7) * delta))
	fly_b = fly_b.orthonormalized()
	main.cam_yaw = atan2(fly_b.z.x, fly_b.z.z)
	main.cam_pitch = asin(clampf(fly_b.z.y, -1.0, 1.0))
	jet_yaw = main.cam_yaw
	jet_pitch = main.cam_pitch
	jet_w = move_toward(jet_w, smoothstep(4.0, 15.0, -velocity.dot(fly_b.z)), delta * 3.0)


# deita o corpo inteiro no rumo em que ele VAI, não no da câmera: é isso que faz a curva parecer curva
var vel_antes := Vector3.ZERO
func _jet_body(delta: float) -> void:
	if not jet:
		banco = 0.0
		vel_antes = velocity
		return
	var up := Basis(Vector3.UP, rotation.y)
	var goal: Basis
	var sp := velocity.length()
	if caca:
		goal = up.slerp(fly_b * Basis(Vector3.BACK, -roll_k), jet_w).orthonormalized()
	else:
		var h := Vector3(velocity.x, 0, velocity.z)
		if h.length() < 3.0 or h.length() < sp * 0.12:
			h = rumo_h
		h = h.normalized()
		var z := -velocity / sp if sp > 1.0 else -h
		var x := Vector3.UP.cross(-h).normalized()
		vel_b = Basis(x, z.cross(x).normalized(), z).orthonormalized()
		# a força da curva deita o corpo: quem vira mais rápido deita mais
		var ac := (velocity - vel_antes) / maxf(delta, 0.001)
		# e ele já joga o ombro para o lado no instante em que decide virar, antes de o rumo mudar
		var quer: float = -get_parent().joy_vec.x * 0.42 * smoothstep(9.0, 26.0, sp) if volta_t > 0.8 else 0.0
		banco = lerpf(banco, clampf(-ac.dot(x) * 0.021 + quer, -1.15, 1.15), 1.0 - exp(-5.5 * delta))
		var reto := sqrt(velocity.x * velocity.x + velocity.z * velocity.z) / maxf(sp, 0.1)
		var k := smoothstep(5.0, 16.0, sp)
		if volta_t < 1.6:
			# na retomada ele não vira de ponta-cabeça: deita no ar conforme a queda vira voo
			k *= smoothstep(0.35, 0.95, reto)
		if not jeito_ar().is_empty():
			# em pé na lâmina ninguém deita: ela empina até certo ponto, e a curva é o corpo inteiro que inclina
			var lim: float = {"Rochoso": 0.32, "Ferino": 1.05, "Cristalino": 1.25, "Abissal": 1.4, "Astral": 0.45, "Autômato": 1.25}.get(race, 0.66)
			var sub := clampf(asin(clampf(velocity.y / maxf(sp, 1.0), -1.0, 1.0)), -lim, lim)
			var lado := Vector3.UP.cross(-h).normalized()
			goal = up.slerp(Basis(lado, Vector3.UP, -h).orthonormalized() * Basis(Vector3.RIGHT, sub) * Basis(Vector3.BACK, banco * (0.45 if race == "Rochoso" else 0.85) - roll_k * 0.35), k).orthonormalized()
		else:
			goal = up.slerp(vel_b * Basis(Vector3.BACK, banco + -roll_k * 0.35), k).orthonormalized()
	vel_antes = velocity
	body_b = body_b.orthonormalized().slerp(goal, 1.0 - exp(-7.5 * delta)).orthonormalized()
	var s := model.scale
	model.basis = global_transform.basis.orthonormalized().inverse() * body_b * Basis(Vector3.UP, PI) * Basis.from_euler(Vector3(lean.x, 0, lean.y + spin))
	model.scale = s


# Ki em movimento: agacha no ar (ou no chão, correndo), junta e dispara
func coil() -> bool:
	var main = get_parent()
	if busy() or dead or ki < 4.0 or coil_cd > 0.0 or is_instance_valid(main.enemy) and main.locked:
		return false
	if flying and (main.joy_vec.length() > 0.3 or velocity.length() > 9.0):
		start_action("coil", 0.46)
		ki -= 4.0
		coil_cd = 0.7
		play("p/leap", 1.0, true, 0.10)
		anim.seek(0.46, true)
		main.fx.sound("kistart", 1.25, -4.0)
		return true
	if grounded and not flying and Vector2(velocity.x, velocity.z).length() > 4.8 and gravity_mult < 1.05 and not main.agua.swim:
		toggle_fly()
		return true
	return false


func in_air() -> bool:
	return flying and not dead


func no_vento() -> bool:
	return (flying or falling) and not dead or vento_de != ""


var lua = preload("res://scripts/lua.gd").new(self)
# um pulo de cada vez sai do saco, sem repetir até acabar
const Pulos = preload("res://scripts/pulos.gd")
var saco_pulo := {"p": [], "a": [], "c": [], "v": [], "d": [], "h": []}
var pulo_era := ""
func pulo_novo(tipo: String) -> void:
	var s: Array = saco_pulo[tipo]
	if s.is_empty():
		s.append_array({"p": Pulos.P, "a": Pulos.A, "c": Pulos.C, "v": Pulos.V, "d": Pulos.D, "h": Pulos.H}[tipo])
		s.shuffle()
		if String(s[-1]).left(2) == pulo_era:
			s.push_front(s.pop_back())
	var n: String = s.pop_back()
	pulo_era = n.left(2)
	emenda("p/pulo_" + n, 0.09)


# quem toca o pulo é a física: calcula quanto falta para o chão e acerta o passo do clipe para acabar junto
func pulo_anda(g_sobe: float, g_desce: float, alto: float) -> void:
	var v := velocity.y
	var falta := 0.0
	var h := maxf(alto, 0.0)
	if v > 0.0:
		falta = v / g_sobe
		h += v * v / (2.0 * g_sobe)
		v = 0.0
	falta += (v + sqrt(v * v + 2.0 * g_desce * h)) / g_desce
	var pos: float = anim.current_animation_position if anim.is_playing() else 1.0
	anim.speed_scale = clampf((1.0 - pos) / maxf(falta, 0.03), 0.30, 3.2)


# segundo pulo: pisa no próprio ar. Um só até encostar no chão
var duplo := false
func _duplo() -> void:
	var main = get_parent()
	duplo = true
	pulo_t = 9.0
	pulando = true
	seguro_t = 9.0
	var no_sonho: bool = lua.fase > 0
	velocity.y = maxf(velocity.y, 0.0) * 0.25 + (9.6 * lua.ritmo if no_sonho else 9.4 / sqrt(gravity_mult))
	pulo_novo("d")
	anim.seek(0.0, true)
	main.fx.sound("whoosh", 1.35, -7.0)
	main.fx.sound("dodge", 1.4, -11.0)
	main.fx.ring(global_position + Vector3(0, 0.05, 0), Color(1, 1, 1, 0.45), 1.7, 0.30)
	main.fx.dust(global_position, 4, 1.2)


# botão segurado até o alto: o corpo troca para o pulo comprido no mesmo ponto em que estava
var seguro_t := 9.0
func _segura(delta: float) -> void:
	if seguro_t > 1.0:
		return
	if not get_parent().btn["pulo"] or velocity.y <= 0.0 or flying:
		seguro_t = 9.0
		return
	seguro_t += delta
	if seguro_t > 0.20:
		seguro_t = 9.0
		var onde: float = anim.current_animation_position
		pulo_novo("h")
		anim.seek(clampf(onde, 0.0, 0.30), true)


func _pula() -> void:
	var main = get_parent()
	duplo = false
	pulo_t = 9.0
	chao_t = 9.0
	pulando = true
	var corre := Vector2(velocity.x, velocity.z).length()
	velocity.y = (9.0 + 2.2 * smoothstep(5.0, 11.0, corre)) / sqrt(gravity_mult)
	grounded = false
	main.treino.did("jump")
	main.fx.sound("dodge", 1.25, -13.0)
	main.fx.dust(global_position, 2, 0.8)
	if corre > 5.5 and gravity_mult < 1.05 and _target(20.0) == null and not main.agua.swim:
		lua.comeca()          # correndo, o pulo é de lua; e se houver árvore no caminho, ela vira mola
	elif foe_perto() != null and corre > 1.0:
		# encarando alguém ele pula para o lado ou para trás sem virar o corpo
		var lv := global_transform.basis.inverse() * velocity
		var n := "a"
		if absf(lv.x) > absf(lv.z) * 0.9:
			n = "l0" if lv.x < 0.0 else "l0e"
		elif lv.z > 0.0:
			n = "t0"
		if n == "a":
			pulo_novo("a")
		else:
			emenda("p/pulo_" + n, 0.08)
	elif corre > 1.0:
		pulo_novo("a")
	else:
		pulo_novo("p")
		seguro_t = 0.0


func foe_perto():
	return _target(20.0)


# cada chão tem o seu som
func som_passo(at: Vector3, tom := 1.0, vol := 0.0) -> void:
	var main = get_parent()
	if main.world.is_water(at.x, at.z) or main.agua.swim or main.agua.lamina != null and main.agua.lamina.dentro:
		return
	var n := ("passo_chao" if main.world.no_gelo(at) else "passo_neve") if main.world.frio > 0.5 and not on_solid else ("passo_mato" if main.world.planet in [0, 3] and not on_solid else "passo_chao")
	if main.masmorra != null:
		n = main.masmorra.PISO
	main.fx.sound(n, tom, vol)


func main_segura_raj() -> bool:
	return get_parent().btn["blast"] and ki >= _raj_custo()


func main_joy() -> float:
	return get_parent().joy_vec.length()


var bolso := 0
func _pisa(_lado: String, at: Vector3) -> void:
	if dead or flying or not grounded:
		return
	if get_parent().campainha_no_bolso():
		# ela bate no bolso a cada passada larga, e não deixa esquecer
		bolso += 1
		if bolso % 4 == 0:
			get_parent().fx.sound("campainha", randf_range(0.94, 1.0), -24.0)
	var sp := Vector2(velocity.x, velocity.z).length()
	som_passo(at, lerpf(1.08, 0.88, clampf(sp / 11.0, 0.0, 1.0)), lerpf(-19.0, -9.0, clampf(sp / 9.0, 0.0, 1.0)))
	# cada pisada afunda o corpo na mola e a câmera sente de leve
	var reto := 0.30 if anim.assigned_animation == "p/fuga" else 1.0
	mola_v = maxf(mola_v, 0.0) + clampf((sp - 2.0) * 0.07, 0.0, 0.62) * reto
	get_parent().cam_passo += clampf((sp - 4.0) * 0.012, 0.0, 0.085) * reto
	if anim.assigned_animation == "p/fuga" and lua.fase == 0 and main_joy() > 0.5:
		# na última velocidade o pé rasga o chão: poeira e pano, sem tranco de velocidade a cada passo
		var d := Vector3(velocity.x, 0, velocity.z).normalized()
		get_parent().fx.sound("pano", randf_range(1.15, 1.4), -13.0)
		get_parent().fx.dust(at - d * 0.4, 3, 1.5)
	if sp > 5.5:
		get_parent().fx.dust(at, 1, 0.45 + sp * 0.03, Color(0.72, 0.64, 0.5, 0.26) if get_parent().world.frio < 0.5 else Color(0.95, 0.97, 1.0, 0.4))


# ---------------------------------------------------------------- queda livre
# [pose, velocidade em que o vento segura o corpo, quanto dá para guiar, cara]
const CAIR := [["p/sky", 58.0, 1.6, ""], ["p/q_cruza", 74.0, 1.0, "focus"], ["p/q_relaxa", 44.0, 1.0, "smile"], ["p/q_mergulho", 125.0, 3.2, "effort"], ["p/q_senta", 40.0, 1.0, "gone"], ["p/q_estrela", 48.0, 0.8, "happy"], ["p/q_mortal", 70.0, 1.2, "happy"], ["p/q_soneca", 46.0, 0.5, "gone"], ["p/q_trono", 52.0, 1.0, ""], ["p/q_piao", 90.0, 1.4, "effort"]]
var cai := 0                 # jeito de cair desta vez
const SOLTA := 3.0           # segundos só caindo, em pé, antes de se ajeitar na pose
var emendou := false         # já passou pela emenda desta queda
var cai_t := 0.0             # há quanto tempo está caindo
# cai normal, faz a emenda daquela queda (cada uma tem a sua: de frente, de costas, de lado) e só então entra na pose
func _poe_queda() -> void:
	if cai_t < SOLTA:
		play("p/q_solta", 1.0, false, 0.30)
		return
	if not emendou:
		var e: String = "p/q_e_" + String(CAIR[cai][0]).trim_prefix("p/").trim_prefix("q_")
		if anim.assigned_animation == e and (not anim.is_playing() or anim.current_animation_position > anim.current_animation_length - 0.03):
			emendou = true
		else:
			play(e, 1.0, false, 0.24)
			return
	play(CAIR[cai][0], 1.0, false, 0.10 if String(anim.assigned_animation).begins_with("p/q_e_") else 0.45)


func _sorteia_queda() -> void:
	var k := int(look.get("queda", 0))
	cai = k if k < CAIR.size() else randi() % CAIR.size()
	cai_t = 0.0
	emendou = false


# coragem paga: quanto mais perto do chão ele retoma o voo, mais ki ganha
func _rasante() -> void:
	var a := altitude()
	if not falling or cai_t < 2.5 or a > 60.0 or velocity.y > -30.0:
		return
	var main = get_parent()
	ki = minf(max_ki, ki + max_ki * lerpf(0.60, 0.15, clampf(a / 60.0, 0.0, 1.0)))
	main._msg("RASANTE! Voo aberto a %d m do chão" % maxi(1, int(a)), 2.0)
	main.fx.shake(0.4)


func queda_livre() -> void:
	if dead or action in ["hurt", "beam", "leap"]:
		return
	var main = get_parent()
	if not falling:
		toggle_fly()
		if not falling:
			return
	else:
		cai = (cai + 1) % CAIR.size()
		main.fx.sound("dodge", 1.2, -9.0)
	main._msg(Look.QUEDAS[cai], 1.1)


# EMBALO: velocidade é uma coisa que ele tem, não um botão. A queda vira voo sem perder nada; descer dá velocidade,
# subir gasta, e soltar o direcional plana. Quem quer parar puxa o direcional para trás.
var embalo := 0.0
var volta_t := 9.0           # tempo desde que retomou o voo
var rumo_h := Vector3.FORWARD      # para onde ele vai no plano: vale mesmo caindo reto
var vel_b := Basis.IDENTITY        # corpo deitado na velocidade
var banco := 0.0             # quanto deita na curva
var kick := 0.0              # tranco bom: abre a câmera e o corpo sente
func _retoma() -> void:
	var main = get_parent()
	falling = false
	flying = true
	pulando = false
	embalo = clampf(velocity.length(), 22.0, 95.0)
	volta_t = 0.0
	kick = 1.0
	# sem dedo no direcional, ele sai para onde a câmera olha
	var h: Vector3 = -main.camera.global_transform.basis.z
	if main.joy_vec.length() > 0.2:
		var c: Basis = main.camera.global_transform.basis
		h = c.z * main.joy_vec.y + c.x * main.joy_vec.x
	elif Vector2(velocity.x, velocity.z).length() > 9.0:
		h = velocity
	h.y = 0.0
	rumo_h = h.normalized() if h.length() > 0.05 else Vector3.FORWARD
	play("p/retoma", 1.0, true, 0.20)
	main.fx.ring(global_position + Vector3(0, 0.4, 0), Color(1, 1, 1, 0.55), 4.0, 0.5)
	main.fx.sound("pano", 0.8, 1.0)
	main.fx.sound("whoosh", 0.6, -3.0)
	main.ajustes.buzz(25)


func toggle_fly() -> void:
	if dead or action in ["hurt", "beam", "leap"]:
		return
	if flying:
		# desliga o voo e cai de verdade, levando o embalo que tinha
		flying = false
		turbo = 0.0
		if altitude() > 3.0:
			falling = true
			_sorteia_queda()
			velocity.y = minf(velocity.y, -7.0)
			get_parent().fx.sound("dodge", 0.6, -3.0)
	elif falling or altitude() > 3.0:
		# no meio da queda: retoma o voo freando no ar
		_rasante()
		_retoma()
	elif Vector2(velocity.x, velocity.z).length() > 4.8 and gravity_mult < 1.05 and race != "Rochoso":
		# correndo: salta para a frente, encolhe no ar e dispara, sem quebrar o chão
		start_action("leap", 1.3)
		wooshed = false
		leap_dir = Vector3(velocity.x, 0, velocity.z).normalized()
		play("p/leap", 1.0, true, 0.10)
		get_parent().fx.sound("dodge", 0.8, -2.0)
		get_parent().fx.dust(global_position, 4, 1.2)
	else:
		start_action("takeoff", {"Humano": 0.74, "Ferino": 0.72, "Rochoso": 1.05, "Cristalino": 0.80, "Abissal": 0.78, "Astral": 0.95, "Autômato": 0.82}.get(race, 0.5))
		if na_espada():
			_ganha_espada()
		play({"Ferino": "p/fer_salta", "Rochoso": "p/roc_monta"}.get(race, "p/%s_sobe" % PREF[race] if PREF.has(race) else "p/takeoff"), 1.0, true, 0.08)


var raiva = preload("res://scripts/raiva.gd").new(self)
# A GARGANTA DO HERÓI: o grito 5, que o João escolheu. Toca enquanto a boca está aberta e para quando ela fecha.
# É voz de homem; a heroína fica com os gritos curtos dela
var goela: AudioStreamPlayer
var goelas: Array[AudioStreamPlayer] = []
var grito_n := ""
func garganta() -> bool:
	return int(look.get("sex", 0)) == 0


func grita(n: String, db := 0.0) -> void:
	var antes := goela if grito_n != "" else null
	# são duas gargantas em revezamento: a voz nova entra por cima e a velha sai por baixo, sem emenda
	for i in range(goelas.size(), 2):
		var a := AudioStreamPlayer.new()
		a.bus = "Voz"
		add_child(a)
		a.finished.connect(func():
			if goela == a:
				grito_n = "")
		goelas.append(a)
	goela = goelas[1] if goela == goelas[0] else goelas[0]
	if antes:
		_some(antes, 0.08, 1.0)
	if goela.has_meta("tw"):
		(goela.get_meta("tw") as Tween).kill()
	goela.stream = get_parent().fx._tomada(n)
	goela.volume_db = db
	goela.pitch_scale = 1.0
	goela.play()
	grito_n = n


# interrompido no meio: a nota cai e a força acaba junto. Nunca um corte
func cala_grito(tempo := 0.45) -> void:
	if grito_n == "":
		return
	grito_n = ""
	_some(goela, tempo, 0.66)


func _some(a: AudioStreamPlayer, tempo: float, nota: float) -> void:
	var tw := create_tween()
	a.set_meta("tw", tw)
	tw.tween_property(a, "volume_db", -46.0, tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(a, "pitch_scale", nota, tempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(a.stop)


var formas = preload("res://scripts/formas.gd").new(self)
var poderes = preload("res://scripts/poderes.gd").new(self)
func on_button(key: String) -> void:
	var main = get_parent()
	if main.dentro != null and main.dentro.botao(key):
		return
	if key == "atk" and raiva.tenta():
		return
	if key == "ki" and coil():
		return
	if dead or not main.started or main.clash:
		return
	if gym != "":
		main.treino.did(key)
		return
	if key in ["dodge", "tp"] and _troca_sumico():
		return
	if armado and action == "atk" and key in ["pes", "est"]:
		ramo = key
		return
	if key in ["atk", "blast", "beam"] and action == "atk" and did_hit and t < hit_at + 0.45:
		# depois que o golpe encostou, o corpo está livre para emendar em ki
		if key == "blast" and ki >= 8.0 or key == "beam" and ki >= poderes.custo() and combo >= 1:
			action = ""
	elif action in ["hurt", "appear", "vanish", "dodge", "brake", "land"] or action == "atk" and key in ["blast", "beam"]:
		if key in ["atk", "dodge", "tp", "beam", "blast", "pes", "est"] and not (action == "dodge" and key == "dodge"):
			_guarda_botao(key)
	match key:
		"atk":
			hold_t = 0.0
			var alvo := _target(7.0)
			if alvo and alvo.partido() and action in ["", "atk", "appear", "dodge"]:
				_misericordia(alvo)
				return
			var fly_foe := _target(45.0)
			if fly_foe and fly_foe.state == "launched" and fly_foe.t < 1.3 and action in ["", "atk", "pursue"] and (action != "pursue" or did_hit) and pursuits < (3 if form > 0 else 2) and ki >= 8.0:
				# perseguição: some e aparece na frente de quem você arremessou
				ki -= 8.0
				pursuits += 1
				# no ar ele também reage: quanto mais longa a perseguição, maior a chance de recuperar
				if fly_foe.tech(pursuits):
					main.fx.sound("teleport", 0.9)
					return
				invul = 0.7
				main.fx.ghost(self, aura_color, 0.3)
				main.fx.ink(global_position, aura_color)
				show_body(false)
				if action != "pursue":
					pers_voava = flying
				start_action("pursue", 1.0)
				wooshed = false
				main.fx.sound("teleport")
				return
			if action == "atk":
				queued = true
			elif not busy() and stamina >= 7.0:
				var e := _target(30.0)
				if _correndo_com_ela() and (e == null or global_position.distance_to(e.global_position) > 2.2) and (e == null or not main.locked or global_position.distance_to(e.global_position) < 8.5):
					# a lâmina já vinha atrás do quadril: o corte sai dali, sem parar de correr
					_start_hit(0, ["lam_rp" if peso() else "lam_r"] + Estilos.nomes(Estilos.SEQ[lam_letra()][0]).slice(1))
				elif e and main.locked and global_position.distance_to(e.global_position) > 3.2 and ki >= 6.0:
					# investida até o inimigo travado
					ki -= 6.0
					start_action("dash", 1.2)
					play(air_name(true), 1.0, true, 0.1)
					main.fx.sound("teleport", 0.6, -4.0)
					main.fx.ring(global_position + Vector3(0, 1, 0), aura_color, 2.0)
				else:
					_start_hit(0)
		"blast":
			if quer_espada() and _corte_ki():
				return
			_rajada()
		"forma":
			formas.botao()
		"beam":
			if main.progress.poder != "onda":
				poderes.solta()
			elif not busy() and ki >= 35.0:
				ki -= 35.0
				start_action("beam", 1.9)
				play("p/beam_charge", 0.85, true, 0.12)
				main.fx.sound("beamcharge")
				preload("res://scripts/carga.gd").nova(self, aura_color, 0.55)
				main.fx.voice("voz_onda", tone)
				if is_instance_valid(main.enemy):
					face(main.enemy.global_position - global_position)
					main.enemy.on_player_beam()
		"tp":
			_teleport()
		"dodge":
			_dodge()
		"pes":
			_pesado()
		"est":
			if not busy() and quer_espada() and stamina >= 7.0:
				_embala()
				_start_hit(0, ["lam_" + String(Estilos.ESTOCA[lam_letra()])])


# ---- botões da espada
func _embala() -> void:
	chegou_v = clampf(Vector2(velocity.x, velocity.z).length(), 0.0, 13.0)


func _correndo_com_ela() -> bool:
	_embala()
	return quer_espada() and grounded and not flying and chegou_v > 5.2 and get_parent().joy_vec.length() > 0.5


# pesado: racha de cima; no ar, mergulha; segurado, guarda a lâmina no quadril e espera
func _pesado() -> void:
	var main = get_parent()
	if busy() or not quer_espada() or stamina < 8.0 or main.clash:
		return
	_embala()
	if not grounded and altitude() > 1.6 and altitude() < 60.0:
		armado = true
		arm_t = 0.0
		stamina = maxf(0.0, stamina - 16.0)
		flying = false
		falling = false
		start_action("mergulho", 6.0)
		wooshed = false
		play("p/lam_mergulha", 1.0, true, 0.06)
		main.fx.voice("voz_golpe3", tone)
		return
	_start_hit(0, ["lam_%s%d" % [lam_letra(), 3 if lam_letra() == "n" else 4]])


# O PODER (Pesado segurado e solto): cada espada tem o seu, ver `poder.gd`
var iai_foe = null
func _iai_solta() -> void:
	var main = get_parent()
	var l := lam_letra()
	ki -= 20.0
	stamina = maxf(0.0, stamina - 16.0)
	start_action("iai", float(Poses.times["lam_%sx" % l][3]))
	wooshed = false
	iai_foe = _target(14.0)
	var fr := -global_transform.basis.z
	if iai_foe:
		var to: Vector3 = iai_foe.global_position - global_position
		to.y = 0.0
		if to.length() > 0.05:
			face(to)
		fr = to + to.normalized().cross(Vector3.UP) * 0.75 + to.normalized() * 2.6
	else:
		fr *= 7.5
	# só a Folha passa pelo outro; as outras fazem a coisa ir até ele
	dodge_dir = fr / 0.15 if l == "f" else Vector3.ZERO
	invul = maxf(invul, 1.3)
	play("p/lam_%sx" % l, 1.0, true, 0.03)
	main.fx.voice("voz_impeto", tone, 1.0)
	main.fx.sound("lam_corte", {"b": 0.6, "s": 0.8, "m": 0.8, "f": 1.4, "g": 1.35}.get(l, 1.0), 2.0)
	if l == "f":
		main.fx.sound("teleport", 1.3, -4.0)
		main.fx.ghost(self, _cor_lam(), 0.35)
	if grounded:
		main.fx.dust(global_position, 7, 1.4)


const PRENDE := {"v": 1.15, "g": 1.05, "f": 1.12, "s": 1.05}      # quanto tempo o outro fica sem sair do lugar
const FORCA_PODER := {"v": 7.0, "g": 7.4, "f": 7.0, "m": 6.8, "s": 7.6, "b": 8.6, "q": 6.4}
func _poder() -> void:
	var l := lam_letra()
	var alv = iai_foe
	if is_instance_valid(alv) and PRENDE.has(l):
		alv.freeze(PRENDE[l], 0.010, -global_transform.basis.z)
	Poder.solta(self, alv, l, _cor_lam(), func(f: float):
		if is_instance_valid(alv) and not alv.dead and is_inside_tree():
			alv.hold = 0.0
			alv.anim.speed_scale = 1.0
			get_parent().golpe_conta(true, true)
			alv.take_damage(dmg * float(FORCA_PODER[l]) * f * power() * float(lamina()["dano"]), true, "", blow_on(alv, "lam_%s4" % l, 1.5)))


# as que pesam no braço: a Nanquim e a Bigorna
func peso() -> bool:
	return lam_letra() in ["n", "b"]


func _cor_lam() -> Color:
	return preload("res://scripts/prancha.gd").tinta(lamina()["luz"])


# o golpe forte deixa um pedaço do poder dela: no outro, ou no ar onde a lâmina parou
func _marca(alvo) -> void:
	var k: float = model.scale.y
	var fr := -global_transform.basis.z
	var onde: Vector3 = alvo.global_position + Vector3(0, 1.10, 0) * alvo.model.scale.y if alvo else global_position + fr * 1.7 * k + Vector3(0, 0.95, 0) * k
	Poder.marca(get_parent(), onde, fr, lam_letra(), _cor_lam(), k * (1.0 if alvo else 0.8))


# postura quebrada: um golpe só, com a câmera e o tempo do lado dele
func _misericordia(e) -> void:
	var main = get_parent()
	buf = ""
	queued = false
	global_position = e.global_position + (global_position - e.global_position).normalized() * 1.25
	face(e.global_position - global_position)
	if quer_espada():
		armado = true
	chain = ["lam_n3"] if armado and lam_letra() == "n" else [(Estilos.nomes(Estilos.FIM[lam_letra()]) if armado else ["palm", "upper", "hammer", "spin"])[randi() % 4] if _fim_dir() == "" else _fim_dir()]
	_start_hit(0)
	chain = [chain[0]] if chain.size() == 1 else [chain[-1]]
	combo = 0
	fim_k = 3.4
	invul = 1.2
	e.segura_partido()
	main.ko_t = 1.15
	main.ko_e = e
	main.fx.slowmo(0.45, 0.35)
	main.fx.sound("kistart", 0.7, 0.0)
	main.fx.voice("voz_impeto", tone, 2.0)


# esquiva: lado do direcional; no meio dela nenhum golpe acerta
func _dodge() -> void:
	if stamina < dodge_cost or action in ["hurt", "beam", "dodge", "takeoff", "leap"]:
		return
	# quem ataca se compromete: a esquiva espera o golpe terminar o contato
	if action == "atk" and t > arm_at * 0.45 and not did_hit:
		stored = "dodge"
		return
	stored = ""
	var main = get_parent()
	stamina -= dodge_cost
	main.treino.did("dodge")
	var h: Vector3 = main.move_dir()
	h.y = 0.0
	if h.length() < 0.2:
		h = global_transform.basis.z  # sem direção: pula para trás
	dodge_dir = h.normalized()
	invul = maxf(invul, 0.36)
	start_action("dodge", 0.48)
	main.fx.sound("dodge")
	if not flying:
		main.fx.dust(global_position, 5, 1.0)
	var lv := global_transform.basis.inverse() * dodge_dir
	if flying or absf(lv.x) > absf(lv.z) * 0.9 or lv.z > 0.0:
		if lv.z > absf(lv.x):
			play("p/dodge_l" if randf() < 0.5 else "p/dodge_r", 1.0, true, 0.04)
		else:
			play("p/dodge_r" if lv.x > 0.0 else "p/dodge_l", 1.0, true, 0.04)
	else:
		face(dodge_dir)
		play("Roll", anim.get_animation("Roll").length / 0.55, true, 0.05)


# some com um gesto seco e reaparece atrás do inimigo (ou alguns metros à frente)
func _teleport() -> void:
	if ki < 15.0 or tp_cd > 0.0 or action in ["hurt", "beam", "vanish"]:
		return
	ki -= 15.0
	tp_cd = 1.0
	invul = 0.6
	start_action("vanish", 0.17)
	play("p/vanish", 1.0, true, 0.03)
	get_parent().fx.sound("teleport")


func _reappear() -> void:
	var fx = get_parent().fx
	fx.ghost(self, aura_color, 0.3)
	fx.ink(global_position, aura_color)
	var e := _target(22.0)
	if e:
		global_position = e.global_position + e.global_transform.basis.z * 1.5
		face(e.global_position - global_position)
		if e.altitude() > 1.0:
			flying = true
	else:
		global_position -= global_transform.basis.z * 7.0
	fx.ink(global_position, aura_color)
	fx.ring(global_position + Vector3(0, 0.2, 0), aura_color, 1.8, 0.25)
	start_action("appear", 0.14)
	play("p/appear", 1.0, true, 0.0)


func take_hit(amount: float, from: Vector3, unblockable: bool, blow := {}) -> void:
	var main = get_parent()
	if action == "quase":
		return
	if action == "dodge" and t < 0.24 and not dead and not main.clash and is_instance_valid(main.enemy) and _quase(from):
		return
	if action == "dodge" and t < 0.24 and not dead and not main.clash and is_instance_valid(main.enemy):
		# desvio no último instante: aparece nas costas e o golpe seguinte é seu
		var foe = main.enemy
		main.fx.ghost(self, aura_color, 0.45)
		main.fx.ink(global_position, aura_color)
		global_position = foe.global_position + foe.global_transform.basis.z * 1.4
		face(foe.global_position - global_position)
		invul = 0.8
		ki = minf(max_ki, ki + 12.0)
		start_action("appear", 0.14)
		play("p/appear", 1.0, true, 0.0)
		foe.open_up()
		main.fx.sound("teleport", 1.15)
		main.fx.slowmo(0.3, 0.45)
		main._msg("DESVIO PERFEITO", 1.0)
		return
	if dead or invul > 0.0 or main.clash:
		return
	var to := from - global_position
	to.y = 0.0
	to = to.normalized()
	if main.btn["blk"] and blk_t < (0.20 if blk_gap > 0.45 else 0.07) and not busy() and (-global_transform.basis.z).dot(to) > -0.2 and to.length() > 0.1:
		_apara(from, blow)
		return
	if main.dentro != null and main.dentro.on and main.dentro.apara(from, amount):
		return
	amount *= armor * formas.casca()
	some_n = 0
	main.golpes_zera()
	if main.btn["blk"] and not busy() and stamina > 0.0 and (-global_transform.basis.z).dot(to) > 0.0:
		stamina = maxf(0.0, stamina - amount * 1.6)
		hp -= amount * (0.6 if unblockable else 0.12)
		push = -to * (12.0 if amount >= 15.0 or unblockable else 5.0)      # segura, mas o pé escorrega
		if blow.is_empty():
			blow = plain_blow(from, 0.8)
		main.fx.flash(blow["at"], Color(0.5, 0.8, 1.0), 1.2)
		main.fx.impact(blow["at"], false, blow["dir"])
		main.fx.sound("block")
		blow["region"] = "guard"
		knock(blow)
		freeze(0.06, 0.018, blow["dir"])
		if is_instance_valid(main.enemy):
			main.enemy.freeze(0.06)
		return
	hp -= amount
	cortes = clampf(maxf(cortes, 3.0 - 4.0 * hp / max_hp), 0.0, 3.0)
	invul = 0.35
	raiva.leva(amount)
	main.ajustes.buzz(60 if amount >= 15.0 else 25)
	var heavy := amount >= 15.0 or unblockable
	if heavy:
		main.boss_landed()
	if blow.is_empty():
		blow = plain_blow(from, 1.4 if heavy else 0.8)
	main.fx.impact(blow["at"], heavy, blow["dir"])
	main.fx.sound("heavy" if heavy else "hit")
	main.fx.shake(0.3 if heavy else 0.12)
	main.fx.voice("voz_dor2" if heavy else "voz_dor1", tone, -2.0)
	push = -to * (13.0 if heavy else 4.0)
	if action == "ferve":
		return       # a pancada que o fez ferver não o derruba
	var no_ar: bool = flying or altitude() > 1.2
	start_action("hurt", (0.7 if no_ar else 1.05) if heavy else 0.36)
	if heavy and no_ar:
		play("p/dobrado", 1.0, true, 0.03)       # no ar não tem chão para deitar: o corpo dobra e freia
	elif heavy:
		play("Hit_Knockback", 1.1, true, 0.03)
	else:
		play_hurt(blow)
	knock(blow)
	freeze(0.15 if heavy else 0.08, 0.05 if heavy else 0.03, blow["dir"])
	if blow["n"] != "" and is_instance_valid(main.enemy):
		main.enemy.freeze(0.15 if heavy else 0.08)
	show_body(true)


func revive() -> void:
	hp = max_hp
	cortes = 0.0
	ki = max_ki
	stamina = max_stamina
	velocity = Vector3.ZERO
	push = Vector3.ZERO
	flying = false
	dead = false
	action = ""
	idle_t = 0.0
	formas.zera()
	set_form(0)
	hair_glow(Color(0, 0, 0, 0))
	face_mat.set_shader_parameter("eye_style", float(look.get("eyes", 0)))
	play("Idle_Loop", 1.0, true)


# rajada de ki: aponta o braço e solta a esfera sem interromper o que as pernas estão fazendo
# COMBO DE RAJADAS: tocar sem parar troca de mão cada vez mais depressa, o leque abre, e a última sai das duas mãos
const RAJ_FIM := 15
var raj_n := 0
var raj_fim_t := 9.0
func _raj_gap() -> float:
	return (maxf(0.17 - 0.011 * raj_n, 0.075) if cast_t < 0.55 else 0.17) * (0.75 if raiva.on() else 1.0) if raj_fim_t > 0.95 else 9.0


func _rajada() -> void:
	var main = get_parent()
	# sai só do braço: andar, correr, pular e voar continuam
	if action in ["", "brake", "land"] and cast_t > _raj_gap() and ki >= _raj_custo():
		raj_n = raj_n + 1 if cast_t < 0.55 else 1
		if raj_n > RAJ_FIM:
			_raj_final()
			return
		ki -= _raj_custo()
		cast_ritmo = lerpf(1.0, 2.3, clampf((raj_n - 1) / 8.0, 0.0, 1.0)) * (1.25 if raiva.on() else 1.0)
		main.treino.did("blast")
		cast_side = "l" if cast_side == "r" else "r"
		cast_t = 0.0
		cast_shot = false
		rest_pick = ""
		idle_t = 0.0
		if anim.assigned_animation in rests:
			play("p/hover" if flying else "p/calm", 1.0, false, 0.12)


func _raj_custo() -> float:
	return 8.0 if raj_n < 1 or cast_t > 0.55 else maxf(8.0 - 0.45 * raj_n, 3.6)


func _raj_final() -> void:
	var main = get_parent()
	raj_n = 0
	raj_fim_t = 0.0
	ki = maxf(0.0, ki - 6.0)
	cast_t = 0.0
	cast_shot = true
	cast_ritmo = 1.0
	cast_duas = true
	main.fx.sound("kistart", 1.3, 0.0)


# a última: junta por um instante e cospe, e o coice empurra o corpo para trás
func _raj_solta(foe) -> void:
	var main = get_parent()
	var a := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_l")).origin
	var b := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")).origin
	var at := (a + b) * 0.5 + cast_dir * 0.45
	main.spawn_blast(at, cast_dir, dmg * 2.6 * power(), true, 2.6, raiva.on())
	main.fx.sound("sonic", 1.1, -1.0)
	main.fx.sound("blast", 0.65, 3.0)
	main.fx.voice("voz_golpe3", tone, 1.0)
	main.fx.shake(0.45)
	main.fx.ring_facing(at, cast_dir, Color(1, 1, 1, 0.9), 3.4)
	main.ajustes.buzz(50)
	push -= cast_dir * Vector3(1, 0, 1) * 7.0
	if grounded:
		main.fx.dust(global_position, 6, 1.8)


func _cast(delta: float) -> void:
	raj_fim_t += delta
	if raj_fim_t >= 0.16 and raj_fim_t - delta < 0.16:
		_raj_solta(_target(70.0))
	if cast_t > 0.55:
		cast_duas = false
	if main_segura_raj() and (cast_shot or cast_t > 0.55) and not get_parent().talking:
		_rajada()          # segurar o botão também serve
	cast_t += delta
	if cast_t > 0.6:
		return
	var main = get_parent()
	var foe := _target(70.0)
	var from := global_position + Vector3(0, 1.35, 0)
	var c: Basis = main.camera.global_transform.basis
	cast_dir = (foe.global_position + Vector3(0, 1.1, 0) - from).normalized() if foe else (-c.z if flying else (-global_transform.basis.z))
	if foe and main.joy_vec.length() < 0.15 and not flying and action == "":
		turn(foe.global_position - global_position, delta)
	if not cast_shot and cast_t >= 0.10 / cast_ritmo:
		cast_shot = true
		var hand: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + cast_side)).origin
		# sai um pouco aberta para o lado da mão e faz a curva até o alvo
		var abre := 0.22 + 0.060 * minf(raj_n, 14.0)
		var leque := Vector3(0, 0.06 + 0.035 * minf(raj_n, 14.0) * sin(raj_n * 2.4), 0)
		var lado := -1.0 if cast_side == "l" else 1.0
		var out := (cast_dir + global_transform.basis.x * lado * abre * randf_range(0.7, 1.1) + leque).normalized() if foe else (cast_dir + global_transform.basis.x * lado * 0.012 * raj_n * randf_range(0.2, 1.0) + leque * 0.15).normalized()
		main.spawn_blast(hand + cast_dir * 0.25, out, dmg * maxf(0.6 - 0.014 * raj_n, 0.42) * power(), true, 1.0, raiva.on())
		main.fx.sound("blast", 1.15 + 0.028 * raj_n, -1.5)


# ---- espada na mão
var arm_t := 0.0            # há quanto tempo ela não é usada
var recusa_t := 0.0
func lamina() -> Dictionary:
	return preload("res://scripts/espadas.gd").de(get_parent().progress.espada)


# cada espada deixa a sua marca no golpe
func _lamina_bate(alvo, n: String) -> float:
	var main = get_parent()
	var at: Vector3 = alvo.global_position + Vector3(0, 1.1, 0)
	var fim: bool = combo == chain.size() - 1
	match main.progress.espada:
		"geada":
			main.fx.lascas(at, 8 if fim else 3, Color(0.78, 0.94, 1.0))
		"brasa":
			# brasa solta: pedaços acesos e um risco de fogo, nada de bola
			main.fx.lascas(at, 12 if fim else 4, Color(1.0, 0.46, 0.10))
			main.fx.fio(at, -global_transform.basis.z + Vector3.UP * 0.4, Color(1.0, 0.45, 0.12), 2.6 if fim else 1.5)
		"sino":
			main.fx.sound("sino", 1.6 if n != "lam_5" else 1.1, -13.0 if not fim else -6.0)
		"bigorna":
			if fim:
				main.fx.shake(0.45)
				main.fx.sound("pedrao", 0.9, -5.0)
		"mare":
			main.fx.dust(at, 3, 1.2, Color(0.85, 0.95, 1.0, 0.6))
	return float(lamina()["dano"])


func tem_espada() -> bool:
	return race == "Humano" or not get_parent().progress.espadas.is_empty() or get_parent().espadas != null and get_parent().espadas.emprestada


func pesada() -> bool:
	return lamina().get("pesada", false)


# GOLPE CARREGADO (só a Nanquim): segurou o PESADO. O botão de atacar nunca carrega: tocar é cortar
func _carrega() -> void:
	start_action("nq_carga", 9.0)
	stored = ""
	play("p/lam_ncarga", 1.0, true, 0.16)
	get_parent().fx.sound("lam_saca", 0.55, 1.0)


func _nq_solta() -> void:
	var main = get_parent()
	ki -= 35.0
	stamina = maxf(0.0, stamina - 22.0)
	start_action("nq_solta", 2.35)
	invul = maxf(invul, 1.9)
	wooshed = false
	play("p/lam_nsolta", 1.0, true, 0.03)
	main.fx.voice("voz_impeto", tone, 1.0)


func _nq_risco() -> void:
	var main = get_parent()
	var foe = _target(16.0)
	var fr := -global_transform.basis.z
	var tem: bool = foe != null and fr.dot((foe.global_position - global_position).normalized()) > 0.25
	var c: Vector3 = foe.global_position + Vector3(0, 1.1, 0) if tem else global_position + Vector3(0, 1.4, 0) + fr * 5.0
	if tem:
		# foi cortado e ainda não sentiu
		foe.freeze(1.72, 0.012, fr)
	# a página rasga de ponta a ponta. Quando a bainha fecha, o papel volta e o mundo sente o corte
	var olha: Vector3 = main.camera.global_position - c
	var lado: Vector3 = main.camera.global_transform.basis.x
	lado.y = 0.0
	var pg = Pagina.nova(main, c + olha.normalized() * 0.7, lado.normalized() * 0.94 + Vector3.UP * 0.34, olha, 4.2, 0.95, _cor_lam(), 1.60, 0.12)
	main.fx.sound("gr_abre", 1.1, 2.0)
	main.fx.sound("pano", 0.6, 3.0)
	main.fx.shake(0.35)
	get_tree().create_timer(1.66).timeout.connect(func():
		if not is_inside_tree():
			return
		if is_instance_valid(pg):
			pg.fecha()
		main.fx.sound("lam_toque", 1.35, 1.0)
		main.fx.sound("pedrao", 0.8, 2.0)
		main.fx.shake(0.95)
		main.ajustes.buzz(90)
		main.soco_fov(9.0)
		main.fx.ink(c, Color(0.03, 0.03, 0.04))
		if grounded:
			main.fx.smash_ground(Vector3(c.x, main.world.ground(c.x, c.z), c.z) if main.masmorra == null else c - Vector3(0, 1.1, 0), 1.5)
		if tem and is_instance_valid(foe) and not foe.dead:
			foe.hold = 0.0
			foe.anim.speed_scale = 1.0
			main.golpe_conta(true, true)
			foe.take_damage(dmg * 10.0 * power() * float(lamina()["dano"]), true, "", blow_on(foe, "lam_n3", 1.7)))


# carregou: a lâmina avisa com um pouco do que vem
func _marca_carga() -> void:
	if prancha:
		Poder.marca(get_parent(), prancha.global_transform * Vector3(0, 0, 0.55), Vector3.UP, lam_letra(), _cor_lam(), 0.42 * model.scale.y)


# a placa de vídeo monta cada pintura na primeira vez que ela aparece, e isso trava. Mostra uma de cada, do tamanho de um grão, quando ele puxa a espada
var aquecida := {}
func aquece_lamina() -> void:
	var l := lam_letra()
	if aquecida.has(l):
		return
	aquecida[l] = true
	var main = get_parent()
	Poder.aquece(main, main.camera.global_position - main.camera.global_transform.basis.z * 3.0, l)


func quer_espada() -> bool:
	return tem_espada() and get_parent().progress.n.get("lamina", 0) == 1 and not main_calmo()


func main_calmo() -> bool:
	var main = get_parent()
	return main.in_room and main.dentro == null or gym != "" or main.agua.swim


# botão: puxa ou guarda. No chão e parado ele faz o gesto inteiro; correndo, ela vem sozinha para a mão
func alterna_espada() -> void:
	var main = get_parent()
	if dead or not tem_espada() or main.clash or action in ["hurt", "beam", "takeoff"]:
		return
	var on: bool = main.progress.n.get("lamina", 0) != 1
	main.progress.n["lamina"] = 1 if on else 0
	main.progress.save()
	arm_t = 0.0
	armado = on and not main_calmo()
	main.fx.sound("lam_saca", 1.0 if on else 0.82, -2.0)
	if on and main.progress.n.get("esp_dica", 0) < 3:
		main.progress.n["esp_dica"] = int(main.progress.n.get("esp_dica", 0)) + 1
		main._msg("Pesado: racha. No ar, mergulha. Segure e solte: saque\nEstocada: fura a defesa. Correndo, Cortar passa pelo outro", 5.0)
	else:
		main._msg("Espada na mão" if on else "Punhos", 1.4)
	if not flying and not busy() and grounded and Vector2(velocity.x, velocity.z).length() < 1.5 and not main_calmo():
		start_action("saca", 0.44)
		play(lam_nome("saca" if on else "guarda"), 1.0, true, 0.08)
	else:
		_gesto_lamina("saca" if armado else "guarda")


# voando ou correndo, só os braços: a perna continua o que estava fazendo
var porte_fim := 0.0
func _gesto_lamina(n: String) -> void:
	if na_espada() and flying or busy():
		return            # o humano está em pé em cima dela
	if prancha == null:
		_ganha_espada()
	porta("")
	porta(lam_nome(n))
	porte_fim = 0.46 if n == "saca" else 0.40


func _porte_passo(delta: float) -> void:
	porte_fim = maxf(0.0, porte_fim - delta)
	if action != "" or dead or na_espada() and flying or get_parent().talking:
		porte_fim = 0.0
		porta("")
	elif porte_fim > 0.0:
		return
	elif armado and flying and get_parent().btn["blk"]:
		porta("p/lam_block")
	elif armado and flying and velocity.length() < 16.0 and gesto == "":
		porta(lam_nome("i"))
	elif armado and not flying:
		porta(_porte_chao())
	else:
		porta("")


# correr com espada não é correr com uma coisa na mão: ver `Poses._lamina_anda`
func _porte_chao() -> String:
	var main = get_parent()
	if main.btn["blk"] or main.agua.swim or falling or lua.fase > 0 or main.painel.andando():
		return ""
	var a := String(anim.assigned_animation)
	var p := peso()
	var q := "p/lam_p" if p else ("p/lam_f" if lam_letra() == "f" else "p/lam_")      # a pesada e a de duas lâminas têm o seu jeito de andar
	if not grounded and chao_t > 0.08:
		return q + "ar"
	if a in STRIDE:
		var v := Vector2(velocity.x, velocity.z).length()
		var foe := _target(9.0) if main.locked else null
		if foe and v < 4.6:
			return lam_nome("i")      # rodeando alguém: a guarda não se desfaz por causa do passo
		if a in ["c/anda", "c/calma", "p/side_l", "p/side_r", "p/back"]:
			return q + "anda"
		if a == "p/fuga":
			return q + "fuga"
		return q + "corre"
	if a == "p/calm" or a.begins_with("p/settle_") or a.begins_with("p/rest_"):
		return q + "anda"
	if a.begins_with("p/para_") or a.begins_with("p/settle_") or a.begins_with("p/rest_"):
		return lam_nome("i")
	return ""


# a ponta da pesada passa rente ao chão: onde encosta, risca
var risca_t := 0.0
func _ponta_no_chao(delta: float) -> void:
	risca_t -= delta
	if risca_t > 0.0 or not peso() or porte != "p/lam_pcorre" or prancha == null or porte_m < 1.0:
		return
	var main = get_parent()
	var ponta: Vector3 = prancha.global_transform * Vector3(0, 0, 0.70)
	var g: float = main.world.ground(ponta.x, ponta.z)
	if ponta.y - g < 0.20:
		risca_t = 0.10
		ponta.y = g + 0.04
		main.fx.dust(ponta, 1, 0.3)
		if randf() < 0.6:
			main.fx.lascas(ponta, 1, Color(1.0, 0.72, 0.35))
		if randf() < 0.35:
			main.fx.sound("lam_toque", 0.45 + randf() * 0.12, -20.0)


func _espada_passo(delta: float) -> void:
	var main = get_parent()
	_ponta_no_chao(delta)
	_porte_passo(delta)
	# ela só volta para a bainha quando ele manda (pedido do João), ou quando a mão precisa estar livre: conversa, menu, mapa
	var livre: bool = gesto != "" or main.talking or main.painel.andando() or main.map_open
	if armado and (livre or not quer_espada()):
		armado = false
		arm_t = 0.0
		_gesto_lamina("guarda")
		main.fx.sound("lam_saca", 0.82, -7.0)
	elif not armado and not livre and quer_espada() and action == "" and not dead:
		arm_t += delta
		if arm_t > 0.35:
			armado = true
			arm_t = 0.0
			_gesto_lamina("saca")
			main.fx.sound("lam_saca", 1.0, -4.0)


func _corte_ki() -> bool:
	var main = get_parent()
	if busy() and action != "atk" or ki < float(lamina()["ki"]) or main.clash:
		return false
	ki -= float(lamina()["ki"])
	armado = true
	arm_t = 0.0
	var n: String = "lam_3" if anim.assigned_animation != "p/lam_3" else "lam_1"
	var tm: Array = Poses.times[n]
	arm_at = tm[0] / 1.4
	hit_at = tm[1] / 1.4
	start_action("corte_ki", tm[2] / 1.4 + 0.16)
	wooshed = false
	cast_dir = -global_transform.basis.z
	if flying and not is_instance_valid(main.enemy):
		cast_dir = -main.camera.global_transform.basis.z
		face(cast_dir)
	main.treino.did("blast")
	play("p/" + n, 1.4, true, 0.05)
	return true


# a lâmina passa perto do chão: ele responde
func _risca_chao(n: String) -> void:
	var main = get_parent()
	if n in ["lam_6", "lam_n6"]:
		# estocada não faz arco: é uma linha só, da mão para a frente
		var d := -global_transform.basis.z
		main.fx.fio(global_position + Vector3(0, 1.25, 0) * model.scale.y + d * 1.9, d, _cor_lam(), 2.4)
		main.fx.ring_facing(global_position + Vector3(0, 1.25, 0) * model.scale.y + d * 2.2, d, _cor_lam().lightened(0.4), 1.6)
	if not grounded:
		return
	var fr := -global_transform.basis.z
	match n:
		"lam_n3":
			main.fx.smash_ground(global_position + fr * 1.7, 1.15)
			main.fx.shake(0.5)
			main.fx.sound("pedrao", 0.7, -2.0)
			main.ajustes.buzz(55)
		"lam_rp":
			main.fx.debris(global_position + fr * 1.2, 7, 1.0)
			main.fx.dust(global_position + fr * 1.0, 6, 1.4)
			main.fx.shake(0.35)
			main.fx.sound("pedrao", 1.0, -4.0)
			main.ajustes.buzz(40)
		"lam_r":
			main.fx.dust(global_position + fr * 0.6, 4, 1.2)
		"lam_n6":
			main.fx.shake(0.2)
		"lam_n1", "lam_n2":
			main.fx.dust(global_position + fr * 0.9, 3, 1.2)
			main.fx.shake(0.10)
		"lam_5":
			main.fx.smash_ground(global_position + fr * 1.5, 0.7)
			main.fx.shake(0.25)
			main.ajustes.buzz(30)
		"lam_4":
			for i in 5:
				var a := TAU * i / 5.0
				main.fx.dust(global_position + Vector3(cos(a), 0, sin(a)) * 1.2, 1, 0.8)
		"lam_3":
			main.fx.dust(global_position + fr * 0.8, 3, 1.0)


func _do_hit() -> void:
	did_hit = true
	marcou = false
	_acerta_golpe()
	if armado and chain[combo] in FORTES and not marcou:
		_marca(null)


var marcou := false
func _acerta_golpe() -> void:
	var main = get_parent()
	var target := _target(4.0)
	if target:
		var to: Vector3 = target.global_position - global_position
		var n: String = String(HITS[chain[combo]][0]).trim_prefix("p/")
		# só vale se o membro chega na pele
		if absf(to.y) < 1.6 and reaches(target, n) and (-global_transform.basis.z).dot(Vector3(to.x, 0, to.z).normalized()) > 0.2:
			main.golpe_conta(combo == chain.size() - 1, fim_k > 1.0)
			raiva.acertou()
			if armado and chain[combo] in FORTES:
				_marca(target)
				marcou = true
			target.take_damage(dmg * HITS[chain[combo]][3] * power() * fim_k * (_lamina_bate(target, n) if armado else 1.0), combo == chain.size() - 1, "", blow_on(target, n, clampf(float(HITS[chain[combo]][3]) / 2.4, 0.55, 1.6)))
			if form > 0:
				main.fx.fury(blow_on(target, n, 1.0)["at"], aura_color, form, combo == chain.size() - 1, grounded, global_position)
			if combo == chain.size() - 1 and not warned.has("pers"):
				warned["pers"] = true
				main._msg("Atacar de novo: PERSEGUIR!", 1.6)
			elif combo == 1 and not warned.has("fim") and main.wins > 1:
				warned["fim"] = true
				main._msg("Segure o direcional no 3º golpe:\nfrente empurra, trás joga para o alto, lado gira", 3.2)


func _update_action(delta: float) -> void:
	var main = get_parent()
	t += delta
	velocity = Vector3(0, velocity.y, 0)
	match action:
		"hurt":
			if dur > 1.0 and t > 0.58 and not did_hit:
				did_hit = true
				play("p/levanta", 1.35, true, 0.20)      # apoia o joelho e sobe, em vez de brotar de pé
		"quase":
			velocity = Vector3.ZERO
			if t >= dur:
				action = "dodge"
				t = 0.0
				quase_t = maxf(quase_t, Time.get_ticks_msec() + 9000.0)
				invul = 0.0
				if is_instance_valid(main.enemy):
					take_hit(0.0, main.enemy.global_position, false)
				else:
					action = ""
				return
		"vanish":
			velocity = Vector3.ZERO
			if t >= dur:
				_reappear()
				return
		"dodge":
			ghost_t -= delta
			if ghost_t <= 0.0:
				ghost_t = 0.09
				main.fx.ghost(self, aura_color, 0.22)
			velocity += dodge_dir * lerpf(13.0, 1.5, smoothstep(0.1, 1.0, t / dur)) * run
		"nq_carga":
			var fo := _target(18.0)
			if fo:
				turn(fo.global_position - global_position, delta)
			if t > 0.56 and anim.assigned_animation != "p/lam_nsegura":
				play("p/lam_nsegura", 1.0, true, 0.12)
			ghost_t -= delta
			if ghost_t <= 0.0:
				# a tinta escorre para dentro dela
				ghost_t = 0.13
				main.fx.sound("an_gota", 0.5 + minf(t, 1.6) * 0.25, -16.0)
				main.ajustes.buzz(8)
			main.fx.shake(0.02 + 0.05 * minf(t / 1.6, 1.0))
			if t > 0.58 and not (main.btn["atk"] or main.btn["pes"]) or t > 2.6:
				_nq_solta()
			return
		"iai_carga":
			var fi := _target(18.0)
			if fi:
				turn(fi.global_position - global_position, delta)
			if t > 0.46 and not wooshed:
				wooshed = true
				main.fx.sound("lam_toque", 1.5, -8.0)       # pronta: dá para ouvir
				_marca_carga()
				main.ajustes.buzz(16)
			if t > 0.46 and not main.btn["pes"] or t > 2.6:
				_iai_solta()
			return
		"iai":
			if t < 0.15 and dodge_dir != Vector3.ZERO:
				velocity = Vector3(dodge_dir.x, velocity.y, dodge_dir.z)
			elif not wooshed and t >= float(Poses.times["lam_%sx" % lam_letra()][1]):
				wooshed = true
				if grounded:
					main.fx.dust(global_position, 6, 1.2)
				_poder()
			if t > 0.95 and main.joy_vec.length() > 0.4 and lam_letra() != "f":
				action = ""      # a coisa já saiu: ele não precisa ficar parado olhando
				return
		"mergulho":
			var fm := _target(16.0)
			if t < 0.16:
				velocity = Vector3(0, 3.0, 0)
				if fm:
					face(fm.global_position - global_position)
			else:
				if not wooshed:
					wooshed = true
					main.fx.sound("lam_corte", 0.62, 3.0)
				var hv := -global_transform.basis.z * maxf(chegou_v * 0.6, 3.0)
				if fm:
					var tm2: Vector3 = fm.global_position - global_position
					tm2.y = 0.0
					hv = tm2.normalized() * clampf((tm2.length() - 1.25) * 9.0, 0.0, 16.0)
				velocity = Vector3(hv.x, -36.0, hv.z)
				if Engine.get_process_frames() % 2 == 0:
					main.fx.streak(global_position, velocity)
			if grounded and t > 0.16:
				start_action("crava", 0.86)
				play("p/lam_crava", 1.0, true, 0.03)
				var pc := global_position - global_transform.basis.z * 1.3
				main.fx.smash_ground(pc, 1.35 if pesada() else 1.0)
				main.fx.sound("pedrao", 0.85, 0.0)
				main.fx.shake(0.6)
				main.ajustes.buzz(60)
				_marca(null)
				var fc := _target(3.8)
				if fc:
					main.golpe_conta(true, false)
					fc.take_damage(dmg * (6.4 if pesada() else 5.0) * power() * _lamina_bate(fc, "lam_5"), true, "", blow_on(fc, "lam_5", 1.4))
			return
		"nq_solta":
			if t < 0.13:
				velocity += -global_transform.basis.z * 4.0
			elif not wooshed:
				wooshed = true
				_nq_risco()
		"atk":
			if combo == 0 and armado and main.btn["pes"] and t > hit_at * 0.74 and t < hit_at and fim_k == 1.0 and chain[0] in ["lam_n3", "lam_%s4" % lam_letra()]:
				# segurou o pesado: em vez de descer, ela volta para o quadril
				if lam_letra() == "n":
					if ki >= 35.0:
						_carrega()
						return
				elif ki >= 20.0:
					start_action("iai_carga", 9.0)
					wooshed = false
					stored = ""
					play("p/lam_%sc" % lam_letra(), 1.0, true, 0.20)
					main.fx.sound("lam_saca", 0.8, -1.0)
					return
			var c: Array = HITS[chain[combo]]
			var bs: Array = BUSCA.get(chain[combo], [3.4, 11.0]) if armado else [3.4, 11.0]
			var corrido: bool = chain[combo] in ["lam_r", "lam_rp"]
			# o passo sai junto com o golpe, não durante o preparo
			var near := _target(bs[0])
			if near and not did_hit:
				# o passo é do tamanho exato para o golpe chegar na pele
				# mira até armar; depois o golpe já saiu e não faz curva atrás de quem desviou
				if t < arm_at * 0.8:
					face(near.global_position - global_position)
				if t > arm_at * 0.45 or corrido:
					velocity += -global_transform.basis.z * clampf(strike_gap(near, chain[combo]) / maxf(hit_at - t, 0.05), -3.5, bs[1])
					if flying:
						velocity.y = (near.global_position.y - global_position.y) * 8.0
			elif corrido:
				# vem no chegou_v, passa, e a sola segura derrapando
				velocity += -global_transform.basis.z * maxf(chegou_v, 6.0) * (1.15 if t < hit_at else exp(-(t - hit_at) * 5.0) * (0.55 if foe_hit else 1.0))
				if t > hit_at and grounded:
					main.sulco.pisa(self, velocity)
			elif t > arm_at * 0.7 and t < hit_at:
				velocity += -global_transform.basis.z * float(c[4]) * 1.5
			if not wooshed and t >= arm_at:
				wooshed = true
				main.fx.sound("lam_corte" if armado else "whoosh", (1.12 if armado else 1.15) - combo * 0.07)
			if not did_hit and t >= hit_at:
				if armado:
					_risca_chao(chain[combo])
				if String(LIMB[chain[combo]][0]).begins_with("foot"):
					main.fx.slash(global_transform.translated(Vector3(0, 1.15, 0)), aura_color.lightened(0.45), 1.25, c[5])
				_do_hit()
			if did_hit and not solto and hold <= 0.0:
				solto = true
				anim.play(anim.assigned_animation, -1, volta)
			if did_hit and main.btn["blk"] and t > hit_at + 0.05 and fim_k == 1.0:
				# defender corta a volta do golpe
				action = ""
				return
			if stored == "dodge" and did_hit:
				_dodge()
				return
			if ramo != "" and t >= chain_at and not chain[combo] in FECHA and stamina >= 6.0:
				# o botão pesado e a estocada entram no meio da sequência e escolhem como ela termina
				var r: String = "lam_" + String(Estilos.ESTOCA[lam_letra()]) if ramo == "est" else "lam_%s%d" % [lam_letra(), mini(combo + 2, 3) if lam_letra() == "n" else (3 if combo == 0 else 4)]
				_start_hit(combo + 1, chain.slice(0, combo + 1) + [r])
				return
			if queued and t >= chain_at and combo < chain.size() - 1 and stamina >= 6.0:
				_start_hit(combo + 1)
		"saca":
			velocity = Vector3(0, velocity.y, 0)
		"corte_ki":
			# o ki sai pela lâmina: o corte continua andando depois que o braço para
			if not wooshed and t >= arm_at:
				wooshed = true
				main.fx.sound("lam_corte", 0.8, 2.0)
			if not did_hit and t >= hit_at:
				did_hit = true
				var at := global_position + Vector3(0, 1.05, 0) + cast_dir * 1.3
				main.spawn_blast(at, cast_dir, dmg * 2.4 * power(), true, 2.1)
				main.fx.sound("blast", 0.7, 1.0)
				main.ajustes.buzz(35)
				push -= cast_dir * Vector3(1, 0, 1) * 3.0
				_risca_chao("lam_3")
			if t < arm_at and is_instance_valid(main.enemy) and main.locked:
				face(main.enemy.global_position - global_position)
				cast_dir = (main.enemy.global_position - global_position).normalized()
		"furia":
			raiva.acao(delta)
			return
		"ferve":
			velocity = Vector3.ZERO
		"forma":
			formas.acao(delta)
			return
		"poder":
			poderes.acao(delta)
		"sem_ki":
			velocity = Vector3.ZERO if grounded else Vector3(0, velocity.y - 14.0 * delta, 0)
		"flurry":
			var e := _target(9.0)
			foe_hit = e
			if e:
				face(e.global_position - global_position)
				var gap: float = global_position.distance_to(e.global_position)
				velocity += -global_transform.basis.z * clampf((gap - 0.92) * 9.0, -2.0, 12.0)
				if flying:
					velocity.y = (e.global_position.y - global_position.y) * 6.0
			if t > 0.34 and anim.assigned_animation != "p/flurry":
				play("p/flurry", 1.0, true, 0.03)
			if t > 0.36 and flurry_n < int((t - 0.36) / FLURRY_GAP) + 1 and t < FLURRY_T:
				flurry_n += 1
				var sd := 1.0 if flurry_n % 2 == 0 else -1.0
				main.fx.sound("whoosh", 1.35, -6.0)
				main.fx.fist(global_transform * Vector3(0.16 * sd, 1.25 + randf_range(-0.22, 0.28), -0.75), -global_transform.basis.z, aura_color)
				if e and global_position.distance_to(e.global_position) < 2.8:
					main.golpe_conta(false, false)
					e.take_damage(dmg * 0.72 * power(), false, "", blow_on(e, "jab" if sd > 0.0 else "cross", 0.5))
			if t >= FLURRY_T:
				# fecha com um golpe só, pesado
				chain = ["palm"]
				_start_hit(0)
				return
		"pursue":
			velocity = Vector3.ZERO
			var e := _target(60.0)
			if e == null:
				action = ""
				return
			if t < 0.13:
				return
			if not wooshed:
				wooshed = true
				show_body(true)
				# surge no caminho de quem está voando
				var ahead: Vector3 = e.velocity * 0.30
				ahead.y = clampf(ahead.y, -2.0, 6.0)
				var spot: Vector3 = e.global_position + ahead
				var g: float = main.world.ground(spot.x, spot.z)
				spot.y = maxf(spot.y, g)
				var from: Vector3 = e.velocity
				from.y = 0.0
				global_position = spot + from.normalized() * 0.9
				global_position.y = maxf(global_position.y, main.world.ground(global_position.x, global_position.z))
				flying = global_position.y - g > 0.8 or pursuits > 1
				face(e.global_position - global_position if (e.global_position - global_position).length() > 0.3 else -from)
				main.fx.ink(global_position, aura_color)
				main.fx.sound("teleport", 1.1)
				play("p/upper" if pursuits % 2 == 1 else "p/hammer", 1.35, true, 0.0)
				foe_hit = e
			if e and not did_hit:
				# segura o alvo no ponto do golpe
				var at: Vector3 = global_position - global_transform.basis.z * (0.62 if pursuits % 2 == 1 else 1.05)
				e.global_position = e.global_position.lerp(at, 1.0 - exp(-14.0 * delta))
				e.velocity *= 0.9
			if not did_hit and t >= 0.13 + (Poses.times["upper" if pursuits % 2 == 1 else "hammer"][1]) / 1.35:
				did_hit = true
				main.fx.slash(global_transform.translated(Vector3(0, 1.15, 0)), aura_color.lightened(0.45), 1.7, 1.5)
				var last := pursuits >= (3 if form > 0 else 2)
				main.golpe_conta(true, last)
				if pursuits % 2 == 1:
					e.launch(Vector3(0, 15.0, 0) - global_transform.basis.z * 5.0, dmg * 1.3 * power(), blow_on(e, "upper", 1.4))
				else:
					e.launch(Vector3(0, -30.0, 0) - global_transform.basis.z * 9.0, dmg * 1.8 * power(), blow_on(e, "hammer", 1.6))
				main.fx.voice("voz_golpe3", tone)
				if last or pursuits % 2 == 0:
					main.fx.slowmo(0.35, 0.28)
			if did_hit and t >= 0.13 + (Poses.times["upper" if pursuits % 2 == 1 else "hammer"][2]) / 1.35 + 0.05:
				action = ""
				if flying and not pers_voava and pursuits % 2 == 0 and altitude() < 14.0:
					flying = false      # subiu só para bater: desce junto e pousa ao lado de quem caiu
					velocity.y = -6.0
				return
		"dash":
			var e := _target(60.0)
			if e == null:
				action = ""
				return
			var to: Vector3 = e.global_position - global_position
			face(to)
			velocity = to.normalized() * 34.0
			ghost_t -= delta
			if ghost_t <= 0.0:
				ghost_t = 0.07
				main.fx.ghost(self, aura_color, 0.25)
			if to.length() < 2.0:
				velocity = Vector3.ZERO
				if e.altitude() > 1.0:
					flying = true
				_start_hit(0)
				return
		"mola":
			lua.apoia(delta)
		"leap":
			face(leap_dir)
			flying = true
			if t < 0.42:
				velocity = leap_dir * 11.5 + Vector3(0, lerpf(17.0, 3.0, t / 0.42), 0)
			elif t < 1.10:
				# parado no ar, juntando força
				var k := (t - 0.42) / 0.68
				velocity = leap_dir * lerpf(6.0, 1.2, k) + Vector3(0, lerpf(1.2, -0.5, k), 0)
				if not wooshed:
					wooshed = true
					main.fx.sound("kistart", 1.2, -4.0)
				if Engine.get_process_frames() % 6 == 0:
					main.fx.shake(0.04 + 0.08 * k)
			else:
				if not did_hit:
					did_hit = true
					turbo = 0.72
					var up: Vector3 = -main.camera.global_transform.basis.z
					leap_go = (leap_dir + Vector3(0, clampf(up.y, 0.0, 0.8) + 0.30, 0)).normalized()
					main.fx.sound("sonic", 1.0, 0.0)
					main.fx.voice("voz_golpe3", tone)
					main.fx.ring_facing(global_position + Vector3(0, 1, 0), leap_go, Color(1, 1, 1, 0.85), 6.0)
					main.fx.ring_facing(global_position + Vector3(0, 1, 0) - leap_go * 1.4, leap_go, aura_color, 4.0)
					main.fx.shake(0.45)
				velocity = leap_go * lerpf(FLY_SPEED, main.TURBO_SPEED, 0.5) * swift
		"coil":
			var nose: Vector3 = -fly_b.z if jet else -global_transform.basis.z
			if t < 0.27:
				# encolhe e segura o embalo
				velocity = velocity.lerp(nose * minf(velocity.length(), 26.0), 1.0 - exp(-8.0 * delta))
				main.fx.shake(0.05 + 0.25 * t)
			else:
				if not did_hit:
					did_hit = true
					anim.seek(1.08, true)
					turbo = 1.0
					boost_k = 1.0
					boost_t = 0.01
					velocity = nose * maxf(velocity.length(), main.TURBO_SPEED * swift)
					main.fx.sound("sonic", 1.05, 0.0)
					main.fx.voice("voz_golpe3", tone)
					var c := global_position + Vector3(0, 1, 0)
					main.fx.ring_facing(c, nose, Color(1, 1, 1, 0.9), 7.0)
					main.fx.ring_facing(c - nose * 1.6, nose, aura_color, 4.5)
					main.fx.shake(0.55)
					main.ajustes.buzz(55)
				velocity = nose * lerpf(velocity.length(), main.TURBO_SPEED * swift * 1.5, 1.0 - exp(-5.0 * delta))
		"takeoff" when na_espada():
			# humano pula com a perna que tem; quem o segura lá em cima é a espada, que chega embaixo do pé
			if not did_hit and t >= 0.24:
				did_hit = true
				flying = true
				main.fx.dust(global_position, 7, 2.0)
				main.fx.sound("dodge", 0.9, -2.0)
			if did_hit:
				velocity.y = lerpf(17.0, 0.0, clampf((t - 0.24) / 0.34, 0.0, 1.0))
				if t >= 0.36 and anim.assigned_animation != "p/esp_monta":
					play("p/esp_monta", 1.0, true, 0.12)
		"takeoff" when race == "Ferino":
			# agacha, estica inteiro e a primeira patada já é no ar
			if not did_hit and t >= 0.22:
				did_hit = true
				flying = true
				main.fx.dust(global_position, 8, 2.2)
				main.fx.sound("dodge", 0.75, 0.0)
			if did_hit:
				var w := clampf((t - 0.22) / 0.42, 0.0, 1.0)
				velocity = Vector3(0, lerpf(19.0, 1.0, w), 0) - global_transform.basis.z * lerpf(7.0, 2.0, w)
		"takeoff" when race == "Rochoso":
			# o pé bate, o chão racha, e o pedaço solta com ele em cima
			velocity.x = 0.0
			velocity.z = 0.0
			if not did_hit and t >= 0.42:
				did_hit = true
				flying = true
				main.fx.smash_ground(global_position, 1.7)
				main.fx.sound("pedrao", 0.8, 0.0)
				main.fx.shake(0.5)
				main.ajustes.buzz(45)
			if did_hit:
				velocity.y = 8.5 * smoothstep(0.0, 0.22, t - 0.44) * (1.0 - 0.8 * smoothstep(0.75, 1.05, t))
		"takeoff" when PREF.has(race):
			var hora: float = {"Cristalino": 0.32, "Abissal": 0.24, "Astral": 0.34, "Autômato": 0.36}[race]
			velocity.x = 0.0
			velocity.z = 0.0
			if not did_hit and t >= hora:
				did_hit = true
				flying = true
				match race:
					"Autômato":
						# o jato empurra o chão antes de empurrar ele
						main.fx.dust(global_position, 14, 3.0)
						main.fx.sound("sonic", 0.7, -4.0)
						main.fx.shake(0.3)
						main.ajustes.buzz(35)
					"Cristalino":
						main.fx.dust(global_position, 9, 2.6, Color(0.92, 0.97, 1.0, 0.5))
						main.fx.sound("pano", 0.7, -3.0)
					"Abissal":
						main.fx.dust(global_position, 6, 1.6)
						main.fx.sound("mergulho", 1.2, -9.0)
					"Astral":
						main.fx.ring(global_position + Vector3(0, 0.1, 0), aura_color.lightened(0.4), 1.8, 0.7)
						main.fx.sound("an_brilho", 0.8, -9.0)
			if did_hit:
				var w := clampf((t - hora) / 0.42, 0.0, 1.0)
				velocity.y = {"Cristalino": 15.0, "Abissal": 18.0, "Astral": 4.5, "Autômato": 20.0}[race] * (1.0 - w * 0.9)
		"takeoff":
			if not did_hit and t >= 0.24:
				did_hit = true
				flying = true
				main.fx.smash_ground(global_position, 1.2)
				main.fx.sound("sonic", 1.2, -3.0)
			if did_hit:
				velocity.y = lerpf(24.0, 4.0, clampf((t - 0.24) / 0.26, 0.0, 1.0))
		"beam":
			velocity = Vector3.ZERO
			if not did_hit and t >= 0.55:
				did_hit = true
				play("p/beam_fire", 1.0, true, 0.06)
				beam = main.spawn_beam(self, true, dmg * 3.6 * power())
			if main.clash:
				t = 0.6  # a disputa segura os dois no lugar
			elif did_hit and not is_instance_valid(beam):
				action = ""
				return
	if t >= dur:
		action = ""


func altitude() -> float:
	return global_position.y - float(get_parent().world.ground(global_position.x, global_position.z))


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	var l = get_parent().lab
	if l == null or l.prof == null:
		_passo_f(delta)
		return
	var a := Time.get_ticks_usec()
	_passo_f(delta)
	l.prof["f_heroi"] = l.prof.get("f_heroi", 0) + Time.get_ticks_usec() - a


func _passo_f(delta: float) -> void:
	var main = get_parent()
	if frozen(delta):
		update_aura(delta)
		return
	if main.ceu.ride:
		spin = 0.0
		pitch_extra = 0.0
		bank = 0.0
		lean = lean.lerp(Vector2.ZERO, 0.2)
		model.rotation = Vector3(0, PI, 0)
		feel = "happy"
		gaze = Vector3.INF
		set_aura(false)
		main.fx.loop_sound("wind", true)
		update_aura(delta)
		return
	if gym != "" and not main.talking:
		# flexão ou agachamento: o corpo segue o anel
		velocity = Vector3.ZERO
		var an: String = "p/" + gym
		if anim.assigned_animation != an:
			play(an, 0.0, true, 0.3)
		anim.seek(fposmod(main.treino.beat + 0.22, 1.0) * anim.current_animation_length, true)
		feel = "effort" if main.treino.beat > 0.5 else "focus"
		set_aura(false)
		update_aura(delta)
		return
	if not main.started or main.map_open or main.talking:
		if main.talking and not dead:
			velocity = Vector3.ZERO
			set_aura(false)
			# conversa olhando para a pessoa
			var with = main.enemy if is_instance_valid(main.enemy) else main.use_now.get("npc")
			if with != null and is_instance_valid(with):
				if flying:
					turn(with.global_position - global_position, delta, 9.0)
					gaze = with.global_position + Vector3(0, 1.55, 0)
			if flying:
				play("p/hover", 1.0, false, 0.6)
			elif with != null and is_instance_valid(with) and with is CharacterBody3D:
				talk_body(delta, with, -9999.0 if main.in_room else main.world.ground(global_position.x, global_position.z))
			elif gesto != "" and grounded:
				# conversa com uma coisa: o corpo termina o que começou
				if anim.assigned_animation == gesto and not anim.is_playing():
					gesto = depois
					depois = ""
				if gesto != "":
					play(gesto, 1.0, false, 0.30)
			else:
				play("p/calm", 1.0, false, 0.6)
			main.fx.charging(global_position, 0.0, aura_color, delta)
			main.fx.loop_sound("charge", false)
			main.fx.loop_sound("wind", false)
		update_aura(delta)
		return
	if dead:
		velocity = Vector3(0, 0.0 if grounded else velocity.y - GRAV * delta, 0)
		move_on_world(main.world)
		update_aura(delta)
		return
	if hp <= 0.0:
		dead = true
		_stop_beam()
		flash(Color(0, 0, 0, 0))
		set_aura(false)
		effort(false)
		main.fx.charging(global_position, 0.0, aura_color, delta)
		main.fx.loop_sound("charge", false)
		main.fx.loop_sound("wind", false)
		play("Death01", 1.0, true)
		main.on_player_defeated()
		return

	some_t = maxf(0.0, some_t - delta)
	if main.btn["blk"] and not blk_was:
		blk_gap = blk_t
		blk_t = 0.0
	blk_was = main.btn["blk"]
	blk_t += delta
	buf_t -= delta
	if buf != "":
		if buf_t <= 0.0:
			buf = ""
		elif action == "":
			var b := buf
			buf = ""
			on_button(b)
	_jet(main, delta)
	invul = maxf(0.0, invul - delta)
	tp_cd = maxf(0.0, tp_cd - delta)
	var h: Vector3 = main.move_dir()
	var stick: float = main.joy_vec.length()
	var free := not busy()
	chao_t = 0.0 if grounded else chao_t + delta
	pulo_t = 0.0 if main.btn["pulo"] and not pulo_was else pulo_t + delta
	pulo_was = main.btn["pulo"]
	_segura(delta)
	raiva.passo(delta)
	formas.passo(delta)
	_espada_passo(delta)
	# qualquer comando corta o grito
	yell_t = maxf(0.0, yell_t - delta) if free and stick < 0.15 and not main.btn["blk"] and not main.btn["pulo"] and not main.btn["ki"] else 0.0
	if main.btn["atk"] and not main.clash:
		hold_t += delta
		if hold_t > 0.38 and hold_t < 5.0 and action in ["", "atk"] and (action == "" or t > hit_at) and ki >= 18.0 and not armado and _target(7.0) != null:
			hold_t = 9.0
			ki -= 18.0
			flurry_n = 0
			start_action("flurry", FLURRY_T + 0.2)
			play("p/flurry_in", 1.0, true, 0.1)
			main.fx.voice("voz_golpe3", tone)
	else:
		hold_t = 0.0
	if action != "pursue" and not model.visible and not dead:
		show_body(true)
	var charging: bool = main.btn["ki"] and free and not main.clash
	if not (charging and flying):
		boost = false
		boost_k = move_toward(boost_k, 0.0, delta * 0.7)
	var foe: Node3D = _target(60.0) if main.locked else null
	guard_up = main.btn["blk"] and free and stamina > 0.0
	# no ar, sem inimigo na mira, Bloquear serve para descer
	var blocking: bool = main.btn["blk"] and stamina > 0.0 and free and not charging and not (flying and foe == null)
	var was_air := not grounded
	var fall := velocity.y
	var pitch_goal := 0.0

	if not free:
		turbo = maxf(0.0, turbo - delta)
		_update_action(delta)
	elif flying:
		_fly(main, delta, h, stick, foe, charging, blocking)
		if boost:
			charging = false
		if anim.assigned_animation in ["p/fly", "p/fly_fast", "p/fly_1", "p/fly_2", "p/fly_3", "p/fly_fast_1", "p/fly_fast_2", "p/fly_fast_3"] and velocity.length() > 1.0 and not jet:
			pitch_goal = -asin(clampf(velocity.y / velocity.length(), -0.95, 0.95)) * 0.9
	else:
		var speed: float = SPEED * run * formas.veloz() / gravity_mult * (0.35 if blocking else 1.0)
		# correndo reto por um tempo ele dispara
		# meio dedo é andar de verdade; dali em diante ele corre, e com 90% do dedo já é tudo
		calmo = (main.progress.n.get("andar", 0) == 1 or main.painel.andando()) and foe == null and not main.agua.swim and grounded
		if calmo and stick > 0.01:
			# modo andar: passo de quem não tem pressa, com o dedo inteiro no analógico
			speed = ANDAR * minf(1.0, stick / 0.6) / stick / gravity_mult
		elif foe == null and stick > 0.01:
			speed *= (0.32 * stick / 0.55 if stick < 0.55 else lerpf(0.32, 1.0, clampf((stick - 0.55) / 0.35, 0.0, 1.0))) / stick
		rush = move_toward(rush, 1.0 if not calmo and stick > (0.9 if rush < 0.3 else 0.72) and foe == null and (grounded or lua.fase > 0) and not charging and not blocking and velocity.length() > 5.0 else 0.0, delta * (0.9 if stick > 0.72 else 3.0))
		speed *= 1.0 + 1.25 * smoothstep(0.35, 1.0, rush)
		# FUGA: depois de um tempo no disparo o chão começa a sobrar, e a passada vira salto
		fuga = move_toward(fuga, 1.0 if rush >= 1.0 and gravity_mult < 1.05 and not main.in_room and (velocity.length() > 9.5 or lua.fase > 0) else 0.0, delta * (0.20 if rush >= 1.0 else 1.6))
		# de 15 até 30 m/s: a 48 a braçada virava borrão e o pé escorregava. Longe se vai voando
		speed *= 1.0 + 1.05 * pow(fuga, 1.35)
		# ladeira cobra: subindo pesa, descendo embala
		if grounded and stick > 0.15 and not main.agua.swim:
			var sobe: float = main.world.ground(global_position.x + h.normalized().x, global_position.z + h.normalized().z) - main.world.ground(global_position.x, global_position.z)
			speed *= clampf(1.0 - sobe * 0.42, 0.62, 1.10)
		if charging:
			speed = 0.0
		if regua > 0.0:
			speed = regua / maxf(stick, 0.01)
			rush = 0.0
			fuga = 0.0
		if main.agua.swim:
			speed *= 0.72
		# acelera e freia aos poucos, dá peso ao corpo
		var k := 1.0 - exp(-lerpf(12.0, 6.5, clampf((velocity.length() - 5.0) / 6.0, 0.0, 1.0)) * delta)
		if grounded and main.world.no_gelo(global_position):
			k *= 0.32      # no gelo o pé não segura: arranca devagar e passa do ponto
		var flat := Vector2(velocity.x, velocity.z)
		# meia-volta correndo: crava o pé, o corpo ainda vai um palmo, e só então sai para o outro lado
		freia = maxf(0.0, freia - delta)
		if grounded and foe == null and stick > 0.5 and flat.length() > 4.2 and freia <= 0.0 and not main.agua.swim and flat.normalized().dot(Vector2(h.x, h.z).normalized()) < -0.45:
			freia = clampf(flat.length() / 40.0, 0.12, 0.26)
			mola_v = maxf(mola_v, 1.5)
			rush = 0.0
			main.fx.dust(global_position + Vector3(flat.x, 0, flat.y) * 0.06, 5, 1.5)
			main.fx.sound("passo_chao", 0.72, -4.0)
		var letting_go := stick < 0.15 and foe == null and not charging and not blocking and grounded
		if letting_go and freia <= 0.0 and flat.length() > 0.9 and anim.assigned_animation in STRIDE and not main.agua.swim and lua.fase == 0 and gesto == "" and not longe_da_camera():
			if parada == null:
				parada = Parada.new(self)
			if not parada.on:
				parada.comeca(flat, main.world.no_gelo(global_position))
				top_speed = 0.0
				if parada.jeito != "a":
					main.fx.sound("passo_chao", 0.72, -6.0 if parada.jeito == "c" else -2.0)
				if parada.jeito == "d":
					main.fx.sound("dodge", 0.8, -9.0)
		if freia > 0.0 and grounded:
			flat = flat.move_toward(Vector2.ZERO, 40.0 * delta)
			velocity.x = flat.x
			velocity.z = flat.y
		elif letting_go and parada != null and parada.on:
			var pv: Vector3 = parada.vel(delta)
			velocity.x = pv.x
			velocity.z = pv.z
			flat = Vector2(pv.x, pv.z)
			parada.poeira -= delta
			if parada.derrapa() and parada.poeira <= 0.0:
				parada.poeira = 0.17
				main.fx.dust(global_position + parada.rumo * 0.40, 1, 0.35)
		elif letting_go:
			# gente não para de uma vez: dá mais dois passos, cada um menor
			flat = flat.move_toward(Vector2.ZERO, (9.0 + flat.length() * 1.6) * delta)
			velocity.x = flat.x
			velocity.z = flat.y
		else:
			# no ar o corpo só corrige um pouco o rumo
			var ka := k if grounded else 1.0 - exp(-(0.9 if falling else 2.6) * delta)
			if lua.fase > 0:
				# no ar da lua ele leva o embalo e só entorta o rumo de leve
				ka = 0.0 if stick < 0.15 or not lua.alvo.is_empty() else 1.0 - exp(-1.1 * delta)
				speed = maxf(speed, lua.vel)
			var guia: float = CAIR[cai][2] if falling else 1.0
			velocity.x = lerpf(velocity.x, h.x * speed * guia, ka)
			velocity.z = lerpf(velocity.z, h.z * speed * guia, ka)
		# correndo o corpo aponta para onde vai e só a cabeça segue o inimigo
		var strafe: bool = foe != null and (stick < 0.62 or blocking)
		if strafe:
			velocity.x = lerpf(velocity.x, h.x * 3.4, k)
			velocity.z = lerpf(velocity.z, h.z * 3.4, k)
		if strafe or (foe and stick < 0.15):
			turn(foe.global_position - global_position, delta)
		elif freia > 0.09:
			pass         # ainda freando: o corpo só vira quando o pé já segurou
		else:
			turn(h, delta, lerpf(15.0, 8.0, clampf((velocity.length() - 5.0) / 6.0, 0.0, 1.0)), 11.0)
		if main.agua.swim and not charging and not blocking and foe == null:
			play("p/nada" if Vector2(velocity.x, velocity.z).length() > 1.4 else "p/boia", 1.0, false, 0.35)
			rest_pick = ""
		elif charging:
			_charge_pose(delta)
		elif blocking:
			play("p/lam_block" if armado and not flying else "p/block")
		elif not grounded:
			var high := altitude()
			if velocity.y < ((-4.0 if high > 9.0 else -15.0) if lua.fase == 0 else -27.0 * lua.ritmo) and high > 6.0 and not falling and lua.fase < 2:
				lua.pousa()
				falling = true
				_sorteia_queda()
			if falling:
				cai_t += delta
				if high < maxf(-velocity.y * 0.34, 3.5):
					play("p/drop", 1.0, false, 0.16)
				else:
					_poe_queda()
				if velocity.y < -20.0 and Engine.get_process_frames() % 3 == 0:
					main.fx.streak(global_position, velocity)
			elif lua.fase > 0:
				pass          # no salto de lua quem escolhe a pose é o voo
			elif anim.assigned_animation.begins_with("p/pulo_") and (anim.is_playing() or high < 3.0):
				pulo_anda(GRAV * (1.0 if main.btn["pulo"] else 2.3), GRAV * 1.36, high)
			elif chao_t > 0.10:
				play("p/q_solta", 1.0, false, 0.25)      # saiu da beirada: o corpo cai vivo, não numa pose parada
		elif yell_t > 0.0:
			pass
		elif gesto != "" and not foe and stick < 0.15:
			velocity.x = 0.0
			velocity.z = 0.0
			if anim.assigned_animation == gesto and not anim.is_playing():
				gesto = depois
				depois = ""
				if gesto != "":
					play(gesto, 1.0, false, 0.30)
			else:
				play(gesto, 1.0, false, 0.35)
			if gesto == "p/medita":
				ki = minf(max_ki, ki + 9.0 * delta)
				stamina = minf(max_stamina, stamina + 9.0 * delta)
		elif foe and (strafe or stick < 0.15):
			play_guard_step()
		elif stick > 0.15:
			idle_t = 0.0
			rest_pick = ""
			var vh := Vector2(velocity.x, velocity.z).length()
			if calmo and vh < 2.2:
				marcha = 0
				step_anim("c/calma", vh, 0.3)
			else:
				walk_anim(vh)
		elif parada != null and parada.on:
			idle_t = 0.0
			rest_pick = ""
			anim.speed_scale = 1.0
			play(parada.pose(), 1.0, false, 0.20)
		elif anim.assigned_animation in STRIDE and flat.length() > 0.9:
			top_speed = maxf(top_speed, flat.length())
			walk_anim(flat.length(), 0.24)
		elif anim.assigned_animation in STRIDE:
			# assenta em cima do pé que ficou na frente; quem vinha correndo balança mais
			anim.speed_scale = 1.0
			var side := "l" if foot_ahead() else "r"
			play(("p/settle_" if top_speed > 3.5 else "p/rest_") + side, 1.0, true, 0.22)
			top_speed = 0.0
		elif anim.assigned_animation.begins_with("p/settle_") and anim.is_playing() or anim.assigned_animation.begins_with("p/para_") and anim.is_playing() or anim.assigned_animation.begins_with("p/rest_") and anim.is_playing():
			velocity.x = 0.0
			velocity.z = 0.0
		else:
			play_rest(delta)
	gaze = foe.global_position + Vector3(0, 1.4, 0) if foe else (main.camera.global_position - main.camera.global_transform.basis.z * 30.0 if not flying else Vector3.INF)
	if not foe and grounded and not flying and stick > 0.15:
		gaze.y = maxf(gaze.y, global_position.y + 0.9)      # a câmera olha de cima; quem anda olha para a frente, não para o pé
	if main.painel.andando():
		gaze = main.painel.olho(stick)
		idle_t = 0.0
		rest_pick = ""
	if gesto != "":
		if stick > 0.15 or action != "" or flying or not grounded or foe or charging or blocking:
			gesto = ""
		else:
			gaze = Vector3.INF
	if charging or yell_t > 0.0:
		gaze = Vector3.INF   # cabeça baixa: quem encara são os olhos
	if foe == null and main.vigias and main.vigias.olhar() != Vector3.INF:
		gaze = main.vigias.olhar()
	pitch_extra = lerpf(pitch_extra, pitch_goal, 1.0 - exp(-8.0 * delta))

	if not free or flying or charging or blocking or not grounded:
		anim.speed_scale = lua.ritmo if lua.fase > 0 and not flying else 1.0
	var worn := maxf(1.0 - stamina / max_stamina, (1.0 - hp / max_hp) * 1.05 if hp < max_hp * 0.35 else 0.0)
	tired = lerpf(tired, clampf(worn, 0.0, 1.0), 1.0 - exp(-0.9 * delta))
	lua.arvores(delta)
	if fuga > 0.5 and velocity.length() > 26.0 and not flying and Engine.get_process_frames() % 2 == 0:
		main.fx.streak(global_position, velocity)
	quebra_v = 99.0 if lua.fase > 0 else (26.0 if grounded and not flying else 17.0)
	if (flying or falling or dead or action in ["hurt", "beam", "dash"] or not lua.alvo.is_empty() and foe != null) and lua.fase > 0:
		lua.pousa()
	galho = lua
	if action in ["beam", "dash", "takeoff", "leap", "coil", "pursue", "mola"] or (action == "flurry" and flying) or (flying and free):
		pass
	elif lua.fase > 0 and not grounded:
		lua.anda(delta, stick)
	elif flying:
		velocity.y = lerpf(velocity.y, 0.0, 1.0 - exp(-7.0 * delta))
	elif grounded:
		velocity.y = 0.0
		pulando = false
		if lua.fase in [1, 2]:
			lua.pousa()
		if pulo_t < 0.15 and free and not charging:
			_pula()
	elif chao_t < 0.12 and pulo_t < 0.15 and velocity.y <= 0.0 and free and not charging and not falling:
		_pula()          # saiu da beirada agora mesmo: ainda vale
	elif pulo_t < 0.02 and not duplo and free and not charging and not falling and chao_t > 0.12 and not main.agua.swim:
		_duplo()
	else:
		# sobe leve enquanto segura, para um instante no alto e cai com peso
		var g := GRAV
		if pulando:
			if velocity.y > 0.0 and not main.btn["pulo"]:
				g *= 2.3
			elif absf(velocity.y) < 1.7:
				g *= 0.62
			elif velocity.y < 0.0:
				g *= 1.45
		if falling:
			# o corpo aberto segura o vento; de cabeça, corta
			var lim: float = -CAIR[cai][1]
			velocity.y = velocity.y - g * delta if velocity.y > lim else lerpf(velocity.y, lim, 1.0 - exp(-1.6 * delta))
		else:
			velocity.y = maxf(velocity.y - g * delta, -70.0)

	_cast(delta)
	push = push.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	velocity.x += push.x
	velocity.z += push.z
	main.agua.body(self, delta)
	move_on_world(main.world)
	velocity.x -= push.x
	velocity.z -= push.z
	# as pernas da parada valem enquanto ele está nela, ou parado em cima dela
	if parada != null and parada.w > 0.0 and not (grounded and (parada.on or velocity.length_squared() < 0.05) and (anim.assigned_animation.begins_with("p/para_") or anim.assigned_animation == stand_pose and not parada.on)):
		parada.larga()
	main.sulco.pisa(self, velocity if parada != null and parada.derrapa() else push if action in ["", "brake", "mundo"] else velocity if action == "brake" else Vector3.ZERO)
	if foe == null and hp > max_hp * 0.5:
		cortes = maxf(0.0, cortes - delta * 0.05)      # fora da briga, fecha devagar

	# aterrissagem forte quebra o chão
	if was_air and grounded and main.agua.swim:
		main.agua.land(self, fall)
	elif was_air and grounded and flying and foe == null and action == "" and Vector2(velocity.x, velocity.z).length() > RASPA and fall > -Vector2(velocity.x, velocity.z).length() * 1.1:
		# encostou rápido e de raspão: quica no ar comprimido e segue
		grounded = false
		if fall < -13.0 and raspa <= 0.0:
			main.fx.smash_ground(global_position, 1.0)
			main.fx.shake(0.3)
		raspa = 1.0
		velocity.y = maxf(velocity.y, 2.5)
	elif was_air and grounded and action != "mergulho":
		# pulo comum não racha o chão: só quem caiu de alto
		var racha: float = -28.0 * lua.ritmo if lua.fase > 0 else (-19.0 if pulando else -13.0)
		if lua.fase > 0:
			# desce da lua já correndo: um pé toca, o joelho engole o peso, e a passada continua
			var com_e: bool = lua.pe
			lua.pousa()
			main.fx.dust(global_position, 5, 1.9)
			main.fx.sound("whoosh", 1.2, -12.0)
			if stick > 0.3:
				walk_anim(Vector2(velocity.x, velocity.z).length(), 0.20)
				anim.seek(anim.current_animation_length * (0.02 if com_e else 0.52))      # a passada continua do pé que tocou
		# o joelho recebe o peso, e quem parou no lugar assenta
		if fall < -3.0:
			mola_v = maxf(mola_v, clampf(-fall * 0.34, 1.2, 5.2))
			if fall >= racha and not flying:
				main.fx.dust(global_position, 3, 1.1)
				som_passo(global_position, 0.85, -5.0)
				if stick < 0.15 and free:
					emenda("p/settle_" + ("l" if foot_ahead() else "r"), 0.20)      # o joelho recebe e o corpo sobe, sem trocar de pose num quadro
		if fall < racha:
			main.fx.smash_ground(global_position, 1.3 if fall > -35.0 else 2.4)
			anim.stop(true)
			emenda("p/land", 0.07)      # a pancada é seca, mas o corpo não troca de pose num quadro
			start_action("land", 0.3 if fall > -35.0 else 0.62)
			main.fx.shake(clampf(-fall * 0.012, 0.15, 0.8))
		# tocou o chão, acabou o voo: em velocidade ele sai correndo; devagar, assenta o corpo
		if flying and not action in ["takeoff", "leap"]:
			flying = false
			turbo = 0.0
			var out := Vector2(velocity.x, velocity.z)
			rush = 1.0 if out.length() > 9.0 else 0.0
			if out.length() > 15.0:
				out = out.normalized() * 15.0
				velocity.x = out.x
				velocity.z = out.y
			main.fx.dust(global_position, 6, 1.8)
			if fall >= racha:
				main.fx.sound("dodge", 0.7, -5.0)
				if out.length() < 3.0:
					play("p/settle_" + ("l" if foot_ahead() else "r"), 1.0, true, 0.14)
				elif stick <= 0.15 and action == "":
					# o pé alcança o chão já no passo: corre, diminui e assenta
					top_speed = out.length()
					walk_anim(out.length(), 0.16)

	if was_charging and not charging and grito_n == "grito_ki" and not (charge_time > 0.6 and free and stick < 0.15):
		cala_grito(0.45)
	if was_charging and not charging and charge_time > 0.6 and free and stick < 0.15:
		# terminou: levanta gritando para o céu
		yell_t = 1.4
		play("p/charge_out", 1.0, true, 0.08)
		if garganta():
			grita("grito_solta")
		else:
			main.fx.voice("voz_ki", tone, 1.0)
		get_tree().create_timer(0.24).timeout.connect(func():
			if yell_t > 0.0:
				main.fx.sound("ki_abre", 0.9)
				main.fx.ring(global_position + Vector3(0, 0.3, 0), aura_color, 7.0, 0.5)
				main.fx.shake(0.5))
	if charging and not was_charging:
		charge_time = 0.0
	if charging:
		var before := charge_time
		charge_time += delta
		if before < 0.2 and charge_time >= 0.2:
			# a aura abre no instante em que o corpo se abre
			main.fx.sound("ki_abre")
			if garganta():
				grita("grito_ki")
			else:
				main.fx.voice("voz_golpe3", tone * 0.9)
			main.fx.ring(global_position + Vector3(0, 0.2, 0), aura_color, 5.5, 0.45)
			main.fx.shake(0.4)
			if grounded:
				main.fx.dust(global_position, 9, 2.6)
				main.fx.ring(global_position + Vector3(0, 0.15, 0), aura_color, 4.0, 0.5)
		charge_t += delta
		if charge_t > 0.3:
			charge_t = 0.0
			if grounded:
				main.fx.debris(global_position, 3, 5.0, 1.6)
				main.fx.dust(global_position, 4, 2.4)
			main.fx.shake(0.07)
	var strength := clampf((charge_time - 0.2) / 1.6, 0.15, 1.0) if charging and charge_time > 0.2 else 0.0
	main.fx.charging(global_position, strength, aura_color, delta)
	was_charging = charging
	if grounded or flying:
		falling = false
	var fast := flying and velocity.length() > 7.0
	var size := 0.55
	if charging:
		size = 0.0 if charge_time < 0.2 else 0.95 + 0.35 * strength
	elif formas.cena():
		size = 0.0 if formas.grau() == 5 and formas.ct < 2.2 else 0.35 + [0.0, 0.5, 0.7, 0.8, 1.0, 1.2][formas.grau()] * clampf(formas.ct / 3.0, 0.2, 1.0)
	elif formas.on():
		size = formas.tam_aura() + (0.12 if fast else 0.0)
	if yell_t > 0.3:
		size = 1.35
	if raiva.on():
		size = 0.95 if action != "ferve" else 1.3
	set_aura(raiva.on() or size > 0.0 and (gesto == "p/medita" or yell_t > 0.3 or charging or boost or fast or formas.on() or formas.cena() or action in ["dash", "beam", "takeoff", "flurry", "coil"] or action == "leap" and t > 0.4), raiva.COR if raiva.on() else formas.cor if formas.on() or formas.cena() else aura_color, size)
	feel = {"p/ri": "smile", "Dance_Loop": "happy", "p/wave": "happy", "p/none": ""}.get(gesto, Atos.cara(gesto, ato_t)) if gesto != "" else ("wow" if anim.assigned_animation == "p/drop" and cai == 7 or anim.assigned_animation == "p/q_solta" and cai_t < 1.1 else Atos.cara(CAIR[cai][0], ato_t)) if falling and free else Atos.cara("p/retoma", volta_t) if flying and volta_t < 2.2 and action == "" and foe == null else "hurt" if action == "hurt" else (("berro" if garganta() and yell_t > 0.80 else "yell") if yell_t > 0.12 else ("berro" if grito_n == "grito_ki" and charge_time < 4.6 else "rage") if charging else "shout" if action == "beam" else ("effort" if action in ["atk", "takeoff", "leap", "coil", "flurry", "pursue"] else ("focus" if foe else "")))
	if raiva.on() and not dead:
		feel = "yell" if action in ["ferve", "furia"] else "rage"
	if (formas.cena() or formas.on() and formas.grau() == 5 and feel == "") and not dead:
		feel = formas.cara()
	# quem foge tem cara de quem foge: concentrado correndo, assustado quando olha para trás, força na mola, alívio no ar
	if feel == "" and gesto == "" and foe == null and not dead:
		if medo_t < 0.9 and medo_t > 0.15 and (lua.fase > 0 or fuga > 0.8):
			feel = "wow"
		elif lua.fase >= 2 or lua.fase == 1 and lua.solto < 0.35:
			feel = "effort"
		elif lua.fase == 1:
			feel = "smile" if lua.seguidas > 0 else ""
		elif fuga > 0.8 and grounded:
			feel = "focus"
	main.fx.loop_sound("charge", charging and charge_time > 0.2)
	main.fx.loop_sound("wind", fast or action == "dash" or (falling and velocity.y < -14.0))
	# no voo o corpo deita para dentro da curva
	var yaw_rate := wrapf(rotation.y - last_yaw, -PI, PI) / maxf(delta, 0.001)
	last_yaw = rotation.y
	var bank_goal := clampf(-yaw_rate * lerpf(0.22, 0.55, turbo), -1.0, 1.0) if flying and fast and not jet else 0.0
	bank = lerpf(bank, bank_goal, 1.0 - exp(-5.0 * delta))
	# rolo: uma volta inteira, rápida no meio
	spin_t = minf(1.0, spin_t + delta / 1.2)
	spin = TAU * smoothstep(0.04, 0.96, spin_t) if spin_t < 1.0 and flying else 0.0
	apply_lean(delta, 0.25 if flying else 1.0)
	_jet_body(delta)
	update_aura(delta)
	if form == 0 and look.get("aurat", 0) == 1 and (aura_size > 0.1 or bolts != null):
		crackle(delta, clampf(aura_size, 0.0, 1.0) * 0.5, second_color())
	elif form > 0:
		if not formas.cena():
			crackle(delta, [0.0, 0.0, 0.22, 1.0, 0.7, 0.5][formas.grau()] if formas.on() else 0.45, formas.cor if formas.on() else aura_color)

	if not charging and not formas.on():
		ki = minf(max_ki, ki + 2.5 * delta)
	if not blocking and not action in ["atk", "dodge"]:
		stamina = minf(max_stamina, stamina + 24.0 * folego_k * delta)


# voo livre: não gasta ki e não tem teto; segue para onde a câmera aponta
func _fly(main, delta: float, h: Vector3, stick: float, foe: Node3D, charging: bool, blocking: bool) -> void:
	var want := Vector3.ZERO
	var pace: float = main.espaco.pace(turbo) if main.espaco.on else 1.0
	var j: Vector2 = main.joy_vec
	# Ki no voo, com o direcional para a frente: queima ki e acelera muito além do turbo
	boost = charging and foe == null and stick > 0.5 and j.y < -0.2 and (ki > 1.0 or boost and ki > 0.0)
	if boost:
		charging = false
		ki = maxf(0.0, ki - 9.0 * delta)
		if boost_t <= 0.0:
			main.fx.sound("sonic", 1.15)
			main.fx.sound("voz_impeto" if false else "kistart", 1.1, -3.0)
			main.fx.ring_facing(global_position + Vector3(0, 1, 0), velocity.normalized() if velocity.length() > 2.0 else -global_transform.basis.z, aura_color, 8.0)
			main.fx.shake(0.6)
			main.ajustes.buzz(45)
			turbo = maxf(turbo, 0.75)
		boost_t += delta
		turbo = minf(1.0, turbo + delta * 1.4)
	else:
		boost_t = 0.0
	boost_k = move_toward(boost_k, 1.0 if boost else 0.0, delta * (1.6 if boost else 0.7))
	if charging:
		_charge_pose(delta)
		turbo = 0.0
	elif foe:
		turbo = 0.0
		want = h * FLY_SPEED * swift * (0.4 if blocking else 1.0)
		var dy: float = foe.global_position.y - global_position.y
		if j.y < -0.4 and absf(dy) > 0.5:
			want.y = clampf(dy * 1.5, -9.0, 9.0)
		turn(foe.global_position - global_position, delta)
	else:
		if stick > 0.15:
			var c: Basis = fly_b if jet else main.camera.global_transform.basis
			var dir := (c.z * j.y + c.x * j.x)
			if jet:
				# para o lado é asa, não é passo: com embalo ele segue em frente
				dir = c.z * minf(j.y, -absf(j.x) * 0.9 if velocity.length() > 6.0 else j.y) if j.y < 0.45 else c.z * j.y * 0.5
			# direcional todo para a frente por um tempo liga o turbo
			turbo = minf(1.0, turbo + delta * 0.3) if stick > 0.9 and (j.y < -0.5 or jet and j.y < 0.2 and turbo > 0.1) else maxf(0.0, turbo - delta * (0.5 if jet else 1.5))
			want = dir * lerpf(FLY_SPEED, main.TURBO_SPEED, turbo * turbo) * swift * ritmo_raca() * pace * (1.0 + (0.65 * main.voo.rush + 0.85 * boost_k) * turbo)
			turn((-fly_b.z if absf(fly_b.z.y) < 0.95 else Vector3.ZERO) if jet else dir, delta, 9.0 if jet else 7.0)
		else:
			turbo = maxf(0.0, turbo - delta * 2.0)
	if race == "Áureo" and turbo > 0.5 and not boost:
		ki = maxf(0.0, ki - 2.4 * delta)
		if ki <= 0.5:
			turbo = minf(turbo, 0.5)
	if main.btn["pulo"]:
		want.y += lerpf(11.0, {"Humano": 38.0, "Rochoso": 32.0, "Cristalino": 40.0, "Astral": 44.0, "Autômato": 72.0}.get(race, 60.0), turbo) * pace      # a espada sobe em rampa, não em pé
	if main.btn["blk"] and foe == null:
		want.y -= lerpf(13.0, 60.0, turbo) * pace
	# arco: a velocidade gira para o novo rumo em vez de cortar caminho, e solta devagar
	var sp0 := velocity.length()
	volta_t += delta
	kick = move_toward(kick, 0.0, delta * 1.5)
	if foe == null and not charging and not main.espaco.on:
		_plana(delta, want, stick, j, sp0)
	elif sp0 > 4.0 and want.length() > 4.0 and velocity.normalized().dot(want.normalized()) > -0.6 and foe == null:
		var w := 1.0 - exp(-lerpf(5.6, 3.8, turbo) * delta)
		velocity = velocity.normalized().slerp(want.normalized(), w) * lerpf(sp0, want.length(), 1.0 - exp(-3.6 * delta))
	else:
		velocity = velocity.lerp(want, 1.0 - exp(-(4.5 if want.length() > 1.0 else 2.6) * delta))
	if charging:
		return
	# estouro sônico quando o turbo enche; onda de choque ao passar rente ao chão
	if turbo > 0.85 and not was_turbo:
		was_turbo = true
		main.fx.sound("sonic")
		main.fx.shake(0.5)
		main.fx.ring_facing(global_position + Vector3(0, 1, 0), velocity.normalized(), Color(1, 1, 1, 0.8), 7.0)
		if jeito_ar().is_empty():      # em pé na lâmina ninguém dá parafuso rente ao chão
			spin_t = 0.0
		play("p/fly_spin", 1.0, true, 0.12)
	elif turbo < 0.4 and was_turbo:
		was_turbo = false        # soltou: segue no embalo, planando
	if turbo > 0.5 and altitude() < 7.0 and not main.world.is_water(global_position.x, global_position.z) and Engine.get_process_frames() % 5 == 0:
		main.fx.dust(Vector3(global_position.x, main.world.ground(global_position.x, global_position.z), global_position.z), 4, 4.0, Color(0.9, 0.97, 1.0, 0.6) if main.world.is_water(global_position.x, global_position.z) else Color(0.72, 0.64, 0.5, 0.55))
	if turbo > 0.45 and Engine.get_process_frames() % 2 == 0:
		main.fx.streak(global_position, velocity)
	var sp := velocity.length()
	if yell_t > 0.0:
		pass
	elif blocking:
		play("p/block")
	elif sp > 5.0 and velocity.y > sp * 0.75 and jet_w < 0.3:
		play("p/fly_up", 1.0, false, 0.25)
	elif volta_t < 1.9 and anim.assigned_animation == "p/retoma" and foe == null and turbo < 0.5:
		pass          # o corpo termina de se arrumar no ar
	elif foe == null and stick <= 0.15 and volta_t > 1.3 and (sp > 14.0 and want.length() < 1.0 or anim.assigned_animation == "p/fly_brake" and anim.is_playing()):
		if anim.assigned_animation != "p/fly_brake":
			play("p/fly_brake", 1.0, true, 0.16)      # freio no ar: pés na frente, braços abertos
			if sp > 45.0:
				main.fx.sound("whoosh", 0.7, -5.0)
				main.fx.ring_facing(global_position + Vector3(0, 1, 0), velocity.normalized(), Color(1, 1, 1, 0.45), 4.0)
				main.ajustes.buzz(20)
	elif foe == null and stick <= 0.3 and sp > 9.0:
		if anim.assigned_animation != "p/plana":
			play("p/plana", 1.0, false, 0.70)
	elif foe == null and stick <= 0.3 and sp > 3.0 and anim.assigned_animation in ["p/plana", "p/fly", "p/fly_fast", "p/retoma"]:
		play("p/pousa_ar", 1.0, true, 0.35)
	elif anim.assigned_animation == "p/pousa_ar" and anim.is_playing() and stick <= 0.3:
		pass
	elif sp > 5.0 and (foe == null or j.y < 0.3) and stick > 0.3:
		if anim.assigned_animation in ["p/hover", "p/takeoff", "p/fly_brake"]:
			play("p/fly_go", 1.0, true, 0.14)
		elif anim.assigned_animation in ["p/fly_go", "p/fly_spin"] and anim.is_playing():
			pass
		else:
			play(air_name(turbo > 0.35), 1.0, false, 0.45)
	else:
		play("p/hover", 1.0, false, 0.55)


# o ar segura pouco: a velocidade cai devagar, e a direção gira com o peso do corpo
func _plana(delta: float, want: Vector3, stick: float, j: Vector2, sp0: float) -> void:
	var sobe := velocity.y / maxf(sp0, 1.0)
	var perto := 1.0 - smoothstep(6.0, 22.0, altitude())
	embalo = maxf(embalo, minf(sp0, want.length()))
	embalo -= (0.7 if na_espada() else 1.0) * (1.4 + embalo * (0.085 + 0.12 * perto * (1.0 - minf(stick * 2.0, 1.0)))) * delta
	embalo += clampf(-sobe, -1.0, 1.0) * 15.0 * delta
	# soltou o dedo, ele para: abre o corpo e segura no ar. Quem acabou de retomar da queda ainda aproveita o embalo um instante
	var solto: bool = stick <= 0.15 and want.length() < 1.0 and volta_t > 1.3
	if solto:
		embalo -= (20.0 + embalo * 1.35) * delta
	elif stick > 0.15 and want.length() < embalo:
		embalo -= (embalo - want.length()) * 0.7 * delta       # pediu mais devagar, vai mais devagar
	# puxar para trás é o freio de ar: abre o peito e segura
	if j.y > 0.5:
		embalo -= (55.0 + embalo * 1.2) * delta
	embalo = clampf(embalo, 0.0, 130.0)
	var alvo := want
	if j.y > 0.5 and embalo > 9.0:
		alvo = Vector3.ZERO
	var tv := maxf(alvo.length(), embalo)
	var dir := Vector3.ZERO
	if alvo.length() > 2.0:
		dir = alvo.normalized()
		if stick <= 0.15 and embalo > 14.0:
			# subir ou descer com embalo é diagonal: ele não larga a velocidade que tinha
			dir = (rumo_h + Vector3(0, 0.75 * signf(alvo.y), 0)).normalized()
	elif tv > 6.0:
		# sem dedo ele plana: segue o rumo, quase reto, e vai virando devagar para onde a câmera olha
		var cam: Vector3 = -fly_b.z if jet else rumo_h
		cam.y = 0.0
		if cam.length() > 0.2 and volta_t > 1.0:
			var falta := rumo_h.signed_angle_to(cam.normalized(), Vector3.UP)
			if absf(falta) < 2.6:         # olhar para trás é só olhar para trás
				rumo_h = rumo_h.rotated(Vector3.UP, clampf(falta * 0.9, -0.38, 0.38) * delta).normalized()
		dir = (rumo_h + Vector3(0, -0.07 * (1.0 - perto), 0)).normalized()
		if j.y > 0.5:
			dir = (rumo_h + Vector3(0, 0.22, 0)).normalized()
	if dir == Vector3.ZERO:
		velocity = velocity.lerp(want, 1.0 - exp(-(5.0 if solto else 2.4) * delta))
		return
	# giro: solto do ar no começo, firme depois. Perto do chão a curva fecha antes
	var de := velocity.normalized() if sp0 > 1.0 else dir
	var ang := de.angle_to(dir)
	var giro_max := 7.0
	if na_espada() or race == "Ferino":
		giro_max = 9.0
	elif race in ["Áureo", "Autômato"]:
		giro_max = 4.8      # quem é só empurrão faz curva aberta
	elif race == "Abissal":
		giro_max = 9.5
	elif race == "Rochoso":
		giro_max = 3.6      # pedra não faz curva fechada
	if volta_t < 1.6:
		giro_max = lerpf(0.5, 2.5, smoothstep(0.0, 0.55, volta_t)) + 1.5 * smoothstep(0.9, 1.6, volta_t)
		if velocity.y < 0.0:
			giro_max = maxf(giro_max, sp0 / maxf(altitude() * 0.75, 1.5))
	var passo := minf(ang * (1.0 - exp(-(lerpf(6.2, 4.6, turbo) if na_espada() else lerpf(7.4, 5.0, turbo) if race == "Ferino" else lerpf(3.0, 2.0, turbo) if race == "Rochoso" else lerpf(5.2, 3.4, turbo)) * delta)), giro_max * delta)
	if volta_t < 1.6:
		passo = minf(ang, giro_max * delta * smoothstep(0.0, 0.35, ang + 0.05))
	if ang > 0.001:
		var eixo := de.cross(dir)
		if eixo.length() < 0.01:
			eixo = Vector3.UP
		de = de.rotated(eixo.normalized(), passo).normalized()
	velocity = de * lerpf(sp0, tv, 1.0 - exp(-(3.4 if tv > sp0 else (7.0 if solto or j.y > 0.5 else 1.9)) * delta))
	if altitude() < 2.2 and velocity.y < 0.0 and not get_parent().btn["blk"]:
		velocity.y *= 0.6
	var f := Vector3(velocity.x, 0, velocity.z)
	_colchao(delta, f.length(), stick)
	if f.length() > 5.0 and stick > 0.15:
		rumo_h = f.normalized()
	if stick <= 0.15 and f.length() > 4.0:
		turn(f, delta, 5.0)


# RASPANDO: rápido e rente ao chão, o ar embaixo dele segura. Ele desliza levantando poeira, perde velocidade
# e só então o pé alcança o chão, já no passo da corrida. Ninguém para de uma vez.
const RASPA := 17.0
var raspa := 0.0
func _colchao(delta: float, hz: float, stick: float) -> void:
	var main = get_parent()
	var a := altitude()
	if hz < RASPA or a > 1.5 or velocity.y > 2.0 or velocity.y < -hz * 1.1 or main.world.is_water(global_position.x, global_position.z):
		raspa = maxf(0.0, raspa - delta * 2.0)
		return
	if raspa <= 0.0:
		main.fx.sound("whoosh", 0.75, -5.0)
		main.fx.sound("dodge", 0.6, -6.0)
		main.fx.shake(0.18)
		main.ajustes.buzz(20)
	raspa = 1.0
	velocity.y = maxf(velocity.y, clampf((1.1 - a) * 7.0, -1.0, 9.0))
	embalo -= embalo * (1.5 if main.btn["blk"] else (0.75 if stick <= 0.15 else 0.0)) * delta
	if Engine.get_process_frames() % 3 == 0:
		main.fx.dust(Vector3(global_position.x, global_position.y - a, global_position.z), 2, clampf(hz * 0.05, 1.2, 3.5), Color(0.72, 0.64, 0.5, 0.5) if main.world.planet != 2 else Color(0.95, 0.97, 1.0, 0.6))


# junta, abre e segura; na pose de segurar o corpo treme sem parar
func _charge_pose(delta: float) -> void:
	if charge_time > 0.2 or was_charging == false:
		ki = minf(max_ki, ki + ki_charge_rate * (0.25 if formas.on() else 1.0) * delta * (1.0 if charge_time > 0.2 else 0.0))
	if not was_charging:
		play("p/charge_in", 1.0, true, 0.06)
	elif anim.assigned_animation == "p/charge_in" and anim.is_playing():
		pass
	else:
		play("p/charge", 1.0, false, 0.12)


# a história acorda a forma na hora, sem cena e sem pedir ki
func transform_to(main, n: int, quiet := false) -> void:
	formas.vem = ""
	formas.id = "primeira" if n == 1 else "segunda"
	formas.cor = aura_color
	formas.pinta(formas.id, aura_color)
	ki = max_ki
	if quiet:
		return
	main.fx.voice("voz_impeto", tone, 3.0)
	main.fx.sound("boom")
	main.fx.explosion(global_position + Vector3(0, 0.6, 0), aura_color, 0.9)
