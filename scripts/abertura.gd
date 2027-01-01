extends Control
# ABERTURA (roteiro aprovado pelo João em 01/01/2027). Ele contra cada vez mais gente; cada corte derruba mais que o anterior.
#   roda: doze o cercam na chuva; ele só ameaça sacar, some e já está do outro lado      clique: fecha a bainha e os doze caem; o nome
#   mapa: ele EXPLORA, andando de capuz, um lugar por vez e sem inimigo nenhum (pedido do João)      exercito: um corte e o clique      de_pe: puxa o capuz
# O mapa de verdade carrega atrás das duas primeiras cenas (vistas.gd); lugar que não ficou pronto é trocado por um que ficou.
# Tudo é calculado pelo relógio da música (80 por minuto): mudou a música, mude TEMPO e as marcas em batidas.
signal ended
const Ator := preload("res://scripts/ator.gd")
const Look := preload("res://scripts/look.gd")
const Luz := preload("res://scripts/luz_ki.gd")
const Forja := preload("res://scripts/forja.gd")
const TEMPO := 60.0 / 80.0
const ALTO := Vector3(0, 5000, 0)
const Vistas := preload("res://scripts/vistas.gd")
const Exercito := preload("res://scripts/exercito.gd")
const Serra := preload("res://scripts/serra_corta.gd")
const Jardins := preload("res://scripts/jardins.gd")
const CENAS := [[0.0, "roda"], [21.0, "clique"], [28.0, "mapa"], [56.0, "exercito"], [85.0, "de_pe"]]
const SOME := 16.0           # a batida em que ele some
const FIM := 93.0
var main
var on := false
var t := 0.0
var cena := ""
var espera := 0.0
var feito := {}
var elenco := {}
var fila: Array = []
var homens: Array = []
var cen := {}                # cenário de cada trecho
var riscos: Array = []
var ac := Color(0.4, 0.8, 1.0)
var base := Vector3.ZERO
var casa := Vector2.ZERO
var hora0 := 0.3
var vistas
var onde := {}               # nome do lugar -> {vista, pos no mundo, olha, anda, hora}
var obra: Array = []         # o que ainda falta erguer, um por vez
var tropa
var tema_: AudioStreamPlayer
var tocou := false
var filmando := false        # câmera de teste: o relógio da música não vale
var serra                    # a montanha que ele corta
var lamina: MeshInstance3D   # a folha que escurece a paisagem
var solto: Array = []        # poderes, páginas: somem quando a abertura acaba
var fundo0: Array = []
var perto0 := 0.1
var branco := ColorRect.new()
var preto := ColorRect.new()
var tarjas: Array = []
var nome
var aviso := Label.new()
var de := 0.0                # só para testar: começa daqui, em segundos


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	for q in [[branco, Color(1, 1, 1, 0)], [preto, Color.BLACK]]:
		q[0].color = q[1]
		q[0].mouse_filter = MOUSE_FILTER_IGNORE
		add_child(q[0])
		q[0].set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	nome = preload("res://scripts/logo.gd").new()
	nome.size = Vector2(560, 150)
	nome.visible = false
	add_child(nome)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(b)
		b.anchor_right = 1.0
		b.anchor_top = float(i)
		b.anchor_bottom = float(i)
		b.offset_top = 0.0 if i == 0 else -46.0
		b.offset_bottom = 46.0 if i == 0 else 0.0
		tarjas.append(b)
	var pula := Label.new()
	pula.text = "Toque para pular"
	pula.add_theme_font_size_override("font_size", 16)
	pula.modulate.a = 0.45
	add_child(pula)
	pula.anchor_left = 1.0
	pula.anchor_right = 1.0
	pula.offset_left = -150
	pula.offset_top = 12


# ---------- começa e acaba
func start() -> void:
	on = true
	visible = true
	tocou = false
	t = 0.0
	espera = 0.0
	cena = ""
	feito.clear()
	preto.color.a = 1.0
	branco.color.a = 0.0
	nome.visible = false
	base = main.player.global_position
	casa = main.world.to_abs(base)
	hora0 = main.world.clock
	var e: Environment = main.world.env
	perto0 = main.camera.near
	fundo0 = [e.background_mode, e.background_color, e.fog_enabled]
	# só o rap toca aqui: a música que estiver tocando sai, e nenhuma outra entra até acabar
	main.ajustes.music("", 0.35)
	main.ajustes.calada = true
	for n in main.fx.loops:      # nem grilo, vento ou chuva do mundo que ficou lá fora
		main.fx.loop_sound(n, false)
	main.player.visible = false
	var l: Dictionary = Look.full((main.player.look as Dictionary).duplicate())
	ac = Look.AURAS[int(l.get("aura", 1))]
	var c := l.duplicate()
	c["acess"] = Look.ACESS.find("Capuz")
	c["acess2"] = 0
	_arruma_mapa()
	# um por quadro, para não travar
	fila = [["capuz", c], ["heroi", l]]
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 12:
		var d := Look.full(Look.preset(["Humano", "Humano", "Rochoso", "Ferino"][i % 4] if i % 4 != 2 else "Humano"))
		d["build"] = [1, 2, 3, 1, 2, 1][i % 6]
		d["height"] = i % 3
		d["hair"] = r.randi() % 12
		d["acess"] = Look.ACESS.find("Chapéu de palha") if i % 3 != 1 else Look.ACESS.find("Pano no rosto")
		d["cut"] = [6, 1, 6, 3][i % 4]
		d["baixo"] = 0
		for k in ["c1", "c2", "c3"]:
			d[k] = [6, 2, 25, 24, 38, 25][r.randi() % 6]
		fila.append(["h%d" % i, d])


func _gui_input(e: InputEvent) -> void:
	if on and e is InputEventMouseButton and e.pressed and t > 0.6:
		stop()


func stop() -> void:
	if not on:
		return
	on = false
	visible = false
	for k in elenco:
		elenco[k].queue_free()
	elenco.clear()
	homens.clear()
	for k in cen:
		cen[k].queue_free()
	cen.clear()
	for q in riscos:
		if is_instance_valid(q):
			q.queue_free()
	riscos.clear()
	fila.clear()
	for q in solto:
		if is_instance_valid(q):
			q.queue_free()
	solto.clear()
	if is_instance_valid(tropa):
		tropa.queue_free()
	if is_instance_valid(lamina):
		lamina.queue_free()
	if is_instance_valid(serra):
		main.world.bosque.visible = true
		serra.queue_free()
	serra = null
	main.world.vistas = null
	vistas = null
	main.ajustes.calada = false
	if is_instance_valid(tema_):
		# pulou no meio: o rap abaixa em vez de cortar seco
		var velho := tema_
		var tw := create_tween()
		tw.tween_property(velho, "volume_db", -50.0, 0.5)
		tw.tween_callback(velho.queue_free)
	tema_ = null
	main.world.gray = 0.0
	for k in main.world.chunks:
		main.world.chunks[k].visible = true
	main.camera.near = perto0
	main.nuvens.visible = true
	var e: Environment = main.world.env
	e.background_mode = fundo0[0]
	e.background_color = fundo0[1]
	e.fog_enabled = fundo0[2]
	main.fx.clear_ground()
	var w = main.world
	main.places.clear()
	w.go_to(casa)
	w.clock = hora0
	w.advance(0.0)
	var p = main.player
	p.global_position = Vector3(casa.x - w.ox, 0, casa.y - w.oz)
	p.global_position.y = w.ground(p.global_position.x, p.global_position.z)
	p.rotation.y = PI
	p.visible = true
	Engine.time_scale = 1.0
	main.camera.h_offset = 0.0
	main.camera.v_offset = 0.0
	ended.emit()


# ---------- ferramentas
func _bt(b: float) -> float:
	return b * TEMPO


func _poe(n: String, at: Vector3, dir: Vector3, anim: String, ritmo := 1.0, seek := 0.0, cara := "focus"):
	var f = elenco[n]
	f.on(true)
	f.model.rotation = Vector3(0, PI, 0)
	f.global_transform = Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.z).normalized(), Vector3.UP), at)
	f.feel = cara
	f.gaze = Vector3.INF
	f.velocity = Vector3.ZERO
	f.grounded = false
	f.air = false
	f.reach.clear()
	f.ease_from = []
	f.shown = []
	f.play(anim, ritmo, true, 0.0)
	if seek > 0.0:
		f.anim.seek(seek, true)
	if n.begins_with("h") and n != "heroi" and f.prancha:      # a animação chama a espada do jogo; cada um deles já tem a sua
		f.prancha.visible = false
		f.prancha.process_mode = Node.PROCESS_MODE_DISABLED
	return f


func _olha(de_: Vector3, para: Vector3, fov := 40.0, torto := 0.0, mao := 0.012) -> void:
	var c: Camera3D = main.camera
	c.fov = fov
	var n := Vector3(sin(t * 2.1) + sin(t * 5.3) * 0.4, sin(t * 1.7 + 1.0) + sin(t * 6.1) * 0.4, sin(t * 2.4 + 2.0)) * mao
	c.global_position = de_ + n
	c.look_at(para + n * 0.4)
	if torto != 0.0:
		c.rotate_object_local(Vector3.BACK, torto)


# acontece uma vez, quando a cena passa daquele instante
func _ja(u: float, quando: float, id: String) -> bool:
	if u < quando or feito.has(id):
		return false
	feito[id] = true
	return true


func _some_todos() -> void:
	for k in elenco:
		if elenco[k].visible:
			elenco[k].set_aura(false)
			elenco[k].aura_size = 0.0
			elenco[k].on(false)
	for k in cen:
		cen[k].visible = false


func _risco(onde: Vector3, ao_longo: Vector3, compr: float, grosso: float, cor: Color, dura := 0.7) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Luz.quad()
	m.material_override = Luz.tinta("risco_cena", {"cor": cor, "compr": compr, "grosso": grosso, "t": 0.0})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 20.0
	main.add_child(m)
	var x := ao_longo.normalized()
	var z := x.cross(Vector3.UP).normalized() if absf(x.y) < 0.95 else Vector3.BACK
	m.global_transform = Transform3D(Basis(x, z.cross(x), z), onde)
	m.set_meta("t", 0.0)
	m.set_meta("dura", dura)
	riscos.append(m)


func _anda_riscos(delta: float) -> void:
	for q in riscos.duplicate():
		if not is_instance_valid(q):
			riscos.erase(q)
			continue
		var x: float = q.get_meta("t") + delta / float(q.get_meta("dura"))
		q.set_meta("t", x)
		q.material_override.set_shader_parameter("t", x)
		if x >= 1.0:
			riscos.erase(q)
			q.queue_free()


# a mão num cabo (ou numa bainha): `eixo` é para onde o polegar aponta, `dedos` para onde eles saem da palma
func _pega(f, sd: String, onde: Vector3, eixo: Vector3, dedos: Vector3, w := 1.0, fecha := 1.0) -> void:
	var k: float = f.model.scale.y
	var z := eixo.normalized()
	var d := (dedos - z * dedos.dot(z)).normalized()
	var costa := d.cross(z) if sd == "r" else z.cross(d)
	f.reach[sd] = [onde - d * 0.082 * k + costa * 0.030 * k - z * 0.010 * k, w, d, costa, fecha, true]


# ---------- cenário da roda: pátio, chuva, lanternas
func _monta_roda() -> void:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = ALTO
	var ch := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	ch.mesh = pl
	ch.material_override = Luz.tinta("chao_cena", {})
	ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ch)
	n.set_meta("chao", ch.material_override)
	n.set_meta("chao_no", ch)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Luz.quad()
	mm.instance_count = [700, 1200, 2000, 2400][clampi(main.gfx, 0, 3)]
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	var ag := MultiMeshInstance3D.new()
	ag.multimesh = mm
	ag.material_override = Luz.tinta("chuva_cena", {})
	ag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ag.custom_aabb = AABB(Vector3(-16, -2, -16), Vector3(32, 16, 32))
	n.add_child(ag)
	n.set_meta("chuva", ag.material_override)
	n.visible = false
	cen["roda"] = n


func _lugar(i: int) -> Vector3:
	var a := TAU * (i + 0.5) / 12.0
	return ALTO + Vector3(sin(a), 0, -cos(a)) * (4.1 + 0.35 * sin(i * 2.3))


const ESP_TAM := 0.72
func _arma(f, i: int) -> void:
	# lâmina simples no punho deles; cada um segura a sua
	var no := BoneAttachment3D.new()
	no.bone_name = "hand_r"
	f.skeleton.add_child(no)
	var cabo := Color(0.16, 0.12, 0.10)
	var aco := Color(0.55, 0.60, 0.70)
	var p := []
	if i % 3 == 2:
		p = [[Forja.cano([Vector3(0, 0, -1.1), Vector3(0, 0, 1.25)], [0.017, 0.017], 6), cabo], [Forja.cano([Vector3(0, 0, 1.22), Vector3(0, 0, 1.34), Vector3(0, 0, 1.62)], [[0.020, 0.012], [0.040, 0.010], [0.002, 0.002]], 4, true), aco]]
	else:
		p = [[Forja.cano([Vector3(0, 0, -0.13), Vector3(0, 0, 0.13)], [0.017, 0.018], 7), cabo], [Forja.anel(Vector3(0, 0, 0.14), 0.040, 0.011, Vector3.BACK, 10), Color(0.35, 0.28, 0.16)], [Forja.cano([Vector3(0, 0, 0.14), Vector3(0.012, 0, 0.6), Vector3(0.045, 0, 0.98)], [[0.019, 0.005], [0.017, 0.004], [0.002, 0.001]], 4, true), aco]]
	var m := Forja.junta(f, p, [cabo, aco, aco], Forja_luz())
	var rb: Basis = f.skeleton.get_bone_global_rest(f.skeleton.find_bone("hand_r")).basis.orthonormalized()
	m.transform = Transform3D(rb.inverse(), rb.inverse() * Vector3(-0.082, -0.030, 0.010))
	no.add_child(m)


func Forja_luz() -> StandardMaterial3D:
	return preload("res://scripts/prancha.gd")._luz(Color.WHITE)


# ---------- o relógio
func _process(delta: float) -> void:
	if not on:
		return
	if not fila.is_empty() or espera < 0.4:
		espera += delta
		if not fila.is_empty():
			var q: Array = fila.pop_front()
			var f = Ator.new()
			main.add_child(f)
			f.build_body()
			f.apply_look(q[1])
			f.on(false)
			elenco[q[0]] = f
			if q[0] in ["capuz", "heroi"]:
				f._ganha_espada()
				f.prancha.veste("nanquim")
				f.prancha.longe = false
			else:
				_arma(f, homens.size())
				homens.append(f)
			espera = 0.0
			if fila.is_empty():
				_monta_roda()
				tema_ = AudioStreamPlayer.new()
				tema_.stream = load("res://music/abertura_rap.ogg")
				tema_.bus = "Musica"
				tema_.volume_db = -4.0
				add_child(tema_)
		elif espera >= 0.4:
			t = de
			if de > 0.0 and (vistas.falta() > 0 or not obra.is_empty() or tropa.feitos < tropa.lista.size() or serra == null):      # só no teste: começa do meio com tudo pronto
				_ergue_mapa(delta)
				main.world.update(base + Vector3(0, 300, 0))
				espera = 0.0
		return
	t += delta
	if not tocou:
		tocou = true
		tema_.play(t)
	elif tema_.playing and absf(tema_.get_playback_position() + AudioServer.get_time_since_last_mix() - t) > 0.12 and not filmando:
		t = lerpf(t, tema_.get_playback_position() + AudioServer.get_time_since_last_mix(), 0.15)      # quem manda no tempo é a música
	_ergue_mapa(delta)
	_anda_riscos(delta)
	var b := t / TEMPO
	var i := 0
	while i < CENAS.size() - 1 and b >= CENAS[i + 1][0]:
		i += 1
	if CENAS[i][1] != cena:
		cena = CENAS[i][1]
		feito.clear()
		call("_entra_" + cena)
	call("_" + cena, t - _bt(CENAS[i][0]), delta)
	branco.color.a = maxf(0.0, branco.color.a - delta * 3.2)
	if cena != "de_pe":
		preto.color.a = clampf(1.0 - t / 1.6, 0.0, 1.0)
	var tr: float = main.fx.shake_amount
	main.camera.h_offset = randf_range(-tr, tr) * 0.10 if tr > 0.01 else 0.0
	main.camera.v_offset = randf_range(-tr, tr) * 0.10 if tr > 0.01 else 0.0
	if t >= _bt(FIM):
		stop()


# ------------------------------------------------ 1: a ameaça
var via: PackedVector3Array = []
const SAIU := Vector3(0, 0, -8.2)      # onde ele reaparece, de costas para a roda
func _noite() -> void:
	var e: Environment = main.world.env
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.030, 0.042, 0.075) * 0.9
	e.fog_enabled = false
	main.world.clock = 0.87
	main.world.advance(0.0)


func _entra_roda() -> void:
	_some_todos()
	_noite()
	cen["roda"].visible = true
	for i in 12:
		var p := _lugar(i)
		_poe("h%d" % i, p, ALTO - p, ["p/lam_idle", "p/lam_block", "p/lam_bi", "p/lam_qi"][[0, 3, 0, 0, 3, 0][i % 6]], randf_range(0.8, 1.15), randf() * 1.5, ["angry", "focus", "scared"][i % 3])
	var h = _poe("capuz", ALTO, Vector3.FORWARD, "p/lam_nguarda", 0.0, 0.50)
	h.prancha.sai = 0.0
	# o caminho: sai do meio, passa por todos e vai embora pela frente
	via = [Vector3.ZERO]
	for i in 12:
		via.append(_lugar((i + 6) % 12) - ALTO - (_lugar((i + 6) % 12) - ALTO).normalized() * 0.55)
	via.append(SAIU)
	cen["roda"].get_meta("chuva").set_shader_parameter("via", via)


var perto_mao := Vector3(-0.74, 0.30, -0.36)     # de onde a câmera vê as mãos: do lado da bainha
func _maos_no_cabo(h, aperta := 1.0) -> void:
	var s: Transform3D = h.prancha.global_transform
	var c: Transform3D = h.prancha.casas[0].global_transform
	_natural(h, "r", s * Vector3(0, 0, -0.60), s.basis.z, aperta)
	_natural(h, "l", c * Vector3(0, 0, -0.34) + h.global_transform.basis.x * 0.022 + Vector3(0, 0.022, 0), -c.basis.z, 1.0)


# A MÃO NUM CABO, COM O PULSO DE GENTE: os dedos seguem a linha do antebraço, e quem se ajeita é o cotovelo.
# Experimenta o cotovelo em volta toda e fica com o lugar em que o pulso dobra e torce menos, sem entrar no corpo.
var polo_g := {}
func _natural(f, sd: String, cabo: Vector3, eixo: Vector3, w := 1.0, fecha := 1.0) -> void:
	var sk: Skeleton3D = f.skeleton
	var T := sk.global_transform
	var k: float = f.model.scale.y
	var S: Vector3 = T * sk.get_bone_global_pose(sk.find_bone("upperarm_" + sd)).origin
	var ru := sk.get_bone_global_rest(sk.find_bone("upperarm_" + sd)).origin
	var rl := sk.get_bone_global_rest(sk.find_bone("lowerarm_" + sd)).origin
	var rh := sk.get_bone_global_rest(sk.find_bone("hand_" + sd)).origin
	var a := ru.distance_to(rl) * k
	var b := rl.distance_to(rh) * k
	var z := eixo.normalized()
	var B: Basis = f.global_transform.basis.orthonormalized()
	var fora := B.x * (1.0 if sd == "r" else -1.0)
	var d0 := (cabo - S).normalized()
	var u1 := (Vector3.DOWN - d0 * Vector3.DOWN.dot(d0)).normalized()
	var u2 := d0.cross(u1)
	var chave := str(f.get_instance_id()) + sd
	var antes: float = polo_g.get(chave, INF)
	var melhor := INF
	var r := []
	for i in 36:
		var g := TAU * i / 36.0
		var q := _tenta(S, cabo, z, a, b, u1 * cos(g) + u2 * sin(g), sd, k)
		var E: Vector3 = q[1]
		var fr: Vector3 = q[3]
		var dobra := absf(asin(clampf(fr.dot(z), -1.0, 1.0)))
		# o polegar nasce do lado em que o cotovelo dobra; longe disso é torção
		var up := (S - E).normalized()
		up = (up - fr * up.dot(fr)).normalized()
		var tz := (z - fr * z.dot(fr)).normalized()
		var torce := maxf(0.0, up.angle_to(tz) - 1.2)
		var c: float = dobra * dobra * 2.0 + torce * torce * 1.6
		c += maxf(0.0, 0.10 - (E - S).dot(fora)) * 5.0       # cotovelo para dentro do peito, não
		c += maxf(0.0, E.y - S.y + 0.06) * 6.0               # nem acima do ombro
		if antes != INF:
			c += 0.10 * absf(wrapf(g - antes, -PI, PI))
		if c < melhor:
			melhor = c
			r = [g]
	var g1: float = r[0]
	if antes != INF:
		g1 = antes + wrapf(g1 - antes, -PI, PI) * 0.12
	polo_g[chave] = g1
	var q := _tenta(S, cabo, z, a, b, u1 * cos(g1) + u2 * sin(g1), sd, k)
	f.reach[sd] = [q[0], w, q[2], q[4], fecha, false, (q[1] - S).normalized()]
	medida[sd] = [rad_to_deg(absf(asin(clampf((q[3] as Vector3).dot(z), -1.0, 1.0)))), melhor]


var medida := {}
# onde ficam pulso, cotovelo, dedos e costas da mão se o cotovelo for para aquele lado
func _tenta(S: Vector3, cabo: Vector3, z: Vector3, a: float, b: float, polo: Vector3, sd: String, k: float) -> Array:
	var d := (cabo - S).normalized()
	d = (d - z * d.dot(z)).normalized()
	var H := cabo
	var E := S
	var fr := d
	var costa := Vector3.UP
	for i in 4:
		costa = d.cross(z) if sd == "r" else z.cross(d)
		H = cabo - d * 0.082 * k + costa * 0.030 * k - z * 0.010 * k
		var L := clampf(S.distance_to(H), absf(a - b) + 0.02, (a + b) * 0.995)
		var n := (H - S).normalized()
		var p := (polo - n * polo.dot(n)).normalized()
		var co := clampf((a * a + L * L - b * b) / (2.0 * a * L), -1.0, 1.0)
		E = S + n * a * co + p * a * sqrt(1.0 - co * co)
		fr = (H - E).normalized()
		d = (fr - z * fr.dot(z)).normalized()
	return [H, E, d, fr, costa]


func _roda(u: float, delta: float) -> void:
	var h = elenco["capuz"]
	var chuva: ShaderMaterial = cen["roda"].get_meta("chuva")
	var chao: ShaderMaterial = cen["roda"].get_meta("chao")
	var some := _bt(SOME)
	# no fim a água quase para no ar
	var lento := 1.0 - 0.86 * smoothstep(some - 3.2, some - 0.5, u) if u < some else 0.10
	cen["roda"].set_meta("ag", float(cen["roda"].get_meta("ag", 0.0)) + delta * lento)
	for m in [chuva, chao]:
		m.set_shader_parameter("agora", cen["roda"].get_meta("ag"))
	chuva.set_shader_parameter("estica", lerpf(0.35, 1.0, lento))
	var sobe := smoothstep(2.6, some - 0.6, u)
	if u < some:
		h.set_aura(sobe > 0.05, ac, 0.15 + 0.55 * sobe)
		chao.set_shader_parameter("aura", Vector3(ac.r, ac.g, ac.b) * sobe * 0.75)
		chao.set_shader_parameter("quem", h.global_position)
		chao.set_shader_parameter("aura_r", 0.6 + 1.3 * sobe)
		h.prancha.sai = 0.055 * smoothstep(some - 2.0, some - 1.75, u)
		_maos_no_cabo(h, smoothstep(1.5, 4.0, u))
	# um deles dá um passo
	var a = elenco["h0"]
	if _ja(u, some - 1.45, "passo"):
		a.play("p/lam_2", 0.35, true, 0.2)
	if _ja(u, some - 1.98, "polegar"):
		main.fx.sound("lam_toque", 1.5, -6.0)
	var C := ALTO
	if u < 3.3:
		var g := -0.5 + u * 0.16
		_olha(C + Vector3(sin(g) * 7.6, 2.5 - u * 0.35, -cos(g) * 7.6), C + Vector3(0, 0.95, 0), 44.0)
	elif u < some - 2.2:
		var g := 0.55 + (u - 3.3) * 0.30
		var r := lerpf(3.3, 2.2, smoothstep(3.3, some - 2.2, u))
		_olha(C + Vector3(sin(g) * r, 0.95 + 0.1 * u / some, -cos(g) * r), C + Vector3(0, 1.18, 0), 40.0, 0.03)
	elif u < some - 1.35:
		# o polegar empurra a guarda
		var p: Vector3 = h.prancha.casas[0].global_transform * Vector3(0, 0, -0.44)
		_olha(p + perto_mao, p + Vector3(0.02, 0.0, 0), 27.0, -0.06, 0.004)
	elif u < some:
		var p: Vector3 = h.bone_at("Head") + Vector3(0, 0.07, 0)
		_olha(p + Vector3(0.18, -0.10, -lerpf(1.05, 0.86, smoothstep(some - 1.35, some, u))), p, 26.0, 0.04, 0.003)
	else:
		_passou(u - some, h, chuva, chao)


# ele já está do outro lado; a câmera demora a achar
func _passou(v: float, h, chuva: ShaderMaterial, chao: ShaderMaterial) -> void:
	if _ja(v, 0.0, "some"):
		h.set_aura(false)
		h.aura_size = 0.0
		branco.color = Color(ac.r * 0.6 + 0.4, ac.g * 0.6 + 0.4, ac.b * 0.6 + 0.4, 0.55)
		main.fx.sound("teleport", 1.25, -2.0)
		_poe("capuz", ALTO + SAIU, Vector3.FORWARD, "p/lam_nguarda", 0.0, 0.50)
		chao.set_shader_parameter("quem", h.global_position)
		chao.set_shader_parameter("aura", Vector3.ZERO)
		for i in 12:
			elenco["h%d" % i].anim.speed_scale = 0.0
	chuva.set_shader_parameter("via_k", 1.0)
	h.prancha.sai = lerpf(0.34, 0.05, smoothstep(0.7, _bt(5.0) - 0.35, v))
	if v > _bt(5.0) - 0.30:
		h.prancha.sai = lerpf(0.05, 0.0, smoothstep(_bt(5.0) - 0.07, _bt(5.0), v))
	_maos_no_cabo(h)
	var C := ALTO
	if v < 0.62:
		# ainda olhando o lugar vazio
		_olha(C + Vector3(0.5, 1.35, -3.1), C + Vector3(0, 1.2, 0), 46.0, 0.0, 0.02)
	elif v < 1.75:
		var s := smoothstep(0.62, 1.75, v)
		_olha(C + Vector3(lerpf(1.9, 1.5, s), 1.25, -11.6 + 0.3 * s), C + Vector3(-0.55, 1.15, -4.0), 38.0, 0.0, 0.006)
	else:
		var p: Vector3 = h.prancha.casas[0].global_transform * Vector3(0, 0, -0.50)
		_olha(p + perto_mao * (1.0 + 0.05 * (v - 1.75)), p + Vector3(0.02, 0.02, 0), 32.0, 0.05, 0.003)


# ------------------------------------------------ 2: o clique
func _entra_clique() -> void:
	_some_todos()
	_noite()
	cen["roda"].visible = true
	main.fx.sound("lam_saca", 1.35, 2.0)
	main.fx.sound("boom", 1.0, -2.0)
	main.fx.shake(0.9)
	branco.color = Color(1, 1, 1, 0.85)
	for i in 12:
		var p := _lugar(i)
		var f = _poe("h%d" % i, p, ALTO - p, "p/hurt_back" if i % 2 else "p/hurt_gut", 0.9, 0.0, "hurt")
		f.anim.speed_scale = 1.0
		var ao := Vector3(-cos(i * 1.9), randf_range(-0.5, 0.5), sin(i * 1.3))
		_risco(p + Vector3(0, 1.15 + 0.15 * sin(i), 0), ao, 1.9, 0.10, ac.lerp(Color.WHITE, 0.25), 1.1)
	_poe("heroi", ALTO + SAIU, Vector3.FORWARD, "p/lam_nguarda", 0.0, 0.50)


func _clique(u: float, delta: float) -> void:
	var h = elenco["heroi"]
	var chuva: ShaderMaterial = cen["roda"].get_meta("chuva")
	var chao: ShaderMaterial = cen["roda"].get_meta("chao")
	cen["roda"].set_meta("ag", float(cen["roda"].get_meta("ag", 0.0)) + delta)
	for m in [chuva, chao]:
		m.set_shader_parameter("agora", cen["roda"].get_meta("ag"))
	chuva.set_shader_parameter("estica", 1.0)
	chuva.set_shader_parameter("via_k", 0.0)
	chuva.set_shader_parameter("abre", 9.0 * smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(2.0, 3.4, u)))
	h.prancha.sai = 0.0
	_maos_no_cabo(h, 1.0 - smoothstep(1.2, 2.0, u))
	h.velocity = Vector3(0, 0, -9.0) * exp(-u * 1.6)       # o vento do golpe chega atrasado e passa por ele
	if _ja(u, 0.16, "caem"):
		for i in 12:
			elenco["h%d" % i].play("Death01", 1.45 + 0.1 * (i % 3), true, 0.12)
	if _ja(u, 1.3, "levanta"):
		h.play("p/calm", 1.0, true, 0.7)
	var s := smoothstep(0.0, 3.8, u)
	var C := ALTO
	_olha(C + Vector3(lerpf(0.9, 0.35, s), lerpf(0.9, 1.25, s), lerpf(-10.9, -11.4, s)), C + Vector3(lerpf(-0.5, 1.15, s), lerpf(1.2, 1.5, s), -6.0), lerpf(40.0, 46.0, s), 0.0, 0.01)
	_nome(u - 0.9, 1.5 + 0.03 * u, 0.26)


func _nome(u: float, tam: float, y: float) -> void:
	nome.visible = u > 0.0
	nome.k = clampf(u * 4.0, 0.0, 1.0)
	var z := tam + 1.2 * pow(1.0 - clampf(u * 4.5, 0.0, 1.0), 2.0)
	nome.scale = Vector2(z, z)
	nome.position = Vector2(size.x * 0.36 - 270.0 * z, size.y * y - 75.0 * z)



# ------------------------------------------------ o mapa de verdade, carregando atrás
func _arruma_mapa() -> void:
	var w = main.world
	onde.clear()
	obra.clear()
	vistas = Vistas.new(w)
	w.vistas = vistas
	var vila: int = vistas.anel(w.spawn + Vector2(260, -260))
	var campo_: int = vistas.anel(w.spawn + Vector2(576, -704))
	var gelo := -1
	if w.gelo0.x != INF:
		gelo = vistas.anel(w.gelo0)
	# [nome, lugar, para onde a câmera olha, hora, anel, raio]
	var q := []
	if gelo >= 0:
		q.append(["neve", w.gelo0 + Vector2(-165, 20), Vector2(1.0, -0.15), 0.40, gelo, 2])
	for s in w.sitios:
		var c: Vector2 = s["casa"]
		match s["tipo"]:
			"bambuzal":
				var tr: Array = w.trilha_em(Jardins.trilha(s), 98.0)
				q.append(["bambuzal", tr[0], tr[1], 0.44, vila, 2])
			"templo":
				q.append(["templo", s["pos"] + c * 31.0, -c, 0.735, vila, 2])
			"lago":
				q.append(["lago", s["pos"] + c * 42.5 + Vector2(c.y, -c.x) * 14.0, -c, 0.90, vila, 2])
			"alagado":
				q.append(["alagado", s["pos"] + c * 34.0, -c, 0.262, vila, 2])
		if s["tipo"] in ["bambuzal", "templo", "lago", "alagado"]:
			obra.append([s["id"], s])
	q.append(["vila", w.spawn + Vector2(1.0, 11.0), Vector2(0, -1), 0.33, vila, 2])
	obra.push_front(["inicio", {"kind": "vila", "pos": w.spawn, "h": w.spawn_h, "id": "inicio", "seed": 77 + w.planet, "home": true}])
	q.append(["susuki", w.spawn + Vector2(-149, 893), Vector2(-1, -1), 0.722, vila, 2])
	var cp: Vector2 = w.spawn + Vector2(576, -704)
	q.append(["campo", cp, (w.fuji0 - cp).normalized() if w.fuji0.x != INF else Vector2(1, 0), 0.34, campo_, 2])
	for z in q:
		var o: Vector2 = (z[2] as Vector2).normalized()
		onde[z[0]] = {"v": vistas.poe(z[1], o, z[5], z[4]), "p": z[1], "olha": Vector3(o.x, 0, o.y), "anda": Vector3(-o.y, 0, o.x), "hora": z[3]}
	tropa = Exercito.new()
	main.add_child(tropa)
	var g: Vector3 = _chao(onde["campo"]["p"])
	tropa.monta(w, g, onde["campo"]["olha"], [420, 700, 1100, 1360][clampi(main.gfx, 0, 3)])
	tropa.visible = false
	lamina = MeshInstance3D.new()
	lamina.mesh = Luz.quad()
	lamina.material_override = Luz.tinta("tempestade", {})
	lamina.material_override.render_priority = -120
	lamina.custom_aabb = AABB(Vector3(-9999, -9999, -9999), Vector3(19998, 19998, 19998))
	lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamina.visible = false
	main.add_child(lamina)


func _chao(a: Vector2) -> Vector3:
	var w = main.world
	return Vector3(a.x - w.ox, w.height(a.x, a.y), a.y - w.oz)


var obra_t := 0.0
func _ergue_mapa(delta: float) -> void:
	var w = main.world
	tropa.planta()
	if serra == null and w.fuji0.x != INF:
		var an: Dictionary = vistas.aneis[vistas.l[onde["campo"]["v"]]["anel"]]
		if an["far"] != null and an.has("far_c"):
			serra = Serra.new()
			main.add_child(serra)
			serra.monta(w, an["far"], Vector3(an["far_c"].x - w.ox, 0, an["far_c"].y - w.oz), onde["campo"]["olha"], -onde["campo"]["anda"])      # cai para a esquerda, onde não tem árvore na frente
	if t < 0.5:      # as pinturas pesadas aparecem uma vez enquanto a tela ainda está preta, para não travar na hora delas
		tropa.visible = true
		lamina.visible = true
		for g in tropa.get_children():
			g.extra_cull_margin = 16384.0
	elif not feito.has("frio") and cena == "roda":
		feito["frio"] = true
		tropa.visible = false
		lamina.visible = false
		for g in tropa.get_children():
			g.extra_cull_margin = 0.0
	main.places._povoa(delta)
	obra_t -= delta
	if not obra.is_empty() and obra_t <= 0.0:
		var q: Array = obra[0]
		if q[1]["kind"] != "vila" or main.places._city_ready(q[1], Vector2(INF, INF)):
			main.places.live[q[0]] = main.places._build(q[1])
			obra.pop_front()
			obra_t = 0.5
			if obra.is_empty():
				Jardins.luz(w)
	if b_() < 28.0:
		w.update(base + Vector3(0, 300, 0))


func b_() -> float:
	return t / TEMPO


# o corte para outro lugar: o que não deu tempo de carregar é trocado por um que deu
func _vai(nome_: String) -> Dictionary:
	var v: Dictionary = onde.get(nome_, {})
	if v.is_empty() or not vistas.pronta(v["v"]):
		for k in onde:
			if vistas.pronta(onde[k]["v"]):
				v = onde[k]
				break
	if v.is_empty():
		v = onde["campo"]
	vistas.vai(v["v"])
	var e: Environment = main.world.env
	e.background_mode = fundo0[0]
	e.background_color = fundo0[1]
	e.fog_enabled = fundo0[2]
	main.world.gray = 0.0
	main.world.clock = v["hora"]
	main.world.pinta_t = 0.0
	main.world.advance(0.0)
	main.world.pinta_k = Vector4.ZERO
	main.world.paint_mats()
	Jardins.luz(main.world)
	# o capim do lugar novo nasce já na frente da câmera, no quadro do corte
	for i in 6:
		main.world.campo.update(_chao(v["p"] + Vector2(v["olha"].x, v["olha"].z) * 5.0))
	return v


func _pisa(p: Vector3) -> Vector3:
	p.y = main.world.ground(p.x, p.z)
	return p


# ------------------------------------------------ 3: o mapa. Um passo em cada lugar e o passo não para
# [lugar, jeito da câmera, som do passo]. "lado": o passo atravessa a tela; "costas": a câmera vai atrás e ele entra na paisagem
const LUGARES := [["neve", "lado", "passo_neve"], ["bambuzal", "costas", "passo_mato"], ["vila", "lado", "passo_chao"], ["templo", "costas", "passo_chao"],
	["lago", "lado", "passo_mato"], ["alagado", "costas", "passo_mato"], ["susuki", "costas", "passo_mato"]]
const PASSADA := 0.742 / TEMPO        # metros por segundo: um passo de 74 cm por batida
var lugar := {}
var n_lugar := -1
func _entra_mapa() -> void:
	_some_todos()
	nome.visible = false
	n_lugar = -1
	branco.color = Color(1, 1, 1, 1.0)
	_poe("capuz", Vector3.ZERO, Vector3.FORWARD, "c/calma", 1.0)
	elenco["capuz"].prancha.sai = 0.0


func _mapa(u: float, _delta: float) -> void:
	var h = elenco["capuz"]
	var n := mini(int(u / _bt(4.0)), LUGARES.size() - 1)
	var v := u - _bt(4.0) * n
	var q: Array = LUGARES[n]
	if n != n_lugar:
		n_lugar = n
		lugar = _vai(q[0])
		cen["roda"].visible = q[0] == "neve"
		if q[0] == "neve":
			var ch: ShaderMaterial = cen["roda"].get_meta("chuva")
			cen["roda"].get_meta("chao_no").visible = false
			ch.set_shader_parameter("neve", 1.0)
			ch.set_shader_parameter("abre", 0.0)
			ch.set_shader_parameter("cor", Color.WHITE)
		main.fx.sound(q[2], 0.85, 4.0)
	var costas: bool = q[1] == "costas"
	var vai_: Vector3 = lugar["anda"]
	if costas:
		vai_ = lugar["trilha"] if lugar.has("trilha") else lugar["olha"]
	# a passada é a da música: um pé por batida, sem pular quando o lugar troca
	var a: Animation = h.anim.get_animation("c/calma")
	h.anim.speed_scale = 0.0
	h.anim.seek(fposmod(u / _bt(2.0), 1.0) * a.length, true)
	var p := _pisa(_chao(lugar["p"]) + vai_ * (PASSADA * (v - _bt(2.0))))
	h.global_transform = Transform3D(Basis.looking_at(vai_, Vector3.UP), p)
	h.velocity = vai_ * PASSADA
	h.grounded = true
	var k := int(floorf(u / _bt(1.0)))
	if _ja(u, _bt(k), "pe%d" % k) and k > 0:
		main.fx.sound(q[2], randf_range(0.85, 0.95), 2.0)
	cen["roda"].global_position = p
	if n == 0:
		cen["roda"].get_meta("chuva").set_shader_parameter("agora", t)
	# quem está na vila para e olha
	if q[0] == "vila":
		for z in main.places.live.values():
			for c in z.get_children():
				if c.get("gaze") != null and c.get("who") != null:
					c.gaze = p + Vector3(0, 1.6, 0)
	# ele olha em volta: está conhecendo o lugar
	h.gaze = h.bone_at("Head") + vai_ * 4.0 + lugar["olha"].rotated(Vector3.UP, 0.6 * sin(u * 0.9)) * 3.0 + Vector3(0, 0.5, 0)
	main.world.update(p)
	if costas:
		var r := vai_.cross(Vector3.UP)
		_olha(p - vai_ * lerpf(4.9, 4.3, v / _bt(4.0)) + r * 0.85 + Vector3(0, 1.45, 0), p + vai_ * 12.0 - r * 0.3 + Vector3(0, 1.75, 0), 52.0, 0.0, 0.008)
	else:
		# a câmera vai do lado dele, sempre na mesma distância: só o mundo muda
		var foco: Vector3 = p + Vector3(0, 1.12, 0) + vai_ * 0.35
		_olha(foco - lugar["olha"] * 4.3 + Vector3(0, 0.02 + 0.06 * sin(u * 0.4), 0), foco + Vector3(0, 0.10, 0), 44.0, 0.0, 0.006)


# ------------------------------------------------ 4: mil
const CORTA := 14.0          # a batida do golpe
const CLICA := 25.0          # a batida em que a bainha fecha
var fuji_y := 0.0
func _entra_exercito() -> void:
	_some_todos()
	for z in solto:
		if is_instance_valid(z):
			z.queue_free()
	solto.clear()
	lugar = _vai("campo")
	tropa.visible = true
	tropa.mat.set_shader_parameter("clique", -1.0)
	var h = elenco["heroi"]
	h.prancha.veste("nanquim")
	h.armado = false
	_poe("heroi", _pisa(_chao(onde["campo"]["p"])), lugar["olha"], "p/lam_nguarda", 0.0, 0.50)
	h.prancha.sai = 0.0


# 1 tempestade, 0 céu limpo
func _tempo(k: float) -> void:
	main.world.gray = k
	main.world.pinta_k = Vector4.ZERO
	main.world.advance(0.0)
	tropa.mat.set_shader_parameter("ceu", Vector3(0.30, 0.34, 0.42) * (1.0 - 0.45 * k))


# lente longa: ele fica do tamanho dele e a montanha cresce atrás, que é ela que vai ser cortada
func _de_longe(p: Vector3, o: Vector3, d: Vector3, dist: float) -> void:
	var c := p - o * dist - d * dist * 0.165 + Vector3(0, 0.95, 0)
	_olha(c, c + o * 100.0 - d * 3.0 + Vector3(0, 10.6, 0), 21.0, 0.0, 0.004)


# o corte sai da lâmina e atravessa o campo rente ao chapéu deles, crescendo, até sumir dentro da montanha
var risco_v: MeshInstance3D
func _voa_risco(g: float, p: Vector3, o: Vector3, d: Vector3) -> void:
	if risco_v == null and g > 0.0 and g < 0.5 and serra:
		risco_v = MeshInstance3D.new()
		risco_v.mesh = Luz.quad()
		risco_v.material_override = Luz.tinta("risco_cena", {"cor": Color(0.72, 0.86, 1.0), "t": 0.16})
		risco_v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		risco_v.extra_cull_margin = 16384.0
		main.add_child(risco_v)
		solto.append(risco_v)
	if risco_v == null:
		return
	if g > 0.42 or not is_instance_valid(risco_v):
		if is_instance_valid(risco_v):
			risco_v.queue_free()
		risco_v = null
		return
	var k := pow(clampf(g / 0.42, 0.0, 1.0), 2.2)
	var de_ := p + o * 5.0 + Vector3(0, 1.9, 0)
	var at: Vector3 = de_.lerp(serra.global_position - o * 420.0, k)
	risco_v.global_transform = Transform3D(Basis(serra.desce, serra.n, serra.desce.cross(serra.n)), at)
	risco_v.material_override.set_shader_parameter("compr", maxf(2.2, at.distance_to(p) * 0.075 * (1.0 - k)))
	risco_v.material_override.set_shader_parameter("grosso", 0.05 + at.distance_to(p) * 0.005)


func _exercito(u: float, delta: float) -> void:
	var h = elenco["heroi"]
	var o: Vector3 = lugar["olha"]
	var d: Vector3 = lugar["anda"]
	var p: Vector3 = h.global_position
	var b := u / TEMPO
	var cl := u - _bt(CLICA)
	var m: ShaderMaterial = lamina.material_override
	tropa.anda(delta, cl)
	if serra:
		serra.anda(u - _bt(CORTA), cl)
	_tempo(0.95 - 0.95 * smoothstep(0.0, 1.2, cl))
	main.world.update(p)
	if b < CORTA:
		var sobe := smoothstep(5.0, 11.0, b)
		h.set_aura(b > 5.0, ac, 0.4 + 1.0 * sobe)
		h.prancha.sai = 0.07 * smoothstep(CORTA - 2.0, CORTA - 1.6, b)
		_maos_no_cabo(h)
		lamina.visible = true
		m.set_shader_parameter("perto", 9.0)
	m.set_shader_parameter("sombra", 1.0 - 0.6 * smoothstep(0.0, 0.5, cl))
	if _ja(b, 1.0, "trovao"):
		main.fx.sound("trovao", 0.9, 2.0)
	if b < 4.0:
		# rente às lanças: o exército não acaba
		var s := u / _bt(4.0)
		var at: Vector3 = p + o * lerpf(15.5, 16.5, s) + d * lerpf(-9.0, 1.0, s)
		at.y = main.world.ground(at.x, at.z) + lerpf(1.25, 1.9, s)
		_olha(at, at + o * 14.0 + d * lerpf(9.0, 5.0, s) + Vector3(0, 0.9, 0), 50.0, 0.0, 0.01)
	elif b < 8.0:
		var s := (b - 4.0) / 4.0
		_de_longe(p, o, d, lerpf(12.0, 11.2, s))
	elif b < CORTA - 1.0:
		var s := (b - 8.0) / 4.0
		var c: Vector3 = h.bone_at("Head")
		_olha(c + o * lerpf(1.5, 1.15, s) - d * 0.35 + Vector3(0, -0.32, 0), c + Vector3(0, 0.02, 0), 34.0, 0.04, 0.006)
	elif b < CLICA - 5.0:
		if _ja(b, CORTA, "golpe"):
			if serra:
				serra.liga(true)
			h.set_aura(false)
			h.aura_size = 0.0
			h.armado = true
			h.prancha.sai = 0.0
			h.reach.clear()
			h.play("p/lam_nsolta", 1.0, true, 0.0)
			h.prancha.mao = 1.0
			branco.color = Color(1, 1, 1, 0.30)
			main.fx.sound("lam_corte", 0.7, 6.0)
			main.fx.sound("gr_risco", 1.0, 2.0)
			main.fx.shake(0.35)
		if b < CORTA:
			_maos_no_cabo(h)
		_de_longe(p, o, d, 11.0)
		_voa_risco(u - _bt(CORTA) - 0.10, p, o, d)
	else:
		# ele já deu as costas; a bainha vai fechando, e nada se mexe
		if _ja(b, CLICA - 5.0, "costas"):
			h.armado = false
			_poe("heroi", p, -o, "p/lam_nguarda", 0.0, 0.50)
			lamina.visible = true
		h.prancha.sai = lerpf(0.22, 0.05, smoothstep(CLICA - 4.5, CLICA - 0.9, b))
		if b > CLICA - 0.5:
			h.prancha.sai = lerpf(0.05, 0.0, smoothstep(CLICA - 0.15, CLICA, b))
		_maos_no_cabo(h)
		if b < CLICA - 2.4:
			var c: Vector3 = h.prancha.casas[0].global_transform * Vector3(0, 0, -0.50)
			_olha(c + Basis.looking_at(-o, Vector3.UP) * perto_mao, c + Vector3(0, 0.02, 0), 34.0, 0.04, 0.003)
		else:
			var s := smoothstep(CLICA - 2.4, CENAS[4][0] - CENAS[3][0], b)
			lamina.visible = true
			_de_longe(p, o, d, lerpf(10.4, 11.0, s))
		if _ja(b, CLICA, "clica"):
			branco.color = Color(1, 0.98, 0.92, 0.95)
			main.fx.sound("lam_saca", 1.35, 4.0)
			main.fx.sound("trovao", 0.7, 6.0)
			main.fx.sound("boom", 0.7, 4.0)
			main.fx.sound("gr_abre", 0.7, 5.0)
			main.fx.shake(1.3)
			h.velocity = -o * 12.0
			for i in 16:
				var at: Vector3 = p + o * randf_range(16.0, 60.0) + d * randf_range(-26.0, 26.0)
				main.fx.dust(_pisa(at), 4, 6.0)
		if cl > 0.0:
			h.velocity = -o * 12.0 * exp(-cl * 1.3)


# ------------------------------------------------ 5: de pé
func _entra_de_pe() -> void:
	elenco["heroi"].velocity = Vector3.ZERO


func _de_pe(u: float, delta: float) -> void:
	lamina.material_override.set_shader_parameter("sombra", lerpf(0.4, 0.2, smoothstep(0.0, 3.0, u)))
	var h = elenco["heroi"]
	var o: Vector3 = onde["campo"]["olha"]
	var d: Vector3 = onde["campo"]["anda"]
	var p: Vector3 = h.global_position
	var b := u / TEMPO
	var m: ShaderMaterial = lamina.material_override
	if serra:
		serra.anda(99.0, _bt(CENAS[4][0] - CENAS[3][0] - CLICA) + u)
	tropa.anda(delta, _bt(CENAS[4][0] - CENAS[3][0] - CLICA) + u)
	main.world.update(p)
	if b < 3.5:
		if _ja(b, 0.0, "solta"):
			h.reach.clear()
			h.play("p/calm", 1.0, true, 0.6)
		var s := b / 3.5
		_de_longe(p, o, d, lerpf(11.0, 13.0, s))
		m.set_shader_parameter("perto", 22.0)
		return
	var c = elenco["capuz"]
	if _ja(b, 3.5, "perto"):
		h.on(false)
		_poe("capuz", p, -o, "p/calm", 1.0)
		c.prancha.sai = 0.0
	# as duas mãos puxam a beira do capuz; a última batida é ele já no lugar
	var puxa := smoothstep(4.2, 6.5, b)
	var w := 1.0 - smoothstep(6.8, 7.5, b)
	c.solta_braco = b < 7.0
	c.gaze = q_cab(c) - o * 1.5 + Vector3(0, lerpf(0.1, -0.50, puxa), 0)
	var r := o.cross(Vector3.UP)      # a direita dele, que está de costas para o exército
	if c.global_transform.basis.x.dot(r) < 0.0:
		r = -r
	var at: Vector3 = c.bone_at("Head") + Vector3(0, lerpf(0.190, 0.115, puxa), 0) - o * lerpf(0.12, 0.155, puxa) + r * 0.065
	_natural(c, "r", at, o, w, 0.8)
	var s := (b - 3.5) / 4.5
	var q: Vector3 = c.bone_at("Head")
	_olha(q - o * lerpf(1.30, 1.50, s) + d * 0.34 + Vector3(0, -0.22, 0), q - d * 0.30 + Vector3(0, 0.05, 0), 36.0, 0.0, 0.005)
	m.set_shader_parameter("perto", 6.0)
	if _ja(b, 6.5, "ultima"):
		main.fx.sound("boom", 0.8, 3.0)
	if b > 7.2:
		preto.color.a = clampf((b - 7.2) / 0.7, 0.0, 1.0)


func q_cab(f) -> Vector3:
	return f.bone_at("Head")
