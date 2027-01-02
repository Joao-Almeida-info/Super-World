extends RefCounted
# OS PODERES do botão que era só da Onda. Cada um é um corpo diferente, não a mesma bola com outra cor. Números em dons.gd.
const Dons = preload("res://scripts/dons.gd")
const L = preload("res://scripts/luz_ki.gd")
const Beam = preload("res://scripts/beam.gd")
var p
var qual := ""
var fez := 0


func _init(quem) -> void:
	p = quem


func custo() -> float:
	return float(Dons.PODERES[p.get_parent().progress.poder]["ki"])


func solta() -> void:
	var main = p.get_parent()
	qual = main.progress.poder
	var ki := custo()
	if p.busy() or p.ki < ki:
		if not p.busy():
			main.fx.sound("lam_toque", 0.6, -12.0)
		return
	if qual == "nascente" and not p.grounded:
		main._msg("Precisa do chão", 1.0)
		return
	p.ki -= ki
	fez = 0
	var e = p._target(60.0)
	if e:
		p.face(e.global_position - p.global_position)
	match qual:
		"pulso":
			p.start_action("poder", 0.95)
			p.play("p/charge_out", 1.0, true, 0.06)
			main.fx.sound("kistart", 1.3, -2.0)
		"lanca":
			p.start_action("poder", 0.80)
			p.play("p/pod_lanca", 1.0, true, 0.07)
			main.fx.sound("beamcharge", 1.7, -5.0)
		"chuva":
			p.start_action("poder", 1.75)
			p.play("p/pod_chuva", 1.0, true, 0.10)
			main.fx.sound("beamcharge", 1.2, -3.0)
		"nascente":
			p.start_action("poder", 1.60)
			p.play("p/pod_nascente", 1.0, true, 0.10)
			main.fx.sound("beamcharge", 0.8, -2.0)


func acao(delta: float) -> void:
	var main = p.get_parent()
	p.velocity = Vector3.ZERO if p.flying or p.grounded else Vector3(0, p.velocity.y - 10.0 * delta, 0)
	var t: float = p.t
	var e = p._target(60.0)
	if e and fez == 0:
		p.face(e.global_position - p.global_position)
	match qual:
		"pulso":
			if fez == 0 and t >= 0.25:
				fez = 1
				_pulso(main)
		"lanca":
			if fez == 0 and t >= 0.38:
				fez = 1
				_lanca(main, e)
		"chuva":
			if fez == 0 and t >= 0.38:
				fez = 1
				_chuva(main, e)
		"nascente":
			if fez == 0 and t >= 0.45:
				fez = 1
				_nascente(main, e)


func _bate(e, dano: float, para: Vector3, forte := true) -> void:
	var main = p.get_parent()
	if not is_instance_valid(e) or e.dead or main.enemy != e:
		return
	e.take_damage(p.dmg * dano * p.power(), forte, "", e.plain_blow(e.global_position - para, 1.5))


# PULSO: tudo sai de uma vez, para todos os lados
func _pulso(main) -> void:
	var o: Vector3 = p.global_position
	p.invul = maxf(p.invul, 0.45)
	main.fx.voice("voz_ki", p.tone, 1.0)
	main.fx.sound("boom", 1.1, 3.0)
	main.fx.sound("sonic", 0.9, -2.0)
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 28
	s.rings = 14
	var m := L.tinta("onda", {"tint": p.aura_color, "soft": 1.0, "bands": 3.0, "speed": 2.0})
	var b := L.no(s, m, 8.0)
	main.add_child(b)
	b.global_position = o + Vector3(0, 1.0, 0)
	b.scale = Vector3.ONE * 0.6
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * 6.2, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector3(6.6, 0.02, 6.6), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(b.queue_free)
	main.fx.explosion(o + Vector3(0, 0.9, 0), p.aura_color, 0.95)
	for i in 2:
		main.fx.ring(o + Vector3(0, 0.3 + i, 0), [Color(1, 1, 1, 0.9), p.aura_color][i], 15.0 - 4.0 * i, 0.5)
	main.fx.shake(0.7)
	main.ajustes.buzz(80)
	var e = main.enemy
	if is_instance_valid(e) and not e.dead and e.global_position.distance_to(o) < 6.5:
		var d: Vector3 = (e.global_position - o) * Vector3(1, 0, 1)
		d = d.normalized() if d.length() > 0.05 else -p.global_transform.basis.z
		if e.state == "guard":
			e._set_state("stagger")
		_bate(e, 2.4, d)
		if is_instance_valid(e) and not e.dead:
			e.launch(d * 10.0 + Vector3(0, 5.0, 0), 0.0)
	for q in p.get_tree().get_nodes_in_group("blast"):
		if not q.from_player and q.global_position.distance_to(o) < 7.0:
			main.fx.explosion(q.global_position, p.aura_color, 0.3)
			q.queue_free()       # o tiro que vinha morre no ar


# LANÇA: fina, comprida, rápida demais para defender
func _lanca(main, e) -> void:
	var o: Vector3 = p.bone_at("hand_r")
	var d: Vector3 = -p.global_transform.basis.z
	if e:
		d = (e.global_position + Vector3(0, 1.1, 0) - o).normalized()
	var tam := 34.0
	var alvo = null
	if e and o.distance_to(e.global_position) < 42.0:
		tam = o.distance_to(e.global_position + Vector3(0, 1.1, 0))
		alvo = e
	main.fx.sound("blast", 1.5, 2.0)
	main.fx.sound("zap", 1.2, 0.0)
	main.fx.voice("voz_golpe4", p.tone, 0.0)
	main.fx.shake(0.25)
	# a haste: nasce na mão, chega no alvo em um décimo, e depois a cauda alcança a ponta
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 10
	c.rings = 6
	var h := L.no(c, L.tinta("onda", {"tint": p.aura_color, "bands": 5.0, "speed": 3.0}), 40.0)
	main.add_child(h)
	var up := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT
	var x := d.cross(up).normalized()
	var b := Basis(x, d, x.cross(d).normalized())
	var poe := func(a: float, z: float, r: float):
		h.global_transform = Transform3D(b * Basis.from_scale(Vector3(r, maxf(z - a, 0.01), r)), o + d * (a + z) * 0.5)
	poe.call(0.0, 0.1, 0.1)
	var cl := L.clarao(p.aura_color, 1.3, 1.0, 0.9, false)
	main.add_child(cl)
	cl.global_position = o
	var alem := tam + (7.0 if alvo else 0.0)      # atravessa
	var tw := h.create_tween()
	tw.tween_method(func(k: float): poe.call(0.0, alem * k, 0.15), 0.02, 1.0, 0.09)
	tw.tween_callback(func(): _fura(main, alvo, d))
	tw.tween_method(func(k: float): poe.call(alem * k, alem, 0.15 * (1.0 - 0.7 * k)), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(h.queue_free)
	var t2 := cl.create_tween()
	t2.tween_property(cl, "scale", Vector3.ONE * 0.05, 0.25)
	t2.tween_callback(cl.queue_free)
	p.push -= d * Vector3(1, 0, 1) * 4.0


func _fura(main, alvo, d: Vector3) -> void:
	if not is_instance_valid(alvo) or alvo.dead:
		return
	if alvo.state == "guard":
		alvo._set_state("stagger")      # a guarda não serve para ela
	var o: Vector3 = alvo.global_position + Vector3(0, 1.1, 0)
	_bate(alvo, 2.9, d)
	main.fx.ring_facing(o, d, p.aura_color, 2.6)
	main.fx.ring_facing(o + d * 0.9, d, Color(1, 1, 1, 0.9), 1.7)
	main.fx.sound("an_impacto", 1.3, -2.0)


# CHUVA: uma sobe, abre, e cada pingo procura o lugar onde ele está AGORA
func _chuva(main, e) -> void:
	var o: Vector3 = p.bone_at("hand_r") + Vector3(0, 0.2, 0)
	var alto: Vector3 = o + Vector3(0, 15.0, 0) - p.global_transform.basis.z * 3.0
	main.fx.sound("blast", 0.8, 1.0)
	main.fx.voice("voz_onda", p.tone, 0.0)
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 18
	s.rings = 9
	var b := L.no(s, L.tinta("onda", {"tint": p.aura_color, "bands": 2.0, "speed": 2.0}), 4.0)
	main.add_child(b)
	b.global_position = o
	b.scale = Vector3.ONE * 0.28
	b.add_child(L.clarao(p.aura_color, 4.0, 1.0, 0.8, false))
	var dano: float = p.dmg * 0.85 * p.power()
	var frente: Vector3 = p.global_position - p.global_transform.basis.z * 9.0
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", alto, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(b, "scale", Vector3.ONE * 0.75, 0.42)
	tw.tween_property(b, "scale", Vector3.ONE * 0.40, 0.12)
	tw.tween_callback(func():
		main.fx.sound("boom", 1.5, 0.0)
		main.fx.ring(alto, p.aura_color, 9.0, 0.4)
		L.pisca(main, alto, p.aura_color, 5.0))
	for i in 24:
		tw.tween_interval(0.045)
		tw.tween_callback(func():
			var foe = main.enemy
			var aqui: Vector3 = foe.global_position if is_instance_valid(foe) and not foe.dead else frente
			var a := i * 2.39996
			var r := 0.0 if i % 3 == 0 else 1.3 + 0.11 * i      # uma em cada três procura ele; as outras fecham a saída em volta
			var cai := aqui + Vector3(cos(a) * r, 0.0, sin(a) * r)
			var de := alto + Vector3(cos(a), 0, sin(a)) * (0.6 + r * 0.55)
			main.spawn_blast(de, (cai - de).normalized(), dano, true, 0.85)
			if r > 0.0:
				main.get_child(-1).reta = true
			main.fx.sound("blast", 1.3 + 0.03 * i, -6.0))
	tw.tween_property(b, "scale", Vector3.ONE * 0.02, 0.12)
	tw.tween_callback(b.queue_free)


# NASCENTE: bate no chão, o clarão corre por baixo da terra e sobe onde ele pisa
func _nascente(main, e) -> void:
	var o: Vector3 = p.global_position - p.global_transform.basis.z * 0.6
	main.fx.smash_ground(o, 1.1)
	main.fx.sound("boom", 0.9, 1.0)
	main.fx.voice("voz_golpe5", p.tone, 1.0)
	main.ajustes.buzz(50)
	var fim: Vector3 = e.global_position if e else p.global_position - p.global_transform.basis.z * 9.0
	var dist := Vector2(fim.x - o.x, fim.z - o.z).length()
	if dist > 30.0:
		fim = o + (fim - o).normalized() * 30.0
		dist = 30.0
	var passos := clampi(int(dist / 1.1), 2, 24)
	var tw: Tween = main.create_tween()
	for i in passos:
		var k := (i + 1.0) / passos
		tw.tween_interval(0.42 / passos)
		tw.tween_callback(func():
			# a corrida corrige o rumo: dá para fugir, se fugir no fim
			var foe = main.enemy
			if is_instance_valid(foe) and not foe.dead and k < 0.72:
				fim = Vector3(foe.global_position.x, 0, foe.global_position.z)
			var q := o.lerp(fim, k) + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25))
			q.y = main.world.ground(q.x, q.z) + 0.12
			L.pisca(main, q + Vector3(0, 0.25, 0), p.aura_color, 1.3)
			main.fx.debris(q, 2, 3.6, 0.2)
			main.fx.dust(q, 1, 0.8)
			if i % 3 == 0:
				main.fx.sound("crack", 1.1 + 0.4 * k, -7.0))
	tw.tween_interval(0.10)
	tw.tween_callback(func(): _sobe(main, fim))


func _sobe(main, onde: Vector3) -> void:
	onde.y = main.world.ground(onde.x, onde.z)
	var b := Node3D.new()
	b.set_script(Beam)
	b.enfeite = true
	b.color = p.aura_color
	b.origin = onde + Vector3(0, -0.5, 0)
	b.dir = Vector3.UP
	b.life = 0.95
	main.add_child(b)
	b.gordo = 1.7 + 0.25 * p.form
	main.fx.smash_ground(onde, 2.6)
	main.fx.explosion(onde + Vector3(0, 0.5, 0), p.aura_color, 0.7)
	main.fx.sound("sonic", 0.6, 1.0)
	main.fx.shake(0.9)
	main.ajustes.buzz(120)
	var foe = main.enemy
	if is_instance_valid(foe) and not foe.dead and Vector2(foe.global_position.x - onde.x, foe.global_position.z - onde.z).length() < 2.6 and foe.global_position.y - onde.y < 14.0:
		_bate(foe, 5.2, Vector3.UP)
		if is_instance_valid(foe) and not foe.dead:
			foe.launch(Vector3(0, 11.0, 0), 0.0)
