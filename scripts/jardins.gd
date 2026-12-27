extends RefCounted
# Lugares feitos para parar e olhar: o lago da cerejeira, o arrozal alagado, o arrozal da encosta, o templo e o bambuzal.
# O chão se molda para eles (world.height passa por molda); a construção é montada quando alguém chega perto, igual aos marcos.
const TIPOS := ["lago", "alagado", "encosta", "templo", "bambuzal"]
const RAIO := {"lago": 74.0, "alagado": 92.0, "encosta": 96.0, "templo": 76.0, "bambuzal": 128.0}
const LIMPO := {"lago": 45.0, "alagado": 56.0, "encosta": 62.0, "templo": 47.0, "bambuzal": 0.0}
const CELA := 2600.0
const NOMES := {"lago": "O Lago da Cerejeira", "alagado": "O Arrozal do Vale", "encosta": "Os Degraus de Arroz", "templo": "O Templo dos Cedros", "bambuzal": "O Bambuzal"}
const FALAS := {
	"lago": "A cerejeira já estava aqui quando cavaram o lago em volta dela.",
	"alagado": "Entre dezembro e março a água fica assim, na canela.",
	"encosta": "Cada degrau é de uma família. A água desce de um para o outro.",
	"templo": "Os cedros são mais velhos que o telhado.",
	"bambuzal": "Aqui dentro venta menos e escurece mais cedo.",
}
const PASSO := 5.0           # largura de cada degrau do arrozal da encosta
const SOBE := 1.35           # e quanto ele sobe


# ------------------------------------------------------------------ onde ficam
static func escolhe(w) -> Array:
	var out: Array = []
	if not w.planet in [0, 3]:
		return out
	for t in ["templo", "encosta", "lago", "alagado", "bambuzal"]:
		var melhor := 1e9
		var bp := Vector2.ZERO
		for k in 150:
			var p: Vector2 = w.spawn + Vector2.from_angle(k * 2.39996) * (440.0 + float(k % 25) * 24.0)
			p = p.snapped(Vector2(8, 8)) if t != "bambuzal" else p.snapped(Vector2(128, 128))
			var nota := _nota(w, t, p) + p.distance_to(w.spawn) * 0.010
			for o in out:
				if p.distance_to(o["pos"]) < float(RAIO[t]) + float(o["r"]) + 70.0:
					nota += 1000.0
			if nota < melhor:
				melhor = nota
				bp = p
		if melhor < 900.0:
			out.append(_ficha(w, t, bp, "s%d:%s" % [w.planet, t]))
	return out


# quanto o terreno já serve: plano para água e templo, ladeira para os degraus
static func _nota(w, t: String, p: Vector2) -> float:
	var h: float = w._raw(p.x, p.y)
	if h < 8.0 or h > (110.0 if t == "encosta" else 80.0):
		return 1e6
	if w._poi_free(Vector2i(int(floor(p.x / w.POI)), int(floor(p.y / w.POI)))) and w._poi_pos(Vector2i(int(floor(p.x / w.POI)), int(floor(p.y / w.POI)))).distance_to(p) < 270.0:
		return 1e6
	var r := float(RAIO[t]) * 0.62
	var pior := 0.0
	for k in 8:
		var q := p + Vector2.from_angle(k * 0.7854) * r
		pior = maxf(pior, absf(w._raw(q.x, q.y) - h))
	if t == "encosta":
		return absf(pior - r * SOBE / PASSO) * 2.0
	return pior * (0.5 if t == "bambuzal" else 1.6)


static func _ficha(w, t: String, p: Vector2, id: String) -> Dictionary:
	var g := Vector2(w._raw(p.x + 40.0, p.y) - w._raw(p.x - 40.0, p.y), w._raw(p.x, p.y + 40.0) - w._raw(p.x, p.y - 40.0))
	var cima := g.normalized() if g.length() > 0.5 else Vector2(0, -1)      # para onde o terreno sobe
	var casa: Vector2 = (w.spawn - p).normalized()
	return {"kind": "marco", "tipo": t, "pos": p, "h": w._raw(p.x, p.y), "id": id, "seed": absi(hash(id)), "drop": 0.0, "r": RAIO[t], "cima": cima, "casa": casa, "sitio": true}


# pelo resto do planeta, um a cada tantos quilômetros. Outras linhas também perguntam: a lista tem tranca
static var tranca := Mutex.new()
static var memo := {}
static func _na_cela(w, c: Vector2i) -> Dictionary:
	var k := Vector3i(c.x, c.y, w.planet)
	tranca.lock()
	var tem = memo.get(k)
	tranca.unlock()
	if tem != null:
		return tem
	var out := {}
	var r := absi(hash(Vector3i(c.x * 5 + 3, w.planet * 23 + 1, c.y * 7 + 2)))
	var t: String = TIPOS[r % 5]
	var p := _centro(w, c)
	if t == "bambuzal":
		p = p.snapped(Vector2(128, 128))
	if p.distance_to(w.spawn) > 1900.0 and _nota(w, t, p) < (26.0 if t != "bambuzal" else 40.0):
		out = _ficha(w, t, p, "s%d:%d:%d" % [w.planet, c.x, c.y])
	tranca.lock()
	if memo.size() > 500:
		memo.clear()
	memo[k] = out
	tranca.unlock()
	return out


static func _centro(w, c: Vector2i) -> Vector2:
	var r := absi(hash(Vector3i(c.x * 5 + 3, w.planet * 23 + 1, c.y * 7 + 2)))
	return Vector2((c.x + 0.28 + 0.44 * float((r / 5) % 997) / 997.0) * CELA, (c.y + 0.28 + 0.44 * float((r / 4985) % 991) / 991.0) * CELA).snapped(Vector2(8, 8))


# o lugar que alcança este ponto ({} se nenhum)
static func em(w, x: float, z: float, folga := 0.0) -> Dictionary:
	if w.sitios.is_empty():
		return {}
	for s in w.sitios:
		var p: Vector2 = s["pos"]
		var r: float = float(s["r"]) + folga
		if absf(x - p.x) < r and absf(z - p.y) < r and Vector2(x - p.x, z - p.y).length_squared() < r * r:
			return s
	var c := Vector2i(floori(x / CELA), floori(z / CELA))
	var q := _centro(w, c)
	if absf(x - q.x) > 200.0 + folga or absf(z - q.y) > 200.0 + folga:
		return {}
	var s := _na_cela(w, c)
	if s.is_empty() or s["pos"].distance_to(Vector2(x, z)) >= float(s["r"]) + folga:
		return {}
	return s


static func perto(w, a: Vector2, raio: float) -> Array:
	var out: Array = []
	for s in w.sitios:
		if a.distance_to(s["pos"]) < raio:
			out.append(s)
	if not w.sitios.is_empty():
		var c := Vector2i(floori(a.x / CELA), floori(a.y / CELA))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if a.distance_to(_centro(w, c + Vector2i(dx, dz))) < raio + 130.0:
					var s := _na_cela(w, c + Vector2i(dx, dz))
					if not s.is_empty() and a.distance_to(s["pos"]) < raio:
						out.append(s)
	return out


# posição dentro da encosta: x ao longo do degrau, y subindo. O degrau faz curva, como a encosta
static func _local(s: Dictionary, x: float, z: float) -> Vector2:
	var d := Vector2(x, z) - (s["pos"] as Vector2)
	var c: Vector2 = s["cima"]
	var t := d.dot(Vector2(-c.y, c.x))
	return Vector2(t, d.dot(c) - _curva(t))


static func _curva(t: float) -> float:
	return t * t * 0.0045 + sin(t * 0.085) * 2.2


# ------------------------------------------------------------------ o chão
static func molda(w, h: float, x: float, z: float) -> float:
	var s := em(w, x, z)
	if s.is_empty() or s["tipo"] == "bambuzal":
		return h
	var b: float = s["h"]
	var r: float = s["r"]
	var d: float = Vector2(x, z).distance_to(s["pos"])
	match s["tipo"]:
		"lago":
			var v := b - 2.9 * smoothstep(40.0, 27.0, d) + 3.9 * smoothstep(13.0, 3.0, d)
			return lerpf(v, h, smoothstep(46.0, r, d))
		"encosta":
			var y := clampf(_local(s, x, z).y, -52.0, 52.0)
			return lerpf(b + y * SOBE / PASSO - 0.25, h, smoothstep(60.0, r, d))
	return lerpf(b, h, smoothstep(float(LIMPO[s["tipo"]]) + 3.0, r, d))


# mato, árvore e pedra soltos não nascem aqui dentro
static func limpo(s: Dictionary, x: float, z: float, folga := 0.0) -> bool:
	return not s.is_empty() and Vector2(x, z).distance_to(s["pos"]) < float(LIMPO[s["tipo"]]) + folga


static func tinge(w, c: Color, x: float, z: float) -> Color:
	var s := em(w, x, z)
	if s.is_empty():
		return c
	var d: float = Vector2(x, z).distance_to(s["pos"])
	match s["tipo"]:
		"lago":
			return c.lerp(Color(0.44, 0.41, 0.33), smoothstep(46.0, 38.0, d) * smoothstep(12.0, 17.0, d) * 0.85)
		"alagado":
			return c.lerp(Color(0.36, 0.30, 0.21), smoothstep(60.0, 52.0, d) * 0.55)
		"templo":
			return c.lerp(Color(0.66, 0.63, 0.53), smoothstep(50.0, 40.0, d) * 0.90)      # areia clara, varrida todo dia
		"bambuzal":      # chão de folha seca
			return c.lerp(Color(0.58, 0.43, 0.23), smoothstep(112.0, 92.0, d) * 0.92)
	return c


# a trilha que atravessa o bambuzal, na mesma conta das estradas
static func trilha(s: Dictionary) -> Array:
	var u: Vector2 = s["casa"].rotated(0.35)
	return [s["pos"] - u * 126.0, s["pos"] + u * 126.0]


# ------------------------------------------------------------------ construção
var pl_
var w
var places
var n: Node3D
var marcos
var body: StaticBody3D
var rng := RandomNumberGenerator.new()
static var mat_planta: ShaderMaterial
static var malhas := {}
static var aguas: Array = []


func ergue(m, no: Node3D, corpo: StaticBody3D, pl: Dictionary, aos_poucos: bool) -> void:
	marcos = m
	places = m.places
	w = places.main.world
	n = no
	body = corpo
	pl_ = pl
	rng.seed = pl["seed"]
	planta(w)
	marcos.conta = Time.get_ticks_usec()
	places._begin_mesh()
	match pl["tipo"]:
		"lago": await _lago(aos_poucos)
		"alagado": await _alagado(aos_poucos)
		"encosta": await _encosta(aos_poucos)
		"templo": await _templo(aos_poucos)
		"bambuzal": await _bambuzal(aos_poucos)
	if is_instance_valid(n) and n.is_inside_tree() and places.st != null:
		places._end_mesh(n, body)


static func planta(wo) -> ShaderMaterial:
	if mat_planta == null:
		mat_planta = ShaderMaterial.new()
		mat_planta.shader = load("res://shaders/planta.gdshader")
		mat_planta.set_shader_parameter("grain", wo.ground_mat.get_shader_parameter("grain"))
	return mat_planta


func _respira(sim: bool) -> bool:
	if marcos._cheio(sim):
		return await marcos._pausa(n)
	return true


func _c(c: Vector3, s: Vector3, col: Color, yaw := 0.0, tilt := 0.0) -> void:
	places._box(places.st, c, s, col, yaw, tilt)


func _luz(c: Vector3, s: Vector3, yaw := 0.0) -> void:
	places._box(places.gl, c, s, Color(1.0, 0.74, 0.40), yaw)
	places.gl_used = true


func _solido(c: Vector3, s: Vector3, yaw := 0.0) -> void:
	places.boxes.append([c, s, yaw])


# altura do chão da cena, contada do nó
func _chao(x: float, z: float) -> float:
	return w.height(pl_["pos"].x + x, pl_["pos"].y + z) - float(pl_["h"])


func _arvore(kind: int, at: Vector3, k: float, yaw: float, dist := 1.0) -> Node3D:
	var a: Node3D = w.arvore(kind, maxf(k, 0.8) * dist)
	a.position = at
	a.rotation.y = yaw
	a.scale = Vector3.ONE * k
	n.add_child(a)
	# tronco de verdade: ninguém atravessa
	var gr: float = {2: 0.42, 5: 0.26, 6: 0.50}.get(kind, 0.32) * k
	_solido(at + Vector3(0, 2.4 * k, 0), Vector3(gr * 1.7, 5.2 * k, gr * 1.7), yaw)
	_solido(at + Vector3(0, 2.4 * k, 0), Vector3(gr * 1.7, 5.2 * k, gr * 1.7), yaw + PI * 0.25)
	return a


func _agua(malha: Mesh, y: float, par := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lago.gdshader")
	m.set_shader_parameter("grain", w.ground_mat.get_shader_parameter("grain"))
	m.set_shader_parameter("vultos", w.tex["vultos"])
	for k in par:
		m.set_shader_parameter(k, par[k])
	mi.material_override = m
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("lamina")
	n.add_child(mi)
	aguas.append(m)
	luz(w)
	return mi


# a água espelha o céu desta hora
static func luz(wo) -> void:
	if aguas.size() > 40:
		aguas = aguas.slice(-40)
	var dia := lerpf(1.0, 0.30, wo.night)
	for m in aguas:
		m.set_shader_parameter("alto", wo.sky_mat.sky_top_color)
		m.set_shader_parameter("beira", wo.sky_mat.sky_horizon_color)
		m.set_shader_parameter("sol", wo.sun.global_transform.basis.z)
		m.set_shader_parameter("luz_sol", wo.sun.light_color * wo.sun.light_energy)
		m.set_shader_parameter("dia", dia)
	if mat_planta:
		mat_planta.set_shader_parameter("sky_light", wo.tree_mat.get_shader_parameter("sky_light"))
		mat_planta.set_shader_parameter("floor_light", wo.tree_mat.get_shader_parameter("floor_light"))
		mat_planta.set_shader_parameter("rajada", wo.campo.vento)


# muitas da mesma planta: uma entrega só
func _semeia(malha: Mesh, l: Array, ate: float, mat: Material = null, cores: Array = []) -> void:
	if l.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cores.is_empty()
	mm.mesh = malha
	mm.instance_count = l.size()
	mm.buffer = w._empacota(l, cores)
	var x := MultiMeshInstance3D.new()
	x.multimesh = mm
	x.material_override = mat if mat else mat_planta
	x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	x.visibility_range_end = ate
	n.add_child(x)


func _t(at: Vector3, k := 1.0, yaw := -1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw if yaw >= 0.0 else rng.randf() * TAU).scaled(Vector3.ONE * k), at)


# ---- telhado japonês de quatro águas: beiral que sobe na quina, curva que aperta perto da cumeeira
func _telhado(c: Vector3, lx: float, lz: float, alt: float, col: Color, quina := 0.55, yaw := 0.0) -> void:
	var st: SurfaceTool = places.st
	var b := Basis(Vector3.UP, yaw)
	var hx := lx * 0.5
	var hz := lz * 0.5
	var dobra := minf(hx, hz)
	var baixo := Color(0.36, 0.23, 0.17, 0.8)
	var pt := func(lado: int, s: float, t: float) -> Vector3:
		var x := hx - t * dobra
		var z := hz - t * dobra
		var y := alt * (0.42 * t + 0.58 * t * t) + quina * pow(absf(s), 5.0) * (1.0 - t) * (1.0 - t)
		match lado:
			0: return Vector3(s * x, y, z)
			1: return Vector3(x, y, -s * z)
			2: return Vector3(-s * x, y, -z)
		return Vector3(-x, y, s * z)
	for lado in 4:
		for j in 4:
			for i in 10:
				var s0 := i / 5.0 - 1.0
				var s1 := (i + 1) / 5.0 - 1.0
				var t0 := j / 4.0
				var t1 := (j + 1) / 4.0
				var q := [pt.call(lado, s0, t0), pt.call(lado, s1, t0), pt.call(lado, s1, t1), pt.call(lado, s0, t1)]
				var nn: Vector3 = (q[3] - q[1]).cross(q[2] - q[0])
				nn = nn.normalized() if nn.length() > 0.0001 else Vector3.UP
				if nn.y < 0.0:
					nn = -nn
				var cc := col.darkened(0.10 * (i % 2)).lightened(0.05 * j)
				for k in [0, 2, 1, 0, 3, 2]:
					st.set_color(cc)
					st.set_normal(b * nn)
					st.set_uv(Vector2(q[k].x + q[k].z, t0 * 3.0 + q[k].y) * 0.4)
					st.add_vertex(c + b * q[k])
				if j < 2:
					for k in [0, 1, 2, 0, 2, 3]:
						st.set_color(baixo)
						st.set_normal(Vector3.DOWN)
						st.set_uv(Vector2(q[k].x, q[k].z) * 0.3)
						st.add_vertex(c + b * (q[k] - Vector3(0, 0.20, 0)))
	# cumeeira e as pontas erguidas
	var cu := Vector3(maxf(lx - 2.0 * dobra, 0.5) + 0.7, 0.42, 0.55) if lx >= lz else Vector3(0.55, 0.42, maxf(lz - 2.0 * dobra, 0.5) + 0.7)
	_c(c + Vector3(0, alt + 0.10, 0), cu, col.darkened(0.25), yaw)
	for s in [-1.0, 1.0]:
		var p := Vector3(s * cu.x * 0.5, alt + 0.45, 0) if lx >= lz else Vector3(0, alt + 0.45, s * cu.z * 0.5)
		_c(c + b * p, Vector3(0.40, 0.75, 0.40), col.darkened(0.15), yaw)


const MADEIRA := Color(0.46, 0.27, 0.19, 0.8)
const VERMELHO := Color(0.66, 0.22, 0.15, 0.8)
const PEDRA := Color(0.60, 0.59, 0.55, 0.6)
const REBOCO := Color(0.90, 0.87, 0.79, 0.9)
const TELHA := Color(0.24, 0.28, 0.32, 0.7)


# lanterna de pedra
func _toro(at: Vector3, k := 1.0) -> void:
	places.w_cone_at(at, -0.4, 0.22 * k, 0.46 * k, 0.40 * k, PEDRA, 6)
	places.w_cone_at(at, 0.22 * k, 1.15 * k, 0.16 * k, 0.15 * k, PEDRA.lightened(0.05), 6)
	places.w_cone_at(at, 1.15 * k, 1.32 * k, 0.18 * k, 0.40 * k, PEDRA, 6)
	_luz(at + Vector3(0, 1.52 * k, 0), Vector3(0.34, 0.36, 0.34) * k)
	for q in 4:
		_c(at + Basis(Vector3.UP, q * PI * 0.5) * Vector3(0.20, 1.52 / 1.0, 0.20) * k, Vector3(0.09, 0.40, 0.09) * k, PEDRA)
	places.w_cone_at(at, 1.70 * k, 1.98 * k, 0.56 * k, 0.12 * k, PEDRA.darkened(0.12), 6)
	places.w_cone_at(at, 1.98 * k, 2.16 * k, 0.12 * k, 0.03 * k, PEDRA, 6)
	_solido(at + Vector3(0, 0.9 * k, 0), Vector3(0.5, 1.9, 0.5) * k)


func _pedra(at: Vector3, r: float, musgo := 0.0) -> void:
	var c := Color(0.50, 0.49, 0.46, 0.6).darkened(rng.randf() * 0.2).lerp(Color(0.30, 0.38, 0.18, 0.6), musgo)
	w._blob(places.st, at + Vector3(0, r * 0.22, 0), Vector3(r, r * rng.randf_range(0.55, 0.8), r * rng.randf_range(0.7, 1.1)), c, 8, 5)


# ------------------------------------------------------------------ O LAGO DA CEREJEIRA
const NIVEL := -0.62
func _lago(p: bool) -> void:
	var casa: Vector2 = pl_["casa"]
	var yaw := atan2(casa.x, casa.y)
	var b := Basis(Vector3.UP, yaw)
	# disco em anéis: a fundura vai no vértice, e a beira fica transparente
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := [3.0, 6.0, 9.0, 14.0, 22.0, 30.0, 36.0, 42.0]
	for i in aneis.size() - 1:
		for k in 40:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var r: float = aneis[i + q[0]]
				var a: float = TAU * (k + q[1]) / 40.0
				var v := Vector3(cos(a) * r, 0, sin(a) * r)
				var f := 2.9 * smoothstep(40.0, 27.0, r) - 3.9 * smoothstep(13.0, 3.0, r) + NIVEL
				s.set_normal(Vector3.UP)
				s.set_uv(Vector2(maxf(f, 0.0), 0.0))
				s.add_vertex(v)
	s.index()
	var esc := 1.75
	_agua(s.commit(), NIVEL, {"tipo": 0.0, "arvore": Vector4(0.0, 0.15 - NIVEL, 0.0, w.mata.lado(w.mata.malha(2, 0)) * esc), "petalas": 17.0})
	_arvore(2, Vector3(0, 0.62, 0), esc, 0.6, 1.3)
	if not await _respira(p):
		return
	# pétalas: cada uma sabe onde vai cair, e a água sabe também
	var l: Array = []
	var ids: Array = []
	var S := 2.2
	for x in range(-8, 8):
		for z in range(-8, 8):
			if Vector2(x + 0.5, z + 0.5).length() * S < 16.6:
				l.append(Transform3D(Basis.IDENTITY, Vector3((x + 0.5) * S, 0, (z + 0.5) * S)))
				ids.append(Color((x + 8) / 16.0, (z + 8) / 16.0, 0.0, 1.0))
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/petala.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _malha("petala")
	mm.instance_count = l.size()
	mm.buffer = w._empacota(l, ids)
	var pi := MultiMeshInstance3D.new()
	pi.multimesh = mm
	pi.material_override = pm
	pi.position.y = NIVEL
	pi.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 12, 40))
	pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pi.visibility_range_end = 60.0
	n.add_child(pi)
	aguas.append(pm)
	# ponte vermelha em arco, da margem até a ilha
	for i in 24:
		var a0 := i / 24.0
		var z := lerpf(6.0, 41.0, a0 + 0.5 / 24.0)
		var alto := 0.35 + 1.9 * sin(PI * (a0 + 0.5 / 24.0)) - 0.10
		var inc := -cos(PI * (a0 + 0.5 / 24.0)) * 1.9 * PI / 35.0
		_c(b * Vector3(0, alto, z), Vector3(2.5, 0.16, 1.62), MADEIRA.lightened(0.10 * (i % 2)), yaw)
		_solido(b * Vector3(0, alto - 0.2, z), Vector3(2.6, 0.56, 1.7), yaw)
		for lado in [-1.0, 1.0]:
			_c(b * Vector3(lado * 1.2, alto + 0.95, z), Vector3(0.13, 0.13, 1.62), VERMELHO, yaw)
			_c(b * Vector3(lado * 1.2, alto + 0.48, z), Vector3(0.08, 0.09, 1.62), VERMELHO, yaw)
			if i % 3 == 0:
				_c(b * Vector3(lado * 1.2, alto + 0.5, z), Vector3(0.18, 1.25, 0.18), VERMELHO, yaw)
				_c(b * Vector3(lado * 1.2, alto + 1.17, z), Vector3(0.24, 0.12, 0.24), Color(0.20, 0.17, 0.16, 0.8), yaw)
			if i % 6 == 3:
				_c(b * Vector3(lado * 1.05, (alto - 3.4) * 0.5, z), Vector3(0.26, alto + 3.4, 0.26), VERMELHO.darkened(0.3), yaw)
	if not await _respira(p):
		return
	# margem: pedras, lanternas, banco virado para a árvore
	for i in 46:
		var a := i * 2.39996
		var r := 38.6 + rng.randf() * 3.4
		var v := Vector3(sin(a) * r, 0, cos(a) * r)
		if absf(wrapf(a - yaw, -PI, PI)) < 0.10:
			continue
		_pedra(Vector3(v.x, _chao(v.x, v.z) - 0.1, v.z), rng.randf_range(0.35, 1.25), rng.randf() * 0.7)
	for i in 7:
		var a := i * 0.9 + 0.3
		_pedra(Vector3(sin(a) * 5.2, 0.0, cos(a) * 5.2), rng.randf_range(0.3, 0.7), 0.6)
	for lado in [-1.0, 1.0]:
		_toro(b * Vector3(lado * 2.6, 0.0, 43.5), 1.25)
	for a in [1.6, -1.4, 2.9]:
		var bb := Basis(Vector3.UP, yaw + a)
		_c(bb * Vector3(0, 0.46, 45.0), Vector3(2.2, 0.12, 0.55), MADEIRA.lightened(0.1), yaw + a)
		for lado in [-0.8, 0.8]:
			_c(bb * Vector3(lado, 0.2, 45.0), Vector3(0.2, 0.5, 0.45), PEDRA, yaw + a)
	# lótus na água parada, em manchas; caniço na beira
	var fo: Array = []
	var fl: Array = []
	for g in 6:
		var a := yaw + 0.8 + g * 0.95
		var c := Vector3(sin(a), 0, cos(a)) * rng.randf_range(28.0, 33.0)
		for i in 26:
			var q := c + Vector3(rng.randfn() * 2.6, 0, rng.randfn() * 2.6)
			if Vector2(q.x, q.z).length() < 35.5 and Vector2(q.x, q.z).length() > 19.0:
				fo.append(_t(Vector3(q.x, NIVEL + 0.03 + rng.randf() * 0.02, q.z), rng.randf_range(0.6, 1.25)))
				if i % 6 == 0:
					fl.append(_t(Vector3(q.x + 0.3, NIVEL + 0.1, q.z), rng.randf_range(0.8, 1.2)))
	_semeia(_malha("vitoria"), fo, 90.0)
	_semeia(_malha("lotus"), fl, 80.0)
	var ca: Array = []
	for i in 130:
		var a := rng.randf() * TAU
		if absf(wrapf(a - yaw, -PI, PI)) < 0.16 or sin(a * 3.0 + 1.0) < -0.1:
			continue
		var r := rng.randf_range(36.0, 39.5)
		ca.append(_t(Vector3(sin(a) * r, _chao(sin(a) * r, cos(a) * r) - 0.05, cos(a) * r), rng.randf_range(0.7, 1.15)))
	_semeia(_malha("canico"), ca, 80.0)
	_marca(b * Vector3(0, 0.5, 5.0), "contemplar", "Olhar a água", 3.6)


# ------------------------------------------------------------------ ARROZAL ALAGADO
func _alagado(p: bool) -> void:
	var yaw := atan2(pl_["casa"].x, pl_["casa"].y)
	var b := Basis(Vector3.UP, yaw)
	var taipa := Color(0.40, 0.36, 0.20, 0.3)
	var LX := 23.0
	var LZ := 17.0
	var arroz: Array = [[], [], [], []]
	var cor: Array = [[], [], [], []]
	var verde: Color = Color(0.30, 0.56, 0.15)
	for i in range(-2, 2):
		for j in range(-3, 3):
			if not await _respira(p):
				return
			var c := Vector3((i + 0.5) * LX, 0, (j + 0.5) * LZ)
			if Vector2(c.x, c.z).length() > 55.0:
				continue
			var fase: int = (i * 5 + j * 3 + 40) % 4       # 0 só espelho; 1 muda nova; 2 pé alto; 3 cheio
			var alto := 0.22 + 0.05 * ((i + j) & 1)
			# taipas: o caminho de terra entre um quadro e outro
			for q in [[Vector3(0, 0, -LZ * 0.5), Vector3(LX + 0.9, 0.95, 0.9)], [Vector3(0, 0, LZ * 0.5), Vector3(LX + 0.9, 0.95, 0.9)], [Vector3(-LX * 0.5, 0, 0), Vector3(0.9, 0.95, LZ)], [Vector3(LX * 0.5, 0, 0), Vector3(0.9, 0.95, LZ)]]:
				_c(b * (c + q[0] + Vector3(0, 0.02, 0)), q[1], taipa.darkened(rng.randf() * 0.08), yaw)
				_solido(b * (c + q[0] + Vector3(0, 0.02, 0)), q[1], yaw)
			var qm := PlaneMesh.new()
			qm.size = Vector2(LX - 0.8, LZ - 0.8)
			var ag := _agua(qm, alto, {"tipo": 1.0, "raso": 1.0, "mudas": [0.0, 0.35, 0.75, 1.0][fase], "tamanho": qm.size})
			ag.position = b * c + Vector3(0, alto, 0)
			ag.rotation.y = yaw
			if fase == 0:
				continue
			var qd := (0 if i < 0 else 1) + (0 if j < 0 else 2)
			var pa: float = [0.0, 0.82, 0.76, 0.66][fase]
			for x in int((LX - 2.4) / pa):
				for z in int((LZ - 2.2) / 0.95):
					var q := Vector3(-LX * 0.5 + 1.3 + x * pa + rng.randf() * 0.12, alto - 0.05, -LZ * 0.5 + 1.2 + z * 0.95 + rng.randf() * 0.12)
					arroz[qd].append(_t(b * (c + q), [0.0, 0.62, 0.95, 1.25][fase] * rng.randf_range(0.85, 1.15)))
					cor[qd].append(Color(verde.lerp(Color(0.66, 0.66, 0.22), 0.5 if fase == 3 else 0.0).darkened(rng.randf() * 0.12), 0.0))
	for q in 4:
		if not await _respira(p):
			return
		_semeia(_malha("arroz"), arroz[q], 62.0, w.tuft_mat, cor[q])
	# casa de ferramentas, espantalho, carrinho de água
	var c := b * Vector3(LX * 2.0 + 5.0, 0, -4.0)
	_c(c + Vector3(0, 1.3, 0), Vector3(3.6, 2.6, 4.4), MADEIRA.lightened(0.12), yaw)
	_solido(c + Vector3(0, 1.3, 0), Vector3(3.6, 2.6, 4.4), yaw)
	_c(c + b * Vector3(-1.82, 1.05, 0), Vector3(0.1, 2.1, 1.3), MADEIRA.darkened(0.25), yaw)
	_telhado(c + Vector3(0, 2.6, 0), 6.0, 5.2, 2.2, Color(0.56, 0.47, 0.30, 0.3), 0.0, yaw)
	for q in [Vector3(-LX, 0.45, LZ), Vector3(LX * 0.5, 0.45, -LZ * 2.0)]:
		var e: Vector3 = b * q
		_c(e + Vector3(0, 1.1, 0), Vector3(0.12, 2.3, 0.12), MADEIRA, yaw)
		_c(e + Vector3(0, 1.55, 0), Vector3(1.7, 0.10, 0.10), MADEIRA, yaw)
		_c(e + Vector3(0, 1.30, 0), Vector3(0.62, 0.85, 0.30), Color(0.30, 0.36, 0.52, 0.9), yaw)
		places.w_cone_at(e, 1.95, 2.35, 0.22, 0.20, Color(0.82, 0.74, 0.54, 0.9), 7)
		places.w_cone_at(e, 2.30, 2.72, 0.62, 0.03, Color(0.78, 0.66, 0.36, 0.3), 10)
	_marca(b * Vector3(0, 0.6, 0), "contemplar", "Olhar o arrozal", 3.2)


# ------------------------------------------------------------------ ARROZAL DA ENCOSTA
func _encosta(p: bool) -> void:
	var cima: Vector2 = pl_["cima"]
	var U := Vector3(-cima.y, 0, cima.x)
	var V := Vector3(cima.x, 0, cima.y)
	var no := func(t: float, s: float, y: float) -> Vector3:
		var q := U * t + V * (s + _curva(t))
		return Vector3(q.x, y, q.z)
	var terra := Color(0.43, 0.35, 0.24, 0.3)
	var grama := Color(w.data["low"]).darkened(0.10)
	grama.a = 0.3
	var pedra := Color(0.52, 0.50, 0.45, 0.6)
	var ag := SurfaceTool.new()
	ag.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gr := SurfaceTool.new()
	gr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verde: Color = Color(0.30, 0.56, 0.15)
	var arroz: Array = [[], [], [], []]
	var cor: Array = [[], [], [], []]
	for k in range(-9, 9):
		if not await _respira(p):
			return
		var s0 := k * PASSO
		var y := (k + 1) * SOBE        # o piso do degrau fica na altura do chão lá do fundo dele
		var meia := sqrt(maxf(56.0 * 56.0 - s0 * s0, 100.0)) * rng.randf_range(0.80, 0.98)
		var fim := meia * rng.randf_range(0.82, 1.0)
		var N := int(meia * 2.0 / 3.2)
		var espelho := (k + 20) % 4 == 1
		for i in N:
			var ta := lerpf(-meia, fim, float(i) / N)
			var tb := lerpf(-meia, fim, float(i + 1) / N)
			var c := pedra.darkened(0.10 * ((i + k) & 1)) if (k + 30) % 3 == 0 else terra.darkened(0.06 * (i & 1))
			# muro, taipa e o fundo do quadro
			marcos._quad(no.call(ta, s0, y - SOBE - 1.3), no.call(tb, s0, y - SOBE - 1.3), no.call(tb, s0 + 0.16, y + 0.24), no.call(ta, s0 + 0.16, y + 0.24), c)
			marcos._quad(no.call(ta, s0 + 0.16, y + 0.24), no.call(tb, s0 + 0.16, y + 0.24), no.call(tb, s0 + 0.72, y + 0.24), no.call(ta, s0 + 0.72, y + 0.24), grama.darkened(0.05 * (i & 1)))
			marcos._quad(no.call(ta, s0 + 0.72, y + 0.24), no.call(tb, s0 + 0.72, y + 0.24), no.call(tb, s0 + 0.80, y - 0.05), no.call(ta, s0 + 0.80, y - 0.05), terra)
			marcos._quad(no.call(ta, s0 + 0.80, y - 0.05), no.call(tb, s0 + 0.80, y - 0.05), no.call(tb, s0 + PASSO + 0.3, y - 0.05), no.call(ta, s0 + PASSO + 0.3, y - 0.05), terra.darkened(0.25))
			for q in [[ta, 0.78], [tb, PASSO + 0.25], [tb, 0.78], [ta, 0.78], [ta, PASSO + 0.25], [tb, PASSO + 0.25]]:
				ag.set_normal(Vector3.UP)
				ag.set_uv(Vector2(0.0 if espelho else 0.6 + 0.3 * float((k + 21) % 3) * 0.5, q[0]))
				ag.add_vertex(no.call(q[0], s0 + q[1], y + 0.10))
			var m: Vector3 = no.call((ta + tb) * 0.5, s0 + PASSO * 0.5, y - 0.5)
			var dir: Vector3 = no.call(tb, s0, 0.0) - no.call(ta, s0, 0.0)
			_solido(Vector3(m.x, y - 1.0, m.z), Vector3(dir.length() + 0.1, 2.0, PASSO), atan2(-dir.z, dir.x))
		# cabeceiras fechadas, com a grama por cima
		for e in [-meia, fim]:
			marcos._quad(no.call(e, s0, y - SOBE - 1.3), no.call(e, s0 + PASSO + 0.3, y - SOBE - 1.3), no.call(e, s0 + PASSO + 0.3, y + 0.24), no.call(e, s0 + 0.16, y + 0.24), terra)
			var f: float = e + 0.6 * signf(-e)
			marcos._quad(no.call(e, s0, y + 0.24), no.call(e, s0 + PASSO, y + 0.24), no.call(f, s0 + PASSO, y + 0.24), no.call(f, s0, y + 0.24), grama)
			# a ponta do degrau morre num barranco do mesmo chão em volta, não num corte
			var g: float = e + 4.6 * signf(e)
			var h0 := s0 * SOBE / PASSO - 0.45
			var h1 := (s0 + PASSO) * SOBE / PASSO - 0.45
			for t in [[[e, s0, y + 0.22], [e, s0 + PASSO, y + 0.22], [g, s0 + PASSO, h1]], [[e, s0, y + 0.22], [g, s0 + PASSO, h1], [g, s0, h0]], [[e, s0, y + 0.22], [g, s0, h0], [e, s0, h0]]]:
				var v := [no.call(t[0][0], t[0][1], t[0][2]), no.call(t[1][0], t[1][1], t[1][2]), no.call(t[2][0], t[2][1], t[2][2])]
				var nn: Vector3 = (v[2] - v[0]).cross(v[1] - v[0])
				if nn.y < 0.0:
					v = [v[0], v[2], v[1]]
					nn = -nn
				for q in v:
					var o: Vector2 = pl_["pos"] + Vector2(q.x, q.z)
					gr.set_color(w.color_at(o.x, o.y, 20.0, 1.0))
					gr.set_normal((nn.normalized() + Vector3.UP).normalized())
					gr.set_uv(Vector2(o.x, o.y) * w.UVS_NEAR)
					gr.add_vertex(q)
		if espelho:
			continue
		var qd := clampi((k + 9) / 5, 0, 3)
		var alto: float = [0.62, 0.90, 1.15][(k + 21) % 3]
		var x := -meia + 1.2
		while x < fim - 1.0:
			for z in 4:
				var a: Vector3 = no.call(x + rng.randf() * 0.15, s0 + 1.35 + z * 0.95, y + 0.05)
				arroz[qd].append(_t(a, alto * rng.randf_range(0.85, 1.15)))
				cor[qd].append(Color(verde.darkened(rng.randf() * 0.14), 0.0))
			x += 0.86
	var gi := MeshInstance3D.new()
	gi.mesh = gr.commit()
	gi.material_override = w.ground_mat
	n.add_child(gi)
	ag.index()
	_agua(ag.commit(), 0.0, {"tipo": 1.0, "raso": 1.0, "mudas": -1.0})
	for q in 4:
		if not await _respira(p):
			return
		_semeia(_malha("arroz"), arroz[q], 62.0, w.tuft_mat, cor[q])
	# a bica no alto: é dela que a água desce
	var t: Vector3 = no.call(3.0, 9.0 * PASSO + 1.0, 9.0 * SOBE)
	for lado in [-0.5, 0.5]:
		marcos._limb(t + U * lado, t + U * lado + Vector3(0, 1.3, 0), 0.09, MADEIRA)
	marcos._limb(t + Vector3(0, 1.2, 0) + V * 2.0, t + Vector3(0, 0.95, 0) - V * 2.2, 0.13, Color(0.46, 0.52, 0.24, 0.8))
	marcos._water(n, marcos._fall(0.12, 0.9, 0.5), t - V * 2.2, false)
	_marca(no.call(0.0, 4.2 * PASSO, 5.0 * SOBE + 0.3), "contemplar", "Olhar a encosta", 3.6)


# ------------------------------------------------------------------ O TEMPLO DOS CEDROS
func _templo(p: bool) -> void:
	var yaw := atan2(pl_["casa"].x, pl_["casa"].y)
	var b := Basis(Vector3.UP, yaw)
	var B := func(x: float, y: float, z: float) -> Vector3: return b * Vector3(x, y, z)
	# caminho de laje, do portão ao salão
	for i in 17:
		_c(B.call(0, 0.03, 33.0 - i * 2.0), Vector3(3.4 + 0.3 * (i % 2), 0.22, 1.86), PEDRA.lightened(0.04 + 0.05 * (i % 3)), yaw)
	# SALÃO: estrado, colunas, três paredes, frente aberta. Dá para entrar
	var z0 := -14.0
	_c(B.call(0, 0.55, z0), Vector3(21.0, 1.5, 16.0), PEDRA, yaw)
	_solido(B.call(0, 0.55, z0), Vector3(21.0, 1.5, 16.0), yaw)
	_c(B.call(0, 1.36, z0), Vector3(18.6, 0.14, 13.6), MADEIRA.lightened(0.16), yaw)
	for i in 4:
		_c(B.call(0, 0.13 + i * 0.32 - 0.3, z0 + 9.9 - i * 0.55), Vector3(6.4, 0.92, 0.62), PEDRA.lightened(0.08 * (i % 2)), yaw)
		_solido(B.call(0, 0.13 + i * 0.32 - 0.3, z0 + 9.9 - i * 0.55), Vector3(6.4, 0.92, 0.62), yaw)
	for x in [-8.4, -5.0, -1.9, 1.9, 5.0, 8.4]:
		for z in [-5.8, 5.8] + ([0.0] if absf(x) > 8.0 else []):
			places.w_cone_at(B.call(x, 0, z0 + z), 1.3, 6.1, 0.30, 0.27, VERMELHO, 10)
			places.w_cone_at(B.call(x, 0, z0 + z), 1.3, 1.62, 0.46, 0.40, PEDRA, 10)
			_solido(B.call(x, 3.6, z0 + z), Vector3(0.6, 4.8, 0.6), yaw)
			_c(B.call(x, 6.0, z0 + z), Vector3(1.5, 0.34, 0.5), MADEIRA, yaw)
			_c(B.call(x, 6.0, z0 + z), Vector3(0.5, 0.34, 1.5), MADEIRA, yaw)
	for z in [-5.8, 5.8]:
		_c(B.call(0, 5.55, z0 + z), Vector3(17.4, 0.45, 0.36), VERMELHO.darkened(0.1), yaw)
	for x in [-8.4, 8.4]:
		_c(B.call(x, 5.55, z0), Vector3(0.36, 0.45, 12.0), VERMELHO.darkened(0.1), yaw)
		_c(B.call(x, 3.4, z0), Vector3(0.18, 4.1, 11.4), REBOCO, yaw)
		_solido(B.call(x, 3.4, z0), Vector3(0.3, 4.1, 11.4), yaw)
	_c(B.call(0, 3.4, z0 - 5.8), Vector3(16.6, 4.1, 0.18), REBOCO, yaw)
	_solido(B.call(0, 3.4, z0 - 5.8), Vector3(16.6, 4.1, 0.3), yaw)
	for x in [-6.6, 6.6]:      # painéis de treliça na frente, dos lados da entrada
		_c(B.call(x, 3.3, z0 + 5.8), Vector3(3.0, 3.9, 0.10), Color(0.93, 0.90, 0.80, 0.9), yaw)
		for q in 5:
			_c(B.call(x - 1.4 + q * 0.7, 3.3, z0 + 5.88), Vector3(0.09, 3.9, 0.08), MADEIRA.darkened(0.2), yaw)
			_c(B.call(x, 1.7 + q * 0.8, z0 + 5.88), Vector3(3.0, 0.08, 0.08), MADEIRA.darkened(0.2), yaw)
	_c(B.call(0, 6.35, z0), Vector3(17.6, 0.24, 12.6), MADEIRA.darkened(0.25), yaw)      # forro
	_telhado(B.call(0, 6.35, z0), 25.0, 19.0, 2.6, TELHA, 0.9, yaw)
	_c(B.call(0, 8.6, z0), Vector3(14.0, 1.9, 8.0), REBOCO.darkened(0.05), yaw)
	_telhado(B.call(0, 9.2, z0), 19.0, 12.6, 4.4, TELHA, 0.8, yaw)
	if not await _respira(p):
		return
	# dentro: altar, a figura sentada, velas, incenso
	_c(B.call(0, 1.95, z0 - 3.9), Vector3(6.4, 1.1, 2.6), VERMELHO.darkened(0.25), yaw)
	_c(B.call(0, 2.54, z0 - 3.9), Vector3(6.7, 0.12, 2.9), Color(0.86, 0.66, 0.26, 1.0), yaw)
	_solido(B.call(0, 1.95, z0 - 3.9), Vector3(6.4, 1.2, 2.6), yaw)
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://models/estatuas/monge.res")
	mi.material_override = marcos._stone(w)
	mi.transform = Transform3D(Basis(Vector3.UP, yaw + PI).scaled(Vector3.ONE * 3.4), B.call(0, 2.62, z0 - 4.0))
	n.add_child(mi)
	for x in [-2.6, -2.0, 2.0, 2.6]:
		places.w_cone_at(B.call(x, 0, z0 - 3.0), 2.6, 2.6 + 0.32 + 0.1 * absf(x) * 0.3, 0.07, 0.06, Color(0.95, 0.92, 0.84, 0.9), 6)
		_luz(B.call(x, 3.06, z0 - 3.0), Vector3(0.06, 0.14, 0.06), yaw)
	for x in [-3.6, 3.6]:
		_luz(B.call(x, 4.7, z0 + 2.0), Vector3(0.7, 1.0, 0.7), yaw)      # lanternas de papel penduradas
		_c(B.call(x, 5.25, z0 + 2.0), Vector3(0.5, 0.12, 0.5), MADEIRA.darkened(0.3), yaw)
	var la := OmniLight3D.new()
	la.light_color = Color(1.0, 0.72, 0.42)
	la.omni_range = 9.0
	la.light_energy = 0.30
	la.position = B.call(0, 4.4, z0 - 0.5)
	la.distance_fade_enabled = true
	la.distance_fade_begin = 26.0
	la.distance_fade_length = 8.0
	n.add_child(la)
	# braseiro de incenso no meio do pátio
	places.w_cone_at(B.call(0, 0, 2.5), 0.1, 0.5, 0.75, 0.62, PEDRA, 8)
	places.w_cone_at(B.call(0, 0, 2.5), 0.5, 1.15, 0.55, 0.85, Color(0.34, 0.36, 0.32, 0.6), 10)
	places.w_cone_at(B.call(0, 0, 2.5), 1.15, 1.16, 0.85, 0.0, Color(0.62, 0.60, 0.55, 0.3), 10)
	_solido(B.call(0, 0.6, 2.5), Vector3(1.5, 1.2, 1.5), yaw)
	_fumaca(B.call(0, 1.3, 2.5))
	if not await _respira(p):
		return
	# PORTÃO de dois andares
	var zg := 35.0
	for x in [-5.2, -2.1, 2.1, 5.2]:
		for z in [-1.7, 1.7]:
			places.w_cone_at(B.call(x, 0, zg + z), -0.5, 4.6, 0.34, 0.30, VERMELHO, 10)
			_solido(B.call(x, 2.3, zg + z), Vector3(0.7, 4.8, 0.7), yaw)
	for x in [-3.65, 3.65]:
		_c(B.call(x, 2.2, zg), Vector3(3.0, 4.2, 0.3), REBOCO, yaw)
		_solido(B.call(x, 2.2, zg), Vector3(3.0, 4.4, 0.4), yaw)
	_c(B.call(0, 4.55, zg), Vector3(12.2, 0.5, 4.6), VERMELHO.darkened(0.1), yaw)
	_telhado(B.call(0, 4.8, zg), 15.6, 7.6, 1.3, TELHA, 0.6, yaw)
	_c(B.call(0, 6.4, zg), Vector3(9.6, 1.9, 2.8), REBOCO, yaw)
	for i in 7:
		_c(B.call(-4.5 + i * 1.5, 6.4, zg + 1.42), Vector3(0.22, 1.9, 0.12), VERMELHO, yaw)
		_c(B.call(-4.5 + i * 1.5, 6.4, zg - 1.42), Vector3(0.22, 1.9, 0.12), VERMELHO, yaw)
	_telhado(B.call(0, 7.3, zg), 14.6, 7.8, 3.0, TELHA, 0.75, yaw)
	# PAGODE de cinco andares
	var pg: Vector3 = B.call(-23.0, 0, -8.0)
	_c(pg + Vector3(0, 0.4, 0), Vector3(9.0, 1.2, 9.0), PEDRA, yaw)
	_solido(pg + Vector3(0, 0.4, 0), Vector3(9.0, 1.2, 9.0), yaw)
	var y := 1.0
	for i in 5:
		var q := 5.8 - i * 0.62
		_c(pg + Vector3(0, y + 1.25, 0), Vector3(q, 2.5, q), REBOCO, yaw)
		_solido(pg + Vector3(0, y + 1.25, 0), Vector3(q, 2.5, q), yaw)
		_c(pg + Vector3(0, y + 0.1, 0), Vector3(q + 1.3, 0.2, q + 1.3), MADEIRA, yaw)
		for f in 4:
			var bf := b * Basis(Vector3.UP, f * PI * 0.5)
			for x in [-0.5, -0.17, 0.17, 0.5]:
				_c(pg + bf * Vector3(x * q, y + 1.25, q * 0.5 + 0.03), Vector3(0.24, 2.5, 0.16), VERMELHO, yaw + f * PI * 0.5)
			_c(pg + bf * Vector3(0, y + 1.1, q * 0.5 + 0.05), Vector3(q * 0.28, 1.9, 0.08), MADEIRA.darkened(0.3), yaw + f * PI * 0.5)
			_c(pg + bf * Vector3(0, y + 0.62, q * 0.5 + 0.62), Vector3(q + 1.3, 0.09, 0.09), VERMELHO, yaw + f * PI * 0.5)
		_telhado(pg + Vector3(0, y + 2.45, 0), q + 4.2, q + 4.2, 1.25 if i < 4 else 2.4, TELHA, 0.5, yaw)
		_solido(pg + Vector3(0, y + 2.75, 0), Vector3(q + 3.0, 0.5, q + 3.0), yaw)
		y += 3.35
	places.w_cone_at(pg, y + 1.2, y + 6.2, 0.13, 0.05, Color(0.80, 0.62, 0.28, 1.0), 6)
	for i in 7:
		places.w_cone_at(pg, y + 2.0 + i * 0.45, y + 2.12 + i * 0.45, 0.52 - i * 0.05, 0.50 - i * 0.05, Color(0.80, 0.62, 0.28, 1.0), 8)
	if not await _respira(p):
		return
	# sino do pátio, com o tronco de bater
	var sn: Vector3 = B.call(17.5, 0, 9.0)
	_c(sn + Vector3(0, 0.25, 0), Vector3(5.0, 0.9, 5.0), PEDRA, yaw)
	_solido(sn + Vector3(0, 0.25, 0), Vector3(5.0, 0.9, 5.0), yaw)
	for x in [-1.8, 1.8]:
		for z in [-1.8, 1.8]:
			_c(sn + b * Vector3(x, 2.4, z), Vector3(0.32, 3.6, 0.32), MADEIRA, yaw)
	_c(sn + Vector3(0, 4.1, 0), Vector3(4.4, 0.32, 4.4), MADEIRA.darkened(0.1), yaw)
	_telhado(sn + Vector3(0, 4.25, 0), 6.8, 6.8, 2.2, TELHA, 0.5, yaw)
	for q in [[1.75, 1.95, 0.62, 0.60], [1.95, 3.0, 0.60, 0.50], [3.0, 3.35, 0.50, 0.20], [3.35, 4.1, 0.06, 0.06]]:
		places.w_cone_at(sn, q[0], q[1], q[2], q[3], Color(0.36, 0.42, 0.34, 0.6), 14)
	marcos._limb(sn + b * Vector3(1.0, 2.2, 0), sn + b * Vector3(2.9, 2.3, 0), 0.13, MADEIRA)
	places._use(n, sn + b * Vector3(0, 0.7, 0), {"kind": "sino", "label": "Tocar o sino", "id": pl_["id"], "r": 3.6})
	# lanternas de pedra pelo caminho
	for i in 5:
		for lado in [-1.0, 1.0]:
			_toro(B.call(lado * 3.6, 0, 29.0 - i * 5.6), 1.15)
	# PÉRGOLA de glicínia, do lado direito
	var pe: Vector3 = B.call(17.0, 0, 24.0)
	for x in [-3.6, 0.0, 3.6]:
		for z in [-1.7, 1.7]:
			_c(pe + b * Vector3(x, 1.4, z), Vector3(0.22, 3.0, 0.22), MADEIRA, yaw)
	for i in 9:
		_c(pe + b * Vector3(-4.0 + i, 2.98, 0), Vector3(0.12, 0.14, 4.6), MADEIRA.lightened(0.08), yaw)
	for z in [-1.7, 1.7]:
		_c(pe + b * Vector3(0, 2.86, z), Vector3(9.0, 0.16, 0.16), MADEIRA, yaw)
	_c(pe + b * Vector3(0, 0.45, 0), Vector3(5.0, 0.12, 0.6), MADEIRA.lightened(0.1), yaw)
	for x in [-2.0, 2.0]:
		_c(pe + b * Vector3(x, 0.2, 0), Vector3(0.2, 0.45, 0.5), PEDRA, yaw)
	var gc: Array = []
	for i in 170:
		gc.append(_t(pe + b * Vector3(rng.randf_range(-4.3, 4.3), 2.95 + rng.randf() * 0.15, rng.randf_range(-2.3, 2.3)), rng.randf_range(0.7, 1.25)))
	_semeia(_malha("glicinia"), gc, 75.0)
	if not await _respira(p):
		return
	# JARDIM: bordos perto do salão, cedros altos em volta, pedra com musgo, samambaia
	for q in [[13.5, 0.0, 1.05], [-13.0, 7.0, 1.15], [-9.5, 20.0, 0.95], [22.0, -5.0, 1.2]]:
		_arvore(5, B.call(q[0], -0.05, q[1]), q[2], rng.randf() * TAU)
	for i in 5:
		for lado in [-1.0, 1.0]:
			_arvore(6, B.call(lado * (10.5 + (i % 2) * 1.5), -0.1, 44.0 + i * 8.5 - 8.0) if i > 0 else B.call(lado * 31.0, -0.1, 12.0), rng.randf_range(0.92, 1.18), rng.randf() * TAU, 1.0)
	for a in [2.35, 2.75, 3.14, 3.55, 3.95]:
		_arvore(6, B.call(sin(a) * 33.0, -0.1, cos(a) * 33.0), rng.randf_range(1.0, 1.25), rng.randf() * TAU)
	var sa: Array = []
	for i in 30:
		var a := rng.randf() * TAU
		var r := rng.randf_range(16.0, 42.0)
		var q := Vector3(sin(a) * r, 0, cos(a) * r)
		var lo: Vector3 = b.inverse() * q
		if absf(lo.x) < 6.0 or absf(lo.x) < 12.5 and lo.z < -4.0 or lo.distance_to(Vector3(-23, 0, -8)) < 8.0 or lo.distance_to(Vector3(17.5, 0, 9)) < 5.5 or lo.distance_to(Vector3(17, 0, 24)) < 6.5:
			continue
		var gy := _chao(q.x, q.z)
		_pedra(Vector3(q.x, gy, q.z), rng.randf_range(0.4, 1.1), 0.85)
		for k in 7:
			var v := q + Vector3(rng.randfn(), 0, rng.randfn()) * 1.1
			sa.append(_t(Vector3(v.x, gy - 0.02, v.z), rng.randf_range(0.6, 1.2)))
	_semeia(_malha("samambaia"), sa, 60.0)
	for q in [[13.5, 0.0, 5.0], [-13.0, 7.0, 5.5], [-9.5, 20.0, 4.6], [22.0, -5.0, 5.6], [15.0, 32.0, 4.0], [-17.0, 29.0, 5.0]]:
		var m: Vector3 = B.call(q[0], -0.62, q[1])
		w._blob(places.st, m, Vector3(q[2], 0.95, q[2] * 0.78), Color(0.46, 0.62, 0.24, 0.3), 16, 6)
		for k in 9:
			var a := rng.randf() * TAU
			var v: Vector3 = m + Vector3(cos(a), 0, sin(a)) * float(q[2]) * rng.randf_range(0.35, 0.75)
			sa.append(_t(Vector3(v.x, 0.12, v.z), rng.randf_range(0.6, 1.1)))
	_semeia(_malha("samambaia"), sa.slice(-54), 60.0)
	# atrás do salão, poucas pedras em pé, e a flor vermelha que só nasce ali
	var hi: Array = []
	for i in 6:
		var q: Vector3 = B.call(-12.0 + i * 2.1, 0, -29.0 - (i % 2) * 1.8)
		_c(q + Vector3(0, 0.45, 0), Vector3(0.52, 1.1 + 0.2 * (i % 3), 0.26), PEDRA.lerp(Color(0.34, 0.40, 0.24, 0.6), 0.35), yaw + 0.05 * (i - 3))
		_c(q + Vector3(0, 0.02, 0), Vector3(0.9, 0.24, 0.7), PEDRA, yaw)
		for k in 9:
			hi.append(_t(q + Vector3(rng.randfn() * 0.8, 0, rng.randfn() * 0.7), rng.randf_range(0.8, 1.15)))
	_semeia(_malha("higanbana"), hi, 60.0)
	_marca(B.call(0, 1.5, z0 - 1.6), "rezar", "Juntar as mãos", 2.6)


func _fumaca(at: Vector3) -> void:
	var f := CPUParticles3D.new()
	f.amount = 14
	f.lifetime = 4.5
	f.direction = Vector3(0.2, 1, 0)
	f.spread = 8.0
	f.gravity = Vector3(0.12, 0.05, 0)
	f.initial_velocity_min = 0.35
	f.initial_velocity_max = 0.6
	f.scale_amount_min = 0.5
	f.scale_amount_max = 1.1
	var c := Curve.new()
	c.add_point(Vector2(0, 0.25))
	c.add_point(Vector2(1, 1.0))
	f.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.85, 0.85, 0.30))
	g.set_color(1, Color(0.9, 0.9, 0.9, 0.0))
	f.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	f.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	t.gradient = Gradient.new()
	t.gradient.set_color(0, Color.WHITE)
	t.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = t
	f.material_override = m
	f.position = at
	f.visibility_range_end = 55.0
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(f)


# ------------------------------------------------------------------ O BAMBUZAL (os colmos nascem com o mapa)
func _bambuzal(p: bool) -> void:
	var e := trilha(pl_)
	var o: Vector2 = pl_["pos"]
	var sa: Array = []
	var L: float = e[0].distance_to(e[1])
	var no := func(s: float, lado: float) -> Vector3:
		var q: Vector2 = w.trilha_em(e, s, lado)[0] - o
		return Vector3(q.x, _chao(q.x, q.y), q.y)
	# torii nas duas entradas e um pequeno, de pedra, na clareira
	for s in [22.0, L - 22.0]:
		var d: Vector2 = w.trilha_em(e, s)[1]
		var yw := atan2(d.x, d.y)
		var c: Vector3 = no.call(s, 0.0)
		var b := Basis(Vector3.UP, yw)
		for lado in [-1.0, 1.0]:
			places.w_cone_at(c + b * Vector3(lado * 2.3, 0, 0), -1.0, 4.9, 0.26, 0.22, VERMELHO, 10)
			places.w_cone_at(c + b * Vector3(lado * 2.3, 0, 0), -1.0, 0.45, 0.36, 0.34, Color(0.18, 0.16, 0.16, 0.8), 10)
			_solido(c + b * Vector3(lado * 2.3, 2.0, 0), Vector3(0.6, 6.0, 0.6), yw)
			_c(c + b * Vector3(lado * 3.0, 5.12, 0), Vector3(1.9, 0.34, 0.52), VERMELHO, yw, lado * 0.10)
		_c(c + Vector3(0, 5.05, 0), Vector3(4.6, 0.34, 0.50), VERMELHO, yw)
		_c(c + Vector3(0, 5.32, 0), Vector3(6.4, 0.16, 0.62), Color(0.18, 0.16, 0.16, 0.8), yw)
		_c(c + Vector3(0, 4.05, 0), Vector3(5.3, 0.28, 0.26), VERMELHO, yw)
		_c(c + Vector3(0, 4.55, 0), Vector3(0.5, 0.75, 0.16), MADEIRA, yw)
	var s := 30.0
	var i := 0
	while s < L - 28.0:
		if not await _respira(p):
			return
		if absf(s - L * 0.5) > 10.0:
			_toro(no.call(s, 2.7 if i % 2 == 0 else -2.7), 1.0)
		for k in 6:
			sa.append(_t(no.call(s + rng.randf() * 13.0, rng.randf_range(2.6, 6.0) * (1.0 if rng.randf() < 0.5 else -1.0)) - Vector3(0, 0.03, 0), rng.randf_range(0.6, 1.1)))
		s += 14.0
		i += 1
	# clareira: um santuário de madeira do tamanho de um armário
	var c: Vector3 = no.call(L * 0.5, 5.6)
	var d2: Vector2 = w.trilha_em(e, L * 0.5)[1]
	var y2 := atan2(d2.y, -d2.x)
	var b2 := Basis(Vector3.UP, y2)
	_c(c + Vector3(0, 0.25, 0), Vector3(3.0, 1.3, 2.8), PEDRA.lerp(Color(0.32, 0.38, 0.22, 0.6), 0.4), y2)
	_solido(c + Vector3(0, 0.25, 0), Vector3(3.0, 1.3, 2.8), y2)
	_c(c + Vector3(0, 1.8, 0), Vector3(1.7, 1.9, 1.5), MADEIRA, y2)
	_solido(c + Vector3(0, 1.8, 0), Vector3(1.7, 1.9, 1.5), y2)
	_c(c + b2 * Vector3(0, 1.8, 0.77), Vector3(1.0, 1.4, 0.06), MADEIRA.darkened(0.35), y2)
	_c(c + b2 * Vector3(0, 2.45, 0.95), Vector3(1.9, 0.14, 0.14), Color(0.86, 0.80, 0.58, 0.9), y2)
	_telhado(c + Vector3(0, 2.75, 0), 3.4, 3.2, 1.25, TELHA.darkened(0.1), 0.25, y2)
	for lado in [-1.0, 1.0]:
		_toro(c + b2 * Vector3(lado * 2.4, 0, 1.2), 0.85)
	for k in 26:
		var q := c + Vector3(rng.randfn(), 0, rng.randfn()) * 2.6
		q.y = _chao(q.x, q.z)
		if (b2.inverse() * (q - c)).z < 1.2:
			sa.append(_t(q, rng.randf_range(0.6, 1.2)))
	_semeia(_malha("samambaia"), sa, 55.0)
	_marca(c + b2 * Vector3(0, 0.9, 2.2), "rezar", "Juntar as mãos", 2.6)


func _marca(at: Vector3, tipo: String, label: String, r: float) -> void:
	places._use(n, at, {"kind": "lugar", "tipo": tipo, "label": label, "id": pl_["id"], "sitio": pl_["tipo"], "r": r})


# ------------------------------------------------------------------ plantas pequenas. Cor no vértice; o alfa diz quanto o vento mexe
static func _malha(q: String) -> Mesh:
	if malhas.has(q):
		return malhas[q]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := RandomNumberGenerator.new()
	g.seed = hash(q)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color, f0: float, f1: float, nn: Vector3) -> void:
		for v in [[a, f0], [b, f1], [c, f1]]:
			s.set_color(Color(col.r, col.g, col.b, v[1]))
			s.set_normal(nn)
			s.add_vertex(v[0])
	match q:
		"petala":
			var c := Color.WHITE
			for t in [[Vector3(-0.05, 0.012, -0.02), Vector3(0.0, 0, 0.055), Vector3(0.0, 0, -0.045)], [Vector3(0.05, 0.012, -0.02), Vector3(0.0, 0, -0.045), Vector3(0.0, 0, 0.055)]]:
				tri.call(t[0], t[1], t[2], c, 0.0, 0.0, Vector3.UP)
		"vitoria":      # folha de lótus: disco com um corte, beira levantada
			for i in 11:
				var a0 := 0.25 + (TAU - 0.5) * i / 11.0
				var a1 := 0.25 + (TAU - 0.5) * (i + 1) / 11.0
				var c := Color(0.24, 0.42, 0.18).lightened(0.10 * (i % 2))
				tri.call(Vector3.ZERO, Vector3(cos(a0) * 0.5, 0.035, sin(a0) * 0.5), Vector3(cos(a1) * 0.5, 0.035, sin(a1) * 0.5), c, 0.0, 0.0, Vector3.UP)
		"lotus":
			for v in [[8, 0.26, 0.10], [7, 0.20, 0.20], [5, 0.12, 0.26]]:
				for i in v[0]:
					var a: float = TAU * (i + 0.5 * (v[0] % 2)) / v[0]
					var d := Vector3(cos(a), 0, sin(a))
					var l := Vector3(-d.z, 0, d.x) * 0.055
					var m: Vector3 = d * v[1] * 0.55 + Vector3(0, 0.22 + v[2] * 0.45, 0)
					var c := Color(0.98, 0.66, 0.78).lerp(Color(1.0, 0.93, 0.95), 0.25 * (i % 3))
					tri.call(Vector3(0, 0.22, 0) + d * 0.03, m + l, m - l, c, 0.05, 0.05, Vector3.UP)
					tri.call(d * v[1] + Vector3(0, 0.22 + v[2], 0), m - l, m + l, c.lerp(Color(0.95, 0.42, 0.62), 0.45), 0.05, 0.05, Vector3.UP)
			tri.call(Vector3(-0.012, -0.1, 0), Vector3(0.012, 0.24, 0), Vector3(-0.012, 0.24, 0), Color(0.3, 0.45, 0.2), 0.0, 0.05, Vector3.UP)
		"canico", "susuki":
			var alto := 1.55 if q == "susuki" else 1.35
			for i in 16 if q == "susuki" else 9:
				var a := i * 2.39996
				var d := Vector3(cos(a), 0, sin(a))
				var l := Vector3(-d.z, 0, d.x) * 0.014
				var ab := g.randf_range(0.25, 0.75)
				var h := alto * g.randf_range(0.55, 0.85)
				var p0 := d * 0.05
				var p1 := d * ab * 0.45 + Vector3(0, h * 0.75, 0)
				var p2 := d * ab * 1.15 + Vector3(0, h * (0.92 - ab * 0.35), 0)
				var c := (Color(0.52, 0.52, 0.24) if q == "susuki" else Color(0.34, 0.46, 0.18)).lightened(g.randf() * 0.12)
				tri.call(p0 - l, p1 + l, p1 - l, c.darkened(0.2), 0.0, 0.5, Vector3.UP)
				tri.call(p0 - l, p0 + l, p1 + l, c.darkened(0.2), 0.0, 0.3, Vector3.UP)
				tri.call(p1 - l, p1 + l, p2, c, 0.5, 0.9, Vector3.UP)
			if q == "susuki":      # a pluma: fios claros caindo para um lado só
				for i in 5:
					var a := i * 1.9 + 0.4
					var d := Vector3(cos(a), 0, sin(a)) * g.randf_range(0.10, 0.30)
					var h := alto * g.randf_range(0.95, 1.12)
					var tp := d + Vector3(0, h, 0)
					tri.call(d * 0.2, tp + Vector3(0.008, 0, 0), tp - Vector3(0.008, 0, 0), Color(0.62, 0.54, 0.30), 0.0, 0.9, Vector3.UP)
					# uns vinte fios finos saindo da haste, compridos, pendendo todos para o lado do vento
					for k in 12:
						var u := k / 12.0
						var y0 := h - u * 0.30
						var b0 := d * (0.2 + 0.8 * y0 / h) + Vector3(0, y0, 0)
						var aa := a + k * 2.4
						var f := (Vector3(cos(aa), 0, sin(aa)) * 0.45 + Vector3(0.9, 0, 0.45)).normalized()
						var co := 0.13 + 0.13 * sin(PI * minf(u + 0.25, 1.0))
						var m := b0 + f * co * 0.45 + Vector3(0, 0.07, 0)
						var tp2 := b0 + f * co - Vector3(0, 0.03 + 0.08 * u, 0)
						var lg := Vector3(-f.z, 0.4, f.x).normalized() * 0.0105
						var c := Color(0.74, 0.68, 0.60).lerp(Color(0.62, 0.50, 0.44), g.randf() * 0.7)
						tri.call(b0, m + lg, m - lg, c, 0.9, 1.0, Vector3.UP)
						tri.call(tp2, m - lg, m + lg, c.lightened(0.10), 1.1, 1.0, Vector3.UP)
			else:
				for i in 2:      # espiga marrom
					var c := Vector3(0.06 - i * 0.13, 0, 0.03)
					for k in 3:
						var x := Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 0.028
						var y := Vector3(cos(k * 2.1 + 2.1), 0, sin(k * 2.1 + 2.1)) * 0.028
						tri.call(c + x + Vector3(0, 1.15, 0), c + y + Vector3(0, 1.38, 0), c + x + Vector3(0, 1.38, 0), Color(0.33, 0.20, 0.11), 0.6, 0.8, x.normalized())
						tri.call(c + x + Vector3(0, 1.15, 0), c + y + Vector3(0, 1.15, 0), c + y + Vector3(0, 1.38, 0), Color(0.33, 0.20, 0.11), 0.6, 0.8, x.normalized())
					tri.call(c - Vector3(0.006, 0, 0), c + Vector3(0.006, 1.3, 0), c + Vector3(-0.006, 1.3, 0), Color(0.40, 0.46, 0.20), 0.0, 0.7, Vector3.UP)
		"samambaia":
			for i in 9:
				var a := i * 0.698 + g.randf() * 0.3
				var d := Vector3(cos(a), 0, sin(a))
				var l := Vector3(-d.z, 0, d.x)
				var cp := g.randf_range(0.45, 0.70)
				var c := Color(0.22, 0.40, 0.14).lightened(g.randf() * 0.14)
				var pt := func(t: float) -> Vector3: return d * cp * t + Vector3(0, 0.42 * sin(t * 2.3) * cp, 0)
				for k in 8:
					var t0 := 0.10 + k * 0.11
					var m: Vector3 = pt.call(t0)
					var lg := 0.17 * sin(PI * minf(t0 + 0.12, 1.0)) + 0.01
					for lado in [-1.0, 1.0]:
						tri.call(m, pt.call(t0 + 0.09), m + l * lado * lg + d * 0.06 - Vector3(0, 0.02, 0), c.lightened(0.02 * k), t0 * 0.4, t0 * 0.5, Vector3(0, 0.95, 0.3))
		"glicinia":     # cacho que pende: cheio em cima, uma ponta embaixo
			for k in 16:
				var t := k / 16.0
				var a := k * 2.39996
				var d := Vector3(cos(a), 0, sin(a)) * 0.115 * (1.0 - t * 0.85)
				var y := -0.05 - t * 0.85
				var l := Vector3(-d.z, 0, d.x).normalized() * 0.045
				var c := Color(0.56, 0.42, 0.80).lerp(Color(0.80, 0.72, 0.95), t)
				tri.call(Vector3(0, y + 0.03, 0), d + l + Vector3(0, y, 0), d - l + Vector3(0, y - 0.03, 0), c, t * 0.5, t * 0.6, (d + Vector3(0, 0.08, 0)).normalized())
				tri.call(d * 1.25 + Vector3(0, y - 0.07, 0), d - l + Vector3(0, y, 0), d + l + Vector3(0, y, 0), c.darkened(0.12), t * 0.5, t * 0.6, (d + Vector3(0, 0.05, 0)).normalized())
			for k in 5:
				var a := k * 1.9
				var d := Vector3(cos(a), 0.12, sin(a)) * 0.30
				var l := Vector3(-d.z, 0, d.x).normalized() * 0.06
				tri.call(Vector3.ZERO, d * 0.6 + l, d * 0.6 - l, Color(0.34, 0.50, 0.18), 0.0, 0.2, Vector3.UP)
				tri.call(d, d * 0.6 - l, d * 0.6 + l, Color(0.40, 0.56, 0.20), 0.2, 0.2, Vector3.UP)
		"higanbana":    # talo liso, coroa de fios vermelhos abertos
			tri.call(Vector3(-0.009, 0, 0), Vector3(0.009, 0.5, 0), Vector3(-0.009, 0.5, 0), Color(0.36, 0.46, 0.20), 0.0, 0.4, Vector3.UP)
			for k in 18:
				var a := k * TAU / 18.0
				var d := Vector3(cos(a), 0, sin(a))
				var l := Vector3(-d.z, 0, d.x) * (0.012 if k % 3 else 0.004)
				var fora := 0.13 if k % 3 else 0.19
				var m := d * fora * 0.7 + Vector3(0, 0.52, 0)
				tri.call(Vector3(0, 0.5, 0), m + l, m - l, Color(0.84, 0.10, 0.10), 0.4, 0.4, Vector3.UP)
				tri.call(d * fora + Vector3(0, 0.62, 0), m - l, m + l, Color(0.92, 0.18, 0.14), 0.4, 0.4, Vector3.UP)
		"arroz":
			malhas[q] = load("res://scripts/campo.gd").moita(15, 1, 0.19, 3, 0.50, 15)
			return malhas[q]
	s.index()
	malhas[q] = s.commit()
	return malhas[q]
