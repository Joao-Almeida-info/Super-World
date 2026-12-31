extends Node3D
# Efeitos visuais e sons.

var shake_amount := 0.0
const TOMADAS := {"gr_risco": 0, "gr_abre": 0, "gr_vento": 0, "gr_machado": 0, "gr_tinta": 0, "gr_papel": 0, "hit": 5, "hit2": 4, "heavy": 5, "block": 4, "tapa": 3, "corpo": 4, "joelho": 3, "osso": 3, "crack": 3, "pau_quebra": 2, "pau": 3, "pedrao": 3, "whoosh": 5, "dodge": 3, "passo_mato": 5, "passo_chao": 5, "passo_neve": 5, "passo_madeira": 5, "pisada": 5, "pano": 4, "couro": 3, "porta_abre": 2, "porta_fecha": 4, "range": 3, "moeda": 4, "moeda_cai": 2, "caneca": 5, "panela": 3, "chave": 3, "fechadura": 2, "corrente": 3, "grade": 2, "pagina": 3, "rasga": 2, "splat": 3, "campainha": 2, "sino": 1, "mergulho": 3, "agua": 4, "trovao": 2, "torcida": 2, "chuva": 0, "grilos": 0, "vento": 0, "mar": 0, "queda": 0, "fire": 0, "ferve": 0, "taverna": 0, "gruta": 0, "goteira": 0, "passaros": 0}
var streams := {}
var ultima := {}
var pool: Array = []
var loops := {}
var debris_list: Array = []
var craters: Array = []
var next := 0
var world


func _ready() -> void:
	for n in ["risadinha", "an_susto", "an_pavor", "an_gota", "an_veia", "an_brilho", "an_vacuo", "an_impacto", "an_conta", "an_flor", "an_batida", "an_zumbido", "teleport", "blast", "boom", "charge", "wind", "beam", "beamcharge", "warn", "kistart", "zap", "sonic", "rest", "quest", "bipe", "ronco", "coracao", "tosse", "tosse2", "risada_dela", "suga", "desliga", "raio", "vira", "folhas", "dragao", "vapor", "latido", "latido2", "ganido", "galo", "galinha", "passaro", "passaro2", "voz_golpe1", "voz_golpe2", "voz_golpe3", "voz_golpe4", "voz_golpe5", "voz_dor1", "voz_dor2", "voz_ki", "voz_impeto", "voz_onda"]:
		streams[n] = load("res://sounds/%s.wav" % n)
	# gravações de verdade: cada som tem várias tomadas, e nunca toca a mesma duas vezes seguidas
	for n in TOMADAS:
		if TOMADAS[n] == 0:
			streams[n] = load("res://sounds/%s.ogg" % n)
		else:
			var l: Array = []
			for i in TOMADAS[n]:
				l.append(load("res://sounds/%s_%d.ogg" % [n, i + 1]))
			streams[n] = l
	streams["assobio"] = load("res://sounds/assobio.wav")
	streams["sanfona"] = load("res://sounds/sanfona.wav")
	streams["vapor"] = load("res://sounds/vapor.wav")
	for q in [["lam_corte", 3], ["lam_saca", 2], ["lam_toque", 3]]:
		streams[q[0]] = range(q[1]).map(func(i): return load("res://sounds/%s_%d.wav" % [q[0], i + 1]))
	for i in 14:
		var a := AudioStreamPlayer.new()
		a.bus = "Efeitos"
		add_child(a)
		pool.append(a)
	for n in ["charge", "wind", "beam", "fire", "suga", "ferve", "chuva", "grilos", "vento", "folhas", "mar", "queda", "taverna", "gruta", "goteira", "passaros"]:
		var s: AudioStream = streams[n]
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		else:
			s.loop = true
		var a := AudioStreamPlayer.new()
		a.stream = s
		a.volume_db = {"ferve": -17.0, "suga": -3.0, "chuva": -15.0, "grilos": -24.0}.get(n, -5.0)
		a.bus = "Efeitos"
		add_child(a)
		loops[n] = a


func sound(n: String, pitch := 1.0, volume := 0.0) -> void:
	var a: AudioStreamPlayer = pool[next]
	next = (next + 1) % pool.size()
	a.stream = _tomada(n)
	a.bus = "Voz" if n.begins_with("voz") else "Efeitos"
	a.pitch_scale = pitch * (1.0 if n == "sanfona" else randf_range(0.98, 1.02) if n.begins_with("gr_") else randf_range(0.93, 1.07))
	a.volume_db = volume
	a.play()


func _tomada(n: String) -> AudioStream:
	var q = streams[n]
	if not q is Array:
		return q
	var i: int = randi() % q.size()
	if q.size() > 1 and i == ultima.get(n, -1):
		i = (i + 1) % q.size()
	ultima[n] = i
	return q[i]


# lugar fechado de pedra: tudo responde nas paredes
var eco: AudioEffectReverb
func caverna(k: float) -> void:
	var b := AudioServer.get_bus_index("Efeitos")
	if eco == null:
		eco = AudioEffectReverb.new()
		eco.room_size = 0.78
		eco.damping = 0.45
		eco.predelay_msec = 38.0
		eco.dry = 1.0
		AudioServer.add_bus_effect(b, eco)
	eco.wet = 0.30 * k
	for i in AudioServer.get_bus_effect_count(b):
		if AudioServer.get_bus_effect(b, i) == eco:
			AudioServer.set_bus_effect_enabled(b, i, k > 0.0)


# som de fundo de uma cena: {"taverna": -18.0}; vazio desliga
var fundo := {}
func lugar(d: Dictionary) -> void:
	for n in fundo:
		if not d.has(n):
			loop_sound(n, false)
	for n in d:
		loops[n].volume_db = d[n]
		loop_sound(n, true)
	fundo = d


func loop_sound(n: String, on: bool) -> void:
	var a: AudioStreamPlayer = loops[n]
	if on and not a.playing:
		a.play()
	elif not on and a.playing:
		a.stop()


# câmera lenta curta nos momentos grandes
func slowmo(k: float, d: float) -> void:
	Engine.time_scale = k
	slow_n += 1
	var me := slow_n
	get_tree().create_timer(d, true, false, true).timeout.connect(func():
		if slow_n == me:
			Engine.time_scale = 1.0)


var slow_n := 0


# vulto do punho na rajada: risco grosso que some rápido
func fist(at: Vector3, dir: Vector3, color: Color) -> void:
	if fist_mesh == null:
		fist_mesh = CylinderMesh.new()
		fist_mesh.top_radius = 0.10
		fist_mesh.bottom_radius = 0.015
		fist_mesh.height = 0.95
		fist_mesh.radial_segments = 7
		fist_mesh.rings = 1
	var m := _mat(Color(1, 1, 1, 0.85).lerp(color, 0.35))
	var mi := _spawn(fist_mesh, m, at)
	mi.quaternion = Quaternion(Vector3.UP, dir.normalized())
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", at + dir * 0.55, 0.12)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.13)
	tw.tween_callback(mi.queue_free)


var fist_mesh: CylinderMesh


# braço que sobra no ar: rápido demais, o olho vê vários
var braco_m: ArrayMesh
func braco(at: Vector3, dir: Vector3, pele) -> void:
	if braco_m == null:
		braco_m = ArrayMesh.new()
		var st := SurfaceTool.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.036
		c.bottom_radius = 0.052
		c.height = 0.52
		c.radial_segments = 8
		c.rings = 1
		var s := SphereMesh.new()
		s.radius = 0.068
		s.height = 0.125
		s.radial_segments = 8
		s.rings = 4
		st.append_from(c, 0, Transform3D(Basis(), Vector3(0, 0.26, 0)))
		st.append_from(s, 0, Transform3D(Basis(), Vector3(0, 0.56, 0)))
		st.commit(braco_m)
	var m := _mat(Color(pele.r, pele.g, pele.b, 0.72))
	var mi := _spawn(braco_m, m, at)
	mi.quaternion = Quaternion(Vector3.UP, dir.normalized())
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", at + dir * 0.30, 0.055)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.11)
	tw.tween_callback(mi.queue_free)


func shake(v: float) -> void:
	shake_amount = maxf(shake_amount, v)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	return m


func _spawn(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	mi.global_position = pos
	return mi


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


func _fade(mi: MeshInstance3D, mat: StandardMaterial3D, to_scale: float, time: float) -> void:
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * to_scale, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, time)
	tw.tween_callback(mi.queue_free)


func flash(pos: Vector3, color := Color.WHITE, size := 1.0) -> void:
	var m := _mat(Color(color.r, color.g, color.b, 0.8))
	_fade(_spawn(_sphere(0.3 * size), m, pos), m, 2.4, 0.18)


# onde o golpe encosta: ver `estalo.gd`
const Estalo = preload("res://scripts/estalo.gd")
func impact(pos: Vector3, heavy := false, along := Vector3.ZERO, cor := Color(0, 0, 0, 0)) -> void:
	var c := cor if cor.a > 0.0 else (Color(0.93, 0.20, 0.09) if heavy else Color(1.0, 0.52, 0.12))
	# um palmo para o lado de quem joga: o estalo não pode nascer escondido atrás do próprio soco
	var cam := get_viewport().get_camera_3d()
	if cam:
		pos += (cam.global_position - pos).limit_length(0.34)
	Estalo.nova(self, pos, along if along != Vector3.ZERO else Vector3.UP * 0.001, c, 1.35 if heavy else 0.80, heavy)
	if heavy and along != Vector3.ZERO:
		ring_facing(pos + along * 0.15, along, Color(0.97, 0.94, 0.84), 1.35)
		ring_facing(pos + along * 0.75, along, c, 0.80)


func bafo(pos: Vector3, para: Vector3) -> void:
	for i in 3:
		var mi := _card(S_DUST, pos + para * 0.03 * i, 0.10 + 0.05 * i, 2.6, 0.9 + 0.2 * i, Color(1, 1, 1, 0.20))
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", pos + para * (0.20 + 0.13 * i) + Vector3(0, 0.05 + 0.05 * i, 0), 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


# fio de luz por onde a lâmina passou: aparece inteiro, afina e some
func fio(pos: Vector3, along: Vector3, color: Color, size := 1.5) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.05, 0.05, size)
	var m := _mat(color.lerp(Color.WHITE, 0.65))
	var mi := _spawn(b, m, pos)
	mi.look_at(pos + along, Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.05, 0.05, 1.5), 0.16).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)


# aro de uma pincelada só, deitado
var aro_m: ArrayMesh
func _aro(pos: Vector3, color: Color, size: float, time: float) -> MeshInstance3D:
	if aro_m == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 48:
			for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
				var a: float = TAU * q[0] / 48.0
				var r: float = 1.0 - 0.17 * q[1]
				st.set_uv(Vector2(q[0] / 48.0, q[1]))
				st.add_vertex(Vector3(cos(a) * r, 0.05 * q[1], sin(a) * r))
		aro_m = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/aro_pincel.gdshader")
	m.set_shader_parameter("cor", Color(color.r, color.g, color.b))
	m.set_shader_parameter("semente", randf())
	var mi := _spawn(aro_m, m, pos)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 0.3
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * size, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_method(func(k: float): m.set_shader_parameter("some", k), 0.0, 1.0, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(mi.queue_free)
	return mi


func ring(pos: Vector3, color: Color, size: float, time := 0.4) -> void:
	_aro(pos, color, size, time)


func dust(pos: Vector3, count: int, spread: float, color := Color(0.72, 0.64, 0.5, 0.55)) -> void:
	# pé na água não levanta poeira: levanta respingo
	var ag = get_parent().get("agua")
	if ag != null and ag.lamina != null and ag.lamina.dentro and color.r > color.b + 0.05 and pos.distance_squared_to(get_parent().player.global_position) < 16.0:
		color = Color(0.90, 0.96, 1.0, color.a)
	# no gelo o que sobe é neve, não terra
	if get_parent().get("world") and get_parent().world.frio > 0.5 and color.r > color.b and color.r < 0.8:
		color = Color(0.95, 0.97, 1.0, color.a)
	# chão molhado não solta pó: solta água
	var mo = get_parent().get("molhado")
	if mo != null and mo.molhou() and color.r > color.b + 0.05 and get_parent().world.frio < 0.5:
		mo.espirra(pos, count, spread)
		return
	for i in count:
		var a := TAU * i / count + randf()
		var dir := Vector3(cos(a), 0, sin(a))
		var mi := _card(S_DUST, pos + dir * 0.4 + Vector3(0, 0.2, 0), randf_range(0.28, 0.6), 2.1, 0.7, color)
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position", pos + dir * spread * randf_range(0.6, 1.2) + Vector3(0, randf_range(0.3, 1.0), 0), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


# cartão que sempre olha para a câmera, desenhado por shader; k vai de 0 a 1 e ele some
const S_STAR = preload("res://shaders/estouro.gdshader")
const S_DUST = preload("res://shaders/poeira.gdshader")
var card_mesh := QuadMesh.new()


func _card(sh: Shader, pos: Vector3, size: float, grow: float, time: float, color: Color) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tint", color)
	if sh == S_DUST:
		m.set_shader_parameter("fumaca", preload("res://sky/fumaca.png"))
	m.set_shader_parameter("seed", randf() * 9.0)
	card_mesh.size = Vector2(2, 2)
	var mi := _spawn(card_mesh, m, pos)
	mi.scale = Vector3.ONE * size
	var tw := mi.create_tween()
	tw.tween_method(func(k: float): m.set_shader_parameter("k", k), 0.0, 1.0, time)
	tw.parallel().tween_property(mi, "scale", Vector3.ONE * size * grow, time).set_ease(Tween.EASE_OUT)
	tw.tween_callback(mi.queue_free)
	return mi


# pedra lascada: quatro formas prontas, nada de cubo
var chips: Array = []
func chip() -> Mesh:
	if chips.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for k in 4:
			var ball := SphereMesh.new()
			ball.radial_segments = 7
			ball.rings = 3
			ball.radius = 0.5
			ball.height = 1.0
			var arr := ball.get_mesh_arrays()
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var moved := {}
			for i in vs.size():
				var key := vs[i].snapped(Vector3.ONE * 0.01)
				if not moved.has(key):
					moved[key] = vs[i] * Vector3(1.0, 0.75, 0.85) * rng.randf_range(0.68, 1.15)
				vs[i] = moved[key]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)
			for i in arr[Mesh.ARRAY_INDEX]:
				st.set_color(Color(0.62, 0.52, 0.41, 0.5))
				st.add_vertex(vs[i])
			st.generate_normals()
			chips.append(st.commit())
	return chips[randi() % chips.size()]


func debris(pos: Vector3, count: int, power: float, spread := 0.8) -> void:
	for i in count:
		if debris_list.size() > 70:
			return
		var s := randf_range(0.09, 0.32)
		var mi := _spawn(chip(), world.prop_mat, pos + Vector3(randf_range(-spread, spread), 0.1, randf_range(-spread, spread)))
		mi.scale = Vector3(s, s * randf_range(0.7, 1.3), s)
		mi.rotation = Vector3(randf(), randf(), randf()) * TAU
		var v := Vector3(randf_range(-0.5, 0.5), randf_range(0.6, 1.2), randf_range(-0.5, 0.5)) * power
		debris_list.append({"n": mi, "v": v, "life": randf_range(1.0, 1.8)})


# lascas de gelo: claras, finas, pulam e somem
func lascas(pos: Vector3, count: int, cor: Color) -> void:
	for i in count:
		var b := PrismMesh.new()
		b.size = Vector3(randf_range(0.05, 0.16), randf_range(0.10, 0.30), 0.025)
		var m := _mat(Color(cor.r, cor.g, cor.b, 0.85))
		var a := randf() * TAU
		var mi := _spawn(b, m, pos + Vector3(cos(a), 0.05, sin(a)) * 0.2)
		mi.rotation = Vector3(randf(), randf(), randf()) * TAU
		var fim := pos + Vector3(cos(a), 0.02, sin(a)) * randf_range(0.7, 2.2)
		var alto := randf_range(0.4, 1.3)
		var tw := mi.create_tween()
		tw.tween_method(func(k: float): mi.global_position = (pos + Vector3(0, 0.05, 0)).lerp(fim, k) + Vector3(0, 4.0 * k * (1.0 - k) * alto, 0), 0.0, 1.0, 0.55)
		tw.parallel().tween_property(mi, "rotation", mi.rotation + Vector3(9, 5, 0) * randf(), 0.55)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.8)
		tw.tween_callback(mi.queue_free)


# chão quebrado: buraco escuro, borda de pedras e rachaduras
func crater(pos: Vector3, size: float) -> void:
	var ground := Vector3(pos.x, world.ground(pos.x, pos.z) + 0.008 + craters.size() * 0.001, pos.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	var edge: Array = []
	for i in n:
		var a := TAU * i / n
		var r := size * randf_range(0.95, 1.35)
		edge.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for i in n:
		for v in [Vector3.ZERO, edge[i], edge[(i + 1) % n]]:
			st.set_color(Color(0.26, 0.20, 0.14, 1.0) if v == Vector3.ZERO else Color(0.52, 0.42, 0.29, 0.0))
			st.add_vertex(v)
	for i in 9:
		var a := TAU * i / 9.0 + randf_range(-0.2, 0.2)
		var from := Vector3(cos(a), 0, sin(a)) * size * 0.7
		var width := 0.06 * size
		for seg in 3:
			a += randf_range(-0.45, 0.45)
			var to := from + Vector3(cos(a), 0, sin(a)) * size * 0.30
			var side := (to - from).cross(Vector3.UP).normalized() * width
			width *= 0.55
			for v in [from - side, from + side, to, from + side, to + side * 0.5, to]:
				st.set_color(Color(0.36, 0.28, 0.19, 0.62))
				st.add_vertex(v + Vector3(0, 0.004, 0))
			from = to
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/crater.gdshader")
	m.set_shader_parameter("chao", world.tex["chao"])
	var mi := _spawn(st.commit(), m, ground)
	mi.quaternion = Quaternion(Vector3.UP, world.normal(pos.x, pos.z))
	for i in 10:
		var a := TAU * i / 10.0 + randf()
		var r := MeshInstance3D.new()
		r.mesh = chip()
		r.material_override = world.prop_mat
		r.scale = Vector3(randf_range(0.35, 0.75), randf_range(0.3, 0.7), randf_range(0.3, 0.5)) * size * 0.55
		r.position = Vector3(cos(a), 0, sin(a)) * size * 0.85
		r.rotation = Vector3(randf_range(-0.6, 0.6), -a + PI * 0.5, randf_range(-0.4, 0.4))
		mi.add_child(r)
	craters.append(mi)
	var tw := mi.create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(mi, "global_position:y", mi.global_position.y - 1.2, 2.5)
	tw.tween_callback(func():
		craters.erase(mi)
		mi.queue_free())
	if craters.size() > 7:
		craters.pop_front().queue_free()


func smash_ground(pos: Vector3, size: float) -> void:
	world.tranco(pos, 0.35 + size * 0.35, 8.0 + size * 6.0)
	var gy: float = world.ground(pos.x, pos.z)
	var g := Vector3(pos.x, gy + 0.1, pos.z)
	if world.no_gelo(pos):
		get_parent().gelo.racha(g, 2.5 + size * 3.0)
		sound("boom", 1.5, -8.0)
		shake(0.2)
		return
	if world.is_water(pos.x, pos.z):
		g.y = 0.1
		dust(g, 14, size * 2.0, Color(0.9, 0.97, 1.0, 0.7))
		ring(g, Color(1, 1, 1, 0.8), size * 3.0)
		sound("boom", 1.6, -6.0)
		return
	crater(g, size)
	debris(g, int(size * 7.0), 5.0 + size, size * 0.6)
	dust(g, 12, size * 2.0)
	ring(g, Color(1, 1, 1, 0.7), size * 2.6)
	sound("crack")
	sound("boom", 1.3, -4.0)
	shake(0.25)


func explosion(pos: Vector3, color: Color, size := 1.0) -> void:
	world.tranco(pos, 0.7 * size, 7.0 + size * 6.0)
	Estalo.nova(self, pos, Vector3.ZERO, color, 1.9 * sqrt(size), size > 0.35)
	ring_facing(pos, (get_viewport().get_camera_3d().global_position - pos) if get_viewport().get_camera_3d() else Vector3.UP, color, 2.6 * size)
	if pos.y - world.ground(pos.x, pos.z) < 2.0 and size > 0.8:
		smash_ground(pos, 1.8 * size)
	sound("boom", 1.0 if size > 0.8 else 1.6)
	shake(0.35 * size)


func _process(delta: float) -> void:
	shake_amount = move_toward(shake_amount, 0.0, delta * 1.3)
	for i in range(debris_list.size() - 1, -1, -1):
		var d: Dictionary = debris_list[i]
		var n: MeshInstance3D = d["n"]
		d["v"].y -= 14.0 * delta
		n.global_position += d["v"] * delta
		n.rotation += Vector3(3, 5, 2) * delta
		var gy: float = world.ground(n.global_position.x, n.global_position.z) + 0.08
		if n.global_position.y < gy and d["v"].y < 0.0:
			n.global_position.y = gy
			d["v"] *= 0.0
		d["life"] -= delta
		if d["life"] <= 0.0:
			n.queue_free()
			debris_list.remove_at(i)


# voz de um lutador, no tom dele
func voice(n: String, tone: float, volume := 0.0) -> void:
	sound(n, tone, volume)


# rastro em arco do golpe
func slash(at: Transform3D, color: Color, size: float, tilt: float, sweep := 2.4) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 17:
		var k := i / 16.0
		var a := (k - 0.5) * sweep - PI * 0.5
		var w := sin(k * PI) * 0.3 * size
		for r in [size, size - w]:
			st.set_color(Color(color.r, color.g, color.b, k * 0.9))
			st.add_vertex(Vector3(cos(a) * r, 0, sin(a) * r))
	var m := _mat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := _spawn(st.commit(), m, at.origin)
	mi.global_transform = at * Transform3D(Basis(Vector3.BACK, tilt), Vector3.ZERO)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.17).set_delay(0.03)
	tw.parallel().tween_property(mi, "scale", Vector3.ONE * 1.18, 0.2)
	tw.tween_callback(mi.queue_free)


# riscos verticais de tinta no sumiço e na chegada
func ink(pos: Vector3, color: Color) -> void:
	for i in 14:
		var b := BoxMesh.new()
		b.size = Vector3(0.025, randf_range(0.5, 1.5), 0.025)
		var m := _mat(color if i % 3 == 0 else Color(0.04, 0.03, 0.08, 0.95))
		var a := randf() * TAU
		var mi := _spawn(b, m, pos + Vector3(cos(a) * randf_range(0.1, 0.55), randf_range(0.3, 1.8), sin(a) * randf_range(0.1, 0.55)))
		var tw := mi.create_tween()
		tw.tween_property(mi, "global_position:y", mi.global_position.y + randf_range(-0.7, 0.9), 0.2)
		tw.parallel().tween_property(mi, "scale", Vector3(0.2, 1.5, 0.2), 0.2)
		tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.2)
		tw.tween_callback(mi.queue_free)


# cópia congelada do lutador que some: rastro de velocidade
# pingo que se solta de quem nada no ar e cai com o peso dele
func gota_solta(pos: Vector3, vel: Vector3, cor: Color) -> void:
	var s := SphereMesh.new()
	s.radius = 0.028
	s.height = 0.075
	s.radial_segments = 6
	s.rings = 3
	var m := _mat(Color(cor.r, cor.g, cor.b, 0.85))
	var mi := _spawn(s, m, pos)
	var v := vel + Vector3(randf_range(-1.5, 1.5), randf_range(0.0, 1.6), randf_range(-1.5, 1.5))
	var tw := mi.create_tween()
	tw.tween_method(func(k: float): mi.global_position = pos + v * k + Vector3(0, -4.9 * k * k, 0), 0.0, 1.1, 1.1)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.4).set_delay(0.7)
	tw.tween_callback(mi.queue_free)


func ghost(f, color: Color, time := 0.28) -> void:
	var m := _mat(Color(color.r, color.g, color.b, 0.5))
	var copy: Node3D = f.BODY.instantiate()
	add_child(copy)
	copy.global_transform = f.model.global_transform
	var sk: Skeleton3D = copy.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		sk.set_bone_pose(i, f.skeleton.get_bone_pose(i))
	for mi in copy.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := copy.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, time)
	tw.tween_callback(copy.queue_free)


# ---------- carga de ki: pedras em órbita, raios e faíscas ----------
var rocks: Array = []
var bolt := MeshInstance3D.new()
var bolt_mat: StandardMaterial3D
var sparks: CPUParticles3D
var bolt_t := 0.0


# golpe de quem está transformado: raio no contato, chão rachando nos pesados
func fury(at: Vector3, color: Color, form: int, last: bool, floor_hit: bool, feet: Vector3) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	mi.mesh = im
	var m := _mat(Color.WHITE)
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)
	mi.global_position = at
	for i in (3 if not last else 6) + form:
		var d := Vector3(randf() - 0.5, randf() - 0.35, randf() - 0.5).normalized()
		main_bolt(im, d * 0.12, d * randf_range(0.8, 1.3 + 0.45 * form), 0.018 + 0.006 * form, color, cam)
	var tw := mi.create_tween()
	tw.tween_interval(0.05)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.10)
	tw.tween_callback(mi.queue_free)
	shake(0.10 + 0.08 * form + (0.25 if last else 0.0))
	if last:
		sound("zap", 0.9, -3.0)
		ring(at, color, 3.0 + form, 0.3)
		if floor_hit:
			smash_ground(feet, 1.1 + 0.5 * form)
			debris(feet, 4, 5.0, 1.4)
	elif randf() < 0.4:
		sound("zap", 1.3, -10.0)


func main_bolt(im: ImmediateMesh, a: Vector3, b: Vector3, w: float, color: Color, cam: Camera3D) -> void:
	get_parent().player._bolt(im, a, b, w, color, cam)


func _setup_charge() -> void:
	bolt.mesh = ImmediateMesh.new()
	bolt_mat = _mat(Color.WHITE)
	bolt_mat.vertex_color_use_as_albedo = true
	bolt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bolt.material_override = bolt_mat
	add_child(bolt)
	sparks = CPUParticles3D.new()
	sparks.amount = 46
	sparks.lifetime = 1.0
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 1.5
	sparks.direction = Vector3.UP
	sparks.spread = 12.0
	sparks.gravity = Vector3(0, 3, 0)
	sparks.initial_velocity_min = 1.5
	sparks.initial_velocity_max = 5.0
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 1.2
	var q := BoxMesh.new()
	q.size = Vector3(0.05, 0.05, 0.05)
	var sm := _mat(Color.WHITE)       # a cor vai no material: a de cada cópia chega estragada em alguns celulares
	q.material = sm
	sparks.mesh = q
	sparks.emitting = false
	add_child(sparks)


# chamado a cada quadro por quem carrega; força de 0 a 1
func charging(pos: Vector3, power: float, color: Color, delta: float) -> void:
	if sparks == null:
		_setup_charge()
	sparks.global_position = pos + Vector3(0, 0.6, 0)
	((sparks.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = color.lightened(0.5)
	sparks.emitting = power > 0.0
	if power <= 0.0:
		(bolt.mesh as ImmediateMesh).clear_surfaces()
		if not rocks.is_empty():
			# solta: as pedras caem espalhadas
			for r in rocks:
				var n: MeshInstance3D = r["n"]
				debris_list.append({"n": n, "v": (n.global_position - pos).normalized() * 4.0 + Vector3(0, 2, 0), "life": 1.4})
			rocks.clear()
		return
	var g: float = world.ground(pos.x, pos.z)
	if rocks.size() < int(3 + power * 4.0) and randf() < delta * 16.0 and pos.y - g < 6.0:
		var s := randf_range(0.07, 0.19) * (0.7 + power * 0.6)
		var a := randf() * TAU
		var r := randf_range(1.3, 3.4)
		rocks.append({"n": _spawn(chip(), world.prop_mat, Vector3(pos.x + cos(a) * r, g, pos.z + sin(a) * r)), "a": a, "r": r, "h": randf_range(0.5, 3.4), "y": 0.0, "s": randf_range(0.4, 1.3)})
		rocks[-1]["n"].scale = Vector3(s, s * randf_range(0.7, 1.3), s * randf_range(0.7, 1.2))
	for r in rocks:
		r["a"] += delta * r["s"] * (0.6 + power)
		r["y"] = lerpf(r["y"], r["h"], 1.0 - exp(-1.6 * delta))
		var n: MeshInstance3D = r["n"]
		n.global_position = Vector3(pos.x + cos(r["a"]) * r["r"], maxf(g, pos.y - 1.0) + r["y"] + sin(r["a"] * 5.0) * 0.08, pos.z + sin(r["a"]) * r["r"])
		n.rotation += Vector3(1.3, 0.9, 0.7) * delta * r["s"]
	bolt_t -= delta
	if bolt_t <= 0.0:
		bolt_t = 0.055
		var im: ImmediateMesh = bolt.mesh
		im.clear_surfaces()
		if randf() < 0.35 + power * 0.55:
			bolt.global_position = pos
			for i in randi_range(1, 1 + int(power * 3.0)):
				_arc(im, color)
			if randf() < 0.16:
				sound("zap", 1.0, -9.0)


func _arc(im: ImmediateMesh, color: Color) -> void:
	var cam := get_viewport().get_camera_3d()
	var side: Vector3 = cam.global_transform.basis.x if cam else Vector3.RIGHT
	var a := randf() * TAU
	var from := Vector3(cos(a) * 0.4, randf_range(0.2, 1.9), sin(a) * 0.4)
	var b := a + randf_range(-1.6, 1.6)
	var to := Vector3(cos(b) * randf_range(0.9, 2.1), randf_range(0.0, 2.7), sin(b) * randf_range(0.9, 2.1))
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 9:
		var k := i / 8.0
		var p := from.lerp(to, k)
		if i > 0 and i < 8:
			p += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.45
		var w := 0.03 * (1.0 - absf(k - 0.4))
		im.surface_set_color(color.lightened(0.75))
		im.surface_add_vertex(p - side * w)
		im.surface_set_color(color.lightened(0.75))
		im.surface_add_vertex(p + side * w)
	im.surface_end()


func ring_facing(pos: Vector3, dir: Vector3, color: Color, size: float) -> void:
	var mi := _aro(pos, color, size, 0.50)
	mi.quaternion = Quaternion(Vector3.UP, dir.normalized()) if dir.normalized().dot(Vector3.UP) > -0.99 else Quaternion.IDENTITY
	mi.scale = Vector3.ONE * 0.3


# risco de vento que fica parado no ar enquanto o jogador passa
func streak(pos: Vector3, vel: Vector3) -> void:
	var d := vel.normalized()
	var side := d.cross(Vector3.UP).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
	var a := randf() * TAU
	var r := randf_range(3.4, 8.0)
	var b := BoxMesh.new()
	b.size = Vector3(0.025, 0.025, randf_range(4.0, 11.0))
	var m := _mat(Color(1, 1, 1, 0.4))
	var mi := _spawn(b, m, pos + vel * randf_range(0.08, 0.22) + side * cos(a) * r + side.cross(d) * sin(a) * r)
	mi.look_at(mi.global_position + d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.32)
	tw.tween_callback(mi.queue_free)


func clear_ground() -> void:
	for c in craters:
		if is_instance_valid(c):
			c.queue_free()
	craters.clear()
