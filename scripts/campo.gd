extends MultiMeshInstance3D
const Tinta = preload("res://scripts/tinta.gd")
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


const FIOS := [[10, 0, 0], [12, 13, 32], [15, 17, 44], [18, 23, 52]]      # por gráfico: fios por quadra ao longe; quadras de perto; fios em cada uma
var perto_n := 0                 # a camada de perto, com fio de três dobras, num quadrado menor
var perto_mm: MultiMesh
var perto_i := MultiMeshInstance3D.new()
var perto_mat := ShaderMaterial.new()
var mancha: Image                # onde o capim cresce alto, onde é terra batida
var manchas: PackedByteArray     # a mesma imagem, já em números
var man_w := 1
var man_h := 1
var gfx := 0


func setup(w, grain: Texture2D) -> void:
	world = w
	mancha = (world.tex["chao"] as ImageTexture).get_image()
	if mancha.is_compressed():
		mancha.decompress()
	mancha = mancha.duplicate()
	mancha.clear_mipmaps()
	mancha.convert(Image.FORMAT_RGBA8)
	manchas = mancha.get_data()
	man_w = mancha.get_width()
	man_h = mancha.get_height()
	for m in [mat, perto_mat]:
		m.shader = load("res://shaders/fio.gdshader")
		m.set_shader_parameter("grain", grain)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -600, -4000), Vector3(8000, 1600, 8000))
	perto_i.material_override = perto_mat
	perto_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	perto_i.custom_aabb = custom_aabb
	add_child(perto_i)


func _novo_mm(malha: Mesh, quantos: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = malha
	mm.instance_count = quantos
	for i in quantos:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	return mm


func size(count: int, q := 1) -> void:
	if count == n and q == gfx:
		return
	n = count
	gfx = q
	visible = n > 0
	cell = Vector2i(1 << 30, 0)
	queue.clear()
	if n == 0:
		multimesh = null
		return
	var f: Array = FIOS[q]
	multimesh = _novo_mm(moita(f[0], 1, 1.12, 77, 0.34, 2), n * n)
	perto_n = f[1]
	perto_i.visible = perto_n > 0
	perto_mm = _novo_mm(moita(f[2], 2, 1.05, 31), perto_n * perto_n) if perto_n > 0 else null
	perto_i.multimesh = perto_mm
	var rp := perto_n * CELL * 0.5 - 0.4
	var rl := n * CELL * 0.5
	mat.set_shader_parameter("raio", Vector3(rp * 0.70, rp, rl) if perto_n > 0 else Vector3(-1.0, 0.0, rl))
	perto_mat.set_shader_parameter("raio", Vector3(-1.0, 0.0, rp))


# a malha de uma quadra de capim. Cada fio: dobras (1 = um triângulo só), onde nasce, para onde cai, sorteio e altura
static func moita(fios: int, dobras: int, largura: float, semente: int, altura := 0.36, junto := 5) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in fios:
		# espalhados por igual, com um empurrão: o acaso puro deixava buraco e tufo
		# capim nasce em pé de moita: cinco, seis fios do mesmo lugar, cada um caindo para um lado
		var pe := i / junto
		var a := pe * 2.39996 + 0.4 * sin(pe * 5.0)
		var r := sqrt((pe + 0.5) / ceilf(float(fios) / junto)) * largura * 0.56
		var g := rng.randf() * TAU
		var o := Vector3(cos(a) * r + cos(g) * 0.035 * rng.randf(), 0, sin(a) * r + sin(g) * 0.035 * rng.randf())
		var s := rng.randf()
		var h := altura * rng.randf_range(0.55, 1.15)
		var b := v.size()
		for k in dobras + 1:
			var t := float(k) / dobras
			for l in ([-1.0, 1.0] if k < dobras else [0.0]):
				v.append(o)
				no.append(Vector3(cos(g), 0, sin(g)))
				uv.append(Vector2(l, t))
				u2.append(Vector2(s, h))
		for k in dobras:
			var c := b + k * 2
			if k < dobras - 1:
				ix.append_array([c, c + 1, c + 3, c, c + 3, c + 2])
			else:
				ix.append_array([c, c + 1, c + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = no
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = u2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


var vento := 0.8
var sol := 1.0
var sol_v := 1.0
var sol_t := 0.0
var era := Vector3.ZERO
var rapido := 0.0
func update(pos: Vector3) -> void:
	if n == 0:
		return
	var high: float = pos.y - world.ground(pos.x, pos.z)
	var v := pos.distance_to(era) / maxf(get_process_delta_time(), 0.004)
	era = pos
	rapido = lerpf(rapido, v if v < 2000.0 else 0.0, 0.2)
	visible = not some and high < 40.0 and DENS[world.planet] > 0.0 and rapido < (90.0 if visible else 60.0)
	if not visible:
		return
	if planet != world.planet:
		planet = world.planet
		poi_c = Vector2i(1 << 30, 0)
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
			if perto_n > 0:
				var pm := perto_n / 2
				for k in absi(d.x):
					var x2 := c.x + pm - k if d.x > 0 else c.x - pm + k
					for z2 in range(c.y - pm, c.y + pm + 1):
						_perto_copia(Vector2i(x2, z2))
				for k in absi(d.y):
					var z2 := c.y + pm - k if d.y > 0 else c.y - pm + k
					for x2 in range(c.x - pm, c.x + pm + 1):
						_perto_copia(Vector2i(x2, z2))
		cell = c
		sit = world.Jardins.em(world, a.x, a.y, 40.0)
	position = Vector3(base.x - world.ox, 0, base.y - world.oz)
	var pl = world.get_parent().player
	var va: Vector3 = pl.velocity.limit_length(12.0) if pl else Vector3.ZERO
	# o vento do campo é o do céu: fechou o tempo, o capim deita
	vento = lerpf(vento, 0.72 + 1.0 * world.gray, 0.02)
	if absf(vento - vento_era) > 0.004:      # pintura mexida é pacote novo para a placa: só quando muda de verdade
		vento_era = vento
		for m in [world.tree_mat, world.mata_mat, world.tuft_mat]:
			m.set_shader_parameter("rajada" if m != world.tuft_mat else "gust", vento)
	sol_t -= get_process_delta_time()
	if sol_t <= 0.0:
		sol_t = 0.25
		sol = world.get_parent().nuvens.sol_em(pos)
	sol_v = lerpf(sol_v, sol, 0.06)
	for m in [mat, perto_mat] if perto_n > 0 else [mat]:
		Tinta.poe(m, "who", pos)
		Tinta.poe(m, "anda", va)
		Tinta.poe(m, "gust", vento)
		Tinta.poe(m, "n_aqui", sol_v)
		Tinta.poe(m, "offset", Vector2(fposmod(world.ox, 12800.0), fposmod(world.oz, 12800.0)))
	var left := 110 if queue.size() < 1200 else 260
	var h := n / 2
	var ate := Time.get_ticks_usec() + 3500      # nunca mais que isto por quadro: no voo rasante passava de 60 ms
	while left > 0 and not queue.is_empty() and Time.get_ticks_usec() < ate:
		var q: Vector2i = queue.pop_back() if queue.size() < 1200 else queue.pop_front()
		if q.x < c.x - h or q.x >= c.x + h or q.y < c.y - h or q.y >= c.y + h:
			continue
		left -= 1
		_put(q)


const FORA := Transform3D(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001), Vector3(0, -500, 0))
var poi_c := Vector2i(1 << 30, 0)
var poi_p := Vector2.ZERO
var sit := {}
func _put(q: Vector2i) -> void:
	var hs := hash(q)
	var r1 := float(hs & 1023) / 1023.0
	var r2 := float((hs >> 10) & 1023) / 1023.0
	var r3 := float((hs >> 20) & 1023) / 1023.0
	var x := (q.x + 0.3 + 0.4 * r1) * CELL
	var z := (q.y + 0.3 + 0.4 * r2) * CELL
	# altura e ladeira saem da mesma conta: o chão ali é um triângulo só
	var g: Vector3 = world.chao_e_ladeira(x, z)
	var y := g.x
	var t := FORA
	var col := Color.WHITE
	if y > 4.2 and y < 165.0 and r3 <= DENS[planet] * (1.0 - 0.95 * (world.neve(x, z) if planet == 0 else 0.0)) and _aberto(x, z) and (planet != 0 or absf(x - world.gelo0.x) > 100.0 or absf(z - world.gelo0.y) > 100.0):
		var i := (posmod(int((z * 0.92 - x * 0.39) * 0.0067 * man_h), man_h) * man_w + posmod(int((x * 0.92 + z * 0.39) * 0.0067 * man_w), man_w)) * 4
		var ma := manchas[i + 3] / 255.0
		var px := (x * 0.60 - z * 0.80) * 0.0571 + (manchas[i] / 255.0 - 0.35) * 0.2
		var pz := (x * 0.80 + z * 0.60) * 0.0571 + (manchas[i + 1] / 255.0 - 0.35) * 0.2
		var mac := ma * 0.40 + manchas[(posmod(int(pz * man_h), man_h) * man_w + posmod(int(px * man_w), man_w)) * 4 + 3] * (0.28 / 255.0) + manchas[(posmod(int((x * 0.59 + z * 0.81) * 0.0017 * man_h), man_h) * man_w + posmod(int((x * 0.81 - z * 0.59) * 0.0017 * man_w), man_w)) * 4 + 3] * (0.32 / 255.0)
		if mac < 0.80 or DENS[planet] < 1.0:
			var s := (0.72 + 0.45 * r3) * lerpf(0.72, 1.30, smoothstep(0.34, 0.66, ma))
			if DENS[planet] < 1.0:
				s = 0.8 + r1 * 0.5
			# a quadra deita na ladeira: cada fio nasce no chão dele, não no nível do primeiro
			var sx := clampf(g.y, -1.2, 1.2)
			var sz := clampf(g.z, -1.2, 1.2)
			var c := cos(r1 * TAU)
			var d := sin(r1 * TAU)
			t = Transform3D(Vector3(c, c * sx + d * sz, d), Vector3(0, s, 0), Vector3(-d, -d * sx + c * sz, c), Vector3(x - base.x, y - 0.03, z - base.y))
			col = world.color_at(x, z, y, 1.0, true)
			var k := smoothstep(0.25, 0.75, mac)
			col = Color(col.r * lerpf(0.89, 1.10, k), col.g * lerpf(0.95, 1.05, k), col.b * lerpf(0.93, 0.96, k), 1.0 if (hs >> 5) % 19 == 0 else 0.0)
	var i := posmod(q.x, n) * n + posmod(q.y, n)
	multimesh.set_instance_transform(i, t)
	multimesh.set_instance_color(i, col)
	if perto_n > 0 and absi(q.x - cell.x) <= perto_n / 2 and absi(q.y - cell.y) <= perto_n / 2:
		var j := posmod(q.x, perto_n) * perto_n + posmod(q.y, perto_n)
		perto_mm.set_instance_transform(j, t)
		perto_mm.set_instance_color(j, col)


# a de perto copia da de longe, que já fez as contas
func _perto_copia(q: Vector2i) -> void:
	var i := posmod(q.x, n) * n + posmod(q.y, n)
	var j := posmod(q.x, perto_n) * perto_n + posmod(q.y, perto_n)
	perto_mm.set_instance_transform(j, multimesh.get_instance_transform(i))
	perto_mm.set_instance_color(j, multimesh.get_instance_color(i))


var vento_era := -9.0
var some := false                # o Raio-X mede o jogo sem ela
# world.open_field sem refazer, a cada quadra, a conta de onde fica o lugar mais perto
func _aberto(x: float, z: float) -> bool:
	var tx: float = x - world.spawn.x
	var tz: float = z - world.spawn.y
	if absf(tx) < 80.0 and absf(tz) < 80.0:
		return world.open_field(x, z)
	var c := Vector2i(floori(x / world.POI), floori(z / world.POI))
	if c != poi_c:
		poi_c = c
		poi_p = world._poi_pos(c)
	if not sit.is_empty() and (sit["tipo"] == "bambuzal" and Vector2(x, z).distance_to(sit["pos"]) < 106.0 or world.Jardins.limpo(sit, x, z)):
		return false
	return absf(x - poi_p.x) > 34.0 or absf(z - poi_p.y) > 34.0
