extends RefCounted
# Dentro do rosto: arcadas com gengiva, língua, céu da boca e os dois globos dos olhos. Medidas do modelo, em metros.
const Y := 1.6225            # linha onde os lábios se encontram
static var cache := {}


# arcada: dentes um a um, com sulco entre eles, gengiva em arco e ponta própria. up = 1 em cima, -1 embaixo
static func arch(up: float) -> ArrayMesh:
	var key := "a%d" % int(up)
	if cache.has(key):
		return cache[key]
	var w := [0.0084, 0.0068, 0.0074, 0.0068, 0.0070] if up > 0 else [0.0056, 0.0058, 0.0066, 0.0066, 0.0070]
	var tall := [0.0092, 0.0082, 0.0090, 0.0076, 0.0070] if up > 0 else [0.0078, 0.0078, 0.0084, 0.0074, 0.0068]
	var rx := 0.0245 if up > 0 else 0.0222
	var rz := 0.0300 if up > 0 else 0.0272
	var cz := 0.0640
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gum := Color(0.86, 0.46, 0.47, 0.8)
	var ena := Color(0.965, 0.945, 0.905, 1.0)
	# comprimento de arco -> ângulo na elipse
	var ang := func(s: float) -> float:
		var a := 0.0
		var d := 0.0
		while d < absf(s) and a < 1.5:
			a += 0.01
			d += 0.01 * sqrt(pow(rx * cos(a), 2.0) + pow(rz * sin(a), 2.0))
		return a * signf(s)
	var cols: Array = []
	for sd in [-1.0, 1.0]:
		var at := 0.0
		var list: Array = []
		for t in 5:
			for q in 7:
				if t > 0 and q == 0:
					continue
				var u := q / 6.0 * 2.0 - 1.0
				list.append([sd * (at + w[t] * (u + 1.0) * 0.5), u * sd, t])
			at += w[t]
		if sd < 0.0:
			list.reverse()
			list.pop_back()
		cols.append_array(list)
	var rows: Array = []
	for c in cols:
		var a: float = ang.call(c[0])
		var out := Vector3(sin(a) / rx, 0, cos(a) / rz).normalized()
		var base := Vector3(sin(a) * rx, 0, cz + cos(a) * rz)
		var u: float = c[1]
		var h: float = float(tall[c[2]])
		var groove := pow(absf(u), 5.0)
		var tip := 0.0007 * pow(absf(u), 3.0) + (0.0016 * absf(u) if c[2] == 2 else 0.0)
		var line := 0.0013 * (1.0 - u * u)         # gengiva sobe no meio do dente
		var row: Array = []
		for v in [[-0.0060, -0.0022, gum], [-0.0012 + line * -1.0, 0.0006, gum], [0.0002 - line, -0.0003, ena], [h * 0.45, 0.0005, ena], [h * 0.86, 0.0000, ena], [h - tip, -0.0010, ena], [h - tip - 0.0004, -0.0032, ena], [h * 0.3, -0.0052, ena]]:
			var enamel: bool = v[2] == ena
			var y: float = v[0]
			var p: Vector3 = base + out * (v[1] - (0.0011 * groove if enamel else 0.0002 * groove))
			p.y = (h - 0.0006 - y) * up
			var col: Color = v[2]
			if enamel:
				col = col.lerp(Color(0.80, 0.70, 0.58, 1.0), 0.40 * groove + 0.14 * clampf(1.0 - y / h, 0.0, 1.0))
			row.append([p, col])
		rows.append(row)
	for i in rows.size() - 1:
		for j in 7:
			var q := [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]]
			for k in ([0, 1, 2, 0, 2, 3] if up > 0 else [0, 2, 1, 0, 3, 2]):
				st.set_color(q[k][1])
				st.set_uv(Vector2(q[k][0].z, maxf(0.0, absf(q[k][0].y) * 0.0 + 0.0035)))
				st.add_vertex(q[k][0])
	st.index()
	st.generate_normals()
	cache[key] = st.commit()
	return cache[key]


static func _oval(c: Vector3, r: Vector3, col: Color, inward: bool, n := 16, m := 10, groove := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in m + 1:
		for i in n + 1:
			var a := TAU * i / n
			var b := PI * j / m
			var d := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
			var p := c + d * r
			if groove > 0.0 and d.y > 0.0:
				p.y -= groove * exp(-pow(p.x / 0.0030, 2.0)) * d.y
				p.y -= 0.0035 * smoothstep(0.3, 1.0, d.z) * d.y          # ponta desce
			st.set_normal((d / r).normalized() * (-1.0 if inward else 1.0))
			st.set_color(col)
			st.set_uv(Vector2(p.z, 0.01))
			st.add_vertex(p)
	for j in m:
		for i in n:
			if inward and sin(PI * (j + 0.5) / m) * sin(TAU * (i + 0.5) / n) > 0.45:
				continue      # aberto na frente
			var q := j * (n + 1) + i
			for k in [q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1]:
				st.add_index(k)
	return st.commit()


static func tongue() -> ArrayMesh:
	if not cache.has("t"):
		cache["t"] = _oval(Vector3.ZERO, Vector3(0.0160, 0.0058, 0.0240), Color(0.88, 0.50, 0.50, 1.0), false, 16, 10, 0.0013)
	return cache["t"]


static func cave() -> ArrayMesh:
	if not cache.has("c"):
		cache["c"] = _oval(Vector3(0, 0, 0.060), Vector3(0.0320, 0.0330, 0.0350), Color(0.50, 0.16, 0.18, 0.3), true)
	return cache["c"]


static func globe() -> SphereMesh:
	if not cache.has("g"):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 28
		s.rings = 14
		cache["g"] = s
	return cache["g"]


# monta tudo no espaço do rosto e devolve [cima, baixo, língua, material da boca, [material de cada olho]]
static func build(face: Node3D) -> Dictionary:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/dente.gdshader")
	var put := func(par: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
		var x := MeshInstance3D.new()
		x.mesh = mesh
		x.material_override = m
		x.position = at
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		par.add_child(x)
		return x
	var all := Node3D.new()
	face.add_child(all)
	put.call(all, cave(), Vector3(0, Y - 0.004, 0))
	put.call(all, arch(1.0), Vector3(0, Y - 0.0040, 0))
	var jaw := Node3D.new()
	all.add_child(jaw)
	put.call(jaw, arch(-1.0), Vector3(0, Y - 0.0036, 0))
	var tg: MeshInstance3D = put.call(jaw, tongue(), Vector3(0, Y - 0.0105, 0.0655))
	var eyes: Array = []
	var balls: Array = []
	for s in [-1.0, 1.0]:
		var e := ShaderMaterial.new()
		e.shader = load("res://shaders/globo.gdshader")
		e.set_shader_parameter("side", s)
		var g := MeshInstance3D.new()
		g.mesh = globe()
		g.material_override = e
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var r := 0.040
		var n := Vector3(0.30 * s, -0.02, 0.95).normalized()
		g.position = Vector3(0.0379 * s, 1.7043, 0.0962) - n * (r + 0.0022)
		g.basis = Basis.looking_at(-n, Vector3.UP).scaled(Vector3.ONE * r)
		face.add_child(g)
		eyes.append(e)
		balls.append(g)
	return {"all": all, "jaw": jaw, "tongue": tg, "mat": m, "eyes": eyes, "balls": balls}
