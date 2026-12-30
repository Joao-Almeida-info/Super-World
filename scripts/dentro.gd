extends Node3D
# O MUNDO DE DENTRO. Com a vida por um fio, ele junta as mãos e abre o lugar de onde tirou a força.
# O do Humano é o terreiro da infância, do tamanho que parecia quando ele media um metro: a cerca, o machado e a lenha lutam com ele.
# Cada raça terá o seu (RACAS). Enquanto está aberto, ocupa o lugar de main.masmorra: o mundo de fora some e descansa.
# Lá dentro ninguém morre: o golpe que derrubaria fica guardado (segura) e cai quando o papel rasga, já no mundo de verdade.
const PISO := "passo_mato"
const RACAS := ["Humano"]
const NIVEL := 10
const ALTO := 300.0
const ESC := 8.0              # um passo de criança vale oito
const R := 26.0
const ABRE := 2.95            # quando a tinta já tomou tudo
const MOSTRA := 5.5           # quando a luta volta
const Tinta := Color(0.075, 0.062, 0.070)

var main
var pl
var foe = null
var on := false
var fase := ""                 # gesto, ergue, luta, rasga, folego
var t := 0.0
var dura := 20.0
var ritmo := 1.0
var cam: Camera3D
var tela: MeshInstance3D
var folha := ShaderMaterial.new()
var pecas := {}                # nome -> malha
var cena: Node3D
var subindo: Array = []        # [no, atraso, fundo, alto]
var escondido: Array = []
var chao0 := Vector3.ZERO
var longe0 := 4000.0
var gota: MeshInstance3D
var pingou := false
var guardado := 0.0            # o que ele levaria se o mundo deixasse
var vivos: Array = []          # estacas, toras, machado: {no, t, ...}
var espera := {"blast": 0.0, "beam": 0.0}
var porta: Node3D
var porta_k := 0.0
var folha_foto: ColorRect
var camada: CanvasLayer
var clima := []
static var mat: StandardMaterial3D


static func motivo(m) -> String:
	var p = m.player
	if p.race not in RACAS or m.dentro != null or m.masmorra != null or m.espaco.on or m.testing or m.talking or m.clash:
		return "nao"
	if not is_instance_valid(m.enemy) or m.enemy.dead or m.enemy.get("remoto") == true or m.online.ligado() or p.dead or p.raiva.on() or m.agua.swim:
		return "nao"
	if m.livre.on:
		return ""
	if m.progress.level < NIVEL or p.hp > p.max_hp * 0.40 or p.ki < p.max_ki * 0.35:
		return "nao"
	return ""


func abre(m) -> void:
	main = m
	pl = main.player
	foe = main.enemy
	main.dentro = self
	process_priority = 902
	for q in ["quintal", "arvore_conta", "lenha", "estaca", "machado", "tora", "porta", "capim"]:
		ResourceLoader.load_threaded_request("res://models/dentro/%s.res" % q)
	var n: Dictionary = main.progress.n
	n["mundo_vez"] = int(n.get("mundo_vez", 0)) + 1
	ritmo = 1.0 if n["mundo_vez"] <= 2 else 1.6       # quem já viu não precisa ver tudo de novo
	dura = 12.0 + 12.0 * pl.ki / pl.max_ki
	fase = "gesto"
	pl.velocity = Vector3.ZERO
	pl.flying = false
	pl.falling = false
	pl.show_body(true)
	pl.armado = false
	var c: Vector3 = pl.global_position
	pl.global_position.y = maxf(main.world.ground(c.x, c.z), c.y - 400.0)
	chao0 = pl.global_position
	pl.face(foe.global_position - pl.global_position)
	pl.start_action("mundo", 99.0)
	pl.play("p/mundo_abre", ritmo, true, 0.12)
	pl.invul = 99.0
	main.fx.lugar({})
	main.ajustes.calada = true
	main.ajustes.music("", 0.25)
	main.fx.sound("an_vacuo", 0.7, 0.0)
	cam = Camera3D.new()
	cam.near = 0.06
	cam.far = main.camera.far
	add_child(cam)
	cam.make_current()
	folha.shader = load("res://shaders/desenho_luta.gdshader")
	folha.render_priority = 126
	folha.set_shader_parameter("ruido", load("res://texturas/pincel_ruido.png"))
	folha.set_shader_parameter("centro", chao0)
	tela = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	tela.mesh = q
	tela.material_override = folha
	tela.extra_cull_margin = 16000.0
	tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tela)
	gota = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.028
	s.height = 0.085
	s.radial_segments = 10
	s.rings = 6
	gota.mesh = s
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(0.01, 0.01, 0.015)
	gota.material_override = gm
	gota.visible = false
	add_child(gota)
	main.hud.visible = false


func _mat() -> StandardMaterial3D:
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 1.0
		mat.metallic_specular = 0.0
	return mat


func _peca(nome: String, esc: float, pai: Node3D) -> MeshInstance3D:
	if not pecas.has(nome):
		pecas[nome] = ResourceLoader.load_threaded_get("res://models/dentro/%s.res" % nome)
	var m := MeshInstance3D.new()
	m.mesh = pecas[nome]
	m.material_override = _mat()
	m.scale = Vector3.ONE * esc
	pai.add_child(m)
	return m


func chao() -> float:
	return global_position.y


# ------------------------------------------------------------------ a troca de mundo, com a tela toda preta
func _troca() -> void:
	var w = main.world
	global_position = chao0 + Vector3(0, ALTO, 0)
	on = true
	main.masmorra = self
	main.in_room = true
	for c in w.get_children():
		if c is GeometryInstance3D or (c is Node3D and not c is Light3D and not c is WorldEnvironment):
			if c.visible and c.find_children("*", "Light3D", true, false).is_empty():
				escondido.append(c)
				c.visible = false
	for c in main.get_children():
		if c is Node3D and c.visible and c not in [self, pl, foe, main.fx, main.camera, w, main.espadas, pl.prancha]:
			escondido.append(c)
			c.visible = false
	w.chao_fixo = global_position.y
	clima = [w.env.fog_enabled]
	w.env.fog_enabled = false
	cam.far = 900.0
	longe0 = main.camera.far
	main.camera.far = 900.0
	# frente dele vira a frente da casa: o quintal sempre se levanta de cara para a luta
	var fr: Vector3 = -pl.global_transform.basis.z
	cena = Node3D.new()
	add_child(cena)
	cena.rotation.y = atan2(-fr.x, -fr.z)
	pl.global_position = global_position + fr * -2.6
	foe.global_position = global_position + fr * 2.6
	foe.face(-fr)
	for a in [pl, foe]:
		a.velocity = Vector3.ZERO
	pl.flying = false
	foe.play("p/idle", 1.0, true, 0.2)
	var piso := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	piso.mesh = pm
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/chao_papel.gdshader")
	cm.set_shader_parameter("ruido", load("res://texturas/pincel_ruido.png"))
	piso.material_override = cm
	cena.add_child(piso)
	var bola := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 440.0
	b.height = 880.0
	bola.mesh = b
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cs := ShaderMaterial.new()
	cs.shader = load("res://shaders/ceu_dentro.gdshader")
	cs.set_shader_parameter("ruido", load("res://texturas/pincel_ruido.png"))
	bola.material_override = cs
	cena.add_child(bola)
	# o que se levanta do chão: casa e cerca primeiro, depois a árvore, depois a lenha
	for q in [["quintal", Vector3(0, 0, 3.0), 0.10, 46.0], ["arvore_conta", Vector3(-7.4, 0, -4.2), 0.55, 52.0], ["lenha", Vector3(6.6, 0, -1.6), 0.95, 14.0]]:
		var no := Node3D.new()
		no.position = (q[1] as Vector3) * ESC
		if q[0] == "lenha":
			no.rotation.y = -1.1
		cena.add_child(no)
		_peca(q[0], ESC, no)
		subindo.append([no, q[2], q[3], false])
		no.position.y = -q[3]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ResourceLoader.load_threaded_get("res://models/dentro/capim.res")
	mm.instance_count = 150
	var rg := RandomNumberGenerator.new()
	rg.seed = 5
	for i in 150:
		var a := rg.randf() * TAU
		var r := R + 3.0 + 42.0 * pow(rg.randf(), 1.3)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3.ONE * rg.randf_range(1.6, 4.2)), Vector3(cos(a) * r, 0, sin(a) * r)))
	var cp := MultiMeshInstance3D.new()
	cp.multimesh = mm
	cp.material_override = _mat()
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cno := Node3D.new()
	cena.add_child(cno)
	cno.add_child(cp)
	subindo.append([cno, 0.30, 5.0, false])
	cno.position.y = -5.0
	porta = Node3D.new()
	add_child(porta)
	_peca("porta", 5.2, porta)
	porta.visible = false
	folha.set_shader_parameter("mundo", 1.0)
	folha.set_shader_parameter("noite", 0.0)
	main.fx.sound("rasga", 0.55, -2.0)


func _process(delta: float) -> void:
	if main == null:
		return
	match fase:
		"gesto", "ergue":
			_abrindo(delta)
		"luta":
			_luta(delta)
		"rasga":
			_rasgando(delta)
		"folego":
			t += delta
			pl.ki = minf(pl.ki, t * 2.0)      # gastou tudo: o ki volta devagar
			if t > 9.0:
				main.dentro = null
				queue_free()
	if on:
		_luz()


func _luz() -> void:
	var w = main.world
	w.sun.global_transform.basis = Basis.looking_at(cena.global_transform.basis * Vector3(0.55, -0.62, 0.45).normalized(), Vector3.UP)
	w.sun.light_color = Color(1, 1, 1)
	w.sun.light_energy = 1.15
	w.env.ambient_light_color = Color(0.72, 0.72, 0.74)


func _abrindo(delta: float) -> void:
	t += delta * ritmo
	pl.invul = 9.0
	main.hud.visible = false
	if not is_instance_valid(foe):
		_solta_tudo()
		return
	foe.freeze(0.2)
	foe.velocity = Vector3.ZERO
	var g: Transform3D = pl.global_transform
	var fr := -g.basis.z
	var ld := g.basis.x
	folha.set_shader_parameter("passo", floorf(t * 7.0))
	if fase == "gesto":
		pl.global_position = chao0
		folha.set_shader_parameter("quem1", Vector4(chao0.x, chao0.y, chao0.z, 0.62))
		var fp: Vector3 = foe.global_position
		folha.set_shader_parameter("quem2", Vector4(fp.x, fp.y, fp.z, 0.62))
		# 1 as mãos; 2 a gota; 3 a tinta correndo, visto de cima
		if t < 1.02:
			_cam(chao0 + fr * lerpf(2.15, 1.85, t) + ld * 0.75 + Vector3(0, 1.22, 0), chao0 + Vector3(0, 1.30, 0), 40.0)
		elif t < 1.66:
			_cam(chao0 + fr * 1.15 - ld * 0.95 + Vector3(0, 0.34, 0), chao0 + fr * 0.30 + Vector3(0, 0.62, 0), 52.0)
		else:
			var u := smoothstep(1.66, 2.8, t)
			_cam(chao0 - fr * lerpf(2.6, 9.0, u) + ld * lerpf(1.0, 4.0, u) + Vector3(0, lerpf(1.0, 7.5, u), 0), chao0 + fr * lerpf(1.0, 6.0, u) + Vector3(0, 0.6, 0), 62.0)
		# a gota sai da ponta dos dedos
		var mao: Vector3 = pl._bone_at("hand_r") + Vector3(0, -0.10, 0) + fr * 0.05
		if t > 1.06 and not pingou:
			gota.visible = true
			var q := clampf((t - 1.22) / 0.30, 0.0, 1.0)
			gota.global_position = Vector3(mao.x, lerpf(mao.y, chao0.y, q * q), mao.z)
			gota.scale = Vector3.ONE * smoothstep(1.06, 1.22, t)
			if q >= 1.0:
				pingou = true
				gota.visible = false
				folha.set_shader_parameter("centro", Vector3(mao.x, chao0.y, mao.z))
				main.fx.sound("gr_tinta", ritmo, 3.0)
				main.ajustes.buzz(50)
		if pingou:
			var u := (t - 1.52) / (ABRE - 1.52)
			folha.set_shader_parameter("raio", 0.25 * smoothstep(0.0, 0.08, u) + 90.0 * pow(u, 3.4))
			folha.set_shader_parameter("apaga", smoothstep(0.80, 1.0, u))
		if t >= ABRE:
			fase = "ergue"
			_troca()
		return
	var v := t - ABRE
	_cor_neles()
	folha.set_shader_parameter("apaga", 1.0 - smoothstep(0.05, 0.40, v))
	folha.set_shader_parameter("pinta", smoothstep(0.0, 1.0, clampf(v / 0.95, 0.0, 1.0)))
	for s in subindo:
		var k := clampf((v - 0.15 - s[1]) / 0.62, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0) + sin(k * PI) * 0.05 * (1.0 - k)
		s[0].position.y = -float(s[2]) * (1.0 - e)
		if k > 0.02 and not s[3]:
			s[3] = true
			main.fx.sound("pedrao", 0.55, 1.0)
			main.fx.shake(0.35)
			main.ajustes.buzz(40)
	# de criança: a câmera nasce baixa, atrás dele, e olha para cima
	var c0 := global_position
	var u2 := smoothstep(0.0, MOSTRA - ABRE, v)
	_cam(c0 - fr * lerpf(5.4, 7.6, u2) + ld * lerpf(1.6, 2.4, u2) + Vector3(0, lerpf(0.35, 1.9, u2), 0), c0 + fr * 14.0 + Vector3(0, lerpf(9.0, 3.4, u2), 0), 68.0)
	if t >= MOSTRA:
		_comeca()


func _cor_neles() -> void:
	for q in [["quem1", pl], ["quem2", foe]]:
		if is_instance_valid(q[1]):
			var p: Vector3 = q[1].global_position
			folha.set_shader_parameter(q[0], Vector4(p.x, p.y, p.z, 1.15))


func _cam(de: Vector3, para: Vector3, lente: float) -> void:
	cam.fov = lente
	cam.global_position = de
	cam.look_at(para)


func _comeca() -> void:
	fase = "luta"
	t = 0.0
	folha.set_shader_parameter("pinta", 1.0)
	folha.set_shader_parameter("apaga", 0.0)
	pl.action = ""
	pl.invul = 0.3
	pl.play("p/idle", 1.0, true, 0.25)
	foe.hold = 0.0
	foe.anim.speed_scale = 1.0
	foe.open_up()
	main.camera.make_current()
	var fr: Vector3 = -pl.global_transform.basis.z
	main.cam_yaw = atan2(-fr.x, -fr.z)
	main.cam_focus = pl.global_position + Vector3(0, 1.4, 0)
	main.hud.visible = true
	main.ajustes.calada = false
	main._msg("O TERREIRO\nAtacar, Rajada, Onda e Defesa são daqui agora" if int(main.progress.n["mundo_vez"]) <= 3 else "O TERREIRO", 3.0)


func objetivo() -> String:
	return "O terreiro fica aberto enquanto durar o ki"


func usa(_u) -> void:
	pass


# chamado no lugar das coisas do mundo aberto
func tick(_delta: float) -> void:
	main.use_now = {}
	main.buttons["use"].visible = false
	main.buttons["heal"].set_caption("x%d" % main.progress.flasks)


func _luta(delta: float) -> void:
	t += delta
	for k in espera:
		espera[k] = maxf(0.0, espera[k] - delta)
	pl.ki = pl.max_ki * clampf(1.0 - t / dura, 0.0, 1.0)      # o ki é a vela
	_cor_neles()
	folha.set_shader_parameter("passo", floorf(t * 7.0))
	# quando falta pouco, a beira do papel começa a escurecer
	folha.set_shader_parameter("apaga", 0.28 * smoothstep(dura - 3.5, dura, t))
	for a in [pl, foe]:
		if not is_instance_valid(a):
			continue
		var p: Vector3 = a.global_position - global_position
		var h := Vector2(p.x, p.z)
		if h.length() > R:
			h = h.normalized() * R
			a.global_position = global_position + Vector3(h.x, p.y, h.y)
		if p.y > 20.0:
			a.global_position.y = global_position.y + 20.0
	_porta(delta)
	_vivos(delta)
	if pl.dead or main.player_dead or not is_instance_valid(foe) or foe.dead or guardado > 0.0 and t > 0.6 or t >= dura:
		if fase == "luta" and not (guardado > 0.0 and pl.action == "atk" and t < dura):
			_rasga()


# ------------------------------------------------------------------ o terreiro luta
# devolve true quando o botão é daqui
func botao(key: String) -> bool:
	if fase != "luta":
		return fase != "folego"
	if key not in ["blast", "beam"]:
		return key in ["ki", "tp"]
	if pl.busy() or espera[key] > 0.0 or not is_instance_valid(foe):
		return true
	pl.face(foe.global_position - pl.global_position)
	if key == "blast":
		espera[key] = 2.4
		pl.start_action("mundo", 0.72)
		pl.play("p/mundo_ergue", 1.0, true, 0.06)
		main.fx.voice("voz_golpe2", pl.tone)
		vivos.append({"q": "cerca", "t": -0.22, "n": 0, "de": pl.global_position, "ate": foe.global_position, "nos": [], "bateu": false})
	else:
		espera[key] = 6.0
		pl.start_action("mundo", 1.25)
		pl.play("p/mundo_racha", 1.0, true, 0.08)
		main.fx.voice("voz_onda", pl.tone)
		var no := Node3D.new()
		add_child(no)
		_peca("machado", 17.0, no)
		no.visible = false
		vivos.append({"q": "machado", "t": 0.0, "no": no, "bateu": false, "ate": foe.global_position, "zuniu": false})
	return true


# acertou um golpe que derruba: a pilha de lenha responde
func _lenha(em: Vector3) -> void:
	for i in 3:
		var no := Node3D.new()
		add_child(no)
		_peca("tora", 3.4, no)
		var de: Vector3 = cena.global_transform * Vector3(52.0 + randf_range(-4, 4), 9.0, -12.0 + randf_range(-5, 5))
		no.global_position = de
		vivos.append({"q": "tora", "t": -0.10 * i, "no": no, "de": de, "ate": em + Vector3(randf_range(-0.9, 0.9), 0.4, randf_range(-0.9, 0.9)), "gira": Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9)), "bateu": false})


var meu := false          # dano que veio do terreiro: não chama lenha de novo
func _bate(q: float, forca: float, sobe := 0.0) -> void:
	if not is_instance_valid(foe) or foe.dead:
		return
	meu = true
	if foe.state in ["guard", "evade"]:
		foe._set_state("stagger")
	var b: Dictionary = foe.plain_blow(foe.global_position + (pl.global_position - foe.global_position).normalized(), forca)
	if sobe > 0.0:
		b["dir"] = (b["dir"] + Vector3.UP * sobe).normalized()
	main.golpe_conta(true, forca > 1.5)
	foe.take_damage(pl.dmg * q * pl.power(), true, "", b)
	meu = false


func _vivos(delta: float) -> void:
	for d in vivos:
		d["t"] += delta
		var x: float = d["t"]
		match d["q"]:
			"cerca":
				# uma ripa atrás da outra, da mão dele até o pé do outro
				var n := 9
				while d["n"] < n and x > d["n"] * 0.042 and x > 0.0:
					var u: float = (d["n"] + 1.0) / n
					if is_instance_valid(foe) and u < 0.99:
						d["ate"] = foe.global_position
					var linha: Vector3 = d["ate"] - d["de"]
					linha.y = 0.0
					var no := Node3D.new()
					add_child(no)
					var m := _peca("estaca", lerpf(2.6, 5.4, u), no)
					var lado: Vector3 = linha.normalized().cross(Vector3.UP) * (0.55 if d["n"] % 2 == 0 else -0.55) * (1.0 - u * 0.6)
					no.global_position = Vector3(d["de"].x, chao(), d["de"].z) + linha * u + lado
					no.rotation = Vector3(0, atan2(linha.x, linha.z), 0)
					m.rotation = Vector3(lerpf(0.55, 0.22, u), randf_range(-0.2, 0.2), randf_range(-0.14, 0.14))
					d["nos"].append([no, x])
					main.fx.sound("pau", 1.2 - 0.06 * d["n"], -3.0)
					main.fx.dust(no.global_position, 3, 0.8)
					main.fx.shake(0.10 + 0.02 * d["n"])
					d["n"] += 1
				for q in d["nos"]:
					var k := clampf((x - q[1]) / 0.09, 0.0, 1.0)
					var some := smoothstep(1.2, 1.55, x - q[1])
					q[0].position.y = lerpf(-5.6, 0.0, 1.0 - pow(1.0 - k, 3.0)) - some * 6.0
				if not d["bateu"] and d["n"] >= n and x > n * 0.042 + 0.03:
					d["bateu"] = true
					if is_instance_valid(foe) and Vector2(foe.global_position.x - d["ate"].x, foe.global_position.z - d["ate"].z).length() < 2.6 and foe.global_position.y - chao() < 5.0:
						_bate(7.0, 1.6, 0.8)
						main.fx.sound("pau_quebra", 0.8, 2.0)
				if x > 2.2:
					for q in d["nos"]:
						q[0].queue_free()
					d["fim"] = true
			"machado":
				_machado(d, x)
			"tora":
				var no: Node3D = d["no"]
				no.visible = x > 0.0
				if x <= 0.0:
					continue
				if not d["bateu"]:
					var u := clampf(x / 0.42, 0.0, 1.0)
					no.global_position = (d["de"] as Vector3).lerp(d["ate"], u) + Vector3.UP * sin(u * PI) * 7.0
					no.rotation += (d["gira"] as Vector3) * delta
					if u >= 1.0:
						d["bateu"] = true
						d["cai"] = Vector3(randf_range(-4, 4), 5.0, randf_range(-4, 4))
						main.fx.sound("pau", 0.7, 3.0)
						main.fx.dust(no.global_position, 6, 1.4)
						main.fx.shake(0.28)
						if is_instance_valid(foe) and foe.global_position.distance_to(d["ate"]) < 4.0:
							_bate(1.1, 1.0)
				else:
					var v: Vector3 = d["cai"]
					v.y -= 26.0 * delta
					no.global_position += v * delta
					if no.global_position.y < chao() + 0.55 and v.y < 0.0:
						no.global_position.y = chao() + 0.55
						v = Vector3(v.x * 0.5, -v.y * 0.3, v.z * 0.5)
						d["gira"] = d["gira"] * 0.4
					d["cai"] = v
					no.rotation += (d["gira"] as Vector3) * delta
					no.scale = Vector3.ONE * (1.0 - smoothstep(1.2, 1.6, x))
				if x > 1.6:
					no.queue_free()
					d["fim"] = true
	vivos = vivos.filter(func(d): return not d.has("fim"))


# um machado de vinte metros, vindo por cima do ombro dele. O braço dele faz a mesma volta
const CAI := 0.62
func _machado(d: Dictionary, x: float) -> void:
	var no: Node3D = d["no"]
	if x < CAI - 0.16 and is_instance_valid(foe):
		d["ate"] = foe.global_position
	var alvo: Vector3 = d["ate"]
	var fr: Vector3 = alvo - pl.global_position
	fr.y = 0.0
	fr = fr.normalized() if fr.length() > 0.3 else -pl.global_transform.basis.z
	# gira em torno da ponta do cabo, dezesseis metros atrás do alvo
	var L := 17.0
	var eixo := Vector3(alvo.x, chao() + 0.8, alvo.z) - fr * L
	no.visible = x > 0.05
	# visto do chão, como ele via: a cena é curta e volta sozinha
	if x < 1.28:
		var ld := fr.cross(Vector3.UP)
		var ch := Vector3(pl.global_position.x, chao(), pl.global_position.z)
		var vai := smoothstep(0.0, 0.5, x)
		cam.make_current()
		_cam(ch - fr * 5.2 + ld * lerpf(3.2, 4.4, vai) + Vector3(0, 0.55, 0) + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.10 * exp(-absf(x - CAI) * 8.0) * float(x > CAI), ch.lerp(Vector3(alvo.x, chao(), alvo.z), 0.6) + Vector3(0, lerpf(5.2, 2.2, smoothstep(CAI - 0.25, CAI + 0.05, x)), 0), 72.0)
	elif not d.has("voltou"):
		d["voltou"] = true
		main.camera.make_current()
	var a: float
	if x < CAI:
		var u := clampf(x / CAI, 0.0, 1.0)
		a = lerpf(-2.25, 0.05, u * u * u * (0.35 + 0.65 * u))
	else:
		a = 0.05 + 0.05 * exp(-(x - CAI) * 9.0) * sin((x - CAI) * 60.0)
	var some := smoothstep(1.35, 1.75, x)
	# base: +Z do machado é o cabo, e o cabo aponta do alvo para o eixo
	var lado := fr.cross(Vector3.UP)
	var b := Basis(lado, -a) * Basis(lado, Vector3.UP, -fr)
	no.global_transform = Transform3D(b, eixo - b.z * L - Vector3.UP * (some * 9.0))
	if x > CAI - 0.24 and not d["zuniu"]:
		d["zuniu"] = true
		main.fx.sound("gr_vento", 1.0, 4.0)
	if x >= CAI and not d["bateu"]:
		d["bateu"] = true
		var em := Vector3(alvo.x, chao(), alvo.z)
		main.fx.smash_ground(em, 5.0)
		main.fx.sound("gr_machado", 1.0, 4.0)
		main.fx.shake(1.1)
		main.soco_fov(10.0)
		main.ajustes.buzz(120)
		if is_instance_valid(foe) and Vector2(foe.global_position.x - em.x, foe.global_position.z - em.z).length() < 4.0:
			_bate(15.0, 1.9)
	if x > 1.8:
		no.queue_free()
		d["fim"] = true


# segurou Defesa: a porta da cozinha se levanta na frente dele
func _porta(delta: float) -> void:
	var quer: bool = main.btn["blk"] and pl.stamina > 1.0 and not pl.busy() and pl.global_position.y < chao() + 1.5
	var era := porta_k
	porta_k = move_toward(porta_k, 1.0 if quer else 0.0, delta * (9.0 if quer else 4.0))
	if porta_k <= 0.0:
		porta.visible = false
		return
	if era <= 0.0:
		main.fx.sound("porta_fecha", 0.6, 3.0)
		main.fx.shake(0.18)
	var fr: Vector3 = -pl.global_transform.basis.z
	if is_instance_valid(foe):
		fr = foe.global_position - pl.global_position
		fr.y = 0.0
		fr = fr.normalized()
	porta.visible = true
	porta.global_position = Vector3(pl.global_position.x, chao() + 5.4 * (pow(porta_k, 0.5) - 1.0) - 0.1, pl.global_position.z) + fr * 1.25
	porta.rotation = Vector3(0.05, atan2(-fr.x, -fr.z), 0)


# pancada que vem de fora: a porta segura?
func apara(de: Vector3, quanto: float) -> bool:
	if fase != "luta":
		return true
	if porta_k < 0.35 or (de - pl.global_position).dot(porta.global_position - pl.global_position) < 0.0:
		return false
	pl.stamina = maxf(0.0, pl.stamina - quanto * 0.5)
	main.fx.sound("porta_fecha", 0.8, 5.0)
	main.fx.sound("pau", 0.6, 2.0)
	main.fx.dust(porta.global_position + Vector3(0, 0.4, 0), 5, 1.2)
	main.fx.shake(0.22)
	if is_instance_valid(foe):
		foe.freeze(0.10)
	return true


# todo dano que o inimigo leva passa por aqui. O último fica para o mundo de fora
func segura(e, quanto: float, pesado: bool) -> float:
	if e != foe or not on:
		return quanto
	if pesado and not meu and fase == "luta":
		_lenha(e.global_position)
	if quanto >= e.hp - 1.0:
		guardado = maxf(guardado, quanto)
		return maxf(e.hp - 1.0, 0.0)
	return quanto


# ------------------------------------------------------------------ a folha rasga
func _rasga() -> void:
	fase = "rasga"
	t = -0.06
	main.hud.visible = false
	main.camera.make_current()
	main.fx.sound("gr_papel", 1.0, 4.0)
	main.ajustes.buzz(120)


func _foto() -> void:
	var tam: Vector2 = main.get_viewport().get_visible_rect().size
	main.hud.visible = false
	var im: Image = main.get_viewport().get_texture().get_image()
	camada = CanvasLayer.new()
	camada.layer = 0
	add_child(camada)
	folha_foto = ColorRect.new()
	folha_foto.size = tam
	folha_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/papel_rasga.gdshader")
	m.set_shader_parameter("foto", ImageTexture.create_from_image(im))
	m.set_shader_parameter("ruido", load("res://texturas/pincel_ruido.png"))
	m.set_shader_parameter("asp", tam.x / tam.y)
	folha_foto.material = m
	camada.add_child(folha_foto)


func _rasgando(delta: float) -> void:
	t += delta
	if on:
		if t >= 0.0:
			_foto()
			_volta()
		return
	var k := clampf(t / 0.95, 0.0, 1.0)
	folha_foto.material.set_shader_parameter("k", k)
	if t > 0.42 and guardado >= 0.0 and is_instance_valid(foe) and not foe.dead and not pl.dead:
		# o que ele levou lá dentro chega agora, tudo de uma vez
		var q := maxf(guardado, pl.dmg * 5.0 * pl.power())
		guardado = -1.0
		foe.hold = 0.0
		foe.anim.speed_scale = 1.0
		if foe.state in ["guard", "evade"]:
			foe._set_state("stagger")
		main.fx.smash_ground(foe.global_position, 3.0)
		main.fx.shake(0.8)
		main.fx.sound("boom", 0.8, 3.0)
		foe.take_damage(q, true, "", foe.plain_blow(pl.global_position, 1.8))
	if k >= 1.0:
		camada.queue_free()
		main.hud.visible = main.started and not main.talking
		fase = "folego"
		t = 0.0
		if not pl.dead:
			pl.ki = 0.0
			main._msg("O ki acabou. Respira.", 2.0)


# devolve o mundo de fora exatamente como estava
func _volta() -> void:
	on = false
	for d in vivos:
		for q in d.get("nos", []):
			q[0].queue_free()
		if d.has("no"):
			d["no"].queue_free()
	vivos.clear()
	if porta:
		porta.queue_free()
	if tela:
		tela.queue_free()
	var w = main.world
	w.chao_fixo = -INF
	main.masmorra = null
	main.in_room = false
	main.camera.far = longe0
	w.env.fog_enabled = clima[0]
	for c in escondido:
		if is_instance_valid(c):
			c.visible = true
	escondido.clear()
	for a in [pl, foe]:
		if is_instance_valid(a):
			var p: Vector3 = a.global_position
			var y0: float = p.y - global_position.y
			a.global_position.y = w.ground(p.x, p.z) + maxf(y0, 0.0)
	main.cam_focus.y += pl.global_position.y - (global_position.y + 0.0)
	main.camera.global_position.y += pl.global_position.y - global_position.y
	if cena:
		cena.queue_free()
	if is_instance_valid(foe) and not foe.dead:
		foe.freeze(0.5)
	pl.action = "" if pl.action == "mundo" else pl.action
	pl.invul = maxf(0.6, 0.0)


# saída sem cena: menu, queda, inimigo que sumiu
func sai() -> void:
	if on:
		_volta()
	_solta_tudo()


func recomeca() -> void:
	sai()


func _solta_tudo() -> void:
	main.camera.make_current()
	main.ajustes.calada = false
	main.hud.visible = main.started
	if pl.action == "mundo":
		pl.action = ""
	pl.invul = minf(pl.invul, 0.5)
	if is_instance_valid(foe):
		foe.hold = 0.0
		foe.anim.speed_scale = 1.0
	main.dentro = null
	queue_free()
