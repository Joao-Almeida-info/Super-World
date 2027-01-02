extends "res://scripts/fighter.gd"

const SPEED := 4.6
const YELLOW := Color(1.0, 0.9, 0.1, 0.10)  # dá para bloquear
const RED := Color(1.0, 0.05, 0.05, 0.20)   # teleporte ou saia de perto
const VIOLET := Color(0.75, 0.2, 1.0, 0.18)  # responda com a sua onda
const AURA_COLOR := Color(0.7, 0.2, 1.0)
# ant = instante da animação em que o golpe está armado
const MOVES := {
	"sequencia": {"anims": ["p/jab", "p/cross"], "ant": 0.09, "windup": 0.42, "swing": 0.32, "hit": 0.08, "recover": 0.55, "reach": 2.4, "mult": 1.0, "color": YELLOW, "red": false},
	"chute": {"anims": ["p/kick"], "ant": 0.14, "windup": 0.55, "swing": 0.45, "hit": 0.1, "recover": 0.65, "reach": 2.6, "mult": 1.5, "color": YELLOW, "red": false},
	"martelo": {"anims": ["p/hammer"], "ant": 0.22, "windup": 0.95, "swing": 0.5, "hit": 0.09, "recover": 1.0, "reach": 2.7, "mult": 2.6, "color": RED, "red": true},
	"investida": {"anims": ["p/fly"], "ant": 0.0, "windup": 0.6, "swing": 0.65, "hit": 0.0, "recover": 0.9, "reach": 1.9, "mult": 1.8, "color": RED, "red": true},
	"rajada": {"anims": ["p/cross"], "ant": 0.11, "windup": 0.6, "swing": 0.35, "hit": 0.09, "recover": 0.6, "reach": 60.0, "mult": 1.2, "color": YELLOW, "red": false},
	"estouro": {"anims": ["p/slam"], "ant": 0.3, "windup": 1.0, "swing": 0.55, "hit": 0.1, "recover": 1.1, "reach": 6.0, "mult": 2.2, "color": RED, "red": true},
	"giro": {"anims": ["p/spin"], "ant": 0.1, "windup": 0.5, "swing": 0.5, "hit": 0.17, "recover": 0.6, "reach": 3.0, "mult": 1.6, "color": YELLOW, "red": false},
	"gancho": {"anims": ["p/hook", "p/upper"], "ant": 0.1, "windup": 0.45, "swing": 0.36, "hit": 0.09, "recover": 0.6, "reach": 2.5, "mult": 1.2, "color": YELLOW, "red": false},
	"salva": {"anims": ["p/cross"], "ant": 0.11, "windup": 0.75, "swing": 1.05, "hit": 0.09, "recover": 0.8, "reach": 60.0, "mult": 0.7, "color": YELLOW, "red": false},
	"cadeia": {"anims": ["p/fly"], "ant": 0.0, "windup": 0.55, "swing": 0.5, "hit": 0.0, "recover": 1.1, "reach": 1.9, "mult": 1.1, "color": YELLOW, "red": false},
	"mergulho": {"anims": ["p/slam"], "ant": 0.3, "windup": 1.25, "swing": 1.3, "hit": 0.1, "recover": 1.2, "reach": 4.6, "mult": 2.4, "color": RED, "red": true},
	"onda": {"anims": ["p/beam_charge"], "ant": 0.45, "windup": 1.15, "swing": 1.4, "hit": 0.0, "recover": 1.1, "reach": 60.0, "mult": 3.2, "color": VIOLET, "red": true},
}

# jeito de lutar: o que usa de perto e de longe, passo, ritmo do preparo, sorte na defesa
const STYLES := {
	"": {},
	"trovao": {"near": ["sequencia", "chute", "sequencia", "gancho"], "far": ["cadeia", "cadeia", "investida", "rajada"], "speed": 1.55, "wind": 0.78, "luck": 0.10, "vanish": 0.75, "vida": 1.1, "aura": Color(1.0, 0.92, 0.25)},
	"muralha": {"near": ["martelo", "gancho", "martelo", "sequencia"], "far": ["mergulho", "investida", "rajada"], "speed": 0.8, "wind": 1.1, "luck": -0.10, "armor": true, "aura": Color(1.0, 0.55, 0.2)},
	"atirador": {"near": ["chute", "giro"], "far": ["salva", "salva", "rajada", "onda"], "speed": 1.15, "wind": 0.95, "luck": 0.05, "keep": 8.0, "aura": Color(0.3, 0.8, 1.0)},
	"piao": {"near": ["giro", "giro", "chute", "giro"], "far": ["cadeia", "investida", "mergulho"], "speed": 1.2, "wind": 0.9, "luck": 0.12, "vanish": 0.1, "aura": Color(0.4, 1.0, 0.6)},
	"fera": {"near": ["gancho", "sequencia", "gancho", "chute"], "far": ["cadeia", "mergulho", "cadeia"], "speed": 1.4, "wind": 0.82, "luck": -0.18, "rage": true, "vida": 1.35, "aura": Color(1.0, 0.25, 0.2)},
	"mestre": {"near": ["sequencia", "gancho", "giro", "martelo", "chute"], "far": ["cadeia", "salva", "mergulho", "onda", "investida"], "speed": 1.25, "wind": 0.88, "luck": 0.10, "vanish": 0.5, "aura": Color(0.7, 0.2, 1.0)},
}
var style := ""
var sty := {}
var chain := 0
var dive := Vector3.ZERO

var furia := false
var max_hp := 180.0
var hp := 180.0
var dmg := 8.0
var dead := false
var state := "chase"  # chase, windup, swing, recover, stagger, launched
var move := ""
var t := 0.0
var windup := 0.0
var hits := 0
var second := false
var cooldown := 1.0
var poise := 0.0
var beam: Node3D
var strafe := 1.0
var beam_cd := 5.0
var boss := {}       # nome, look, tamanho; vazio para inimigos comuns
var phase := 1
# a luta de chefe dura a música: a vida acompanha o relógio e ele só cai perto do fim
const SONG := 60.0
var beat := SONG
var song_t := 0.0
var fell := 0.0
var slide := Vector3.ZERO    # arrasto dos pés depois da pancada
var taken := 0               # golpes seguidos que levou
var taken_t := 0.0
var plan := ""               # defesa já decidida: guarda, lado ou sumir
var plan_t := 0.0
var evade_dir := Vector3.ZERO
var partido_t := 0.0         # postura quebrada: aberto para o golpe de misericórdia
var brilho := false          # já avisou que o golpe vai sair
var finta := 0.0             # segurou o golpe para pegar quem defende cedo


var roteiro = null           # quem manda no corpo dele antes da luta (tromba.gd)
var who := ""
var reserva := false         # montado com antecedência, à espera da vez
func _ready() -> void:
	acts_on = true      # todos podem ter o que dizer (tromba.gd)
	build_body()
	if not reserva:
		veste()


func veste() -> void:
	if not boss.is_empty():
		style = boss.get("style", "")
		sty = STYLES[style]
		beat = float(boss.get("beat", SONG))
		apply_look(boss["look"])
		if boss.has("size"):
			model.scale *= float(boss["size"])
		else:
			model.scale = Vector3.ONE * 1.38
		return
	# quase metade dos capangas tem um jeito próprio de brigar
	if randf() < 0.45 and not get_parent().testing:
		style = ["trovao", "muralha", "atirador", "piao", "fera"][randi() % 5]
		sty = STYLES[style]
		max_hp *= float(sty.get("vida", 1.0))
		hp = max_hp
	var d := Look.random()
	d["eyes"] = [1, 2, 4, 5, 8][randi() % 5]
	d["mood"] = [2, 4, 5, 7][randi() % 4]
	# Cobrador tem uniforme: preto, roxo e gravata. O corpo e a peça a mais contam o jeito de brigar antes do primeiro soco
	for k in ["extra", "tail", "acc", "acess", "marks", "aba", "est", "est2", "faixa", "batom", "sombra", "mechas"]:
		d[k] = 0
	for k in Look.CORES:
		d.erase(k + "_x")
	d.merge({"cima": [3, 11, 12][randi() % 3], "baixo": 0, "pes": 0, "pescoco": 2, "cinto": 1, "luva": 2, "luvac": 38, "c1": 37, "c2": 24, "c3": 4, "b1": 38, "b2": 38, "s1": 38, "corpo": [0, 0, 1, 3][randi() % 4], "build": 1 + randi() % 2, "acess": [0, 0, 3, 26][randi() % 4]}, true)
	match style:
		"muralha": d.merge({"corpo": 0, "build": 3, "height": 2, "cima": 8, "luva": 3, "luvac": 26, "beard": 3 if d["sex"] == 0 else 0}, true)
		"trovao": d.merge({"corpo": 1, "build": 1, "cima": 16, "pescoco": 0, "baixo": 5, "acc": 13, "c3": 21, "c2": 21, "acess": 0}, true)
		"atirador": d.merge({"corpo": 1, "aba": 2, "acess": 12, "cima": 11, "luva": 5}, true)
		"piao": d.merge({"corpo": 1, "baixo": 7, "b1": 5, "faixa": 1, "cima": 13, "pescoco": 0, "acess": 0}, true)
		"fera": d.merge({"corpo": 0, "build": 2, "cima": 0 if d["sex"] == 0 else 17, "pescoco": 0, "baixo": 7, "b1": 38, "luva": 4, "luvac": 27, "marks": 3, "c3": 1, "acess": 4, "mood": 7}, true)
	visual_pronto = d
	apply_look(d)


var visual_pronto := {}       # para o amigo desenhar o mesmo capanga
func anim_set() -> Array:
	return ["a_joelho", "tromba_l", "tromba_r", "idle", "jab", "cross", "hook", "upper", "body", "kick", "knee", "palm", "spin", "hammer", "slam", "glide", "fly", "fly_fast", "hover", "beam_charge", "beam_fire", "side_l", "side_r", "back", "trote", "run", "rush", "rush", "fold",
		"caido", "ergue", "hurt_head", "hurt_l", "hurt_r", "dobrado", "hurt_gut", "hurt_up", "hurt_down", "hurt_back", "tired", "block", "dodge_l", "dodge_r", "Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Hit_Knockback", "Death01"]


# quanto de pancada a postura aguenta antes de quebrar
func postura_max() -> float:
	return (200.0 + 40.0 * phase if not boss.is_empty() else (150.0 if not sty.has("armor") else 185.0)) * (1.0 + 0.10 * get_parent().world.planet)


func postura(k: float) -> void:
	poise += k * (1.0 + 0.10 * get_parent().world.planet)
	if poise >= postura_max() and not dead and partido_t <= 0.0:
		_quebra()


func partido() -> bool:
	return partido_t > 0.0 and not dead


func segura_partido() -> void:
	partido_t = 0.0
	_set_state("stagger")
	t = -1.0


func _quebra() -> void:
	var main = get_parent()
	poise = 0.0
	partido_t = 2.4
	plan = ""
	move = ""
	flash(Color(1.0, 0.85, 0.3, 0.10))
	if is_instance_valid(beam):
		beam.queue_free()
	_set_state("stagger")
	t = -1.7
	velocity = Vector3.ZERO
	play("p/tired", 0.9, true, 0.12)
	main.fx.sound("rasga", 0.7, 2.0)
	main.fx.sound("an_impacto", 0.8, 0.0)
	main.fx.ring(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.35, 0.55), 5.0, 0.4)
	main.fx.slowmo(0.35, 0.4)
	main.ajustes.buzz(80)
	main._msg("POSTURA QUEBRADA!\nATACAR!", 1.8)


# o herói sumiu de volta: às vezes ele acompanha, às vezes fica vendido
func responde_sumico(n: int) -> void:
	var main = get_parent()
	if randf() < [0.0, 0.62, 0.48, 0.34, 0.15][mini(n, 4)] + (0.12 if not boss.is_empty() else 0.0):
		plan = "sumir"
		plan_t = 0.16
		_set_state("chase")
	else:
		main._msg("ACHOU!", 0.9)
		main.player.some_n = 0
		postura(30.0)
		if not partido():
			open_up()


func altitude() -> float:
	return global_position.y - float(get_parent().world.ground(global_position.x, global_position.z))


func _set_state(s: String) -> void:
	guard_up = false
	if state == "swing" and s != "swing" and is_instance_valid(beam):
		beam.queue_free()
	state = s
	t = 0.0


var ant := 0.1
var hit_t := 0.1
var swing_t := 0.4


func _timing(a: String) -> void:
	var tm: Array = Poses.times.get(a.trim_prefix("p/"), [])
	var d: Dictionary = MOVES[move]
	if tm.is_empty() or move in ["onda", "investida"]:
		ant = d["ant"]
		hit_t = d["hit"]
		swing_t = d["swing"]
	else:
		ant = tm[0]
		hit_t = tm[1] - tm[0]
		swing_t = tm[2] - tm[0] + 0.1


func _start(m: String, speed := 1.0) -> void:
	move = m
	hits = 0
	second = false
	_set_state("windup")
	var d: Dictionary = MOVES[m]
	chain = 0
	brilho = false
	aguenta = 0
	finta = 0.0
	if (phase >= 2 or sty.has("near")) and m in ["sequencia", "chute", "gancho", "giro", "martelo"] and randf() < 0.10 + 0.07 * phase:
		finta = randf_range(0.18, 0.34)     # segura um pouco mais do que parecia
	windup = d["windup"] / speed / [1.0, 1.0, 1.18, 1.32][phase] * float(sty.get("wind", 1.0))
	if sty.has("rage") and hp < max_hp * 0.4:
		windup *= 0.85
	windup += finta
	_timing(d["anims"][0])
	flash(d["color"])
	var fx = get_parent().fx
	fx.sound("warn", 0.7 if d["red"] else 1.0)
	if m == "onda":
		beam_cd = 9.0
		fx.sound("beamcharge", 0.7)
		preload("res://scripts/carga.gd").nova.call_deferred(self, VIOLET, maxf(windup, 0.5))
	# arma o golpe devagar e segura; o ataque em si sai rápido
	if m == "mergulho":
		dive = Vector3.ZERO
		play("p/hover", 1.0, true, 0.12)
		fx.sound("sonic", 1.3, -8.0)
		fx.dust(global_position, 6, 1.0)
	elif m in ["investida", "cadeia"]:
		play("p/glide", 1.0, true)
	else:
		play(d["anims"][0], maxf(0.05, ant / windup), true, 0.12)


# o jogador começou a onda: às vezes responde, e aí acontece o choque
func on_player_beam() -> void:
	if not dead and state in ["chase", "recover"] and randf() < 0.65:
		_start("onda", 1.9)


func _choose(dist: float) -> void:
	var r := randf()
	if sty.has("near"):
		var pick: Array = sty["far"] if dist > 3.4 else sty["near"]
		var m: String = pick[randi() % pick.size()]
		if m == "onda" and beam_cd > 0.0:
			m = "salva"
		if dist <= 3.4 and not boss.is_empty() and r < ([0.0, 0.10, 0.20, 0.30][phase]):
			m = "estouro"
		_start(m)
		return
	if dist > 5.0:
		if beam_cd <= 0.0 and r < 0.4:
			_start("onda")
		else:
			_start("rajada" if r < 0.7 else "investida")
	elif dist > 3.0:
		_start("investida")
	else:
		if not boss.is_empty() and r < ([0.0, 0.16, 0.30, 0.42][phase]):
			_start("estouro")
		else:
			_start(["sequencia", "gancho", "chute", "giro", "martelo"][randi() % 5])


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	var main = get_parent()
	if frozen(delta):
		song_t += delta     # a música não para na pausa do golpe
		update_aura(delta)
		return
	if not main.started or main.map_open or main.talking:
		if main.talking and not dead and (not boss.is_empty() or roteiro != null) and main.talk.visible and main.corte.kind == "" and not is_instance_valid(main.baby):
			talk_body(delta, main.player, -9999.0 if main.in_room else main.world.ground(global_position.x, global_position.z))
			update_aura(delta)
		return
	if dead:
		velocity = Vector3(velocity.x * 0.94, 0.0 if grounded else velocity.y - 14.0 * delta, velocity.z * 0.94)
		move_on_world(main.world)
		update_aura(delta)
		return
	if roteiro != null:
		roteiro.corpo(self, delta)
		return
	var p = _de_olho(main, delta)
	if p.dead:
		if is_instance_valid(beam):
			beam.queue_free()
		state = "chase"
		cooldown = 1.5
		play("p/fold")
		flash(Color(0, 0, 0, 0))
		set_aura(false)
		update_aura(delta)
		return

	var to: Vector3 = p.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	t += delta
	song_t += delta
	cooldown -= delta
	beam_cd -= delta
	# a postura só descansa quando ninguém bate há um tempo
	if taken_t <= 0.0:
		poise = maxf(0.0, poise - delta * 14.0)
	if partido_t > 0.0:
		partido_t -= delta
		if partido_t <= 0.0:
			flash(Color(0, 0, 0, 0))
	var want := Vector3.ZERO
	lunge = false
	taken_t -= delta
	if taken_t <= 0.0:
		taken = 0
	if plan != "":
		plan_t -= delta
		if plan_t <= 0.0:
			_defend()
	var air: bool = p.altitude() > 1.5 or altitude() > 1.0
	var d: Dictionary = MOVES.get(move, {})

	match state:
		"guard":
			turn(flat, delta)
			want = slide
			slide *= exp(-7.0 * delta)
			if t >= 0.55:
				cooldown = 0.0
				_set_state("chase")
				if dist < 2.8 and not main.livre.on:
					_start(["sequencia", "gancho", "chute"][randi() % 3], 1.55)     # devolve na hora: quem só aperta atacar toma
		"evade":
			lunge = true
			want = evade_dir * lerpf(9.0, 0.5, smoothstep(0.12, 0.42, t))
			if t >= 0.46:
				cooldown = 0.0
				_set_state("chase")
				if dist < 3.2 and not main.livre.on:
					_start(["sequencia", "gancho", "chute", "giro"][randi() % 4], 1.45)
		"chase" when main.livre.on:
			turn(flat, delta)
			main.livre.pensa(self, dist)
			if air:
				play("p/hover", 1.0, false, 0.25)
			elif state == "chase":
				play_guard_step()
		"chase":
			turn(flat, delta)
			arfa_cd -= delta
			if arfa_cd <= 0.0 and boss.is_empty() and hp < max_hp * 0.38 and dist > 2.8 and not air:
				arfa_cd = randf_range(6.0, 9.0)
				_set_state("arfa")
				play("p/tired", 1.0, true, 0.25)
			elif cooldown <= 0.0 and (dist < 2.7 or randf() < delta * 1.1):
				_choose(to.length())
			elif dist > 2.4:
				want = flat.normalized() * SPEED * (1.6 if air else 1.0) * float(sty.get("speed", 1.0))
				var keep: float = sty.get("keep", 0.0)
				if dist < keep:
					# atirador: não deixa encostar, anda de lado e recua
					want = (flat.normalized().cross(Vector3.UP) * strafe - flat.normalized() * (0.7 if dist < keep - 2.0 else 0.0)) * SPEED * 0.8
				if air:
					play("p/fly" if dist > 5.0 else "p/hover")
				else:
					walk_anim(Vector2(velocity.x, velocity.z).length())
			else:
				# circula em volta, estudando o jogador
				if randf() < delta * 0.7:
					strafe = -strafe
				want = flat.normalized().cross(Vector3.UP) * strafe * 1.8
				if air:
					play("p/hover", 1.0, false, 0.25)
				else:
					play_guard_step()
		"windup":
			if t < windup * 0.8:
				turn(flat, delta, 9.0)
			if move == "mergulho" and dive == Vector3.ZERO and t > windup * 0.62:
				# marca o chão onde vai cair: dá tempo de sair
				dive = p.global_position
				dive.y = main.world.ground(dive.x, dive.z)
				main.fx.ring(dive + Vector3(0, 0.25, 0), Color(1.0, 0.2, 0.15, 0.95), 9.0, windup * 0.38 + 0.25)
			if not brilho and t >= windup + (hit_t if move not in ["investida", "cadeia", "mergulho", "onda"] else 0.12) - 0.30:
				# faísca no punho: daqui a um piscar o golpe chega. É a hora de aparar
				brilho = true
				if move not in ["onda", "mergulho", "estouro"]:
					# a cor diz o que fazer: amarelo apara, vermelho sai de perto (ou apara com coragem)
					var arma := bone_at("foot_r" if move in ["chute", "giro"] else "hand_r")
					main.fx.flash(arma, Color(1.0, 0.25, 0.15) if d["red"] else Color(1.0, 0.95, 0.55), 0.85)
					main.fx.impact(arma, false, Vector3.UP)
					main.fx.sound("an_brilho", 1.9, -9.0)
			if t >= windup:
				_set_state("swing")
				foe_hit = p if move not in ["onda", "rajada", "estouro", "investida", "salva", "cadeia", "mergulho"] else null
				flash(Color(0, 0, 0, 0))
				if move == "onda":
					play("p/beam_fire", 1.0, true, 0.06)
					face(flat)
					beam = main.spawn_beam(self, false, dmg * d["mult"])
				elif move in ["investida", "cadeia"]:
					play("p/fly", 1.5, true, 0.08)
					main.fx.sound("teleport", 0.6, -4.0)
				elif move == "mergulho":
					play("p/slam", 1.4, true, 0.06)
					main.fx.sound("sonic", 0.9, -4.0)
				else:
					# solta o golpe na velocidade cheia, a partir da pose armada
					anim.play(anim.assigned_animation, -1, 1.0)
					main.fx.sound("whoosh", 0.9)
		"swing":
			if move == "onda":
				if main.clash:
					t = 0.1
				elif not is_instance_valid(beam) and t > 0.1:
					_set_state("recover")
			elif move == "investida":
				if dist > 1.0:
					want = -global_transform.basis.z * 17.0
				if hits == 0:
					_strike(p, d)
			elif move == "cadeia":
				# três arrancadas em zigue-zague, mirando de novo a cada uma
				if dist > 1.0:
					want = -global_transform.basis.z * 19.0
				if hits == 0:
					_strike(p, d)
				if t >= 0.42 and chain < 2:
					chain += 1
					hits = 0
					t = 0.0
					main.fx.ghost(self, sty.get("aura", AURA_COLOR), 0.22)
					face(flat)
					play("p/fly", 1.5, true, 0.05)
					main.fx.sound("teleport", 0.75 + 0.12 * chain, -5.0)
			elif move == "mergulho":
				var down := dive - global_position
				if hits == 0 and (down.length() < 1.6 or grounded or t > 1.0):
					hits = 1
					t = maxf(t, swing_t - 0.3)
					main.fx.smash_ground(global_position, 3.0)
					main.fx.ring(global_position + Vector3(0, 0.4, 0), Color(1.0, 0.4, 0.2, 0.9), 8.0, 0.4)
					main.fx.shake(0.6)
					main.fx.sound("boom", 1.0, -3.0)
					if to.length() < d["reach"] and p.altitude() < 2.5:
						p.take_hit(dmg * d["mult"], global_position, true)
				elif hits == 0:
					global_position += down.normalized() * minf(46.0 * delta, down.length())
			elif move == "salva":
				if hits < 4 and t >= hit_t + hits * 0.2:
					hits += 1
					play("p/cross" if hits % 2 == 0 else "p/jab", 1.6, true, 0.05)
					face(flat)
					var origin := global_position + Vector3(0, 1.3, 0) - global_transform.basis.z * 0.8
					var aim: Vector3 = (p.global_position + p.velocity * 0.25 + Vector3(0, 1.1, 0) - origin).normalized()
					main.spawn_blast(origin, aim.rotated(Vector3.UP, (hits - 2.5) * 0.035), dmg * d["mult"], false)
					main.fx.sound("blast", 0.9 + hits * 0.06, -2.0)
			elif hits == 0 and t < hit_t and foe_hit != null and LIMB.has(hit_name()):
				# dá o passo que falta, sem perseguir quem já saiu
				lunge = true
				want = -global_transform.basis.z * clampf(strike_gap(p, hit_name()) / maxf(hit_t - t, 0.05), -2.0, 7.0)
			elif hits == 0 and t >= hit_t:
				hits = 1
				if move == "rajada":
					var origin := global_position + Vector3(0, 1.3, 0) - global_transform.basis.z * 0.8
					main.spawn_blast(origin, (p.global_position + Vector3(0, 1.1, 0) - origin).normalized(), dmg * d["mult"], false)
					main.fx.sound("blast", 0.8)
				elif move == "estouro":
					main.fx.smash_ground(global_position, 3.4)
					main.fx.ring(global_position + Vector3(0, 0.4, 0), Color(1.0, 0.3, 0.2, 0.9), 8.0, 0.4)
					main.fx.shake(0.6)
					if to.length() < d["reach"] and p.altitude() < 2.5:
						p.take_hit(dmg * d["mult"], global_position, true)
				else:
					main.fx.slash(global_transform.translated(Vector3(0, 1.15, 0)), Color(1.0, 0.75, 0.85), 1.3, 0.2)
					_strike(p, d)
			if state == "swing" and t >= swing_t:
				if d["anims"].size() > 1 and not second:
					second = true
					hits = 0
					_timing(d["anims"][1])
					t = -ant
					face(flat)
					play(d["anims"][1], 1.0, true, 0.1)
					main.fx.sound("whoosh", 0.9)
				else:
					_set_state("recover")
		"recover":
			if t > 0.2:
				play("p/hover" if air else "p/idle", 1.0, false, 0.3)
			if t >= d.get("recover", 0.5):
				cooldown = randf_range(0.15, 0.6)
				_set_state("chase")
		"caido":
			want = slide
			slide *= exp(-4.0 * delta)
			if slide.length() > 2.0 and Engine.get_process_frames() % 4 == 0:
				main.fx.dust(global_position + slide * 0.05, 1, 0.5, Color(0.72, 0.64, 0.5, 0.4))
			if queda_f == 0 and t >= queda_t:
				queda_f = 1
				t = 0.0
				play("p/caido", 1.0, true, 0.28)
				main.fx.voice("voz_dor1", tone * 0.8, -9.0)
			elif queda_f == 1 and t >= 0.45 + 0.35 * (1.0 - hp / max_hp):
				queda_f = 2
				t = 0.0
				play("p/ergue", 2.1, true, 0.22)
			elif queda_f == 2:
				turn(flat, delta, 5.0)
				if t >= 0.92:
					# de pé e com raiva: a vez agora é dele
					p.pursuits = 0
					taken = 0
					poise *= 0.5
					cooldown = randf_range(0.0, 0.25)
					_set_state("chase")
					play("p/idle", 1.0, true, 0.2)
		"arfa":
			# perto do fim ele para para respirar, de mão no joelho: é a deixa de quem está atento
			turn(flat, delta, 3.0)
			if t >= 1.25 or dist < 1.9:
				cooldown = 0.1
				_set_state("chase")
		"stagger":
			want = slide
			slide *= exp(-5.5 * delta)
			if grounded and slide.length() > 2.2 and Engine.get_process_frames() % 5 == 0:
				main.fx.dust(global_position + slide * 0.05, 1, 0.4, Color(0.72, 0.64, 0.5, 0.35))
			if t >= 0.86:
				cooldown = 0.20
				_set_state("chase")
				if taken >= 2 and dist < 2.8 and not main.livre.on and partido_t <= 0.0:
					_start(["sequencia", "gancho"][randi() % 2], 1.3)      # cansou de apanhar: sai da dor batendo
		"launched":
			# arremessado: voa para trás e abre um buraco ao cair
			velocity.y -= 16.0 * delta
			fell = -velocity.y if not grounded else fell
			if t > 0.15 and (grounded or t > 2.4):
				var hard := fell > 20.0
				main.fx.smash_ground(global_position, 3.0 if hard else 1.8)
				if hard:
					main.fx.shake(0.7)
					main.fx.ring(global_position + Vector3(0, 0.3, 0), Color(1, 1, 1, 0.8), 12.0, 0.5)
				# cai e ainda arrasta no chão, abrindo um rastro
				slide = Vector3(velocity.x, 0, velocity.z).limit_length(11.0) * 0.75
				move = ""
				_cai(hard)

	if state != "chase" or air:
		anim.speed_scale = 1.0
	gaze = p.global_position + Vector3(0, 1.4, 0)
	if state != "launched":
		var k := 1.0 - exp(-(14.0 if move in ["investida", "cadeia"] else (30.0 if state == "stagger" or lunge else 9.0)) * delta)
		velocity.x = lerpf(velocity.x, want.x, k)
		velocity.z = lerpf(velocity.z, want.z, k)
		if move == "onda" and state in ["windup", "swing"]:
			velocity.y = 0.0
		elif move == "mergulho" and state in ["windup", "swing"]:
			velocity.y = 15.0 * (1.0 - smoothstep(0.35, 0.75, t)) if state == "windup" else 0.0
		elif air:
			velocity.y = clampf(to.y * 3.0, -8.0, 8.0)
		else:
			velocity.y = 0.0 if grounded else velocity.y - 14.0 * delta
	set_aura(phase >= 2 or (move == "onda" and state in ["windup", "swing"]) or (move in ["investida", "cadeia", "mergulho"] and state == "swing") or (sty.has("rage") and hp < max_hp * 0.4), sty.get("aura", AURA_COLOR), 0.95)
	feel = "hurt" if state in ["stagger", "launched", "caido", "arfa"] else ("shout" if state == "swing" else ("effort" if state == "windup" else "focus"))
	move_on_world(main.world)
	main.sulco.pisa(self, slide if state in ["guard", "stagger", "caido", "recover"] else Vector3.ZERO)
	update_aura(delta)
	apply_lean(delta, 0.4 if air else 1.0)


var lunge := false


func hit_name() -> String:
	return String(anim.assigned_animation).trim_prefix("p/")


# o jogador armou um golpe que chega em `when` segundos: ele lê e escolhe se defende.
# quanto mais golpes seguidos leva, mais chance tem de achar a saída
func read_strike(when: float, last: bool) -> void:
	if dead or plan != "" or state not in ["chase", "stagger", "recover", "guard", "arfa"]:
		return
	if get_parent().livre.on:
		get_parent().livre.leu(self, when)
		return
	var luck: float = [0.20, 0.16, 0.36, 0.52][mini(taken, 3)] + (0.12 if not boss.is_empty() else 0.0) + 0.03 * get_parent().world.planet + float(sty.get("luck", 0.0))
	if state == "recover":
		luck = 0.0       # errou o golpe: está aberto
	elif taken > 4:
		luck = 0.85
	if state == "guard":
		luck = 0.0 if not last else 0.35      # percebe o golpe pesado e larga a guarda
	if randf() > luck:
		return
	plan = "lado" if state == "guard" or randf() < 0.55 else "guarda"
	if taken >= 3 and randf() < float(sty.get("vanish", 0.5)):
		plan = "sumir"
	plan_t = maxf(when - {"lado": 0.17, "guarda": 0.16, "sumir": 0.05}[plan], 0.0)


# recuperação no ar durante a perseguição
func tech(n: int) -> bool:
	if dead or get_parent().livre.on or state != "launched" or randf() > [0.0, 0.0, 0.25, 0.45][mini(n, 3)] + (0.1 if not boss.is_empty() else 0.0):
		return false
	velocity = Vector3.ZERO
	_set_state("chase")
	plan = "sumir"
	_defend()
	get_parent()._msg("ELE ESCAPOU! Cuidado!", 1.0)
	return true


func _defend() -> void:
	var main = get_parent()
	var what := plan
	plan = ""
	if state not in ["chase", "stagger", "guard", "arfa"]:
		return
	taken = 0
	slide = Vector3.ZERO
	cortes = 0.0
	match what:
		"guarda":
			_set_state("guard")
			guard_up = true
			play("p/block", 1.0, true, 0.06)
		"lado":
			var sd := 1.0 if randf() < 0.5 else -1.0
			evade_dir = (global_transform.basis.x * sd + global_transform.basis.z * 0.35).normalized()
			_set_state("evade")
			play("p/dodge_r" if sd > 0.0 else "p/dodge_l", 1.15, true, 0.0)
			main.fx.sound("dodge", 0.9)
			main.fx.ghost(self, AURA_COLOR, 0.2)
		"sumir":
			# some e aparece nas costas: quem só aperta atacar leva o troco
			main.fx.ghost(self, AURA_COLOR, 0.3)
			main.fx.ink(global_position, AURA_COLOR)
			global_position = main.player.global_position + main.player.global_transform.basis.z * 1.7
			global_position.y = maxf(global_position.y, main.world.ground(global_position.x, global_position.z))
			face(main.player.global_position - global_position)
			main.fx.ink(global_position, AURA_COLOR)
			main.fx.sound("teleport", 0.85)
			_set_state("evade")
			t = 0.02
			evade_dir = Vector3.ZERO
			main.player.some_t = [0.44, 0.38, 0.32, 0.27][mini(main.player.some_n, 3)]
			main.fx.slowmo(0.5, 0.16)
			main.fx.flash(main.player.bone_at("Head") + Vector3(0, 0.35, 0), Color(1.0, 0.4, 0.3), 0.7)
			if not main.player.warned.has("some"):
				main.player.warned["some"] = true
				main._msg("ATRÁS DE VOCÊ! Esquiva ou Teleporte agora!", 1.4)
			play("p/idle", 1.0, true, 0.0)


# quem ele quer pegar agora. Se o amigo que veio ajudar bate nele, ele vira para o amigo por um tempo
var rival = null
var rival_t := 0.0
func provoca(quem) -> void:
	if quem != null and is_instance_valid(quem) and not dead and state != "caido" and (rival_t <= 0.0 and randf() < 0.55 or rival == quem):
		rival = quem
		rival_t = 4.5


func _de_olho(main, delta: float):
	rival_t -= delta
	if rival_t <= 0.0 or rival == null or not is_instance_valid(rival) or not rival.visible or rival.global_position.distance_to(global_position) > 18.0:
		rival = null
		return main.player
	return rival


func _strike(p, d: Dictionary) -> void:
	var to: Vector3 = p.global_position - global_position
	var n := hit_name()
	if to.length() > d["reach"] or (LIMB.has(n) and not reaches(p, n)):
		return
	to.y = 0.0
	if (-global_transform.basis.z).dot(to.normalized()) < 0.2:
		return
	p.take_hit(dmg * d["mult"], global_position, d["red"], blow_on(p, n, clampf(float(d["mult"]), 0.7, 1.6)) if LIMB.has(n) else {})
	hits = 1


# aberto para contra-ataque
func _cai(forte: bool) -> void:
	_set_state("caido")
	queda_f = 0
	# quem apanhou muito demora mais a achar o chão com as mãos
	queda_t = 0.30 + 0.45 * (1.0 - hp / maxf(max_hp, 1.0)) + (0.30 if forte else 0.0)
	if not boss.is_empty():
		queda_t *= 0.6
	if anim.assigned_animation != "Hit_Knockback":
		play("Hit_Knockback", 1.0, true, 0.10)
	anim.seek(anim.get_animation("Hit_Knockback").length * 0.93, true)


var aguenta := 0           # quantos socos levou armando este golpe
var queda_t := 0.4
var queda_f := 0            # 0 estirado, 1 sentado zonzo, 2 levantando
var arfa_cd := 4.0
func open_up() -> void:
	if dead:
		return
	if is_instance_valid(beam):
		beam.queue_free()
	move = ""
	flash(Color(0, 0, 0, 0))
	_set_state("stagger")
	t = -0.7
	velocity = Vector3.ZERO
	play("p/hurt_gut", 0.6, true, 0.1)


# arremesso com direção: usado na perseguição
func launch(v: Vector3, amount: float, blow := {}) -> void:
	if dead:
		return
	take_damage(amount, true, "", blow)
	if dead:
		velocity = v
		return
	if state == "launched":
		velocity = v
		t = 0.0


func take_damage(amount: float, smash: bool, _kind := "", blow := {}) -> void:
	if dead:
		return
	var main = get_parent()
	if blow.is_empty():
		blow = plain_blow(main.player.global_position, 1.3 if smash else 0.8)
	if state == "evade" and blow["n"] != "":
		return
	if state == "guard" and blow["n"] != "":
		var push_to: Vector3 = blow["dir"]
		push_to.y = 0.0
		if smash:
			main._msg("GUARDA QUEBRADA!", 1.0)
			_set_state("stagger")
			smash = false
			blow["power"] = 1.6
		else:
			hp = maxf(hp - amount * 0.15, 1.0)
			blow["region"] = "guard"
			knock(blow)
			slide = push_to.normalized() * 3.0
			t = maxf(t - 0.2, 0.1)
			main.fx.flash(blow["at"], Color(0.5, 0.8, 1.0), 1.0)
			main.fx.sound("lam_toque" if String(blow["n"]).begins_with("lam_") else "block")
			freeze(0.05, 0.016, blow["dir"])
			main.player.freeze(0.07)
			return
	if main.dentro != null and main.dentro.on:
		amount = main.dentro.segura(self, amount, smash)
	if state == "caido" and hp - amount * 0.45 > 0.0:
		hp -= amount * 0.45
		main.fx.impact(blow["at"], false, blow["dir"])
		main.fx.sound("hit", 0.85)
		knock(blow)
		freeze(0.06, 0.02, blow["dir"])
		main.player.freeze(0.06)
		return
	if String(blow["n"]).begins_with("lam_"):
		main.fx.fio(blow["at"], blow["dir"], main.player.aura_color, 2.0 if smash else 1.4)
	taken += 1
	taken_t = 1.6
	if main.livre.on:
		amount = main.livre.levou(self, amount)
		if state == "recover":
			amount /= 1.5
	var misericordia: bool = main.player.fim_k > 1.0 and main.player.action == "atk"
	if state == "recover":
		amount *= 1.5  # punir na recuperação dá mais dano
	if not boss.is_empty() and not boss.has("fraco"):
		# adiantado em relação à música, ele aguenta mais; no ritmo, o golpe entra inteiro
		var least := clampf(1.0 - song_t / maxf(beat, 0.1), 0.0, 1.0)
		var cheio := amount
		amount *= clampf((hp / max_hp - least) / 0.10, 0.38, 1.0)
		poise += (cheio - amount) * 0.6      # o que a vida não sente, a postura sente
		if least > 0.0:
			amount = minf(amount, maxf(hp - 1.0, 0.0))
	hp -= amount
	cortes = clampf(maxf(cortes, (3.0 if String(blow["n"]).begins_with("lam_") else 2.2) - 3.6 * hp / max_hp), 0.0, 3.0)
	if boss.has("piso"):
		hp = maxf(hp, max_hp * float(boss["piso"]))      # quem decide a hora de parar é ele
	poise += amount
	# pego no meio do próprio ataque: a pancada pesa mais
	var counter: bool = state in ["windup", "swing"] and blow["n"] != ""
	if counter:
		blow["power"] = minf(float(blow["power"]) * 1.35, 1.8)
	main.fx.impact(blow["at"], smash or counter, blow["dir"])
	knock(blow)
	# a sequência sobe de tom: o ouvido sente que está crescendo
	main.fx.sound("heavy" if smash else ("hit" if randf() < 0.5 else "hit2"), 1.0 if smash else 1.0 + 0.028 * minf(main.golpes_n, 12.0))
	if smash:
		main.fx.sound("an_impacto", 1.1, -6.0)
	if randf() < 0.3:
		main.fx.voice("voz_dor1", tone * 0.85, -5.0)
	# o chefe muda de ritmo com a música: segunda parte e refrão final
	if not boss.is_empty() and not boss.has("fraco") and hp > 0.0 and (phase == 1 and hp < max_hp * 0.6 or phase == 2 and hp < max_hp * 0.25):
		phase += 1
		main.boss_phase(self)
		_start("estouro")
		return
	# a fera, acuada, explode uma vez: quem só aperta atacar toma, quem espera pune
	if boss.is_empty() and sty.has("rage") and not furia and hp > 0.0 and hp < max_hp * 0.4 and partido_t <= 0.0:
		furia = true
		poise = 0.0
		main.fx.voice("voz_ki", tone * 0.7, 0.0)
		_start("estouro")
		return
	main.fx.shake(0.3 if smash else 0.08)
	# pausa do impacto só nos dois: leve 0,07 s, pesado 0,18 s; quem apanha treme mais do que quem bate
	var stop: float = 0.18 if smash else (0.035 if main.player.action == "flurry" else lerpf(0.075, 0.145, clampf((float(blow["power"]) - 0.5) / 1.1, 0.0, 1.0)))
	if counter:
		stop *= 1.5
	if misericordia:
		stop = 0.34
		main.fx.explosion(blow["at"], main.player.aura_color, 1.1)
		main.fx.smash_ground(global_position, 3.2)
	if main.player.action == "furia":
		stop = 0.10
	freeze(stop, 0.055 if smash else 0.03, blow["dir"])
	main.ajustes.buzz(60 if misericordia else 42 if smash else 16)
	main.soco_fov(9.0 if misericordia else 5.0 if smash else 1.4)
	if blow["n"] != "" and main.player.action != "furia":
		main.player.freeze(stop)
	var away: Vector3 = global_position - main.player.global_position
	away.y = 0.0
	away = away.normalized()
	if hp <= 0.0:
		dead = true
		if is_instance_valid(beam):
			beam.queue_free()
		velocity = away * 9.0 + Vector3(0, 4, 0)
		flash(Color(0, 0, 0, 0))
		set_aura(false)
		play("Death01", 1.0, true)
		main.on_enemy_defeated(self)
		return
	var armored := state in ["windup", "swing"] and move in ["martelo", "investida", "onda", "estouro", "cadeia", "mergulho"]
	# armando golpe pesado ele aguenta UM soco, mas sente; o segundo desmonta. A muralha aguenta três
	if state in ["windup", "swing"]:
		aguenta += 1
		if boss.is_empty() and not smash:
			if aguenta < (4 if sty.has("armor") else 2):
				if armored or sty.has("armor"):
					var ff: Vector3 = blow["dir"]
					slide = Vector3(ff.x, 0, ff.z) * 1.5
					blow["power"] = float(blow["power"]) * 1.5
					knock(blow)
					if state == "windup":
						t = maxf(t - 0.16, 0.0)      # a pancada atrasa o golpe dele
					return
			else:
				armored = false
				poise = maxf(poise, 31.0)
	if not boss.is_empty():
		# chefe só cambaleia quando a postura quebra
		if misericordia:
			partido_t = 0.0
			flash(Color(0, 0, 0, 0))
		elif poise >= postura_max():
			_quebra()
			return
		else:
			return
	elif partido_t > 0.0 and misericordia:
		partido_t = 0.0
		flash(Color(0, 0, 0, 0))
	elif not smash and poise >= postura_max():
		_quebra()
		return
	if smash:
		move = ""
		flash(Color(0, 0, 0, 0))
		_set_state("launched")
		# cada golpe final manda o corpo para um lado
		var f: Vector3 = blow["dir"]
		match blow["n"]:
			"hammer":
				velocity = away * 6.0 + Vector3(0, 9.0, 0)      # bate no chão e quica
				main.fx.smash_ground(global_position, 2.0)
			"upper":
				velocity = away * 4.0 + Vector3(0, 15.0, 0)
			"kick", "spin":
				velocity = away * 11.0 + Vector3(f.x, 0, f.z) * 9.0 + Vector3(0, 6.0, 0)
			_:
				velocity = away * 19.0 + Vector3(0, 4.0, 0)
		face(-velocity)
		if blow["n"] in ["palm", "knee", "body"] or blow["region"] == "gut":
			play("p/dobrado", 1.0, true, 0.03)      # dobrado em volta do soco, some para trás
		else:
			play("Hit_Knockback", 0.8, true, 0.04)
	elif partido_t > 0.0:
		play_hurt(blow)
	elif not armored and state != "launched" and (poise > 30.0 or state in ["chase", "stagger", "recover", "arfa"]):
		move = ""
		flash(Color(0, 0, 0, 0))
		_set_state("stagger")
		slide = away * (1.6 + 2.6 * float(blow["power"]))
		play_hurt(blow)
