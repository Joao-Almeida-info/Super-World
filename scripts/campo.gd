extends MultiMeshInstance3D
# Campo de grama em volta do jogador. Os tufos são reaproveitados: quem fica para trás nasce na frente.
const CELL := 0.62
const DENS := [1.0, 0.16, 0.0, 1.0, 0.14]
var world
var n := 0
var base := Vector2.ZERO
var cell := Vector2i(1 << 30, 0)
var queue: Array = []
var planet := -1
var mat := ShaderMaterial.new()
var blades := 5


func setup(w, grain: Texture2D) -> void:
	world = w
	mat.shader = load("res://shaders/grama.gdshader")
	mat.set_shader_parameter("grain", grain)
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
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var nn := PackedVector3Array()
	var idx := PackedInt32Array()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for b in blades:
		var a := TAU * b / blades + r.randf() * 0.7
		var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.05, 0.27)
		var side := Vector3(-sin(a + 0.6), 0, cos(a + 0.6)) * r.randf_range(0.024, 0.036)
		var h := r.randf_range(0.26, 0.46)
		var tip := o * r.randf_range(1.2, 1.9) + Vector3(0, h, 0)
		var mid := o * 1.12 + Vector3(0, h * 0.55, 0)
		var f := v.size()
		var fl := 1.0 if b == 0 else 0.0
		for q in [[o - side, 0.0], [o + side, 0.0], [mid - side * 0.8, 0.55], [mid + side * 0.8, 0.55], [tip, 1.0]]:
			v.append(q[0])
			u.append(Vector2(fl, q[1]))
			nn.append(Vector3.UP)
		idx.append_array([f, f + 2, f + 1, f + 1, f + 2, f + 3, f + 2, f + 4, f + 3])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = nn
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return m


func update(pos: Vector3) -> void:
	if n == 0:
		return
	var high: float = pos.y - world.ground(pos.x, pos.z)
	visible = high < 40.0 and DENS[world.planet] > 0.0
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
	mat.set_shader_parameter("offset", Vector2(fposmod(world.ox, 10000.0), fposmod(world.oz, 10000.0)))
	var left := 170 if queue.size() < 1200 else 420
	var h := n / 2
	while left > 0 and not queue.is_empty():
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
		var s := 0.75 + 0.75 * r3 if DENS[planet] >= 1.0 else 0.8 + r1 * 0.5
		var nor: Vector3 = Vector3.UP
		multimesh.set_instance_transform(i, Transform3D(Basis(nor, r1 * TAU).scaled(Vector3(s, s * (0.8 + 0.5 * r2), s)), Vector3(x - base.x, y - 0.02, z - base.y)))
		var col: Color = world.color_at(x, z, y, 1.0)
		col.a = 1.0 if (hs >> 5) % 23 == 0 else 0.0
		multimesh.set_instance_color(i, col)
	else:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(x - base.x, -500, z - base.y)))
