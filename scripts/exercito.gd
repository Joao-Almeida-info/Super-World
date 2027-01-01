extends Node3D
# O EXÉRCITO DA ABERTURA: mil homens de chapéu de palha, capa curta e lança, num desenho só. Quem mexe cada um é a placa de vídeo:
# parados eles respiram e a lança balança; no clique o corte passa e eles sobem, os da frente primeiro.
var gente: MultiMeshInstance3D
var faixas: MultiMeshInstance3D
var mat := ShaderMaterial.new()
var lista: Array = []
var w
var olha := Vector3.FORWARD
var t := 0.0


static func _roda(st: SurfaceTool, perfil: Array, cor: Color, lados := 7, o := Vector3.ZERO, sombra := 0.0) -> void:
	for i in perfil.size() - 1:
		for j in lados:
			var q := []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * k[1] / lados
				q.append(o + Vector3(cos(a) * perfil[k[0]][1], perfil[k[0]][0], sin(a) * perfil[k[0]][1]))
			var n: Vector3 = (q[3] - q[0]).cross(q[1] - q[0])
			if n.length() < 0.00001:
				n = (q[2] - q[1]).cross(q[1] - q[0])
			n = n.normalized()
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(n)
				st.set_color(cor.darkened(sombra * i / perfil.size()))
				st.add_vertex(q[k])


static func homem() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pano := Color(0.17, 0.16, 0.20)
	for s in [-0.11, 0.11]:
		_roda(st, [[0.72, 0.085], [0.38, 0.072], [0.10, 0.060], [0.0, 0.085]], Color(0.10, 0.09, 0.11), 5, Vector3(s, 0, 0.05 * signf(s)))
	_roda(st, [[1.50, 0.07], [1.42, 0.20], [1.20, 0.25], [0.95, 0.27], [0.62, 0.33]], pano, 8)            # capa curta
	_roda(st, [[1.72, 0.05], [1.62, 0.095], [1.50, 0.075]], Color(0.72, 0.52, 0.40), 6)                    # rosto
	_roda(st, [[1.86, 0.0], [1.80, 0.07], [1.64, 0.34], [1.63, 0.33], [1.70, 0.10]], Color(0.66, 0.54, 0.32), 9)   # chapéu
	_roda(st, [[1.32, 0.05], [1.02, 0.06], [1.00, 0.0]], pano.darkened(0.2), 5, Vector3(0.28, 0, 0.16))     # braço que segura
	_roda(st, [[0.0, 0.016], [2.45, 0.014]], Color(0.20, 0.13, 0.09), 4, Vector3(0.34, 0, 0.22))           # haste
	_roda(st, [[2.45, 0.020], [2.55, 0.045], [2.86, 0.0]], Color(0.78, 0.82, 0.90), 4, Vector3(0.34, 0, 0.22))     # ferro
	return st.commit()


static func bandeira() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_roda(st, [[0.0, 0.03], [5.2, 0.024]], Color(0.12, 0.09, 0.08), 5)
	for i in 8:
		for q in [[0, i], [1, i], [1, i + 1], [0, i], [1, i + 1], [0, i + 1]]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2(q[0], q[1] / 8.0))
			st.set_color(Color(0.56, 0.09, 0.08) if q[1] > 1 else Color(0.06, 0.05, 0.06))
			st.add_vertex(Vector3(q[0] * 0.95, 5.15 - q[1] * 0.38, 0))
	return st.commit()


# `onde` no mundo, `para` a direção em que a câmera olha (eles encaram o contrário)
func monta(world, onde: Vector3, para: Vector3, quantos: int) -> void:
	w = world
	olha = Vector3(para.x, 0, para.z).normalized()
	global_position = onde
	mat.shader = preload("res://shaders/exercito.gdshader")
	var r := RandomNumberGenerator.new()
	r.seed = 1000
	var filas := 34
	var por := quantos / filas
	var lado := olha.cross(Vector3.UP)
	for i in filas:
		var d := 20.0 + 170.0 * pow(float(i) / (filas - 1), 1.7)
		for j in por:
			var x := ((j + 0.5) / por - 0.5) * (16.0 + d * 1.25) + r.randf_range(-0.35, 0.35) * (1.0 + d * 0.02)
			lista.append([olha * (d + r.randf_range(-0.5, 0.5)) + lado * x, r.randf(), d])
	for q in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true          # sem a cor de cada um, a placa lê preto
		mm.use_custom_data = true
		mm.mesh = homem() if q == 0 else bandeira()
		mm.instance_count = lista.size() if q == 0 else lista.size() / 26
		for i in mm.instance_count:
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = mat
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		x.custom_aabb = AABB(Vector3(-400, -80, -400), Vector3(800, 300, 800))
		add_child(x)
		if q == 0:
			gente = x
		else:
			faixas = x


# o chão de cada um, aos poucos
var feitos := 0
func planta(n := 70) -> void:
	var b := Basis.looking_at(olha, Vector3.UP)      # a malha olha para +Z, que é para quem está de frente para eles
	while n > 0 and feitos < lista.size():
		var q: Array = lista[feitos]
		var p: Vector3 = global_position + q[0]
		p.y = w.height(p.x + w.ox, p.z + w.oz)
		var g := Transform3D(b.rotated(Vector3.UP, (q[1] - 0.5) * 0.35).scaled(Vector3.ONE * lerpf(0.94, 1.08, fposmod(q[1] * 7.0, 1.0))), p - global_position)
		gente.multimesh.set_instance_transform(feitos, g)
		var dado := Color(q[1], fposmod(q[1] * 13.7, 1.0), fposmod(q[1] * 91.3, 1.0), q[2])
		gente.multimesh.set_instance_custom_data(feitos, dado)
		if feitos % 26 == 7 and feitos / 26 < faixas.multimesh.instance_count:
			faixas.multimesh.set_instance_transform(feitos / 26, g)
			faixas.multimesh.set_instance_custom_data(feitos / 26, dado)
		feitos += 1
		n -= 1


func anda(delta: float, clique: float) -> void:
	t += delta
	mat.set_shader_parameter("tempo", t)
	mat.set_shader_parameter("clique", clique)
