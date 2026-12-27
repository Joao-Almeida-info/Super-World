extends Node3D
# O espaço entre os planetas: sobe voando, atravessa e desce em outro. Sem menu e sem tela preta.
const Planets = preload("res://scripts/planets.gd")
const GATE := 1450.0            # altura em que a atmosfera acaba
const AT := [Vector3(7200, 0, 2400), Vector3(-3600, 900, 9800), Vector3(-13500, -1200, -2600), Vector3(5600, 1900, -15000), Vector3(18200, -800, -9800)]
const SIZE := [950.0, 720.0, 820.0, 1050.0, 1250.0]
const ROCKS := 300
const RING_R := 86.0
# o que dá para achar: nome, onde, tipo, comentário
const FINDS := [
	["A baleia", Vector3.ZERO, "baleia", "Ela canta. Você não entende, mas concorda."],
	["Padaria do Brann, filial 2", Vector3(1800, 700, 6800), "padaria", "Fechada. 'Volto já.' O papel tem onze anos."],
	["Nave sem dono", Vector3(-8200, 300, 4200), "nave", "Tem um sanduíche mordido no painel. Ainda tá quente."],
	["Outdoor do Vorath", Vector3(12600, 500, -3200), "outdoor", "'Nunca perdi.' Alguém riscou o 'Nunca'."],
	["Planetinha do Seu Nilo", Vector3(-6800, 1500, -9400), "mini", "Ele mora ali. Acena de volta. Pede para não bater o pé."],
	["Caixa postal", Vector3(9800, 1600, 8600), "caixa", "Uma carta para 'Ocupante'. É cobrança."],
	["Meia perdida", Vector3(-1500, -900, -6900), "meia", "Então é para cá que elas vêm."],
	["Planetinha das Cebolinhas", Vector3(3800, -1400, 13200), "horta", "A Ione jurou que comprava na feira."],
	["Nave do Tavo (peças)", Vector3(-11200, 800, 6600), "nave", "Ele disse que vendeu. Disse que nunca teve. Disse 'que nave?'."],
	["Satélite curioso", Vector3(15200, 1700, 3000), "satelite", "Ele vira para te olhar. Você também não gosta quando fazem isso."],
	["Planetinha gelado", Vector3(-17200, -400, 2800), "gelo", "Um boneco de neve com luvas de boxe. Ele venceu."],
	["Placa de contramão", Vector3(600, 1900, -9800), "placa", "Você estava na contramão o tempo todo."],
	["Boia de salva-vidas", Vector3(11500, -1700, -16200), "boia", "Para quem?"],
	["Planetinha musical", Vector3(-9600, 2100, -14800), "mini", "Se encostar o ouvido, toca a música do menu."],
	["Nave dos Cobradores", Vector3(20800, 400, -3600), "nave", "Vazia. Todo mundo no horário de almoço."],
	["Pedra com o seu rosto", Vector3(-2600, 2600, 3100), "rosto", "Coincidência. Provavelmente."],
]
# corridas: ponto de partida e de chegada (o caminho serpenteia)
const RACES := [[0, 1], [1, 2], [3, 4]]
var main
var on := false
var home := 0
var built := false
var light := DirectionalLight3D.new()
var neb: MeshInstance3D
var stars: MultiMeshInstance3D
var globes: Array = []
var tags: Array = []
var belt: MultiMeshInstance3D
var rocks: Array = []        # [posição, raio, giro, volta em]
var things: Array = []
var rings: Array = []        # por corrida: lista de [nó, centro, normal]
var race := -1
var race_i := 0
var race_t := 0.0
var chain := 0
var chain_t := 0.0
var boost := 0.0
var hush := 0.0
var k_air := 0.0
var hint := false
var calm_now := 0.0
var hi := 0.0
var apron: MeshInstance3D
var last_p := Vector3.ZERO
var t := 0.0


func _ready() -> void:
	visible = false


# ---------- montagem: só na primeira vez que alguém sobe ----------
func _mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.disable_fog = true
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _ball(p: Node3D, r: Vector3, at: Vector3, c: Color, glow := false, seg := 14) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	var n := MeshInstance3D.new()
	n.mesh = s
	n.material_override = _mat(c, glow)
	n.scale = r
	n.position = at
	p.add_child(n)
	return n


func _box(p: Node3D, s: Vector3, at: Vector3, c: Color, turn := Vector3.ZERO, glow := false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	var n := MeshInstance3D.new()
	n.mesh = b
	n.material_override = _mat(c, glow)
	n.position = at
	n.rotation = turn
	p.add_child(n)
	return n


func _sign(p: Node3D, s: String, at: Vector3, px: float, c := Color(0.12, 0.10, 0.14), both := true) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 96
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.double_sided = both
	l.position = at
	p.add_child(l)
	return l


func _tag(s: String, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 40
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.no_depth_test = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = c
	l.outline_size = 14
	l.outline_modulate = Color(0.02, 0.03, 0.08, 0.9)
	l.render_priority = 5
	add_child(l)
	return l


func build() -> void:
	built = true
	light.rotation_degrees = Vector3(-24, 40, 0)
	light.light_color = Color(1.0, 0.95, 0.86)
	light.light_energy = 1.0
	add_child(light)
	var s := SphereMesh.new()
	s.radius = 39000.0
	s.height = 78000.0
	s.radial_segments = 48
	s.rings = 28
	neb = MeshInstance3D.new()
	neb.mesh = s
	var nm := ShaderMaterial.new()
	nm.shader = load("res://shaders/nebulosa.gdshader")
	nm.render_priority = -100
	neb.material_override = nm
	neb.extra_cull_margin = 16384.0
	add_child(neb)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var b := SphereMesh.new()
	b.radius = 1.0
	b.height = 2.0
	b.radial_segments = 4
	b.rings = 2
	mm.mesh = b
	mm.instance_count = 520
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 520:
		var d := Vector3(rng.randfn(), rng.randfn() * (0.35 if i % 2 == 0 else 1.0), rng.randfn()).normalized()
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(18, 58) * (2.0 if i % 40 == 0 else 1.0)), d * 34000.0))
		mm.set_instance_color(i, [Color(1, 1, 1), Color(0.75, 0.88, 1.0), Color(1.0, 0.88, 0.7), Color(1.0, 0.75, 0.75)][rng.randi() % 4])
	stars = MultiMeshInstance3D.new()
	stars.multimesh = mm
	var sm := _mat(Color.WHITE, true)
	sm.vertex_color_use_as_albedo = true
	stars.material_override = sm
	stars.extra_cull_margin = 16384.0
	add_child(stars)
	# o sol
	_ball(self, Vector3.ONE * 1500.0, Vector3.ZERO, Color(1.0, 0.93, 0.62), true, 28)
	var halo := _ball(self, Vector3.ONE * 1950.0, Vector3.ZERO, Color(1.0, 0.70, 0.25, 0.28), true, 28)
	(halo.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# os planetas
	for i in 5:
		var d: Dictionary = Planets.LIST[i]
		var g := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = SIZE[i]
		gm.height = SIZE[i] * 2.0
		gm.radial_segments = 40
		gm.rings = 22
		g.mesh = gm
		var pm := ShaderMaterial.new()
		pm.shader = load("res://shaders/planeta.gdshader")
		pm.set_shader_parameter("base", d["low"])
		pm.set_shader_parameter("seed", d["seed"])
		g.material_override = pm
		g.position = AT[i]
		add_child(g)
		globes.append(g)
		if i in [2, 4]:
			var tm := TorusMesh.new()
			tm.inner_radius = SIZE[i] * 1.45
			tm.outer_radius = SIZE[i] * 1.95
			tm.rings = 48
			tm.ring_segments = 3
			var tn := MeshInstance3D.new()
			tn.mesh = tm
			tn.scale.y = 0.02
			tn.rotation = Vector3(0.35, 0, 0.2)
			tn.material_override = _mat(Color(d["alt"]).lightened(0.25), true)
			g.add_child(tn)
		tags.append(_tag(d["name"], Color(0.75, 0.93, 1.0)))
	# cinturão de asteroides
	var rm := SurfaceTool.new()
	rm.begin(Mesh.PRIMITIVE_TRIANGLES)
	main.world._boulder(rm, Vector3.ZERO, Vector3.ONE, Color(0.62, 0.54, 0.50), 3)
	var bm := MultiMesh.new()
	bm.transform_format = MultiMesh.TRANSFORM_3D
	bm.mesh = rm.commit()
	bm.instance_count = ROCKS
	belt = MultiMeshInstance3D.new()
	belt.multimesh = bm
	var bmat := _mat(Color.WHITE)
	bmat.vertex_color_use_as_albedo = true
	belt.material_override = bmat
	belt.extra_cull_margin = 16384.0
	add_child(belt)
	rng.seed = 12
	for i in ROCKS:
		var a := rng.randf() * TAU
		# metade no anel, metade em volta das rotas entre os planetas
		var p := Vector3(cos(a) * 10800.0, 0, sin(a) * 10800.0) + Vector3(rng.randfn() * 700.0, rng.randfn() * 260.0, rng.randfn() * 700.0)
		if i % 2 == 0:
			var u: Vector3 = AT[rng.randi() % 5]
			var v: Vector3 = AT[rng.randi() % 5]
			p = u.lerp(v, rng.randf_range(0.2, 0.8)) + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 260.0
			if p.length() < 2600.0:
				p = p.normalized() * 2900.0
		rocks.append([p, rng.randf_range(9.0, 34.0), Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU), 0.0])
		_rock(i)
	for i in FINDS.size():
		things.append(_thing(i))
	for i in RACES.size():
		rings.append(_course(i))


func _rock(i: int) -> void:
	var r: Array = rocks[i]
	belt.multimesh.set_instance_transform(i, Transform3D((r[2] as Basis).scaled(Vector3.ONE * (0.001 if r[3] > 0.0 else r[1])), r[0]))


func _thing(i: int) -> Node3D:
	var f: Array = FINDS[i]
	var n := Node3D.new()
	add_child(n)
	n.position = f[1]
	n.set_meta("r", 95.0)
	match f[2]:
		"baleia":
			n.set_meta("r", 330.0)
			var skin := Color(0.24, 0.36, 0.62)
			_ball(n, Vector3(70, 62, 170), Vector3.ZERO, skin, false, 20)
			_ball(n, Vector3(60, 46, 140), Vector3(0, -24, -16), Color(0.82, 0.86, 0.95), false, 18)
			for sd in [-1.0, 1.0]:
				_ball(n, Vector3(7, 7, 7), Vector3(57 * sd, 2, -98), Color(0.04, 0.04, 0.08))
				_ball(n, Vector3(2.4, 2.4, 2.4), Vector3(61.5 * sd, 5, -101), Color.WHITE, true)
				var fin := Node3D.new()
				n.add_child(fin)
				fin.position = Vector3(58 * sd, -26, -30)
				_ball(fin, Vector3(52, 5, 22), Vector3(40 * sd, 0, 12), skin.darkened(0.12))
				fin.name = "fin%d" % int(sd)
			var tail := Node3D.new()
			tail.name = "tail"
			n.add_child(tail)
			tail.position = Vector3(0, 6, 140)
			_ball(tail, Vector3(26, 22, 70), Vector3(0, 0, 40), skin)
			for sd in [-1.0, 1.0]:
				_ball(tail, Vector3(42, 5, 20), Vector3(34 * sd, 4, 112), skin.darkened(0.1)).rotation.y = -0.45 * sd
			for q in 9:
				_ball(n, Vector3(4, 2, 4), Vector3(sin(q * 2.3) * 34, 58 - absf(sin(q * 2.3)) * 9, -80 + q * 20), Color(0.55, 0.85, 1.0), true, 8)
		"padaria":
			_ball(n, Vector3(44, 30, 44), Vector3(0, -34, 0), Color(0.62, 0.50, 0.40))
			_box(n, Vector3(34, 20, 26), Vector3(0, 4, 0), Color(0.90, 0.72, 0.48))
			_box(n, Vector3(38, 3, 30), Vector3(0, 15, 0), Color(0.72, 0.24, 0.18))
			for q in 5:
				_box(n, Vector3(6.8, 1.0, 9), Vector3(-13.6 + q * 6.8, 9.5, 16.5), Color(0.85, 0.2, 0.18) if q % 2 == 0 else Color(0.96, 0.93, 0.86), Vector3(0.35, 0, 0))
			_sign(n, "PADARIA DO BRANN\nfilial 2", Vector3(0, 21, 2), 0.05, Color(1.0, 0.86, 0.45))
			_sign(n, "volto já", Vector3(0, 0, 13.4), 0.03)
		"nave":
			var c := Color.from_hsv(fmod(i * 0.31, 1.0), 0.45, 0.72)
			_ball(n, Vector3(20, 14, 46), Vector3.ZERO, c)
			_ball(n, Vector3(11, 9, 14), Vector3(0, 11, -20), Color(0.45, 0.80, 0.95))
			for sd in [-1.0, 1.0]:
				_box(n, Vector3(44, 2.4, 18), Vector3(27 * sd, -2, 14), c.darkened(0.25), Vector3(0, -0.4 * sd, 0.12 * sd))
				_ball(n, Vector3(6, 6, 12), Vector3(14 * sd, 0, 42), Color(0.2, 0.2, 0.26))
			n.rotation = Vector3(0.3, i * 1.3, 0.25)
		"outdoor":
			_box(n, Vector3(120, 56, 3), Vector3(0, 30, 0), Color(0.36, 0.20, 0.48))
			_box(n, Vector3(126, 62, 2), Vector3(0, 30, -1), Color(0.95, 0.75, 0.30))
			for x in [-36.0, 36.0]:
				_box(n, Vector3(4, 60, 4), Vector3(x, -28, 0), Color(0.3, 0.3, 0.36))
			_sign(n, "VORATH\nNUNCA PERDI", Vector3(0, 32, 2.2), 0.16, Color(1.0, 0.92, 0.7), false)
			_box(n, Vector3(66, 3, 0.6), Vector3(-19, 21, 2.6), Color(0.9, 0.15, 0.15), Vector3(0, 0, 0.08))
			n.look_at_from_position(n.position, n.position * 2.0, Vector3.UP)
		"mini", "horta", "gelo":
			var c2: Color = {"mini": Color(0.46, 0.76, 0.36), "horta": Color(0.42, 0.62, 0.30), "gelo": Color(0.88, 0.95, 1.0)}[f[2]]
			n.set_meta("r", 120.0)
			_ball(n, Vector3.ONE * 52.0, Vector3.ZERO, c2, false, 22)
			if f[2] == "horta":
				for q in 34:
					var d := Vector3(sin(q * 2.4), cos(q * 1.7) * 0.8 + 0.3, cos(q * 2.4)).normalized()
					var h := _box(n, Vector3(1.0, 11, 1.0), d * 56.0, Color(0.30, 0.80, 0.28))
					h.quaternion = Quaternion(Vector3.UP, d)
			elif f[2] == "gelo":
				_ball(n, Vector3.ONE * 9.0, Vector3(0, 58, 0), Color.WHITE)
				_ball(n, Vector3.ONE * 6.6, Vector3(0, 71, 0), Color.WHITE)
				_ball(n, Vector3.ONE * 4.8, Vector3(0, 81, 0), Color.WHITE)
				for sd in [-1.0, 1.0]:
					_ball(n, Vector3.ONE * 3.4, Vector3(11 * sd, 76, 5), Color(0.9, 0.15, 0.15))
				_box(n, Vector3(1, 1, 5), Vector3(0, 81, 6), Color(1.0, 0.55, 0.15))
			else:
				_box(n, Vector3(15, 11, 13), Vector3(0, 57, 0), Color(0.92, 0.84, 0.68))
				_box(n, Vector3(19, 3, 17), Vector3(0, 64, 0), Color(0.75, 0.25, 0.2), Vector3(0, 0, 0.1))
				_box(n, Vector3(2, 14, 2), Vector3(24, 52, 8), Color(0.4, 0.26, 0.16), Vector3(0, 0, -0.4))
				_ball(n, Vector3.ONE * 8.0, Vector3(29, 62, 8), Color(0.95, 0.55, 0.7))
		"caixa":
			_box(n, Vector3(3, 34, 3), Vector3(0, -14, 0), Color(0.45, 0.30, 0.20))
			_box(n, Vector3(14, 12, 24), Vector3(0, 8, 0), Color(0.20, 0.45, 0.85))
			_box(n, Vector3(1, 9, 2), Vector3(8, 16, 4), Color(0.95, 0.2, 0.2))
		"meia":
			_box(n, Vector3(13, 38, 10), Vector3(0, 10, 0), Color(0.95, 0.95, 0.95), Vector3(0, 0, 0.2))
			_box(n, Vector3(13, 12, 26), Vector3(3, -11, 9), Color(0.95, 0.95, 0.95), Vector3(0, 0, 0.2))
			for q in 3:
				_box(n, Vector3(13.6, 3, 10.6), Vector3(-1.2 - q * 1.2, 16 + q * 5.6, 0), Color(0.9, 0.2, 0.25), Vector3(0, 0, 0.2))
		"satelite":
			_box(n, Vector3(14, 14, 20), Vector3.ZERO, Color(0.75, 0.75, 0.82))
			for sd in [-1.0, 1.0]:
				_box(n, Vector3(44, 1, 16), Vector3(30 * sd, 0, 0), Color(0.14, 0.26, 0.62))
			_ball(n, Vector3.ONE * 6.0, Vector3(0, 0, -12), Color(0.08, 0.08, 0.12))
			_ball(n, Vector3.ONE * 2.2, Vector3(1.6, 1.6, -17), Color(1, 1, 1), true)
			n.set_meta("stare", true)
		"placa":
			_box(n, Vector3(3, 60, 3), Vector3(0, -26, 0), Color(0.6, 0.6, 0.65))
			_ball(n, Vector3(22, 22, 2), Vector3(0, 20, 0), Color(0.90, 0.14, 0.14), false, 20)
			_box(n, Vector3(30, 7, 5), Vector3(0, 20, 0), Color.WHITE)
		"boia":
			var tm := TorusMesh.new()
			tm.inner_radius = 14.0
			tm.outer_radius = 28.0
			tm.rings = 20
			tm.ring_segments = 10
			var tn := MeshInstance3D.new()
			tn.mesh = tm
			tn.material_override = _mat(Color(1.0, 0.42, 0.18))
			n.add_child(tn)
			n.rotation.x = 0.9
		"rosto":
			_ball(n, Vector3(34, 42, 36), Vector3.ZERO, Color(0.60, 0.55, 0.52), false, 12)
			for sd in [-1.0, 1.0]:
				_ball(n, Vector3(7, 5, 4), Vector3(13 * sd, 8, 31), Color(0.15, 0.13, 0.14))
				_box(n, Vector3(15, 3.4, 5), Vector3(13 * sd, 17, 31), Color(0.42, 0.37, 0.35), Vector3(0, 0, 0.25 * sd))
			_box(n, Vector3(18, 3, 4), Vector3(0, -17, 31), Color(0.15, 0.13, 0.14))
	return n


# pontos de uma corrida: curva entre dois planetas, com voltas
func _course(i: int) -> Array:
	var a: Vector3 = AT[RACES[i][0]]
	var b: Vector3 = AT[RACES[i][1]]
	var d := (b - a).normalized()
	a += d * SIZE[RACES[i][0]] * 2.4
	b -= d * SIZE[RACES[i][1]] * 2.4
	var side := d.cross(Vector3.UP).normalized()
	var up := side.cross(d)
	var mid := (a + b) * 0.5
	# não passar por dentro do sol
	var push := mid.normalized() * maxf(0.0, 4200.0 - mid.length()) if mid.length() > 1.0 else Vector3.UP * 4200.0
	var pts: Array = []
	for k in 15:
		var u := k / 14.0
		pts.append(a.lerp(b, u) + push * sin(u * PI) + side * sin(u * TAU) * 520.0 + up * sin(u * TAU * 1.5 + 1.0) * 300.0)
	var out: Array = []
	var tm := TorusMesh.new()
	tm.inner_radius = RING_R - 5.0
	tm.outer_radius = RING_R + 5.0
	tm.rings = 28
	tm.ring_segments = 5
	for k in 15:
		var nrm: Vector3 = ((pts[mini(k + 1, 14)] as Vector3) - pts[maxi(k - 1, 0)]).normalized()
		var n := MeshInstance3D.new()
		n.mesh = tm
		n.material_override = _mat(Color(1.0, 0.80, 0.25) if k > 0 else Color(0.45, 1.0, 0.6), true)
		add_child(n)
		n.position = pts[k]
		n.quaternion = Quaternion(Vector3.UP, nrm)
		out.append([n, pts[k], nrm])
	return out


# ---------- subir e descer ----------
# quanto do céu já virou espaço (0 no chão, 1 lá em cima)
func air(delta: float) -> void:
	var pl = main.player
	var h: float = pl.altitude() if pl.flying or pl.falling else 0.0
	k_air = lerpf(k_air, smoothstep(700.0, GATE * 0.98, h), 1.0 - exp(-3.0 * delta))
	var w = main.world
	if k_air > 0.004:
		var black := Color(0.015, 0.018, 0.05)
		w.sky_mat.sky_top_color = w.sky_mat.sky_top_color.lerp(black, minf(1.0, k_air * 1.25))
		w.sky_mat.sky_horizon_color = w.sky_mat.sky_horizon_color.lerp(Color(0.24, 0.42, 0.82), k_air * 0.8)
		w.sky_mat.ground_horizon_color = w.sky_mat.sky_horizon_color
		var cv: Color = w.sky_mat.sky_cover_modulate
		w.sky_mat.sky_cover_modulate = Color(cv.r, cv.g, cv.b, cv.a * (1.0 - smoothstep(0.0, 0.45, maxf(k_air, smoothstep(520.0, 900.0, h) * 0.45))))
	# de cima, a bruma cobre a beirada do mapa e o grão do chão sossega
	w.env.fog_density = lerpf(w.env.fog_density, 0.00068, k_air)
	w.env.fog_height_density *= 1.0 - k_air
	if k_air > 0.02:
		w.env.fog_light_color = w.sky_mat.sky_horizon_color
	hi = lerpf(hi, h, 1.0 - exp(-3.0 * delta))
	var calm := smoothstep(70.0, 420.0, hi)
	if absf(calm - calm_now) > 0.01:
		calm_now = calm
		for m in [w.ground_mat, w.liso_mat, w.far_mat, w.mid_mat, w.sea_mat]:
			m.set_shader_parameter("calm", calm)
	# saia enorme de bruma: o mapa nunca mostra a beirada
	if apron == null:
		apron = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(110000, 110000)
		apron.mesh = pm
		var am := StandardMaterial3D.new()
		am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		am.albedo_color = Color(0.3, 0.4, 0.6)
		apron.material_override = am
		main.add_child(apron)
	apron.visible = k_air > 0.01
	if apron.visible:
		apron.global_position = Vector3(pl.global_position.x, -18.0, pl.global_position.z)
	main.camera.far = lerpf(15000.0, 50000.0, minf(1.0, k_air * 4.0))
	if h > 700.0 and not hint:
		hint = true
		main._msg("Continue subindo para sair do planeta", 3.0)
	if h > GATE and pl.flying and not main.talking and not main.testing and not is_instance_valid(main.enemy):
		enter()


var going := false

func enter() -> void:
	if on or going:
		return
	going = true
	home = main.world.planet
	var pl = main.player
	await main.veil(Color(0.85, 0.94, 1.0), 0.28)
	going = false
	if not main.started:
		main.lift()
		return
	on = true
	if not built:
		build()
	main._remove_enemy()
	main.fight = {}
	main.places.clear()
	visible = true
	global_position = Vector3.ZERO
	if apron:
		apron.visible = false
	main.world.visible = false
	main.world.empty = true
	main.world.env.background_mode = Environment.BG_COLOR
	main.world.env.background_color = Color(0.012, 0.015, 0.045)
	main.world.env.fog_enabled = false
	main.camera.far = 42000.0
	main.camera.near = 0.25
	var out: Vector3 = (AT[home] as Vector3).normalized()
	pl.global_position = AT[home] + (out.cross(Vector3.UP).normalized() * 0.8 + Vector3.UP).normalized() * SIZE[home] * 1.75
	var ahead: Vector3 = (AT[(home + 1) % 5] - pl.global_position).normalized()
	pl.velocity = ahead * 120.0
	pl.flying = true
	pl.falling = false
	pl.face(Vector3(ahead.x, 0, ahead.z))
	main.look_along(ahead)
	last_p = pl.global_position
	chain = 0
	race = -1
	hush = 0.0
	main.minimap.visible = false
	main.lift()
	main._msg("O ESPAÇO\nVoe até outro planeta. Segure para a frente para acelerar.", 5.0)


# volta para dentro de um planeta (ou fecha tudo, se o jogo foi para o menu)
func leave(i := -1) -> void:
	if not on:
		return
	on = false
	race = -1
	visible = false
	k_air = 0.0
	main.world.visible = true
	main.world.empty = false
	main.world.env.background_mode = Environment.BG_SKY
	main.world.env.fog_enabled = true
	main.camera.far = 15000.0
	main.camera.near = 0.1
	main.minimap.visible = true
	main.player.velocity = Vector3.ZERO


func land(i: int) -> void:
	remove_from_group("anda")
	await main.veil(Color(1.0, 0.72, 0.42), 0.22)
	leave(i)
	var pl = main.player
	main.change_planet(i)
	pl.flying = true
	pl.falling = false
	pl.global_position.y += GATE * 0.78
	k_air = smoothstep(320.0, GATE * 0.92, GATE * 0.78)
	var f: Vector3 = -pl.global_transform.basis.z
	pl.velocity = f * 60.0 - Vector3(0, 55.0, 0)
	pl.turbo = 0.7
	main.look_along((f - Vector3(0, 0.55, 0)).normalized())
	main.fx.sound("sonic", 0.7, 2.0)
	main.fx.shake(0.7)
	main.lift()
	main._msg(Planets.LIST[i]["name"].to_upper(), 3.0)
	add_to_group("anda")


# ---------- lá em cima ----------
func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	if not on or not visible:
		return
	t += delta
	var pl = main.player
	var p: Vector3 = pl.global_position
	var cam: Vector3 = main.camera.global_position
	stars.global_position = cam
	neb.global_position = cam
	boost = maxf(0.0, boost - delta)
	hush = maxf(0.0, hush - delta)
	# placas dos planetas
	for i in 5:
		var d: float = p.distance_to(AT[i])
		globes[i].rotation.y += delta * 0.01
		var l: Label3D = tags[i]
		l.global_position = cam + ((AT[i] as Vector3) + Vector3(0, SIZE[i] * 1.25, 0) - cam).normalized() * minf(900.0, d)
		l.text = "%s\n%.1f mil km" % [Planets.LIST[i]["name"], d / 1000.0]
		l.modulate.a = 0.95 if d > SIZE[i] * 2.0 else 0.0
		if d < SIZE[i] * 1.22 and hush <= 0.0 and not main.talking:
			land(i)
			return
	# o sol queima: empurra de volta
	if p.length() < 2050.0:
		pl.velocity = p.normalized() * 500.0
		main._msg("Quente. QUENTE!", 1.5)
		main.fx.shake(0.3)
	_whale(delta)
	_smash(p, delta)
	_find(p)
	_race(p, delta)
	last_p = p


func _whale(delta: float) -> void:
	var w: Node3D = things[0]
	var a := t * 0.018 + 2.0
	w.position = Vector3(cos(a) * 9200.0, 700.0 + sin(t * 0.13) * 160.0, sin(a) * 9200.0)
	w.rotation = Vector3(sin(t * 0.13 + 1.2) * 0.12, -a + PI, sin(t * 0.21) * 0.06)
	w.get_node("tail").rotation.x = sin(t * 0.9) * 0.32
	w.get_node("fin1").rotation.z = sin(t * 0.9 + 0.8) * 0.35
	w.get_node("fin-1").rotation.z = -sin(t * 0.9 + 0.8) * 0.35
	for n in things:
		if n.has_meta("stare"):
			n.look_at(main.player.global_position, Vector3.UP)
		elif n != w:
			n.rotate_y(delta * 0.05)


# atravessar asteroide em alta velocidade: estoura, dá embalo e soma na sequência
func _smash(p: Vector3, delta: float) -> void:
	chain_t -= delta
	if chain_t <= 0.0 and chain > 0:
		if chain >= 3:
			main._gain(chain * 6)
			main._msg("SEQUÊNCIA DE %d   +%d de experiência" % [chain, chain * 6], 2.0)
		chain = 0
	if p.distance_to(last_p) > 120.0:
		return
	var step := p.distance_to(last_p) * 0.5
	var mid := (p + last_p) * 0.5
	for i in ROCKS:
		var r: Array = rocks[i]
		if r[3] > 0.0:
			r[3] -= delta
			if r[3] <= 0.0:
				_rock(i)
			continue
		var reach: float = r[1] + 7.0 + step
		if (r[0] as Vector3).distance_squared_to(mid) > reach * reach:
			continue
		if main.player.velocity.length() < 150.0:
			main.player.velocity += (p - r[0]).normalized() * 60.0
			continue
		r[3] = 45.0
		_rock(i)
		chain += 1
		chain_t = 3.2
		boost = maxf(boost, 0.8)
		main.fx.flash(r[0], Color(1.0, 0.85, 0.55), r[1] * 0.5)
		main.fx.ring_facing(r[0], main.player.velocity.normalized(), Color(1, 1, 1, 0.8), r[1] * 1.6)
		main.fx.debris(r[0], 8, 26.0, r[1] * 0.4)
		main.fx.sound("pedrao", randf_range(0.95, 1.25) + minf(chain, 12) * 0.03, 2.0)
		main.fx.shake(0.35)
		main.ajustes.buzz(30)
		if chain > 1:
			main._msg("x%d" % chain, 1.0)


func _find(p: Vector3) -> void:
	for i in FINDS.size():
		var f: Array = FINDS[i]
		if main.progress.found.has(f[0]):
			continue
		if p.distance_to(things[i].global_position) < float(things[i].get_meta("r")) + 60.0:
			main.progress.found[f[0]] = 1
			var n := 0
			for q in FINDS:
				n += 1 if main.progress.found.has(q[0]) else 0
			main.fx.sound("vira" if f[2] == "baleia" else "quest", 0.45 if f[2] == "baleia" else 1.0, 2.0)
			main._gain(180)
			main._msg("ACHADO %d de %d: %s\n%s" % [n, FINDS.size(), f[0], f[3]], 6.0)
			main.progress.save()
			return


func _race(p: Vector3, delta: float) -> void:
	if race < 0:
		for i in rings.size():
			if _through(rings[i][0], p):
				race = i
				race_i = 1
				race_t = 0.0
				main.fx.sound("kistart", 1.0, 2.0)
				main._msg("CORRIDA! Passe pelos anéis até %s" % Planets.LIST[RACES[i][1]]["name"], 2.5)
				_paint()
		return
	race_t += delta
	var list: Array = rings[race]
	# uma mãozinha: a velocidade puxa de leve para o próximo anel
	var pl = main.player
	var to: Vector3 = (list[race_i][1] as Vector3) - p
	var sp: float = pl.velocity.length()
	if sp > 100.0 and to.length() > 60.0 and pl.velocity.normalized().dot(to.normalized()) > 0.6:
		pl.velocity = pl.velocity.normalized().slerp(to.normalized(), 1.0 - exp(-1.6 * delta)) * sp
	if _through(list[race_i], p):
		race_i += 1
		boost = 1.6
		main.fx.sound("sonic", 1.0 + race_i * 0.05, 0.0)
		main.fx.ring_facing(p, main.player.velocity.normalized(), Color(1.0, 0.9, 0.5), 30.0)
		main.ajustes.buzz(20)
		if race_i >= list.size():
			var key := "corrida%d" % race
			var best: float = float(main.progress.found.get(key, 9999.0))
			var rec := race_t < best
			if rec:
				main.progress.found[key] = race_t
			main._gain(320 if best > 9000.0 else (160 if rec else 60))
			main._msg("%s   %.1f segundos%s" % ["NOVO RECORDE!" if rec else "CHEGADA", race_t, "" if rec else "  (recorde: %.1f)" % best], 5.0)
			main.fx.sound("rest")
			main.progress.save()
			race = -1
		_paint()
	elif p.distance_to(list[race_i][1]) > 5200.0 or race_t > 150.0:
		race = -1
		main._msg("Você saiu da corrida", 2.0)
		_paint()


func _paint() -> void:
	for i in rings.size():
		for k in rings[i].size():
			var c := Color(1.0, 0.80, 0.25)
			if race == i:
				c = Color(0.35, 0.40, 0.55) if k < race_i else (Color(0.45, 1.0, 0.6) if k == race_i else c)
			elif k == 0:
				c = Color(0.45, 1.0, 0.6)
			(rings[i][k][0].material_override as StandardMaterial3D).albedo_color = c


# cruzou o plano do anel por dentro dele neste passo
func _through(r: Array, p: Vector3) -> bool:
	var a: float = (last_p - r[1]).dot(r[2])
	var b: float = (p - r[1]).dot(r[2])
	if a * b > 0.0 or absf(a - b) < 0.001:
		return false
	var x: Vector3 = last_p.lerp(p, a / (a - b))
	return x.distance_to(r[1]) < RING_R + 8.0


# quanto o voo rende aqui
func pace(turbo: float) -> float:
	return lerpf(3.4, 5.2, turbo) * (1.35 if boost > 0.0 else 1.0) * (0.8 if race >= 0 else 1.0)


func status() -> String:
	var n := 0
	for q in FINDS:
		n += 1 if main.progress.found.has(q[0]) else 0
	var s := "\n%d mil km/h  |  Achados %d de %d" % [int(main.player.velocity.length() * 0.36), n, FINDS.size()]
	if race >= 0:
		s += "\nCORRIDA  anel %d de %d  |  %.1f s" % [race_i + 1, rings[race].size(), race_t]
	return s
