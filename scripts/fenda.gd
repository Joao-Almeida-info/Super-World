extends MeshInstance3D
# A lua que fica no ar depois de um corte pesado. Uma malha só para todas; cada uma anda um pouco para a frente, rasga e some.
static var lua: ArrayMesh
var t := 0.0
var vida := 0.42
var m := ShaderMaterial.new()
var vai := Vector3.ZERO


static func _lua() -> ArrayMesh:
	if lua:
		return lua
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 41:
		var u := i / 40.0
		var a := (u - 0.5) * 2.75
		var gordo := pow(sin(PI * u), 0.75)
		for v in 2:
			# o fio é um arco; por dentro ela engorda no meio e fecha em ponta dos dois lados
			var r := 1.0 if v == 1 else 1.0 - 0.36 * gordo
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(sin(a) * r, 0.0, -cos(a) * r))
	lua = st.commit()
	return lua


# onde: de onde sai (o peito). frente: para onde o golpe foi. gira: 0 deitada, PI/2 em pé. A lâmina entra pelo lado -x
static func nova(main, onde: Vector3, frente: Vector3, gira: float, tam: float, cor: Color, tinta := false, dura := 0.42, anda := 1.6) -> void:
	var f = new()
	f.mesh = _lua()
	f.vida = dura
	f.m.shader = preload("res://shaders/fenda.gdshader")
	f.m.set_shader_parameter("cor", cor)
	f.m.set_shader_parameter("tinta", 1.0 if tinta else 0.0)
	f.m.set_shader_parameter("semente", randf() * 40.0)
	f.material_override = f.m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(f)
	var fr := frente.normalized()
	var cima := Vector3.UP if absf(fr.y) < 0.95 else Vector3.RIGHT
	f.global_transform = Transform3D(Basis.looking_at(fr, cima) * Basis(Vector3.BACK, gira) * Basis.from_scale(Vector3.ONE * tam), onde)
	f.vai = fr * anda


func _process(delta: float) -> void:
	t += delta
	global_position += vai * delta * (1.0 - t / vida)
	scale *= 1.0 + delta * 0.35
	m.set_shader_parameter("idade", t / vida)
	if t >= vida:
		queue_free()
