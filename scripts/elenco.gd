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


func _ready() -> void:
	for q in ["ki_chama", "ki_bolha", "ki_chao", "estouro", "onda", "crater", "poeira", "vapor", "queda", "corrego", "dragao", "bicho", "passaros", "pedra", "grama", "arvore", "obra", "serra", "sea", "tempo", "fire", "pano", "cabelo", "cabelo_traco", "roupa", "roupa_traco", "body", "face", "outline", "plain", "anime_boca", "anime_cabelo", "anime_fio", "anime_olho", "anime_pele", "anime_roupa", "anime_traco", "cauda", "cauda_traco", "manpu", "traco_solto"]:
		if ResourceLoader.exists("res://shaders/%s.gdshader" % q):
			tintas.append(q)


func falta() -> int:
	return tintas.size() + passos.size() + (0 if cobrador != null else 1) + (0 if voador != null else 1)


# um pedaço do trabalho. Chamado a cada quadro na tela de carregar, e de vez em quando com o jogo parado
func adianta() -> void:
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
			q.size = Vector2.ONE * 0.01
			m.mesh = q
			var t := ShaderMaterial.new()
			t.shader = sh
			m.material_override = t
			m.extra_cull_margin = 100.0
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.add_child(m)
			m.global_position = c.global_position - c.global_transform.basis.z * 2.0
			mostra.append(m)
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
		if guarda.size() > 160:
			guarda.erase(guarda.keys()[0])
		var l: Array = [m.material_override]
		for i in m.get_surface_override_material_count():
			l.append(m.get_surface_override_material(i))
		guarda[m.mesh] = l


func tick(delta: float) -> void:
	respiro -= delta
	if falta() == 0 or respiro > 0.0:
		return
	var p = main.player
	var parado: bool = not main.started or p != null and not is_instance_valid(main.enemy) and not main.talking and main.corte.kind == "" and main.joy_vec == Vector2.ZERO and p.velocity.length() < 0.5
	if parado and main.mode != "abertura":
		respiro = 0.7 if main.started else 0.15
		adianta()
