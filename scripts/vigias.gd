extends Node
# VOCÊ ESTÁ SENDO OBSERVADO. Alguém de manto chega andando, para longe e fica olhando. É gente, de corpo inteiro.
# Quando você o vê, ele percebe e vai embora. NUNCA some na sua frente: vai para trás de um tronco grosso, de uma pedra
# ou do morro, e só quando nada dele aparece na câmera é que deixa de estar lá. Quem dá a volta não acha ninguém,
# e no lugar só tem o que ficou: pedra em pé, batata quente, duas marcas de pé.
const Casos = preload("res://scripts/casos.gd")
const PASSO := 1.25
var main
var espera := 150.0
var quem := ""
var vulto: Node3D
var par: Node3D                # Saudade nunca anda sozinha
var par_d := Vector2.ZERO
var onde := Vector2.ZERO
var destino := Vector2.ZERO
var modo := ""                 # vem, olha, notou, vai; espia, recolhe (na árvore)
var jeito := "anda"            # anda, monte, arvore
var tronco := Vector2.ZERO
var lado_t := 1.0
var t := 0.0
var encara := 0.0
var visto := 0.0
var toca := []                 # onde ele vai se esconder: [centro, raio]
var corre := PASSO
var parado := 0.0
var sinal: Node3D
var sinal_t := 0.0
var sinal_p := Vector2.ZERO
var abafa := 0.0
var perigo := false            # já apareceu nesta luta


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
	var jeitos := ["arvore", "monte", "anda"]
	jeitos.shuffle()
	for j in jeitos:
		jeito = j
		if call("_ap_" + j):
			return true
	return false


# meio corpo para fora do tronco, olhando
func _ap_arvore() -> bool:
	var pl = main.player
	var w = main.world
	var fr: Vector3 = -main.camera.global_transform.basis.z
	var eu := Vector2(pl.global_position.x, pl.global_position.z)
	var boas := []
	for x in _tapumes(pl.global_position):
		var v: Vector2 = x[0] - eu
		if x[1] < 0.42 or x[1] > 1.6 or v.length() < 11.0 or v.length() > 20.0:
			continue
		var g := Vector3(x[0].x, w.ground(x[0].x, x[0].y), x[0].y)
		# a árvore tem que estar fora da tela agora, mas quase entrando nela
		if absf(Vector2(fr.x, fr.z).angle_to(v)) > deg_to_rad(100.0) or _na_tela(g + Vector3(0, 0.8, 0)) or not _limpo(pl.global_position + Vector3(0, 1.5, 0), g + Vector3(0, 1.3, 0)):
			continue
		boas.append(x)
	if boas.is_empty():
		return false
	var c: Array = boas[randi() % boas.size()]
	tronco = c[0] + Vector2(w.ox, w.oz)
	toca = [tronco, c[1]]
	lado_t = 1.0 if randf() < 0.5 else -1.0
	quem = ["Medo", "Alegria", "Culpa", "Raiva"][randi() % 4]
	onde = _atras(1.0)
	vulto = _corpo(onde)
	_zera("espia")
	return true


# lugar atrás do tronco, visto por quem joga. k: 0 escondido, 1 espiando
func _atras(k: float) -> Vector2:
	var fora: Vector2 = (tronco - main.world.to_abs(main.player.global_position)).normalized()
	return tronco + fora * (float(toca[1]) + 0.30) + Vector2(-fora.y, fora.x) * lado_t * (float(toca[1]) + 0.02) * k


# no alto, contra o céu: sobe pelo outro lado e para na crista
func _ap_monte() -> bool:
	var pl = main.player
	var w = main.world
	var fr: Vector3 = -main.camera.global_transform.basis.z
	var base := atan2(fr.x, fr.z)
	var melhor := 0.055
	var lugar := Vector3.INF
	var dir := Vector3.ZERO
	for i in 70:
		var a := base + deg_to_rad(randf_range(-38.0, 38.0))
		var d := randf_range(32.0, 62.0)
		var v := Vector3(sin(a), 0, cos(a))
		var p: Vector3 = pl.global_position + v * d
		p.y = w.ground(p.x, p.z)
		var alto: float = (p.y - pl.global_position.y) / d
		var tras: float = w.ground(p.x + v.x * 9.0, p.z + v.z * 9.0)
		if alto < melhor or tras > p.y - 0.9 or not _limpo(main.camera.global_position, p + Vector3(0, 1.0, 0)):
			continue
		melhor = alto
		lugar = p
		dir = v
	if lugar == Vector3.INF:
		return false
	quem = ["Raiva", "Tristeza", "Culpa", "Alegria"][randi() % 4]
	destino = w.to_abs(lugar)
	onde = destino + Vector2(dir.x, dir.z) * 9.0
	vulto = _corpo(onde)
	_zera("vem")
	return true


func _zera(m: String) -> void:
	visto = 0.0
	encara = 0.0
	_modo(m)


func _ap_anda() -> bool:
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
	destino = w.to_abs(lugar)
	if _esconderijo(destino, 16.0).is_empty():
		return false      # sem ter onde se esconder, ele nem aparece
	# entra andando por fora da tela: ninguém brota na frente do jogador
	var de: Vector3 = lugar - pl.global_position
	var lado0: float = signf(wrapf(atan2(de.x, de.z) - base, -PI, PI))
	var entra := Vector3.INF
	for i in 12:
		var a2 := base + lado0 * deg_to_rad(62.0 + i * 5.0)
		var e: Vector3 = pl.global_position + Vector3(sin(a2), 0, cos(a2)) * (de.length() + 2.0)
		if not w.is_water(e.x, e.z) and absf(w.ground(e.x, e.z) - lugar.y) < 7.0 and not _na_tela(Vector3(e.x, w.ground(e.x, e.z) + 1.0, e.z)):
			entra = e
			break
	if entra == Vector3.INF:
		return false
	onde = w.to_abs(entra)
	vulto = _corpo(onde)
	if quem == "Saudade":
		var lado: Vector3 = (lugar - pl.global_position).cross(Vector3.UP).normalized() * 1.3
		par_d = Vector2(lado.x, lado.z)
		par = _corpo(onde + par_d)
	_zera("vem")
	return true


func _na_tela(p: Vector3) -> bool:
	var c: Camera3D = main.camera
	return c.is_position_in_frustum(p) or c.is_position_in_frustum(p + Vector3(0, 1.0, 0))


# árvores e pedras em volta: [lugar, raio]. Atrás do tronco ninguém vê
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
	g.fixo = _parado()
	return g


func _parado() -> String:
	return "p/calm" if quem != "Raiva" else "p/fold"


func _olhando(delta: float) -> void:
	var pl = main.player
	var w = main.world
	var cam: Camera3D = main.camera
	t += delta
	var eu: Vector2 = w.to_abs(pl.global_position)
	var d := onde.distance_to(eu)
	var alto: Vector3 = vulto.global_position + Vector3(0, 1.4, 0)
	var olho: float = (-cam.global_transform.basis.z).angle_to(alto - cam.global_position)
	var ve: bool = olho < deg_to_rad(15.0) and _na_tela(alto) and _limpo(cam.global_position, alto)
	encara = encara + delta if ve else maxf(0.0, encara - delta)
	if ve:
		visto += delta
	var anda := Vector2.ZERO
	var longe: bool = jeito == "monte"
	match modo:
		"espia":
			onde = _atras(1.0)
			_vira(eu - onde, delta, 6.0)
			if encara > 0.9 or d < 5.0:
				main.ajustes.buzz(14)
				_modo("recolhe")
			elif (t > 45.0 or d > 34.0) and _tapado(onde):
				_some(true)
				return
		"recolhe":
			# volta para trás do tronco. Quem der a volta não acha ninguém
			onde = _atras(1.0 - smoothstep(0.35, 1.25, t))
			_vira(eu - onde, delta, 6.0)
			if t > 1.25 and _tapado(onde):
				_some(false)
				return
			if t > 1.8:
				_foge(eu)
		"vem":
			anda = (destino - onde).normalized() * PASSO
			if onde.distance_to(destino) < 0.5 or t > 30.0:
				_modo("olha")
			if encara > (0.9 if not longe else 6.0) or d < 8.0:
				_modo("notou")
		"olha":
			_vira(eu - onde, delta, 4.0)
			if encara > (0.7 if not longe else 2.2) or d < 8.0:
				main.ajustes.buzz(14)
				_modo("notou")
			elif t > 22.0:
				_foge(eu)
		"notou":
			# um instante olho no olho. Depois ele decide ir
			_vira(eu - onde, delta, 9.0)
			if t > 0.85:
				_foge(eu)
		"vai":
			anda = _caminho(eu, d, delta) * smoothstep(0.0, 0.5, t)
			# só some quando ninguém está vendo: atrás da pedra, do tronco, do morro, ou fora da tela
			if t > 0.7 and _tapado(onde):
				_some(false)
				return
			# ficou encurralado ou o esconderijo não tapou: vai embora andando, para longe
			parado = parado + delta if anda.length() < 0.2 and t > 1.0 else 0.0
			if parado > 1.5 or t > 34.0 and not toca.is_empty():
				toca = []
				parado = 0.0
			if d > 130.0:
				_some(true)
				return
	if anda != Vector2.ZERO:
		anda = _desvia(anda)
		onde += anda * delta
		_vira(anda, delta, 3.6 if anda.length() < 3.0 else 9.0)
	var v := anda.length()
	for x in [vulto, par]:
		if x == null:
			continue
		Casos.alinha(w, x, onde if x == vulto else onde + par_d)
		x.fixo = _parado() if v < 0.3 else ("c/calma" if v < 2.2 else ("c/corre" if v < 6.0 else ("p/run" if v < 11.0 else "p/fuga")))
		x.anim.speed_scale = 1.0 if v < 0.3 else clampf(v / float(x.STRIDE[x.fixo]), 0.6, 1.7)
		x.velocity = Vector3(anda.x, 0, anda.y)
		if jeito == "arvore":
			# o corpo inclina para espiar, e volta reto quando recolhe
			var k := 1.0 if modo == "espia" else (1.0 - smoothstep(0.0, 0.6, t) if modo == "recolhe" else 0.0)
			x.model.rotation.z = lado_t * 0.13 * k


# decide para onde ir. No morro, desce do outro lado; no resto, vai para trás do que tapa
func _foge(eu: Vector2) -> void:
	toca = _esconderijo(onde, 26.0) if jeito != "monte" else []
	if toca.is_empty() and jeito == "arvore":
		toca = [tronco, 0.5]
	_modo("vai")


# anda sem pressa. Se correm atrás dele, corre também, sempre um pouco mais
func _caminho(eu: Vector2, d: float, delta: float) -> Vector2:
	var w = main.world
	var rumo := (onde - eu).normalized()
	if not toca.is_empty():
		# o ponto atrás da coisa, do lado contrário ao do jogador; se ela está no meio do caminho, contorna
		var c: Vector2 = toca[0]
		var fora: Vector2 = (c - eu).normalized()
		var alvo: Vector2 = c + fora * (float(toca[1]) + 0.45)
		rumo = alvo - onde
		if rumo.length() < 0.25:
			return Vector2.ZERO
		var u := clampf((c - onde).dot(rumo) / rumo.length_squared(), 0.0, 1.0)
		if (onde + rumo * u).distance_to(c) < float(toca[1]) + 0.35:
			var s := signf(fora.cross(onde - c))
			rumo = c + fora.rotated((s if s != 0.0 else 1.0) * PI * 0.5) * (float(toca[1]) + 0.75) - onde
		rumo = rumo.normalized()
	var q := onde + rumo * 2.5
	if w.is_water(q.x - w.ox, q.y - w.oz):
		rumo = rumo.rotated(PI * 0.5)
	# quem persegue: velocidade do jogador na direção dele, e o quanto já chegou perto
	var vj: Vector3 = main.player.velocity
	var vem: float = Vector2(vj.x, vj.z).dot((onde - eu).normalized())
	var v: float = PASSO * 1.35
	if vem > 2.5 or d < 9.0:
		v = clampf(maxf(vem * 1.15, 4.5) + maxf(0.0, 12.0 - d) * 0.8, 4.5, 24.0)
	corre = move_toward(corre, v, delta * 14.0)
	return rumo * corre


# parede no caminho: contorna. Ele é gente, não atravessa casa
var desvio := 0.0
func _desvia(anda: Vector2) -> Vector2:
	var esp: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	var de: Vector3 = vulto.global_position + Vector3(0, 0.9, 0)
	var alcance := 1.2 + anda.length() * 0.35
	# chegando no esconderijo, a própria pedra não conta como obstáculo
	var perto: bool = modo == "vai" and not toca.is_empty() and onde.distance_to(toca[0]) < float(toca[1]) + 2.2
	var masc: int = 1 if perto else 1 | 2 | 4
	for a in [desvio, 0.0, 0.6, -0.6, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2]:
		var v := anda.rotated(a)
		var n := Vector3(v.x, 0, v.y).normalized()
		var lado := n.cross(Vector3.UP) * 0.35
		var livre := true
		for s in [lado, -lado]:
			if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(de + s, de + s + n * alcance, masc)).is_empty():
				livre = false
				break
		if livre:
			desvio = a if a != 0.0 and randf() > 0.03 else 0.0
			return v
	return Vector2.ZERO


func _modo(m: String) -> void:
	modo = m
	t = 0.0
	corre = PASSO


# ---------------------------------------------------------------- onde se esconder
# o que tapa uma pessoa inteira: [lugar, raio, topo]
func _tapumes(eu: Vector3) -> Array:
	var l := []
	var w = main.world
	for k in w.chunks:
		var n: Node3D = w.chunks[k]
		if not n.has_meta("props"):
			continue
		var props: Array = n.get_meta("props")
		for i in [0, 1, 3, 4, 5]:
			for tr in props[i]:
				var g: Vector3 = n.global_transform * tr.origin
				if absf(g.x - eu.x) > 70.0 or absf(g.z - eu.z) > 70.0:
					continue
				var h: float = [3.0, 1.75, 0.0, 4.0, 5.5, 7.0][i] * tr.basis.y.length()
				if h > 1.75:
					l.append([Vector2(g.x, g.z), [0.30, 1.15, 0.0, 2.4, 3.2, 3.0][i] * tr.basis.x.length(), g.y + h])
	return l


# devolve [centro, raio] em coordenada do planeta, ou vazio
func _esconderijo(de: Vector2, alcance: float) -> Array:
	var w = main.world
	var eu: Vector2 = w.to_abs(main.player.global_position)
	var melhor := []
	var nota := INF
	for x in _tapumes(main.player.global_position):
		if x[1] < 0.42:
			continue
		var c: Vector2 = x[0] + Vector2(w.ox, w.oz)
		var d: float = c.distance_to(de)
		if d > alcance or c.distance_to(eu) < 5.0:
			continue
		# melhor longe de quem persegue: ele não corre para cima do jogador
		var n: float = d - 0.7 * c.distance_to(eu) - minf(x[1], 2.0) * 2.0
		if n < nota:
			nota = n
			melhor = [c, x[1]]
	return melhor


# ninguém está vendo? Fora da tela, ou com a cabeça, os pés e os dois lados tapados
func _tapado(de: Vector2) -> bool:
	var w = main.world
	var c: Vector3 = main.camera.global_position
	var p := Vector3(de.x - w.ox, 0, de.y - w.oz)
	p.y = w.ground(p.x, p.z)
	if not _na_tela(p) and not main.camera.is_position_in_frustum(p + Vector3(0, 1.8, 0)):
		return true
	var lado := (p - c).cross(Vector3.UP).normalized() * 0.34
	var esp: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	var l := _tapumes(main.player.global_position)
	for q in [Vector3(0, 1.72, 0), Vector3(0, 0.5, 0), lado + Vector3(0, 1.25, 0), -lado + Vector3(0, 1.25, 0), lado * 0.8 + Vector3(0, 0.3, 0), -lado * 0.8 + Vector3(0, 0.3, 0)]:
		var b: Vector3 = p + q
		if _linha(c, b, l):
			var rq := PhysicsRayQueryParameters3D.create(c, b, 1)
			rq.exclude = [main.player.get_rid()]
			if esp.intersect_ray(rq).is_empty():
				return false
	return true


# dá para ver de a até b? (chão, tronco e pedra; casa fica por conta do raio)
func _linha(a: Vector3, b: Vector3, l: Array) -> bool:
	for i in range(1, 20):
		var p := a.lerp(b, i / 20.0)
		if main.world.ground(p.x, p.z) > p.y:
			return false
	var a2 := Vector2(a.x, a.z)
	var v := Vector2(b.x, b.z) - a2
	var c := v.length_squared()
	for x in l:
		var u: float = (x[0] - a2).dot(v) / c
		if u > 0.0 and u < 1.0 and (a2 + v * u).distance_to(x[0]) < x[1] and lerpf(a.y, b.y, u) < x[2]:
			return false
	return true


func _vira(p: Vector2, delta: float, k: float) -> void:
	for x in [vulto, par]:
		if x:
			x.turn(Vector3(p.x, 0, p.y).normalized(), delta, k)


# cedo na tomada o corpo já sabe: a cabeça vira antes
func olhar() -> Vector3:
	if vulto and modo in ["olha", "notou", "espia"] and t > 0.7 and t < 5.5 and is_instance_valid(vulto):
		return vulto.global_position + Vector3(0, 1.5, 0)
	return Vector3.INF


func _some(corte: bool) -> void:
	for x in [vulto, par]:
		if x and is_instance_valid(x):
			x.queue_free()
	vulto = null
	par = null
	modo = ""
	if not corte:
		main.fx.sound("pano", 0.8, -9.0)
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
	var quer := 1.0 if vulto and modo in ["olha", "notou", "espia", "recolhe"] else 0.0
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
