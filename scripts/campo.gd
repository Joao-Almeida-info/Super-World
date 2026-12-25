extends MultiMeshInstance3D
# Campo de grama em volta do jogador. Os tufos são reaproveitados: quem fica para trás nasce na frente.
const CELL := 0.78
const DENS := [1.0, 0.16, 0.0, 1.0, 0.14]
var world
var n := 0
var base := Vector2.ZERO
var cell := Vector2i(1 << 30, 0)
var queue: Array = []
var planet := -1
var mat := ShaderMaterial.new()
var blades := 4


func setup(w, grain: Texture2D) -> void:
	world = w
	mat.shader = load("res://shaders/grama.gdshader")
	mat.set_shader_parameter("grain", grain)
	mat.set_shader_parameter("chao", world.tex["chao"])
	mat.set_shader_parameter("folhas", world.tex["folhas"])
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -600, -4000), Vector3(8000, 1600, 8000))


func size(count: int) -> void:
	if count == n:
		return
	n = count
	visible = n > 0
	cell = Vector2i(1 << 30, 0)
	queue.clear()
	if n == 0:
		multimesh = null
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tuft()
	mm.instance_count = n * n
	for i in n * n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	multimesh = mm
	mat.set_shader_parameter("reach", n * CELL * 0.5)


func _tuft() -> ArrayMesh:
	return world.mata.tuft(1.15, 0.44)


# pétala, folha seca ou cinza no vento, conforme o bosque em volta
var petals: CPUParticles3D
var petal_t := 0.0

func _petals(pos: Vector3) -> void:
	if petals == null:
		petals = CPUParticles3D.new()
		petals.amount = 46
		petals.lifetime = 7.0
		petals.local_coords = false
		petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		petals.emission_box_extents = Vector3(16, 5, 16)
		petals.gravity = Vector3(0, -0.35, 0)
		petals.direction = Vector3(1, -0.15, 0.4)
		petals.spread = 25.0
		petals.initial_velocity_min = 0.8
		petals.initial_velocity_max = 2.2
		petals.angular_velocity_min = -160.0
		petals.angular_velocity_max = 160.0
		petals.angle_max = 360.0
		petals.scale_amount_min = 0.6
		petals.scale_amount_max = 1.3
		var q := QuadMesh.new()
		q.size = Vector2(0.085, 0.085)
		petals.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = load("res://sky/petala.png")
		petals.material_override = m
		petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		petals.emitting = false
		petals.extra_cull_margin = 40.0
		world.add_child(petals)
	petal_t -= get_process_delta_time()
	if petal_t > 0.0:
		return
	petal_t = 0.5
	var a: Vector2 = world.to_abs(pos)
	var k: int = world.species(Vector2i(int(floor(a.x / 128.0)), int(floor(a.y / 128.0))))
	petals.emitting = n > 0 and k >= 0 and pos.y - world.ground(pos.x, pos.z) < 22.0 and not world.empty
	petals.global_position = pos + Vector3(-5, 4.5, -2)
	var dim: float = lerpf(1.0, 0.35, world.night)
	petals.color = ([Color(0.52, 0.56, 0.22), Color(0.62, 0.50, 0.20), Color(0.98, 0.72, 0.80), Color(0.44, 0.36, 0.20), Color(0.70, 0.74, 0.36)][k] if k >= 0 else Color.WHITE) * Color(dim, dim, dim, 1)


var era := Vector3.ZERO
var rapido := 0.0
func update(pos: Vector3) -> void:
	_petals(pos)
	if n == 0:
		return
	var high: float = pos.y - world.ground(pos.x, pos.z)
	var v := pos.distance_to(era) / maxf(get_process_delta_time(), 0.004)
	era = pos
	rapido = lerpf(rapido, v if v < 2000.0 else 0.0, 0.2)
	visible = high < 40.0 and DENS[world.planet] > 0.0 and rapido < (90.0 if visible else 60.0)
	if not visible:
		return
	if planet != world.planet:
		planet = world.planet
		cell = Vector2i(1 << 30, 0)
	var a: Vector2 = world.to_abs(pos)
	var c := Vector2i(int(floor(a.x / CELL)), int(floor(a.y / CELL)))
	if c != cell:
		var d := c - cell
		var h := n / 2
		if absi(d.x) > n / 3 or absi(d.y) > n / 3 or absi(cell.x) >= 1 << 30:
			base = Vector2(world.ox, world.oz)
			queue.clear()
			for r in h:
				for i in range(-r, r + 1):
					queue.append(c + Vector2i(i, -r))
					if r > 0:
						queue.append(c + Vector2i(i, r))
						if absi(i) < r:
							queue.append(c + Vector2i(-r, i))
							queue.append(c + Vector2i(r, i))
		else:
			# só as linhas e colunas que entraram
			for k in absi(d.x):
				var x := c.x + h - 1 - k if d.x > 0 else c.x - h + k
				for z in range(c.y - h, c.y + h):
					queue.append(Vector2i(x, z))
			for k in absi(d.y):
				var z := c.y + h - 1 - k if d.y > 0 else c.y - h + k
				for x in range(c.x - h, c.x + h):
					queue.append(Vector2i(x, z))
		cell = c
	position = Vector3(base.x - world.ox, 0, base.y - world.oz)
	mat.set_shader_parameter("who", pos)
	mat.set_shader_parameter("offset", Vector2(fposmod(world.ox, 12800.0), fposmod(world.oz, 12800.0)))
	var left := 110 if queue.size() < 1200 else 260
	var h := n / 2
	var ate := Time.get_ticks_usec() + 3500      # nunca mais que isto por quadro: no voo rasante passava de 60 ms
	while left > 0 and not queue.is_empty() and Time.get_ticks_usec() < ate:
		var q: Vector2i = queue.pop_back() if queue.size() < 1200 else queue.pop_front()
		if q.x < c.x - h or q.x >= c.x + h or q.y < c.y - h or q.y >= c.y + h:
			continue
		left -= 1
		_put(q)


func _put(q: Vector2i) -> void:
	var i := posmod(q.x, n) * n + posmod(q.y, n)
	var hs := hash(q)
	var r1 := float(hs & 1023) / 1023.0
	var r2 := float((hs >> 10) & 1023) / 1023.0
	var r3 := float((hs >> 20) & 1023) / 1023.0
	var x := (q.x + r1) * CELL
	var z := (q.y + r2) * CELL
	var y: float = world.ground(x - world.ox, z - world.oz)
	var ok: bool = y > 4.2 and y < 165.0 and r3 <= DENS[planet] and world.open_field(x, z)
	if ok:
		var s := 0.62 + 0.75 * r3 if DENS[planet] >= 1.0 else 0.8 + r1 * 0.5
		var nor: Vector3 = Vector3.UP
		multimesh.set_instance_transform(i, Transform3D(Basis(nor, r1 * TAU).scaled(Vector3(s, s * (0.8 + 0.5 * r2), s)), Vector3(x - base.x, y - 0.05, z - base.y)))
		var col: Color = world.color_at(x, z, y, 1.0)
		col.a = 1.0 if (hs >> 5) % 23 == 0 else 0.0
		multimesh.set_instance_color(i, col)
	else:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(x - base.x, -500, z - base.y)))
