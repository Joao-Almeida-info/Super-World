extends Node3D
# O que a cachoeira faz embaixo: cava um poço cercado de pedra, levanta borrifo e sai num riacho que desce pelo terreno.
const LONGE := 440.0
var serra
var feitos := {}          # id do pilar -> [nó, lugar, altura]
var mat := ShaderMaterial.new()
var gota: Material
var ferve := ShaderMaterial.new()      # o estouro de vapor onde a água bate
var cupula: Mesh


func setup(s) -> void:
	serra = s
	var w = s.main.world
	mat.shader = load("res://shaders/corrego.gdshader")
	mat.set_shader_parameter("grain", w.ground_mat.get_shader_parameter("grain"))
	mat.set_shader_parameter("chao", w.tex["chao"])
	mat.set_shader_parameter("ondas", w.sea_mat.get_shader_parameter("ondas"))


# meia bola achatada de vapor em cima do ponto da pancada
func _estouro(r: float, at: Vector3) -> MeshInstance3D:
	if cupula == null:
		ferve.shader = load("res://shaders/estouro_agua.gdshader")
		ferve.set_shader_parameter("agua", load("res://texturas/agua_cai.res"))
		var e := SphereMesh.new()
		e.radius = 1.0
		e.height = 1.0
		e.is_hemisphere = true
		e.radial_segments = 20
		e.rings = 6
		cupula = e
	var m := MeshInstance3D.new()
	m.mesh = cupula
	m.material_override = ferve
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = at
	m.scale = Vector3(r * 0.50, r * 0.34, r * 0.36)
	return m


func limpa() -> void:
	for k in feitos:
		feitos[k][0].queue_free()
	feitos.clear()


func tick(a: Vector2) -> void:
	var c: Vector2 = serra.center
	# o barulho cresce chegando perto; quem está dentro do vapor quase não ouve mais nada
	var ronco := 0.0
	for k in feitos:
		ronco = maxf(ronco, 1.0 - smoothstep(12.0, 230.0, Vector3(a.x - feitos[k][1].x, (serra.main.player.global_position.y - feitos[k][2]) * 0.8, a.y - feitos[k][1].y).length()))
	var fx = serra.main.fx
	fx.loop_sound("queda", ronco > 0.03)
	if ronco > 0.03:
		fx.loops["queda"].volume_db = lerpf(-38.0, -11.0, sqrt(ronco))
	for k in feitos.keys():
		var f: Array = feitos[k]
		if a.distance_to(f[1]) > LONGE + 130.0:
			f[0].queue_free()
			feitos.erase(k)
			continue
		f[0].position = Vector3(f[1].x - c.x, f[2], f[1].y - c.y)
		if f[3] != null:
			f[3].emitting = a.distance_to(f[1]) < 170.0 and serra.main.gfx > 0
		(f[0].get_meta("nuvem") as Node3D).visible = serra.main.gfx > 0


# um por vez, quando chega perto; devolve true se construiu
func perto(a: Vector2) -> void:
	for o in serra.now:
		if o[6] == 3 and not feitos.has(o[7]) and a.distance_to(o[0]) < LONGE:
			serra.main.lab.nota("cachoeira")
			feitos[o[7]] = _faz(o)
			return


# nada nasce dentro do poço nem no leito: a árvore, a pedra e o capim que caíram ali saem
func capina() -> void:
	var w = serra.main.world
	var cota := 3        # poucos pedaços por vez, para não engasgar
	for k in feitos:
		var f: Array = feitos[k]
		for c in w.chunks:
			var no: Node3D = w.chunks[c]
			var id := no.get_instance_id()
			if f[5].has(id):
				continue
			f[5][id] = true
			var q0: Vector2 = Vector2(c) * w.CHUNK
			var tem := false
			for p in f[4]:
				if (p[0] as Vector2).distance_to((p[0] as Vector2).clamp(q0, q0 + Vector2(w.CHUNK, w.CHUNK))) < p[1]:
					tem = true
					break
			if not tem:
				continue
			cota -= 1
			if cota < 0:
				f[5].erase(id)
				return
			var props: Array = no.get_meta("props")
			var mms: Array = no.get_meta("mms")
			for t in 3:
				for i in props[t].size():
					var o: Vector3 = props[t][i].origin
					var at: Vector2 = q0 + Vector2(o.x, o.z)
					for p in f[4]:
						if at.distance_to(p[0]) < p[1] - (0.0 if t == 0 else 1.2):
							for mm in mms[t]:
								mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(o.x, -500, o.z)))
							break


func _malha(v: PackedVector3Array, uv: PackedVector2Array, c: PackedColorArray, i: PackedInt32Array) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _faz(o: Array) -> Array:
	var w = serra.main.world
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(o[7]))
	var y: float = o[5] + 1.2
	var d := Vector2(sin(y), cos(y))
	var r: float = o[2]
	var raio := clampf(r * 0.46, 8.0, 16.0)
	var mid: Vector2 = o[0] + d * r * 1.72
	var n := Node3D.new()
	add_child(n)
	var alt := func(p: Vector2) -> float: return w.ground(p.x - w.ox, p.y - w.oz)
	var lo := INF
	var hi := -INF
	var baixo := 0.0
	for i in 16:
		var an := TAU * i / 16.0
		var u := Vector2(cos(an), sin(an))
		if u.dot(d) < -0.30:
			continue
		var g: float = alt.call(mid + u * raio)
		if g < lo:
			lo = g
			baixo = an
		hi = maxf(hi, g)
	var mar: bool = lo < 0.4
	var bat := o[0] + d * r * 1.40 as Vector2
	var nivel := clampf(maxf(alt.call(mid) + 0.45, alt.call(bat) + 0.25), lo + 0.45, lo + 6.0)
	var spray: CPUParticles3D = _borrifo(r)
	n.add_child(spray)
	var nuvem := _estouro(r, Vector3(bat.x - mid.x, -0.5, bat.y - mid.y))
	nuvem.rotation.y = y
	n.set_meta("nuvem", nuvem)
	n.add_child(nuvem)
	if mar:
		# cai direto no mar: só o borrifo
		spray.position = Vector3(bat.x - mid.x, 1.0, bat.y - mid.y)
		return [n, mid, 0.0, spray, [], {}]
	spray.position = Vector3(bat.x - mid.x, 1.2, bat.y - mid.y)
	# ---- espelho d'água, de beira torta
	var v := PackedVector3Array([Vector3.ZERO])
	var uv := PackedVector2Array([Vector2.ZERO])
	var c := PackedColorArray([Color(0, 1, 0, 1)])
	var ix := PackedInt32Array()
	var L := 26
	var ra: Array = []
	for i in L:
		var an := TAU * i / L
		ra.append(raio * (1.0 + 0.10 * sin(an * 3.0 + y) + 0.07 * sin(an * 5.0 - y * 2.0)))
	for k in [0.55, 1.0]:
		for i in L:
			var an := TAU * i / L
			v.append(Vector3(cos(an), 0, sin(an)) * ra[i] * k)
			uv.append(Vector2(k, 0))
			c.append(Color(0, 1, 0, 1))
	for i in L:
		var q := (i + 1) % L
		ix.append_array([0, 1 + i, 1 + q, 1 + i, 1 + L + i, 1 + L + q, 1 + i, 1 + L + q, 1 + q])
	var poco := _malha(v, uv, c, ix)
	poco.material_override = mat.duplicate()
	poco.material_override.set_shader_parameter("bate", Vector3(bat.x - mid.x, bat.y - mid.y, r * 0.24))
	poco.set_meta("agua", true)
	n.add_child(poco)
	# ---- pedras em volta: onde o chão é baixo elas seguram a água, onde é alto só enfeitam
	var ped: Array = []
	for i in 30:
		var an := TAU * (i + rng.randf_range(-0.3, 0.3)) / 30.0
		var u := Vector2(cos(an), sin(an))
		var p := mid + u * raio * rng.randf_range(0.98, 1.10)
		if p.distance_to(o[0]) < r * 1.12:
			continue
		var g: float = alt.call(p) - nivel
		if g > 0.9:
			continue
		var falta := clampf(-g, 0.0, 6.0)
		var s := rng.randf_range(0.7, 1.35) + falta * 0.42
		if absf(angle_difference(an, baixo)) < 0.20:
			s *= 0.62       # a saída do riacho
		ped.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.15, s * (1.0 + falta * 0.16), s * 1.15)), Vector3(p.x - mid.x, minf(g, 0.0) + falta * 0.30 - 0.25 * s, p.y - mid.y)))
	for i in 7:
		# dentro do poço, onde a água bate
		var u := Vector2(cos(rng.randf() * TAU), sin(rng.randf() * TAU))
		var p := bat + u * r * rng.randf_range(0.20, 0.42)
		var s := rng.randf_range(0.5, 1.5)
		ped.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x - mid.x, -0.45 * s, p.y - mid.y)))
	# ---- riacho: desce sempre pelo lado mais baixo, com o embalo de quem já vinha
	var an0 := baixo
	var at := mid + Vector2(cos(an0), sin(an0)) * raio * 0.90
	var dir := Vector2(cos(an0), sin(an0))
	var pts: Array = [[at, nivel - 0.04]]
	var ant := nivel
	for i in 60:
		var best := INF
		var bd := dir
		for q in 9:
			var e := dir.rotated((q - 4) * 0.26)
			var g: float = alt.call(at + e * 7.0) + absf(q - 4) * 0.05 + maxf(0.0, r * 1.7 - (at + e * 7.0).distance_to(o[0])) * 0.35
			if g < best:
				best = g
				bd = e
		dir = (dir * 0.55 + bd * 0.45).normalized().rotated(sin(i * 0.8 + y) * 0.10)
		at += dir * 3.6
		var g: float = alt.call(at)
		if g > ant + 0.55 or at.distance_to(o[0]) < r * 1.1:
			break
		ant = minf(ant, g + 0.05)
		pts.append([at, g])
		if g < 0.5:
			break
	n.set_meta("riacho", pts.size())
	if pts.size() > 6:
		v = PackedVector3Array()
		uv = PackedVector2Array()
		c = PackedColorArray()
		ix = PackedInt32Array()
		var P := pts.size()
		for i in P:
			var p: Vector2 = pts[i][0]
			var tg: Vector2 = ((pts[mini(i + 1, P - 1)][0] as Vector2) - (pts[maxi(i - 1, 0)][0] as Vector2)).normalized()
			var lt := Vector2(-tg.y, tg.x)
			var wd := 3.4 + 1.1 * sin(i * 0.55 + y) + i * 0.02
			var desce: float = clampf((pts[maxi(i - 1, 0)][1] - pts[mini(i + 1, P - 1)][1]) / 7.2 * 3.2, 0.0, 1.0)
			for k in 5:
				var x := (k - 2) * 0.5
				var q := p + lt * x * wd
				var g: float = alt.call(q)
				var h: float = (g + 0.13) if i > 1 else maxf(g + 0.13, nivel - 0.02)
				if k in [1, 2, 3]:
					h = maxf(h, pts[i][1] + 0.10)
				v.append(Vector3(q.x - mid.x, h - nivel, q.y - mid.y))
				uv.append(Vector2(x, i * 3.6))
				c.append(Color(desce, 0, 0, smoothstep(0.0, 6.0, float(P - 1 - i)) * smoothstep(-0.5, 1.5, float(i))))
			if i > 0 and rng.randf() < 0.8:
				var lx := (1.0 if rng.randf() < 0.5 else -1.0) * wd * rng.randf_range(0.45, 0.95)
				var q := p + lt * lx
				var s := lerpf(0.16, 0.75, pow(rng.randf(), 2.0))
				ped.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(q.x - mid.x, alt.call(q) - nivel - 0.12 * s, q.y - mid.y)))
		for i in P - 1:
			for k in 4:
				var a := i * 5 + k
				ix.append_array([a, a + 5, a + 1, a + 1, a + 5, a + 6])
		n.add_child(_malha(v, uv, c, ix))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = w.prop_mesh[1]
	mm.instance_count = ped.size()
	for i in ped.size():
		mm.set_instance_transform(i, ped[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = w.prop_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var leito: Array = [[mid, raio + 3.5]]
	if pts.size() > 6:
		for q in pts:
			leito.append([q[0], 4.6])
	return [n, mid, nivel, spray, leito, {}]


func _borrifo(r: float) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.amount = 22
	s.lifetime = 2.4
	s.preprocess = 2.0
	s.emitting = false
	s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	s.emission_box_extents = Vector3(r * 0.22, 0.6, r * 0.16)
	s.direction = Vector3.UP
	s.spread = 55.0
	s.initial_velocity_min = 2.0
	s.initial_velocity_max = 6.0
	s.gravity = Vector3(0.4, -2.2, 0.2)
	s.angle_min = -180.0
	s.angle_max = 180.0
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 0.20
	s.mesh = q
	if gota == null:
		gota = serra.main.agua._soft(0.34)
	s.material_override = gota
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.4))
	cv.add_point(Vector2(1, 1.5))
	s.scale_amount_curve = cv
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(0.92, 0.97, 1.0, 0.0)])
	s.color_ramp = g
	s.extra_cull_margin = 40.0
	return s


func pinta(claro: Color, ceu: Color) -> void:
	for m in [mat] + feitos.values().map(func(f): return _mat_poco(f[0])):
		if m != null:
			m.set_shader_parameter("claro", claro)
			m.set_shader_parameter("ceu", ceu)
	ferve.set_shader_parameter("claro", claro)
	if gota != null:
		gota.albedo_color = Color(claro.r, claro.g, claro.b, 0.34)


func _mat_poco(n: Node) -> Material:
	for q in n.get_children():
		if q.has_meta("agua"):
			return q.material_override
	return null
