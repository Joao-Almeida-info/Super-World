extends Control
# Abertura: um voo só, do começo ao fim. O herói está atrasado para uma entrega e cada pessoa entra no caminho fazendo alguma coisa.
# Cortes no tempo da música (105 bpm); a letra acompanha a voz. Tudo é calculado pelo relógio da música, então nunca sai do ritmo.
signal ended
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
const Story = preload("res://scripts/story.gd")
const S_WAVE = preload("res://shaders/onda.gdshader")
const BEAT := 60.0 / 165.0      # tempo interno das cenas
const BAR := 240.0 / 105.02     # compasso da música
const FIRST := 0.385
const SKY := Vector3(0, 5000, 0)
const COLORS := [Color(0.35, 0.75, 0.4), Color(0.9, 0.42, 0.25), Color(0.78, 0.92, 1.0), Color(0.6, 0.35, 0.75), Color(0.32, 0.25, 0.38)]
# quem ainda não tem lugar no jogo já aparece aqui
const NEW := {
	"ravel": {"race": "Humano", "build": 1, "height": 2, "hair": 21, "hairc": 3, "skin": 0, "eyes": 1, "iris": 4, "brows": 3, "nose": 1, "mouth": 0, "mood": 4, "marks": 0, "beard": 0, "extra": 0, "cut": 4, "c1": 4, "c2": 6, "c3": 8, "tail": 0, "acc": 1, "aura": 4, "voice": 1},
	"zuca": {"sex": 1, "face": 1, "race": "Ferino", "build": 0, "height": 0, "hair": 14, "hairc": 7, "skin": 2, "eyes": 3, "iris": 3, "brows": 5, "nose": 0, "mouth": 1, "mood": 3, "marks": 3, "beard": 0, "extra": 1, "cut": 2, "c1": 8, "c2": 7, "c3": 1, "tail": 2, "acc": 0, "aura": 0, "voice": 2},
	"nox": {"sex": 1, "face": 6, "race": "Humano", "build": 0, "height": 1, "hair": 8, "hairc": 0, "skin": 0, "eyes": 5, "iris": 5, "brows": 2, "nose": 0, "mouth": 1, "mood": 4, "marks": 0, "beard": 0, "extra": 0, "cut": 4, "c1": 6, "c2": 6, "c3": 1, "tail": 0, "acc": 1, "aura": 4, "voice": 2},
	"trombeta": {"race": "Autômato", "build": 2, "height": 0, "hair": 15, "hairc": 2, "skin": 11, "eyes": 2, "iris": 3, "brows": 5, "nose": 0, "mouth": 3, "mood": 3, "marks": 1, "beard": 0, "extra": 0, "cut": 3, "c1": 8, "c2": 1, "c3": 3, "tail": 0, "acc": 0, "aura": 0, "voice": 0},
}
# em que compasso cada cena começa
const SHOTS := [
	[0, "cozinha"], [1.1, "bronca"], [1.7, "marmita"], [2.2, "salto"], [3.2, "titulo"], [4.0, "rasante"], [5.75, "nave"], [6.55, "sahra"],
	[7.3, "brann"], [8.0, "ilha"], [9.0, "ravel"], [9.9, "gigante"], [11.05, "grito"], [11.55, "subida"], [12.95, "nuvens"], [13.95, "trovao"],
	[15.0, "golpe1"], [15.22, "golpe2"], [15.44, "golpe3"], [15.7, "peito"], [16.25, "luta"], [17.0, "arrasto"], [17.6, "sumico"], [18.3, "onda"],
	[20.0, "ione"], [20.9, "juntos"], [22.0, "infinito"], [22.75, "bonito"], [23.3, "queda"], [23.75, "mao1"], [24.0, "mao2"], [24.97, "mao3"],
	[25.8, "entrega"],
]
# quanto cada cena durava quando foi coreografada: se o corte novo é mais curto, ela roda mais rápido e termina inteira
const TAKE := {"cozinha": 3.242, "bronca": 1.455, "marmita": 1.455, "salto": 2.909, "titulo": 2.909, "rasante": 5.818, "nave": 2.909, "sahra": 2.909, "brann": 2.909, "ilha": 2.909, "ravel": 2.909, "gigante": 3.491, "grito": 1.745, "subida": 3.491, "nuvens": 2.909, "trovao": 2.545, "golpe1": 0.73, "golpe2": 0.73, "golpe3": 0.51, "peito": 1.31, "luta": 2.909, "arrasto": 2.909, "sumico": 2.909, "onda": 3.88, "ione": 2.909, "juntos": 2.545, "infinito": 3.27, "bonito": 1.6, "queda": 1.5, "mao1": 0.73, "mao2": 2.2, "mao3": 1.9, "entrega": 7.5}
const END := 65.6
const DAY := 0.40
const GOLD := 0.729
var main
var t := 0.0
var shot := -1
var on := false
var beat := -1
var bars: Array = []
var fade: ColorRect
var white: ColorRect
var wait_l: Label
var logo
var letra
var orbs: Array = []
var cast := {}
var line: Array = []      # elenco ainda por montar
var stars
var props: Array = []     # some no fim da cena
var sets := {}            # cenário montado uma vez
var base := Vector3.ZERO  # onde o jogador estava
var home := Vector2.ZERO
var B := Vector3.ZERO     # palco: centro, frente (para a montanha) e lado
var F := Vector3.FORWARD
var R := Vector3.RIGHT
var peak := Vector3.ZERO
var road: PackedFloat32Array = []
var clock0 := 0.3
var done := {}
var hold := false         # marmita nas costas
var ac := Color.WHITE
var ready_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	white = ColorRect.new()
	white.color = Color(1, 1, 1, 0)
	white.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(white)
	white.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	logo = preload("res://scripts/logo.gd").new()
	logo.size = Vector2(560, 150)
	logo.scale = Vector2(1.5, 1.5)
	logo.visible = false
	add_child(logo)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(b)
		b.anchor_right = 1.0
		b.anchor_top = float(i)
		b.anchor_bottom = float(i)
		b.offset_top = 0.0 if i == 0 else -76.0
		b.offset_bottom = 44.0 if i == 0 else 0.0
		bars.append(b)
	letra = preload("res://scripts/letreiro.gd").new()
	add_child(letra)
	wait_l = Label.new()
	wait_l.add_theme_font_size_override("font_size", 24)
	wait_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(wait_l)
	wait_l.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	wait_l.grow_horizontal = GROW_DIRECTION_BOTH
	wait_l.offset_top = -130
	var skip := Label.new()
	skip.text = "Toque para pular"
	skip.add_theme_font_size_override("font_size", 16)
	skip.modulate.a = 0.55
	add_child(skip)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -150
	skip.offset_top = 10


func start() -> void:
	on = true
	visible = true
	t = 0.0
	shot = -1
	beat = -1
	logo.visible = false
	fade.color.a = 1.0
	white.color.a = 0.0
	letra.t = 0.0
	base = main.player.global_position
	home = main.world.to_abs(base)
	clock0 = main.world.clock
	main.ajustes.now = ""
	main.ajustes.music("")
	main.player.visible = false
	ac = Look.AURAS[int(main.player.look.get("aura", 1))]
	_stage()
	# o elenco entra um por quadro, para não travar
	line = [["heroi", main.player.look]]
	for c in Story.CH:
		for p in [["boss", "look"], ["mentor", "mlook"]]:
			var n: String = str(c[p[0]]).to_lower()
			for k in ["ione", "tavo", "mirel", "luma", "brann", "sahra", "oskar", "nhara", "vorath"]:
				if n.contains(k) and not line.any(func(x): return x[0] == k):
					line.append([k, c[p[1]]])
	for k in NEW:
		line.append([k, NEW[k]])
	var big: Dictionary = (Story.CH[4]["look"] as Dictionary).duplicate()
	big["acc"] = 0
	line.append(["gigante", big])
	ready_t = 0.0


# procura a montanha mais alta por perto e monta o palco num campo aberto virado para ela
func _stage() -> void:
	var w = main.world
	var s: Vector2 = w.spawn
	var top := -1e9
	var pk := s
	for a in 40:
		for r in range(500, 2700, 100):
			var p := s + Vector2(cos(TAU * a / 40.0), sin(TAU * a / 40.0)) * r
			var h: float = w.ground(p.x - w.ox, p.y - w.oz)
			if h > top:
				top = h
				pk = p
	var way := (s - pk).normalized()
	var best := 1e9
	var at := pk + way * 900.0
	for a in 9:
		for d in [650.0, 800.0, 950.0, 1100.0]:
			var p := pk + way.rotated((a - 4) * 0.35) * float(d)
			var v := (pk - p).normalized()
			var lo := 1e9
			var hi := -1e9
			for q in [Vector2.ZERO, v * 60, v * 140, v * 240, v * -40, v.orthogonal() * 40, v.orthogonal() * -40]:
				var h: float = w.ground(p.x + q.x - w.ox, p.y + q.y - w.oz)
				lo = minf(lo, h)
				hi = maxf(hi, h)
			var cost := hi - lo + (400.0 if lo < 7.0 else 0.0)
			if cost < best:
				best = cost
				at = p
	main.places.clear()
	w.go_to(at)
	B = Vector3(at.x - w.ox, 0, at.y - w.oz)
	B.y = w.ground(B.x, B.z)
	peak = Vector3(pk.x - w.ox, 0, pk.y - w.oz)
	peak.y = w.ground(peak.x, peak.z)
	F = Vector3(peak.x - B.x, 0, peak.z - B.z).normalized()
	R = F.cross(Vector3.UP)
	# altura de voo: o terreno alisado, sempre por cima do ponto mais alto em volta
	var raw: PackedFloat32Array = []
	for i in 140:
		var p := B + F * (i * 10.0 - 200.0)
		raw.append(maxf(maxf(w.ground(p.x, p.z), w.ground(p.x + R.x * 7, p.z + R.z * 7)), w.ground(p.x - R.x * 7, p.z - R.z * 7)))
	road.clear()
	for i in 140:
		var m := 0.0
		var n := 0.0
		for j in range(-4, 5):
			var h := raw[clampi(i + j, 0, 139)]
			m = maxf(m, h - absf(j) * 0.6)
			n += h / 9.0
		road.append(lerpf(m, n, 0.35))


func _alt(f: float) -> float:
	var x := clampf((f + 200.0) / 10.0, 0.0, 138.9)
	return lerpf(road[int(x)], road[int(x) + 1], x - floorf(x))


# ponto no ar: lado, altura sobre o caminho, frente
func _p(r: float, h: float, f: float) -> Vector3:
	var p := B + R * r + F * f
	p.y = _alt(f) + h
	return p


# ponto no chão
func _g(r: float, f: float, h := 0.0) -> Vector3:
	var p := B + R * r + F * f
	p.y = main.world.ground(p.x, p.z) + h
	return p


func _gui_input(e: InputEvent) -> void:
	if on and e is InputEventMouseButton and e.pressed and t > 0.6:
		stop()


func stop() -> void:
	if not on:
		return
	on = false
	visible = false
	_space(false)
	main.fx.clear_ground()
	_clear()
	for k in cast:
		cast[k].queue_free()
	cast.clear()
	for k in sets:
		sets[k].queue_free()
	sets.clear()
	line.clear()
	var w = main.world
	main.places.clear()
	w.go_to(home)
	w.clock = clock0
	w.advance(0.0)
	var p = main.player
	p.global_position = Vector3(home.x - w.ox, 0, home.y - w.oz)
	p.global_position.y = w.ground(p.global_position.x, p.global_position.z)
	p.rotation.y = PI
	p.visible = true
	main.fx.charging(base, 0.0, Color.WHITE, 0.1)
	for n in ["charge", "wind"]:
		main.fx.loop_sound(n, false)
	Engine.time_scale = 1.0
	main.camera.h_offset = 0.0
	main.camera.v_offset = 0.0
	ended.emit()


func _clear() -> void:
	for o in orbs + props:
		if is_instance_valid(o):
			o.queue_free()
	orbs.clear()
	props.clear()


func _ball(at: Vector3, r: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	var mt := ShaderMaterial.new()
	mt.shader = load("res://shaders/planeta.gdshader")
	mt.set_shader_parameter("base", c)
	mt.set_shader_parameter("seed", r + c.h * 10.0)
	m.material_override = mt
	main.add_child(m)
	m.global_position = at
	orbs.append(m)
	return m


# espaço: fundo liso e, se pedido, estrelas
func _space(yes: bool, with_stars := true) -> void:
	var e: Environment = main.world.env
	e.background_mode = Environment.BG_COLOR if yes else Environment.BG_SKY
	e.background_color = Color(0.012, 0.015, 0.045)
	e.fog_enabled = not yes
	if yes and with_stars and stars == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var b := SphereMesh.new()
		b.radius = 1.0
		b.height = 2.0
		b.radial_segments = 4
		b.rings = 2
		mm.mesh = b
		mm.instance_count = 420
		for i in 420:
			var d := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * randf_range(0.8, 3.4)), SKY + d * randf_range(1200, 1900)))
		stars = MultiMeshInstance3D.new()
		stars.multimesh = mm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.9, 0.95, 1.0)
		m.disable_fog = true
		stars.material_override = m
		main.add_child(stars)
	if stars:
		stars.visible = yes and with_stars
	if not yes and stars:
		stars.queue_free()
		stars = null


# ---------- cenário ----------
func _mesh(make: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	make.call(st)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = main.world.prop_mat
	main.add_child(m)
	return m


func _box(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	for ax in 3:
		for sg in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = sg
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = 1.0
			var v := n.cross(u)
			var q := []
			for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				q.append(c + turn * ((n + u * e[0] + v * e[1]) * s * 0.5))
			for i in [0, 2, 1, 0, 3, 2]:
				st.set_color(col)
				st.set_normal(turn * n)
				st.set_uv(Vector2(q[i].x, q[i].z))
				st.add_vertex(q[i])


# chapa de quatro cantos com espessura
func _chapa(st: SurfaceTool, q: Array, e: float, col: Color, borda: Color) -> void:
	var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized()
	var m: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
	var tri := func(a: Vector3, b: Vector3, c: Vector3, nn: Vector3, cc: Color) -> void:
		if (b - a).cross(c - a).dot(nn) > 0.0:
			var x := b
			b = c
			c = x
		for v in [a, b, c]:
			st.set_color(cc)
			st.set_normal(nn)
			st.set_uv(Vector2(v.x, v.z))
			st.add_vertex(v)
	for sg in [-1.0, 1.0]:
		var o: Vector3 = n * e * 0.5 * sg
		tri.call(q[0] + o, q[1] + o, q[2] + o, n * sg, col)
		tri.call(q[0] + o, q[2] + o, q[3] + o, n * sg, col)
	for i in 4:
		var a: Vector3 = q[i]
		var b: Vector3 = q[(i + 1) % 4]
		var out: Vector3 = (b - a).cross(n).normalized()
		if out.dot((a + b) * 0.5 - m) < 0.0:
			out = -out
		var o: Vector3 = n * e * 0.5
		tri.call(a + o, b + o, b - o, out, borda)
		tri.call(a + o, b - o, a - o, out, borda)


# peça de torno deitada no eixo z: [z, raio, cor]
func _torno(st: SurfaceTool, c: Vector3, perfil: Array, lados := 14) -> void:
	for i in perfil.size() - 1:
		var p0: Array = perfil[i]
		var p1: Array = perfil[i + 1]
		var inc: float = (p0[1] - p1[1]) / maxf(absf(p1[0] - p0[0]), 0.001) * signf(p1[0] - p0[0])
		for k in lados:
			var a0 := TAU * k / lados
			var a1 := TAU * (k + 1) / lados
			var d0 := Vector3(cos(a0), sin(a0), 0)
			var d1 := Vector3(cos(a1), sin(a1), 0)
			var v := [c + d0 * p0[1] + Vector3(0, 0, p0[0]), c + d1 * p0[1] + Vector3(0, 0, p0[0]), c + d1 * p1[1] + Vector3(0, 0, p1[0]), c + d0 * p1[1] + Vector3(0, 0, p1[0])]
			var ns := [(d0 + Vector3(0, 0, inc)).normalized(), (d1 + Vector3(0, 0, inc)).normalized(), (d1 + Vector3(0, 0, inc)).normalized(), (d0 + Vector3(0, 0, inc)).normalized()]
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(p0[2])
				st.set_normal(ns[j])
				st.set_uv(Vector2(v[j].x, v[j].z))
				st.add_vertex(v[j])


func _nave(st: SurfaceTool, w, wood: Color, red: Color, cream: Color) -> void:
	var amb := Color(0.90, 0.56, 0.16)
	# casco: cada anel vai da borda até a quilha e volta
	var est := 15
	var arco := 12
	var ponto := func(i: int, k: int, dentro := 1.0) -> Vector3:
		var t := float(i) / (est - 1)
		var z := lerpf(-4.7, 3.5, t)
		var larg := 1.75 * pow(sin(PI * clampf(0.10 + 0.72 * t, 0.0, 1.0)), 0.75) * dentro
		if i == 0:
			larg = 0.06
		var fundo := (0.55 + 0.75 * sin(PI * clampf(t * 0.9 + 0.08, 0.0, 1.0))) * dentro
		var borda := 0.62 + 0.75 * pow(1.0 - t, 3.0) + 0.30 * pow(t, 4.0)
		var a := PI * k / arco
		return Vector3(-cos(a) * larg, borda - sin(a) * (fundo + borda * 0.4) * (0.35 + 0.65 * minf(t * 3.0, 1.0)), z)
	for i in est - 1:
		for k in arco:
			var v := [ponto.call(i, k), ponto.call(i, k + 1), ponto.call(i + 1, k + 1), ponto.call(i + 1, k)]
			var c: Color = cream if k in [0, arco - 1] else (red.darkened(0.1) if k in [1, arco - 2] else amb.darkened(0.10 * ((k + i / 4) % 2)))
			if (i * 7 + k * 5) % 23 == 0:
				c = Color(0.42, 0.55, 0.56)       # remendo de lata
			for j in [0, 2, 1, 0, 3, 2]:
				var n: Vector3 = Vector3(v[j].x, (v[j].y - 0.4) * 1.3, 0).normalized()
				st.set_color(c)
				st.set_normal(n)
				st.set_uv(Vector2(v[j].x, v[j].z))
				st.add_vertex(v[j])
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_color(wood.darkened(0.25))
				st.set_normal(-Vector3(v[j].x, v[j].y - 0.6, 0).normalized())
				st.set_uv(Vector2(v[j].x, v[j].z))
				st.add_vertex(v[j])
	# popa fechada e convés de tábuas
	for k in arco:
		var c0: Vector3 = Vector3(0, 0.55, 3.5)
		var a: Vector3 = ponto.call(est - 1, k)
		var b: Vector3 = ponto.call(est - 1, k + 1)
		for v in [c0, a, b]:
			st.set_color(wood)
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(v)
	for i in range(3, est - 1):
		var a: Vector3 = ponto.call(i, 0)
		var b: Vector3 = ponto.call(i + 1, 0)
		_box(st, Vector3(0, 0.58, (a.z + b.z) * 0.5), Vector3(absf(a.x + b.x) * 0.96, 0.08, absf(b.z - a.z) - 0.03), wood if i % 2 == 0 else wood.lightened(0.10))
	# para-brisa com moldura
	for sg in [-1.0, 1.0]:
		_chapa(st, [Vector3(0, 0.66, -2.75), Vector3(sg * 1.05, 0.66, -1.95), Vector3(sg * 0.86, 1.42, -1.62), Vector3(0, 1.55, -2.30)], 0.03, Color(0.62, 0.88, 0.95), wood.darkened(0.2))
		_box(st, Vector3(sg * 0.95, 1.05, -1.78), Vector3(0.07, 0.86, 0.07), wood.darkened(0.35), Basis(Vector3.RIGHT, 0.40) * Basis(Vector3.BACK, sg * 0.24))
	_box(st, Vector3(0, 1.11, -2.52), Vector3(0.07, 0.95, 0.07), wood.darkened(0.35), Basis(Vector3.RIGHT, 0.46))
	# asas, cauda e lemes
	for sg in [-1.0, 1.0]:
		_chapa(st, [Vector3(sg * 1.45, 0.42, -1.1), Vector3(sg * 5.0, 0.98, 1.15), Vector3(sg * 5.0, 0.98, 1.95), Vector3(sg * 1.45, 0.42, 1.75)], 0.10, red, cream)
		_chapa(st, [Vector3(sg * 3.5, 0.80, 0.22), Vector3(sg * 3.95, 0.87, 0.50), Vector3(sg * 3.95, 0.87, 1.90), Vector3(sg * 3.5, 0.80, 1.86)], 0.13, cream, cream)
		_chapa(st, [Vector3(sg * 4.96, 0.98, 1.0), Vector3(sg * 5.12, 1.60, 1.60), Vector3(sg * 5.12, 1.60, 2.05), Vector3(sg * 4.96, 0.98, 2.0)], 0.07, amb, cream)
		_box(st, Vector3(sg * 2.2, 0.30, 0.6), Vector3(0.07, 0.07, 1.6), wood.darkened(0.3), Basis(Vector3.UP, sg * 0.5))
	_chapa(st, [Vector3(0, 0.8, 1.9), Vector3(0, 2.75, 3.3), Vector3(0, 2.75, 4.0), Vector3(0, 0.8, 3.5)], 0.10, red, cream)
	_chapa(st, [Vector3(0, 1.75, 2.62), Vector3(0, 2.15, 2.90), Vector3(0, 2.15, 3.82), Vector3(0, 1.75, 3.72)], 0.13, cream, cream)
	# motores: um é turbina, o outro foi panela
	var ferro := Color(0.40, 0.43, 0.50)
	_torno(st, Vector3(-1.62, 0.30, 2.3), [[-1.0, 0.05, ferro], [-0.9, 0.34, ferro.lightened(0.2)], [-0.55, 0.50, ferro], [0.5, 0.52, amb], [0.62, 0.52, ferro], [1.35, 0.38, ferro.darkened(0.3)], [1.35, 0.30, Color(0.10, 0.10, 0.12)], [0.9, 0.05, Color(1.0, 0.55, 0.2)]])
	_torno(st, Vector3(1.62, 0.30, 2.3), [[-0.8, 0.05, ferro], [-0.75, 0.58, Color(0.72, 0.44, 0.24)], [0.45, 0.60, Color(0.62, 0.36, 0.20)], [0.47, 0.68, Color(0.80, 0.52, 0.30)], [0.58, 0.68, ferro], [0.6, 0.45, ferro.darkened(0.2)], [1.3, 0.34, ferro.darkened(0.3)], [1.3, 0.27, Color(0.10, 0.10, 0.12)], [0.9, 0.05, Color(1.0, 0.55, 0.2)]])
	# carga amarrada: caixote, saco e barril
	_box(st, Vector3(-0.75, 0.95, 2.2), Vector3(0.68, 0.66, 0.68), Color(0.62, 0.44, 0.26), Basis(Vector3.UP, 0.2))
	for y in [0.72, 1.18]:
		_box(st, Vector3(-0.75, y, 2.2), Vector3(0.72, 0.09, 0.72), Color(0.46, 0.31, 0.18), Basis(Vector3.UP, 0.2))
	w._blob(st, Vector3(0.72, 0.92, 2.35), Vector3(0.42, 0.40, 0.38), Color(0.80, 0.70, 0.52), 10, 7)
	w._blob(st, Vector3(0.70, 1.30, 2.35), Vector3(0.12, 0.10, 0.12), Color(0.70, 0.58, 0.40), 8, 5)


func _build_sets() -> void:
	var w = main.world
	var wood := Color(0.46, 0.27, 0.15)
	var red := Color(0.82, 0.2, 0.16)
	var cream := Color(0.95, 0.9, 0.78)
	# barraca de macarrão
	sets["barraca"] = _mesh(func(st):
		_box(st, Vector3(0, 0.86, 0), Vector3(3.4, 0.09, 0.8), wood)
		_box(st, Vector3(0, 0.42, 0.30), Vector3(3.3, 0.8, 0.06), wood.darkened(0.25))
		for x in [-1.75, 1.75]:
			_box(st, Vector3(x, 1.4, 0.3), Vector3(0.12, 2.8, 0.12), wood.darkened(0.3))
			_box(st, Vector3(x, 1.4, -2.0), Vector3(0.12, 2.8, 0.12), wood.darkened(0.3))
		for i in 8:
			var x := -1.75 + 0.5 * i
			_box(st, Vector3(x, 2.86, -0.85), Vector3(0.5, 0.07, 3.0), red if i % 2 == 0 else cream, Basis(Vector3.RIGHT, 0.12))
			_box(st, Vector3(x, 2.55, 0.66), Vector3(0.5, 0.36, 0.05), red if i % 2 == 0 else cream))
	# caldeirão: bojo, boca e caldo
	var pan := _mesh(func(st):
		var fe := Color(0.24, 0.25, 0.29)
		var pf := [[0.0, 0.17], [0.06, 0.25], [0.17, 0.29], [0.28, 0.26], [0.33, 0.24], [0.35, 0.275], [0.37, 0.275]]
		for i in pf.size() - 1:
			w._cone(st, pf[i][0], pf[i + 1][0], pf[i][1], pf[i + 1][1], fe.lightened(0.10) if i >= 4 else fe, 18)
		w._cone(st, 0.352, 0.354, 0.25, 0.0, Color(0.85, 0.60, 0.26), 18))
	pan.reparent(sets["barraca"])
	pan.position = Vector3(1.15, 0.905, -0.05)
	sets["barraca"].global_transform = Transform3D(Basis.looking_at(-F, Vector3.UP).rotated(Vector3.UP, PI), _g(0, 0))
	# nave de sucata da turma: casco de tábua, asa remendada, dois motores que não combinam
	sets["nave"] = _mesh(func(st): _nave(st, w, wood, red, cream))
	# ilha que anda: pedra embaixo, mato e árvores em cima
	sets["ilha"] = _mesh(func(st):
		var nz := FastNoiseLite.new()
		nz.seed = 8
		nz.frequency = 0.22
		var an := [[-17.0, 0.4], [-13.5, 2.6], [-9.5, 4.6], [-6.0, 6.8], [-3.0, 8.8], [-1.0, 10.0], [0.25, 10.4], [0.62, 9.6], [0.72, 6.0], [0.72, 0.0]]
		var cor := [Color(0.34, 0.29, 0.28), Color(0.40, 0.34, 0.31), Color(0.46, 0.38, 0.33), Color(0.42, 0.34, 0.29), Color(0.38, 0.29, 0.22), Color(0.30, 0.36, 0.17), Color(0.27, 0.41, 0.17), Color(0.30, 0.45, 0.18), Color(0.31, 0.46, 0.19)]
		var lad := 26
		var pt := func(i: int, k: int) -> Vector3:
			var a := TAU * (k % lad) / lad
			var r: float = an[i][1]
			var am := 0.38 if i < 6 else 0.10
			r *= 1.0 + am * nz.get_noise_3d(cos(a) * 5.0, an[i][0] * 0.8, sin(a) * 5.0)
			return Vector3(cos(a) * r, an[i][0] + (nz.get_noise_2d(cos(a) * 9.0, sin(a) * 9.0) * 1.4 if i < 5 else 0.0), sin(a) * r)
		for i in an.size() - 1:
			for k in lad:
				var v := [pt.call(i, k), pt.call(i + 1, k), pt.call(i + 1, k + 1), pt.call(i, k + 1)]
				for tri in [[0, 2, 1], [0, 3, 2]]:
					var n: Vector3 = (v[tri[2]] - v[tri[0]]).cross(v[tri[1]] - v[tri[0]]).normalized()
					if i >= 6:
						n = n.lerp(Vector3.UP, 0.7).normalized()
					for j in tri:
						st.set_color((cor[i] as Color).darkened(0.12 * absf(nz.get_noise_2d(k * 7.0, i * 9.0))))
						st.set_normal(n)
						st.set_uv(Vector2(v[j].x, v[j].z) * 0.2)
						st.add_vertex(v[j]))
	for q in [[Vector3(-5.2, 0.7, -3), 0.0, 1.0], [Vector3(5.6, 0.7, -2.2), 1.7, 0.85], [Vector3(0.6, 0.7, 3.4), 3.0, 1.15]]:
		var ar := MeshInstance3D.new()
		ar.mesh = w.mata.malha(2, 0)
		ar.material_override = w.tree_mat
		sets["ilha"].add_child(ar)
		ar.position = q[0]
		ar.rotation.y = q[1]
		ar.scale = Vector3.ONE * q[2]
	# marmita embrulhada em pano
	sets["marmita"] = _mesh(func(st):
		_box(st, Vector3(0, 0, 0), Vector3(0.26, 0.15, 0.2), red)
		_box(st, Vector3(0, 0.03, 0), Vector3(0.27, 0.03, 0.21), cream)
		_box(st, Vector3(-0.05, 0.11, 0), Vector3(0.12, 0.05, 0.05), red, Basis(Vector3.BACK, 0.6))
		_box(st, Vector3(0.05, 0.11, 0), Vector3(0.12, 0.05, 0.05), red, Basis(Vector3.BACK, -0.6)))
	sets["marmita"].mesh = null      # saiu da história
	# as nuvens de atravessar agora são as do céu, de vapor
	sets["nuvens"] = Node3D.new()
	main.add_child(sets["nuvens"])
	for k in sets:
		sets[k].visible = false


# três tigelas e o pano por cima da terceira
func _bowls(at: Transform3D, covered := true) -> void:
	for k in 3:
		var m := _mesh(func(st):
			main.world._cone(st, 0.0, 0.1, 0.07, 0.15, Color(0.95, 0.93, 0.88), 14)
			main.world._cone(st, 0.085, 0.086, 0.135, 0.0, Color(0.9, 0.68, 0.3), 14))
		m.global_transform = at * Transform3D(Basis.IDENTITY, Vector3(-0.55 + 0.42 * k, 0.91, 0.12))
		props.append(m)
	if covered:
		var c := _mesh(func(st): main.world._blob(st, Vector3(0, 0.1, 0), Vector3(0.185, 0.07, 0.185), Color(0.82, 0.2, 0.16), 14, 6))
		c.global_transform = at * Transform3D(Basis.IDENTITY, Vector3(0.29, 0.91, 0.12))
		props.append(c)


# alguém maior que a montanha: só do peito para cima aparece por trás dela
func _colossus(anim: String, speed: float) -> void:
	var d := Vector2(peak.x - B.x, peak.z - B.z).length()
	var g = _put("gigante", B, -F, anim, speed, "focus")
	g.scale = Vector3.ONE * 430.0
	g.global_position = B + F * (d + 120.0) + Vector3(0, peak.y - B.y - 1.13 * 430.0, 0)


# ---------- atores ----------
func _put(n: String, at: Vector3, dir: Vector3, anim: String, speed := 1.0, feel := ""):
	var f = cast[n]
	f.on(true)
	f.model.rotation = Vector3(0, PI, 0)
	f.global_transform = Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.z).normalized(), Vector3.UP), at)
	f.feel = feel
	f.gaze = Vector3.INF
	f.velocity = Vector3.ZERO
	f.grounded = false
	f.air = false
	f.reach.clear()
	f.ease_from = []
	f.shown = []
	f.play(anim, speed, true, 0.0)
	return f


# voo: o corpo aponta para onde vai e deita na curva; gira pelo meio do corpo, não pelos pés
func _fly(n: String, at: Vector3, vel: Vector3, bank := 0.0, up := Vector3.UP) -> void:
	var f = cast[n]
	var b := Basis.looking_at(vel.normalized(), up).rotated(vel.normalized(), bank)
	f.global_transform = Transform3D(b, at - b.y * 0.95 * f.model.scale.y)
	f.velocity = vel


func _look(from: Vector3, to: Vector3, fov := 45.0, tilt := 0.0, hand := 0.02) -> void:
	var c: Camera3D = main.camera
	c.fov = fov
	# câmera na mão: respira o tempo todo, nunca parada
	var n := Vector3(sin(t * 3.1) + sin(t * 7.3) * 0.5, sin(t * 2.7 + 1.0) + sin(t * 8.9) * 0.5, sin(t * 3.7 + 2.0)) * hand
	c.global_position = from + n
	if from.y < 3000.0:
		c.global_position.y = maxf(c.global_position.y, main.world.ground(from.x, from.z) + 0.25)
	c.look_at(to + n * 0.5)
	c.rotate_object_local(Vector3.BACK, tilt)


func _pop(a := 0.8) -> void:
	white.color.a = a


# acontece uma vez, quando a cena passa daquele instante
func _at(u: float, when: float, id: String) -> bool:
	if u < when or done.has(id):
		return false
	done[id] = true
	return true


func _bar(b: float) -> float:
	return FIRST + b * BAR


func _wind(n: String, vel: Vector3, delta: float, rate := 60.0) -> void:
	if randf() < rate * delta:
		main.fx.streak(cast[n].global_position + Vector3(0, 1, 0), vel)


func _enter(i: int) -> void:
	shot = i
	done.clear()
	logo.visible = false
	for k in cast:
		if cast[k].visible:
			cast[k].set_aura(false)
			cast[k].aura_size = 0.0
			cast[k].on(false)
			cast[k].scale = Vector3.ONE
	_clear()
	for k in sets:
		sets[k].visible = false
	_space(false)
	hold = true
	main.world.clock = DAY
	main.fx.charging(B, 0.0, Color.WHITE, 0.1)
	var H := "p/fly_fast"
	match SHOTS[i][1]:
		"cozinha":
			main.world.clock = 0.275
			hold = false
			sets["barraca"].visible = true
			_bowls(sets["barraca"].global_transform)
			sets["marmita"].visible = true
			_put("ione", _g(-0.75, 0.95), -F, "p/calm", 0.7)
		"bronca":
			main.world.clock = 0.28
			hold = false
			sets["barraca"].visible = true
			_put("ione", _g(-0.75, -2.7), R, "Idle_Talking_Loop", 1.7, "yell")
			_put("heroi", _g(0.55, -2.7), -R, "p/check", 0.9, "happy")
			main.fx.crater(_g(0.55, -2.7), 2.2)
		"marmita":
			main.world.clock = 0.28
			_put("heroi", _g(0, -5), -F, "p/hip", 0.8, "happy")
			_pop(0.25)
		"salto":
			main.world.clock = 0.285
			sets["barraca"].visible = true
			_put("heroi", _g(0, -5), F, "p/charge_in", 1.0, "shout")
			_put("ione", _g(-1.1, -2.9), -F, "p/hip", 1.0)
		"titulo":
			main.world.clock = 0.285
			_put("heroi", _p(0, 40, 0), F, H, 1.0, "happy").air = true
		"rasante":
			main.world.clock = 0.31
			_put("heroi", _p(0, 1, 0), F, H, 1.0, "happy").air = true
		"nave":
			sets["nave"].visible = true
			_put("heroi", _p(0, 40, 0), F, H, 1.0, "happy").air = true
			_put("tavo", B, F, "Sitting_Idle_Loop", 1.0, "yell")
			_put("zuca", B, F, "p/wave", 1.6, "yell")
			_put("mirel", B, F, "Dance_Loop", 1.2, "happy")
		"sahra":
			_put("heroi", _p(0, 3, 0), F, H, 1.0, "").air = true
			_put("sahra", _g(0, 0), F, "Sprint_Loop", 2.0, "happy")
		"brann":
			_put("heroi", _p(0, 6, 0), F, H, 1.0, "shout").air = true
			_put("brann", _g(3, 210), -F, "p/hammer", 0.55, "happy")
			props.append(_mesh(func(st): main.world._blob(st, Vector3.ZERO, Vector3(2.6, 1.7, 2.2), Color(0.86, 0.6, 0.3), 12, 8)))
		"ilha":
			sets["ilha"].visible = true
			sets["ilha"].global_position = _p(0, 205, 120)
			_put("luma", sets["ilha"].global_position + Vector3(0, 0.72, 0) + R * -2.4 - F * 6.3, -F, "p/calm", 1.0, "happy")
			_put("nhara", sets["ilha"].global_position + Vector3(0, 0.72, 0) + R * -0.6 - F * 5.7, -F, "p/fold", 0.8)
			_put("heroi", _p(0, 60, 60), F, H, 1.0, "happy").air = true
		"ravel":
			_put("heroi", _p(0, 60, 0), F, H, 1.0, "").air = true
			_put("ravel", _p(3, 60, 0), F, H, 1.0, "focus").air = true
		"gigante":
			main.world.clock = 0.775
			_colossus("p/fold", 0.12)
			_put("heroi", _p(0, 46, 0), F, "p/fly_brake", 1.0, "").air = true
			_put("nox", _p(-2.6, 47, 22), -F, "p/hover", 0.8).air = true
		"grito":
			main.world.clock = 0.775
			_put("heroi", _p(0, 46, 0), F, "p/charge", 1.6, "yell").set_aura(true, ac, 1.4)
			cast["heroi"].aura_size = 0.6
			cast["heroi"].air = true
		"subida":
			main.world.clock = 0.36
			_put("heroi", B, F, H, 1.2, "happy").set_aura(true, ac, 0.75)
			_put("ravel", B, F, H, 1.1, "focus")
			_put("sahra", B, F, "Sprint_Loop", 2.2, "happy")
			sets["nave"].visible = true
			_put("zuca", B, F, "p/wave", 1.8, "happy")
			_pop(1.0)
		"nuvens":
			main.world.clock = 0.36
			sets["nuvens"].visible = true
			sets["nuvens"].global_position = B + Vector3(0, 420, 0)
			sets["nave"].visible = true
			for q in ["heroi", "ravel", "nox"]:
				_put(q, B, F, H, 1.0, "happy" if q == "heroi" else "").air = true
			cast["nox"].on(false)
			_put("oskar", B, F, "p/tired", 0.3).mood = [0.0, 0.0, 0.2, 0.0, 0.0, 0.8, 0.1, 0.35, 0.0, 0.0, 0.0]
			_put("tavo", B, F, "Sitting_Idle_Loop", 1.0, "happy")
		"trovao":
			main.world.clock = 0.775
			_put("heroi", _p(0, 60, 0), F, "p/charge", 1.0, "rage").set_aura(true, ac, 1.5)
			cast["heroi"].air = true
			_colossus("p/idle", 0.15)
		"golpe1", "golpe2", "golpe3":
			main.world.clock = 0.775
			var gi = _put("gigante", B + F * 60 - Vector3(0, 78, 0), -F, "p/calm", 0.1, "hurt")
			gi.scale = Vector3.ONE * 78.0
			var n: String = {"golpe1": "heroi", "golpe2": "ravel", "golpe3": "heroi"}[SHOTS[i][1]]
			_put(n, B, F, {"golpe1": "p/cross", "golpe2": "p/kick", "golpe3": "p/hammer"}[SHOTS[i][1]], 1.0, "yell").set_aura(true, ac if n == "heroi" else Color(0.8, 0.35, 1.0), 1.0)
			cast[n].aura_size = 0.8
			_pop(0.9)
		"peito":
			main.world.clock = GOLD
			_put("heroi", _p(0, 60, 0), -F, "p/hover", 0.7, "happy").air = true
			hold = false
		"luta":
			main.world.clock = 0.42
			hold = false
			_put("heroi", _g(-0.6, 30), R, "p/idle", 1.0, "shout")
			_put("ravel", _g(0.6, 30), -R, "p/idle", 1.0, "focus")
			_pop(0.4)
		"arrasto":
			main.world.clock = 0.42
			hold = false
			_put("heroi", _g(0, 20), F, "p/hurt_gut", 0.4, "hurt")
		"sumico":
			main.world.clock = 0.70
			hold = false
			_put("heroi", _p(0, 40, 0), R, "p/jab", 1.0, "shout").set_aura(true, ac, 0.7)
			_put("ravel", _p(0, 40, 0), -R, "p/block", 1.0, "focus").set_aura(true, Color(0.8, 0.35, 1.0), 0.7)
		"onda":
			main.world.clock = 0.775
			hold = false
			_put("heroi", _p(0, 40.0, 0), F, "p/beam_charge", 0.8, "effort").set_aura(true, ac, 1.4)
			_colossus("p/calm", 0.15)
			for z in 7:
				var b := MeshInstance3D.new()
				var m := ShaderMaterial.new()
				m.shader = S_WAVE
				m.set_shader_parameter("tint", ac)
				if z < 2 or z > 4:
					# feixe: nasce do tamanho dele e chega maior que a montanha
					var cy := CylinderMesh.new()
					cy.top_radius = 1.0 if z in [0, 5] else 1.6
					cy.bottom_radius = {0: 0.075, 1: 0.13, 5: 0.42, 6: 0.72}[z]
					cy.height = 1.0
					cy.radial_segments = 28
					cy.rings = 14
					cy.cap_bottom = false
					b.mesh = cy
					m.set_shader_parameter("bands", 16.0)
					m.set_shader_parameter("soft", 1.0 if z in [1, 6] else 0.0)
				else:
					var sp := SphereMesh.new()
					sp.radius = 1.0
					sp.height = 2.0
					sp.radial_segments = 56
					sp.rings = 28
					b.mesh = sp
					m.set_shader_parameter("bands", 3.0)
					m.set_shader_parameter("soft", 1.0 if z == 3 else 0.0)
				b.material_override = m
				b.visible = false
				b.extra_cull_margin = 16000.0
				main.add_child(b)
				props.append(b)
		"ione":
			main.world.clock = GOLD
			hold = false
			sets["barraca"].visible = true
			_bowls(sets["barraca"].global_transform, false)
			_put("ione", _g(-0.05, 0.56), -F, "p/calm", 0.5)
		"juntos":
			main.world.clock = 0.36
			sets["nave"].visible = true
			for q in ["heroi", "ravel"]:
				_put(q, B, F, H, 1.0, "happy" if q == "heroi" else "").air = true
			for q in ["sahra", "brann", "luma", "nhara", "trombeta"]:
				_put(q, B, F, "Sprint_Loop", 1.3, "happy")
			_put("tavo", B, F, "Sitting_Idle_Loop", 1.0, "happy")
			_put("zuca", B, F, "p/wave", 1.6, "happy")
			_put("mirel", B, F, "Dance_Loop", 1.2, "happy")
		"infinito":
			_space(true)
			for k in 5:
				_ball(SKY + Vector3([-34, 40, -30, 36, 0][k], [6, -10, -16, 14, 4][k], -160.0 - k * 150.0), [26.0, 30.0, 24.0, 28.0, 60.0][k], COLORS[k])
			_put("heroi", SKY, Vector3.FORWARD, H, 1.2, "happy").set_aura(true, ac, 0.9)
			_pop()
		"bonito":
			main.world.clock = GOLD
			hold = false
			sets["nave"].visible = true
			for q in [["heroi", "Sitting_Idle_Loop"], ["ravel", "p/fold"], ["zuca", "Sitting_Idle_Loop"], ["mirel", "Sitting_Idle_Loop"], ["tavo", "p/calm"]]:
				_put(q[0], B, F, q[1], 0.8, "happy")
		"queda":
			main.world.clock = 0.735
			hold = false
			_put("ravel", B, F, "p/drop", 0.3, "yell")
		"mao2":
			main.world.clock = 0.735
			hold = false
			_put("ravel", B, F, "p/drop", 0.2, "shout")
			_put("heroi", B, F, "p/drop", 0.2, "focus")
		"mao1":
			main.world.clock = 0.735
			_put("heroi", B, F, H, 1.0, "yell").air = true
			hold = false
			_pop(0.4)
		"mao3":
			main.world.clock = 0.735
			hold = false
			_put("ravel", B, F, "p/drop", 0.2, "shout")
			_put("heroi", B, F, "p/drop", 0.2, "happy")
			_pop(0.8)
		"entrega":
			main.world.clock = 0.30
			hold = false
			sets["barraca"].visible = true
			_put("heroi", _g(0, -9), -F, "p/fly_brake", 1.0, "").mood = Look.MOOD[3]
			_put("ione", _g(-1.6, -3.0), -F, "p/calm", 0.8, "happy")
			_put("ravel", _g(1.9, -4.6), -F, "p/fold", 0.7)
			_put("zuca", _g(-3.2, -4.2), -F, "p/wave", 1.0, "happy")
			_put("sahra", _g(3.3, -3.4), -F, "p/stretch", 1.0, "happy")
			_put("luma", _g(-4.4, -2.8), -F, "p/hip", 1.0, "happy")
			_put("tavo", _g(4.6, -2.6), -F, "p/fold", 0.7)
			_put("mirel", _g(-2.4, -1.6), -F, "Idle_Talking_Loop", 1.0, "happy")
			_put("brann", _g(3.0, -0.8), -F, "p/hip", 0.8, "happy")
			_put("nhara", _g(-5.6, -1.2), -F, "p/fold", 0.8)
			_put("oskar", _g(5.9, -1.4), -F, "p/tired", 0.4).mood = [0.0, 0.0, 0.2, 0.0, 0.0, 0.8, 0.1, 0.35, 0.0, 0.0, 0.0]
			_put("trombeta", _g(0.9, -2.0), -F, "Dance_Loop", 1.0, "happy")


func _on_beat(n: int) -> void:
	var s: String = SHOTS[shot][1] if shot >= 0 else ""
	var fx = main.fx
	match s:
		"luta":
			# troca de golpes: quem bate muda a cada tempo, e o outro reage ao golpe certo
			var k := n % 8
			var mine: bool = k in [0, 1, 3, 6, 7]
			var hit = cast["heroi" if mine else "ravel"]
			var got = cast["ravel" if mine else "heroi"]
			hit.play("p/" + ["jab", "cross", "hook", "knee", "spin", "jab", "body", "upper"][k], 1.9, true, 0.05)
			got.play("p/" + ["block", "hurt_l", "hurt_r", "hurt_gut", "dodge_l", "block", "hurt_gut", "hurt_up"][k], 1.5, true, 0.05)
			fx.impact(_g(0.25 if mine else -0.25, 30, 1.35 if k != 3 else 1.0), k in [3, 7])
			fx.shake(0.12)
		"onda", "trovao", "grito":
			fx.shake(0.45)


func _process(delta: float) -> void:
	if not on:
		return
	if not line.is_empty() or ready_t < 7.0:
		wait_l.text = "Preparando a abertura..."
		var w = main.world
		w.clock = DAY
		w.advance(0.0)
		w.update(B)
		ready_t += delta
		if sets.is_empty():
			_build_sets()
		if not line.is_empty():
			var one: Array = line.pop_front()
			var f = Ator.new()
			main.add_child(f)
			f.build_body()
			f.apply_look(Look.full((one[1] as Dictionary).duplicate()))
			f.on(false)
			cast[one[0]] = f
		elif main.elenco.falta() > 0 and ready_t < 12.0:
			main.elenco.adianta()
		elif w.missing() == 0 or ready_t > 6.0:
			ready_t = 99.0
			wait_l.text = ""
			main.ajustes.music("abertura", 0.02)
		return
	t += delta
	# a imagem segue o relógio da música, mesmo se o celular engasgar
	if not main.ajustes.players.is_empty():
		var a: float = main.ajustes.players[0].get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if main.ajustes.players[0].playing and absf(a - t) > 0.07 and a > 0.1:
			t = a
	letra.t = t
	var i := 0
	while i < SHOTS.size() - 1 and t >= _bar(SHOTS[i + 1][0]):
		i += 1
	if i != shot:
		_enter(i)
	var bn := int(floorf((t - FIRST) / (BAR / 8.0)))
	if bn != beat:
		beat = bn
		_on_beat(maxi(bn, 0))
	var from := _bar(SHOTS[i][0]) if i > 0 else 0.0
	var to := _bar(SHOTS[i + 1][0]) if i < SHOTS.size() - 1 else END
	var u := (t - from) * clampf(float(TAKE[SHOTS[i][1]]) / maxf(to - from, 0.1), 1.0, 2.2)
	var k := clampf((t - from) / (to - from), 0.0, 1.0)
	white.color.a = maxf(0.0, white.color.a - delta * 4.5)
	fade.color.a = clampf(maxf(1.0 - t / 0.4, (t - END + 1.8) / 1.8), 0.0, 1.0)
	var cam: Camera3D = main.camera
	# árvore da ilha não fica na frente da câmera
	if sets["ilha"].visible:
		for a in sets["ilha"].get_children():
			a.visible = a.global_position.distance_to(cam.global_position - cam.global_transform.basis.z * 3.0) > 5.5
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	_frame(SHOTS[i][1], u, k, smoothstep(0.0, 1.0, k), delta)
	# a marmita vai nas costas dele o tempo todo
	if hold and cast["heroi"].visible:
		var f = cast["heroi"]
		var b: int = f.skeleton.find_bone("spine_03")
		var g: Transform3D = f.skeleton.global_transform * f.skeleton.get_bone_global_pose(b) * f.skeleton.get_bone_global_rest(b).affine_inverse()
		sets["marmita"].visible = true
		sets["marmita"].global_transform = Transform3D(g.basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5), g * Vector3(0, 1.32, -0.24))
	var sh: float = main.fx.shake_amount
	if sh > 0.01:
		cam.h_offset += randf_range(-sh, sh) * 0.12
		cam.v_offset += randf_range(-sh, sh) * 0.12
	main.world.advance(0.0)
	main.world.update(B if cam.global_position.y > 3000.0 else cam.global_position)
	if t >= END:
		stop()


func _logo(u: float, size_k: float, y: float) -> void:
	logo.visible = u > 0.0
	logo.k = clampf(u * 4.0, 0.0, 1.0)
	var z := size_k + 1.8 * pow(1.0 - clampf(u * 4.5, 0.0, 1.0), 2.0)
	logo.scale = Vector2(z, z)
	logo.position = Vector2(size.x * 0.5 - 270.0 * z, size.y * y - 75.0 * z)


# mar de nuvens: a altura delas e a velocidade com que passam
func _clouds(h: float, speed: float, u: float, spread := 1.0) -> void:
	sets["nuvens"].visible = true
	sets["nuvens"].scale = Vector3.ONE * spread
	sets["nuvens"].global_position = B + Vector3(0, h, 0) - F * (fmod(u * speed, 90.0) - 45.0)


func _on_ship(n: String, off: Vector3, turn := 0.0) -> void:
	var g: Transform3D = sets["nave"].global_transform
	cast[n].global_transform = Transform3D(g.basis * Basis(Vector3.UP, turn), g * off)


func _frame(n: String, u: float, k: float, s: float, delta: float) -> void:
	var w = main.world
	var fx = main.fx
	var h = cast["heroi"]
	match n:
		"cozinha":
			# as tigelas tremem na batida; na segunda, ele cai do céu atrás dela
			var bt: Transform3D = sets["barraca"].global_transform
			var boom := 1.79 - 0.0
			var jump := absf(sin((u - boom) * 9.0)) * exp(-(u - boom) * 4.0) * 0.22 if u > boom else 0.012 * maxf(0.0, sin(u * 34.0))
			for q in props.size():
				props[q].global_transform = bt * Transform3D(Basis(Vector3.RIGHT, jump * 0.8 * (1 if q % 2 == 0 else -1)), Vector3(-0.55 + 0.42 * mini(q, 2), 0.91 + jump, 0.12))
			sets["marmita"].global_transform = bt * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-1.05, 0.98 + jump, 0.1))
			var a := lerpf(-1.3, 0.35, s)
			_look(_g(a * -0.9, -1.5, 1.34 + 0.12 * k), _g(a * -0.5, 0.6, 1.16 + 0.12 * k), 46.0, 0.04)
			if u < boom:
				cast["ione"].gaze = _g(0.2, -0.3, 0.9)
			elif _at(u, boom, "queda"):
				fx.smash_ground(_g(0.9, 2.6), 2.4)
				fx.dust(_g(0.9, 2.6), 26, 3.4)
				fx.debris(_g(0.9, 2.6), 14, 7.0)
				fx.shake(0.9)
				fx.sound("boom", 1.0, -4.0)
				cast["ione"].feel = "shout"
				_put("heroi", _g(0.9, 2.6), -F, "p/land", 0.7, "hurt")
				hold = false
		"bronca":
			_look(_g(lerpf(0.25, -0.1, s), -5.4 + 0.5 * k, 0.75), _g(-0.05, -2.7, 1.32), 40.0, 0.05)
			cast["ione"].lip = Vector2(0.5 + 0.5 * absf(sin(t * 17.0)), 0.5 + 0.5 * sin(t * 9.0))
			cast["ione"].gaze = h.bone_at("Head")
			h.gaze = _g(1.6, -5.4, 2.6)
		"marmita":
			# ele agarra a entrega e joga nas costas
			var c := _g(0, -5)
			_look(c - F * lerpf(1.05, 1.5, s) + R * 0.3 + Vector3(0, 1.45, 0), c + Vector3(0, 1.5, 0), 42.0, -0.06)
			hold = u > 0.75
			if not hold:
				sets["marmita"].visible = true
				var e := 1.0 - pow(1.0 - clampf(u / 0.4, 0.0, 1.0), 3.0)
				var m := c - F * 0.42 + R * -0.06 + Vector3(0, lerpf(1.0, 1.5, e), 0)
				sets["marmita"].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP).rotated(R, 0.2), m)
				h.reach = {"r": [m - R * 0.17 + F * 0.05, 1.0, -F, -R, 0.4], "l": [m + R * 0.17 + F * 0.05, 1.0, -F, R, 0.4]}
			else:
				h.reach.clear()
		"salto":
			# agacha, o chão racha e ele sobe passando rente à câmera
			var c := _g(0, -5)
			if u < 0.72:
				_look(c + F * -2.6 + R * 1.2 + Vector3(0, 0.45, 0), c + Vector3(0, 0.9, 0), 46.0, 0.1)
				h.global_position = c - Vector3(0, 0.1 * smoothstep(0.0, 0.6, u), 0)
			else:
				if _at(u, 0.72, "vai"):
					fx.smash_ground(c, 3.4)
					fx.ring(c + Vector3(0, 0.2, 0), ac, 12.0, 0.8)
					fx.dust(c, 24, 4.0)
					fx.shake(0.8)
					fx.sound("sonic", 1.0, -4.0)
					_pop(0.7)
					h.play("p/fly_fast", 1.0, true, 0.05)
					h.air = true
					h.set_aura(true, ac, 0.8)
				var v := u - 0.72
				var y := 1.0 + v * 13.0 + v * v * 9.0
				_fly("heroi", c + Vector3(0, y, 0) + F * v * 2.0, Vector3(0, 1, 0) + F * 0.12, v * 2.2, -F)
				_look(c + Vector3(0, 15.0, 0) + F * 1.5 + R * 1.3, c + Vector3(0, y, 0) + F * v * 2.0, 62.0, v * 0.35)
		"titulo":
			# passa pela câmera e vai embora para a montanha; o nome entra atrás dele
			var f := -9.0 + u * 27.0 + pow(maxf(u - 1.3, 0.0), 2.0) * 15.0
			var p := _p(1.5 * sin(u * 1.4), 46.0 + 5.0 * u, f)
			_fly("heroi", p, F * 60 + Vector3(0, 8, 0), 0.5 * sin(u * 1.4))
			_look(_p(lerpf(2.0, 0.6, s), 45.0 + 5.0 * u, -7.0 + 24.0 * u), p.lerp(_p(0, 62, 220), 0.12) + Vector3(0, lerpf(0.5, 5.5, s), 0), 60.0, 0.12 * (1.0 - s), 0.05)
			_wind("heroi", F * 60, delta)
			if _at(u, 0.25, "zum"):
				fx.sound("whoosh", 0.7, 0.0)
			_logo(u - BEAT * 2.0, 1.7 + 0.06 * u, 0.33)
			w.clock = lerpf(0.285, 0.295, k)
		"rasante":
			# rente ao mato, mão arrastando no capim; depois vira de barriga para cima e olha o céu
			var turn := smoothstep(2.3, 3.3, u)
			var f := u * 46.0
			var p := _p(3.0 * sin(u * 1.1), lerpf(1.5, 3.6, turn), f)
			_fly("heroi", p, F * 46 + R * 3.3 * cos(u * 1.1), -0.55 * cos(u * 1.1) * (1.0 - turn) + PI * turn)
			var a := lerpf(0.4, 2.5, smoothstep(0.0, 1.0, k))
			var c := p + R * sin(a) * lerpf(3.0, 1.9, turn) - F * cos(a) * 3.2 + Vector3(0, lerpf(-0.75, 1.1, turn), 0)
			_look(c, p + F * lerpf(2.5, 0.2, turn) + Vector3(0, 0.1, 0), 62.0 - 12.0 * turn, 0.12 * sin(u), 0.06)
			if turn < 0.5:
				h.reach = {"r": [p + R * 0.75 - Vector3(0, 0.75, 0) + F * 0.35, 1.0 - turn * 2.0, null, null, 0.15]}
				if int(u * 18.0) % 2 == 0:
					fx.dust(p - Vector3(0, 1.2, 0), 1, 0.6, Color(0.5, 0.85, 0.4, 0.5))
			else:
				h.reach.clear()
			_wind("heroi", F * 46, delta, 45.0)
		"nave":
			# a turma quase bate nele: ele dá um tonneau em volta da nave
			var f := 20.0 + u * 40.0
			var c := _p(0, 235.0 + 2.0 * sin(u * 2.0), f)
			var tilt := 0.22 * sin(u * 2.6)
			_clouds(_alt(f) - B.y + 214.0, -40.0, u, 1.5)
			sets["nave"].global_transform = Transform3D(Basis.looking_at(F + Vector3(0, 0.06 * cos(u * 2.0), 0), Vector3.UP).rotated(F, tilt), c)
			_on_ship("tavo", Vector3(0, 0.62, -0.9))
			_on_ship("zuca", Vector3(0.65, 0.62, 0.7), -1.5)
			_on_ship("mirel", Vector3(-0.5, 0.62, 1.4), 0.6)
			var a := lerpf(-0.6, 5.4, smoothstep(0.0, 1.0, k))
			var p := c + R * cos(a) * 4.4 + Vector3(0, sin(a) * 2.7 + 2.6, 0) + F * lerpf(-7.0, 7.0, k)
			_fly("heroi", p, F * 52 + (R * -sin(a) + Vector3(0, cos(a), 0)) * 9.0, a - PI * 0.5)
			cast["zuca"].gaze = p
			cast["mirel"].gaze = p
			_look(c + R * (5.0 + 2.2 * sin(k * PI)) + Vector3(0, 2.6, 0) + F * lerpf(-14.0, 12.5, smoothstep(0.35, 1.0, k)), c.lerp(p, 0.3) + Vector3(0, 0.8, 0), 60.0, 0.12 * sin(u * 2.0), 0.07)
			_wind("heroi", F * 52, delta)
		"sahra":
			# corrida: ela no chão, ele no ar; ela olha para ele, ri e passa
			var lead := lerpf(-3.4, 5.4, smoothstep(0.25, 0.95, k))
			var f := 10.0 + u * 34.0
			var q := _g(1.3, f + lead)
			cast["sahra"].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), q)
			var p := _g(-0.9, f, 1.9 + 0.2 * sin(u * 3.0))
			_fly("heroi", p, F * 34, 0.25 * sin(u * 2.0))
			cast["sahra"].gaze = p if k < 0.7 else Vector3.INF
			h.gaze = q + Vector3(0, 1.4, 0)
			_look(_g(lerpf(5.0, 2.4, s), f + lerpf(1.5, 10.0, s), 1.0), _g(0.4, f + lead * 0.5, 1.15), 50.0, -0.08, 0.06)
			if int(u * 26.0) % 2 == 0:
				fx.dust(q - F * 0.6, 2, 1.0)
			_wind("sahra", F * 40, delta, 50.0)
		"brann":
			# o padeiro arremessa um pão do tamanho de uma casa; ele atravessa de punho fechado
			var hit := BEAT * 5.0
			var f := 40.0 + u * 52.0
			var p := _p(0, 7.0, f)
			_fly("heroi", p, F * 52, u * 5.0 if u > hit - 0.4 else 0.0)
			h.reach = {"r": [p + F * 2.2 + R * 0.1, 1.0, null, null, 1.0]}
			var fh := 40.0 + hit * 52.0 + 2.0
			cast["brann"].global_position = _g(2.0, fh + 34.0)
			if not props.is_empty() and is_instance_valid(props[0]):
				var e := clampf(u / hit, 0.0, 1.0)
				props[0].global_transform = Transform3D(Basis(R, u * 3.0) * Basis.from_scale(Vector3.ONE * 1.7), _p(1.0 * (1.0 - e), 7.0 + 9.0 * sin(e * PI), lerpf(fh + 34.0, fh, e)))
			if _at(u, hit, "pao"):
				var at := _p(0, 7.0, fh)
				props[0].queue_free()
				props.clear()
				for q in 26:
					var m := _mesh(func(st): w._blob(st, Vector3.ZERO, Vector3.ONE * randf_range(0.18, 0.7), Color(0.98, 0.86, 0.6) if q % 3 else Color(0.8, 0.52, 0.24), 6, 4))
					m.global_position = at
					m.set_meta("v", F * randf_range(4, 40) + Vector3(randf_range(-16, 16), randf_range(-8, 16), randf_range(-16, 16)))
					props.append(m)
				fx.shake(0.9)
				fx.sound("heavy", 0.8)
				_pop(0.75)
			elif done.has("pao"):
				for m in props:
					var v: Vector3 = m.get_meta("v")
					v.y -= 22.0 * delta
					m.set_meta("v", v)
					m.global_position += v * delta
					m.rotate_y(delta * 7.0)
			_look(p + R * lerpf(1.7, -2.0, s) + Vector3(0, lerpf(-0.5, 0.8, s), 0) - F * lerpf(3.2, -3.8, smoothstep(0.55, 0.95, k)), p + F * lerpf(6.0, 0.0, smoothstep(0.5, 0.9, k)), 62.0, 0.15 * sin(u * 2.0), 0.08)
			_wind("heroi", F * 52, delta)
		"ilha":
			# respiro: vista de cima da ilha, ele é um risco passando lá embaixo
			var c: Vector3 = sets["ilha"].global_position
			_clouds(188.0, 5.0, u, 2.2)
			sets["ilha"].global_position = _p(0, 205.0 + 0.5 * sin(u * 1.5), 120)
			for q in ["luma", "nhara"]:
				cast[q].global_position.y = c.y + 0.72
			var f := 60.0 + u * 34.0
			var p := _p(-6.5 + 2.2 * u, 204.5 + 5.0 * sin(k * PI), f)
			_fly("heroi", p, F * 34 + R * 5.0 + Vector3(0, 26.0 * cos(k * PI), 0), -0.5)
			for q in ["luma", "nhara"]:
				cast[q].gaze = p
			_look(c + F * lerpf(-3.4, -4.4, s) + R * lerpf(-5.2, 1.0, s) + Vector3(0, 2.2, 0), c + R * lerpf(-1.8, -1.6, s) + Vector3(0, 1.95, 0) - F * 6.0, 56.0, 0.03)
			if _at(u, 0.9, "petala"):
				fx.dust(c - F * 5 + Vector3(0, 2, 0), 18, 5.0, Color(1.0, 0.65, 0.8, 0.9))
		"ravel":
			# ele surge do outro lado, no mesmo ritmo; os dois se encaram e aceleram juntos
			_clouds(296.0, -48.0, u, 1.4)
			var f := u * 48.0
			var near := smoothstep(0.0, 0.45, k)
			var p := _p(-1.0, 310.0, f)
			var q := _p(lerpf(13.0, 1.15, near), 310.0 + lerpf(9.0, 0.15, near) + 0.2 * sin(u * 2.3), f + 0.3)
			_fly("heroi", p, F * 48, -0.2 * near)
			_fly("ravel", q, F * 48, lerpf(1.0, 0.25, near))
			h.gaze = q + F * 0.8 if k > 0.3 else Vector3.INF
			cast["ravel"].gaze = p + F * 0.8 if k > 0.3 else Vector3.INF
			_look(_p(lerpf(-2.6, 0.9, s), 310.0 + lerpf(0.9, -0.3, s), f + lerpf(4.4, 2.7, s)), _p(0.1, 310.05, f + 0.5), 46.0, lerpf(0.16, -0.12, s), 0.05)
			_wind("heroi", F * 48, delta)
		"gigante":
			# freia: atrás da montanha há alguém do tamanho dela
			var p := _p(0, 46.0, 6.0 * (1.0 - exp(-u * 3.0)))
			h.global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), p)
			cast["nox"].global_position = _p(-3.2, 47.0 + 0.3 * sin(u * 2.0), 24.0 - 2.0 * u)
			_look(p - F * lerpf(3.4, 11.0, s) + R * 1.4 + Vector3(0, lerpf(1.6, 0.2, s), 0), p + F * 60 + Vector3(0, lerpf(4.0, 13.0, s), 0), lerpf(50.0, 38.0, s), 0.05, 0.03)
			if h.anim.assigned_animation == "p/fly_brake" and u > 0.8:
				h.play("p/hover", 1.0, false, 0.4)
			if _at(u, 0.3, "ronco"):
				fx.sound("boom", 0.45, 2.0)
				fx.shake(0.7)
		"grito":
			var p := _p(0, 46.0, 6.0)
			h.global_transform = Transform3D(Basis.looking_at(-F, Vector3.UP), p)
			_look(p - F * lerpf(2.6, 0.95, s) + Vector3(0, lerpf(1.0, 1.55, s), 0), p + Vector3(0, 1.5, 0), 48.0, 0.1 * sin(u * 20.0) * k, 0.06)
			if _at(u, 0.05, "luz"):
				_pop(0.8)
				fx.explosion(p + Vector3(0, 1, 0), ac, 1.0)
		"subida":
			# montanha acima, na vertical, com todo mundo atrás
			var d := maxf(30.0, Vector2(peak.x - B.x, peak.z - B.z).length())
			var f := lerpf(d - 260.0, d - 20.0, pow(k, 0.9))
			var p := _p(0, 9.0, f)
			var nx := _p(0, 9.0, f + 6.0)
			var v := (nx - p).normalized()
			_fly("heroi", p, v * 60.0, 0.6 * sin(u * 3.0))
			var p2 := _p(2.3 + 0.5 * sin(u * 2.0), 9.6, f - 2.2)
			_fly("ravel", p2, v * 58.0, -0.5 * sin(u * 2.6))
			var q := _g(-3.4, f - 3.0)
			cast["sahra"].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), q)
			sets["nave"].global_transform = Transform3D(Basis.looking_at(v, Vector3.UP).rotated(v, 0.3 * sin(u * 2.0)), _p(-3.0, 13.0, f - 13.0))
			_on_ship("zuca", Vector3(0.65, 0.62, 0.0), 0.0)
			_look(p + v * lerpf(3.0, 4.6, s) + R * lerpf(-1.6, 1.3, s) + Vector3(0, lerpf(-0.5, 1.5, s), 0), p - v * 1.2 + R * 0.9 * s, 60.0, lerpf(0.25, -0.2, s), 0.08)
			if int(u * 22.0) % 2 == 0:
				fx.dust(q, 2, 1.4)
			_wind("heroi", v * 60.0, delta)
			w.clock = 0.36
		"nuvens":
			# fura as nuvens; em cima da nave, Oskar dorme
			var top := B + Vector3(0, 420, 0)
			var a := lerpf(-0.5, 1.5, s)
			var c := top + Vector3(0, 6.0, 0)
			sets["nave"].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP).rotated(F, 0.1 * sin(u * 1.6)), c)
			_on_ship("tavo", Vector3(0, 0.62, -0.9))
			_on_ship("oskar", Vector3(0.1, 0.62, 1.2), -1.2)
			sets["nuvens"].global_position = top - F * fmod(u * 26.0, 60.0) + F * 20.0
			for q in 2:
				var an := u * 3.4 + PI * q
				var p := c + (R * cos(an) + Vector3(0, sin(an), 0)) * 3.6 + F * (2.0 + 2.0 * sin(u * 1.3 + q))
				_fly(["heroi", "ravel"][q], p, F * 40 + (R * -sin(an) + Vector3(0, cos(an), 0)) * 15.0, an - PI * 0.5)
			_look(c + R * sin(a) * 7.4 - F * cos(a) * 7.8 + Vector3(0, 2.6, 0), c + Vector3(0, 0.9, 0), 58.0, 0.1 * sin(u * 1.4), 0.05)
		"trovao":
			var p := _p(0, 60.0, 0)
			h.global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), p)
			var a := lerpf(0.4, 2.7, s)
			_look(p + R * sin(a) * 4.2 - F * cos(a) * lerpf(4.8, 3.0, s) + Vector3(0, lerpf(-0.8, 1.6, s), 0), p + Vector3(0, 1.1, 0), 58.0, 0.12 * sin(u * 5.0), 0.05)
			fx.charging(p, 0.9, ac, delta)
		"golpe1", "golpe2", "golpe3":
			# três batidas do coração, três golpes no rosto do gigante
			var who: String = "ravel" if n == "golpe2" else "heroi"
			var gi = cast["gigante"]
			# a cada golpe ele tomba mais para trás
			var hitn := int(n.right(1))
			gi.global_position = B + F * (60.0 + 4.0 * hitn + 5.0 * k) - Vector3(0, 78, 0)
			gi.rotation.z = [0.0, 0.10, -0.12, 0.05][hitn] * (0.4 + k)
			var face: Vector3 = gi.bone_at("Head") + Vector3(0, 7.5, 0) - F * 10.5
			var side := 1.0 if n == "golpe2" else -1.0
			var p := face - F * lerpf(1.6, 0.9, minf(u * 6.0, 1.0)) + R * side * 3.0 - Vector3(0, 3.0, 0)
			cast[who].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), p)
			cast[who].anim.seek(minf(0.30 + u * 0.35, 0.52), true)
			if _at(u, 0.0, "poc"):
				fx.impact(p + F * 1.0 + Vector3(0, 1.3, 0), true)
				fx.ring_facing(p + F * 1.2 + Vector3(0, 1.3, 0), F, Color(1, 1, 1, 0.9), 9.0)
				fx.shake(0.9)
			_look(p - F * lerpf(8.0, 10.0, k) + R * side * 3.2 + Vector3(0, [0.2, 2.4, -1.0][hitn - 1], 0), p - R * side * 2.6 + Vector3(0, 2.6, 0), 74.0, side * 0.16, 0.05)
		"peito":
			# contraluz: ele no sol, punho para o alto
			_clouds(306.0, 3.0, u, 1.5)
			var p := _p(0, 330.0, 0)
			h.global_transform = Transform3D(Basis.looking_at(-F, Vector3.UP), p)
			h.reach = {"r": [h.bone_at("upperarm_r") + Vector3(0, 0.52, 0) - F * 0.10 + (h.bone_at("upperarm_r") - h.bone_at("upperarm_l")).normalized() * 0.24, smoothstep(0.0, 0.18, u), null, null, 1.0]}
			_look(p - F * lerpf(1.7, 2.5, s) + R * 0.5 + Vector3(0, 1.15, 0), p + Vector3(0, 1.42, 0), 44.0, 0.05)
		"luta":
			var c := _g(0, 30)
			var a := lerpf(-0.7, 2.3, s)
			_look(c + R * sin(a) * 2.7 - F * cos(a) * 2.7 + Vector3(0, 0.85 + 0.5 * k, 0), c + Vector3(0, 1.2, 0), 54.0, 0.1 * sin(u * 3.0), 0.05)
		"arrasto":
			# leva um chute, risca o chão, crava os pés e volta
			var slide := 24.0 * (1.0 - exp(-u * 2.2))
			var back := smoothstep(1.9, 2.9, u)
			var p := _g(0, 34.0 - slide + 40.0 * back * back)
			h.global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), p)
			if u < 1.7:
				if int(u * 24.0) % 2 == 0:
					fx.dust(p + F * 0.4, 3, 1.4)
				if _at(u, 0.05, "risco"):
					fx.shake(0.7)
				if int(u * 9.0) != int((u - delta) * 9.0) and u < 1.1:
					fx.debris(p, 4, 4.0)
				_look(p - F * lerpf(3.4, 2.2, k) + R * lerpf(1.6, 0.5, k) + Vector3(0, 1.15, 0), p + Vector3(0, 1.05, 0), 56.0, -0.12, 0.05)
			else:
				if _at(u, 1.7, "volta"):
					h.play("p/rush", 1.0, true, 0.1)
					h.feel = "yell"
					h.set_aura(true, ac, 1.0)
					fx.smash_ground(p, 2.6)
					fx.ring(p + Vector3(0, 0.2, 0), ac, 8.0, 0.6)
					_pop(0.5)
				_look(_g(0.7, 34.0 - 20.0 + 9.0 * (u - 1.7), 1.25), p + Vector3(0, 1.1, 0), 64.0, 0.14, 0.08)
		"sumico":
			# teleportes: a cada batida um some e aparece batendo do outro lado
			var n8 := int(u / BEAT)
			if _at(u, n8 * BEAT, "tp%d" % n8):
				var mine := n8 % 2 == 0
				var a := n8 * 2.1
				var c := _p(0, 42.0 + 3.0 * sin(n8 * 1.7), 6.0 * cos(n8 * 1.3))
				var d := R * cos(a) + F * sin(a)
				var x = cast["heroi" if mine else "ravel"]
				var y = cast["ravel" if mine else "heroi"]
				fx.ghost(x, ac if mine else Color(0.8, 0.35, 1.0), 0.35)
				x.global_transform = Transform3D(Basis.looking_at(-d, Vector3.UP), c + d * 0.62)
				y.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), c - d * 0.62)
				x.play("p/" + ["cross", "kick", "hook", "spin", "knee", "upper", "palm", "hammer"][n8 % 8], 1.9, true, 0.0)
				x.anim.advance(0.12)
				y.play("p/block" if n8 % 3 else "p/hurt_gut", 1.4, true, 0.0)
				fx.impact(c + Vector3(0, 1.3, 0), n8 % 4 == 3)
				fx.shake(0.25)
				set_meta("c", c)
				set_meta("d", d)
			var c: Vector3 = get_meta("c")
			var d: Vector3 = get_meta("d")
			var sd := d.cross(Vector3.UP) * (1.0 if n8 % 2 == 0 else -1.0)
			_look(c + sd * 3.1 + d * 0.8 + Vector3(0, 0.6 + 0.4 * sin(n8 * 2.0), 0), c + Vector3(0, 1.15, 0), 56.0, 0.2 * sin(n8 * 2.4), 0.06)
		"onda":
			# junta entre as mãos, segura, e solta: o feixe atravessa o vale e engole o gigante
			var fire := 1.6
			var land := 2.55
			var p := _p(0, 40.0, 0)
			var gi = cast["gigante"]
			var base := Vector2(peak.x - B.x, peak.z - B.z).length() + 120.0
			var back := maxf(0.0, u - land)
			gi.global_transform = Transform3D(Basis.looking_at(-F, Vector3.UP).rotated(R, -0.28 * smoothstep(0.0, 1.0, back)).scaled(Vector3.ONE * 430.0), B + F * (base + 90.0 * back) + Vector3(0, peak.y - B.y - 1.13 * 430.0, 0))
			var chest: Vector3 = gi.bone_at("spine_03") - F * 50.0
			var shiver := R * sin(t * 70.0) * 0.012 * smoothstep(0.3, 1.6, u)
			h.global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), p + shiver)
			var palms: Vector3 = (h.bone_at("hand_l") + h.bone_at("hand_r")) * 0.5
			var ball = props[2]
			var halo = props[3]
			var pulse := 1.0 + 0.10 * sin(t * 47.0)
			if u < fire:
				var g := smoothstep(0.05, fire, u)
				var rad := lerpf(0.06, 0.34, g) if u < 0.85 else lerpf(0.34, 1.15, smoothstep(0.85, fire, u))
				ball.visible = true
				halo.visible = true
				ball.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * rad * pulse), palms)
				halo.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * rad * 2.0 * pulse), palms)
				fx.shake(0.06 + 0.22 * g)
				if int(u * 14.0) != int((u - delta) * 14.0):
					fx.ring_facing(palms, (main.camera.global_position - palms).normalized(), Color(ac.r, ac.g, ac.b, 0.6), rad * 5.0)
				if u < 0.85:
					# de baixo: o rosto dele aceso pela bola que cresce em cima da cabeça
					var q := u / 0.85
					_look(p + F * lerpf(1.75, 1.45, q) + R * 0.55 + Vector3(0, 0.95, 0), p + Vector3(0, 1.78, 0), 52.0, -0.10, 0.02)
				else:
					var q := (u - 0.85) / (fire - 0.85)
					_look(p - F * lerpf(4.6, 3.6, q) - R * 1.9 + Vector3(0, 0.25, 0), p + F * 6.0 + Vector3(0, 2.2, 0), 58.0, 0.10, 0.04)
			else:
				if _at(u, fire, "solta"):
					h.play("p/beam_fire", 0.6, true, 0.0)
					h.feel = "yell"
					h.set_aura(true, ac, 2.0)
					fx.sound("boom", 0.55, 2.0)
					fx.sound("sonic", 0.7, 0.0)
					fx.ring_facing(p + F * 2.0 + Vector3(0, 1.3, 0), F, Color(1, 1, 1, 0.9), 22.0)
					_pop(1.0)
				var from: Vector3 = palms + F * 0.5
				var d := (chest - from).normalized()
				var whole := from.distance_to(chest)
				var run := clampf((u - fire) / (land - fire), 0.0, 1.0)
				var long := maxf(whole * run * run, 14.0)
				var afar := u >= 2.12
				var wide := (118.0 if afar else 70.0) * pulse
				# enquanto anda, a ponta é proporcional ao caminho feito: nunca vira um funil torto
				var tipr := lerpf(9.0, wide, clampf(long / whole, 0.0, 1.0))
				if afar:
					tipr = maxf(tipr, 58.0 * pulse)
				for z in [0, 1, 5, 6]:
					props[z].visible = (z > 4) == afar
					props[z].global_transform = Transform3D(Basis(R * tipr, d * long, R.cross(d) * tipr), from + d * long * 0.5)
				ball.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.5 * pulse), from + d * 0.8)
				halo.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * 2.6 * pulse), from + d * 0.8)
				var hit = props[4]
				hit.visible = true
				var blast := smoothstep(0.0, 1.3, back)
				hit.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * (tipr * 1.25 if back <= 0.0 else lerpf(80.0, 620.0, blast * blast))), from + d * long)
				gi.visible = blast < 0.42
				fx.shake(0.45)
				if int(u * 12.0) != int((u - delta) * 12.0) and run < 1.0:
					fx.ring_facing(from + d * long * 0.7, d, Color(1, 1, 1, 0.8), tipr * 1.9)
				if u < 2.12:
					# de trás do ombro: o feixe toma a tela
					var q := (u - fire) / 0.52
					_look(p - F * lerpf(3.0, 7.5, q) + R * lerpf(2.2, 4.2, q) + Vector3(0, lerpf(1.2, 0.4, q), 0), from + d * 40.0, 66.0, -0.12, 0.09)
				elif u < 2.78:
					# de lado e de longe: ele é um ponto, o feixe é maior que a serra
					var q := (u - 2.12) / 0.66
					var mid := from + d * whole * 0.52
					_look(mid + R * whole * lerpf(0.80, 0.74, q) + Vector3(0, whole * 0.10, 0), mid, 66.0, 0.05, 2.0)
				else:
					if _at(u, 2.78, "engole"):
						gi.feel = "shout"
						fx.sound("boom", 0.4, 4.0)
						_pop(0.6)
					var q := (u - 2.78) / 1.1
					_look(chest - F * lerpf(560.0, 780.0, q) - R * 260.0 - Vector3(0, 60.0, 0), chest + Vector3(0, 30.0, 0), 62.0, 0.10, 3.0)
					white.color.a = maxf(white.color.a, smoothstep(0.62, 1.0, q))
		"ione":
			# silêncio: ela põe o terceiro prato, cobre, e olha um risco no céu
			var cut := 1.55
			var bt: Transform3D = sets["barraca"].global_transform
			if u < cut:
				var e := smoothstep(0.1, 1.0, u)
				var hand := bt * Vector3(0.29, lerpf(1.32, 1.05, e), 0.12)
				if props.size() == 3:
					var cl := _mesh(func(st): w._blob(st, Vector3.ZERO, Vector3(0.185, 0.07, 0.185), Color(0.82, 0.2, 0.16), 14, 6))
					props.append(cl)
				props[3].global_position = bt * Vector3(0.29, lerpf(1.26, 1.01, e), 0.12)
				cast["ione"].reach = {"l": [hand + F * 0.06 + Vector3(0, 0.03, 0), 1.0, -F * 0.75 - Vector3(0, 0.5, 0), Vector3(0, 1, 0) - F * 0.4, 0.55]}
				cast["ione"].gaze = hand
				_look(bt * Vector3(lerpf(-0.5, -0.1, k), 1.62, 1.75), bt * Vector3(0.02, 1.2, 0), 46.0, 0.0, 0.01)
			else:
				if _at(u, cut, "risco"):
					cast["ione"].reach.clear()
					var m := MeshInstance3D.new()
					m.mesh = fx._sphere(0.8)
					m.material_override = fx._mat(Color(1, 1, 1, 1))
					main.add_child(m)
					props.append(m)
					fx.sound("sonic", 1.4, -16.0)
				var v := u - cut
				var star := _g(0, 0) - F * 120 + R * lerpf(60.0, -50.0, v / 1.4) + Vector3(0, 27.0 + 5.0 * v, 0)
				props[-1].global_position = star
				if int(t * 60.0) % 2 == 0:
					fx.streak(star, R * -30.0)
				cast["ione"].gaze = star
				_look(_g(0.75, 2.5, 1.62), _g(0.0, -6.0, 2.5), 50.0, 0.0, 0.01)
		"juntos":
			# todo mundo na mesma direção: por cima, por baixo, correndo e na nave
			var f := u * 26.0
			var i := 0
			for q in ["sahra", "brann", "luma", "nhara", "trombeta"]:
				var x: float = [1.6, -2.2, 3.6, -4.2, 0.0][i]
				cast[q].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), _g(x, f + [2.4, 0.6, -0.4, -1.4, -2.2][i]))
				i += 1
			_fly("heroi", _p(-0.5, 3.4 + 0.3 * sin(u * 3), f + 3.6), F * 30, 0.3 * sin(u * 2.4))
			_fly("ravel", _p(2.4, 4.3, f + 1.6), F * 30, -0.3 * sin(u * 2.0))
			sets["nave"].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP).rotated(F, 0.12 * sin(u * 2.0)), _p(-4.6, 6.6, f - 2.5))
			_on_ship("tavo", Vector3(0, 0.62, -0.9))
			_on_ship("zuca", Vector3(0.6, 0.62, 0.4), 0.0)
			_on_ship("mirel", Vector3(-0.6, 0.62, 1.2), 0.0)
			_look(_p(lerpf(4.2, -2.4, s), lerpf(1.0, 2.6, s), f + lerpf(9.5, 10.5, s)), _p(-0.6, 2.9, f), 62.0, lerpf(0.12, -0.1, s), 0.07)
			if int(u * 20.0) % 2 == 0:
				fx.dust(_g(0, f - 2), 3, 5.0)
		"infinito":
			# raspando nos planetas
			var z := -u * 215.0
			var p := SKY + Vector3(sin(u * 2.4) * 7.0, cos(u * 1.9) * 4.0, z)
			_fly("heroi", p, Vector3(cos(u * 2.4) * 17.0, -sin(u * 1.9) * 8.0, -80.0), -0.9 * cos(u * 2.4))
			_look(p + Vector3(lerpf(2.4, -2.2, s), lerpf(0.9, -0.7, s), lerpf(4.4, 3.4, s)), p + Vector3(sin(u * 2.4 + 0.5) * 3.0, 0, -14), 76.0, 0.3 * sin(u * 2.4), 0.06)
			_wind("heroi", Vector3(0, 0, -80), delta, 80.0)
			for q in orbs.size():
				orbs[q].rotation.y = t * 0.2
		"bonito":
			# parados pela primeira vez: sentados na asa, comendo, olhando o sol
			_clouds(306.0, 4.0, u, 1.5)
			sets["nave"].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP).rotated(F, 0.03 * sin(u * 1.4)), _p(0, 324.0 + 0.25 * sin(u * 1.3), 0))
			_on_ship("heroi", Vector3(0.5, 0.42, -2.9), 0.1)
			_on_ship("zuca", Vector3(-0.35, 0.42, -3.0), -0.1)
			_on_ship("mirel", Vector3(-1.1, 0.42, -2.7), -0.25)
			_on_ship("ravel", Vector3(1.35, 0.62, -1.6), 0.0)
			_on_ship("tavo", Vector3(-0.2, 0.62, -0.6), 0.0)
			_look(_p(lerpf(-4.6, -3.2, s), 325.9, lerpf(-0.6, -1.6, s)), _p(0.7, 325.0, 5.0), 50.0, 0.0, 0.03)
			w.clock = lerpf(GOLD - 0.004, GOLD + 0.004, k)
		"queda":
			# Ravel cai de costas, com a mão estendida
			var v = cast["ravel"]
			var y := 300.0 - u * 16.0
			var p := B + Vector3(0, y, 0)
			var b := Basis.looking_at(Vector3.UP, F).rotated(Vector3.UP, u * 0.25)
			v.global_transform = Transform3D(b, p)
			var hd: Vector3 = v.bone_at("Head") + b * Vector3(0, 0, 0)
			var tp: Vector3 = b.y
			var e: Vector3 = hd + tp * 0.1
			var c := e + Vector3(0, lerpf(4.2, 1.7, smoothstep(0.0, 0.85, k)), 0) + R * 0.1
			main.camera.fov = 48.0
			main.camera.global_position = c
			main.camera.look_at(e, tp)
			v.gaze = c
			v.reach = {"r": [v.bone_at("upperarm_r") + Vector3(0, 0.62, 0) + tp * 0.1, smoothstep(0.35, 0.9, k), null, null, 0.12]}
			if int(t * 40.0) % 2 == 0 and n == "queda":
				fx.streak(p + Vector3(0, -6, 0), Vector3(0, 24, 0))
		"mao1":
			# o herói mergulha atrás dele
			var p := B + Vector3(0, 300.0 - u * 40.0, 0)
			_fly("heroi", p, Vector3(0, -1, 0) + F * 0.1, 0.0, F)
			h.reach = {"r": [p + Vector3(0, -2.4, 0) + F * 0.15, 1.0, null, null, 0.12]}
			_look(p + Vector3(0, -2.35, 0) + F * 0.45 + R * 0.35, p + Vector3(0, -0.7, 0), 56.0, 0.15, 0.03)
		"mao3":
			# um agarra o antebraço do outro: as mãos chegam abertas, batem, fecham, e o tranco puxa os dois
			var c := B + Vector3(0, 280.0, 0)
			var near := smoothstep(0.0, 0.14, u)                  # chegada
			var grip := smoothstep(0.12, 0.22, u)                 # dedos fechando
			var pull := smoothstep(0.22, 0.6, u) * 0.10 + sin(clampf((u - 0.22) * 13.0, 0.0, PI)) * 0.05
			var gap := lerpf(0.30, 0.0, near)
			var up := Vector3.UP
			var v = cast["ravel"]
			v.global_transform = Transform3D(Basis.looking_at(up, F), c + Vector3(0, -0.46 + pull * 0.4, 0) - F * 1.34)
			h.global_transform = Transform3D(Basis.looking_at(-up, F), c + Vector3(0, 0.46 + pull, 0) - F * 1.34)
			# punhos lado a lado, palma contra palma, cada mão passando do punho do outro
			var mid := c + up * (pull * 0.6)
			v.reach = {"r": [mid - up * (0.035 + gap) - F * 0.036, 1.0, up, -F, lerpf(0.08, 0.78, grip)]}
			var out: Vector3 = (v.bone_at("upperarm_l") - v.bone_at("upperarm_r")).normalized()
			v.reach["l"] = [v.bone_at("upperarm_l") + out * 0.26 - F * 0.36 - up * 0.12, 1.0, null, null, 0.2]
			var oth: Vector3 = (h.bone_at("upperarm_l") - h.bone_at("upperarm_r")).normalized()
			h.reach = {"l": [h.bone_at("upperarm_l") + oth * 0.24 - F * 0.38 + up * 0.10, 1.0, null, null, 0.3], "r": [mid + up * (0.035 + gap) + F * 0.036, 1.0, -up, F, lerpf(0.08, 0.78, grip)]}
			if _at(u, 0.13, "agarra"):
				fx.sound("hit", 0.8, -4.0)
				fx.ring_facing(mid, R, Color(1, 1, 1, 0.7), 1.1)
				fx.shake(0.35)
			if u < 0.62:
				_look(mid + R * lerpf(1.25, 0.85, u / 0.62) + F * 0.3, mid, 38.0, 0.08, 0.012)
			else:
				# os dois se encaram por cima do aperto: ele sorri, e o Ravel entende
				if _at(u, 0.62, "olhar"):
					v.feel = "happy"
					h.feel = "happy"
				var q := (u - 0.62) / 1.28
				var eyes: Vector3 = (h.bone_at("Head") + v.bone_at("Head")) * 0.5
				_look(eyes + R * lerpf(1.42, 1.08, q) - F * 0.16, eyes - F * lerpf(0.12, 0.03, q), 44.0, 0.10, 0.012)
		"mao2":
			# contato visual: os olhos do Ravel, os olhos dele
			var c := B + Vector3(0, 284.0 - u * 6.0, 0)
			var up := Vector3.UP
			var v = cast["ravel"]
			v.global_transform = Transform3D(Basis.looking_at(up, F), c - F * 1.34)
			h.global_transform = Transform3D(Basis.looking_at(-up, F), c + up * 2.2 - F * 1.34)
			v.reach = {"r": [v.bone_at("upperarm_r") + up * 0.7, 1.0, null, null, 0.1]}
			h.reach = {"r": [h.bone_at("upperarm_r") - up * 0.7, 1.0, null, null, 0.1]}
			var one: bool = k < 0.5
			var who = v if one else h
			var sg := 1.0 if one else -1.0
			var q := fmod(k * 2.0, 1.0)
			var e: Vector3 = who.bone_at("Head") + F * 0.050 + up * sg * 0.10
			main.camera.fov = 27.0
			main.camera.global_position = e + up * sg * lerpf(0.56, 0.36, smoothstep(0.0, 1.0, q)) + R * 0.06
			main.camera.look_at(e, F)
			if int(t * 40.0) % 2 == 0:
				fx.streak(e - F * 0.8 + R * randf_range(-1.5, 1.5) - up * 4.0, Vector3(0, 24, 0))
		"entrega":
			# pousa derrapando, sem ar, e estende a marmita para quem está assistindo
			var stopk := 1.0 - exp(-u * 3.2)
			var p := _g(0, lerpf(2.0, -9.0, stopk))
			var land := smoothstep(0.0, 0.5, u)
			h.global_transform = Transform3D(Basis.looking_at(-F, Vector3.UP), p + Vector3(0, 1.8 * (1.0 - land), 0))
			if u < 0.8 and int(u * 24.0) % 2 == 0:
				fx.dust(p, 3, 1.4)
			if _at(u, 0.75, "ufa"):
				h.play("p/calm", 1.6, false, 0.4)
				h.feel = "happy"
			var give := smoothstep(0.85, 1.35, u)
			var m := p - F * lerpf(0.30, 0.52, give) + Vector3(0, lerpf(0.98, 1.17, give), 0)
			sets["marmita"].visible = u > 0.6
			sets["marmita"].global_transform = Transform3D(Basis.looking_at(F, Vector3.UP), m)
			h.reach = {"r": [m - R * 0.17 + F * 0.05, smoothstep(0.5, 0.9, u), -F, -R, 0.4], "l": [m + R * 0.17 + F * 0.05, smoothstep(0.5, 0.9, u), -F, R, 0.4]}
			h.gaze = main.camera.global_position
			var away := smoothstep(1.4, 3.3, u)
			_look(_g(lerpf(0.25, 0.0, away), lerpf(-10.75, -15.2, away), lerpf(1.42, 1.55, away)), _g(0, -9, lerpf(1.42, 1.75, away)), 48.0, 0.0, 0.015)
			_logo(u - 2.3, 1.35, 0.24)
			w.clock = lerpf(0.292, 0.31, k)
