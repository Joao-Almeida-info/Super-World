extends RefCounted
# Objetos de que as falas falam. Frente do objeto = +Z, para quem está olhando.
# meta: r/l = onde cada mão segura; at = lugar em relação ao peito; zoom = distância do close; ver = de onde olhar
const S_PLAIN = preload("res://shaders/plain.gdshader")
const S_LINE = preload("res://shaders/traco_solto.gdshader")
const PAPER := Color(0.97, 0.94, 0.85)
const INK := Color(0.16, 0.13, 0.22)
const WOOD := Color(0.55, 0.36, 0.20)
const STEEL := Color(0.62, 0.66, 0.74)
const GOLD := Color(1.0, 0.78, 0.24)


static func _m(c: Color, line := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = S_PLAIN
	m.set_shader_parameter("color", c)
	if line:
		var l := ShaderMaterial.new()
		l.shader = S_LINE
		m.next_pass = l
	return m


# junta numa malha só as peças simples de um móvel: mesa, copo e banco viram um desenho em vez de vinte
const S_COR = preload("res://shaders/plain_cor.gdshader")
static func funde(n: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sai := []
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var m = x.material_override
		if not m is ShaderMaterial or m.shader != S_PLAIN or m.next_pass == null or x.mesh == null or x.get_child_count() > 0 or not x.visible:
			continue
		var t: Transform3D = x.transform
		var p = x.get_parent()
		while p != n and p is Node3D:
			t = p.transform * t
			p = p.get_parent()
		var c: Color = m.get_shader_parameter("color")
		var nb := t.basis.inverse().transposed()
		for s in x.mesh.get_surface_count():
			var a: Array = x.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ix = a[Mesh.ARRAY_INDEX]
			for i in (ix if ix != null and not ix.is_empty() else range(vs.size())):
				st.set_color(c)
				st.set_normal((nb * ns[i]).normalized())
				st.add_vertex(t * vs[i])
		sai.append(x)
	if sai.size() < 2:
		return null
	for x in sai:
		x.get_parent().remove_child(x)
		x.queue_free()
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = S_COR
	var l := ShaderMaterial.new()
	l.shader = S_LINE
	mat.next_pass = l
	mi.material_override = mat
	n.add_child(mi)
	return mi


static func _add(n: Node3D, mesh: Mesh, at: Vector3, c: Color, turn := Vector3.ZERO, size := Vector3.ONE, line := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _m(c, line)
	mi.position = at
	mi.rotation = turn
	mi.scale = size
	n.add_child(mi)
	return mi


static func _box(n: Node3D, at: Vector3, s: Vector3, c: Color, turn := Vector3.ZERO, line := true) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	return _add(n, b, at, c, turn, Vector3.ONE, line)


static func _ball(n: Node3D, at: Vector3, r: Vector3, c: Color, line := true) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 18
	s.rings = 9
	return _add(n, s, at, c, Vector3.ZERO, r, line)


static func _tube(n: Node3D, at: Vector3, r0: float, r1: float, h: float, c: Color, turn := Vector3.ZERO, line := true) -> MeshInstance3D:
	var s := CylinderMesh.new()
	s.bottom_radius = r0
	s.top_radius = r1
	s.height = h
	s.radial_segments = 22
	return _add(n, s, at, c, turn, Vector3.ONE, line)


static func _ring(n: Node3D, at: Vector3, r: float, w: float, c: Color, turn := Vector3.ZERO) -> MeshInstance3D:
	var s := TorusMesh.new()
	s.inner_radius = r - w
	s.outer_radius = r + w
	s.rings = 24
	s.ring_segments = 8
	return _add(n, s, at, c, turn)


# texto escrito no objeto; "h" é a altura da letra em metros
static func _text(n: Node3D, t: String, at: Vector3, h: float, c := INK, turn := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font_size = 64
	l.pixel_size = h / 64.0
	l.outline_size = 0
	l.modulate = c
	l.shaded = false
	l.double_sided = false
	l.position = at
	l.rotation = turn
	l.line_spacing = -6.0
	n.add_child(l)
	return l


static func _sheet(n: Node3D, w: float, h: float, c := PAPER) -> void:
	_box(n, Vector3.ZERO, Vector3(w, h, 0.006), c)
	n.set_meta("r", Vector3(-w * 0.5, -h * 0.40, 0.0))
	n.set_meta("l", Vector3(w * 0.5, -h * 0.40, 0.0))


static func _lines(n: Node3D, w: float, from: float, count: int, gap := 0.022) -> void:
	for i in count:
		var k: float = w * [0.78, 0.66, 0.74, 0.52][i % 4]
		_box(n, Vector3((k - w * 0.78) * 0.5, from - i * gap, 0.0045), Vector3(k, 0.004, 0.001), Color(0.45, 0.43, 0.52), Vector3.ZERO, false)


# menino de luva enorme, de olho roxo, rindo
static func _foto(n: Node3D) -> void:
	_box(n, Vector3(0, 0.022, 0.0036), Vector3(0.126, 0.118, 0.001), Color(0.62, 0.78, 0.72), Vector3.ZERO, false)
	_box(n, Vector3(0, -0.022, 0.0042), Vector3(0.126, 0.030, 0.001), Color(0.80, 0.66, 0.45), Vector3.ZERO, false)
	_ball(n, Vector3(0, -0.006, 0.0048), Vector3(0.020, 0.026, 0.001), Color(0.95, 0.95, 0.98), false)
	_ball(n, Vector3(0, 0.038, 0.0056), Vector3(0.026, 0.027, 0.001), Color(0.62, 0.50, 0.78), false)
	for q in [[-0.018, 0.060], [-0.006, 0.066], [0.007, 0.067], [0.018, 0.060]]:
		_ball(n, Vector3(q[0], q[1], 0.0052), Vector3(0.011, 0.012, 0.001), Color(0.92, 0.92, 0.98), false)
	_ball(n, Vector3(0.010, 0.042, 0.0066), Vector3(0.009, 0.008, 0.001), Color(0.36, 0.22, 0.48), false)
	for x in [-0.010, 0.010]:
		_ball(n, Vector3(x, 0.042, 0.0074), Vector3(0.0032, 0.0042, 0.0006), INK, false)
	_ball(n, Vector3(0, 0.025, 0.0070), Vector3(0.013, 0.007, 0.0008), Color(0.55, 0.12, 0.16), false)
	_box(n, Vector3(-0.003, 0.029, 0.0080), Vector3(0.015, 0.004, 0.0006), Color.WHITE, Vector3.ZERO, false)
	for x in [-1.0, 1.0]:
		_ball(n, Vector3(0.036 * x, 0.006, 0.0062), Vector3(0.022, 0.022, 0.001), Color(0.85, 0.16, 0.14), false)

# como a mão pega: [jeito, ponto da direita, ponto da esquerda]
# folha = dedos por trás do papel; base = por baixo; haste = punho fechado em volta; palma = em cima da mão aberta
const GRIP := {
	"formulario": ["folha", Vector3(-0.131, -0.170, 0), Vector3(0.131, -0.170, 0)],
	"mapa": ["folha", Vector3(-0.176, -0.115, 0), Vector3(0.176, -0.115, 0)],
	"plano": ["folha", Vector3(-0.306, -0.200, 0), Vector3(0.306, -0.200, 0)],
	"cartaz": ["folha", Vector3(-0.156, -0.210, 0), Vector3(0.156, -0.210, 0)],
	"etiqueta": ["folha", Vector3(-0.136, -0.090, 0), Vector3(0.136, -0.090, 0)],
	"recibo": ["folha", Vector3(-0.081, -0.115, 0), Vector3(0.081, -0.115, 0)],
	"recado": ["folha", Vector3(-0.086, -0.077, 0), Vector3(0.086, -0.077, 0)],
	"bilhete": ["folha", Vector3(-0.081, -0.072, 0), Vector3(0.081, -0.072, 0)],
	"foto": ["folha", Vector3(-0.071, -0.107, 0), Vector3(0.071, -0.107, 0)],
	"rifa": ["folha", Vector3(-0.116, -0.087, 0), Vector3(0.116, -0.087, 0)],
	"senha": ["folha", Vector3(-0.012, -0.083, 0), null],
	"convite": ["folha", Vector3(-0.082, -0.098, 0), null],
	"carta": ["folha", Vector3(-0.082, -0.093, 0), null],
	"ingresso": ["folha", Vector3(-0.068, -0.066, 0), null],
	"caderno": ["folha", Vector3(-0.155, -0.105, 0), Vector3(0.155, -0.105, 0)],
	"pao": ["haste", Vector3(0, -0.12, 0), null],
	"cacos": ["base", Vector3(-0.055, -0.012, 0), Vector3(0.055, -0.012, 0)],
	"placa": ["haste", Vector3(0, -0.20, 0), null],
	"cebolinha": ["haste", Vector3(0, -0.10, 0), null],
	"colher": ["haste", Vector3(0, -0.09, 0), null],
	"microfone": ["haste", Vector3(0, -0.06, 0), null],
	"garrafa": ["haste", Vector3(0, -0.05, 0), null],
	"enxada": ["haste", Vector3(0, -0.02, 0), null],
	"rojao": ["haste", Vector3(0, -0.06, 0), null],
	"cafe": ["haste", Vector3(-0.010, -0.005, 0), null],
	"macaneta": ["palma", Vector3(0, -0.055, 0), null],
	"moedas": ["palma", Vector3(0, 0.040, 0), null],
	"moedas3": ["palma", Vector3(0, 0.040, 0), null],
	"pau": ["haste", Vector3(0, 0.0, 0), null],
	"pau_meio": ["haste", Vector3(0, 0.0, 0), null],
	"campainha": ["palma", Vector3(0, -0.018, 0), null],
	"feijoada": ["base", Vector3(-0.075, -0.030, 0), Vector3(0.075, -0.030, 0)],
	"prato": ["base", Vector3(-0.075, -0.030, 0), Vector3(0.075, -0.030, 0)],
	"panela": ["alca", Vector3(-0.205, 0.012, 0), Vector3(0.205, 0.012, 0)],
	"travesseiro": ["abraco", Vector3(-0.10, -0.03, 0.085), Vector3(0.10, -0.06, 0.085)],
	"taca": ["haste", Vector3(-0.012, -0.07, 0), null],
	"marmita": ["base", Vector3(-0.09, -0.062, 0), Vector3(0.09, -0.062, 0)],
}


static func make(id: String) -> Node3D:
	var n := _make(id)
	var k := id.get_slice("=", 0)
	if GRIP.has(k) and GRIP[k][1] != null and not n.has_meta("bone"):
		n.set_meta("grip", GRIP[k][0])
		n.set_meta("r", GRIP[k][1])
		n.remove_meta("l")
		if GRIP[k][2] != null:
			n.set_meta("l", GRIP[k][2])
	return n


static func _make(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = "objeto"
	var k := id.get_slice("=", 0)
	var arg := id.get_slice("=", 1) if id.contains("=") else ""
	n.set_meta("id", k)
	n.set_meta("at", Vector3(0.0, 1.30, 0.36))
	n.set_meta("r", Vector3.ZERO)
	n.set_meta("zoom", 0.62)
	match k:
		"formulario":
			_box(n, Vector3(0, 0, -0.008), Vector3(0.27, 0.36, 0.010), WOOD)
			_sheet(n, 0.24, 0.32)
			_box(n, Vector3(0, 0.168, 0.006), Vector3(0.09, 0.028, 0.014), STEEL)
			_text(n, "COPA ESTRONDO", Vector3(0, 0.122, 0.005), 0.024, Color(0.75, 0.14, 0.12))
			_text(n, "ficha de inscrição", Vector3(0, 0.098, 0.005), 0.013)
			_lines(n, 0.24, 0.066, 7 if arg == "" else 2)
			_text(n, "Assinatura:", Vector3(-0.058, -0.062, 0.005), 0.014)
			_box(n, Vector3(0.0, -0.094, 0.005), Vector3(0.19, 0.003, 0.001), INK, Vector3.ZERO, false)
			if arg == "assinado":
				_text(n, "xxx", Vector3(0.012, -0.082, 0.006), 0.030, Color(0.12, 0.20, 0.70), Vector3(0, 0, 0.12))
				_text(n, "Contato: Ione\nNÃO LIGAR DEPOIS DAS 9", Vector3(0, -0.020, 0.0062), 0.0165, Color(0.75, 0.14, 0.12))
		"mapa":
			_sheet(n, 0.36, 0.25, Color(0.93, 0.83, 0.60))
			for q in [[-0.09, 0.04, 0.05, 0.030], [0.07, -0.03, 0.07, 0.040], [0.02, 0.075, 0.03, 0.018]]:
				_ball(n, Vector3(q[0], q[1], 0.003), Vector3(q[2], q[3], 0.002), Color(0.52, 0.70, 0.40), false)
			for i in 6:
				_box(n, Vector3(-0.10 + i * 0.034, 0.03 - i * 0.012, 0.0062), Vector3(0.017, 0.005, 0.001), Color(0.75, 0.14, 0.12), Vector3(0, 0, -0.34), false)
			_text(n, "X", Vector3(0.105, -0.045, 0.0066), 0.055, Color(0.75, 0.14, 0.12))
		"senha":
			_sheet(n, 0.10, 0.13)
			_text(n, "SENHA", Vector3(0, 0.042, 0.005), 0.017)
			_text(n, arg, Vector3(0, -0.012, 0.005), 0.066, Color(0.75, 0.14, 0.12))
			n.set_meta("r", Vector3(-0.02, -0.07, 0))
			n.remove_meta("l")
			n.set_meta("at", Vector3(-0.13, 1.42, 0.36))
			n.set_meta("zoom", 0.36)
		"placa":
			_box(n, Vector3(0, 0.02, 0), Vector3(0.34, 0.24, 0.022), Color(0.16, 0.14, 0.18))
			_text(n, "SENHA", Vector3(0, 0.098, 0.013), 0.034, Color(1.0, 0.92, 0.80))
			_text(n, arg, Vector3(0, -0.005, 0.013), 0.150, Color(1.0, 0.30, 0.22))
			_tube(n, Vector3(0, -0.17, 0), 0.014, 0.014, 0.16, WOOD)
			n.set_meta("r", Vector3(0, -0.20, 0))
			n.set_meta("at", Vector3(-0.20, 1.52, 0.34))
		"maquininha":
			_box(n, Vector3(0, 0.50, 0), Vector3(0.12, 1.0, 0.12), STEEL.darkened(0.35))
			_box(n, Vector3(0, 1.10, 0), Vector3(0.34, 0.34, 0.24), Color(0.82, 0.20, 0.16))
			_box(n, Vector3(0, 1.02, 0.13), Vector3(0.16, 0.03, 0.02), Color(0.08, 0.07, 0.10))
			_box(n, Vector3(0, 0.965, 0.15), Vector3(0.09, 0.09, 0.004), PAPER, Vector3(0.3, 0, 0))
			_text(n, "RETIRE\nSUA SENHA", Vector3(0, 1.17, 0.125), 0.045, Color.WHITE)
			n.set_meta("zoom", 1.35)
			n.set_meta("ver", Vector3(0, 1.08, 0))
		"cebolinha":
			for i in 9:
				var a := (i - 4) * 0.075
				_tube(n, Vector3(sin(a) * 0.17, 0.10, 0.012 * (i % 3 - 1)), 0.008, 0.005, 0.34, Color(0.30, 0.68, 0.26).lightened(0.05 * (i % 3)), Vector3(0, 0, -a * 1.3), i % 2 == 0)
				_tube(n, Vector3(sin(a) * 0.03, -0.09, 0.012 * (i % 3 - 1)), 0.010, 0.008, 0.07, Color(0.95, 0.97, 0.88), Vector3(0, 0, -a * 0.6))
			_ring(n, Vector3(0, -0.02, 0), 0.030, 0.007, Color(0.80, 0.22, 0.18))
			n.set_meta("r", Vector3(0, -0.05, 0))
			n.set_meta("at", Vector3(-0.16, 1.34, 0.36))
			n.set_meta("zoom", 0.75)
		"panela", "capacete":
			var up := k == "panela"
			var s := 1.0 if up else -1.0
			_tube(n, Vector3(0, 0, 0), 0.142 if up else 0.150, 0.150 if up else 0.142, 0.17, STEEL)
			_ring(n, Vector3(0, 0.085 * s, 0), 0.150, 0.009, STEEL.lightened(0.2))
			for x in [-1.0, 1.0]:
				_ring(n, Vector3(0.168 * x, 0.040 * s, 0), 0.032, 0.009, STEEL.darkened(0.4), Vector3(PI * 0.5, 0, 0))
			if up:
				_tube(n, Vector3(0, 0.077, 0), 0.138, 0.138, 0.012, Color(0.93, 0.58, 0.18), Vector3.ZERO, false)
				for q in [[0.05, 0.03], [-0.06, 0.05], [0.0, -0.06]]:
					_ball(n, Vector3(q[0], 0.086, q[1]), Vector3(0.022, 0.010, 0.022), Color(0.98, 0.86, 0.52), false)
				n.set_meta("r", Vector3(-0.185, 0.01, 0))
				n.set_meta("l", Vector3(0.185, 0.01, 0))
				n.set_meta("at", Vector3(0, 1.24, 0.40))
				n.set_meta("zoom", 0.9)
				n.set_meta("dir", Vector3(0, 0.55, 1))
			else:
				# de cabeça para baixo, com a sopa escorrendo e o nome da dona no fundo
				_text(n, "IONE", Vector3(0, 0.0865, -0.026), 0.070, INK, Vector3(-PI * 0.5, 0, 0))
				_text(n, "devolve, Tavo", Vector3(0, 0.0865, 0.040), 0.032, Color(0.75, 0.14, 0.12), Vector3(-PI * 0.5, 0, 0))
				for q in [[1.15, 0.07], [-1.0, 0.11], [-1.7, 0.10], [2.2, 0.12]]:
					_ball(n, Vector3(sin(q[0]) * 0.146, -0.085 - q[1] * 0.45, cos(q[0]) * 0.146), Vector3(0.013, q[1] * 0.55, 0.009), Color(0.93, 0.58, 0.18), false)
				n.set_meta("bone", "Head")
				n.set_meta("at", Vector3(0, 1.795, 0.0))
				n.set_meta("zoom", 0.62)
				n.set_meta("dir", Vector3(0, 1.0, 0.42))
				n.remove_meta("r")
		"plano":
			_sheet(n, 0.62, 0.42, Color(0.24, 0.42, 0.72))
			_text(n, "O PLANO (37 PASSOS)", Vector3(0, 0.175, 0.005), 0.034, Color.WHITE)
			for i in 37:
				var p := Vector3(-0.255 + (i % 8) * 0.073, 0.112 - (i / 8) * 0.066, 0.0055)
				_text(n, str(i + 1), p, 0.024, Color(1.0, 0.95, 0.70) if i != 1 else Color(1.0, 0.80, 0.20))
			_ring(n, Vector3(-0.182, 0.112, 0.005), 0.024, 0.002, Color(1.0, 0.35, 0.25), Vector3(PI * 0.5, 0, 0))
			for x in [-0.31, 0.31]:
				_tube(n, Vector3(x, 0, 0), 0.014, 0.014, 0.44, PAPER)
			n.set_meta("at", Vector3(0, 1.24, 0.40))
			n.set_meta("zoom", 0.95)
		"convite":
			_box(n, Vector3.ZERO, Vector3(0.24, 0.16, 0.010), GOLD)
			_box(n, Vector3(0, 0, 0.006), Vector3(0.21, 0.13, 0.002), Color(0.98, 0.93, 0.78), Vector3.ZERO, false)
			_text(n, "COPA ESTRONDO", Vector3(0, 0.040, 0.0078), 0.020, Color(0.55, 0.12, 0.40))
			_text(n, "GRANDE FINAL", Vector3(0, 0.008, 0.0078), 0.027, Color(0.75, 0.14, 0.12))
			_text(n, "Umbra. Traje: qualquer um", Vector3(0, -0.028, 0.0078), 0.012)
			n.set_meta("r", Vector3(-0.115, -0.085, 0))
			n.set_meta("at", Vector3(-0.10, 1.40, 0.38))
			n.set_meta("zoom", 0.5)
		"etiqueta":
			_sheet(n, 0.28, 0.20, Color(0.90, 0.78, 0.56))
			_text(n, "Remetente: UMBRA", Vector3(-0.036, 0.074, 0.005), 0.015)
			_text(n, "FRÁGIL", Vector3(-0.038, 0.034, 0.005), 0.046, Color(0.75, 0.14, 0.12))
			_text(n, "não chacoalhar", Vector3(-0.038, 0.002, 0.005), 0.018)
			_text(n, "não deixar no frio. gosta de música", Vector3(0, -0.040, 0.005), 0.0145, Color(0.15, 0.22, 0.60))
			# o desenho do bebê
			_ball(n, Vector3(0.090, 0.020, 0.003), Vector3(0.030, 0.030, 0.002), Color(1.0, 0.90, 0.76), false)
			for x in [-0.011, 0.011]:
				_ball(n, Vector3(0.090 + x, 0.024, 0.0052), Vector3(0.0035, 0.0045, 0.001), INK, false)
			_ball(n, Vector3(0.090, 0.008, 0.0052), Vector3(0.008, 0.004, 0.001), Color(0.80, 0.25, 0.25), false)
			_ball(n, Vector3(0.090, -0.016, 0.003), Vector3(0.020, 0.014, 0.002), Color(0.60, 0.75, 0.95), false)
			for i in 3:
				_box(n, Vector3(0.083 + i * 0.007, 0.055, 0.004), Vector3(0.002, 0.014, 0.001), INK, Vector3(0, 0, 0.3 - 0.3 * i), false)
			n.set_meta("zoom", 0.46)
		"queijo":
			_tube(n, Vector3(0, 0, -0.16), 0.46, 0.46, 0.22, Color(1.0, 0.80, 0.26), Vector3(PI * 0.5, 0, 0))
			_ring(n, Vector3(0, 0, -0.05), 0.455, 0.035, Color(0.86, 0.52, 0.14), Vector3(PI * 0.5, 0, 0))
			for h in [[-0.30, 0.12, 0.05], [0.28, 0.20, 0.06], [0.27, -0.20, 0.055], [-0.24, -0.26, 0.04], [0.02, 0.33, 0.04]]:
				_ball(n, Vector3(h[0], h[1], -0.048), Vector3(h[2], h[2], 0.008), Color(0.80, 0.56, 0.12), false)
			n.set_meta("bone", "Head")
			n.set_meta("at", Vector3(0, 1.69, 0.0))
			n.remove_meta("r")
		"travesseiro":
			_ball(n, Vector3.ZERO, Vector3(0.23, 0.17, 0.085), Color(0.50, 0.66, 0.95))
			for x in [-1.0, 1.0]:
				for y in [-1.0, 1.0]:
					_ball(n, Vector3(0.175 * x, 0.12 * y, 0), Vector3(0.050, 0.045, 0.035), Color(0.50, 0.66, 0.95))
			for i in 5:
				_ball(n, Vector3(-0.14 + i * 0.07, 0.05 * (1 if i % 2 == 0 else -1), 0.078), Vector3(0.018, 0.018, 0.010), Color(1.0, 0.95, 0.75), false)
			n.set_meta("r", Vector3(-0.12, -0.02, 0.09))
			n.set_meta("l", Vector3(0.12, -0.05, 0.09))
			n.set_meta("at", Vector3(0, 1.22, 0.27))
		"feijoada", "prato":
			_tube(n, Vector3.ZERO, 0.07, 0.14, 0.055, Color(0.96, 0.95, 0.92))
			_tube(n, Vector3(0, 0.022, 0), 0.125, 0.125, 0.012, Color(0.20, 0.10, 0.09) if k == "feijoada" else Color(0.93, 0.58, 0.18), Vector3.ZERO, false)
			if k == "feijoada":
				_ball(n, Vector3(0.06, 0.035, 0.0), Vector3(0.052, 0.034, 0.060), Color(0.98, 0.97, 0.93), false)
				for q in [[-0.05, 0.04], [-0.03, -0.05], [-0.08, -0.01]]:
					_ball(n, Vector3(q[0], 0.034, q[1]), Vector3(0.022, 0.013, 0.016), Color(0.62, 0.24, 0.18), false)
				_ball(n, Vector3(0.0, 0.038, 0.072), Vector3(0.030, 0.018, 0.018), Color(0.26, 0.58, 0.22), false)
			n.set_meta("r", Vector3(-0.13, -0.01, 0))
			n.set_meta("l", Vector3(0.13, -0.01, 0))
			n.set_meta("at", Vector3(0, 1.25, 0.40))
			n.set_meta("zoom", 0.62)
			n.set_meta("dir", Vector3(0, 0.75, 1))
		"microfone":
			_tube(n, Vector3(0, -0.04, 0), 0.013, 0.018, 0.17, Color(0.10, 0.09, 0.12), Vector3(0.45, 0, 0))
			_ball(n, Vector3(0, 0.052, 0.040), Vector3(0.033, 0.036, 0.033), STEEL)
			_ring(n, Vector3(0, 0.030, 0.030), 0.024, 0.004, GOLD, Vector3(0.45, 0, 0))
			n.set_meta("r", Vector3(0, -0.06, -0.02))
			n.set_meta("at", Vector3(-0.045, 1.50, 0.215))
		"placar":
			for x in [-0.95, 0.95]:
				_box(n, Vector3(x, 1.0, 0), Vector3(0.12, 2.0, 0.12), WOOD)
			_box(n, Vector3(0, 1.85, 0), Vector3(2.4, 1.15, 0.12), Color(0.12, 0.13, 0.20))
			_text(n, "VORATH", Vector3(-0.60, 2.18, 0.066), 0.20, Color(1.0, 0.85, 0.35))
			_text(n, "VOCÊ", Vector3(0.62, 2.18, 0.066), 0.20, Color(0.75, 0.90, 1.0))
			_text(n, "31", Vector3(-0.60, 1.74, 0.066), 0.62, Color(1.0, 0.35, 0.25))
			_text(n, arg if arg != "" else "0", Vector3(0.62, 1.74, 0.066), 0.62, Color(1.0, 0.35, 0.25))
			_text(n, "x", Vector3(0, 1.74, 0.066), 0.30, Color.WHITE)
			n.set_meta("zoom", 3.6)
			n.set_meta("ver", Vector3(0, 1.75, 0))
		"taca":
			_tube(n, Vector3(0, 0.10, 0), 0.050, 0.120, 0.20, GOLD)
			_tube(n, Vector3(0, -0.04, 0), 0.016, 0.022, 0.10, GOLD)
			_tube(n, Vector3(0, -0.11, 0), 0.085, 0.060, 0.045, WOOD.darkened(0.4))
			for x in [-1.0, 1.0]:
				_ring(n, Vector3(0.115 * x, 0.11, 0), 0.050, 0.010, GOLD, Vector3(PI * 0.5, 0, 0))
			_text(n, "COPA\nESTRONDO", Vector3(0, 0.125, 0.105), 0.032, Color(0.45, 0.22, 0.05))
			n.set_meta("r", Vector3(-0.05, -0.05, 0))
			n.set_meta("l", Vector3(0.05, -0.05, 0))
			n.set_meta("at", Vector3(0, 1.36, 0.36))
			n.set_meta("zoom", 0.8)
		"pau", "pau_meio":
			var L := 0.92 if k == "pau" else 0.50
			for i in 5:
				_tube(n, Vector3(0.006 * sin(i * 2.1), -0.10 + L * (i + 0.5) / 5.0, 0.005 * cos(i * 1.7)), 0.027 - 0.0015 * i, 0.028 - 0.0015 * i, L / 5.0 + 0.004, Color(0.47, 0.32, 0.19).darkened(0.05 * (i % 2)))
			_tube(n, Vector3(0.026, 0.20, 0.0), 0.005, 0.012, 0.06, Color(0.42, 0.28, 0.16), Vector3(0, 0, -0.9))
			if k == "pau_meio":
				for q in [[-0.012, 0.05], [0.010, 0.09], [0.0, 0.035]]:
					_tube(n, Vector3(q[0], -0.10 + L + q[1] * 0.4, 0), 0.0, 0.009, q[1], Color(0.80, 0.62, 0.40), Vector3.ZERO, false)
			n.set_meta("at", Vector3(-0.18, 1.25, 0.32))
		"campainha":
			# a campainha da bicicleta do Beto
			_tube(n, Vector3(0, -0.010, 0), 0.034, 0.030, 0.014, STEEL.darkened(0.35))
			_ball(n, Vector3(0, 0.0, 0), Vector3(0.036, 0.030, 0.036), Color(0.86, 0.88, 0.92))
			_ball(n, Vector3(0, 0.031, 0), Vector3(0.006, 0.005, 0.006), STEEL.darkened(0.4), false)
			_box(n, Vector3(0.040, -0.006, 0.010), Vector3(0.030, 0.007, 0.010), STEEL.darkened(0.2), Vector3(0, -0.3, 0))
			n.set_meta("at", Vector3(-0.10, 1.28, 0.40))
			n.set_meta("zoom", 0.40)
			n.set_meta("dir", Vector3(0, 0.6, 1))
		"moedas3":
			for q in [[-0.026, 0.0, 0.004], [0.024, 0.005, 0.010], [0.0, 0.010, -0.022]]:
				_tube(n, Vector3(q[0] * 1.3, q[1] + 0.05, q[2] * 1.3), 0.024, 0.024, 0.006, GOLD, Vector3(0.10, 0, 0.08))
			n.set_meta("at", Vector3(-0.10, 1.26, 0.40))
			n.set_meta("zoom", 0.46)
			n.set_meta("dir", Vector3(0, 0.9, 1))
		"brann":
			# o cartaz que ele arranca do mural
			_sheet(n, 0.30, 0.42, Color(0.88, 0.80, 0.62))
			_text(n, "PROCURA-SE", Vector3(0, 0.172, 0.005), 0.040, Color(0.58, 0.10, 0.09))
			_ball(n, Vector3(0, 0.035, 0.003), Vector3(0.074, 0.084, 0.003), Color(0.40, 0.36, 0.34), false)
			for x in [-0.027, 0.027]:
				_box(n, Vector3(x, 0.046, 0.0068), Vector3(0.022, 0.006, 0.001), INK, Vector3.ZERO, false)
			_text(n, "BRANN", Vector3(0, -0.090, 0.005), 0.050)
			_text(n, "RANK SS", Vector3(0, -0.145, 0.005), 0.036, Color(0.58, 0.10, 0.09))
			n.set_meta("zoom", 0.80)
		"lista":
			_sheet(n, 0.20, 0.27, Color(0.86, 0.78, 0.60))
			_text(n, "Procura-se:\nmenino de Umbra.\n\nNão chora.", Vector3(0, 0.035, 0.005), 0.0235, Color(0.20, 0.12, 0.10))
			_lines(n, 0.20, -0.075, 2)
			n.set_meta("zoom", 0.55)
		"cartaz":
			_sheet(n, 0.32, 0.44, Color(0.93, 0.84, 0.62))
			_text(n, "PROCURA-SE", Vector3(0, 0.178, 0.005), 0.042, Color(0.70, 0.12, 0.10))
			_ball(n, Vector3(0, 0.040, 0.003), Vector3(0.062, 0.076, 0.003), Color(0.93, 0.70, 0.52), false)
			for i in 7:
				_tube(n, Vector3((i - 3) * 0.020, 0.116 - 0.004 * absi(i - 3), 0.004), 0.014, 0.0, 0.060, Color(0.20, 0.28, 0.62), Vector3(0, 0, -(i - 3) * 0.24), false)
			for x in [-0.024, 0.024]:
				_ball(n, Vector3(x, 0.050, 0.0068), Vector3(0.008, 0.010, 0.001), INK, false)
				# o bigode, desenhado por alguém
				_ball(n, Vector3(x * 0.85, 0.012, 0.0072), Vector3(0.026, 0.010, 0.001), Color(0.08, 0.06, 0.08), false).rotation.z = -signf(x) * 0.35
				_ball(n, Vector3(x * 2.0, 0.018, 0.0072), Vector3(0.010, 0.007, 0.001), Color(0.08, 0.06, 0.08), false)
			_text(n, "coração barulhento", Vector3(0, -0.078, 0.005), 0.024)
			_text(n, "PAGA-SE BEM", Vector3(0, -0.118, 0.005), 0.034, Color(0.70, 0.12, 0.10))
			_text(n, "Barão Vorath", Vector3(0, -0.168, 0.005), 0.020)
			n.set_meta("zoom", 0.80)
		"carta":
			_box(n, Vector3.ZERO, Vector3(0.24, 0.15, 0.008), Color(1.0, 0.88, 0.90))
			for x in [-1.0, 1.0]:
				_box(n, Vector3(0.058 * x, 0.030, 0.0046), Vector3(0.150, 0.003, 0.001), Color(0.78, 0.45, 0.52), Vector3(0, 0, 0.62 * x), false)
				_ball(n, Vector3(0.010 * x, 0.000, 0.006), Vector3(0.014, 0.014, 0.003), Color(0.90, 0.15, 0.25), false)
			_tube(n, Vector3(0, -0.014, 0.006), 0.0, 0.021, 0.026, Color(0.90, 0.15, 0.25), Vector3.ZERO, false)
			n.set_meta("r", Vector3(-0.12, -0.02, 0))
			n.set_meta("at", Vector3(-0.10, 1.38, 0.38))
			n.set_meta("zoom", 0.5)
		"recibo":
			_sheet(n, 0.17, 0.25)
			_text(n, "RECIBO", Vector3(0, 0.095, 0.005), 0.026, Color(0.75, 0.14, 0.12))
			_text(n, "1 vaca\n(usada)", Vector3(0, 0.030, 0.005), 0.030)
			_lines(n, 0.17, -0.030, 3)
			_text(n, "Os Cobradores", Vector3(0, -0.102, 0.005), 0.015)
			n.set_meta("zoom", 0.5)
		"caderno":
			# o caderno de fiado
			for x in [-1.0, 1.0]:
				_box(n, Vector3(0.082 * x, 0, -0.006), Vector3(0.165, 0.225, 0.010), Color(0.60, 0.16, 0.14), Vector3(0, -0.10 * x, 0))
				_box(n, Vector3(0.080 * x, 0, 0.002), Vector3(0.150, 0.210, 0.010), PAPER, Vector3(0, -0.10 * x, 0), false)
			_text(n, "FIADO", Vector3(-0.080, 0.085, 0.010), 0.020, Color(0.75, 0.14, 0.12), Vector3(0, 0.10, 0))
			_text(n, "2.314 pratos\n1 porta\n1 telhado\n1 cama", Vector3(-0.080, 0.010, 0.010), 0.0165, INK, Vector3(0, 0.10, 0))
			_text(n, "FALTAM", Vector3(0.080, 0.050, 0.010), 0.016, INK, Vector3(0, -0.10, 0))
			_text(n, "112\nanos", Vector3(0.080, -0.015, 0.010), 0.040, Color(0.75, 0.14, 0.12), Vector3(0, -0.10, 0))
			n.set_meta("at", Vector3(0, 1.28, 0.36))
			n.set_meta("zoom", 0.55)
		"pao":
			_ball(n, Vector3.ZERO, Vector3(0.052, 0.20, 0.048), Color(0.86, 0.58, 0.26))
			for i in 4:
				_ball(n, Vector3(0, 0.12 - i * 0.075, 0.038), Vector3(0.032, 0.012, 0.014), Color(0.97, 0.82, 0.54), false).rotation.z = 0.5
			n.set_meta("at", Vector3(-0.16, 1.36, 0.34))
			n.set_meta("zoom", 0.6)
		"cacos":
			for q in [[-0.055, 0.0, 0.02, 0.4], [0.050, 0.012, 0.0, -0.7], [0.0, 0.026, 0.035, 1.6], [0.01, 0.030, -0.035, 2.6]]:
				_tube(n, Vector3(q[0], q[1], q[2]), 0.062, 0.070, 0.010, Color(0.96, 0.95, 0.92), Vector3(0.16, q[3], 0.14), true).mesh.radial_segments = 3
			n.set_meta("at", Vector3(0, 1.20, 0.38))
			n.set_meta("zoom", 0.6)
			n.set_meta("dir", Vector3(0, 0.8, 1))
		"bilhete":
			_sheet(n, 0.17, 0.12, Color(1.0, 0.97, 0.80))
			_box(n, Vector3(0, 0, 0.0035), Vector3(0.002, 0.118, 0.001), Color(0.86, 0.80, 0.60), Vector3.ZERO, false)
			_ring(n, Vector3(0.055, -0.035, 0.0036), 0.015, 0.0012, Color(0.80, 0.52, 0.22), Vector3(PI * 0.5, 0, 0))
			_text(n, arg, Vector3(0, 0.006, 0.0055), 0.0165, Color(0.15, 0.22, 0.60), Vector3(0, 0, 0.03))
			n.set_meta("zoom", 0.50)
		"foto":
			_sheet(n, 0.15, 0.19, Color(0.98, 0.96, 0.90))
			_foto(n)
			if arg != "":
				_text(n, "Vorath, primeira luta", Vector3(0, -0.056, 0.0050), 0.0125, Color(0.15, 0.22, 0.60), Vector3(0, 0, 0.02))
				_text(n, "Perdeu e riu.", Vector3(0, -0.076, 0.0050), 0.0125, Color(0.15, 0.22, 0.60), Vector3(0, 0, 0.02))
			n.set_meta("zoom", 0.50)
			n.set_meta("ver", Vector3(0, -0.03, 0))
			n.set_meta("r", Vector3(-0.075, 0.0, 0.0))
			n.set_meta("l", Vector3(0.075, 0.0, 0.0))
		"moedas":
			for q in [[-0.026, 0.0, 0.0], [0.024, 0.006, 0.006], [0.0, 0.012, -0.024], [0.014, 0.018, 0.018], [-0.010, 0.024, 0.004]]:
				_tube(n, Vector3(q[0] * 1.4, q[1] + 0.05, q[2] * 1.3), 0.027, 0.027, 0.006, GOLD, Vector3(0.10, 0, 0.08))
			n.set_meta("at", Vector3(-0.10, 1.26, 0.40))
			n.set_meta("zoom", 0.46)
			n.set_meta("dir", Vector3(0, 0.9, 1))
		"marmita":
			_box(n, Vector3(0, 0, 0), Vector3(0.24, 0.10, 0.17), Color(0.78, 0.80, 0.84))
			_box(n, Vector3(0, 0.055, 0), Vector3(0.25, 0.014, 0.18), Color(0.90, 0.92, 0.95))
			for x in [0.0, PI * 0.5]:
				_box(n, Vector3(0, 0.004, 0), Vector3(0.255 if x == 0.0 else 0.185, 0.125, 0.045), Color(0.82, 0.18, 0.15), Vector3(0, x, 0), false)
			_ball(n, Vector3(0, 0.080, 0), Vector3(0.028, 0.022, 0.028), Color(0.82, 0.18, 0.15))
			for x in [-1.0, 1.0]:
				_ball(n, Vector3(0.045 * x, 0.082, 0), Vector3(0.036, 0.016, 0.022), Color(0.90, 0.24, 0.20))
			_box(n, Vector3(0.075, 0.066, 0.055), Vector3(0.075, 0.003, 0.055), Color(1.0, 0.97, 0.80), Vector3(0, 0.3, 0), false)
			n.set_meta("r", Vector3(-0.12, -0.03, 0))
			n.set_meta("l", Vector3(0.12, -0.03, 0))
			n.set_meta("at", Vector3(0, 1.22, 0.36))
			n.set_meta("zoom", 0.62)
			n.set_meta("dir", Vector3(0, 0.6, 1))
		"ingresso":
			_box(n, Vector3.ZERO, Vector3(0.20, 0.095, 0.005), Color(0.98, 0.80, 0.50))
			for i in 7:
				_box(n, Vector3(0.055, -0.040 + i * 0.0135, 0.003), Vector3(0.002, 0.007, 0.001), INK, Vector3.ZERO, false)
			_text(n, "GRANDE CORRIDA", Vector3(-0.022, 0.026, 0.004), 0.0155, Color(0.75, 0.14, 0.12))
			_text(n, "Tavo", Vector3(-0.022, 0.000, 0.004), 0.030, Color(0.15, 0.22, 0.60))
			_text(n, "lugar guardado", Vector3(-0.022, -0.028, 0.004), 0.0125)
			_text(n, "1", Vector3(0.078, 0.0, 0.004), 0.045, Color(0.75, 0.14, 0.12))
			n.set_meta("r", Vector3(-0.09, -0.035, 0))
			n.set_meta("at", Vector3(-0.10, 1.36, 0.38))
			n.set_meta("zoom", 0.40)
		"macaneta":
			_tube(n, Vector3(0, 0, 0), 0.036, 0.036, 0.010, GOLD, Vector3(PI * 0.5, 0, 0))
			_tube(n, Vector3(0, 0, 0.03), 0.010, 0.010, 0.06, GOLD, Vector3(PI * 0.5, 0, 0))
			_ball(n, Vector3(0, 0, 0.066), Vector3(0.033, 0.030, 0.024), GOLD)
			# o pedaço da porta que veio junto
			_box(n, Vector3(0.012, 0.01, -0.018), Vector3(0.13, 0.10, 0.024), WOOD, Vector3(0, 0, 0.3))
			_box(n, Vector3(-0.03, -0.03, -0.018), Vector3(0.09, 0.07, 0.022), WOOD, Vector3(0, 0, -0.5))
			n.set_meta("r", Vector3(-0.06, -0.03, -0.01))
			n.set_meta("at", Vector3(-0.10, 1.34, 0.38))
			n.set_meta("zoom", 0.46)
		"cafe":
			_tube(n, Vector3(0, 0, 0), 0.045, 0.045, 0.09, Color(0.92, 0.94, 0.98))
			_tube(n, Vector3(0, 0.043, 0), 0.039, 0.039, 0.006, Color(0.26, 0.14, 0.08), Vector3.ZERO, false)
			_ring(n, Vector3(0.056, 0.0, 0), 0.024, 0.006, Color(0.92, 0.94, 0.98), Vector3(PI * 0.5, 0, 0))
			_tube(n, Vector3(0, -0.012, 0), 0.0465, 0.0465, 0.012, Color(0.20, 0.34, 0.75), Vector3.ZERO, false)
			n.set_meta("r", Vector3(-0.045, 0, 0))
			n.set_meta("at", Vector3(-0.08, 1.28, 0.36))
			n.set_meta("zoom", 0.45)
			n.set_meta("dir", Vector3(0, 0.6, 1))
		"visor":
			for i in 11:
				var a := (i - 5) * 0.26
				_box(n, Vector3(sin(a) * 0.115, 0, cos(a) * 0.128), Vector3(0.036, 0.048, 0.012), Color(1.0, 0.22, 0.18), Vector3(0, a, 0), false)
				_box(n, Vector3(sin(a) * 0.112, 0, cos(a) * 0.124), Vector3(0.038, 0.064, 0.010), Color(0.10, 0.10, 0.14), Vector3(0, a, 0), false)
			n.set_meta("bone", "Head")
			n.set_meta("at", Vector3(0, 1.712, 0.004))
			n.remove_meta("r")
		"recado":
			_sheet(n, 0.18, 0.13)
			_text(n, "LEVARAM\nA IONE", Vector3(0, 0.0, 0.005), 0.034, Color(0.60, 0.10, 0.10))
			n.set_meta("zoom", 0.42)
		"sacola":
			_box(n, Vector3(0, -0.15, 0), Vector3(0.30, 0.28, 0.13), Color(0.85, 0.30, 0.42))
			for i in 3:
				_box(n, Vector3(-0.09 + i * 0.09, -0.15, 0.067), Vector3(0.030, 0.28, 0.002), Color(0.98, 0.90, 0.75), Vector3.ZERO, false)
			_ring(n, Vector3(0, 0.0, 0), 0.075, 0.008, Color(0.60, 0.18, 0.28), Vector3(PI * 0.5, 0, 0))
			for q in [[-0.08, 0.02], [0.02, 0.045], [0.09, 0.015]]:
				_tube(n, Vector3(q[0], q[1], 0), 0.016, 0.022, 0.10, Color(0.40, 0.70, 0.30), Vector3(0, 0, -q[0] * 2.0))
			n.set_meta("r", Vector3(0, 0.075, 0))
			n.set_meta("at", Vector3(-0.20, 1.22, 0.36))
			n.set_meta("zoom", 0.9)
		"corneta":
			_tube(n, Vector3(0, 0, 0.10), 0.012, 0.012, 0.30, GOLD, Vector3(PI * 0.5, 0, 0))
			_tube(n, Vector3(0, 0, 0.29), 0.012, 0.075, 0.11, GOLD, Vector3(PI * 0.5, 0, 0))
			_ring(n, Vector3(0, -0.032, 0.10), 0.040, 0.009, GOLD, Vector3(0, 0, PI * 0.5))
			n.set_meta("r", Vector3(0, -0.03, 0.08))
			n.set_meta("at", Vector3(-0.10, 1.42, 0.24))
			n.set_meta("zoom", 0.8)
		"colher":
			_tube(n, Vector3(0, -0.04, 0), 0.006, 0.008, 0.16, STEEL)
			_ball(n, Vector3(0, 0.065, 0), Vector3(0.024, 0.034, 0.010), STEEL.lightened(0.2))
			_ball(n, Vector3(0, 0.072, 0.008), Vector3(0.018, 0.022, 0.012), Color(0.99, 0.97, 0.92), false)
			n.set_meta("r", Vector3(0, -0.08, 0))
			n.set_meta("at", Vector3(-0.12, 1.42, 0.32))
			n.set_meta("zoom", 0.4)
		"rifa":
			_sheet(n, 0.24, 0.15, Color(0.99, 0.90, 0.55))
			_text(n, "RIFA", Vector3(0, 0.045, 0.005), 0.038, Color(0.75, 0.14, 0.12))
			_text(n, "1 peru", Vector3(0, 0.006, 0.005), 0.030)
			_text(n, "ganhadora: Selma", Vector3(0, -0.045, 0.005), 0.019, Color(0.15, 0.22, 0.60))
			n.set_meta("zoom", 0.46)
		"garrafa":
			_tube(n, Vector3(0, -0.03, 0), 0.042, 0.042, 0.17, Color(0.72, 0.62, 0.20))
			_tube(n, Vector3(0, 0.075, 0), 0.042, 0.015, 0.05, Color(0.72, 0.62, 0.20))
			_tube(n, Vector3(0, 0.115, 0), 0.016, 0.016, 0.03, Color(0.85, 0.25, 0.20))
			_box(n, Vector3(0, -0.03, 0.040), Vector3(0.062, 0.075, 0.006), PAPER)
			_text(n, "ÁGUA?", Vector3(0, -0.03, 0.044), 0.022)
			n.set_meta("r", Vector3(-0.03, -0.10, -0.01))
			n.set_meta("at", Vector3(-0.15, 1.38, 0.36))
			n.set_meta("zoom", 0.5)
		"enxada":
			_tube(n, Vector3(0, -0.10, 0), 0.016, 0.016, 1.35, WOOD)
			_box(n, Vector3(0, 0.56, 0.08), Vector3(0.20, 0.022, 0.18), STEEL, Vector3(0.35, 0, 0))
			n.set_meta("r", Vector3(0, -0.02, 0))
			n.set_meta("at", Vector3(-0.30, 1.16, 0.26))
			n.set_meta("zoom", 1.4)
		"rojao":
			_tube(n, Vector3(0, -0.10, 0), 0.007, 0.007, 0.34, WOOD)
			_tube(n, Vector3(0, 0.10, 0), 0.030, 0.030, 0.15, Color(0.86, 0.20, 0.18))
			_tube(n, Vector3(0, 0.205, 0), 0.034, 0.0, 0.06, GOLD)
			_ring(n, Vector3(0, 0.10, 0), 0.030, 0.004, Color.WHITE)
			n.set_meta("r", Vector3(0, -0.06, 0))
			n.set_meta("at", Vector3(-0.17, 1.40, 0.34))
			n.set_meta("zoom", 0.75)
		"arvore":
			# quebrada no meio, com a copa caída do lado
			_tube(n, Vector3(0, 0.45, 0), 0.26, 0.20, 0.9, WOOD.darkened(0.15))
			for i in 7:
				var a := i * TAU / 7.0
				_tube(n, Vector3(cos(a) * 0.12, 0.98, sin(a) * 0.12), 0.065, 0.0, 0.20 + 0.09 * (i % 3), Color(0.86, 0.68, 0.44), Vector3(sin(a) * 0.12, 0, -cos(a) * 0.12))
			_tube(n, Vector3(1.05, 0.26, -0.1), 0.19, 0.12, 1.5, WOOD.darkened(0.15), Vector3(0, 0, -1.45))
			for q in [[1.85, 0.50, 0.0, 0.60], [2.25, 0.42, 0.4, 0.48], [2.2, 0.62, -0.45, 0.50]]:
				_ball(n, Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], Color(0.28, 0.56, 0.24))
			n.set_meta("zoom", 3.3)
			n.set_meta("ver", Vector3(0.75, 0.65, 0))
		"pedra":
			# partida, com a mão de alguém bem no meio
			_ball(n, Vector3(0, 0.55, -0.25), Vector3(0.80, 0.68, 0.45), Color(0.56, 0.55, 0.60))
			_box(n, Vector3(0, 0.62, 0.06), Vector3(1.0, 0.80, 0.30), Color(0.60, 0.59, 0.64), Vector3(-0.06, 0, 0.05))
			var c := Color(0.20, 0.19, 0.25)
			_ball(n, Vector3(0, 0.60, 0.215), Vector3(0.085, 0.095, 0.012), c, false)
			for i in 5:
				var a: float = [-1.15, -0.38, -0.08, 0.20, 0.50][i]
				var l: float = [0.105, 0.150, 0.165, 0.152, 0.125][i]
				_ball(n, Vector3(sin(a) * l, 0.60 + cos(a) * l, 0.216), Vector3(0.022, 0.062, 0.010), c, false).rotation.z = -a
			for q in [[0.24, 0.72, 0.5], [-0.24, 0.50, 0.7], [0.18, 0.40, -0.8], [-0.20, 0.78, -0.6]]:
				_box(n, Vector3(q[0], q[1], 0.214), Vector3(0.26, 0.014, 0.004), c, Vector3(0, 0, q[2]), false)
			n.set_meta("zoom", 1.7)
			n.set_meta("ver", Vector3(0, 0.62, 0.2))
	return n
