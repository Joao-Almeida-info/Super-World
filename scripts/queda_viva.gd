extends RefCounted
# CACHOEIRA COM CORPO: a cortina abre em volta de quem entra, a água bate nos ombros e escorre, empurra para baixo e respinga.
# O golpe de energia também fura a cortina, e ela se fecha sozinha.
var main
var perto: Array = []        # [transform global, tabela, material]
var cata := 0.0
var tab := {}
var pingo: CPUParticles3D
var dentro := 0.0            # 0 fora, 1 debaixo d'água caindo
var era := 0.0
var furos: Array = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]     # lugar e tamanho
var furo_i := 0
var ligado := false


func _init(m) -> void:
	main = m


# por altura (de cima a baixo): y, z, esquerda e direita da cortina, medidos na própria malha
func _tabela(m: Mesh) -> Array:
	if tab.has(m):
		return tab[m]
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var o: Array = []
	for i in 13:
		o.append([0.0, 0.0, INF, -INF, 0, 0.0, 0, 0])
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in v.size():
		var r: Array = o[clampi(int(round(uv[i].y * 12.0)), 0, 12)]
		r[0] += v[i].y
		if absf(uv[i].x - 0.5) < 0.2:
			r[1] += v[i].z       # o meio da cortina
			r[6] += 1
		if absf(uv[i].x - 0.5) > 0.49:
			r[5] += v[i].z       # as beiras, que voltam para a parede
			r[7] += 1
		r[2] = minf(r[2], v[i].x)
		r[3] = maxf(r[3], v[i].x)
		r[4] += 1
	var t: Array = []
	for r in o:
		if r[4] > 0 and r[6] > 0:
			t.append([r[0] / r[4], r[1] / r[6], r[2], r[3], 0.0, r[5] / maxi(r[7], 1)])
	tab[m] = t
	return t


func _cata(at: Vector3) -> void:
	perto.clear()
	var s = main.serra
	if s != null and s.fall != null and s.fall.visible:
		var mm: MultiMesh = s.fall.multimesh
		for i in mm.instance_count:
			var x: Transform3D = s.fall.global_transform * mm.get_instance_transform(i)
			if Vector2(x.origin.x - at.x, x.origin.z - at.z).length() < x.basis.z.length() * 2.4 + 12.0:
				perto.append([x, _tabela(mm.mesh), s.fall.material_override])
	for n in main.get_tree().get_nodes_in_group("queda"):
		if n.is_visible_in_tree() and n.global_position.distance_to(at) < 60.0:
			perto.append([n.global_transform, _tabela(n.mesh), n.material_override])


# onde o ponto está em relação à cortina: [distância até o pano d'água (m), dentro da largura?, altura abaixo do topo]
func _onde(c: Array, at: Vector3) -> Array:
	var q: Vector3 = (c[0] as Transform3D).affine_inverse() * at
	var t: Array = c[1]
	for i in t.size() - 1:
		var a: Array = t[i]
		var b: Array = t[i + 1]
		if (q.y <= a[0] and q.y >= b[0]) or (q.y >= a[0] and q.y <= b[0]):
			var k: float = (q.y - a[0]) / (b[0] - a[0]) if absf(b[0] - a[0]) > 0.0001 else 0.0
			var l := lerpf(a[2], b[2], k)
			var u := (q.x - l) / maxf(lerpf(a[3], b[3], k) - l, 0.001) * 2.0 - 1.0
			var z := lerpf(lerpf(a[1], b[1], k), lerpf(a[5], b[5], k), minf(u * u, 1.0))
			var dentro_x: bool = q.x > lerpf(a[2], b[2], k) and q.x < lerpf(a[3], b[3], k)
			return [(q.z - z) * (c[0] as Transform3D).basis.z.length(), dentro_x, absf(t[0][0] - q.y) * (c[0] as Transform3D).basis.y.length()]
	return [INF, false, 0.0]


func tick(delta: float) -> void:
	var p = main.player
	var at: Vector3 = p.global_position + Vector3(0, 1.0, 0)
	cata -= delta
	if cata <= 0.0:
		cata = 0.35
		_cata(at)
	if perto.is_empty():
		dentro = 0.0
		if ligado:
			ligado = false
		if pingo:
			pingo.emitting = false
		return
	var alvo := 0.0
	var alto := 0.0
	for c in perto:
		var o := _onde(c, at)
		if o[1] and absf(o[0]) < 1.5:
			var k := 1.0 - smoothstep(0.7, 1.5, absf(o[0]))
			if k > alvo:
				alvo = k
				alto = o[2]
		# energia que atravessa deixa um furo
		for b in main.get_tree().get_nodes_in_group("blast"):
			var ob := _onde(c, b.global_position)
			if ob[1] and absf(ob[0]) < 1.2 and not b.has_meta("furou"):
				b.set_meta("furou", true)
				fura(b.global_position, 1.1 * b.grande)
	dentro = lerpf(dentro, alvo, 1.0 - exp(-14.0 * delta))
	for i in 3:
		var f: Vector4 = furos[i]
		if f.w > 0.0:
			f.w = maxf(0.0, f.w - delta * 1.5)
			f.y -= 9.0 * delta      # o buraco desce com a água
			furos[i] = f
	ligado = true
	for c in perto:
		var m: ShaderMaterial = c[2]
		m.set_shader_parameter("corpo", Vector4(p.global_position.x, p.global_position.y, p.global_position.z, dentro))
		m.set_shader_parameter("deita", p.velocity.normalized() if p.flying and p.velocity.length() > 9.0 else Vector3.UP)
		m.set_shader_parameter("furo", furos)
	# ---- a pancada da água
	if dentro > 0.05:
		var forca := clampf(alto / 25.0, 0.35, 1.3) * dentro
		if not p.grounded:
			p.velocity.y -= 34.0 * forca * delta
		p.velocity.x *= exp(-1.6 * forca * delta)
		p.velocity.z *= exp(-1.6 * forca * delta)
		main.nuvens.wet = minf(1.0, main.nuvens.wet + delta * 1.8 * dentro)
		main.agua.lens = maxf(main.agua.lens, 0.30 * dentro)
	if dentro > 0.45 and era <= 0.45:
		main.fx.sound("agua", 1.05, -3.0)
		main.fx.dust(at + Vector3(0, 0.7, 0), 4, 1.3, Color(0.93, 0.98, 1.0, 0.8))
		main.ajustes.buzz(25)
	era = dentro
	if pingo == null:
		if dentro < 0.1:
			return
		pingo = main.agua._parts(34, 0.62, 0.17)
		pingo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		pingo.emission_box_extents = Vector3(0.30, 0.10, 0.22)
		pingo.direction = Vector3.UP
		pingo.spread = 78.0
		pingo.initial_velocity_min = 2.0
		pingo.initial_velocity_max = 5.2
	pingo.emitting = dentro > 0.2
	pingo.global_position = p.bone_at("Head") + Vector3(0, 0.12, 0)


func fura(at: Vector3, r: float) -> void:
	furos[furo_i] = Vector4(at.x, at.y, at.z, r)
	furo_i = (furo_i + 1) % 3
	main.fx.dust(at, 5, 1.6, Color(0.93, 0.98, 1.0, 0.8))
	main.fx.sound("agua", 1.4, -6.0)
