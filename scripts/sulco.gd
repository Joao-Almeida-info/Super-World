extends Node3D
# O PÉ QUE ARRASTA. Quem segura um golpe pesado, freia ou é empurrado sem sair do chão deixa dois sulcos: o capim deita e a terra aparece.
# Cada lutador tem no máximo um risco aberto; os velhos somem sozinhos. Uma malha por risco, refeita só quando ele anda um palmo.
const PASSO := 0.12
const MAX := 26
const VIVE := 9.0
var main
var abertos := {}              # lutador -> {pts, no, malha}
var velhos: Array = []         # [no, tempo, material]
static var base: StandardMaterial3D


func _mat() -> StandardMaterial3D:
	if base == null:
		base = StandardMaterial3D.new()
		base.vertex_color_use_as_albedo = true
		base.vertex_color_is_srgb = true
		base.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		base.roughness = 1.0
		base.metallic_specular = 0.0
		base.cull_mode = BaseMaterial3D.CULL_DISABLED
		base.render_priority = 1
	return base.duplicate()


# chamado a cada quadro por quem está no chão. forca: a velocidade com que o corpo escorrega
func pisa(f: Node3D, v: Vector3) -> void:
	v.y = 0.0
	var a = abertos.get(f)
	if v.length() < 2.4 or not f.grounded or f.get("flying") == true or main.agua.swim:
		if a:
			_fecha(f)
		return
	if a == null:
		if abertos.size() + velhos.size() > 9:
			velhos[0][1] = VIVE
		var no := MeshInstance3D.new()
		no.material_override = _mat()
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
		a = {"pts": [], "no": no}
		abertos[f] = a
		main.fx.sound("passo_neve" if main.world.frio > 0.5 else "pisada", 0.7, 2.0)
	var pts: Array = a["pts"]
	var p: Vector3 = f.global_position
	if not pts.is_empty() and (pts[-1][0] as Vector3).distance_to(p) < PASSO:
		return
	pts.append([p, v.normalized(), v.length()])
	if pts.size() > MAX:
		_fecha(f)
		return
	if pts.size() > 1:
		_malha(a)
	# o que sai de baixo da sola
	if pts.size() % 2 == 0:
		main.fx.dust(p + v.normalized() * 0.25, 2, 0.5)
	if pts.size() % 3 == 1:
		main.fx.lascas(p + v.normalized() * 0.2, 2, _cor_solta())


func _cor_solta() -> Color:
	if main.dentro != null and main.dentro.on:
		return Color(0.06, 0.05, 0.06)
	return Color(0.88, 0.94, 1.0) if main.world.frio > 0.5 else Color(0.34, 0.50, 0.16) if main.masmorra == null and main.world.planet == 0 else Color(0.45, 0.38, 0.32)


func _malha(a: Dictionary) -> void:
	var pts: Array = a["pts"]
	var c := Color(0.62, 0.72, 0.86) if main.world.frio > 0.5 else Color(0.10, 0.09, 0.10) if main.masmorra != null else Color(0.43, 0.31, 0.19)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w = main.world
	for pe in [-0.15, 0.17]:
		var antes := []
		for i in pts.size():
			var p: Vector3 = pts[i][0]
			var d: Vector3 = pts[i][1]
			var l := Vector3(-d.z, 0, d.x)
			# começa e termina em ponta; onde escorregou mais forte, mais largo
			var u := float(i) / (pts.size() - 1)
			var g := (0.05 + 0.045 * clampf(pts[i][2] / 9.0, 0.0, 1.0)) * smoothstep(0.0, 0.18, u) * (0.45 + 0.55 * smoothstep(1.0, 0.86, u))
			var m: Vector3 = p + l * (pe + 0.012 * sin(i * 1.7 + pe * 20.0)) + d * (0.14 if pe > 0.0 else -0.10)
			var agora := []
			for k in [-1.9, -1.0, 1.0, 1.9]:
				var q: Vector3 = m + l * g * k
				q.y = w.ground(q.x, q.z) + (0.022 if absf(k) < 1.5 else 0.030)
				agora.append(q)
			if i > 0:
				for k in 3:
					for t in [[antes[k], 0, k], [antes[k + 1], 0, k + 1], [agora[k + 1], 1, k + 1], [antes[k], 0, k], [agora[k + 1], 1, k + 1], [agora[k], 1, k]]:
						st.set_color(Color(c.r, c.g, c.b, 0.0 if t[2] in [0, 3] else 0.92))
						st.set_normal(Vector3.UP)
						st.add_vertex(t[0])
			antes = agora
	a["no"].mesh = st.commit()


func _fecha(f) -> void:
	var a: Dictionary = abertos[f]
	abertos.erase(f)
	if a["pts"].size() < 3:
		a["no"].queue_free()
	else:
		velhos.append([a["no"], 0.0, a["no"].material_override])


func _process(delta: float) -> void:
	for f in abertos.keys():
		if not is_instance_valid(f):
			abertos[f]["no"].queue_free()
			abertos.erase(f)
	for v in velhos:
		v[1] += delta
		if v[1] > VIVE - 2.0:
			v[2].albedo_color.a = clampf((VIVE - v[1]) / 2.0, 0.0, 1.0)
		if v[1] >= VIVE:
			v[0].queue_free()
	velhos = velhos.filter(func(v): return v[1] < VIVE)
