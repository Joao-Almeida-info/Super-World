extends Node3D
# O QUE SEGURA CADA RAÇA NO AR: asa de gelo (Cristalino), água que ele arrasta (Abissal), poeira de estrela (Astral), jato (Autômato).
const Rastro = preload("res://scripts/rastro_lamina.gd")
var f
var tipo := ""
var aberto := 0.0            # 0 guardado, 1 funcionando
var t := 0.0
var golpes := 0
var calor := 0.0             # Autômato
var solta := 0.0             # tempo soltando vapor
var pisca := 0.0             # Astral
var antes_acao := ""
var quebrada := 0.0          # Cristalino: tempo sem asa
var mm: MultiMeshInstance3D
var mat := ShaderMaterial.new()
var fitas: Array = []
var canos: Node3D
var espera := 0.0
var bate := 0.0
static var pena: ArrayMesh
static var cone: ArrayMesh
static var estrela: ArrayMesh


func monta(dono, qual: String) -> void:
	f = dono
	tipo = qual
	top_level = true
	mm = MultiMeshInstance3D.new()
	mm.multimesh = MultiMesh.new()
	mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	mm.material_override = mat
	add_child(mm)
	match tipo:
		"cri":
			if pena == null:
				pena = _pena()
			mm.multimesh.mesh = pena
			mm.multimesh.instance_count = 16
			mat.shader = load("res://shaders/asa_gelo.gdshader")
		"aut":
			if cone == null:
				cone = _cone()
			mm.multimesh.mesh = cone
			mm.multimesh.instance_count = 4
			mat.shader = load("res://shaders/jato.gdshader")
			canos = Node3D.new()
			add_child(canos)
			for s in [-1.0, 1.0]:
				var x := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = 0.036
				c.bottom_radius = 0.056
				c.height = 0.17
				c.radial_segments = 10
				c.rings = 1
				x.mesh = c
				x.material_override = f._plain(Color(0.42, 0.40, 0.44), 0.0, false, 0.0)
				x.position = Vector3(0.115 * s, 0, 0)
				canos.add_child(x)
		"ast":
			if estrela == null:
				estrela = _estrela()
			mm.multimesh.mesh = estrela
			mm.multimesh.instance_count = 22
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			m.billboard_keep_scale = true
			m.albedo_color = _cor().lerp(Color.WHITE, 0.55)
			mm.material_override = m
		"abi":
			mm.visible = false
			for i in 4:
				var r = Rastro.new()
				add_child(r)
				r.cor(_cor().lerp(Color(0.35, 0.78, 0.95), 0.6))
				fitas.append(r)


func _cor() -> Color:
	var c = f.get("aura_color")
	return c if c is Color else Color(0.5, 0.8, 1.0)


# lâmina de gelo: losango comprido, com quina no meio
static func _pena() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var an := [[0.0, 0.030, 0.012], [0.16, 0.100, 0.026], [0.55, 0.075, 0.018], [1.0, 0.0, 0.0]]
	for j in 3:
		var a: Array = an[j]
		var b: Array = an[j + 1]
		var qa := [Vector3(a[1], a[0], 0), Vector3(0, a[0], a[2]), Vector3(-a[1], a[0], 0), Vector3(0, a[0], -a[2])]
		var qb := [Vector3(b[1], b[0], 0), Vector3(0, b[0], b[2]), Vector3(-b[1], b[0], 0), Vector3(0, b[0], -b[2])]
		for i in 4:
			var k := (i + 1) % 4
			for v in [qa[i], qb[i], qb[k], qa[i], qb[k], qa[k]]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _cone() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var an := [[0.0, 0.5], [0.12, 0.62], [0.4, 0.44], [1.0, 0.03]]
	for j in 3:
		for i in 10:
			for q in [[j, i], [j + 1, i], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j, i + 1]]:
				var a: float = TAU * q[1] / 10.0
				var e: Array = an[q[0]]
				st.set_uv(Vector2(float(q[1]) / 10.0, e[0]))
				st.set_normal(Vector3(cos(a), 0, sin(a)))
				st.add_vertex(Vector3(cos(a) * e[1], -float(e[0]), sin(a) * e[1]))
	return st.commit()


static func _estrela() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var r := [1.0, 0.16]
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		for v in [Vector3.ZERO, Vector3(sin(a), cos(a), 0) * r[i % 2], Vector3(sin(b), cos(b), 0) * r[(i + 1) % 2]]:
			st.add_vertex(v)
	return st.commit()


# quanto isto muda a velocidade do voo
func ritmo() -> float:
	match tipo:
		"cri":
			if quebrada > 0.0:
				return 0.45
			# plana: descendo ganha, subindo perde. Na neve ele está em casa
			var v: Vector3 = f.velocity
			var k := 1.0 + clampf(-v.y / maxf(v.length(), 6.0), -0.5, 0.8) * 0.42
			return k * (1.12 if _frio() else 1.0)
		"abi":
			return 1.0 + (0.22 if _molhado() else 0.0)
		"aut":
			return 0.42 if solta > 0.0 else 1.10
		"ast":
			return 0.92
	return 1.0


func _frio() -> bool:
	var m = f.get_parent()
	return m and m.get("world") and m.world.frio > 0.5


func _quente() -> bool:
	var m = f.get_parent()
	return m and m.get("world") and m.world.planet in [1, 4]


func _molhado() -> bool:
	var m = f.get_parent()
	if not (m and m.get("vida")):
		return false
	var p: Vector3 = f.global_position
	return m.vida.weather > 0.4 and not _frio() or m.world.is_water(p.x, p.z) and p.y < 16.0


func _process(delta: float) -> void:
	if f == null or not is_instance_valid(f):
		return
	var n := String(f.anim.assigned_animation)
	var no_ar: bool = f.flying if "flying" in f else n.begins_with("p/" + tipo + "_")
	no_ar = (no_ar or n.ends_with("_sobe")) and not f.get("dead") == true and f.is_visible_in_tree() and f.model.visible
	t += delta
	var acao := str(f.get("action"))
	var apanhou: bool = acao == "hurt" and antes_acao != "hurt"
	antes_acao = acao
	visible = no_ar or aberto > 0.02
	if not visible:
		golpes = 0
		calor = maxf(0.0, calor - delta * 0.4)
		solta = 0.0
		return
	var g: Transform3D = f.skeleton.global_transform
	global_transform = Transform3D(Basis.IDENTITY, g.origin)
	match tipo:
		"cri":
			_asas(delta, no_ar, n, apanhou, g)
		"aut":
			_jatos(delta, no_ar, n, g)
		"ast":
			_estrelas(delta, no_ar, n, g)
		"abi":
			_nado(delta, no_ar, n, g)


func _som(n: String, tom: float, vol: float) -> void:
	var m = f.get_parent()
	if m and m.get("fx") and m.get("player") == f:
		m.fx.sound(n, tom, vol)


# ------------------------------------------------------------- Cristalino
func _asas(delta: float, no_ar: bool, n: String, apanhou: bool, g: Transform3D) -> void:
	var m = f.get_parent()
	if quebrada > 0.0:
		quebrada -= delta
		if quebrada <= 0.0:
			golpes = 0
			_som("lam_toque", 1.5, -6.0)
	if no_ar and apanhou:
		golpes += 1
		if m and m.get("fx"):
			m.fx.lascas(f.global_position + Vector3(0, 1.2, 0), 4, Color(0.75, 0.92, 1.0))
	# calor rói o gelo: planeta quente racha sozinho, devagar
	if no_ar and _quente():
		espera += delta
		if espera > 6.0:
			espera = 0.0
			golpes += 1
	if golpes >= 4 and quebrada <= 0.0:
		quebrada = 1.6
		aberto = 0.0
		if m and m.get("fx"):
			m.fx.lascas(f.global_position + Vector3(0, 1.4, 0), 16, Color(0.75, 0.92, 1.0))
			m.fx.sound("crack", 1.5, -3.0)
			m.fx.sound("lam_toque", 1.1, -5.0)
	var quer := 1.0 if no_ar and quebrada <= 0.0 and not (n.ends_with("_sobe") and f.anim.current_animation_position < 0.28) else 0.0
	if quer > 0.0 and aberto <= 0.0:
		_som("lam_toque", 0.85, -7.0)
		_som("crack", 1.8, -12.0)
		if m and m.get("fx"):
			m.fx.lascas(g * f.skeleton.get_bone_global_pose(f.skeleton.find_bone("spine_03")).origin, 6, Color(0.8, 0.94, 1.0))
	aberto = move_toward(aberto, quer, delta * (4.0 if quer > 0.0 else 3.0))
	mat.set_shader_parameter("racha", clampf(golpes / 4.0, 0.0, 1.0))
	mat.set_shader_parameter("cor", _cor().lerp(Color(0.45, 0.82, 1.0), 0.65))
	if m and m.get("world"):
		mat.set_shader_parameter("luz", lerpf(1.0, 0.62, m.world.night))
	# batida: parado bate devagar e fundo; voando plana e só corrige; no turbo fecha para trás
	var vel := n == "p/cri_vel"
	var voa := n == "p/cri_voa"
	var sobe: float = clampf(f.velocity.y / 14.0, 0.0, 1.0) if "velocity" in f else 0.0
	var amp := 0.34 if not (voa or vel) else lerpf(0.07, 0.40, sobe) if voa else 0.03
	bate += delta * (TAU / 1.6 if not (voa or vel) else lerpf(2.2, 8.0, sobe))
	var o := f.skeleton.find_bone("spine_03") as int
	var c: Transform3D = g * f.skeleton.get_bone_global_pose(o)
	var b: Basis = c.basis.orthonormalized() * f.skeleton.get_bone_global_rest(o).basis.orthonormalized().inverse()
	var esc: float = g.basis.y.length()
	var fecha := 0.62 if vel else (0.12 if voa else 0.0)
	fecha_v = lerpf(fecha_v, fecha, 1.0 - exp(-5.0 * delta))
	for lado in 2:
		var s := 1.0 if lado == 0 else -1.0
		var raiz := c.origin + b * Vector3(0.075 * s, 0.02, -0.115) * esc - global_position
		for i in 8:
			var u := i / 7.0
			# cada pena abre depois da anterior, e a de fora chega atrasada na batida
			var ab := clampf(aberto * 1.9 - u * 0.9, 0.0, 1.0)
			ab = ab * ab * (3.0 - 2.0 * ab)
			var flap := sin(bate - u * 0.7) * amp
			var leque := lerpf(2.42, 0.66, u) + fecha_v * lerpf(0.60, 1.65, u)       # de baixo (quase junto do corpo) até em cima, aberta
			var comp := lerpf(0.55, 1.28, sin(u * PI * 0.62)) * ab
			var d := Vector3(sin(leque) * s, cos(leque), 0.0)
			d = Basis(Vector3.UP, s * (0.42 + flap + fecha_v * 0.5)) * d
			var nz := Vector3(0, 0, 1).rotated(Vector3.UP, s * (0.42 + flap + 0.10 * i))
			var x := d.cross(nz).normalized()
			nz = x.cross(d)
			var bb := b * Basis(x * (0.95 - 0.25 * absf(u - 0.5)), d * comp, nz) * esc
			mm.multimesh.set_instance_transform(lado * 8 + i, Transform3D(bb if ab > 0.01 else Basis.from_scale(Vector3.ONE * 0.0001), raiz + b * d * 0.03 * i * 0.4 * esc))


var fecha_v := 0.0


# ------------------------------------------------------------- Autômato
func _jatos(delta: float, no_ar: bool, n: String, g: Transform3D) -> void:
	var m = f.get_parent()
	var turbo: float = float(f.get("turbo")) if f.get("turbo") != null else 0.0
	if solta > 0.0:
		solta -= delta
		calor = maxf(0.0, calor - delta * 0.55)
		espera -= delta
		if espera <= 0.0 and m and m.get("fx"):
			# válvula aberta: vapor pelos ombros e pelas costas
			espera = 0.07
			for s in [-1.0, 1.0]:
				var p: Vector3 = g * f.skeleton.get_bone_global_pose(f.skeleton.find_bone("clavicle_l" if s > 0.0 else "clavicle_r")).origin
				m.fx.dust(p, 1, 1.2, Color(0.95, 0.97, 1.0, 0.45))
	elif no_ar:
		calor += delta * (0.115 * turbo if turbo > 0.3 else -0.10) * (1.4 if _quente() else 0.8 if _frio() or _molhado() else 1.0)
		calor = maxf(calor, 0.0)
		if calor >= 1.0:
			solta = 2.3
			espera = 0.0
			_som("vapor", 1.0, -3.0)
			_som("dodge", 0.45, -2.0)
			if m and m.get("player") == f:
				m._msg("Esquentou: soltando vapor", 1.6)
	var arma: bool = n.ends_with("_sobe") and f.anim.current_animation_position < 0.30
	aberto = move_toward(aberto, 1.0 if no_ar else 0.0, delta * 4.0)
	bate = lerpf(bate, 0.0 if not no_ar or arma else (0.35 if solta > 0.0 else 0.60 + 1.0 * turbo + (0.5 if n.ends_with("_sobe") else 0.0)), 1.0 - exp(-9.0 * delta))
	mat.set_shader_parameter("forca", maxf(bate, 0.01))
	# quanto mais quente, mais para o laranja
	mat.set_shader_parameter("cor", _cor().lerp(Color(1.0, 0.45, 0.12), clampf(calor * 1.1 - 0.1, 0.0, 1.0)))
	var esc: float = g.basis.y.length()
	var o: int = f.skeleton.find_bone("spine_03")
	var c: Transform3D = g * f.skeleton.get_bone_global_pose(o)
	var b: Basis = c.basis.orthonormalized() * f.skeleton.get_bone_global_rest(o).basis.orthonormalized().inverse()
	var inc := b * Basis(Vector3.RIGHT, 0.32)
	canos.global_transform = Transform3D(inc.scaled(Vector3.ONE * esc * maxf(aberto, 0.01)), c.origin + b * Vector3(0, 0.0, -0.135) * esc)
	for i in 4:
		var tr: Transform3D
		if i < 2:
			var s := -1.0 if i == 0 else 1.0
			tr = Transform3D(inc * Basis.from_scale(Vector3(0.11, 0.62, 0.11)) * esc, canos.global_transform * Vector3(0.115 * s, -0.10, 0) - global_position)
		else:
			var sd := "l" if i == 2 else "r"
			var pe: Vector3 = g * f.skeleton.get_bone_global_pose(f.skeleton.find_bone("foot_" + sd)).origin
			var ca: Vector3 = g * f.skeleton.get_bone_global_pose(f.skeleton.find_bone("calf_" + sd)).origin
			var para := (pe - ca).normalized()
			var x := para.cross(b.z).normalized()
			tr = Transform3D(Basis(x * 0.10, -para * 0.55, x.cross(-para) * 0.10) * esc, pe + para * 0.075 * esc - global_position)
		mm.multimesh.set_instance_transform(i, tr)


# ------------------------------------------------------------- Astral
func _estrelas(delta: float, no_ar: bool, n: String, _g: Transform3D) -> void:
	aberto = move_toward(aberto, 1.0 if no_ar else 0.0, delta * 1.6)
	var centro: Vector3 = f._bone_at("pelvis") - global_position
	var vel := n == "p/ast_vel"
	var v: Vector3 = f.velocity if "velocity" in f else Vector3.ZERO
	var k := clampf(v.length() / 40.0, 0.0, 1.0)
	for i in 22:
		var h := fposmod(sin(i * 91.7) * 437.5, 1.0)
		var a := t * (0.5 + 0.5 * h) * (1.0 if i % 2 else -1.0) + i * 2.4
		var r := lerpf(0.50, 0.95, h)
		var p := Vector3(cos(a) * r, -0.22 - 0.28 * h + 0.10 * sin(t * 1.3 + i), sin(a) * r)
		p -= v.normalized() * k * (0.3 + 2.6 * h)       # correndo, elas ficam para trás em cauda
		var tam := (0.022 + 0.045 * fposmod(h * 7.0, 1.0)) * (0.55 + 0.45 * sin(t * 5.0 + i * 1.9)) * aberto
		mm.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(tam, 0.0001)), centro + p))
	# no turbo ele pula pedaços do caminho: some num ponto e já está adiante
	if vel and f.get("turbo") != null and f.turbo > 0.6 and no_ar:
		pisca += delta
		if pisca > 1.15:
			pisca = 0.0
			var m = f.get_parent()
			if m and m.get("fx"):
				m.fx.ghost(f, _cor(), 0.35)
				m.fx.ring_facing(f._bone_at("pelvis"), v.normalized(), _cor().lerp(Color.WHITE, 0.4), 2.4)
				_som("teleport", 1.35, -9.0)
			var q := PhysicsRayQueryParameters3D.create(f.global_position + Vector3(0, 1, 0), f.global_position + Vector3(0, 1, 0) + v.normalized() * 15.0)
			q.exclude = [f.get_rid()] if f is CollisionObject3D else []
			if f.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				f.global_position += v.normalized() * 11.0
				if m and m.get("world"):
					f.global_position.y = maxf(f.global_position.y, m.world.ground(f.global_position.x, f.global_position.z) + 0.5)


# ------------------------------------------------------------- Abissal
func _nado(delta: float, no_ar: bool, n: String, g: Transform3D) -> void:
	aberto = 1.0 if no_ar else 0.0
	var v: Vector3 = f.velocity if "velocity" in f else Vector3.ZERO
	var corre: bool = no_ar and v.length() > 7.0
	var molh := _molhado()
	for i in 4:
		var osso: String = ["hand_l", "hand_r", "foot_l", "foot_r"][i]
		var p: Vector3 = g * f.skeleton.get_bone_global_pose(f.skeleton.find_bone(osso)).origin
		# a fita sai de quina, como a beira de uma nadadeira
		var lado := (g.basis.orthonormalized() * Vector3(1, 0, 0)) * (1.0 if i % 2 == 0 else -1.0)
		var dir := lado if i < 2 else g.basis.orthonormalized().y
		var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		fitas[i].anda(Transform3D(Basis(x, dir.cross(x), dir), p), corre, -0.05, 0.13 if i < 2 else 0.09, delta * clampf(v.length() / 13.0, 1.0, 5.0))
	espera -= delta
	if corre and espera <= 0.0:
		espera = 0.10 if molh else 0.24
		var m = f.get_parent()
		if m and m.get("fx"):
			m.fx.gota_solta(f._bone_at("foot_l" if randf() < 0.5 else "hand_r"), v * 0.35, _cor().lerp(Color(0.7, 0.93, 1.0), 0.7))
	bate += delta * (1.0 if n == "p/abi_vel" else 0.55)
	if bate > 0.82 and corre:
		bate = 0.0
		_som("mergulho" if molh else "pano", 1.25, -17.0 if molh else -14.0)
