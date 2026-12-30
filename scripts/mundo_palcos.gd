extends "res://scripts/palcos.gd"
# Os cenários do filme do mundo. Simples de longe e de silhueta: quem conta é a luz.
var janelas: Array = []
var folhas: Array = []       # as duas bandas do portão
var fumo: Array = []


func ergue(nome: String, onde: Node3D) -> Node3D:
	_faz(nome, onde)
	return n


func janela(at: Vector3, s: Vector2, c := Color(1.0, 0.72, 0.36)) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = s
	m.mesh = q
	var k := StandardMaterial3D.new()
	k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.albedo_color = c
	k.cull_mode = BaseMaterial3D.CULL_DISABLED
	k.disable_fog = true
	m.material_override = k
	m.position = at
	n.add_child(m)
	janelas.append(m)


const NM := 40
var curva: Array = []
func _no(i: int, j: int) -> Vector3:
	var raio: float = curva[0]
	var x := (i / float(NM) - 0.5) * raio * 2.0
	var z := (j / float(NM) - 0.5) * raio * 2.0
	return Vector3(x, float(curva[1]) * (exp(-pow(z / (raio * 0.30), 2.0)) - 1.0) + 0.25 * sin(x * 0.35) * sin(z * 0.27 + 1.0), z + float(curva[2]))


# a altura exata da malha: quem pisa aqui pisa no desenho, não na conta
func altura(x: float, z: float) -> float:
	var raio: float = curva[0]
	var u := (x / (raio * 2.0) + 0.5) * NM
	var v := ((z - float(curva[2])) / (raio * 2.0) + 0.5) * NM
	var i := clampi(int(floorf(u)), 0, NM - 1)
	var j := clampi(int(floorf(v)), 0, NM - 1)
	u -= i
	v -= j
	var a: float = _no(i, j).y
	var c: float = _no(i + 1, j + 1).y
	if v > u:
		var b: float = _no(i, j + 1).y
		return a + (b - a) * v + (c - b) * u
	var d: float = _no(i + 1, j).y
	return a + (d - a) * u + (c - d) * v


func morro(raio: float, alto: float, c: Color, fundo := 0.0) -> void:
	# chão que sobe em curva mansa: grade de quadrados
	var N := NM
	curva = [raio, alto, fundo]
	var p := _no
	for i in N:
		for j in N:
			var q := [p.call(i, j), p.call(i, j + 1), p.call(i + 1, j + 1), p.call(i + 1, j)]
			var nn: Vector3 = (q[3] - q[0]).cross(q[1] - q[0]).normalized()
			if nn.y < 0.0:
				nn = -nn
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_color(c.darkened(rng.randf() * 0.10))
				st.set_normal(nn)
				st.add_vertex(q[k])


func casinha(at: Vector3, s: Vector3, c: Color, acesa := true) -> void:
	var g := rng.randf_range(-0.25, 0.25)
	cx(at + Vector3(0, s.y * 0.5, 0), s, c, Vector3(0, g, 0), 0.0)
	for sd in [-1.0, 1.0]:
		cx(at + Basis(Vector3.UP, g) * Vector3(sd * s.x * 0.27, s.y + s.x * 0.17, 0), Vector3(s.x * 0.68, 0.14, s.z * 1.16), c.darkened(0.45), Vector3(0, g, -sd * 0.62), 0.0)
	if acesa:
		var b := Basis(Vector3.UP, g)
		janela(at + b * Vector3(rng.randf_range(-0.2, 0.2) * s.x, s.y * 0.52, s.z * 0.5 + 0.04), Vector2(0.62, 0.72), Color(1.0, rng.randf_range(0.62, 0.78), 0.34))
		janelas[-1].rotation.y = g
		if rng.randf() < 0.55:
			janela(at + b * Vector3(-0.32 * s.x, s.y * 0.5, s.z * 0.5 + 0.04), Vector2(0.5, 0.6), Color(1.0, 0.70, 0.36))
			janelas[-1].rotation.y = g


# ---------------------------------------------------------------- a vila de Umbra, de longe, à noite
func vila_umbra() -> void:
	var T := Color(0.15, 0.13, 0.17)
	morro(70.0, 7.0, T.lightened(0.12), -14.0)
	for i in 21:
		var a := i * 2.4
		var r := 3.0 + sqrt(float(i)) * 4.1
		var p := Vector3(cos(a) * r * 1.45, 0.0, sin(a) * r * 0.55 - 14.0)
		if absf(p.x - 0.4) < 4.6 and p.z > -16.0:
			p.x = 0.4 + (5.2 + (i % 3)) * (1.0 if p.x > 0.4 else -1.0)      # a rua fica livre: casa é de um lado e do outro
		p.y = altura(p.x, p.z) - 0.1
		casinha(p, Vector3(rng.randf_range(2.6, 4.2), rng.randf_range(2.0, 3.0), rng.randf_range(2.4, 3.2)), Color(0.24, 0.20, 0.25))
	# a rua, que sobe até a torre
	var z := 9.0
	while z > -15.0:
		for k in 4:
			var x := 0.4 + (k - 1.5) * 1.0
			cx(Vector3(x, altura(x, z) - 0.06, z), Vector3(1.02, 0.16, 0.86), Color(0.52, 0.47, 0.46), Vector3(atan2(altura(x, z - 0.4) - altura(x, z + 0.4), 0.8), 0, 0), 0.16)
		z -= 0.8
	# a torre do sino, mais alta que tudo
	cx(Vector3(1.5, 3.2, -17.0), Vector3(2.0, 7.4, 2.0), Color(0.22, 0.18, 0.23), Vector3(0, 0.2, 0), 0.0)
	tubo(Vector3(1.5, 8.2, -17.0), 1.9, 0.05, 2.8, Color(0.12, 0.10, 0.13), 4)
	janela(Vector3(1.7, 5.4, -15.95), Vector2(0.8, 1.1), Color(1.0, 0.70, 0.34))
	# serra de fogo no fundo
	for i in 16:
		var x := -110.0 + i * 15.0
		tubo(Vector3(x, rng.randf_range(2.0, 10.0) - 12.0, -95.0 - rng.randf() * 14.0), rng.randf_range(14.0, 24.0), rng.randf_range(0.5, 3.0), rng.randf_range(24.0, 48.0), Color(0.07, 0.05, 0.08), 7)


# ---------------------------------------------------------------- a crista onde o esquadrão passa
func crista() -> void:
	morro(46.0, 5.0, Color(0.16, 0.13, 0.12))
	for i in 60:
		var x := rng.randf_range(-16.0, 16.0)
		var z := rng.randf_range(-2.2, -0.7)
		for k in 3:
			cx(Vector3(x + k * 0.05, altura(x, z) + 0.12, z), Vector3(0.02, rng.randf_range(0.25, 0.55), 0.02), Color(0.10, 0.09, 0.08), Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.5, 0.2)), 0.0)


# ---------------------------------------------------------------- vazio escuro, chão que mal se vê
func vazio() -> void:
	tubo(Vector3(0, -0.25, 0), 90.0, 90.0, 0.5, Color(0.50, 0.46, 0.44), 40)


# ---------------------------------------------------------------- a boca da masmorra, de noite, no meio do mato
func ninho() -> void:
	cx(Vector3(0, -0.5, 0), Vector3(60, 1.0, 60), Color(0.42, 0.39, 0.37), Vector3.ZERO, 0.0)
	boca()
	for i in 26:
		var a := rng.randf_range(2.3, 7.1)
		var r := rng.randf_range(7.0, 17.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r - 1.0)
		if p.z > 3.0:
			continue
		var h := rng.randf_range(5.0, 9.0)
		tubo(p + Vector3(0, h * 0.5, 0), 0.24, 0.10, h, Color(0.10, 0.08, 0.08), 6)
		for k in 4:
			cx(p + Vector3(0, h * (0.5 + 0.12 * k), 0) + Vector3(cos(k * 1.9), 0.3, sin(k * 1.9)) * 0.7, Vector3(0.07, 1.7, 0.07), Color(0.10, 0.08, 0.08), Vector3(sin(k * 1.9) * 0.9, 0, -cos(k * 1.9) * 0.9), 0.0)


# ---------------------------------------------------------------- os portões de Umbra
func portao() -> void:
	var P := Color(0.17, 0.14, 0.17)
	cx(Vector3(0, -0.5, 4), Vector3(80, 1.0, 60), Color(0.15, 0.12, 0.13), Vector3.ZERO, 0.0)
	for sd in [-1.0, 1.0]:
		for y in 12:
			for x in 9:
				cx(Vector3(sd * (9.0 + x * 2.6 + (1.3 if y % 2 == 0 else 0.0)), 0.9 + y * 1.8, 0), Vector3(2.55, 1.74, 3.0 + rng.randf() * 0.3), P, Vector3.ZERO, 0.22)
		tubo(Vector3(sd * 8.2, 11.5, 0.6), 1.9, 1.6, 23.0, P.darkened(0.15), 10)
	for x in 14:
		cx(Vector3(-17.0 + x * 2.6, 19.4, 0), Vector3(2.5, 3.4, 3.2), P.darkened(0.05), Vector3.ZERO, 0.2)
	# cada banda é uma malha só, para poder andar
	for sd in [-1.0, 1.0]:
		var s2 := SurfaceTool.new()
		s2.begin(Mesh.PRIMITIVE_TRIANGLES)
		var guarda := st
		st = s2
		for i in 5:
			cx(Vector3(sd * (0.68 + i * 1.32), 8.8, 0), Vector3(1.29, 17.6, 0.55), Color(0.13, 0.10, 0.11), Vector3.ZERO, 0.25)
		for y in [2.0, 6.5, 11.0, 15.5]:
			cx(Vector3(sd * 3.35, y, 0.34), Vector3(6.6, 0.7, 0.16), Color(0.24, 0.21, 0.24), Vector3.ZERO, 0.1)
			for i in 6:
				cx(Vector3(sd * (0.6 + i * 1.12), y, 0.46), Vector3(0.24, 0.24, 0.16), Color(0.33, 0.29, 0.32), Vector3(0, 0, 0.78), 0.0)
		st = guarda
		var m := MeshInstance3D.new()
		m.mesh = s2.commit()
		var k := StandardMaterial3D.new()
		k.vertex_color_use_as_albedo = true
		k.vertex_color_is_srgb = true
		k.roughness = 1.0
		k.metallic_specular = 0.0
		m.material_override = k
		n.add_child(m)
		folhas.append(m)


# ---------------------------------------------------------------- a estrada onde as pessoas somem
func estrada() -> void:
	cx(Vector3(0, -0.5, -20), Vector3(90, 1.0, 110), Color(0.30, 0.31, 0.29), Vector3.ZERO, 0.0)
	cx(Vector3(0, -0.02, -20), Vector3(3.4, 0.06, 110), Color(0.55, 0.49, 0.43), Vector3.ZERO, 0.0)
	for sd in [-1.0, 1.0]:
		cx(Vector3(sd * 0.75, 0.015, -20), Vector3(0.22, 0.02, 110), Color(0.19, 0.16, 0.14), Vector3.ZERO, 0.0)
		for i in 26:
			var z := 9.0 - i * 3.0 + rng.randf_range(-1.0, 1.0)
			var x: float = sd * rng.randf_range(3.4, 8.5)
			var h := rng.randf_range(6.0, 10.0)
			tubo(Vector3(x, h * 0.5, z), 0.26, 0.12, h, Color(0.09, 0.08, 0.09), 6)
			for k in 5:
				var a := rng.randf() * TAU
				cx(Vector3(x + cos(a) * 0.8, h * rng.randf_range(0.45, 0.95), z + sin(a) * 0.8), Vector3(0.08, 2.0, 0.08), Color(0.09, 0.08, 0.09), Vector3(sin(a) * 0.95, 0, -cos(a) * 0.95), 0.0)
		for i in 50:
			var p := Vector3(sd * rng.randf_range(1.9, 3.4), 0.14, 8.0 - rng.randf() * 40.0)
			for k in 3:
				cx(p + Vector3(k * 0.05, 0, 0), Vector3(0.025, rng.randf_range(0.2, 0.5), 0.02), Color(0.20, 0.23, 0.17), Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)), 0.0)


# ---------------------------------------------------------------- a mesa cheia, na casa de Ione
func mesa_cheia() -> void:
	casa()
	mesa(Vector3(-1.15, 0, -0.1), Vector2(1.5, 0.95), Color(0.60, 0.42, 0.27))
	for x in [-1.62, -0.85, -0.08, 0.70]:
		for z in [-0.92, 0.74]:
			banco(Vector3(x, 0, z), Color(0.50, 0.34, 0.21))
	banco(Vector3(-2.35, 0, -0.1), Color(0.50, 0.34, 0.21))


# a lanterna de mão de quem anda à noite: tudo em volta da alça
func vazio_nada() -> void:
	tubo(Vector3(0, 0.03, 0), 0.075, 0.075, 0.03, Color(0.12, 0.10, 0.09), 8)
	tubo(Vector3(0, 0.25, 0), 0.085, 0.03, 0.06, Color(0.12, 0.10, 0.09), 8)
	for k in 4:
		var a := k * PI * 0.5 + 0.4
		cx(Vector3(cos(a) * 0.065, 0.135, sin(a) * 0.065), Vector3(0.012, 0.19, 0.012), Color(0.12, 0.10, 0.09), Vector3.ZERO, 0.0)
	cx(Vector3(0, 0.33, 0), Vector3(0.10, 0.012, 0.012), Color(0.12, 0.10, 0.09), Vector3.ZERO, 0.0)
	brasa(Vector3(0, 0.13, 0), 0.052, Color(1.0, 0.62, 0.20))
	luz(Vector3(0, 0.16, 0), Color(1.0, 0.62, 0.30), 1.8, 4.2)


# o terreiro da Ione, do lado de fora: onde sete crianças cresceram
func quintal() -> void:
	var W := Color(0.80, 0.72, 0.58)
	var M := Color(0.44, 0.29, 0.18)
	# a casa: parede clara, telhado de duas águas, chaminé
	cx(Vector3(0, 1.2, -11.6), Vector3(8.0, 3.6, 5.0), W, Vector3.ZERO, 0.0)
	cx(Vector3(0, 0.05, -11.6), Vector3(8.1, 0.9, 5.1), Color(0.52, 0.48, 0.44), Vector3.ZERO, 0.0)
	for sd in [-1.0, 1.0]:
		for i in 7:
			cx(Vector3(0, 4.35 - i * 0.235, -11.6 + sd * (0.24 + i * 0.46)), Vector3(8.9, 0.10, 0.56), Color(0.62, 0.30, 0.20), Vector3(sd * 0.47, 0, 0), 0.22)
	for x in [-3.98, 3.98]:
		for i in 5:
			cx(Vector3(x, 3.1 + i * 0.25, -11.6), Vector3(0.10, 0.26, 4.4 - i * 0.92), W.darkened(0.06), Vector3.ZERO, 0.0)
	cx(Vector3(2.6, 4.3, -12.4), Vector3(0.62, 1.9, 0.62), Color(0.56, 0.44, 0.38))
	# porta e degrau
	cx(Vector3(0, 1.05, -9.07), Vector3(1.00, 2.10, 0.08), M, Vector3.ZERO, 0.0)
	for x in [-0.56, 0.56]:
		cx(Vector3(x, 1.08, -9.04), Vector3(0.12, 2.20, 0.14), M.darkened(0.3))
	cx(Vector3(0, 2.20, -9.04), Vector3(1.24, 0.12, 0.14), M.darkened(0.3))
	tubo(Vector3(0.38, 1.02, -9.00), 0.035, 0.035, 0.05, Color(0.75, 0.62, 0.34))
	cx(Vector3(0, -0.12, -8.70), Vector3(1.6, 0.44, 0.70), Color(0.58, 0.55, 0.50))
	for x in [-2.35, 2.35]:
		cx(Vector3(x, 1.62, -9.08), Vector3(1.10, 0.92, 0.04), Color(1.0, 0.82, 0.52), Vector3.ZERO, 0.0)
		for q in [[Vector3(x, 2.12, -9.05), Vector3(1.26, 0.09, 0.10)], [Vector3(x, 1.13, -9.03), Vector3(1.34, 0.09, 0.18)], [Vector3(x - 0.59, 1.62, -9.05), Vector3(0.09, 1.0, 0.10)], [Vector3(x + 0.59, 1.62, -9.05), Vector3(0.09, 1.0, 0.10)], [Vector3(x, 1.62, -9.05), Vector3(0.05, 0.92, 0.08)], [Vector3(x, 1.62, -9.05), Vector3(1.1, 0.05, 0.08)]]:
			cx(q[0], q[1], M.darkened(0.2))
	# a mesa de fora: sete pratos, e mais um
	mesa(Vector3(4.6, 0, -5.4), Vector2(2.3, 0.95), Color(0.60, 0.42, 0.27))
	for i in 8:
		tubo(Vector3(3.75 + (i % 4) * 0.56, 0.785, -5.62 + 0.46 * (i / 4)), 0.095, 0.115, 0.022, Color(0.90, 0.88, 0.82) if i != 7 else Color(0.70, 0.80, 0.92), 12)
	for x in [3.95, 5.2]:
		banco(Vector3(x, 0, -4.55), Color(0.50, 0.34, 0.21))
		banco(Vector3(x, 0, -6.25), Color(0.50, 0.34, 0.21))
	# varal: lençol e camisa pequena
	for x in [-7.6, -2.9]:
		cx(Vector3(x, 0.95, -4.6), Vector3(0.10, 2.9, 0.10), M)
	cx(Vector3(-5.25, 2.22, -4.6), Vector3(4.7, 0.015, 0.015), Color(0.85, 0.82, 0.74))
	for q in [[-6.7, 1.10, 1.25, Color(0.93, 0.91, 0.86)], [-5.35, 0.62, 0.70, Color(0.78, 0.40, 0.32)], [-4.45, 0.62, 0.62, Color(0.45, 0.58, 0.70)], [-3.6, 0.55, 0.95, Color(0.90, 0.86, 0.72)]]:
		for k in 5:
			cx(Vector3(q[0] + (k - 2) * q[1] / 5.0, 2.22 - q[2] * 0.5, -4.6 + 0.045 * sin(k * 1.9 + q[0])), Vector3(q[1] / 5.0 + 0.004, q[2], 0.018), q[3], Vector3(0, 0.25 * cos(k * 1.9 + q[0]), 0), 0.05)
	# muro baixo de pedra: palco de quem gosta de plateia
	for i in 9:
		for j in 3:
			cx(Vector3(6.2 + (i + 0.5 * (j % 2)) * 0.52 - 2.3, 0.10 + j * 0.33, 3.6), Vector3(0.50, 0.32, 0.52 - 0.04 * j), Color(0.60, 0.57, 0.52), Vector3(0, rng.randf_range(-0.06, 0.06), 0), 0.22)
	# o toco e o balde
	tubo(Vector3(-1.9, 0.10, -7.6), 0.30, 0.27, 0.62, Color(0.46, 0.33, 0.22), 11)
	tubo(Vector3(2.0, 0.12, -7.9), 0.15, 0.19, 0.36, Color(0.42, 0.44, 0.48), 12)
	# a cerca do fundo
	for i in 15:
		var a := -0.35 + i * 0.27
		var c := Vector3(cos(a) * 13.0, 0, sin(a) * 11.0)
		cx(c + Vector3(0, 0.25, 0), Vector3(0.14, 1.9, 0.14), M.darkened(0.1))
		if i < 14:
			var b := Vector3(cos(a + 0.27) * 13.0, 0, sin(a + 0.27) * 11.0)
			for h in [0.55, 0.95]:
				cx((c + b) * 0.5 + Vector3(0, h, 0), Vector3(c.distance_to(b), 0.10, 0.05), M, Vector3(0, -atan2(b.z - c.z, b.x - c.x), 0))


# a pilha de lenha, separada: é atrás dela que se esconde
func lenha() -> void:
	for j in 4:
		for i in 7 - j % 2:
			var c := Color(0.50, 0.35, 0.23).darkened(rng.randf() * 0.25)
			cx(Vector3((i - 3.0) * 0.30 + 0.15 * (j % 2), 0.10 + j * 0.27, 0), Vector3(0.27, 0.26, 0.95), c, Vector3(0, 0, rng.randf_range(-0.4, 0.4)), 0.0)
			cx(Vector3((i - 3.0) * 0.30 + 0.15 * (j % 2), 0.10 + j * 0.27, 0.485), Vector3(0.19, 0.18, 0.02), Color(0.78, 0.62, 0.42), Vector3(0, 0, rng.randf() * 1.5))
	for x in [-1.12, 1.12]:
		cx(Vector3(x, 0.55, 0), Vector3(0.10, 1.7, 0.10), Color(0.36, 0.24, 0.15))


# a árvore em que ele conta
func arvore_conta() -> void:
	tubo(Vector3(0, 1.4, 0), 0.42, 0.28, 3.8, Color(0.40, 0.29, 0.21), 12)
	for q in [[Vector3(0.7, 3.4, 0.1), Vector3(0.2, 0, -0.9)], [Vector3(-0.6, 3.5, -0.2), Vector3(0.1, 0, 0.8)], [Vector3(0.1, 3.7, -0.6), Vector3(-0.8, 0, 0.1)]]:
		cx(q[0], Vector3(0.17, 1.9, 0.17), Color(0.40, 0.29, 0.21), q[1])
	# copa em folhas de malha, uma por uma
	for i in 420:
		var a := rng.randf() * TAU
		var e := rng.randf_range(-0.35, 1.0)
		var r := 2.1 * sqrt(1.0 - e * e * 0.8) * rng.randf_range(0.72, 1.0)
		var at := Vector3(cos(a) * r, 4.5 + e * 1.35, sin(a) * r)
		cx(at, Vector3(0.50, 0.02, 0.30), Color(0.36, 0.52, 0.24).lerp(Color(0.62, 0.62, 0.26), rng.randf() * 0.5), Vector3(rng.randf_range(-0.7, 0.7), rng.randf() * TAU, rng.randf_range(-0.7, 0.7)), 0.25)


func pau_solto() -> void:
	cx(Vector3.ZERO, Vector3(0.34, 0.09, 0.09), Color(0.55, 0.38, 0.24), Vector3.ZERO, 0.0)
