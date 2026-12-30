extends "res://scripts/mundo_palcos.gd"
# As peças do mundo de dentro do Humano: o terreiro da infância. As malhas ficam prontas em models/dentro (tools/dentro.gd)
const MAD := Color(0.62, 0.46, 0.30)
# o que briga por ele tem cor viva: é assim que o olho separa golpe de cenário
const OCRE := Color(0.96, 0.62, 0.14)
const VERM := Color(0.90, 0.20, 0.10)


func malha(nome: String) -> ArrayMesh:
	rng.seed = 11
	n = Node3D.new()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	call(nome)
	st.index()
	var m := st.commit()
	n.free()
	return m


# prisma: contorno no plano XY (sentido horário ou não), com grossura em Z
func prisma(pts: Array, z0: float, z1: float, c: Color, afia := 0.0, corte := 0.0) -> void:
	var meio := Vector2.ZERO
	for p in pts:
		meio += p
	meio /= pts.size()
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		# afia: quem está abaixo de "corte" perde grossura até virar fio
		var ka := 1.0 if afia <= 0.0 or a.y > corte else 1.0 - afia
		var kb := 1.0 if afia <= 0.0 or b.y > corte else 1.0 - afia
		var zm := (z0 + z1) * 0.5
		var A0 := Vector3(a.x, a.y, zm + (z0 - zm) * ka)
		var A1 := Vector3(a.x, a.y, zm + (z1 - zm) * ka)
		var B0 := Vector3(b.x, b.y, zm + (z0 - zm) * kb)
		var B1 := Vector3(b.x, b.y, zm + (z1 - zm) * kb)
		var fora := Vector3((a + b).x * 0.5 - meio.x, (a + b).y * 0.5 - meio.y, 0)
		_tri([A0, B0, B1], fora, c.darkened(0.12))
		_tri([A0, B1, A1], fora, c.darkened(0.12))
		_tri([Vector3(meio.x, meio.y, z1), A1, B1], Vector3.BACK, c)
		_tri([Vector3(meio.x, meio.y, z0), A0, B0], Vector3.FORWARD, c)


func _tri(q: Array, fora: Vector3, c: Color) -> void:
	var nn: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
	if nn.length() < 0.000001:
		return
	nn = nn.normalized()
	var ord := [0, 2, 1]
	if nn.dot(fora) < 0.0:
		nn = -nn
		ord = [0, 1, 2]
	for i in ord:
		st.set_color(c)
		st.set_normal(nn)
		st.add_vertex(q[i])


# uma ripa de cerca, ponta de lança, prego e tudo. Base em y 0, altura 1
func estaca() -> void:
	prisma([Vector2(-0.10, 0), Vector2(0.10, 0), Vector2(0.095, 0.82), Vector2(0.0, 1.0), Vector2(-0.10, 0.80)], -0.022, 0.022, OCRE)
	for x in [-0.055, 0.02, 0.06]:
		cx(Vector3(x, 0.40, 0.024), Vector3(0.006, rng.randf_range(0.45, 0.7), 0.004), MAD.darkened(0.5), Vector3(0, 0, rng.randf_range(-0.02, 0.02)))
	for y in [0.28, 0.62]:
		cx(Vector3(0, y, 0.026), Vector3(0.036, 0.036, 0.02), Color(0.2, 0.2, 0.2))


# o machado de rachar lenha. O fio em y 0; o cabo sai para +Z, comprimento 1
func machado() -> void:
	var F := Color(0.10, 0.10, 0.12)
	# lâmina vista de lado: contorno em ZY, então desenha em XY e gira
	var era := st
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	prisma([Vector2(-0.135, 0.0), Vector2(0.0, -0.018), Vector2(0.125, 0.0), Vector2(0.075, 0.15), Vector2(0.062, 0.34), Vector2(-0.062, 0.34), Vector2(-0.075, 0.15)], -0.055, 0.055, F, 0.94, 0.05)
	prisma([Vector2(-0.125, 0.006), Vector2(0.0, -0.012), Vector2(0.115, 0.006), Vector2(0.105, 0.045), Vector2(-0.112, 0.045)], -0.016, 0.016, Color(0.95, 0.95, 0.95), 0.9, 0.02)
	var arr := st.commit()
	st = era
	st.append_from(arr, 0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO))
	for i in 9:
		# cabo levemente curvo, mais gordo na ponta da mão
		var t0 := i / 9.0
		var y := 0.265 + 0.05 * sin(t0 * PI) 
		cx(Vector3(0, y, 0.02 + (t0 + 0.055) * 0.98), Vector3(0.052 + 0.02 * smoothstep(0.75, 1.0, t0), 0.062 + 0.03 * smoothstep(0.75, 1.0, t0), 0.116), VERM, Vector3(-0.17 * cos(t0 * PI), 0, 0), 0.06)


func tora() -> void:
	tubo(Vector3.ZERO, 0.17, 0.16, 1.0, OCRE.darkened(0.12), 11)
	tubo(Vector3(0, 0.502, 0), 0.135, 0.135, 0.012, Color(0.82, 0.68, 0.48), 11)
	tubo(Vector3(0, -0.502, 0), 0.135, 0.135, 0.012, Color(0.82, 0.68, 0.48), 11)


# a porta da cozinha, com a tranca e a trava em Z
func porta() -> void:
	for i in 5:
		cx(Vector3(-0.32 + i * 0.16, 0.5, 0), Vector3(0.152, 1.0, 0.05), MAD.darkened(0.15), Vector3.ZERO, 0.25)
	for y in [0.18, 0.80]:
		cx(Vector3(0, y, 0.04), Vector3(0.78, 0.09, 0.04), MAD.darkened(0.35))
	cx(Vector3(0, 0.49, 0.04), Vector3(0.09, 0.80, 0.035), MAD.darkened(0.35), Vector3(0, 0, -0.80))
	tubo(Vector3(0.30, 0.52, 0.06), 0.035, 0.035, 0.05, Color(0.2, 0.2, 0.2))


# touça de capim, do tamanho que o capim tem para quem mede um metro
func capim() -> void:
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf() * 0.5
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(-sin(a), 0, cos(a))
		var h := rng.randf_range(0.55, 1.0)
		var cai := rng.randf_range(0.18, 0.55)
		var antes := []
		for k in 5:
			var t := k / 4.0
			var c: Vector3 = u * (0.04 + cai * t * t) + Vector3.UP * h * (t - 0.22 * t * t * cai)
			var w := 0.026 * (1.0 - t * t)
			var agora := [c - v * w, c + v * w]
			if k > 0:
				for q in [[antes[0], antes[1], agora[1]], [antes[0], agora[1], agora[0]]]:
					_tri(q, u + Vector3.UP, Color(0.34, 0.40, 0.22).lerp(Color(0.6, 0.6, 0.35), t))
			antes = agora
