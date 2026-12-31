extends MeshInstance3D
# O CORTE QUE SAI DA LÂMINA E VAI EMBORA. Tem grossura: por fora é um fio, por dentro engorda e enrola a beirada, com fios soltos e lascas junto.
# Vira sozinho um pouco para a câmera: de costas para quem joga, um corte em pé seria só uma linha.
static var formas := []
var t := 0.0
var vida := 1.15
var m := ShaderMaterial.new()
var de := Vector3.ZERO
var vai := Vector3.ZERO
var gira := 0.0
var tam := 1.0
var b0 := Basis()


# uma casca de luas: corpo, fios de dentro, lascas e o clarão de fora
static func _forma(k: int) -> ArrayMesh:
	while formas.size() <= k:
		formas.append(null)
	if formas[k]:
		return formas[k]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + k * 13
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var peca := func(a0: float, a1: float, r0: float, larg: float, gros: float, enrola: float, id: float, sorte: float, c: Vector3, N: int, S: int) -> void:
		var pts := []
		for i in N + 1:
			var u := float(i) / N
			var a := lerpf(a0, a1, u)
			# gorda depois do meio, pontuda nas duas pontas
			var g := pow(sin(PI * pow(u, 1.25)), 0.62)
			var l := []
			for j in S * 2:
				var volta := float(j) / (S * 2) * TAU
				var s := 0.5 - 0.5 * cos(volta)              # 0 fio de fora, 1 fio de dentro
				var e := sin(volta) * gros * g * (1.0 - 0.45 * s)
				var r := r0 - larg * g * s
				var z := e + enrola * g * (s * s) - enrola * 0.35 * g * sin(PI * s)
				# a ponta final dobra para dentro, como pano no vento
				z += enrola * smoothstep(0.55, 1.0, u) * (0.75 + s * g)
				l.append([c + Vector3(sin(a) * r, z, -cos(a) * r), Vector2(u, s)])
			pts.append(l)
		for i in N:
			for j in S * 2:
				var j2 := (j + 1) % (S * 2)
				for q in [[i, j], [i + 1, j], [i + 1, j2], [i, j], [i + 1, j2], [i, j2]]:
					var v: Array = pts[q[0]][q[1]]
					st.set_uv(v[1])
					st.set_uv2(Vector2(id, sorte))
					st.add_vertex(v[0])
	peca.call(-1.55, 1.45, 1.0, 0.44, 0.055, 0.20, 0.0, 0.3, Vector3.ZERO, 48, 7)
	for i in 4:
		# fios que se soltam da borda de dentro e terminam antes ou depois dela
		var a: float = rng.randf_range(-1.30, -0.7)
		peca.call(a, rng.randf_range(0.8, 1.52), 0.53 - 0.055 * i, 0.013 - 0.002 * i, 0.006, 0.02, 1.0, rng.randf(), Vector3(0, 0.15 - 0.02 * i, 0), 30, 2)
	for i in 9:
		# lascas soltas dentro da curva
		var a: float = rng.randf_range(-0.9, 0.9)
		var r: float = rng.randf_range(0.18, 0.52)
		var w: float = rng.randf_range(0.05, 0.20)
		peca.call(a - w, a + w, r, rng.randf_range(0.012, 0.035), 0.010, 0.02, 0.0 if i % 3 else 1.0, rng.randf(), Vector3(0, rng.randf_range(-0.12, 0.16), 0), 8, 2)
	# clarão
	for i in 44:
		var q := []
		for p in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var u: float = p[0] / 44.0
			var a := lerpf(-1.55, 1.45, u)
			var r: float = 1.0 + p[1] * 0.13 * pow(sin(PI * u), 0.5)
			q.append([Vector3(sin(a) * r, 0.20 * 0.75 * smoothstep(0.55, 1.0, u), -cos(a) * r), Vector2(u, p[1])])
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_uv(q[j][1])
			st.set_uv2(Vector2(2.0, 0.0))
			st.add_vertex(q[j][0])
	st.generate_normals()
	formas[k] = st.commit()
	return formas[k]


# onde: o peito. frente: para onde o golpe foi. gira_: 0 deitado, PI/2 em pé. anda: quantos metros ele voa
static func nova(main, onde: Vector3, frente: Vector3, gira_: float, tam_: float, cor: Color, cor2: Color, dura := 1.15, anda := 7.0) -> MeshInstance3D:
	var f = new()
	f.mesh = _forma(0)
	f.vida = dura
	f.tam = tam_
	f.m.shader = preload("res://shaders/lua3d.gdshader")
	f.m.set_shader_parameter("cor", cor)
	f.m.set_shader_parameter("cor2", cor2)
	f.m.set_shader_parameter("semente", randf() * 40.0)
	f.m.set_shader_parameter("nasce", 0.0)
	f.material_override = f.m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.extra_cull_margin = tam_
	main.add_child(f)
	var fr := frente.normalized()
	var b := Basis.looking_at(fr, Vector3.UP if absf(fr.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, gira_)
	# de quina para a câmera? tomba até mostrar a barriga
	var cam = main.get("camera")
	if cam:
		var v: Vector3 = ((cam.global_position as Vector3) - onde).normalized()
		var olho := b.y.dot(v)
		var quer := 0.80
		if absf(olho) < quer:
			var melhor := b
			for i in 31:
				var c := Basis(b.x, 0.065 * (i - 15)) * b
				var ganho := minf(absf(c.y.dot(v)), quer) - 0.10 * absf(i - 15) / 15.0      # tomba só o preciso
				if ganho > minf(absf(melhor.y.dot(v)), quer) - 0.10 * melhor.y.angle_to(b.y) / 0.97:
					melhor = c
			b = melhor
	f.b0 = b
	f.de = onde
	f.vai = fr * anda
	f.gira = randf_range(-0.12, 0.12)
	f._poe(0.0)
	return f


func _poe(k: float) -> void:
	var e := 1.0 - pow(1.0 - k, 2.2)
	var s := tam * (0.72 + 0.28 * (1.0 - exp(-t * 26.0)) + 0.55 * e)
	global_transform = Transform3D((b0 * Basis(Vector3.UP, gira * e)).scaled(Vector3.ONE * s), de + vai * e)


func _process(delta: float) -> void:
	t += delta
	var k := clampf(t / vida, 0.0, 1.0)
	_poe(k)
	m.set_shader_parameter("idade", t)
	m.set_shader_parameter("nasce", clampf(t / 0.11, 0.0, 1.0))
	m.set_shader_parameter("some", smoothstep(0.52, 1.0, k))
	if t >= vida:
		queue_free()
