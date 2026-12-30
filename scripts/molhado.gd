extends MultiMeshInstance3D
# DEPOIS DA CHUVA: o chão encharca devagar, seca mais devagar ainda, junta poça, espirra quando se pisa e treme com o pingo.
# A pintura está em shaders/molhado.gdshaderinc. Aqui se decide quanto, e onde alguém pisou.
const N := 170
const Tinta = preload("res://scripts/tinta.gd")
var main
var nivel := 0.0             # quanto o mundo está molhado, 0 a 1
var m := ShaderMaterial.new()
var prox := 0
var relogio := 0.0
var toques: Array = []       # [lugar, idade, força]
var pingo_t := 0.0
var pinta_t := 0.0
var limpo := false
var som_t := 0.0


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = N
	for i in N:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		multimesh.set_instance_custom_data(i, Color(-99.0, 0.0, 0.0, 0.0))
	m.shader = load("res://shaders/respingo.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-9000, -9000, -9000), Vector3(18000, 18000, 18000))
	visible = false


# chove de água, e não de neve ou cinza, e quem joga está debaixo do céu
func chove() -> float:
	var w = main.world
	if not w.planet in [0, 3] or w.frio > 0.5:
		return 0.0
	return clampf(float(main.vida.weather), 0.0, 1.0)


func fora() -> bool:
	return main.started and main.masmorra == null and not main.in_room and not main.espaco.on and not main.testing


func tick(delta: float) -> void:
	var ch := chove()
	# encharca em uns 12 segundos de chuva cheia; seca em um minuto e meio, e com sol a pino mais depressa
	if ch > 0.2:
		nivel = move_toward(nivel, 1.0, delta * 0.085 * ch)
	else:
		nivel = move_toward(nivel, 0.0, delta * (0.008 + 0.006 * (1.0 - float(main.world.night))) * (5.0 if main.world.frio > 0.5 else 1.0))
	var on: bool = nivel > 0.01 and fora()
	pinta_t -= delta
	if on or not limpo:
		if pinta_t <= 0.0:
			pinta_t = 0.05
			_pinta(ch if on else 0.0, nivel if on else 0.0)
		limpo = not on
	visible = on
	if not visible:
		toques.clear()
		return
	relogio += delta
	if relogio > 900.0:
		relogio = 0.0
		for i in N:
			multimesh.set_instance_custom_data(i, Color(-99.0, 0.0, 0.0, 0.0))
	m.set_shader_parameter("agora", relogio)
	som_t -= delta
	for t in toques:
		t[1] += delta
	while not toques.is_empty() and toques[-1][1] > 2.6:
		toques.pop_back()
	# os pingos batendo em volta
	if ch > 0.15 and main.gfx >= 2 and main.player.altitude() < 14.0:
		pingo_t += delta * 120.0 * ch
		var c: Vector3 = main.camera.global_position - main.camera.global_transform.basis.z * 5.5
		var k := 0
		while pingo_t >= 1.0 and k < 4:
			pingo_t -= 1.0
			k += 1
			var x := c.x + randf_range(-6.5, 6.5)
			var z := c.z + randf_range(-6.5, 6.5)
			if not main.world.is_water(x, z):
				_poe(Vector3(x, main.world.ground(x, z) + 0.01, z), Vector3.ZERO, randf_range(0.07, 0.14), 0.0)
		pingo_t = minf(pingo_t, 2.0)


func _mats() -> Array:
	var w = main.world
	return [w.ground_mat, w.liso_mat, w.mid_mat, w.far_mat, w.prop_mat, w.tuft_mat, w.campo.mat, w.campo.perto_mat]


func _pinta(ch: float, n: float) -> void:
	var w = main.world
	var noite := lerpf(1.0, 0.30, w.night)
	for x in _mats():
		if x == null:
			continue
		Tinta.poe(x, "molha", n)
		if n <= 0.0 or x == w.tuft_mat or x == w.campo.mat or x == w.campo.perto_mat:
			continue
		Tinta.poe(x, "m_beira", w.sky_mat.sky_horizon_color)
		if x == w.mid_mat or x == w.far_mat:
			continue
		Tinta.poe(x, "m_alto", w.sky_mat.sky_top_color)
		Tinta.poe(x, "pinga", ch)
		Tinta.poe(x, "m_poca", 1.0 if main.gfx >= 2 else 0.0)
		Tinta.poe(x, "m_dia", noite)
		x.set_shader_parameter("m_sol", w.sun.global_transform.basis.z)
		x.set_shader_parameter("m_luz", w.sun.light_color * w.sun.light_energy * (1.0 - 0.8 * w.gray))
		if main.gfx >= 2:
			main.espelha(x)
			var a: Array = []
			for i in 8:
				a.append(Vector4(toques[i][0].x, toques[i][0].z, toques[i][1], toques[i][2]) if i < toques.size() else Vector4.ZERO)
			x.set_shader_parameter("pisadas", a)
			x.set_shader_parameter("pisadas_n", mini(toques.size(), 8))
	if n > 0.0:
		m.set_shader_parameter("cor", (w.sky_mat.sky_horizon_color as Color).lerp(Color.WHITE, 0.45) * noite)


func _poe(p: Vector3, vel: Vector3, tam: float, tipo: float) -> void:
	multimesh.set_instance_transform(prox, Transform3D(Basis(vel, Vector3.UP, Vector3.BACK), p - global_position))
	multimesh.set_instance_custom_data(prox, Color(relogio, tam, tipo, randf()))
	prox = (prox + 1) % N


func molhou() -> bool:
	return visible and nivel > 0.30


# um pé bateu: anel na poça e gotas que saltam na direção do passo
func pisa(quem: Node3D, em: Vector3) -> void:
	if not molhou():
		return
	var v: Vector3 = quem.velocity
	v.y = 0.0
	var f := clampf(v.length() / 9.0, 0.0, 1.0)
	_anel(em, 0.35 + 0.75 * f)
	if main.player.global_position.distance_squared_to(em) > 900.0:
		return
	for i in int(1 + 5 * f * nivel):
		var a := randf() * TAU
		_poe(em + Vector3(0, 0.03, 0), Vector3(cos(a), 0, sin(a)) * randf_range(0.4, 1.0 + 1.3 * f) + v * 0.22 + Vector3.UP * randf_range(1.0, 1.5 + 1.5 * f), randf_range(0.014, 0.030), 1.0)


# pancada no chão molhado: caiu, pousou, escorregou. Em vez de poeira sobe água
func espirra(em: Vector3, quantas: int, largo: float) -> void:
	_anel(em, clampf(0.6 + largo * 0.5, 0.6, 2.4))
	for i in mini(quantas * 4, 44):
		var a := randf() * TAU
		_poe(em + Vector3(cos(a) * 0.25, 0.04, sin(a) * 0.25), Vector3(cos(a), 0, sin(a)) * largo * randf_range(0.7, 1.9) + Vector3.UP * randf_range(1.4, 2.2 + largo * 0.9), randf_range(0.018, 0.042), 1.0)
	if som_t <= 0.0 and largo > 0.9:
		som_t = 0.22
		main.fx.sound("agua", randf_range(1.15, 1.35), clampf(-17.0 + largo * 3.0, -16.0, -7.0))


func _anel(p: Vector3, forca: float) -> void:
	toques.push_front([p, 0.0, forca])
	if toques.size() > 8:
		toques.pop_back()


# o mapa andou: os anéis andam junto
func shift(by: Vector3) -> void:
	for t in toques:
		t[0] += by
