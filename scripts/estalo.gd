extends Node3D
# ONDE O SOCO E O KI BATEM. A ordem é a que a pesquisa mostrou em todo jogo bom: clarão branco inteiro no primeiro quadro, estrela que segura
# e afina, linhas de foco, anel de pressão no rumo do golpe, faíscas que o ar freia, e só depois a fumaça. Leve dura 0,3 s; forte, 0,6 s.
const L = preload("res://scripts/luz_ki.gd")
var t := 0.0
var fim := 0.3
var folha: ShaderMaterial
var fa: Array = []
var aneis: Array = []


static func nova(pai: Node3D, onde: Vector3, ao_longo: Vector3, cor: Color, tam: float, forte: bool) -> Node3D:
	var e = new()
	e.fim = 0.62 if forte else 0.36
	pai.add_child(e)
	e.global_position = onde
	var d := ao_longo.normalized()
	var todo := d == Vector3.ZERO
	e.folha = L.tinta("golpe", {"cor": cor, "forte": 1.0 if forte else 0.0, "semente": randf() * 30.0, "k": 0.0})
	var q := L.no(L.quad(), e.folha, tam * 2.0)
	q.scale = Vector3.ONE * tam * (1.75 if forte else 1.35)
	e.add_child(q)
	# faíscas: um leque para o lado da força, e umas poucas que voltam
	var li := []
	for i in (30 if forte else 13):
		var v := Vector3(randfn(0, 1), randfn(0.1, 1), randfn(0, 1)).normalized()
		if not todo:
			v = (v * 0.85 + d * (1.0 if i % 4 else -0.6)).normalized()
		li.append([v * randf_range(4.0, 13.0 if forte else 8.5) * tam, randf_range(0.010, 0.024) * (1.3 if forte else 1.0)])
	var f1 := L.faiscas(li, cor, 0.55 if forte else 0.30)
	e.fa.append(f1.material_override)
	e.add_child(f1)
	# pressão: um anel no leve; no forte três, um atrás do outro, cada um maior, e a força sai do outro lado do corpo
	if not todo or forte:
		for i in (3 if forte else 1):
			var m := L.tinta("anel", {"cor": cor.lerp(Color.WHITE, 0.35 * i), "semente": randf(), "some": 0.0})
			var a := L.no(L.anel(), m)
			var y := d if not todo else Vector3.UP
			a.quaternion = Quaternion(Vector3.UP, y) if y.dot(Vector3.UP) > -0.99 else Quaternion(Vector3.RIGHT, PI)
			a.position = y * (0.28 * i * tam if not todo else 0.0)
			a.visible = false
			e.add_child(a)
			e.aneis.append([a, m, 0.050 * i, [0.75, 1.15, 1.70][i] * tam * (1.0 if forte else 0.8), [0.22, 0.30, 0.42][i]])
	e._process(0.0)
	return e


func _process(delta: float) -> void:
	t += delta
	folha.set_shader_parameter("k", clampf(t / (fim * 0.72), 0.0, 1.0))
	for m in fa:
		m.set_shader_parameter("tempo", t)
	for a in aneis:
		var k: float = (t - a[2]) / a[4]
		a[0].visible = k >= 0.0 and k < 1.0
		if a[0].visible:
			var o := 1.0 - pow(1.0 - k, 3.0)
			a[0].scale = Vector3.ONE * a[3] * lerpf(0.18, 1.0, o)
			a[1].set_shader_parameter("some", k)
	if t >= fim:
		queue_free()
