extends Node
# VOCÊ ESTÁ SENDO OBSERVADO. O som do mundo baixa, o herói vira a cabeça antes de você entender, e longe tem alguém parado.
# Quem encara perde. Quem chega perto acha só o que ficou: pedra em pé, batata quente, uma pegada que não vem de lugar nenhum.
const Casos = preload("res://scripts/casos.gd")
const SOMBRA = preload("res://shaders/miragem.gdshader")
var main
var espera := 150.0
var quem := ""
var vulto: Node3D
var par: Node3D                # Saudade nunca anda sozinha
var onde := Vector2.ZERO
var mat := ShaderMaterial.new()
var t := 0.0
var encara := 0.0
var visto := 0.0
var indo := false
var forca := 0.0
var sinal: Node3D
var sinal_t := 0.0
var sinal_p := Vector2.ZERO
var abafa := 0.0
var perigo := false            # já apareceu nesta luta


static func veste(n: Node, m: ShaderMaterial) -> void:
	var manto: bool = n.get("tem_capuz") == true
	for x in n.find_children("*", "GeometryInstance3D", true, false):
		if x.has_method("vira_vulto"):
			x.vira_vulto(m)
			continue
		if manto:
			x.visible = false      # só o manto: por baixo não tem ninguém
			continue
		if x.material_override != m:
			x.material_override = m
			x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# o que tem malha dobrada pelo próprio efeito não entra na miragem
	if n.get("tails") != null:
		for x in n.tails + n.panos:
			if not x.has_method("vira_vulto"):
				x.visible = false


func _ready() -> void:
	mat.shader = SOMBRA


func pode() -> bool:
	return main.started and not main.testing and not main.espaco.on and main.masmorra == null and not main.in_room and not main.world.empty and not main.talking and not main.player_dead and not main.map_open


func tick(delta: float) -> void:
	_som(delta)
	_sinal(delta)
	if not pode():
		if vulto:
			_some(true)
		return
	if vulto:
		_olhando(delta)
		return
	var pl = main.player
	var luta: bool = is_instance_valid(main.enemy)
	if not luta:
		perigo = false
	# na hora em que você está perdendo eles vêm ver. E não ajudam
	elif not perigo and pl.hp < pl.max_hp * 0.25 and main.irmaos.luta == "":
		perigo = true
		if randf() < 0.7:
			_aparece()
		return
	if luta or pl.altitude() > 40.0:
		return
	espera -= delta
	if espera <= 0.0:
		espera = randf_range(230.0, 480.0)
		if not _aparece():
			espera = 12.0


func _aparece() -> bool:
	var pl = main.player
	var w = main.world
	var cam: Camera3D = main.camera
	var fr := -cam.global_transform.basis.z
	var base := atan2(fr.x, fr.z)
	var melhor := -INF
	var lugar := Vector3.INF
	var perto := _coisas(pl.global_position)
	for i in 40:
		# no canto do olho, nunca no meio da tela
		var a := base + deg_to_rad(randf_range(9.0, 21.0)) * (1.0 if randf() < 0.68 else -1.0)      # mais à esquerda: à direita ficam os botões
		var d := randf_range(15.0, 29.0)
		var p: Vector3 = pl.global_position + Vector3(sin(a), 0, cos(a)) * d
		if w.is_water(p.x, p.z):
			continue
		p.y = w.ground(p.x, p.z)
		var topo := p + Vector3(0, 1.1, 0)
		var tapa := false
		for x in perto:
			var c2 := Vector2(cam.global_position.x, cam.global_position.z)
			var v2 := Vector2(p.x, p.z) - c2
			var u := clampf((x[0] - c2).dot(v2) / v2.length_squared(), 0.0, 1.0)
			if (c2 + v2 * u).distance_to(x[0]) < x[1]:
				tapa = true
				break
		if tapa:
			continue
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, topo)
		q.exclude = [pl.get_rid()]
		if not pl.get_world_3d().direct_space_state.intersect_ray(q).is_empty() or not _limpo(cam.global_position, topo):
			continue
		var nota: float = (p.y - pl.global_position.y) - absf(d - 20.0) * 0.12 + randf()      # em cima do morro, contra o céu
		if nota > melhor:
			melhor = nota
			lugar = p
	if lugar == Vector3.INF:
		return false
	quem = main.irmaos.ORDEM[randi() % main.irmaos.ORDEM.size()]
	onde = w.to_abs(lugar)
	vulto = _corpo(onde)
	if quem == "Saudade":
		var lado: Vector3 = (lugar - pl.global_position).cross(Vector3.UP).normalized() * 1.3
		par = _corpo(onde + Vector2(lado.x, lado.z))
	t = 0.0
	visto = 0.0
	encara = 0.0
	forca = 0.0
	indo = false
	return true


# árvores e pedras em volta: [lugar, raio]. Miragem atrás do tronco ninguém vê
func _coisas(eu: Vector3) -> Array:
	var l := []
	var w = main.world
	for k in w.chunks:
		var n: Node3D = w.chunks[k]
		if not n.has_meta("props"):
			continue
		var props: Array = n.get_meta("props")
		for i in [0, 1, 3, 4, 5]:
			var r: float = 0.9 if i == 0 else w.prop_mesh[i].get_aabb().size.x * 0.5
			for tr in props[i]:
				var g: Vector3 = n.global_transform * tr.origin
				if absf(g.x - eu.x) < 62.0 and absf(g.z - eu.z) < 62.0:
					l.append([Vector2(g.x, g.z), r if i == 0 else r * tr.basis.x.length() + 0.3])
	return l


# o chão no meio do caminho não pode tapar
func _limpo(a: Vector3, b: Vector3) -> bool:
	for i in range(1, 16):
		var p := a.lerp(b, i / 16.0)
		if main.world.ground(p.x, p.z) > p.y - 0.75:
			return false
	return true


func _corpo(p: Vector2) -> Node3D:
	var g: Node3D = main.saga.make({"who": quem, "look": main.irmaos.look_de(quem), "ch": 0}, p)
	g.fixo = "p/calm" if quem != "Raiva" else "p/fold"
	return g


func _olhando(delta: float) -> void:
	var pl = main.player
	var cam: Camera3D = main.camera
	t += delta
	Casos.alinha(main.world, vulto, onde)
	veste(vulto, mat)
	var alto: Vector3 = vulto.global_position + Vector3(0, 1.4, 0)
	var para: Vector3 = pl.global_position - vulto.global_position
	vulto.face(para)
	if par:
		veste(par, mat)
		par.face(para)
	if indo:
		forca = move_toward(forca, 0.0, delta * 2.2)
		mat.set_shader_parameter("forca", forca)
		if forca <= 0.0:
			_some(false)
		return
	forca = move_toward(forca, 0.86 if t > 1.2 else 0.0, delta * 0.55)
	mat.set_shader_parameter("forca", forca)
	mat.set_shader_parameter("noite", main.world.night)
	if t > 0.5 and t < 1.6 and visto == 0.0:
		visto = 0.01
		main.ajustes.buzz(14)
	var olho: float = (-cam.global_transform.basis.z).angle_to(alto - cam.global_position)
	var d: float = para.length()
	if olho < deg_to_rad(9.0) and forca > 0.3:
		encara += delta
		visto += delta
	elif olho < deg_to_rad(32.0) and forca > 0.3:
		visto += delta * 0.3
	if encara > 0.95 or d < 10.0 or t > 17.0:
		indo = true


# cedo na tomada o corpo já sabe: a cabeça vira antes
func olhar() -> Vector3:
	if vulto and not indo and t > 0.7 and t < 5.5 and is_instance_valid(vulto):
		return vulto.global_position + Vector3(0, 1.5, 0)
	return Vector3.INF


func _some(corte: bool) -> void:
	for x in [vulto, par]:
		if x and is_instance_valid(x):
			x.queue_free()
	vulto = null
	par = null
	if corte or visto < 0.4:
		return
	main.progress.n["vultos"] = int(main.progress.n.get("vultos", 0)) + 1
	_deixa()


# ---------------------------------------------------------------- o que fica
func _deixa() -> void:
	if sinal:
		sinal.queue_free()
	var w = main.world
	sinal = Node3D.new()
	main.add_child(sinal)
	sinal_p = onde
	sinal_t = 240.0
	var x: float = onde.x - w.ox
	var z: float = onde.y - w.oz
	sinal.global_position = Vector3(x, w.ground(x, z), z)
	sinal.set_meta("q", quem)
	match quem:
		"Raiva":
			# três pedras em pé, uma em cima da outra. Vento nenhum faz isso
			var y := 0.0
			for r in [0.20, 0.14, 0.09]:
				var m := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = r
				s.height = r * 1.15
				s.radial_segments = 9
				s.rings = 5
				m.mesh = s
				m.material_override = main.player._plain(Color(0.42, 0.40, 0.38), 0.0, false, 0.0)
				m.position = Vector3(r * 0.12, y + r * 0.52, 0)
				m.rotation.y = r * 40.0
				y += r * 1.05
				sinal.add_child(m)
		"Culpa":
			var b := MeshInstance3D.new()
			var c := SphereMesh.new()
			c.radius = 0.055
			c.height = 0.15
			b.mesh = c
			b.rotation.z = 1.5
			b.position.y = 0.05
			b.material_override = main.player._plain(Color(0.55, 0.36, 0.20), 0.0, false, 0.0)
			sinal.add_child(b)
		"Tristeza":
			main.vida.weather = maxf(main.vida.weather, 0.34)
		"Alegria":
			main.fx.sound("assobio", 1.0, -13.0)


func _sinal(delta: float) -> void:
	if sinal == null:
		return
	sinal_t -= delta
	Casos.alinha(main.world, sinal, sinal_p)
	var d: float = sinal.global_position.distance_to(main.player.global_position)
	if d < 2.4 and main.player.grounded and not main.talking and not sinal.has_meta("lido"):
		sinal.set_meta("lido", 1)
		var q: String = sinal.get_meta("q")
		main._msg({"Raiva": "Três pedras, uma em cima da outra. Ainda não caíram.", "Culpa": "Uma batata assada. Ainda está quente.", "Medo": "Duas marcas de pé fundas, lado a lado. Nenhuma chegando, nenhuma saindo.",
			"Alegria": "O capim está amassado em roda, como se alguém tivesse dançado.", "Tristeza": "Só choveu aqui.", "Saudade": "Duas pessoas ficaram paradas aqui. Uma delas não deixou marca."}[q], 3.6)
		if q == "Culpa":
			main.player.hp = minf(main.player.max_hp, main.player.hp + main.player.max_hp * 0.25)
			sinal.get_child(0).queue_free()
	if sinal_t <= 0.0 or d > 260.0:
		sinal.queue_free()
		sinal = null


# o mundo segura a respiração
func _som(delta: float) -> void:
	var quer := 1.0 if vulto and not indo else 0.0
	if quer == 0.0 and abafa == 0.0:
		return
	abafa = move_toward(abafa, quer, delta * (1.3 if quer > 0.0 else 0.5))
	for n in ["grilos", "vento", "wind", "folhas"]:
		if main.fx.loops.has(n):
			var a = main.fx.loops[n]
			if not a.has_meta("solto"):
				a.set_meta("solto", a.volume_db)
			a.volume_db = lerpf(a.get_meta("solto"), -46.0, abafa)
			if abafa == 0.0:
				a.remove_meta("solto")
