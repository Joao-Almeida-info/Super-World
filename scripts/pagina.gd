extends MeshInstance3D
# O MUNDO É PAPEL e a Nanquim corta papel. O corte corre, as duas abas se enrolam para fora e atrás aparece o desenho que estava embaixo.
# `fecha` solta as abas: elas voltam num estalo. Ver `shaders/pagina.gdshader`.
static var folha: ArrayMesh
var m := ShaderMaterial.new()
var t := 0.0
var vida := 1.2
var abre := 0.0
var vel := 0.0
var fio := 0.08
var fim := -1.0


static func _folha() -> ArrayMesh:
	if folha:
		return folha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 72
	for l in [0.0, 1.0, -1.0]:
		var M := 2 if l == 0.0 else 9
		for i in N:
			for j in M:
				for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
					st.set_uv2(Vector2(l, 0))
					st.add_vertex(Vector3(q[0] * 2.0 / N - 1.0, q[1] * 2.0 / M - 1.0 if l == 0.0 else q[1] / float(M), 0))
	st.index()
	folha = st.commit()
	return folha


static func nova(main, onde: Vector3, ao_longo: Vector3, olha: Vector3, meio: float, alto: float, cor: Color, dura := 1.2, fio_ := 0.08) -> MeshInstance3D:
	var r = new()
	r.mesh = _folha()
	r.vida = dura
	r.fio = fio_
	r.m.shader = preload("res://shaders/pagina.gdshader")
	for q in [["cor", cor], ["meio", meio], ["alto", alto], ["semente", randf() * 30.0], ["corre", 0.0], ["abre", 0.0]]:
		r.m.set_shader_parameter(q[0], q[1])
	r.material_override = r.m
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.custom_aabb = AABB(Vector3(-meio, -alto * 2.0, -1.0), Vector3(meio * 2.0, alto * 4.0, 2.0 + alto))
	main.add_child(r)
	var x := ao_longo.normalized()
	var z := olha - x * olha.dot(x)
	z = z.normalized() if z.length() > 0.05 else x.cross(Vector3.UP).normalized()
	r.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z), onde)
	return r


func fecha() -> void:
	if fim < 0.0:
		fim = 0.0


func _process(delta: float) -> void:
	t += delta
	m.set_shader_parameter("tempo", t)
	m.set_shader_parameter("corre", clampf(t / maxf(fio, 0.01), 0.0, 1.0))
	if t > fio * 0.5 and fim < 0.0:
		# papel tem mola: abre rápido, passa, volta, e fica tremendo de leve
		vel += ((1.0 - abre) * 210.0 - vel * 15.0) * delta
		abre = clampf(abre + vel * delta, 0.0, 1.3)
		if t > vida:
			fecha()
	if fim >= 0.0:
		fim += delta
		abre = maxf(0.0, abre - delta * (1.5 + fim * 60.0))
		if abre <= 0.0:
			queue_free()
	m.set_shader_parameter("abre", abre + (0.02 * sin(t * 17.0) if fim < 0.0 else 0.0))
