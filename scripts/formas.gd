extends RefCounted
# TRANSFORMAR. Um botão, uma regra: gasta ki enquanto está ligada; acabou o ki, acabou a forma.
# O grau (dons.gd) manda na cena inteira: quanto tempo, quantas vezes a força trava, quantos cortes de câmera, quanto o mundo sente.
# Tocar de novo no meio da cena adianta até a hora de romper. Tocar ligada, volta ao normal.
const Dons = preload("res://scripts/dons.gd")
const FP = preload("res://scripts/formas_poses.gd")
var p
var id := ""                # a que está ligada ("" nenhuma)
var vem := ""               # a que está nascendo
var ct := 0.0               # relógio da cena
var rompeu := false
var fraco := 0.0            # segundos de cansaço depois
var cor := Color.WHITE
var cam: Camera3D
var plano := -1
var treme := 0.0
var som: AudioStreamPlayer
var chao_t := 0.0
var raio_t := 2.0
var pedras: MultiMeshInstance3D
var ps: Array = []
var ps_v := 0.0
var provando := false       # o espelho do menu mostra a forma sem ligar
var tela := 0.0


func _init(quem) -> void:
	p = quem


func on() -> bool:
	return id != ""


func cena() -> bool:
	return vem != ""


func de() -> Dictionary:
	return Dons.FORMAS[id] if id != "" else {}


func grau() -> int:
	return int(Dons.FORMAS[id if id != "" else vem]["grau"]) if id + vem != "" else 0


func forca() -> float:
	return float(de()["forca"]) if on() else (0.8 if fraco > 0.0 else 1.0)


func veloz() -> float:
	return float(de()["veloz"]) if on() else (0.78 if fraco > 0.0 else 1.0)


func casca() -> float:
	return float(de()["casca"]) if on() else 1.0


# quando a boca abre e fecha, por grau, no relógio da cena. O grito 5 foi cortado nestes tempos (tools/grito_ki.py): mudou aqui, rode lá
# [abre, começa a fechar, fechou]: um fôlego só por cena
const BOCA := {1: [0.60, 1.55, 2.10], 2: [1.02, 2.45, 2.85], 3: [1.90, 3.75, 4.28], 4: [2.05, 5.00, 5.80], 5: [0.30, 6.59, 6.59]}
# o rosto da cena: dente cerrado enquanto segura, garganta aberta quando rompe
func cara() -> String:
	if not cena():
		return "focus" if on() and grau() == 5 else ""
	var g := grau()
	var q: Array = BOCA[g]
	if ct >= q[0] and ct < q[2]:
		return "berro" if ct < q[1] else "yell"      # a nota desce e o queixo vem junto
	if g == 5:
		return "" if ct < 8.0 else "rage"
	return "effort" if ct < FP.ROMPE[g] else "focus"


func tam_aura() -> float:
	return [0.0, 0.42, 0.66, 0.74, 0.92, 1.12][grau()] if on() else 0.0


# quanto do ki a pessoa precisa ter para começar
const PEDE := 0.5
func pronto() -> float:
	return clampf(p.ki / (p.max_ki * PEDE), 0.0, 1.0) if not on() else p.ki / p.max_ki


func botao() -> void:
	var main = p.get_parent()
	if cena():
		if not rompeu and ct > 0.5:
			_adianta()
		return
	if on():
		volta(false)
		return
	var qual: String = main.progress.forma
	if p.raiva.on() and qual != "":
		main._msg("Com raiva ele não se controla. Espera passar", 1.4)
		return
	if qual == "" or p.dead or main.clash or p.falling or p.action in ["hurt", "beam", "takeoff", "leap", "poder"] or p.raiva.on():
		return
	if p.ki < p.max_ki * PEDE:
		main._msg("Falta ki: segure Ki até a metade", 1.4)
		main.fx.sound("lam_toque", 0.6, -10.0)
		return
	comeca(qual)


func comeca(qual: String) -> void:
	var main = p.get_parent()
	vem = qual
	ct = 0.0
	rompeu = false
	plano = -1
	chao_t = 0.0
	raio_t = 1.2
	var g := grau()
	var d := Dons.FORMAS[qual] as Dictionary
	cor = d["cor"] if (d["cor"] as Color).a > 0.0 else p.aura_color
	p.show_body(true)
	p.velocity = Vector3.ZERO
	p.start_action("forma", FP.FIM[g] + 0.4)
	p.play("p/forma_%d" % g, 1.0, true, 0.12)
	p.gesto = ""
	main.fx.sound("ki_abre", 1.1 - 0.06 * g, -2.0)
	if g >= 2:
		_afasta(4.5 + g)
	if g == 5:
		main.ajustes.calada = true
		main.ajustes.now = "?"
		for q in main.ajustes.players:
			if is_instance_valid(q):
				q.stop()
		_toca("presenca" if int(p.look.get("sex", 0)) == 0 else "presenca_sem", 15.784)
		if int(p.look.get("sex", 0)) != 0:
			main.fx.voice("voz_impeto", p.tone, 2.0)
	elif p.garganta():
		p.grita("grito_forma_%d" % g)
	elif g >= 2:
		main.fx.voice("voz_golpe3", p.tone * 0.9, -2.0)
	# contra um amigo ninguém fica cinco segundos parado olhando
	if is_instance_valid(main.enemy) and main.enemy.get("remoto") == true and g > 1:
		_adianta()


func _toca(nome: String, laco := -1.0) -> void:
	if som == null:
		som = AudioStreamPlayer.new()
		som.bus = "Efeitos"
		p.add_child(som)
	var s: AudioStreamOggVorbis = load("res://music/%s.ogg" % nome).duplicate()
	s.loop = laco >= 0.0
	s.loop_offset = maxf(laco, 0.0)
	som.stream = s
	som.volume_db = -1.0
	som.pitch_scale = 1.0
	som.play()


func _adianta() -> void:
	var g := grau()
	var falta: float = FP.ROMPE[g] - 0.12 - ct
	if falta <= 0.0:
		return
	ct += falta
	p.t += falta
	p.anim.seek(ct, true)
	if g == 5 and som:
		som.seek(ct)
	elif p.grito_n != "":
		p.goela.seek(ct)


# quem está na frente é empurrado e segura a guarda: ninguém bate em quem está nascendo, mas também ninguém finge que não viu
func _afasta(longe: float) -> void:
	var main = p.get_parent()
	var e = main.enemy
	if not is_instance_valid(e) or e.dead or e.get("remoto") == true or e.roteiro != null:
		return
	var s := Susto.new()
	s.f = self
	s.longe = longe
	e.roteiro = s


class Susto extends RefCounted:
	var f
	var longe := 7.0
	var t := 0.0
	var depois := 0.0
	var fez := ""
	func corpo(e, delta: float) -> void:
		var pl = f.p
		var d: Vector3 = e.global_position - pl.global_position
		d.y = 0.0
		var dist := d.length()
		t += delta
		e.turn(-d.normalized(), delta, 6.0)
		var anda := 0.0
		if f.cena():
			anda = clampf((longe - dist) * 1.6, 0.0, 5.0)
		else:
			depois += delta
		e.velocity.x = d.normalized().x * anda
		e.velocity.z = d.normalized().z * anda
		e.velocity.y = 0.0 if e.grounded else e.velocity.y - 14.0 * delta
		if pl.flying:
			e.velocity.y = (pl.global_position.y - e.global_position.y) * 1.5
		var faz := "p/block"
		var chefe: bool = not e.boss.is_empty() and not e.boss.has("fraco")
		if not f.cena() and f.grau() == 5 and not chefe:
			faz = "p/a_joelho"       # quem é fraco perde a perna
		if fez != faz:
			fez = faz
			e.play(faz, 1.0, true, 0.16)
		if e.anim.assigned_animation == "p/a_joelho" and e.anim.current_animation_position > 0.95:
			e.anim.speed_scale = 0.25
		e.feel = "wow"
		e.move_on_world(pl.get_parent().world)
		e.apply_lean(delta, 1.0)
		e.update_aura(delta)
		var fim: float = (4.5 if not chefe else 0.9) if f.grau() == 5 else 0.25
		if depois > fim or e.taken_t > 0.0 or t > 14.0 or (not f.cena() and not f.on()):
			e.roteiro = null
			e.feel = ""
			e.anim.speed_scale = 1.0
			e.cooldown = maxf(e.cooldown, 0.5)
			if f.grau() == 5 and chefe:
				e.postura(e.postura_max() * 0.35)      # o chefe aguenta, mas a guarda abre


# ---------- a cena
func acao(delta: float) -> void:
	var main = p.get_parent()
	var g := grau()
	if not cena():
		p.action = ""
		return
	ct += delta
	p.velocity = Vector3.ZERO if p.grounded or p.flying else Vector3(0, p.velocity.y - 14.0 * delta, 0)
	p.invul = maxf(p.invul, 0.35)
	var rompe: float = FP.ROMPE[g]
	var u := clampf(ct / rompe, 0.0, 1.0)
	if is_instance_valid(main.enemy) and not main.enemy.dead:
		p.face(main.enemy.global_position - p.global_position)
	# o que o mundo sente, aos poucos
	var peso: float = [0.0, 0.0, 0.25, 0.60, 0.85, 1.0][g]
	main.world.escuro = move_toward(main.world.escuro, peso * smoothstep(0.1, 0.9, u) if not rompeu else peso * (0.55 if g < 5 else 0.85), delta * (0.9 if g < 5 else 0.45))
	treme = (0.0 if g < 2 else 0.006 + 0.010 * u * u * g * 0.5) if not rompeu else maxf(0.0, treme - delta * 0.06)
	chao_t -= delta
	if p.grounded and not rompeu and chao_t <= 0.0 and ct > (4.1 if g == 5 else rompe * 0.3):
		chao_t = [9.0, 0.5, 0.40, 0.34, 0.30, 0.19][g]
		var a := randf() * TAU
		var r := randf_range(1.3, 2.0 + 0.5 * g * u)
		var o: Vector3 = p.global_position + Vector3(cos(a), 0, sin(a)) * r
		main.fx.dust(o, 2, 1.0 + 0.3 * g)
		if g >= 3:
			main.fx.sound("crack", randf_range(0.8, 1.1), -8.0 + 1.5 * g * u - 4.0)
			main.fx.debris(o, 2, 2.0 + g * 0.6, 0.4)
	if g >= 3 or g == 2 and u > 0.5:
		_pedras(delta, u)
	if g >= 3 and not rompeu and not (plano >= 0 and _planos(g)[plano][4] is String):
		p.crackle(delta, u * (0.35 + 0.13 * g), cor)
	# relâmpago: o dia volta por um instante
	raio_t -= delta
	main.world.raio = maxf(0.0, main.world.raio - delta * 5.0)
	if g >= 3 and raio_t <= 0.0 and not rompeu and ct > rompe * (0.62 if g == 5 else 0.4):
		raio_t = randf_range(0.55, 1.1)
		main.world.raio = 0.75
		main.fx.sound("raio", randf_range(0.7, 0.95), -6.0 if g < 5 else -10.0)
	if not rompeu and ct >= rompe:
		_rompe()
	if g == 5 and rompeu and fez5 and ct >= 8.04:
		fez5 = false
		_cai5()
	_camera(delta)
	if ct >= FP.FIM[g]:
		_acaba()


var fez5 := false
func _rompe() -> void:
	var main = p.get_parent()
	var g := grau()
	rompeu = true
	var o: Vector3 = p.global_position
	if g < 5:
		_liga()
		main.fx.slowmo([0, 0.5, 0.35, 0.28, 0.22][g], [0, 0.10, 0.22, 0.30, 0.42][g])
		main.fx.sound("boom", 1.15 - 0.1 * g, 0.5 * g)
		if not p.garganta():
			main.fx.voice("voz_ki" if g == 1 else "voz_impeto", p.tone, float(g))
		main.fx.explosion(o + Vector3(0, 0.9, 0), cor, 0.35 + 0.12 * g)
		if p.grounded and g >= 2:
			main.fx.smash_ground(o, 1.0 + 0.7 * g)
		for i in 1 + g / 2:
			main.fx.ring(o + Vector3(0, 0.25 + 0.5 * i, 0), Color(cor, 0.8 - 0.25 * i), 5.0 + 3.0 * g - 2.0 * i, 0.55 + 0.1 * i)
		main.fx.shake(0.25 + 0.22 * g)
		main.world.raio = 0.12 * g if g >= 3 else 0.0
		main.ajustes.buzz(40 + 30 * g)
		p.vento_forma = 1.0
		if g >= 3:
			main.fx.sound("raio", 0.8, 1.0)
			main.fx.sound("sonic", 0.7, -2.0)
	else:
		# a garganta solta: nada explode. O ar para, a pedra fica no alto, e só o eco anda
		fez5 = true
		main.fx.ring(o + Vector3(0, 0.25, 0), Color(1, 1, 1, 0.16), 11.0, 1.3)
		main.ajustes.buzz(40)
		p.vento_forma = 1.0
	_solta_pedras(g < 5)


# a presença cai: o gancho entra, a pedra despenca, e quem é fraco dobra o joelho
func _cai5() -> void:
	var main = p.get_parent()
	var o: Vector3 = p.global_position
	_liga()
	main.fx.explosion(o + Vector3(0, 0.9, 0), cor, 0.79)
	if p.grounded:
		main.fx.smash_ground(o, 2.6)
	for i in 3:
		main.fx.ring(o + Vector3(0, 0.25 + 0.7 * i, 0), Color(cor, 0.85 - 0.25 * i), 24.0 - 5.0 * i, 0.8 + 0.15 * i)
	main.fx.shake(1.2)
	main.world.raio = 1.0
	main.ajustes.buzz(180)
	p.vento_forma = 1.0
	_solta_pedras(true)


func _liga() -> void:
	id = vem
	pinta(id, cor)
	var main = p.get_parent()
	if main.painel and is_instance_valid(main.online):
		pass


# a cara de cada uma. O cabelo nunca vira ouro: fica a cor dele, e é a ponta que acende
func pinta(qual: String, c: Color) -> void:
	var g: int = Dons.FORMAS[qual]["grau"]
	var corpo: int = [0, 0, 1, 1, 2, 1][g]
	p.set_form(corpo, c)
	if g in [2, 3, 5]:
		var base: Color = p.base_hair if g != 5 else p.base_hair.darkened(0.55)
		for m in p.hair_mats:
			m.set_shader_parameter("color", base.lerp(c, 0.16 if g == 2 else 0.30 if g == 3 else 0.0))
			m.set_shader_parameter("tip", Color(c.lightened(0.25 if g != 3 else 0.55), 1.0))
			m.set_shader_parameter("glow", Color(c.r, c.g, c.b, 0.16 if g != 3 else 0.28))
		p.face_mat.set_shader_parameter("brow", base.darkened(0.45))
	elif g == 1:
		p.hair_glow(Color(c.r, c.g, c.b, 0.20))
	p.eyes_lit = g >= 3
	p.face_mat.set_shader_parameter("shine", 1.0 if g >= 3 else 0.0)


func _acaba() -> void:
	vem = ""
	p.action = ""
	var main = p.get_parent()
	_sai_camera()
	p.ki = maxf(p.ki, p.max_ki * 0.5)
	main._msg("", 0.0)
	p.feel = ""


# ligada
func passo(delta: float) -> void:
	var main = p.get_parent()
	p.vento_forma = maxf(0.0, p.vento_forma - delta * (0.9 if not cena() else 0.5))
	if cena() and p.action != "forma":
		# uma cena da história tomou o corpo no meio
		vem = ""
		_sai_camera()
		_solta_pedras(true)
		p.cala_grito()
		_cala(false)
	if not cena():
		_pedras_caem(delta)
		var fundo := 0.5 if on() and grau() == 5 else 0.0
		if main.world.escuro != fundo:
			main.world.escuro = move_toward(main.world.escuro, fundo, delta * 0.5)
		main.world.raio = maxf(0.0, main.world.raio - delta * 5.0)
	if fraco > 0.0:
		fraco -= delta
	if not on():
		return
	p.ki = maxf(0.0, p.ki - p.max_ki / float(de()["dura"]) * delta)
	if p.dead or main.talking or p.ki <= 0.0:
		volta(p.ki <= 0.0 and not p.dead)
		return
	if grau() >= 4 and p.grounded and not cena():
		# o chão sente mesmo parado
		chao_t -= delta
		if chao_t <= 0.0:
			chao_t = randf_range(0.5, 1.1)
			var a := randf() * TAU
			main.fx.dust(p.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 1.4), 2, 1.2)
			if grau() == 5:
				main.fx.debris(p.global_position, 1, 3.0, 1.2)


func volta(acabou: bool) -> void:
	if id == "":
		return
	var main = p.get_parent()
	var g := grau()
	id = ""
	p.eyes_lit = false
	p.set_form(0)
	p.hair_glow(Color(0, 0, 0, 0))
	p.face_mat.set_shader_parameter("eye_style", float(p.look.get("eyes", 0)))
	_cala(true)
	main.fx.sound("desliga", 0.8, -4.0)
	if acabou:
		fraco = 1.5 + 1.0 * g
		main._msg("O ki acabou", 1.4)
		if p.grounded and p.action == "" and g >= 2:
			p.start_action("sem_ki", 1.3)
			p.play("p/forma_cai", 1.0, true, 0.1)
			main.fx.voice("voz_dor1", p.tone * 0.95, -6.0)


# a história, a morte e o menu limpam tudo de uma vez
func zera() -> void:
	id = ""
	vem = ""
	fraco = 0.0
	p.cala_grito(0.05)
	_sai_camera()
	_cala(false)
	_solta_pedras(false)
	var w = p.get_parent().world
	w.escuro = 0.0
	w.raio = 0.0


func _cala(com_fim: bool) -> void:
	if som == null or not som.playing:
		return
	if com_fim:
		_toca("presenca_fim")
	else:
		som.stop()
	var main = p.get_parent()
	main.ajustes.calada = false


# ---------- pedrinhas que sobem devagar e ficam no alto; quando rompe, despencam
func _pedras(delta: float, u: float) -> void:
	var main = p.get_parent()
	if not p.grounded:
		return
	if pedras == null:
		pedras = MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = main.fx.chip()
		mm.instance_count = 44
		for i in 44:
			mm.set_instance_color(i, Color(1.7, 1.62, 1.5))
		pedras.multimesh = mm
		pedras.material_override = main.world.prop_mat
		pedras.top_level = true
		pedras.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
		pedras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(pedras)
	if ps.is_empty():
		pedras.global_transform = Transform3D(Basis.IDENTITY, p.global_position)
		pedras.visible = true
		ps_v = 0.0
		var n: int = [0, 0, 14, 24, 36, 44][grau()]
		for i in 44:
			var a := randf() * TAU
			var r := sqrt(randf()) * (1.6 + 0.9 * grau()) + 0.55
			var s := randf_range(0.03, 0.13) * (1.0 if i < n else 0.0)
			if i % 9 == 0 and i < n and grau() >= 4:
				s *= 1.9
			var q := Vector3(cos(a) * r, 0.0, sin(a) * r)
			q.y = main.world.ground(p.global_position.x + q.x, p.global_position.z + q.z) - p.global_position.y - 0.05
			ps.append({"p": q, "chao": q.y, "alto": randf_range(0.3, 1.3 + 0.35 * grau()), "s": s, "r": Vector3(randf(), randf(), randf()) * TAU, "w": Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 1.6, "de": randf() * 0.5})
	for q in ps:
		var k: float = smoothstep(q["de"], minf(q["de"] + 0.55, 1.0), u)
		q["p"].y = lerpf(q["p"].y, q["chao"] + k * q["alto"] + 0.04 * sin(ct * 2.0 + q["r"].x), 1.0 - exp(-3.5 * delta))
		q["r"] += q["w"] * delta * k
	_poe_pedras()


func _poe_pedras() -> void:
	for i in ps.size():
		var q: Dictionary = ps[i]
		var s: float = maxf(q["s"], 0.0001)
		pedras.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(q["r"]).scaled(Vector3(s, s * 0.8, s)), q["p"]))


var caindo := 0.0
func _solta_pedras(com_forca: bool) -> void:
	if ps.is_empty():
		return
	if grau() == 5 and cena() and rompeu and fez5:
		return        # no silêncio elas ficam onde estão
	caindo = 1.4
	for q in ps:
		q["v"] = (q["p"] * Vector3(1, 0, 1)).normalized() * (randf_range(3.0, 8.0) if com_forca else 0.0) + Vector3(0, randf_range(0.0, 3.0) if com_forca else 0.0, 0)


func _pedras_caem(delta: float) -> void:
	if caindo <= 0.0 or ps.is_empty():
		return
	caindo -= delta
	for q in ps:
		q["v"].y -= 16.0 * delta
		q["p"] += q["v"] * delta
		if q["p"].y < q["chao"]:
			q["p"].y = q["chao"]
			q["v"] = q["v"] * Vector3(0.45, -0.32, 0.45)      # quica e perde força
		q["s"] = maxf(0.0, q["s"] - delta * 0.10 * smoothstep(0.7, 0.0, caindo))
	_poe_pedras()
	if caindo <= 0.0:
		ps.clear()
		pedras.visible = false


# ---------- câmera: cada grau tem a sua lista de planos
# [de, até, olho de onde, olho para onde, para o quê (altura ou osso), lente]. Lugares em volta dele: x direita, y altura, z frente
const V := "hand_r"
func _planos(g: int) -> Array:
	match g:
		2:
			return [[0.0, 1.66, Vector3(1.25, 0.45, 2.5), Vector3(0.55, 0.35, 1.9), 1.10, 46.0], [1.66, 9.0, Vector3(-1.3, 0.30, 2.5), Vector3(-2.0, 0.55, 3.7), 1.15, 56.0]]
		3:
			return [[0.0, 0.95, Vector3(-0.75, 0.10, 0.55), Vector3(-0.60, 0.05, 0.42), "hand_r", 38.0], [0.95, 2.0, Vector3(1.5, 0.30, 2.1), Vector3(0.9, 0.25, 1.9), 1.15, 46.0],
				[2.0, 2.78, Vector3(0.62, 0.02, 0.50), Vector3(0.45, -0.02, 0.60), "Head", 36.0], [2.78, 9.0, Vector3(-1.5, 0.30, 2.5), Vector3(-2.2, 0.55, 3.3), 1.20, 54.0]]
		4:
			return [[0.0, 1.0, Vector3(1.1, 0.10, 1.3), Vector3(0.7, 0.08, 1.1), 0.22, 42.0], [1.0, 1.95, Vector3(-0.72, 0.12, 0.55), Vector3(-0.55, 0.05, 0.42), "hand_r", 38.0],
				[1.95, 2.85, Vector3(-1.9, 0.25, 1.9), Vector3(-1.3, 0.30, 2.0), 1.20, 48.0], [2.85, 3.84, Vector3(0.55, -0.02, 0.62), Vector3(0.34, -0.06, 0.52), "Head", 36.0],
				[3.84, 9.0, Vector3(1.5, 0.30, 2.4), Vector3(2.3, 0.6, 3.3), 1.25, 54.0]]
		5:
			return [[0.0, 2.25, Vector3(0.75, 0.75, 1.9), Vector3(0.30, 0.70, 1.25), 1.22, 46.0], [2.25, 4.15, Vector3(-1.9, 0.25, 1.9), Vector3(-0.6, 0.20, 2.3), 1.10, 48.0],
				[4.15, 5.65, Vector3(3.6, 0.9, 4.6), Vector3(4.4, 1.5, 6.4), 1.20, 58.0], [5.65, 6.62, Vector3(0.34, 0.26, 0.60), Vector3(0.16, 0.22, 0.42), "Head", 40.0],
				[6.62, 8.02, Vector3(-3.0, 0.5, 5.2), Vector3(-3.3, 0.6, 5.9), 1.1, 42.0], [8.02, 99.0, Vector3(0.95, 0.35, 2.3), Vector3(1.25, 0.45, 2.9), 1.20, 54.0]]
	return []


func _camera(delta: float) -> void:
	var main = p.get_parent()
	var l := _planos(grau())
	if l.is_empty():
		if rompeu and ct < FP.ROMPE[1] + 0.3:
			main.soco_fov(5.0)
		return
	if cam == null:
		cam = Camera3D.new()
		cam.near = 0.06
		main.add_child(cam)
	var i := 0
	while i < l.size() - 1 and ct >= l[i][1]:
		i += 1
	var c: Array = l[i]
	var k: float = p.model.scale.y
	var b: Basis = p.global_transform.basis.orthonormalized()
	var poe := func(v: Vector3, o: Vector3) -> Vector3: return o + (b.x * v.x - b.z * v.z) * k + Vector3(0, v.y * k, 0)
	var u := clampf((ct - c[0]) / minf(c[1] - c[0], FP.FIM[grau()] - c[0]), 0.0, 1.0)
	var alvo: Vector3
	var base: Vector3
	if c[4] is String:
		base = p.bone_at(c[4]) + (Vector3(0, 0.07, 0) * k if c[4] == "Head" else Vector3.ZERO)
		if plano == i:
			base = osso.lerp(base, 1.0 - exp(-9.0 * delta))      # segue o osso sem tremer junto
		osso = base
		alvo = base
	else:
		base = p.global_position
		alvo = base + Vector3(0, float(c[4]) * k, 0)
	# empurra rápido no começo do plano e assenta: nunca velocidade constante
	var de: Vector3 = (poe.call(c[2], base) as Vector3).lerp(poe.call(c[3], base), 1.0 - pow(1.0 - u, 2.2))
	de.y = maxf(de.y, main.world.ground(de.x, de.z) + 0.14)
	var q := PhysicsRayQueryParameters3D.create(alvo, de, 1)
	var bate: Dictionary = p.get_world_3d().direct_space_state.intersect_ray(q)
	if not bate.is_empty():
		de = (bate["position"] as Vector3).lerp(alvo, 0.12)
	plano = i
	cam.far = main.camera.far
	cam.fov = c[5] - (4.0 * u if not rompeu else 0.0)
	cam.global_position = de + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * treme
	if cam.global_position.distance_to(alvo) > 0.05:
		cam.look_at(alvo)
	if grau() >= 4 and not rompeu:
		cam.rotate_object_local(Vector3.BACK, deg_to_rad(5.0) * u * (1.0 if i % 2 == 0 else -1.0))      # o chão entorta
	if not cam.current:
		cam.make_current()
		main.hud.modulate.a = 0.0


var osso := Vector3.ZERO
func _sai_camera() -> void:
	plano = -1
	var main = p.get_parent()
	if cam and is_instance_valid(cam) and cam.current:
		main.camera.make_current()
	main.hud.modulate.a = 1.0


# ---------- o espelho do menu: vê a forma no próprio corpo antes de escolher
func prova(qual: String) -> void:
	if on() or cena():
		return
	provando = qual != ""
	if qual == "":
		p.eyes_lit = false
		p.set_form(0)
		p.hair_glow(Color(0, 0, 0, 0))
		p.face_mat.set_shader_parameter("eye_style", float(p.look.get("eyes", 0)))
		return
	var c: Color = Dons.FORMAS[qual]["cor"]
	cor = c if c.a > 0.0 else p.aura_color
	pinta(qual, cor)
