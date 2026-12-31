extends Node
# Reserva: criar um lutador na hora travava o jogo quase um segundo (malhas, texturas e sombra vão para a placa de uma vez).
# Aqui o próximo Cobrador e o próximo voador ficam prontos e escondidos; o que já foi usado uma vez não volta a ser lido do disco.
var main
var cobrador = null
var voador = null
var passos: Array = []       # o que falta montar, em pedaços: um por vez
var guarda := {}             # malhas e tintas já lidas: enquanto alguém segura, o jogo não relê
var tintas: Array = []       # pinturas que ainda não apareceram: a primeira vez de cada uma também trava
var mostra: Array = []
var respiro := 0.0
var luz: OmniLight3D


func _ready() -> void:
	for q in ["rastro", "manto", "pegada", "ki_chama", "ki_risco", "ki_gota", "anel", "golpe", "faisca", "brilho", "tinta_viva", "ki_chao", "estouro", "onda", "crater", "poeira", "vapor", "queda", "estouro_agua", "pingos", "terra_leve_u", "terra_campo_u", "nuvem", "nuvem_chao", "corrego", "dragao", "bicho", "passaros", "pedra", "fio", "fio_solto", "arvore", "arvore_foto_u", "planta", "lago", "petala", "obra", "serra_u", "sea", "tempo", "fire", "pano", "cabelo", "cabelo_traco", "roupa", "roupa_traco", "body", "face", "outline", "plain", "plain_cor", "anime_boca", "anime_cabelo", "anime_fio", "anime_olho", "anime_pele", "anime_roupa", "anime_traco", "cauda", "cauda_traco", "manpu", "traco_solto"]:
		if ResourceLoader.exists("res://shaders/%s.gdshader" % q):
			tintas.append(q)
	_pastas()


func falta() -> int:
	return mostra.size() + tintas.size() + passos.size() + (0 if cobrador != null else 1) + (0 if voador != null else 1)


# um pedaço do trabalho. Chamado a cada quadro na tela de carregar, e de vez em quando com o jogo parado
func adianta() -> void:
	if not mostra.is_empty() and luz == null:
		# a mesma pintura com uma luz por perto é outra pintura para a placa. Quando a primeira aura acendia,
		# na decolagem, o celular montava todas de uma vez e parava 1,3 s: agora elas nascem na tela de carregar
		luz = OmniLight3D.new()
		luz.add_to_group("lampada")
		luz.omni_range = 60.0
		luz.light_energy = 0.02
		main.add_child(luz)
		luz.global_position = mostra[0].global_position
		return
	if luz != null:
		luz.queue_free()
		luz = null
	for x in mostra:
		x.queue_free()
	mostra.clear()
	if not tintas.is_empty():
		var c: Camera3D = main.get_viewport().get_camera_3d()
		if c == null:
			return
		for i in 3:
			if tintas.is_empty():
				break
			var sh: Shader = load("res://shaders/%s.gdshader" % tintas.pop_front())
			if sh == null or sh.get_mode() != Shader.MODE_SPATIAL:
				continue
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE * 0.0004
			m.mesh = q
			var t := ShaderMaterial.new()
			t.shader = sh
			m.material_override = t
			m.extra_cull_margin = 100.0
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(m)
			m.global_position = c.global_position - c.global_transform.basis.z * 2.0
			mostra.append(m)
			# e em bando (grama, árvore, chama) é outra ainda
			var b := MultiMeshInstance3D.new()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = q
			mm.instance_count = 1
			mm.set_instance_transform(0, Transform3D.IDENTITY)
			mm.set_instance_color(0, Color.WHITE)
			b.multimesh = mm
			b.material_override = t
			b.extra_cull_margin = 100.0
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(b)
			b.global_position = m.global_position
			mostra.append(b)
		return
	if passos.is_empty():
		if cobrador == null:
			passos = [_novo_cobrador, _veste_cobrador]
		elif voador == null:
			passos = [_novo_voador, _veste_voador]
		else:
			return
	passos.pop_front().call()


func _some(x: Node3D) -> void:
	x.visible = false
	x.process_mode = Node.PROCESS_MODE_DISABLED


func _novo_cobrador() -> void:
	cobrador = CharacterBody3D.new()
	cobrador.set_script(load("res://scripts/enemy.gd"))
	cobrador.reserva = true
	main.add_child(cobrador)
	cobrador.global_position = Vector3(0, -400, 0)
	_some(cobrador)


func _veste_cobrador() -> void:
	if is_instance_valid(cobrador):
		cobrador.veste()
		segura(cobrador)


func _novo_voador() -> void:
	voador = CharacterBody3D.new()
	voador.set_script(load("res://scripts/voador.gd"))
	main.add_child(voador)
	voador.global_position = Vector3(0, -400, 0)
	voador.monta(main)
	_some(voador)


func _veste_voador() -> void:
	if is_instance_valid(voador):
		voador.veste(main.ceu.NAMES[randi() % main.ceu.NAMES.size()])
		segura(voador)


func _acorda(x):
	x.visible = true
	x.process_mode = Node.PROCESS_MODE_INHERIT
	return x


func pega_cobrador():
	if not is_instance_valid(cobrador) or not passos.is_empty() and passos[-1] == _veste_cobrador:
		return null
	var x = cobrador
	cobrador = null
	return _acorda(x)


func pega_voador():
	if not is_instance_valid(voador) or not passos.is_empty() and passos[-1] == _veste_voador:
		return null
	var x = voador
	voador = null
	return _acorda(x)


func segura(x: Node) -> void:
	for m in x.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or guarda.has(m.mesh):
			continue
		if guarda.size() > 220:
			guarda.erase(guarda.keys()[0])
		var l: Array = [m.material_override]
		for i in m.get_surface_override_material_count():
			l.append(m.get_surface_override_material(i))
		guarda[m.mesh] = l


# entrando no jogo: o que faltou montar termina aqui, na mesma espera do mapa, e não no meio do voo
func termina() -> void:
	for i in 8:
		if passos.is_empty() and cobrador != null and voador != null:
			break
		var t := tintas
		tintas = []
		adianta()
		tintas = t
	if ensaio_n == 0:
		ensaio_n = 1
		_ensaio()


# os efeitos da decolagem aparecem uma vez, minúsculos, na frente da câmera: a primeira vez de cada pintura custa caro
var ensaio_n := 0
func _ensaio() -> void:
	var c: Camera3D = main.get_viewport().get_camera_3d()
	if c == null:
		return
	var at: Vector3 = c.global_position - c.global_transform.basis.z * 6.0
	var l: Array = [main.fx._mat(Color(1, 1, 1, 0.01))]
	var vc: StandardMaterial3D = main.fx._mat(Color(1, 1, 1, 0.01))
	vc.vertex_color_use_as_albedo = true
	l.append(vc)
	var dc: StandardMaterial3D = vc.duplicate()
	dc.cull_mode = BaseMaterial3D.CULL_DISABLED
	l.append(dc)
	for m in l:
		var x := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.0004
		x.mesh = q
		x.material_override = m
		main.add_child(x)
		x.global_position = at
		get_tree().create_timer(0.5).timeout.connect(x.queue_free)
	main.fx.streak(at, Vector3(0.01, 0, 0.01))
	main.fx.ring_facing(at, Vector3.UP, Color(1, 1, 1, 0.01), 0.02)
	main.fx.dust(at + Vector3(0, -3, 0), 1, 0.01, Color(1, 1, 1, 0.02))


# roupa, rosto, cabelo e estátua vinham do disco na hora de aparecer, com o jogo parado esperando.
# Agora são lidos em segundo plano desde o menu, um arquivo por vez, e ficam guardados
var lendo: Array = []
var pedido := ""
var lidos: Array = []
func _pastas() -> void:
	for pasta in ["res://models/estatuas/", "res://models/roupas/", "res://models/anime/", "res://texturas/anime/"]:
		for f in DirAccess.get_files_at(pasta):
			var n: String = pasta + f.trim_suffix(".remap").trim_suffix(".import")
			if (n.ends_with(".res") or n.ends_with(".png")) and not lendo.has(n):
				lendo.append(n)


func _le() -> void:
	if pedido != "":
		var e := ResourceLoader.load_threaded_get_status(pedido)
		if e == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if e == ResourceLoader.THREAD_LOAD_LOADED:
			lidos.append(ResourceLoader.load_threaded_get(pedido))
		pedido = ""
		return
	if lendo.is_empty():
		return
	pedido = lendo.pop_back()
	if ResourceLoader.load_threaded_request(pedido) != OK:
		pedido = ""


func tick(delta: float) -> void:
	_le()
	respiro -= delta
	if falta() == 0 or respiro > 0.0:
		return
	var p = main.player
	var parado: bool = not main.started or p != null and not p.flying and not is_instance_valid(main.enemy) and not main.talking and main.corte.kind == "" and main.joy_vec == Vector2.ZERO and p.velocity.length() < 0.5
	if parado and main.mode != "abertura":
		respiro = 0.7 if main.started else 0.15
		adianta()
