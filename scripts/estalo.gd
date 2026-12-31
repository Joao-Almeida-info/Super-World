extends Node3D
# ONDE O SOCO E O KI BATEM. Pontas de tinta em 3D que abrem para o lado da força, pingos que voam e caem, e um aro de uma pincelada só.
# No golpe forte a força ATRAVESSA: sai uma segunda flor, mais fina, do outro lado do corpo.
const Poder = preload("res://scripts/poder.gd")
static var espinho: ArrayMesh
static var pingo: SphereMesh
var t := 0.0
var fim := 0.4
var mats: Array = []


static func _espinho() -> ArrayMesh:
	if espinho == null:
		espinho = Poder.Forja.cano([Vector3(0, 0, 0), Vector3(0.02, 0.16, 0), Vector3(0.05, 0.45, 0.02), Vector3(0.02, 0.78, 0.03), Vector3(-0.05, 1.0, 0.02)], [0.030, 0.105, 0.085, 0.038, 0.002], 6)
	return espinho


func _grupo(malha: Mesh, lista: Array, modo: int, cresce: float, cor: Color) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = lista.size()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i][0])
		mm.set_instance_custom_data(i, Color(lista[i][1], randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/tinta_viva.gdshader")
	for q in [["cor", cor], ["modo", modo], ["cresce", cresce], ["em_pe", 1.0]]:
		m.set_shader_parameter(q[0], q[1])
	mats.append(m)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	add_child(mi)


# forca: 0 leve, 1 forte. ao_longo zero: abre para todo lado (ki que estoura)
static func nova(pai: Node3D, onde: Vector3, ao_longo: Vector3, cor: Color, tam: float, forte: bool) -> Node3D:
	var e = new()
	e.fim = 0.58 if forte else 0.34
	pai.add_child(e)
	e.global_position = onde
	var d := ao_longo.normalized()
	var todo := d == Vector3.ZERO
	var q := []
	var n := (20 if forte else 12) + (5 if todo else 0)
	for i in n:
		var v := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		if not todo:
			# a maior parte volta em leque para quem bateu; algumas acompanham a força
			var lado := (v - d * v.dot(d)).normalized()
			v = (lado + d * randf_range(-0.75, 0.30)).normalized()
		var c := randf_range(0.35, 0.85) * tam * (1.6 if i % 5 == 0 else 0.8)
		q.append([Poder._em(v * 0.05 * tam, v, Vector3(0.44 * tam, c, 0.44 * tam), randf() * TAU), 0.012 * (i % 3)])
	e._grupo(_espinho(), q, 8, 0.055, cor)
	if forte and not todo:
		q = []
		for i in 7:
			var v := (d + Vector3(randfn(0, 0.26), randfn(0, 0.26), randfn(0, 0.26))).normalized()
			q.append([Poder._em(d * 0.26 * tam, v, Vector3(0.50, randf_range(0.9, 1.7), 0.50) * tam, randf() * TAU), 0.05 + 0.012 * i])
		e._grupo(_espinho(), q, 8, 0.08, cor)
	if pingo == null:
		pingo = SphereMesh.new()
		pingo.radius = 0.5
		pingo.height = 1.0
		pingo.radial_segments = 6
		pingo.rings = 3
	q = []
	for i in (14 if forte else 6):
		var v := (Vector3(randfn(0, 1), randfn(0.25, 1), randfn(0, 1)).normalized() + d * 0.8).normalized()
		var g := randf_range(0.025, 0.070) * tam
		q.append([Poder._em(Vector3.ZERO, v, Vector3(g, g * 1.9, g)), 0.0])
	e._grupo(pingo, q, 9, 0.03, cor)
	return e


func _process(delta: float) -> void:
	t += delta
	for m in mats:
		m.set_shader_parameter("tempo", t)
		m.set_shader_parameter("some", smoothstep(fim * 0.42, fim, t))
	if t >= fim:
		queue_free()
