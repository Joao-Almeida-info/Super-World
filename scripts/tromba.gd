extends Node
# O TROMBO. Ninguém mais aparece do nada: alguém vem andando pela estrada, bate o ombro, os dois discutem, se medem andando em roda, e aí começa.
# Quem desvia, passa: ele segue o caminho dele. Quem bate antes de conversar, briga sem conversa.
# vem -> bate -> conversa -> ronda -> (luta comum, kind "emboscada")
const RONDA := 3.6
var main
var fase := ""
var t := 0.0
var foe = null
var estr: Array = []           # a estrada em que ele vem ([] = campo aberto)
var s := 0.0
var sinal := 1.0
var rumo := Vector2.ZERO       # sem estrada: a direção em que ele anda, sempre a mesma
var passou := false
var lado := 1.0
var meio := Vector3.ZERO
var ang := 0.0
var raio := 2.4
var cam: Camera3D
var cam_l := 1.0

# as conversas. "@" é o herói. Tocam em ordem e só repetem depois de passar todas
const FALAS := [
	["Olha por onde anda.", "@Você que veio em cima de mim.", "Vim.", "@Para quê?", "<olha>Para ver se você caía. Você não caiu.", "Então você serve."],
	["<susto>Opa. Desculpa, {moço|moça}.", "@Tranquilo.", "@...Devolve.", "<ombros>Devolve o quê?", "@A minha bolsa. Tá na sua manga.", "<coca>Você foi {o primeiro|a primeira} que percebeu esta semana."],
	["<olha>Você derrubou o meu pão.", "@Que pão?", "O que eu ia comprar com o dinheiro que você vai me dar."],
	["@Foi mal. Não te vi.", "Ninguém vê.", "<triste>Nove anos cobrando nesta estrada, e ninguém olha na minha cara.", "@Tô olhando.", "Agora é tarde. Já me mandaram te levar."],
	["Esta estrada é de quem?", "@De quem anda.", "<nega>Errou. Agora custa.", "@Quanto?", "<ombros>Quanto você tem?", "@Pressa."],
	["Por favor, só me acompanha.", "@Não.", "<triste>Se eu voltar sem ninguém, quem vai na carroça sou eu.", "@Então não volta.", "Eles sabem onde a minha mãe mora."],
	["Ei. Eu conheço você.", "@Acho que não.", "Você me bateu. Eu e mais dois.", "@Não lembro.", "<olha>Pois é. Eu lembro todo dia."],
	["<ri>Olha só. Veio {sozinho|sozinha}.", "@Você também.", "...", "@Cadê os outros?", "<coca>Atrasaram."]]


func on() -> bool:
	return fase != ""


# um lugar na estrada, lá na frente, de onde ele possa vir andando. false: aqui não dá
func chama() -> bool:
	var w = main.world
	var pl = main.player
	if on() or main.online.ligado() and main.online.duelo != "" or not pl.grounded or pl.flying or main.dentro != null or main.agua.swim:
		return false
	var a: Vector2 = w.to_abs(pl.global_position)
	var v := Vector2(pl.velocity.x, pl.velocity.z)
	var fr := v.normalized() if v.length() > 0.5 else Vector2(-pl.global_transform.basis.z.x, -pl.global_transform.basis.z.z).normalized()
	estr = []
	for e in w.trilhas(a, 16.0):
		if w.na_trilha(a, e) < 9.0:
			estr = e
			break
	var p := a + fr * 62.0
	if not estr.is_empty():
		var u: Vector2 = (estr[1] - estr[0]).normalized()
		var s0: float = (a - (estr[0] as Vector2)).dot(u)
		sinal = 1.0 if u.dot(fr) >= 0.0 else -1.0
		s = s0 + sinal * 66.0
		if s < 4.0 or s > (estr[1] - estr[0]).length() - 4.0:
			estr = []
		else:
			p = w.trilha_em(estr, s, 0.8)[0]
	var h: float = w.height(p.x, p.y)
	if h < 3.0 or absf(h - w.height(a.x, a.y)) > 22.0 or w.is_water(p.x - w.ox, p.y - w.oz) or not main.places.inside(Vector3(p.x - w.ox, h, p.y - w.oz), 40.0).is_empty():
		return false
	rumo = (a - p).normalized()
	main._spawn_enemy({}, true)
	foe = main.enemy
	main.enemy = null
	foe.roteiro = self
	foe.who = "Cobrador"
	foe.global_position = Vector3(p.x - w.ox, h, p.y - w.oz)
	foe.face(Vector3(rumo.x, 0, rumo.y))
	foe.velocity = Vector3.ZERO
	fase = "vem"
	t = 0.0
	passou = false
	return true


# o corpo dele, enquanto a luta não começa. Chamado pelo passo do inimigo
func corpo(e, delta: float) -> void:
	var pl = main.player
	var w = main.world
	if fase == "vem":
		var a: Vector2 = w.to_abs(e.global_position)
		var d: Vector3 = pl.global_position - e.global_position
		d.y = 0.0
		var dist := d.length()
		var v := 1.75
		var dir := rumo
		if not estr.is_empty():
			var u: Vector2 = (estr[1] - estr[0]).normalized()
			s = (a - (estr[0] as Vector2)).dot(u)
			var q: Array = w.trilha_em(estr, clampf(s - sinal * 4.0, 1.0, (estr[1] - estr[0]).length() - 1.0), 0.8)
			dir = ((q[0] as Vector2) - a).normalized()
		if not passou and dist < 26.0 and absf(pl.global_position.y - e.global_position.y) < 2.5:
			# mira o ombro, não o peito: quem quer trombar finge que não viu
			var n := d / maxf(dist, 0.01)
			var alvo: Vector3 = pl.global_position + n.cross(Vector3.UP) * 0.40
			# quem anda, ele encontra mais adiante
			var pv := Vector3(pl.velocity.x, 0, pl.velocity.z).limit_length(6.0)
			alvo += pv * clampf(dist / (v + pv.length() + 0.5), 0.0, 2.5) * 0.7
			var g: Vector3 = alvo - e.global_position
			dir = Vector2(g.x, g.z).normalized()
			v = 2.0
			e.gaze = Vector3.INF if dist > 4.0 else pl.global_position + Vector3(0, 1.4, 0)
			if Vector2(dir.x, dir.y).dot(Vector2(-e.global_transform.basis.z.x, -e.global_transform.basis.z.z)) < -0.2 and dist > 1.6:
				passou = true        # a pessoa desviou: ele não corre atrás
		var d3 := Vector3(dir.x, 0, dir.y)
		e.turn(d3, delta, 4.0)
		e.velocity.x = lerpf(e.velocity.x, d3.x * v, 1.0 - exp(-8.0 * delta))
		e.velocity.z = lerpf(e.velocity.z, d3.z * v, 1.0 - exp(-8.0 * delta))
		e.velocity.y = 0.0 if e.grounded else e.velocity.y - 14.0 * delta
		e.walk_anim(v)
		e.feel = ""
		e.move_on_world(w)
	elif fase == "bate" or fase == "ronda":
		e.velocity.y = 0.0
	e.update_aura(delta)


func _process(delta: float) -> void:
	if fase == "":
		return
	t += delta
	var pl = main.player
	if not is_instance_valid(foe) or not main.started or pl.dead or main.masmorra != null or main.espaco.on or main.mode != "jogo":
		_larga()
		return
	match fase:
		"vem":
			_vem()
		"bate":
			_bate(delta)
		"ronda":
			_ronda(delta)


func _vem() -> void:
	var pl = main.player
	if main.talking:
		return
	var d: Vector3 = pl.global_position - foe.global_position
	var dist := Vector2(d.x, d.z).length()
	# apanhou antes de abrir a boca
	if pl.action in ["atk", "flurry", "beam", "corte_ki"] and dist < 3.2:
		_luta(false)
		return
	if dist < 0.98 and absf(d.y) < 1.2 and not pl.flying and pl.action in ["", "brake", "land"]:
		_encosta()
		return
	if dist > 150.0 or (passou or dist > 95.0) and dist > 45.0 and not _visto() or t > 150.0 and not _visto():
		_larga()


func _visto() -> bool:
	var c: Camera3D = main.camera
	var p: Vector3 = foe.global_position + Vector3(0, 1.0, 0)
	return c.is_position_in_frustum(p) and c.global_position.distance_to(p) < 220.0


func _encosta() -> void:
	var pl = main.player
	fase = "bate"
	t = 0.0
	main._free_touch()
	var d: Vector3 = foe.global_position - pl.global_position
	d.y = 0.0
	d = d.normalized()
	# em que ombro foi: decide para que lado cada um gira
	lado = 1.0 if d.dot(pl.global_transform.basis.x) > 0.0 else -1.0
	var fr: Vector3 = -pl.global_transform.basis.z
	if fr.dot(d) < 0.2:
		pl.face(d)
	pl.velocity = Vector3.ZERO
	pl.start_action("tromba", 9.0)
	pl.play("p/tromba_r" if lado > 0.0 else "p/tromba_l", 1.0, true, 0.05)
	var lf := 1.0 if (-d).dot(foe.global_transform.basis.x) > 0.0 else -1.0
	foe.play("p/tromba_r" if lf > 0.0 else "p/tromba_l", 0.9, true, 0.05)
	meio = d
	# de lado, na altura do ombro, só enquanto dura o tranco
	var c: Vector3 = (pl.global_position + foe.global_position) * 0.5
	pl.raiva.corta(c - d.cross(Vector3.UP) * lado * 2.7 - d * 0.5 + Vector3(0, 1.45, 0), c + Vector3(0, 1.22, 0), 46.0, 0.95)
	main.fx.sound("corpo", 1.15, -2.0)
	main.fx.sound("pano", 0.9, -4.0)
	main.fx.voice("voz_dor1", pl.tone, -9.0)
	main.fx.shake(0.12)
	main.fx.dust(pl.global_position, 3, 0.5)
	main.ajustes.buzz(45)


# os dois passam um pelo outro com o tranco e só então viram
func _bate(delta: float) -> void:
	var pl = main.player
	var w = main.world
	var perp := meio.cross(Vector3.UP) * lado
	var k := exp(-t * 5.0) * delta
	pl.velocity = Vector3.ZERO
	pl.global_position += (meio * 0.9 - perp * 1.5) * k
	foe.global_position += (-meio * 2.6 + perp * 1.9) * k
	# o tranco passou: os dois abrem um passo para se olhar
	var ab: Vector3 = foe.global_position - pl.global_position
	ab.y = 0.0
	if t > 0.40 and ab.length() < 1.45:
		var p := ab.normalized() * 1.1 * delta
		pl.global_position -= p * 0.5
		foe.global_position += p * 0.9
	for a in [pl, foe]:
		a.global_position.y = w.ground(a.global_position.x, a.global_position.z)
	if t > 0.55:
		for q in [[pl, foe], [foe, pl]]:
			var d: Vector3 = q[1].global_position - q[0].global_position
			d.y = 0.0
			q[0].turn(d, delta, 7.0)
			q[0].gaze = q[1].global_position + Vector3(0, 1.5, 0)
	if t > 1.05:
		fase = "conversa"
		_conversa()


func _conversa() -> void:
	var pl = main.player
	pl.action = ""
	main.use_now = {"kind": "", "id": "", "npc": foe, "label": ""}
	var n: int = int(main.progress.n.get("trombos", 0))
	var i := n % FALAS.size()
	# esta só vale para quem já bateu em alguém
	if i == 6 and main.wins < 3 and main.aventura.count("vitorias") < 3:
		n += 1
		i = n % FALAS.size()
	main.progress.n["trombos"] = n + 1
	await main._say(foe.who, FALAS[i])
	main.use_now = {}
	if fase != "conversa":
		return
	if not is_instance_valid(foe) or pl.dead:
		_larga()
		return
	_comeca_ronda()


# ------------------------------------------------------------------ os dois andam em roda, sem tirar o olho
func _comeca_ronda() -> void:
	var pl = main.player
	fase = "ronda"
	t = 0.0
	main._free_touch()
	main.enemy = foe
	main.fight = {"id": "", "kind": "emboscada", "left": 0}
	main.locked = true
	meio = (pl.global_position + foe.global_position) * 0.5
	var d: Vector3 = pl.global_position - meio
	ang = atan2(d.z, d.x)
	ang0 = ang
	raio = maxf(Vector2(d.x, d.z).length(), 0.6)
	lado = 1.0 if randf() < 0.5 else -1.0
	pl.start_action("tromba", 99.0)
	pl.invul = 0.5
	cam = Camera3D.new()
	cam.near = 0.06
	cam.far = main.camera.far
	add_child(cam)
	# a câmera fica do lado de fora da roda, no lado mais aberto
	cam_l = 1.0
	var c1 := _cam_em(0.0)
	cam_l = -1.0
	var c2 := _cam_em(0.0)
	var w = main.world
	cam_l = 1.0 if w.ground(c1.x, c1.z) <= w.ground(c2.x, c2.z) else -1.0
	_cam(0.0)
	cam.make_current()
	main.fx.sound("an_batida", 0.8, -4.0)


func _cam_em(u: float) -> Vector3:
	# acompanha a roda um pouco atrasada: o fundo corre e ninguém tampa ninguém
	var a := ang0 + (ang - ang0) * 0.80 + cam_l * PI * 0.5
	return meio + Vector3(cos(a), 0, sin(a)) * lerpf(5.6, 4.7, u) + Vector3(0, lerpf(0.75, 1.15, u), 0)


var ang0 := 0.0
func _cam(u: float) -> void:
	var p := _cam_em(u)
	p.y = maxf(p.y, main.world.ground(p.x, p.z) + 0.45)
	cam.global_position = p
	cam.fov = lerpf(46.0, 42.0, u)
	cam.look_at(meio + Vector3(0, 1.02, 0))


func _ronda(delta: float) -> void:
	var pl = main.player
	var w = main.world
	# quem tem pressa ataca: a roda acaba na hora
	if t > 0.9 and main.btn["atk"] or t >= RONDA:
		_luta(true)
		return
	var u := clampf(t / RONDA, 0.0, 1.0)
	raio = lerpf(raio, 2.15, 1.0 - exp(-2.4 * delta))
	# um passo, uma parada, outro passo: gente que se mede não anda em compasso
	var anda := (0.30 + 0.70 * smoothstep(-0.55, 0.15, sin(t * 3.1 + 0.6))) * smoothstep(0.0, 0.5, t) * 0.62
	ang += lado * anda * delta
	var i := 0
	for a in [pl, foe]:
		var g := ang + PI * i
		var p := meio + Vector3(cos(g), 0, sin(g)) * raio
		p.y = w.ground(p.x, p.z)
		var v: Vector3 = (p - a.global_position) / maxf(delta, 0.001)
		v.y = 0.0
		a.velocity = v.limit_length(3.0)
		a.global_position = p
		var d := meio - p
		d.y = 0.0
		a.turn(d, delta, 9.0)
		a.play_guard_step()
		a.gaze = [foe, pl][i].global_position + Vector3(0, 1.45, 0)
		i += 1
	foe.feel = "focus"
	pl.invul = 0.3
	_cam(u)


func _luta(com_ronda: bool) -> void:
	var pl = main.player
	var e = foe
	fase = ""
	foe = null
	if cam:
		cam.queue_free()
		cam = null
	main.camera.make_current()
	main.enemy = e
	main.fight = {"id": "", "kind": "emboscada", "left": 0}
	main.locked = true
	e.roteiro = null
	e._set_state("chase")
	e.cooldown = randf_range(0.25, 0.7) if com_ronda else 1.0
	if pl.action == "tromba":
		pl.action = ""
	pl.invul = 0.25
	if com_ronda:
		var fr: Vector3 = e.global_position - pl.global_position
		pl.face(fr)
		main.cam_yaw = atan2(-fr.x, -fr.z)
		main.cam_focus = pl.global_position + Vector3(0, 1.4, 0)
		main.fx.voice("voz_impeto", e.tone, -3.0)


# foi embora, ou a pessoa foi
func _larga() -> void:
	var era := fase
	fase = ""
	if cam:
		cam.queue_free()
		cam = null
		main.camera.make_current()
	if main.player.action == "tromba":
		main.player.action = ""
	if is_instance_valid(foe):
		if main.enemy == foe:
			main.enemy = null
		foe.queue_free()
	if era == "ronda":
		main.fight = {}
	foe = null
