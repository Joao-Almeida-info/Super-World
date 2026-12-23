extends MultiMeshInstance3D
# Camada de nuvens de verdade, para voar no meio. Os novelos ficam presos ao mapa e dão a volta em torno do jogador.
var main
var pts: Array = []       # [posição no mapa, altura, tamanho, semente]
var mat := ShaderMaterial.new()
const SPAN := 2600.0
var inside := 0.0
var wind := 0.0
var turn := 0
var last_o := Vector2.ZERO
var where: Array = []


func setup(m) -> void:
	main = m
	mat.shader = load("res://shaders/nuvem.gdshader")
	mat.set_shader_parameter("novelos", load("res://sky/novelos.png"))
	mat.set_shader_parameter("trail", hole())
	mat.set_shader_parameter("reach", SPAN * 0.5)
	mat.render_priority = 2
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0
	custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 2000, 4000))
	size(main.gfx)
	_rest()


# grupos de novelos: base chata, topo empilhado
func size(gfx: int) -> void:
	pts.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for g in [11, 18, 26, 22][gfx]:
		var c := Vector2(rng.randf(), rng.randf()) * SPAN
		var h: float = [210.0, 300.0, 420.0][g % 3] + rng.randf_range(-30, 40)
		var big := rng.randf_range(0.8, 1.5)
		var n := rng.randi_range(3, 5)
		for i in n:
			var a := rng.randf() * TAU
			var r := (rng.randf() * 0.7 + 0.2) * 110.0 * big if i > 0 else 0.0
			pts.append([c + Vector2(cos(a) * r * 1.4, sin(a) * r), h + rng.randf_range(-8.0, 16.0), rng.randf_range(82.0, 128.0) * big * (1.0 if i == 0 else 0.72), rng.randf()])
	multimesh.instance_count = pts.size()
	for i in pts.size():
		multimesh.set_instance_custom_data(i, Color(pts[i][3], 0, 0, 0))


func tick(delta: float) -> void:
	var w = main.world
	var on: bool = main.started and not main.espaco.on and not main.in_room and main.corte.kind == "" and main.epilogo.kind == ""
	visible = on
	if not on:
		inside = 0.0
		return
	wind += delta * 3.0
	var cam: Vector3 = main.camera.global_position
	var a := Vector2(cam.x + w.ox, cam.z + w.oz)
	var base: float = maxf(w.spawn_h, 0.0)
	var deep := 0.0
	global_position = Vector3.ZERO
	# elas quase não andam: a posição é refeita de vez em quando, ou quando a origem do mapa muda
	turn -= 1
	var o := Vector2(w.ox, w.oz)
	if turn <= 0 or o != last_o or where.size() != pts.size():
		turn = 8
		last_o = o
		where.resize(pts.size())
		for i in pts.size():
			var p: Array = pts[i]
			var x: float = fposmod(p[0].x + wind - a.x + SPAN * 0.5, SPAN) - SPAN * 0.5 + cam.x
			var z: float = fposmod(p[0].y - a.y + SPAN * 0.5, SPAN) - SPAN * 0.5 + cam.z
			where[i] = Vector3(x, base + float(p[1]), z)
			multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(p[2])), where[i]))
	for i in pts.size():
		var dv: Vector3 = cam - where[i]
		if absf(dv.x) > 130.0 or absf(dv.z) > 130.0:
			continue
		dv.y *= 1.7
		var d: float = dv.length() / float(pts[i][2])
		if d < 0.62:
			deep = maxf(deep, 1.0 - d / 0.62)
	inside = lerpf(inside, clampf(deep * 1.6, 0.0, 1.0), 1.0 - exp(-5.0 * delta))
	var hor: Color = w.sky_mat.sky_horizon_color
	var day: Color = w.sun.light_color
	var dark: float = w.night
	mat.set_shader_parameter("sun_dir", w.sun_dir)
	mat.set_shader_parameter("lit", Color(1.0, 1.0, 1.0).lerp(day, 0.62).lerp(Color(0.34, 0.38, 0.58), dark * 0.9))
	mat.set_shader_parameter("shade", hor.lerp(Color(0.60, 0.66, 0.86), 0.55).lerp(Color(0.10, 0.12, 0.24), dark * 0.9))
	mat.set_shader_parameter("back", hor)
	mat.set_shader_parameter("power", 1.0 if w.planet != 4 else 0.7)
	_tear(delta)
	# dentro da nuvem a vista some e volta
	if inside > 0.01:
		w.env.fog_density = maxf(w.env.fog_density, lerpf(0.0003, 0.030, inside * inside))
		w.env.fog_light_color = w.env.fog_light_color.lerp(Color(1, 1, 1).lerp(day, 0.5).lerp(Color(0.2, 0.22, 0.36), dark), inside * 0.8)


# ---------------------------------------------------------------- rasgar, molhar e deixar rastro
var path: Array = []        # [posição no mapa, idade, abertura]
var step := 0.0
var wet := 0.0               # umidade: enche dentro da nuvem, seca do lado de fora
var lens: ColorRect
var lens_m := ShaderMaterial.new()
var ribbons: Array = []
var rib_m := ShaderMaterial.new()
var mist: CPUParticles3D
var was_in := false


func hole() -> PackedVector4Array:
	var a := PackedVector4Array()
	a.resize(12)
	return a


func _rest() -> void:
	rib_m.shader = load("res://shaders/vapor.gdshader")
	rib_m.set_shader_parameter("grain", main.world.ground_mat.get_shader_parameter("grain"))
	rib_m.render_priority = 3
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = ImmediateMesh.new()
		m.material_override = rib_m
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 2000.0
		m.top_level = true
		add_child(m)
		ribbons.append([m, []])
	mist = main.agua._parts(26, 1.5, 3.2)
	mist.gravity = Vector3.ZERO
	mist.damping_min = 2.0
	mist.damping_max = 4.0
	mist.spread = 40.0
	mist.scale_amount_min = 0.7
	mist.scale_amount_max = 2.0
	lens = ColorRect.new()
	lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens_m.shader = load("res://shaders/gotas.gdshader")
	lens.material = lens_m
	lens.visible = false


func _tear(delta: float) -> void:
	if lens.get_parent() == null:
		main.hud.get_parent().add_child(lens)
		main.hud.get_parent().move_child(lens, 0)
	var w = main.world
	var p = main.player
	var off := Vector3(w.ox, 0, w.oz)
	var at: Vector3 = p.global_position + Vector3(0, 0.9, 0)
	var sp: float = p.velocity.length()
	var body := _inside(at)
	# caminho aberto na nuvem: quanto mais rápido, mais largo
	for q in path:
		q[1] += delta
	while not path.is_empty() and path[path.size() - 1][1] > 7.0:
		path.pop_back()
	step += sp * delta
	if step > 13.0 or path.is_empty():
		step = 0.0
		path.push_front([at + off, 0.0, clampf(5.0 + sp * 0.075, 5.0, 19.0)])
		if path.size() > 12:
			path.pop_back()
	var h := hole()
	for i in path.size():
		var q: Array = path[i]
		var v: Vector3 = q[0] - off
		h[i] = Vector4(v.x, v.y, v.z, q[2] * (0.55 + minf(q[1] * 0.9, 0.75)) * (1.0 - smoothstep(4.5, 7.0, q[1])))
	mat.set_shader_parameter("trail", h)
	# umidade
	if body > 0.05:
		wet = minf(1.0, wet + delta * (0.5 + 1.2 * body))
		if not was_in and sp > 20.0:
			was_in = true
			main.fx.sound("whoosh", 0.55, -4.0)
			main.fx.sound("vapor", 0.8, -12.0)
			main.ajustes.buzz(25)
	else:
		wet = maxf(0.0, wet - delta * 0.16)
		if was_in and body <= 0.0:
			was_in = false
	mist.emitting = body > 0.08 and sp > 12.0
	mist.global_position = at + p.velocity * 0.02
	mist.direction = -p.velocity.normalized() if sp > 1.0 else Vector3.UP
	mist.initial_velocity_min = 2.0
	mist.initial_velocity_max = 9.0
	var hue := Color(1, 1, 1).lerp(w.sun.light_color, 0.45).lerp(Color(0.40, 0.45, 0.66), w.night * 0.85)
	mist.color = Color(hue, 0.35)
	rib_m.set_shader_parameter("tint", hue)
	# gotas na lente
	var lw := maxf(wet if body <= 0.05 else wet * 0.7, main.agua.lens)
	lens.visible = lw > 0.03
	if lens.visible:
		lens_m.set_shader_parameter("wet", lw)
		lens_m.set_shader_parameter("rush", clampf(sp / 90.0, 0.0, 1.0))
		lens_m.set_shader_parameter("aspect", lens.size.x / maxf(lens.size.y, 1.0))
	# rastro: sai das mãos e dos pés enquanto ele está molhado, ou quando corta o ar muito rápido
	var fast := clampf((sp - 150.0) / 140.0, 0.0, 0.30) if p.flying else 0.0
	var want := maxf(fast, clampf(wet * 1.3, 0.0, 1.0) if p.flying and sp > 14.0 else 0.0)
	var from := [p.bone_at("hand_l"), p.bone_at("hand_r"), p.bone_at("foot_l").lerp(p.bone_at("foot_r"), 0.5)]
	for i in 3:
		_ribbon(ribbons[i], from[i] + off, off, want * (1.0 if i < 2 else 0.75), delta, 0.10 if i < 2 else 0.22)


# quanto um ponto está dentro de alguma nuvem
func _inside(at: Vector3) -> float:
	var k := 0.0
	for i in pts.size():
		var o: Vector3 = where[i]
		if absf(o.x - at.x) > 200.0 or absf(o.z - at.z) > 200.0:
			continue
		var d := at - o
		d.y = (d.y + float(pts[i][2]) * 0.1) * 2.0
		k = maxf(k, 1.0 - d.length() / (float(pts[i][2]) * 0.72))
	return k


func _ribbon(rb: Array, at: Vector3, off: Vector3, want: float, delta: float, thin: float) -> void:
	var l: Array = rb[1]
	for q in l:
		q[1] += delta
	while not l.is_empty() and l[l.size() - 1][1] > 4.2:
		l.pop_back()
	if l.is_empty() or at.distance_to(l[0][0]) > 1.6 + main.player.velocity.length() * 0.03:
		var run: float = (l[0][3] + at.distance_to(l[0][0])) if not l.is_empty() else 0.0
		if want > 0.02 or not l.is_empty() and l[0][2] > 0.0:
			l.push_front([at, 0.0, want, run])
			if l.size() > 40:
				l.pop_back()
	var im: ImmediateMesh = rb[0].mesh
	im.clear_surfaces()
	rb[0].global_transform = Transform3D.IDENTITY
	if l.size() < 3:
		return
	var cam: Vector3 = main.camera.global_position
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in l.size():
		var q: Array = l[i]
		var p: Vector3 = q[0] - off
		if i == 0:
			p = at - off
		var a: Vector3 = l[maxi(i - 1, 0)][0] - l[mini(i + 1, l.size() - 1)][0]
		var side := a.cross(p - cam).normalized()
		var age: float = clampf(q[1] / 4.2, 0.0, 1.0)
		var wide: float = thin + 1.9 * sqrt(age) * (0.5 + 0.5 * float(q[2]))
		var al: float = float(q[2]) * (1.0 - age) * (0.0 if i == 0 else 1.0)
		for s in [-1.0, 1.0]:
			im.surface_set_color(Color(1, age, 0, al))
			im.surface_set_uv(Vector2(0.5 + 0.5 * s, float(q[3])))
			im.surface_add_vertex(p + side * wide * s)
	im.surface_end()
