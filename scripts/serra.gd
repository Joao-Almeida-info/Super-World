extends Node3D
# Serra oriental: florestas de pilares de pedra com pinheiro no topo, cachoeira, templo e portal. Também no mar, como ilhas.
const CELL := 1300.0
const KINDS := 4
var main
var mm: Array = []          # por tipo de pilar
var leves: Array = []       # o mesmo pilar com menos quinas: além de 420 m ninguém conta
var tops: Array = []        # templo, portal
var pines: Array = []       # árvores no topo: de perto e de longe
var fall: MultiMeshInstance3D
var haze: MultiMeshInstance3D
var haze_mat: ShaderMaterial
var mat := ShaderMaterial.new()
var memo := {}
var center := Vector2(INF, INF)
var planet := -1
var now: Array = []         # pilares à vista
var solid := {}
var faces: Array = []
var far := 2700.0
var list_t := 0.0
var cascata


func setup(m) -> void:
	main = m
	mat.shader = load("res://shaders/serra%s.gdshader" % ("" if main.world.luz_velha else "_u"))
	if not main.world.luz_velha:
		main.world.luz_propria.append(mat)
	mat.set_shader_parameter("grain", main.world.ground_mat.get_shader_parameter("grain"))
	mat.set_shader_parameter("chao", main.world.tex["chao"])
	for i in KINDS * 2 + 2:
		var x := MultiMeshInstance3D.new()
		x.multimesh = MultiMesh.new()
		x.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		x.multimesh.use_colors = true   # sem isto o modo leve zera a cor do vértice
		x.multimesh.use_custom_data = true
		x.material_override = mat
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.extra_cull_margin = 16000.0
		if i >= KINDS * 2:
			x.material_override = main.world.prop_mat
		add_child(x)
		(mm if i < KINDS else (leves if i < KINDS * 2 else tops)).append(x)
	for i in 2:
		var x := MultiMeshInstance3D.new()
		x.multimesh = MultiMesh.new()
		x.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		x.material_override = main.world.tree_mat if i == 0 else main.world.pino_mat
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.extra_cull_margin = 16000.0
		add_child(x)
		pines.append(x)
	fall = MultiMeshInstance3D.new()
	fall.multimesh = MultiMesh.new()
	fall.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	fall.multimesh.mesh = _ribbon()
	cascata = preload("res://scripts/cascata.gd").new()
	add_child(cascata)
	cascata.setup(self)
	var q := ShaderMaterial.new()
	q.shader = load("res://shaders/queda.gdshader")
	q.set_shader_parameter("grain", main.world.ground_mat.get_shader_parameter("grain"))
	q.set_shader_parameter("agua", load("res://texturas/agua_cai.res"))
	fall.material_override = q
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fall.extra_cull_margin = 16000.0
	add_child(fall)
	haze = MultiMeshInstance3D.new()
	haze.multimesh = MultiMesh.new()
	haze.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	haze.multimesh.use_custom_data = true
	haze.multimesh.mesh = main.nuvens.tela.mesh
	haze_mat = ShaderMaterial.new()
	haze_mat.shader = load("res://shaders/bruma.gdshader")
	haze_mat.set_shader_parameter("ruido", main.nuvens.ruido)
	haze.material_override = haze_mat
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haze.extra_cull_margin = 16000.0
	add_child(haze)


# grupo de pilares de um quadrado do mapa: [posição, chão, raio, altura, tipo, giro, enfeite, id]
func at_cell(c: Vector2i) -> Array:
	var w = main.world
	var key := Vector3i(c.x, c.y, w.planet)
	if memo.has(key):
		return memo[key]
	if memo.size() > 400:
		memo.clear()
	var out: Array = []
	memo[key] = out
	var home := Vector2i(int(floor(w.spawn.x / CELL)), int(floor(w.spawn.y / CELL)))
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(Vector3i(c.x * 7 + 1, w.planet * 19 + 3, c.y * 11 + 5)))
	var sure: bool = c == home + Vector2i(1, 0) or c == home + Vector2i(-1, -1)
	if rng.randf() > 0.62 and not sure:
		return out
	var mid := (Vector2(c) + Vector2(rng.randf_range(0.36, 0.64), rng.randf_range(0.36, 0.64))) * CELL
	var dir := rng.randf() * TAU
	var n := rng.randi_range(11, 19)
	for i in n:
		# fileira torta, com os maiores no meio
		var t := (i + 0.5) / n * 2.0 - 1.0
		var p := mid + Vector2(cos(dir), sin(dir)) * t * 520.0 + Vector2(-sin(dir), cos(dir)) * (rng.randf_range(-190, 190) + sin(t * 3.0) * 120.0)
		var r := rng.randf_range(20.0, 44.0) * (1.25 - 0.45 * absf(t))
		var h := r * rng.randf_range(3.6, 6.2) * (1.15 - 0.45 * absf(t))
		var kind := rng.randi() % KINDS
		var yaw := rng.randf() * TAU
		var deco := rng.randf()
		if p.distance_to(w.gelo0) < w.LAGO_R + 260.0 + r and w.planet == 0:
			continue      # o lago congelado fica aberto
		if deco >= 0.28 and deco < 0.5 and w.planet == 0 and w.neve(p.x, p.y) > 0.05:
			deco = 0.9        # água nenhuma corre ali
		if p.distance_to(w.spawn) < 560.0 or not w.Jardins.em(w, p.x, p.y, r + 25.0).is_empty():
			continue
		var g: float = w.height(p.x, p.y)
		for q in 4:
			g = minf(g, w.height(p.x + cos(q * 1.571) * r, p.y + sin(q * 1.571) * r))
		if g > 190.0:
			continue
		var ok := true
		for o in out:
			if p.distance_to(o[0]) < (r + o[2]) * 1.02:
				ok = false
		var pc := Vector2i(int(floor(p.x / w.POI)), int(floor(p.y / w.POI)))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var o: Dictionary = w.place(pc + Vector2i(dx, dz))
				if not o.is_empty() and p.distance_to(o["pos"]) < 95.0 + r:
					ok = false
		var mk = main.places.marcos
		if mk.second(w)["pos"].distance_to(p) < 90.0 + r:
			ok = false
		if mk.first(w)["pos"].distance_to(p) < 90.0 + r:
			ok = false
		var mc := Vector2i(int(floor(p.x / mk.CELL)), int(floor(p.y / mk.CELL)))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var o: Dictionary = mk.at_cell(w, mc + Vector2i(dx, dz))
				if not o.is_empty() and p.distance_to(o["pos"]) < 75.0 + r:
					ok = false
		if ok and deco >= 0.28 and deco < 0.5:
			# a cachoeira cai para o lado em que o terreno desce: é para lá que a água vai
			var lo := INF
			var de := yaw
			for q in 12:
				var an := de + q * TAU / 12.0
				var q1 := p + Vector2(sin(an + 1.2), cos(an + 1.2)) * r * 1.9
				var hh: float = w.height(q1.x, q1.y)
				for v in out:
					hh += maxf(0.0, (r + v[2]) * 1.6 - q1.distance_to(v[0])) * 0.6       # nem de cara para outro pilar
				if hh < lo:
					lo = hh
					yaw = an
		if ok:
			out.append([p, maxf(g, -8.0) - 6.0, r, h, kind, yaw, 1 if deco < 0.16 else (2 if deco < 0.28 else (3 if deco < 0.5 else 0)), "%d:%d:%d:%d" % [w.planet, c.x, c.y, i]])
	return out


func _basis(o: Array) -> Basis:
	return Basis(Vector3.UP, o[5]).scaled(Vector3(o[2], o[3], o[2]))


var tarefa := 0
func tick(delta: float) -> void:
	var w = main.world
	var on: bool = main.started and not main.testing and not w.empty and not main.espaco.on and main.corte.kind == "" and main.epilogo.kind == "" and not main.lab.fora.has("serra")
	visible = on and not main.in_room
	if not on:
		main.fx.loop_sound("queda", false)
		return
	var a: Vector2 = w.to_abs(main.player.global_position)
	position = Vector3(center.x - w.ox, 0, center.y - w.oz) if center.x != INF else Vector3.ZERO
	if planet != w.planet:
		planet = w.planet
		center = Vector2(INF, INF)
		feitos.clear()
		_meshes()
		cascata.limpa()
	if center.x == INF or a.distance_to(lista_c) > 170.0:
		_list(a)
	elif not celulas.is_empty():
		at_cell(celulas.pop_back())      # adianta uma vizinhança por quadro
	_mostra()
	list_t -= delta
	# as tarefas de vez em quando vão uma por quadro, nunca juntas
	if tarefa > 0:
		tarefa -= 1
		match tarefa:
			3:
				_solid(a)
			2:
				cascata.perto(a)
			1:
				cascata.capina()
			0:
				_arrive(a)
	if list_t <= 0.0:
		list_t = 0.3
		tarefa = 4
		var dia: float = lerpf(1.0, 0.30, w.night)
		var cl: Color = Color.WHITE.lerp(w.sun.light_color, 0.5) * Color(dia, dia, lerpf(1.0, 0.42, w.night))
		(fall.material_override as ShaderMaterial).set_shader_parameter("claro", cl)
		cascata.pinta(cl, w.sky_mat.sky_horizon_color.lerp(w.sky_mat.sky_top_color, 0.35))
		# cor de céu muda devagar: três vezes por segundo
		var hor: Color = w.env.fog_light_color.lerp(w.sky_mat.sky_horizon_color, 0.5)
		mat.set_shader_parameter("mist", hor)
		for q in [mat]:
			q.set_shader_parameter("sky_light", w.sky_mat.sky_horizon_color.lerp(w.sky_mat.sky_top_color, 0.45))
		mat.set_shader_parameter("mist_top", 46.0 + maxf(w.spawn_h, 0.0))
		mat.set_shader_parameter("mist_k", 0.62)
		mat.set_shader_parameter("fancy", 1.0 if main.nivel("g_det") > 0 else 0.0)
		for k in ["lit", "shade", "back", "sun_dir"]:
			haze_mat.set_shader_parameter(k, main.nuvens.mat.get_shader_parameter(k))
		haze_mat.set_shader_parameter("power", 0.62)
	_push()
	cascata.tick(a)


var lista_c := Vector2(INF, INF)      # onde a lista foi feita; o centro das contas muda bem menos
var celulas: Array = []
var feitos := {}                       # pilar -> pacote já pronto, enquanto o centro for o mesmo
func _list(a: Vector2) -> void:
	lista_c = a
	if center.x == INF or a.distance_to(center) > 2500.0:
		center = a
		feitos.clear()
	a = center
	var w = main.world
	position = Vector3(a.x - w.ox, 0, a.y - w.oz)
	now = []
	var c := Vector2i(int(floor(lista_c.x / CELL)), int(floor(lista_c.y / CELL)))
	celulas.clear()
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			if maxi(absi(dx), absi(dz)) == 3 and not memo.has(Vector3i(c.x + dx, c.y + dz, w.planet)):
				celulas.append(c + Vector2i(dx, dz))
	far = [1500.0, 2300.0, 2450.0, 2600.0][main.nivel("g_hor")]
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			for o in at_cell(c + Vector2i(dx, dz)):
				if lista_c.distance_to(o[0]) < far:
					now.append(o)
	# cada pilar vira um pacote pronto para a placa: [lugar, raio, altura, [destino, números]...]
	var falls: Array = []
	var fog: Array = []
	pacotes.clear()
	var sp: int = [3, 3, 3, 2, 1][w.planet]
	for i in 2:
		pines[i].multimesh.instance_count = 0
		pines[i].multimesh.mesh = w.trees[sp][1 if i == 0 else 3]
	for o in now:
		var at := Vector3(o[0].x - a.x, o[1], o[0].y - a.y)
		var d: float = lista_c.distance_to(o[0])
		if o[6] == 3:
			var yq: float = o[5] + 1.2
			fog.append([at + Vector3(sin(yq) * o[2] * 1.45, 4.0, cos(yq) * o[2] * 1.45), float(o[2]) * 0.42, -1.0 - o[5]])
			falls.append(Transform3D(Basis(Vector3.UP, yq) * Basis.from_scale(Vector3(o[2] * 0.62, o[3], o[2])), at))
		if d < 1500.0:
			fog.append([at + Vector3(0, float(o[3]) * 0.10, 0), o[2], fposmod(o[5], TAU)])
		if feitos.has(o[7]):
			var ja: Array = feitos[o[7]]
			ja[3] = o[4] + (0 if d < 420.0 else KINDS)
			ja[7] = 0 if d < o[2] + 90.0 else 1
			pacotes.append(ja)
			continue
		var pk: Array = [at, float(o[2]), float(o[3]), o[4] + (0 if d < 420.0 else KINDS), _num(Transform3D(_basis(o), at), true, fposmod(o[5] * 3.7, 1.0)), -1, null, 0 if d < o[2] + 90.0 else 1, null]
		var top: Vector3 = at + Vector3(0, o[3] * 0.985, 0)
		if o[6] in [1, 2]:
			var s: float = o[2] / 30.0 * (1.0 if o[6] == 1 else 1.1)
			pk[5] = o[6] - 1
			pk[6] = _num(Transform3D(Basis(Vector3.UP, o[5] + 0.7).scaled(Vector3.ONE * s), top), true, 0.0)
		# pinheiros tortos na beira do topo, debruçados para fora
		var hs := absi(hash(o[7]))
		var bas := _basis(o)
		var arv := PackedFloat32Array()
		for q in 6 if o[6] != 1 else 4:
			var an := TAU * q / 6.0 + float(hs % 100) * 0.1
			var rr := 0.42 + 0.28 * float((hs >> (q * 3)) & 7) / 7.0
			if o[6] in [1, 2]:
				rr = maxf(rr, 0.62)
			var ta: Vector3 = at + bas * Vector3(cos(an) * rr, 0.978, sin(an) * rr)
			var sc: float = float(o[2]) / 30.0 * (1.25 + 0.6 * float((hs >> (q * 2 + 5)) & 7) / 7.0)
			arv.append_array(_num(Transform3D(Basis(Vector3.UP, an * 2.3).scaled(Vector3.ONE * sc), ta), false, 0.0))
		# mato agarrado nas prateleiras da parede
		if true:
			for v in bordas[o[4]]:
				var hb := absi(hash(v)) + hs
				var sb: float = float(o[2]) / 30.0 * (0.45 + 0.08 * (hb % 9))
				arv.append_array(_num(Transform3D(Basis(Vector3.UP, float(hb % 63) * 0.1).scaled(Vector3(sb, sb * 0.85, sb)), at + bas * v), false, 0.0))
		pk[8] = arv
		pacotes.append(pk)
		feitos[o[7]] = pk
	vistos = PackedByteArray()
	_mostra(true)
	fall.multimesh.instance_count = falls.size()
	for q in falls.size():
		fall.multimesh.set_instance_transform(q, falls[q])
	var aqui := Vector3(lista_c.x - a.x, 0, lista_c.y - a.y)
	fog.sort_custom(func(x, y): return (x[0] as Vector3).distance_squared_to(aqui) < (y[0] as Vector3).distance_squared_to(aqui))
	var n: int = mini(fog.size(), [0, 8, 10, 14][main.nivel("g_hor")])
	haze.multimesh.instance_count = n
	for q in n:
		var o: Array = fog[q]
		var s: float = float(o[1]) * 1.9
		haze.multimesh.set_instance_transform(q, Transform3D(Basis().scaled(Vector3.ONE * s), o[0] if o[2] < 0.0 else o[0] + Vector3(cos(o[2]) * o[1] * 1.1, s * 0.42 + 10.0 + fposmod(o[2] * 9.0, 14.0), sin(o[2]) * o[1] * 1.1)))
		haze.multimesh.set_instance_custom_data(q, Color(fposmod(o[2], 1.0), 0, 0, 0))


var pacotes: Array = []
var vistos := PackedByteArray()
var olhar := Vector3.ZERO
static func _num(t: Transform3D, cor: bool, semente: float) -> PackedFloat32Array:
	var b := t.basis
	var n := PackedFloat32Array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z])
	if cor:
		n.append_array([1.0, 1.0, 1.0, 1.0, semente, 0.0, 0.0, 0.0])
	return n


# só vai para a placa o pilar que a câmera pode ver: antes iam todos, os das costas também
func _mostra(ja := false) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fr := -cam.global_transform.basis.z
	if not ja and fr.dot(olhar) > 0.9985:
		return
	olhar = fr
	var ce: Vector3 = cam.global_position - global_position
	var tam := get_viewport().get_visible_rect().size
	var alto := tan(deg_to_rad(minf(cam.fov + 8.0, 100.0)) * 0.5)
	# meia abertura do cone que cobre a tela inteira, com folga para a virada rápida
	var cone := atan(alto * Vector2(1.0, tam.x / maxf(tam.y, 1.0)).length()) + 0.16
	var novo := PackedByteArray()
	novo.resize(pacotes.size())
	for i in pacotes.size():
		var p: Array = pacotes[i]
		var d: Vector3 = p[0] + Vector3(0, p[2] * 0.5, 0) - ce
		var l := d.length()
		var bola: float = p[2] * 0.62 + p[1]
		novo[i] = 1 if l < bola * 1.6 or d.angle_to(fr) < cone + asin(minf(bola / l, 1.0)) else 0
	if not ja and novo == vistos:
		return
	vistos = novo
	var by: Array = []
	for i in KINDS * 2 + 4:
		by.append(PackedFloat32Array())
	for i in pacotes.size():
		if novo[i] == 0:
			continue
		var p: Array = pacotes[i]
		by[p[3]].append_array(p[4])
		if p[5] >= 0:
			by[KINDS * 2 + p[5]].append_array(p[6])
		by[KINDS * 2 + 2 + p[7]].append_array(p[8])
	for i in by.size():
		var m: MultiMesh = (mm[i] if i < KINDS else (leves[i - KINDS] if i < KINDS * 2 else (tops[i - KINDS * 2] if i < KINDS * 2 + 2 else pines[i - KINDS * 2 - 2]))).multimesh
		var n: int = by[i].size() / (12 if i >= KINDS * 2 + 2 else 20)
		m.instance_count = 0
		m.instance_count = n
		if n > 0:
			m.buffer = by[i]


# ninguém fica dentro da pedra: se entrou, é empurrado para fora pelo lado mais perto
func _push() -> void:
	var p = main.player
	if not p.flying and p.grounded:
		return
	var a: Vector2 = main.world.to_abs(p.global_position)
	for o in now:
		var d: Vector2 = a - o[0]
		if absf(d.x) > o[2] * 1.3 or absf(d.y) > o[2] * 1.3:
			continue
		var t: float = (p.global_position.y - o[1]) / o[3]
		if t < 0.0 or t > 0.955:
			continue
		var r: float = o[2] * _perfil(t) * 0.78
		var l := d.length()
		if l < r and l > 0.01:
			var out := Vector3(d.x / l, 0, d.y / l)
			p.global_position += out * (r - l + 0.4)
			var v: float = p.velocity.dot(out)
			if v < 0.0:
				p.velocity -= out * v


# corpo sólido só dos que estão perto
func _solid(a: Vector2) -> void:
	var feito := false
	for k in solid.keys():
		if a.distance_to(solid[k][1]) > 420.0:
			solid[k][0].queue_free()
			solid.erase(k)
		else:
			var p: Vector2 = solid[k][1]
			solid[k][0].position = Vector3(p.x - center.x, solid[k][2], p.y - center.y)
	for o in now:
		if solid.has(o[7]) or a.distance_to(o[0]) > 330.0 + o[2]:
			continue
		# longe ainda: um por vez basta; colado nele, faz na hora
		if feito and a.distance_to(o[0]) > 160.0 + o[2]:
			continue
		feito = true
		var b := StaticBody3D.new()
		b.collision_layer = 4
		b.collision_mask = 0
		var f: PackedVector3Array = faces[o[4]].duplicate()
		var m := _basis(o)
		for i in f.size():
			f[i] = m * f[i]
		if o[6] in [1, 2]:
			var s: float = o[2] / 30.0 * (1.0 if o[6] == 1 else 1.1)
			var m2 := Basis(Vector3.UP, o[5] + 0.7).scaled(Vector3.ONE * s)
			for v in faces[KINDS + o[6] - 1]:
				f.append(m2 * v + Vector3(0, o[3] * 0.985, 0))
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(f)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		b.add_child(cs)
		add_child(b)
		b.position = Vector3(o[0].x - center.x, o[1], o[0].y - center.y)
		solid[o[7]] = [b, o[0], o[1]]
		return


# pousar num templo pela primeira vez
const SAY := ["Alguém varre isto aqui todo dia. Só tem você.", "Tem chá quente na mesa. Não tem mesa.", "Um bilhete: 'Volto já.' O papel tem uns duzentos anos.", "O degrau está gasto no meio. Muita gente veio reclamar da subida.", "Daqui dá para ver a vila. Daqui a dívida some.", "Tem uma sandália. Só uma. Melhor nem perguntar."]

func _arrive(a: Vector2) -> void:
	if main.talking or main.watching:
		return
	for o in now:
		if o[6] != 1 or a.distance_to(o[0]) > o[2] * 1.1 or main.progress.n.has("e_" + o[7]):
			continue
		if absf(main.player.global_position.y - (o[1] + o[3])) > 16.0:
			continue
		main.progress.n["e_" + o[7]] = 1
		main.aventura.add("templos")
		main._gain(50 + 25 * main.world.planet)
		main.player.ki = main.player.max_ki
		main.fx.sound("sino", 1.6, -8.0)
		main._msg("TEMPLO DO ALTO\n" + SAY[absi(hash(o[7])) % SAY.size()], 6.0)
		main.progress.save()
		return


# ---------------------------------------------------------------- modelos
var st: SurfaceTool

func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color, out := Vector3.ZERO) -> void:
	var n := (c - a).cross(b - a)
	if n.length() < 0.000001:
		return
	n = n.normalized()
	if out != Vector3.ZERO and n.dot(out) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	for v in [a, b, c]:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


# copa em prateleira de pinheiro torto; sx corrige a escala esticada do pilar
func _pad(at: Vector3, r: float, h: float, col: Color, sy: float) -> void:
	var n := 7
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p := at + Vector3(cos(a) * r, 0, sin(a) * r)
		var q := at + Vector3(cos(b) * r, 0, sin(b) * r)
		var u := at + Vector3(0, h * sy, 0)
		var p2 := at + Vector3(cos(a) * r * 0.66, h * 0.72 * sy, sin(a) * r * 0.66)
		var q2 := at + Vector3(cos(b) * r * 0.66, h * 0.72 * sy, sin(b) * r * 0.66)
		var o := Vector3(cos((a + b) * 0.5), 0.4, sin((a + b) * 0.5))
		_tri(p, q, q2, col.darkened(0.12), o)
		_tri(p, q2, p2, col.darkened(0.12), o)
		_tri(p2, q2, u, col.lightened(0.10), Vector3.UP)
		_tri(p, q, at - Vector3(0, h * 0.25 * sy, 0), col.darkened(0.16), Vector3.DOWN)


# pilar no tamanho 1: raio 1, altura 1. sy converte medida de raio para altura
# mesma pintura, sem a névoa no pé: serve para o castelo

func mat_wood() -> ShaderMaterial:
	return main.world.prop_mat


# raio do pilar por altura (0 pé, 1 topo): a mesma conta serve à malha, à água e a quem é empurrado para fora
static func _perfil(t: float) -> float:
	return lerpf(1.24, 0.90, pow(t, 0.62))


const LINHAS := [0, 2, 4, 6, 8, 11, 13, 15]
const AGUA_A := 0.371          # ângulo por onde a cachoeira desce: ali a pedra é gasta e lisa
var bordas: Array = [[], [], [], []]      # por tipo: prateleiras onde nasce mato
func _pillar(i: int, rock: Color, leaf: Color, leve := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + i * 13
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 24
	var rows := 15
	# a rocha racha em pé: blocos de dois a quatro lados, cada um avançado ou recuado, que quebram em degraus a alturas diferentes
	var bloco: Array = []
	while bloco.size() < sides:
		var q := mini(rng.randi_range(2, 4), sides - bloco.size())
		var b := {"r": rng.randf_range(0.86, 1.13), "q": []}
		for k in rng.randi_range(1, 3):
			b["q"].append([rng.randi_range(3, rows - 3), rng.randf_range(0.05, 0.13)])
		for k in q:
			bloco.append(b)
	var ring: Array = []
	if not leve:
		bordas[i] = []
	for r in rows + 1:
		var t := float(r) / rows
		var pr := _perfil(t) + 0.035 * sin(t * 8.0 + i * 1.7)
		var off := Vector2(sin(t * 3.0 + i), cos(t * 2.3 + i * 2.0)) * 0.07 * t
		var row: Array = []
		for s in sides:
			var a := TAU * (s + 0.18 * (r % 2)) / sides
			var b: Dictionary = bloco[s]
			var q: float = b["r"]
			var degrau := false
			for k in b["q"]:
				if r > k[0]:
					q -= k[1]
				elif r == k[0]:
					degrau = true
			q = lerpf(q, 0.96, smoothstep(0.75, 1.0, t) * 0.6)
			var gasto := smoothstep(0.62, 0.30, absf(angle_difference(a, AGUA_A)))
			q = lerpf(q, 0.93, gasto)
			q = pr * q + rng.randf_range(-0.022, 0.022)
			var v := Vector3(cos(a) * q + off.x, t * 0.97 + (rng.randf_range(-0.012, 0.012) if r > 0 and r < rows else 0.0), sin(a) * q + off.y)
			row.append(v)
			if degrau and gasto < 0.05 and not leve and rng.randf() < 0.34:
				bordas[i].append(v * Vector3(0.95, 1, 0.95) + Vector3(0, 0.004, 0))
		ring.append(row)
	var stone := rock.lerp(Color(0.80, 0.76, 0.72), 0.40)
	for r in rows:
		for s in sides:
			var a: Vector3 = ring[r][s]
			var b: Vector3 = ring[r][(s + 1) % sides]
			var c: Vector3 = ring[r + 1][(s + 1) % sides]
			var d: Vector3 = ring[r + 1][s]
			var o := (a + b) * Vector3(1, 0, 1)
			var col := stone.darkened(0.03 * ((s * 3 + r) % 3) + 0.10 * (1.0 - float(r) / rows))
			if not leve:
				_tri(a, b, c, col, o)
				_tri(a, c, d, col, o)
			elif r in LINHAS and s % 2 == 0:
				# mesma silhueta: usa os mesmos pontos, pulando um lado sim, um não, e juntando fileiras
				var r2: int = LINHAS[LINHAS.find(r) + 1]
				var b2: Vector3 = ring[r][(s + 2) % sides]
				var c2: Vector3 = ring[r2][(s + 2) % sides]
				var d2: Vector3 = ring[r2][s]
				_tri(a, b2, c2, col, o)
				_tri(a, c2, d2, col, o)
	# topo: corcova baixa de terra e mato; a borda verde quem pinta é o shader
	var mid := Vector3.ZERO
	for v in ring[rows]:
		mid += v / sides
	mid.y = 0.985
	for s in sides:
		var a: Vector3 = ring[rows][s]
		var b: Vector3 = ring[rows][(s + 1) % sides]
		var ma := a.lerp(mid, 0.30)
		var mb := b.lerp(mid, 0.30)
		ma.y = 0.981
		mb.y = 0.981
		_tri(a, b, mb, stone, Vector3.UP)
		_tri(a, mb, ma, stone, Vector3.UP)
		_tri(ma, mb, mid, stone, Vector3.UP)
	st.generate_normals()     # quina macia: o relevo miúdo quem faz é o shader
	st.index()
	return st.commit()


func _block(c: Vector3, s: Vector3, col: Color, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(ax + 2) % 3] = 1.0
			var h := s * 0.5
			var o: Vector3 = c + b * (n * h)
			var p: Vector3 = b * (u * h)
			var q: Vector3 = b * (v * h)
			_tri(o - p - q, o + p - q, o + p + q, col, b * n)
			_tri(o - p - q, o + p + q, o - p + q, col, b * n)


# telhado de beiral virado para cima
func _roof(y: float, r: float, h: float, inner: float, col: Color) -> void:
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var b := a + PI * 0.5
		var A := Vector3(cos(a) * r, y + h * 0.42, sin(a) * r)
		var B := Vector3(cos(b) * r, y + h * 0.42, sin(b) * r)
		var M := (A + B) * 0.5 * Vector3(0.97, 0, 0.97) + Vector3(0, y, 0)
		var a2 := Vector3(cos(a) * inner, y + h, sin(a) * inner)
		var b2 := Vector3(cos(b) * inner, y + h, sin(b) * inner)
		var m2 := (a2 + b2) * 0.5
		var am := A.lerp(a2, 0.5) - Vector3(0, h * 0.16, 0)
		var bm := B.lerp(b2, 0.5) - Vector3(0, h * 0.16, 0)
		var mm2 := M.lerp(m2, 0.5) - Vector3(0, h * 0.10, 0)
		for t in [[A, M, mm2], [A, mm2, am], [am, mm2, m2], [am, m2, a2], [M, B, bm], [M, bm, mm2], [mm2, bm, b2], [mm2, b2, m2]]:
			_tri(t[0], t[1], t[2], col, Vector3(0, 1, 0) + M * 0.02)
		_tri(A, M, Vector3(0, y + h * 0.5, 0), col.darkened(0.45), Vector3.DOWN)
		_tri(M, B, Vector3(0, y + h * 0.5, 0), col.darkened(0.45), Vector3.DOWN)
		# pontas douradas
		_block(A + Vector3(0, 0.25, 0), Vector3(0.45, 0.6, 0.45), Color(0.86, 0.66, 0.28, 1.0), a)


func _temple() -> ArrayMesh:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red := Color(0.64, 0.22, 0.17, 0.8)
	var wall := Color(0.92, 0.88, 0.79, 0.9)
	var tile: Color = [Color(0.20, 0.34, 0.42), Color(0.44, 0.18, 0.14), Color(0.24, 0.34, 0.56), Color(0.36, 0.22, 0.46), Color(0.24, 0.14, 0.26)][main.world.planet]
	tile.a = 0.7
	_block(Vector3(0, 0.0, 0), Vector3(17, 2.4, 17), Color(0.72, 0.70, 0.66, 0.6))
	_block(Vector3(0, 0.0, 9.6), Vector3(5, 1.2, 3.0), Color(0.66, 0.64, 0.60, 0.6))
	var y := 1.2
	for f in 4:
		var s := 9.6 - f * 1.7
		var h := 4.4 - f * 0.4
		_block(Vector3(0, y + h * 0.5, 0), Vector3(s, h, s), wall)
		for sx in [-1.0, 0.0, 1.0]:
			for q in 4:
				var b := Basis(Vector3.UP, q * PI * 0.5)
				if sx == 0.0:
					_block(b * Vector3(0, y + h * 0.44, s * 0.5) , Vector3(s * 0.26, h * 0.66, 0.24), Color(0.30, 0.17, 0.13, 0.8) if f == 0 else Color(1.0, 0.82, 0.48, 1.0), q * PI * 0.5)
				else:
					_block(b * Vector3(sx * s * 0.5, y + h * 0.5, s * 0.5), Vector3(0.6, h, 0.6), red)
		_roof(y + h - 0.5, s * 1.16, 3.0 - f * 0.25, s * 0.42, tile)
		y += h + 1.6 - f * 0.12
	_block(Vector3(0, y + 1.6, 0), Vector3(0.5, 5.0, 0.5), Color(0.96, 0.76, 0.30, 1.0))
	for q in 3:
		_block(Vector3(0, y + 1.0 + q * 1.1, 0), Vector3(1.5 - q * 0.3, 0.3, 1.5 - q * 0.3), Color(0.96, 0.76, 0.30, 1.0), 0.78)
	st.index()
	return st.commit()


# castelo de madeira: base de pedra, seis andares que vão encolhendo, varandas e telhados de beiral curvo
func castle(floors := 6) -> ArrayMesh:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := Color(0.58, 0.55, 0.52, 0.6)
	var wood := Color(0.44, 0.29, 0.20, 0.8)
	var dark := Color(0.32, 0.21, 0.16, 0.8)
	var wall := Color(0.92, 0.88, 0.79, 0.9)
	var gold := Color(0.98, 0.78, 0.30, 1.0)
	var glow := Color(1.0, 0.80, 0.45, 1.0)
	var tile: Color = [Color(0.18, 0.30, 0.40), Color(0.42, 0.16, 0.13), Color(0.22, 0.32, 0.56), Color(0.34, 0.20, 0.46), Color(0.22, 0.13, 0.26)][main.world.planet]
	tile.a = 0.7
	# base inclinada em fiadas de pedra
	for r in 7:
		var y0 := -22.0 if r == 0 else (r - 1) * 1.6
		var w0 := 42.0 - r * 1.35 + 0.10 * r * r
		_block(Vector3(0, (y0 + r * 1.6) * 0.5, 0), Vector3(w0, r * 1.6 - y0, w0), stone.darkened(0.07 * (r % 2)))
	for q in 4:
		# contrafortes e lanternas nos cantos
		var a := PI * 0.25 + q * PI * 0.5
		_block(Vector3(cos(a) * 25.6, 5.4, sin(a) * 25.6), Vector3(3.4, 16.0, 3.4), stone.lightened(0.06))
		_block(Vector3(cos(a) * 25.6, 14.2, sin(a) * 25.6), Vector3(2.0, 2.0, 2.0), glow)
		_roof(15.1, 2.6, 1.6, 0.2, tile)
	# escadaria
	for i in 12:
		_block(Vector3(0, 9.6 - i * 0.8 - 6.0, 20.0 + i * 1.25), Vector3(9.0, 12.0, 1.3), stone.lightened(0.10 if i % 2 == 0 else 0.03))
	var y := 9.6
	for f in floors:
		var s := 30.0 - f * 3.7
		var h := 7.0 - f * 0.45
		var open := f == floors - 1
		if open:
			# último andar é aberto: só colunas, dá para entrar voando
			for q in 4:
				var a := PI * 0.25 + q * PI * 0.5
				_block(Vector3(cos(a) * s * 0.66, y + h * 0.5, sin(a) * s * 0.66), Vector3(0.9, h, 0.9), Color(0.62, 0.20, 0.15, 0.8))
		else:
			_block(Vector3(0, y + h * 0.5, 0), Vector3(s, h, s), wall if f % 2 == 1 else wood.lightened(0.10))
		# varanda com guarda-corpo
		_block(Vector3(0, y + 0.1, 0), Vector3(s + 3.6, 0.6, s + 3.6), wood)
		for q in 4:
			var b := Basis(Vector3.UP, q * PI * 0.5)
			var e := (s + 3.4) * 0.5
			_block(b * Vector3(0, y + 1.5, e), Vector3(s + 3.6, 0.22, 0.24), Color(0.62, 0.20, 0.15, 0.8), q * PI * 0.5)
			var n := int(s / 3.4)
			for i in n + 1:
				var x := lerpf(-s * 0.5 - 1.6, s * 0.5 + 1.6, float(i) / n)
				_block(b * Vector3(x, y + 0.9, e), Vector3(0.24, 1.3, 0.24), Color(0.62, 0.20, 0.15, 0.8), q * PI * 0.5)
			if open:
				continue
			for i in n:
				var x := lerpf(-s * 0.5, s * 0.5, (i + 0.5) / n)
				# coluna, travessa e janela de papel acesa
				_block(b * Vector3(x - s * 0.5 / n, y + h * 0.5, s * 0.5), Vector3(0.5, h, 0.4), dark, q * PI * 0.5)
				var door := f == 0 and i == n / 2
				_block(b * Vector3(x, y + h * (0.40 if door else 0.50), s * 0.5), Vector3(s / n * 0.62, h * (0.74 if door else 0.40), 0.26), (dark if door else (glow if (i * 3 + f + q) % 4 != 0 else wood)), q * PI * 0.5)
				if not door:
					for g in 2:
						_block(b * Vector3(x + (g - 0.5) * s / n * 0.24, y + h * 0.5, s * 0.5 + 0.16), Vector3(0.12, h * 0.40, 0.1), dark, q * PI * 0.5)
			_block(b * Vector3(0, y + h * 0.16, s * 0.5), Vector3(s + 0.3, 0.4, 0.36), dark, q * PI * 0.5)
			_block(b * Vector3(0, y + h * 0.80, s * 0.5), Vector3(s + 0.3, 0.4, 0.36), dark, q * PI * 0.5)
		var top := y + h
		var nx := 30.0 - (f + 1) * 3.7
		_roof(top - 0.7, (s + 7.4) * 0.72, 3.4 if not open else 8.5, maxf(nx * 0.60, 0.4) if not open else 0.4, tile)
		if not open and f % 2 == 0:
			# frontão triangular dos castelos, nos quatro lados
			for q in 4:
				var b := Basis(Vector3.UP, q * PI * 0.5)
				var z := s * 0.5 + 2.9
				var g := s * 0.24
				var A := b * Vector3(-g, top - 0.1, z)
				var B := b * Vector3(g, top - 0.1, z)
				var C := b * Vector3(0, top + 3.7, z)
				_tri(A, B, C, wall, b * Vector3.BACK)
				var A2 := b * Vector3(-g - 1.0, top - 0.6, z + 0.7)
				var B2 := b * Vector3(g + 1.0, top - 0.6, z + 0.7)
				var C2 := b * Vector3(0, top + 4.4, z + 0.7)
				var D := b * Vector3(0, top + 3.4, z - 6.0)
				var A3 := b * Vector3(-g - 1.0, top + 0.4, z - 5.0)
				var B3 := b * Vector3(g + 1.0, top + 0.4, z - 5.0)
				_tri(A2, C2, D, tile.lightened(0.05), b * Vector3(-0.6, 1, 0))
				_tri(A2, D, A3, tile.lightened(0.05), b * Vector3(-0.6, 1, 0))
				_tri(B2, C2, D, tile.lightened(0.05), b * Vector3(0.6, 1, 0))
				_tri(B2, D, B3, tile.lightened(0.05), b * Vector3(0.6, 1, 0))
				_block(b * Vector3(0, top + 1.3, z + 0.1), Vector3(1.1, 1.1, 0.2), gold, q * PI * 0.5)
				_block(C2 + Vector3(0, 0.3, 0), Vector3(0.7, 1.2, 0.7), gold, q * PI * 0.5)
		y = top + 2.0
	# carpas douradas na cumeeira
	y += 6.2
	for sg in [-1.0, 1.0]:
		_block(Vector3(sg * 1.5, y - 0.4, 0), Vector3(1.0, 1.4, 0.7), gold)
		_block(Vector3(sg * 1.9, y + 0.8, 0), Vector3(0.7, 1.5, 0.6), gold)
		_block(Vector3(sg * 1.4, y + 1.9, 0), Vector3(1.5, 0.7, 0.4), gold)
	st.index()
	return st.commit()


# altura do piso do último andar
func castle_top(floors := 6) -> float:
	var y := 9.6
	for f in floors - 1:
		y += 7.0 - f * 0.45 + 2.0
	return y + 0.4


func _gate() -> ArrayMesh:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var red := Color(0.83, 0.25, 0.15, 0.8)
	var dark := Color(0.17, 0.13, 0.17, 0.8)
	for s in [-1.0, 1.0]:
		_block(Vector3(s * 6.2, 6.0, 0), Vector3(1.4, 15.0, 1.4), red)
		_block(Vector3(s * 6.2, 0.2, 0), Vector3(2.2, 2.2, 2.2), dark)
	_block(Vector3(0, 9.6, 0), Vector3(15.6, 1.1, 1.0), red)
	_block(Vector3(0, 11.4, 0), Vector3(1.8, 2.6, 0.7), Color(0.95, 0.80, 0.38, 1.0))
	for i in 9:
		var x := (i - 4) * 2.2
		var up := pow(absf(x) / 8.8, 2.0) * 1.7
		_block(Vector3(x, 13.2 + up, 0), Vector3(2.35, 1.0, 1.5), red)
		_block(Vector3(x, 14.1 + up, 0), Vector3(2.45, 0.8, 2.3), dark)
	st.index()
	return st.commit()


# corpo da cachoeira: nasce em cima, dobra na beira e desce em meia-cana. O meio se solta da parede, as beiras voltam para a pedra,
# então de lado se vê o volume dela e não duas folhas finas
func _ribbon() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = [[0.0, 0.992, 0.42], [0.008, 0.991, 0.66], [0.014, 0.988, 0.80]]
	for k in 17:
		var t := pow(k / 16.0, 1.5)
		pts.append([0.028 + 0.972 * t, 0.972 - 0.972 * t, 0.885 + 0.475 * pow(t, 0.50)])
	const N := 8
	for j in pts.size():
		var p: Array = pts[j]
		var t: float = p[0]
		var meia := 0.24 + 0.36 * pow(t, 0.7) + 0.05 * smoothstep(0.02, 0.0, t)
		var pedra := sqrt(maxf(pow(_perfil(p[1]) * 0.94, 2.0) - pow(meia * 0.62, 2.0), 0.0)) + 0.012
		var beira := lerpf(p[2], minf(pedra, p[2]), smoothstep(0.014, 0.05, t))
		for i in N + 1:
			var u := float(i) / N
			var x := u * 2.0 - 1.0
			s.set_uv(Vector2(u, t))
			s.set_normal(Vector3(x * 0.8, 0, 1).normalized())
			s.add_vertex(Vector3(x * meia, p[1], lerpf(p[2], beira, x * x)))
	for j in pts.size() - 1:
		for i in N:
			var a := j * (N + 1) + i
			for q in [a, a + 1, a + N + 2, a, a + N + 2, a + N + 1]:
				s.add_index(q)
	return s.commit()


func _meshes() -> void:
	var w = main.world
	for k in solid:
		solid[k][0].queue_free()
	solid.clear()
	faces = []
	mat.set_shader_parameter("moss", [Color(0.36, 0.50, 0.20), Color(0.62, 0.38, 0.22), Color(0.88, 0.92, 0.98), Color(0.20, 0.46, 0.38), Color(0.34, 0.20, 0.46)][w.planet])
	for i in KINDS:
		mm[i].multimesh.instance_count = 0
		mm[i].multimesh.mesh = _pillar(i, w.data["rock"], w.data["leaf"])
		faces.append(mm[i].multimesh.mesh.get_faces())
		leves[i].multimesh.instance_count = 0
		leves[i].multimesh.mesh = _pillar(i, w.data["rock"], w.data["leaf"], true)
	for i in 2:
		tops[i].multimesh.instance_count = 0
		tops[i].multimesh.mesh = _temple() if i == 0 else _gate()
		faces.append(tops[i].multimesh.mesh.get_faces())
	var q: ShaderMaterial = fall.material_override
	q.set_shader_parameter("color", (w.data["sea"] as Color).lerp(Color(0.75, 0.92, 1.0), 0.6))
