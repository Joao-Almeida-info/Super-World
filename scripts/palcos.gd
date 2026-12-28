extends RefCounted
# Cenários das cenas filmadas. Tudo vira uma malha só, com a cor no vértice: um desenho por cenário.
var st: SurfaceTool
var n: Node3D
var rng := RandomNumberGenerator.new()
const O = preload("res://scripts/objetos.gd")


static func faz(nome: String) -> Callable:
	return func(F): load("res://scripts/palcos.gd").new()._faz(nome, F)


func _faz(nome: String, F) -> void:
	rng.seed = 11
	n = Node3D.new()
	F.add_child(n)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	call(nome)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	mi.material_override = m
	n.add_child(mi)


func cx(at: Vector3, s: Vector3, c: Color, turn := Vector3.ZERO, varia := 0.10) -> void:
	var b := Basis.from_euler(turn)
	c = c.darkened(rng.randf() * varia)
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.LEFT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var q: Array = []
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			q.append(at + b * ((f[0] + f[1] * k[1] + f[2] * k[0]) * s * 0.5))
		var nn: Vector3 = b * f[0]
		var ord := [0, 1, 2, 0, 2, 3] if (q[1] - q[0]).cross(q[2] - q[0]).dot(nn) < 0.0 else [0, 2, 1, 0, 3, 2]
		for i in ord:
			# o pé da parede e os cantos juntam sombra
			st.set_color(c.darkened(0.16 * (1.0 - smoothstep(0.0, 0.5, q[i].y))))
			st.set_normal(nn)
			st.add_vertex(q[i])


# cilindro em pé, de poucos lados
func tubo(at: Vector3, r0: float, r1: float, h: float, c: Color, lados := 10) -> void:
	for i in lados:
		var a := TAU * i / lados
		var b := TAU * (i + 1) / lados
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(b), 0, sin(b))
		var up := Vector3(0, h * 0.5, 0)
		for f in [[at + u * r0 - up, at + u * r1 + up, at + v * r1 + up], [at + u * r0 - up, at + v * r1 + up, at + v * r0 - up], [at + up, at + v * r1 + up, at + u * r1 + up]]:
			var nn: Vector3 = (u + v).normalized() if f[0] != at + up else Vector3.UP
			var ord := [0, 1, 2] if (f[1] - f[0]).cross(f[2] - f[0]).dot(nn) < 0.0 else [0, 2, 1]
			for k in ord:
				st.set_color(c)
				st.set_normal(nn)
				st.add_vertex(f[k])


func luz(at: Vector3, c: Color, e: float, raio: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.add_to_group("lampada")
	l.light_color = c
	l.light_energy = e
	l.omni_range = raio
	l.omni_attenuation = 0.9
	l.position = at
	n.add_child(l)
	return l


func brasa(at: Vector3, r: float, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	mi.material_override = m
	mi.position = at
	n.add_child(mi)


func piso(x0: float, x1: float, z0: float, z1: float, c: Color) -> void:
	cx(Vector3((x0 + x1) * 0.5, -0.6, (z0 + z1) * 0.5), Vector3(x1 - x0, 1.0, z1 - z0), c.darkened(0.5))
	var z := z0
	while z < z1:
		var x := x0 - rng.randf() * 1.5
		while x < x1:
			var w := rng.randf_range(1.7, 2.9)
			var a := maxf(x, x0)
			var b := minf(x + w - 0.012, x1)
			if b > a:
				cx(Vector3((a + b) * 0.5, -0.05, z + 0.115), Vector3(b - a, 0.10, 0.222), c, Vector3.ZERO, 0.28)
			x += w
		z += 0.234


func tabuas(x0: float, x1: float, z: float, h: float, c: Color) -> void:
	var x := x0
	while x < x1:
		cx(Vector3(x + 0.14, h * 0.5, z), Vector3(0.272, h, 0.10 + rng.randf() * 0.02), c, Vector3.ZERO, 0.24)
		x += 0.28


func parede_lado(x: float, z0: float, z1: float, h: float, c: Color) -> void:
	var z := z0
	while z < z1:
		cx(Vector3(x, h * 0.5, z + 0.14), Vector3(0.10, h, 0.272), c, Vector3.ZERO, 0.24)
		z += 0.28


func mesa(at: Vector3, s: Vector2, c: Color) -> void:
	for i in 4:
		cx(at + Vector3(0, 0.745, (i - 1.5) * s.y / 4.0), Vector3(s.x, 0.05, s.y / 4.0 - 0.008), c)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			cx(at + Vector3(x * (s.x * 0.5 - 0.09), 0.36, z * (s.y * 0.5 - 0.08)), Vector3(0.08, 0.72, 0.08), c.darkened(0.2))


func banco(at: Vector3, c: Color, alto := 0.46) -> void:
	cx(at + Vector3(0, alto - 0.025, 0), Vector3(0.40, 0.05, 0.40), c)
	for x in [-0.15, 0.15]:
		for z in [-0.15, 0.15]:
			cx(at + Vector3(x, (alto - 0.05) * 0.5, z), Vector3(0.05, alto - 0.05, 0.05), c.darkened(0.2))


func caneca(at: Vector3) -> void:
	tubo(at + Vector3(0, 0.055, 0), 0.042, 0.045, 0.11, Color(0.58, 0.44, 0.30))
	cx(at + Vector3(0.06, 0.055, 0), Vector3(0.035, 0.06, 0.012), Color(0.40, 0.30, 0.20))


func lampiao(at: Vector3, e := 1.3, raio := 6.0) -> void:
	cx(at + Vector3(0, 0.62, 0), Vector3(0.015, 1.0, 0.015), Color(0.15, 0.12, 0.10))
	tubo(at + Vector3(0, 0.13, 0), 0.10, 0.02, 0.07, Color(0.20, 0.16, 0.12))
	tubo(at + Vector3(0, -0.11, 0), 0.08, 0.08, 0.03, Color(0.20, 0.16, 0.12))
	brasa(at, 0.072, Color(1.0, 0.80, 0.44))
	luz(at + Vector3(0, -0.1, 0.1), Color(1.0, 0.72, 0.42), e, raio)


# ------------------------------------------------------------------ a guilda
func guilda() -> void:
	var W := Color(0.50, 0.34, 0.21)
	piso(-6.0, 6.0, -3.2, 5.0, Color(0.46, 0.31, 0.19))
	tabuas(-6.0, 6.0, -3.2, 3.8, W)
	parede_lado(-6.0, -3.2, 5.0, 3.8, W.darkened(0.1))
	parede_lado(6.0, -3.2, 5.0, 3.8, W.darkened(0.1))
	cx(Vector3(0, 3.95, 0.9), Vector3(12.2, 0.12, 8.4), W.darkened(0.55))
	for x in [-4.0, -0.0, 4.0]:
		cx(Vector3(x, 3.72, 0.9), Vector3(0.22, 0.30, 8.2), W.darkened(0.40))
		cx(Vector3(x, 1.9, -3.08), Vector3(0.20, 3.8, 0.14), W.darkened(0.35))
	cx(Vector3(0, 0.12, -3.10), Vector3(12.0, 0.24, 0.10), W.darkened(0.45))
	# mural dos procurados
	cx(Vector3(-1.75, 1.72, -3.09), Vector3(2.9, 1.75, 0.08), Color(0.33, 0.22, 0.14))
	for y in [0.84, 2.60]:
		cx(Vector3(-1.75, y, -3.05), Vector3(3.0, 0.08, 0.10), Color(0.24, 0.15, 0.09))
	for x in [-3.22, -0.28]:
		cx(Vector3(x, 1.72, -3.05), Vector3(0.08, 1.8, 0.10), Color(0.24, 0.15, 0.09))
	for y in 4:
		for x in 7:
			if x == 3 and y == 1:
				continue       # aqui fica o do Brann
			var at := Vector3(-3.0 + x * 0.415 + rng.randf_range(-0.03, 0.03), 2.38 - y * 0.42 + rng.randf_range(-0.03, 0.03), -3.035)
			var giro := Vector3(0, 0, rng.randf_range(-0.10, 0.10))
			var pp := Color(0.90, 0.83, 0.66).darkened(rng.randf() * 0.18)
			cx(at, Vector3(0.27, 0.35, 0.012), pp, giro)
			cx(at + Vector3(0, 0.03, 0.008), Vector3(0.13, 0.14, 0.004), pp.darkened(0.42), giro)
			cx(at + Vector3(0, 0.135, 0.008), Vector3(0.19, 0.030, 0.004), Color(0.58, 0.14, 0.11), giro)
			cx(at + Vector3(0, -0.10, 0.008), Vector3(0.17, 0.018, 0.004), pp.darkened(0.6), giro)
	# balcão, de lado para a câmera
	for i in 9:
		cx(Vector3(2.62, 0.50, -3.0 + i * 0.33), Vector3(0.10, 1.0, 0.322), Color(0.42, 0.27, 0.16), Vector3.ZERO, 0.2)
	cx(Vector3(2.72, 1.03, -1.65), Vector3(0.62, 0.07, 3.0), Color(0.60, 0.42, 0.26))
	cx(Vector3(2.70, 1.10, -1.05), Vector3(0.26, 0.05, 0.36), Color(0.55, 0.16, 0.13))
	cx(Vector3(2.70, 1.13, -1.05), Vector3(0.24, 0.02, 0.34), Color(0.95, 0.92, 0.82))
	caneca(Vector3(2.75, 1.065, -1.7))
	for y in 3:
		cx(Vector3(5.2, 1.0 + y * 0.62, -3.0), Vector3(1.5, 0.05, 0.28), Color(0.34, 0.22, 0.14))
		for x in 6:
			tubo(Vector3(4.6 + x * 0.24, 1.16 + y * 0.62, -3.0), 0.06, 0.035, 0.26, [Color(0.30, 0.42, 0.26), Color(0.52, 0.22, 0.16), Color(0.62, 0.50, 0.28)][(x + y) % 3])
	# mesas
	for q in [Vector3(-4.1, 0, -0.9), Vector3(-3.6, 0, 2.6), Vector3(4.4, 0, 1.9)]:
		mesa(q, Vector2(1.5, 0.95), Color(0.55, 0.38, 0.24))
		for x in [-0.42, 0.1, 0.5]:
			caneca(q + Vector3(x, 0.77, rng.randf_range(-0.25, 0.25)))
		for x in [-1.05, 1.05]:
			banco(q + Vector3(x, 0, 0), Color(0.48, 0.32, 0.20))
	lampiao(Vector3(-1.4, 2.75, -0.7), 2.05, 7.8)
	lampiao(Vector3(3.0, 2.75, -0.7), 1.92, 7.2)
	luz(Vector3(-4.6, 2.4, 1.0), Color(1.0, 0.70, 0.42), 1.2, 6.5)


# ------------------------------------------------------------------ a casa da Ione
func casa() -> void:
	var W := Color(0.70, 0.62, 0.50)
	piso(-3.6, 3.6, -2.4, 4.6, Color(0.50, 0.35, 0.22))
	cx(Vector3(0, 1.6, -2.45), Vector3(7.3, 3.2, 0.10), W, Vector3.ZERO, 0.0)
	cx(Vector3(3.65, 1.6, 1.1), Vector3(0.10, 3.2, 7.1), W.darkened(0.06), Vector3.ZERO, 0.0)
	cx(Vector3(-3.65, 1.6, 1.1), Vector3(0.10, 3.2, 7.1), W.darkened(0.06), Vector3.ZERO, 0.0)
	cx(Vector3(0, 3.22, 1.1), Vector3(7.4, 0.10, 7.2), W.darkened(0.5))
	for x in [-3.0, -1.0, 1.0, 3.0]:
		cx(Vector3(x, 3.08, 1.1), Vector3(0.16, 0.20, 7.0), Color(0.36, 0.24, 0.15))
	cx(Vector3(0, 0.45, -2.38), Vector3(7.2, 0.90, 0.05), Color(0.46, 0.33, 0.22), Vector3.ZERO, 0.0)
	cx(Vector3(0, 0.92, -2.37), Vector3(7.2, 0.05, 0.08), Color(0.34, 0.23, 0.14))
	# porta, com o vão para a rua
	cx(Vector3(-2.65, 1.02, -2.36), Vector3(0.92, 2.04, 0.06), Color(0.42, 0.27, 0.16), Vector3.ZERO, 0.0)
	for x in [-3.15, -2.15]:
		cx(Vector3(x, 1.05, -2.34), Vector3(0.10, 2.12, 0.10), Color(0.30, 0.19, 0.11))
	cx(Vector3(-2.65, 2.13, -2.34), Vector3(1.12, 0.10, 0.10), Color(0.30, 0.19, 0.11))
	tubo(Vector3(-2.30, 1.0, -2.30), 0.03, 0.03, 0.04, Color(0.72, 0.60, 0.34))
	botas(Vector3(-1.92, 0, -2.16))
	# janela, com a tarde do lado de fora
	brasa(Vector3(-0.35, 1.72, -2.62), 0.01, Color.WHITE)
	cx(Vector3(-0.35, 1.72, -2.385), Vector3(1.10, 0.86, 0.03), Color(0.98, 0.80, 0.55), Vector3.ZERO, 0.0)
	for q in [[Vector3(-0.35, 2.17, -2.36), Vector3(1.24, 0.07, 0.08)], [Vector3(-0.35, 1.27, -2.34), Vector3(1.30, 0.07, 0.16)], [Vector3(-0.93, 1.72, -2.36), Vector3(0.07, 0.9, 0.08)], [Vector3(0.23, 1.72, -2.36), Vector3(0.07, 0.9, 0.08)], [Vector3(-0.35, 1.72, -2.36), Vector3(0.04, 0.88, 0.05)], [Vector3(-0.35, 1.72, -2.36), Vector3(1.1, 0.04, 0.05)]]:
		cx(q[0], q[1], Color(0.34, 0.22, 0.14))
	# fogão a lenha com a panela
	cx(Vector3(2.1, 0.45, -2.0), Vector3(1.35, 0.90, 0.72), Color(0.52, 0.47, 0.42), Vector3.ZERO, 0.0)
	cx(Vector3(2.1, 0.92, -2.0), Vector3(1.42, 0.06, 0.78), Color(0.20, 0.19, 0.19))
	cx(Vector3(2.1, 0.42, -1.635), Vector3(0.46, 0.34, 0.02), Color(0.12, 0.08, 0.06))
	brasa(Vector3(2.1, 0.34, -1.66), 0.075, Color(1.0, 0.46, 0.14))
	luz(Vector3(2.1, 0.6, -1.2), Color(1.0, 0.52, 0.24), 1.1, 3.8)
	tubo(Vector3(1.88, 1.07, -2.0), 0.18, 0.19, 0.24, Color(0.24, 0.24, 0.27), 14)
	tubo(Vector3(2.52, 1.9, -2.1), 0.09, 0.09, 1.9, Color(0.20, 0.19, 0.20))
	for i in 5:
		cx(Vector3(0.75 + i * 0.16, 2.05, -2.36), Vector3(0.015, 0.26 + 0.04 * (i % 2), 0.02), Color(0.55, 0.50, 0.45))
		tubo(Vector3(0.75 + i * 0.16, 1.88, -2.34), 0.045, 0.045, 0.02, Color(0.55, 0.50, 0.45))
	mesa(Vector3(0.35, 0, -0.1), Vector2(1.5, 0.95), Color(0.60, 0.42, 0.27))
	for q in [Vector3(-0.78, 0, -0.1), Vector3(1.48, 0, -0.1)]:
		banco(q, Color(0.50, 0.34, 0.21))
	lampiao(Vector3(0.3, 2.35, -0.3), 1.49, 6.6)


# o par que ela limpa: velhas, limpas demais, e o cadarço do pé esquerdo é um pedaço de corda
func botas(at: Vector3) -> void:
	for sd in [0, 1]:
		var p := at + Vector3(sd * 0.155, 0, 0)
		var c := Color(0.32, 0.20, 0.13)
		cx(p + Vector3(0, 0.015, 0.055), Vector3(0.108, 0.03, 0.29), Color(0.14, 0.10, 0.08), Vector3.ZERO, 0.0)
		cx(p + Vector3(0, 0.068, 0.095), Vector3(0.100, 0.078, 0.19), c, Vector3.ZERO, 0.0)
		cx(p + Vector3(0, 0.098, 0.050), Vector3(0.092, 0.060, 0.12), c.lightened(0.05), Vector3(0.45, 0, 0), 0.0)
		tubo(p + Vector3(0, 0.20, -0.025), 0.058, 0.066, 0.25, c, 12)
		tubo(p + Vector3(0, 0.325, -0.025), 0.071, 0.071, 0.022, c.darkened(0.3), 12)
		var corda: bool = sd == 0
		for i in 5:
			var y := 0.115 + i * 0.042
			var z := 0.040 + (0.045 if i == 0 else 0.0)
			cx(p + Vector3(0, y, z), Vector3(0.062, 0.013 if corda else 0.006, 0.013), Color(0.82, 0.70, 0.46) if corda else Color(0.10, 0.08, 0.07), Vector3(0, 0, 0.30 if i % 2 == 0 else -0.30), 0.0)
		if corda:
			for x in [-1.0, 1.0]:
				cx(p + Vector3(0.028 * x, 0.262, 0.052), Vector3(0.052, 0.013, 0.013), Color(0.82, 0.70, 0.46), Vector3(0, 0, 0.55 * x), 0.0)


# ------------------------------------------------------------------ a masmorra do Brann
func masmorra() -> void:
	var P := Color(0.34, 0.33, 0.37)
	cx(Vector3(0, -0.6, 1.0), Vector3(16, 1.0, 12), P.darkened(0.6))
	for x in 11:
		for z in 8:
			cx(Vector3(-6.9 + x * 1.35 + (0.6 if z % 2 == 0 else 0.0), -0.06 + rng.randf() * 0.016, -3.3 + z * 1.15), Vector3(1.32, 0.12, 1.12), P.darkened(0.15), Vector3.ZERO, 0.30)
	for y in 6:
		for x in 12:
			cx(Vector3(-7.0 + x * 1.22 + (0.6 if y % 2 == 0 else 0.0), 0.33 + y * 0.67, -3.9), Vector3(1.19, 0.645, 0.6 + rng.randf() * 0.10), P, Vector3.ZERO, 0.30)
		for z in 10:
			for sd in [-1.0, 1.0]:
				cx(Vector3(sd * 6.4, 0.33 + y * 0.67, -3.2 + z * 1.22 + (0.6 if y % 2 == 0 else 0.0)), Vector3(0.6 + rng.randf() * 0.10, 0.645, 1.19), P.darkened(0.1), Vector3.ZERO, 0.30)
	cx(Vector3(0, 4.15, 2.5), Vector3(14, 0.3, 14), P.darkened(0.7))
	for x in [-3.6, 3.9]:
		tubo(Vector3(x, 2.0, -2.8), 0.42, 0.38, 4.1, P.darkened(0.10), 10)
		tubo(Vector3(x, 0.15, -2.8), 0.58, 0.52, 0.30, P.darkened(0.25), 10)
	# celas vazias no fundo
	for q in 2:
		var x0 := -2.6 + q * 3.0
		cx(Vector3(x0 + 1.1, 1.25, -3.62), Vector3(2.0, 2.5, 0.10), Color(0.04, 0.04, 0.05), Vector3.ZERO, 0.0)
		for i in 9:
			cx(Vector3(x0 + 0.14 + i * 0.24, 1.25, -3.52), Vector3(0.045, 2.5, 0.045), Color(0.20, 0.17, 0.16))
		for y in [0.25, 1.25, 2.35]:
			cx(Vector3(x0 + 1.1, y, -3.50), Vector3(2.1, 0.06, 0.05), Color(0.20, 0.17, 0.16))
	# a pedra onde ele se deita
	cx(Vector3(1.75, 0.31, -0.35), Vector3(3.0, 0.62, 1.5), P.lightened(0.10), Vector3(0, 0.04, 0), 0.0)
	cx(Vector3(1.75, 0.60, -0.35), Vector3(3.15, 0.10, 1.62), P.lightened(0.16), Vector3(0, 0.04, 0), 0.0)
	for q in [Vector3(-2.7, 2.1, -3.45), Vector3(4.6, 2.1, -3.45)]:
		cx(q + Vector3(0, -0.22, 0.02), Vector3(0.06, 0.42, 0.06), Color(0.24, 0.16, 0.10), Vector3(0.25, 0, 0))
		brasa(q + Vector3(0, 0.05, 0.10), 0.09, Color(1.0, 0.62, 0.24))
		brasa(q + Vector3(0.01, 0.16, 0.10), 0.055, Color(1.0, 0.82, 0.42))
		luz(q + Vector3(0, 0.1, 0.6), Color(1.0, 0.55, 0.26), 2.2, 7.5)
	luz(Vector3(0.0, 3.0, 2.6), Color(0.66, 0.72, 0.98), 1.2, 9.0)


# ------------------------------------------------------------------ a cerca da entrada da vila
func cerca() -> void:
	for i in 6:
		var x := 0.2 + i * 1.5
		cx(Vector3(x, 0.45, -0.75), Vector3(0.13, 1.30, 0.13), Color(0.42, 0.29, 0.18))
		if i < 5:
			for y in [0.42, 0.80]:
				cx(Vector3(x + 0.75, y, -0.75), Vector3(1.50, 0.10, 0.07), Color(0.52, 0.37, 0.23), Vector3(0, 0, rng.randf_range(-0.03, 0.03)))


# ------------------------------------------------------------------ a boca da masmorra, no chão da arena velha
func boca() -> void:
	var P := Color(0.52, 0.50, 0.48)
	# moldura de lajes em volta do buraco
	for q in [[Vector3(-1.55, 0.16, 0), Vector3(0.7, 0.36, 4.2)], [Vector3(1.55, 0.16, 0), Vector3(0.7, 0.36, 4.2)], [Vector3(0, 0.16, -2.0), Vector3(3.8, 0.36, 0.7)]]:
		cx(q[0], q[1], P, Vector3.ZERO, 0.15)
	cx(Vector3(0, 0.05, 0.1), Vector3(2.4, 0.12, 3.7), Color(0.05, 0.05, 0.07), Vector3.ZERO, 0.0)
	for i in 5:
		cx(Vector3(0, 0.30 - i * 0.045, 1.7 - i * 0.42), Vector3(2.4, 0.05, 0.40), P.darkened(0.18 + i * 0.15), Vector3.ZERO, 0.0)
	# o portal: dois pilares e a trave rachada
	for x in [-1.55, 1.55]:
		cx(Vector3(x, 1.25, -2.0), Vector3(0.62, 2.5, 0.62), P.darkened(0.08), Vector3(0, 0.05 * x, 0.02 * x), 0.15)
	cx(Vector3(0.05, 2.62, -2.0), Vector3(4.3, 0.42, 0.74), P, Vector3(0, 0, 0.025), 0.1)
	cx(Vector3(0, 1.2, -2.05), Vector3(2.5, 2.4, 0.15), Color(0.03, 0.03, 0.05), Vector3.ZERO, 0.0)
	for q in [Vector3(-2.4, 0.18, 1.5), Vector3(2.5, 0.14, -0.6), Vector3(2.2, 0.2, 2.0)]:
		cx(q, Vector3(0.7, 0.45, 0.6), P.darkened(0.1), Vector3(0.3, q.x, 0.2), 0.2)


# ------------------------------------------------------------------ o quintal de Ione, anos atrás
func quintal() -> void:
	cx(Vector3(0, -0.5, 2.0), Vector3(40, 1.0, 40), Color(0.46, 0.36, 0.24), Vector3.ZERO, 0.0)
	# chão batido com tufos de mato nas beiradas
	for i in 150:
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.2, 12.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		for k in 4:
			cx(p + Vector3(rng.randf_range(-0.12, 0.12), 0.09, rng.randf_range(-0.12, 0.12)), Vector3(0.025, rng.randf_range(0.14, 0.32), 0.02), Color(0.36, 0.50, 0.20), Vector3(rng.randf_range(-0.5, 0.5), a, rng.randf_range(-0.5, 0.5)), 0.3)
	for i in 40:
		cx(Vector3(rng.randf_range(-3.5, 3.5), 0.005, rng.randf_range(-3.5, 3.5)), Vector3(0.07, 0.03, 0.05), Color(0.55, 0.50, 0.44), Vector3(0, rng.randf() * 3.0, 0), 0.3)
	# a parede da casa, de um lado, e a cerca do outro: dos dois lados da ação há alguma coisa
	for z in [4.2, -7.5]:
		var c := Color(0.72, 0.64, 0.52) if z > 0.0 else Color(0.66, 0.60, 0.52)
		cx(Vector3(0.4, 1.5, z), Vector3(9.0, 3.0, 0.2), c, Vector3.ZERO, 0.0)
		cx(Vector3(0.4, 0.45, z - signf(z) * 0.12), Vector3(9.0, 0.9, 0.05), Color(0.46, 0.33, 0.22), Vector3.ZERO, 0.0)
		cx(Vector3(0.4, 3.2, z - signf(z) * 0.3), Vector3(9.8, 0.16, 1.3), Color(0.48, 0.25, 0.18), Vector3(0.30 * signf(z), 0, 0), 0.0)
		cx(Vector3(-1.6, 1.05, z - signf(z) * 0.13), Vector3(0.95, 2.1, 0.08), Color(0.40, 0.26, 0.16), Vector3.ZERO, 0.0)
		cx(Vector3(1.9, 1.6, z - signf(z) * 0.13), Vector3(1.0, 0.8, 0.06), Color(0.30, 0.34, 0.40), Vector3.ZERO, 0.0)
		for q in [[0.0, 0.44, 1.12, 0.08], [0.0, -0.44, 1.12, 0.08], [-0.53, 0.0, 0.08, 0.9], [0.53, 0.0, 0.08, 0.9], [0.0, 0.0, 0.05, 0.8]]:
			cx(Vector3(1.9 + q[0], 1.6 + q[1], z - signf(z) * 0.17), Vector3(q[2], q[3], 0.06), Color(0.34, 0.22, 0.14))
	for sd in [-1.0, 1.0]:
		for i in 12:
			cx(Vector3(sd * 6.5, 0.6, -6.5 + i * 0.95), Vector3(0.10, 1.2, 0.12), Color(0.42, 0.29, 0.18), Vector3.ZERO, 0.2)
		for y in [0.45, 0.95]:
			cx(Vector3(sd * 6.5, y, -1.3), Vector3(0.06, 0.10, 11.4), Color(0.46, 0.32, 0.20), Vector3.ZERO, 0.1)
	# varal
	for x in [-3.6, 3.2]:
		cx(Vector3(x, 1.0, 2.6), Vector3(0.09, 2.0, 0.09), Color(0.40, 0.28, 0.18))
	cx(Vector3(-0.2, 1.92, 2.6), Vector3(6.8, 0.012, 0.012), Color(0.75, 0.70, 0.60), Vector3.ZERO, 0.0)
	for q in [[-2.4, 0.62, Color(0.86, 0.84, 0.78)], [-1.4, 0.48, Color(0.55, 0.30, 0.26)], [0.6, 0.80, Color(0.82, 0.78, 0.68)], [1.9, 0.40, Color(0.32, 0.42, 0.50)]]:
		cx(Vector3(q[0], 1.90 - q[1] * 0.5, 2.6), Vector3(0.62, q[1], 0.02), q[2], Vector3(0.05, 0, 0.02), 0.0)


# a parede da frente da guilda, com a porta: nas cenas a câmera fica no lugar dela
func guilda_frente() -> void:
	var W := Color(0.50, 0.34, 0.21)
	for i in 43:
		var x := -5.88 + i * 0.28
		if absf(x) < 0.78:
			cx(Vector3(x, 3.0, 5.0), Vector3(0.272, 1.6, 0.10), W, Vector3.ZERO, 0.24)
		else:
			cx(Vector3(x, 1.9, 5.0), Vector3(0.272, 3.8, 0.10), W, Vector3.ZERO, 0.24)
	for i in 5:
		cx(Vector3(-0.56 + i * 0.28, 1.08, 5.02), Vector3(0.27, 2.16, 0.07), Color(0.36, 0.22, 0.13), Vector3.ZERO, 0.15)
	for x in [-0.82, 0.82]:
		cx(Vector3(x, 1.12, 4.93), Vector3(0.14, 2.3, 0.14), W.darkened(0.4))
	cx(Vector3(0, 2.26, 4.93), Vector3(1.8, 0.14, 0.14), W.darkened(0.4))
	tubo(Vector3(0.46, 1.05, 4.94), 0.045, 0.045, 0.05, Color(0.72, 0.60, 0.34))
	for x in [-3.6, 3.6]:
		cx(Vector3(x, 1.8, 4.93), Vector3(1.5, 1.0, 0.03), Color(0.62, 0.74, 0.86), Vector3.ZERO, 0.0)
		for q in [[0.0, 0.54, 1.66, 0.09], [0.0, -0.54, 1.66, 0.09], [-0.79, 0.0, 0.09, 1.1], [0.79, 0.0, 0.09, 1.1], [0.0, 0.0, 0.05, 1.0], [0.0, 0.0, 1.5, 0.05]]:
			cx(Vector3(x + q[0], 1.8 + q[1], 4.90), Vector3(q[2], q[3], 0.07), W.darkened(0.45))
