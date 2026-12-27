extends Node3D
# Água de verdade: voo raso levanta cortina, corpo cai e afunda, boia, nada e mergulha.
var main
var queda
var lamina
var swim := false        # boiando ou nadando na superfície
var under := 0.0         # quanto a câmera está debaixo d'água
var spray: Array = []
var bubbles: CPUParticles3D
var wake: MeshInstance3D
var wake_m := ShaderMaterial.new()
var veil: ColorRect
var wall: MeshInstance3D
var wall_m := ShaderMaterial.new()
var drip := 0.0
var step_t := 0.0
var run := 0.0
var power := 0.0
var sea := 0.0
var last_at := Vector3.ZERO
var shore := 1.0
var deepest := 0.0
var lens := 0.0           # gotas na tela
var track: Array = []     # esteira: [posição no mapa, idade, força, distância, lado]


func _soft(alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1, 1, 1, alpha)
	m.albedo_texture = load("res://sky/respingo.png")
	return m


func _parts(n: int, life: float, size: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = n
	c.lifetime = life
	c.emitting = false
	c.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	c.mesh = q
	c.material_override = _soft(0.8)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.gravity = Vector3(0, -15, 0)
	c.angle_min = -180.0
	c.angle_max = 180.0
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(0.35, 1.0))
	cv.add_point(Vector2(1, 1.35))
	c.scale_amount_curve = cv
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(0.86, 0.96, 1.0, 0.0)])
	c.color_ramp = g
	c.extra_cull_margin = 60.0
	add_child(c)
	return c


func _ready() -> void:
	top_level = true
	for i in 3:
		var c := _parts(84 if i < 2 else 44, 0.62 if i < 2 else 0.9, 1.15 if i < 2 else 2.6)
		c.spread = 11.0 if i < 2 else 26.0
		c.scale_amount_min = 0.45
		c.scale_amount_max = 1.7
		spray.append(c)
	spray[2].gravity = Vector3(0, -3.0, 0)
	spray[2].damping_min = 3.0
	spray[2].damping_max = 6.0
	bubbles = _parts(26, 1.6, 0.16)
	bubbles.gravity = Vector3(0, 5.0, 0)
	for c in spray + [bubbles]:
		(c.material_override as StandardMaterial3D).billboard_keep_scale = true
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.7
	bubbles.initial_velocity_max = 1.4
	bubbles.spread = 180.0
	wake = MeshInstance3D.new()
	wake.mesh = ImmediateMesh.new()
	wake_m.shader = load("res://shaders/vapor.gdshader")
	wake_m.render_priority = 1
	wake_m.set_shader_parameter("foam", 1.0)
	wake_m.set_shader_parameter("tex", load("res://sky/espuma.png"))
	wake.material_override = wake_m
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wake.extra_cull_margin = 2000.0
	add_child(wake)
	wall = MeshInstance3D.new()
	wall.mesh = ImmediateMesh.new()
	wall_m.shader = load("res://shaders/cortina.gdshader")
	wall_m.render_priority = 4
	wall_m.set_shader_parameter("gota", load("res://sky/respingo.png"))
	wall.material_override = wall_m
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall.extra_cull_margin = 2000.0
	add_child(wall)
	veil = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.visible = false


# chamado pelo corpo do jogador antes de se mover
func body(p, delta: float) -> void:
	var w = main.world
	var x: float = p.global_position.x
	var z: float = p.global_position.z
	var y: float = p.global_position.y
	var deep: bool = not main.in_room and not main.espaco.on and w.deep_water(x, z)
	if w.dive:
		if not deep and w._terrain(x, z) > -1.0:
			w.dive = false
			return
		if y > 1.0:
			w.dive = false
			return
		deepest = minf(deepest, y)
		if p.flying:
			# debaixo d'água o turbo não rende: a água segura
			p.velocity *= exp(-1.5 * delta)
			if y > -0.5 and p.velocity.y > 1.0:
				_burst(p, clampf(p.velocity.length() / 40.0, 0.5, 2.2))
				w.dive = false
		else:
			p.velocity.x *= exp(-1.6 * delta)
			p.velocity.z *= exp(-1.6 * delta)
			# afunda, perde a força e sobe sozinho
			p.velocity.y = p.velocity.y * exp(-2.7 * delta) + (p.GRAV + 12.0) * delta
			p.falling = false
			if y > -1.5 and p.velocity.y > 0.0:
				w.dive = false
				p.velocity.y = 0.0
				main.fx.sound("agua", 1.2, -7.0)
		return
	if deep and p.velocity.y < -8.0 and y + p.velocity.y * delta < 0.2 and y > -1.2:
		# entrou com força: some na água
		w.dive = true
		deepest = y
		_burst(p, clampf(-p.velocity.y / 26.0, 0.6, 2.6))
		main.fx.sound("mergulho", randf_range(0.92, 1.05), 0.0)
		p.falling = false


# caiu de leve: só espirra e boia
func land(p, fall: float) -> void:
	p.flying = false
	p.falling = false
	p.turbo = 0.0
	if fall < -3.0:
		_burst(p, 0.5)


func _burst(p, k: float) -> void:
	var at := Vector3(p.global_position.x, 0.1, p.global_position.z)
	main.fx.ring(at, Color(1, 1, 1, 0.85), 3.0 + 3.0 * k, 0.8)
	main.fx.ring(at, Color(0.85, 0.96, 1.0, 0.6), 5.0 + 5.0 * k, 1.3)
	main.fx.dust(at, int(8 + 6 * k), 1.6 + 2.4 * k, Color(0.93, 0.98, 1.0, 0.85))
	var c := _parts(int(40 + 26 * k), 1.35, 0.55)
	c.one_shot = true
	c.explosiveness = 0.93
	c.direction = Vector3.UP
	c.spread = 24.0
	c.initial_velocity_min = 4.0 * k + 2.0
	c.initial_velocity_max = 13.0 * k + 3.0
	c.scale_amount_min = 0.4
	c.scale_amount_max = 1.5 + 0.5 * k
	c.global_position = at
	c.emitting = true
	get_tree().create_timer(2.2).timeout.connect(c.queue_free)
	main.fx.sound("agua", 1.15 - 0.16 * k, -5.0 + 2.5 * k)
	main.fx.shake(0.12 * k)
	main.ajustes.buzz(int(20 + 20 * k))


func tick(delta: float) -> void:
	if veil.get_parent() == null:
		main.hud.get_parent().add_child(veil)
		main.hud.get_parent().move_child(veil, 0)
	var w = main.world
	var p = main.player
	var on: bool = main.started and p != null and not main.espaco.on and not main.in_room and not w.empty and main.corte.kind == "" and main.epilogo.kind == ""
	visible = on
	if not on:
		swim = false
		w.dive = false
		veil.visible = false
		for c in spray:
			c.emitting = false
		bubbles.emitting = false
		main.fx.loop_sound("mar", false)
		return
	var at: Vector3 = p.global_position
	last_at = at
	if queda == null:
		queda = preload("res://scripts/queda_viva.gd").new(main)
	queda.tick(delta)
	if lamina == null:
		lamina = preload("res://scripts/lamina.gd").new(main)
	lamina.tick(delta)
	var wet: bool = w.is_water(at.x, at.z)
	swim = not p.flying and (w.deep_water(at.x, at.z) and at.y < 0.4 or lamina.nada(at))
	var hot: Color = Color(1, 1, 1).lerp(w.sun.light_color, 0.55).lerp(Color(0.45, 0.52, 0.74), w.night * 0.8)
	var flat := Vector3(p.velocity.x, 0, p.velocity.z)
	var sp := flat.length()
	# ---- rasante: a água abre dos dois lados
	var h := at.y
	var low: float = 0.0
	if wet and h > -0.6 and h < 9.0 and sp > 13.0 and p.flying:
		low = (1.0 - clampf((h - 0.5) / 8.0, 0.0, 1.0)) * clampf((sp - 10.0) / 45.0, 0.25, 1.0)
	if swim and sp > 2.0:
		low = 0.18
	power = lerpf(power, low, 1.0 - exp(-7.0 * delta))
	var f: Vector3 = flat.normalized() if sp > 1.0 else -p.global_transform.basis.z
	var r: Vector3 = f.cross(Vector3.UP).normalized()
	run = fmod(run + sp * delta * 0.05, 100.0)
	_track(delta, at, r, sp)
	if low > 0.45 and h < 3.0:
		lens = maxf(lens - delta * 0.22, minf(0.40, lens + delta * 0.3 * low))
	else:
		lens = maxf(0.0, lens - delta * (0.55 + sp * 0.012))      # saiu da água: escorre em menos de dois segundos
	if under > 0.5:
		lens = 1.0
	for i in 3:
		var c: CPUParticles3D = spray[i]
		var s: float = [1.0, -1.0, 0.0][i]
		c.emitting = low > 0.05 and not swim
		if c.emitting:
			var top: float = w.wave_at(at.x, at.z)
			c.global_position = Vector3(at.x, top + 0.2, at.z) + r * s * 0.8 - f * (0.8 if i < 2 else 2.5)
			# duas asas de água abrindo e uma névoa que fica para trás
			# a água é arrancada junto: leva boa parte da velocidade dele
			var kick := (r * s * 0.95 + Vector3.UP * (0.95 if i < 2 else 0.6)) * ((5.0 + 11.0 * low) if i < 2 else 3.0) + f * sp * (0.80 if i < 2 else 0.62)
			c.direction = kick.normalized()
			c.spread = clampf(rad_to_deg(atan2(3.0 + 5.0 * low, kick.length())), 3.0, 14.0) * (1.0 if i < 2 else 1.6)
			c.initial_velocity_min = kick.length() * 0.86
			c.initial_velocity_max = kick.length() * 1.06
			c.color = Color(hot, 0.62 if i < 2 else 0.42 * low)
	if low > 0.3:
		drip -= delta
		if drip <= 0.0:
			drip = 0.55
			main.fx.sound("agua", randf_range(1.25, 1.5), -15.0 + 7.0 * low)
	# ---- nadando
	if swim and sp > 1.4:
		step_t -= delta
		if step_t <= 0.0:
			step_t = 0.84
			main.fx.sound("agua", randf_range(1.5, 1.8), -15.0)
			main.fx.ring(Vector3(at.x, 0.12, at.z) + f * 0.7, Color(1, 1, 1, 0.45), 1.7, 0.9)
	elif swim:
		step_t -= delta
		if step_t <= 0.0:
			step_t = 1.7
			main.fx.ring(Vector3(at.x, 0.12, at.z), Color(1, 1, 1, 0.35), 2.0, 1.5)
	# ---- embaixo
	bubbles.emitting = w.dive and at.y < -1.0
	bubbles.global_position = at + Vector3(0, 1.0, 0)
	var cam: float = main.camera.global_position.y
	under = move_toward(under, 1.0 if w.dive and cam < -0.05 else 0.0, delta * 6.0)
	veil.visible = under > 0.01
	if veil.visible:
		var c: Color = w.data["sea"]
		veil.color = Color(c.darkened(clampf(-cam / 60.0, 0.0, 0.45)), 0.50 * under)
		w.env.fog_density = lerpf(w.env.fog_density, 0.022, under)
		w.env.fog_light_color = w.env.fog_light_color.lerp(c.lightened(0.1), under)
	# ---- barulho do mar, perto da costa ou por cima dele
	var want := 0.0
	if wet:
		want = 1.0 - clampf(at.y / 90.0, 0.0, 1.0)
	else:
		for k in 4:
			var q := Vector2(cos(k * 1.571), sin(k * 1.571)) * 60.0
			if w.is_water(at.x + q.x, at.z + q.y):
				want = maxf(want, 0.55 * (1.0 - clampf(at.y / 90.0, 0.0, 1.0)))
	sea = lerpf(sea, want, 1.0 - exp(-1.4 * delta))
	main.fx.loop_sound("mar", sea > 0.03)
	main.fx.loops["mar"].volume_db = lerpf(-34.0, -10.0, sqrt(sea)) - 10.0 * under
	main.fx.loops["mar"].pitch_scale = lerpf(1.0, 0.55, under)


# esteira que fica na água, abre e some
func _track(delta: float, at: Vector3, r: Vector3, sp: float) -> void:
	var w = main.world
	shore = smoothstep(0.0, -7.0, w._terrain(at.x, at.z))
	var off := Vector3(w.ox, 0, w.oz)
	for q in track:
		q[1] += delta
	while not track.is_empty() and track[track.size() - 1][1] > 5.5:
		track.pop_back()
	var here := Vector3(at.x, 0, at.z) + off
	if track.is_empty() or here.distance_to(track[0][0]) > 1.0 + sp * 0.022:
		var run: float = track[0][3] + here.distance_to(track[0][0]) if not track.is_empty() else 0.0
		if power > 0.03 or not track.is_empty() and track[0][2] > 0.0:
			track.push_front([here, 0.0, minf(power * 1.7, 1.0) if power > 0.03 else 0.0, run, r])
			if track.size() > 70:
				track.pop_back()
	var im: ImmediateMesh = wake.mesh
	im.clear_surfaces()
	wake.global_transform = Transform3D.IDENTITY
	wake_m.set_shader_parameter("grain", w.ground_mat.get_shader_parameter("grain"))
	wake_m.set_shader_parameter("tint", Color(1, 1, 1).lerp(w.sun.light_color, 0.5).lerp(Color(0.40, 0.47, 0.68), w.night * 0.85))
	if track.size() < 3:
		return
	# em alta velocidade o que conta é a distância atrás dele, senão tudo aconteceria fora da tela
	var me := Vector3(at.x, 0, at.z)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in track.size():
		var q: Array = track[i]
		var p: Vector3 = q[0] - off
		var age: float = clampf(q[1] / 5.5, 0.0, 1.0)
		var tail: float = maxf(float(q[1]), p.distance_to(me) / 26.0)
		var wide: float = 0.4 + (6.5 if not swim else 1.6) * pow(clampf(tail / 5.5, 0.0, 1.0), 0.55) * float(q[2])
		var al: float = float(q[2]) * (1.0 - age) * (0.0 if i == track.size() - 1 else 1.0) * smoothstep(0.06, 0.55, tail) * 0.85
		for s in [-1.0, 1.0]:
			var v: Vector3 = p + q[4] * wide * s
			v.y = w.wave_at(v.x, v.z, shore) + 0.12
			im.surface_set_color(Color(1, maxf(age, 0.22), 0, al))
			im.surface_set_uv(Vector2(0.5 + 0.5 * s, float(q[3])))
			im.surface_add_vertex(v)
	im.surface_end()
	_wall(off, me)


# as duas paredes que sobem depois que ele passa, abrem para os lados e caem
func _wall(off: Vector3, me: Vector3) -> void:
	var w = main.world
	var im: ImmediateMesh = wall.mesh
	im.clear_surfaces()
	wall.global_transform = Transform3D.IDENTITY
	wall_m.set_shader_parameter("grain", w.ground_mat.get_shader_parameter("grain"))
	wall_m.set_shader_parameter("tint", wake_m.get_shader_parameter("tint"))
	if swim:
		return
	for s in [-1.0, 1.0]:
		var pts: Array = []
		if not track.is_empty() and track[0][2] > 0.0 and power > 0.03:
			# começa grudada nele
			var h: Array = track[0]
			var p0: Vector3 = me + h[4] * s * 0.5
			p0.y = w.wave_at(p0.x, p0.z, shore)
			pts.append([p0, p0 + Vector3(0, 0.15, 0), 0.02, float(h[3]) + me.distance_to(h[0] - off), 0.0])
		for i in track.size():
			var q: Array = track[i]
			var t: float = maxf(float(q[1]), (q[0] - off).distance_to(me) / 21.0)
			if q[1] > 2.1:
				break
			t = minf(t, 2.1)
			var f: float = q[2]
			if f <= 0.0:
				continue
			# sobe rápido, segura no alto e desaba
			var up: float = maxf(0.0, (12.0 * t - 5.6 * t * t)) * f * 1.05
			var out: float = 0.55 + (5.6 * t - 0.9 * t * t) * f
			var p: Vector3 = q[0] - off + q[4] * s * (0.55 + 4.6 * t * f)
			p.y = w.wave_at(p.x, p.z, shore) - 0.1
			var tip: Vector3 = p + q[4] * s * out * 0.75 + Vector3(0, up + 0.05, 0)
			pts.append([p, tip, t / 2.1, float(q[3]), f * smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(1.3, 2.1, t))])
		if pts.size() < 2:
			continue
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for q in pts:
			im.surface_set_color(Color(1, q[2], 0, q[4]))
			im.surface_set_uv(Vector2(q[3] + s * 37.0, 0.0))
			im.surface_add_vertex(q[0])
			im.surface_set_color(Color(1, q[2], 0, q[4]))
			im.surface_set_uv(Vector2(q[3] + s * 37.0, 1.0))
			im.surface_add_vertex(q[1])
		im.surface_end()
