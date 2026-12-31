extends MeshInstance3D
# UMA RACHADURA NO AR, com outro lugar dentro (`shaders/rasgo_ar.gdshader`). Nasce como um fio de luz, abre num estalo,
# fica o tempo que mandarem, e volta a ser fio. `chama` puxa ela para um ponto: é assim que a bainha engole as que ele abriu.
static var tira: ArrayMesh
var main
var m := ShaderMaterial.new()
var t := 0.0
var mao := false            # outro manda nos parâmetros (a costura)
var fio := 0.10             # quanto tempo é só um fio
var vida := 1.5
var alto := 0.4
var meio := 1.5
var abre := 0.0
var vel := 0.0
var fechando := -1.0
var alvo = null             # Callable que diz onde está a bainha
var voa := 0.0
var de := Transform3D()
var acabou := Callable()


static func _tira() -> ArrayMesh:
	if tira:
		return tira
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 48
	var M := 6
	for i in N:
		for j in M:
			var q := []
			for p in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				q.append(Vector3(p[0] * 2.0 / N - 1.0, p[1] * 2.0 / M - 1.0, 0))
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])
	tira = st.commit()
	return tira


# onde e para que lado corre (ao_longo); a janela olha para `olha`
static func nova(main_, onde: Vector3, ao_longo: Vector3, olha: Vector3, meio_: float, alto_: float, c: Color, c2: Color, dura := 1.5, fio_ := 0.10) -> MeshInstance3D:
	var r = new()
	r.main = main_
	r.mesh = _tira()
	r.vida = dura
	r.fio = fio_
	r.meio = meio_
	r.alto = alto_
	r.m.shader = preload("res://shaders/rasgo_ar.gdshader")
	for q in [["cor", c], ["cor2", c2], ["meio", meio_], ["alto", alto_], ["semente", randf() * 30.0], ["corre", 0.0], ["abre", 0.0], ["camadas", 0.0 if main_.get("gfx") == 0 else 1.0]]:
		r.m.set_shader_parameter(q[0], q[1])
	r.material_override = r.m
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.extra_cull_margin = meio_ * 1.2 + alto_
	main_.add_child(r)
	var x := ao_longo.normalized()
	var z := olha - x * olha.dot(x)
	z = z.normalized() if z.length() > 0.05 else x.cross(Vector3.UP).normalized()
	r.global_transform = Transform3D(Basis(x, z.cross(x).normalized(), z), onde)
	return r


func chama(onde: Callable, espera := 0.0) -> void:
	if alvo == null:
		alvo = onde
		voa = -espera
		de = global_transform


func fecha() -> void:
	if fechando < 0.0:
		fechando = 0.0


func _process(delta: float) -> void:
	if mao:
		return
	t += delta
	m.set_shader_parameter("idade", t)
	m.set_shader_parameter("corre", clampf(t / 0.07, 0.0, 1.0))
	if alvo != null:
		voa += delta
		if voa > 0.0:
			var u := clampf(voa / 0.20, 0.0, 1.0)
			var e := u * u
			var p: Vector3 = alvo.call()
			abre = move_toward(abre, 0.10, delta * 9.0)
			var d := (p - de.origin)
			var x := global_transform.basis.x.normalized().slerp(d.normalized() if d.normalized().dot(global_transform.basis.x) > -0.98 else -d.normalized(), minf(1.0, delta * 22.0)).normalized()
			var z := global_transform.basis.z
			z = (z - x * z.dot(x)).normalized()
			global_transform = Transform3D(Basis(x, z.cross(x), z), de.origin.lerp(p, e))
			m.set_shader_parameter("meio", meio * lerpf(1.0, 0.22, e))
			m.set_shader_parameter("abre", abre)
			if u >= 1.0:
				if acabou.is_valid():
					acabou.call()
				queue_free()
			return
	elif t > fio and fechando < 0.0:
		# mola curta: passa um pouco do ponto e assenta
		vel += ((1.0 - abre) * 420.0 - vel * 26.0) * delta
		abre = clampf(abre + vel * delta, 0.0, 1.25)
		if t > vida:
			fechando = 0.0
	if fechando >= 0.0:
		fechando += delta
		abre = maxf(0.0, abre - delta * (3.0 + fechando * 60.0))
		if fechando > 0.26:
			queue_free()
	m.set_shader_parameter("abre", abre)
	m.set_shader_parameter("forca", 1.0 + 1.6 * exp(-maxf(t - fio, 0.0) * 12.0) * float(t > fio) + (0.8 if t < fio else 0.0) + (1.2 if fechando >= 0.0 else 0.0))
	m.set_shader_parameter("some", smoothstep(0.14, 0.26, fechando))
