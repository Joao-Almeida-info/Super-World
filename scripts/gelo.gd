extends Node3D
# O LAGO CONGELADO, no meio da Serra Branca. Espelha quem pisa, range debaixo do pé e racha onde leva pancada.
var main
var mi: MeshInstance3D
var m := ShaderMaterial.new()
var rachas: Array = []       # [posição na conta do lago, idade, tamanho]
var t := 0.0
var range_t := 2.0


func _ready() -> void:
	var w = main.world
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var R: float = w.LAGO_R + 4.0
	var raios := [0.0, 14.0, 34.0, 60.0, R]
	for j in 4:
		for i in 40:
			var q := []
			for par in [[j, i], [j + 1, i], [j + 1, i + 1], [j, i + 1]]:
				var a: float = TAU * par[1] / 40.0
				q.append(Vector3(cos(a), 0, sin(a)) * raios[par[0]])
			for k in ([0, 1, 2, 0, 2, 3] if j > 0 else [0, 1, 2]):
				st.set_normal(Vector3.UP)
				st.add_vertex(q[k])
	mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	m.shader = load("res://shaders/gelo.gdshader")
	m.set_shader_parameter("grain", w.ground_mat.get_shader_parameter("grain"))
	m.set_shader_parameter("raio", w.LAGO_R)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	visible = false


func racha(em: Vector3, tam: float) -> void:
	rachas.push_front([em - global_position, 0.0, tam])
	if rachas.size() > 6:
		rachas.pop_back()
	main.espadas.racha(em)
	main.fx.sound("crack", 1.35, -2.0)
	main.fx.sound("lam_toque", 0.55, -8.0)
	main.fx.lascas(em, int(5 + tam * 1.5), Color(0.72, 0.90, 0.98))
	main.fx.dust(em, 5, 1.4, Color(0.92, 0.97, 1.0, 0.6))


func _process(delta: float) -> void:
	var w = main.world
	if w.gelo0.x == INF or w.planet != 0 or main.masmorra != null or w.empty:
		visible = false
		return
	var p := Vector3(w.gelo0.x - w.ox, w.gelo_h + 0.02, w.gelo0.y - w.oz)
	var d: float = p.distance_to(main.player.global_position)
	visible = d < 2400.0
	if not visible:
		return
	global_position = p
	for r in rachas:
		r[1] += delta
	while not rachas.is_empty() and rachas[-1][1] > 34.0:
		rachas.pop_back()
	if d < 260.0:
		var a: Array = []
		for i in 6:
			a.append(Vector4(rachas[i][0].x + p.x, rachas[i][0].z + p.z, rachas[i][1], rachas[i][2]) if i < rachas.size() else Vector4.ZERO)
		m.set_shader_parameter("rachas", a)
		m.set_shader_parameter("rachas_n", rachas.size())
		main.espelha(m)
	t -= delta
	if t <= 0.0:
		t = 0.4
		m.set_shader_parameter("alto", w.sky_mat.sky_top_color)
		m.set_shader_parameter("beira", w.sky_mat.sky_horizon_color)
		m.set_shader_parameter("sol", w.sun.global_transform.basis.z)
		m.set_shader_parameter("luz_sol", w.sun.light_color * w.sun.light_energy)
		m.set_shader_parameter("dia", lerpf(1.0, 0.30, w.night))
		m.set_shader_parameter("fino", 1.0 if main.gfx > 0 else 0.0)
	# lago grande geme sozinho: o gelo trabalha com o frio
	if d < 130.0:
		range_t -= delta
		if range_t <= 0.0:
			range_t = randf_range(7.0, 20.0)
			main.fx.sound("crack", randf_range(0.35, 0.5), -19.0)
			main.fx.sound("lam_toque", randf_range(0.22, 0.34), -21.0)
