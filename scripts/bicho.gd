extends Node3D
# Bicho feito de bolinhas: o caramelo e as galinhas. Pernas e rabo mexem por conta própria.
const S_LINE = preload("res://shaders/traco_solto.gdshader")
var kind := "cao"
var body := Node3D.new()
var head := Node3D.new()
var tail := Node3D.new()
var legs: Array = []
var ears: Array = []
var helmet: MeshInstance3D
var t := randf() * 9.0
var pace := 0.0        # 0 parado, 1 correndo
var pose := ""         # senta, cava, nada (voando), late
var wag := 0.4
var hop := 0.0


func _mat(c: Color) -> Color:
	return c


# junta as bolinhas de cada parte numa malha só: um bicho inteiro custa poucos desenhos
var parts := {}

func _put(p: Node3D, at: Vector3, r: Vector3, c: Color, roll := 0.0) -> void:
	if not parts.has(p):
		var n := SurfaceTool.new()
		n.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts[p] = n
	var st: SurfaceTool = parts[p]
	var b := Basis(Vector3.BACK, roll)
	st.set_color(c)
	for j in 6:
		for i in 10:
			var q: Array = []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u: float = TAU * (i + k[0]) / 10.0
				var v: float = PI * (j + k[1]) / 6.0
				q.append(Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u)))
			for t in ([0, 2, 1, 0, 3, 2] if j > 0 and j < 5 else ([0, 3, 2] if j == 0 else [0, 2, 1])):
				st.set_normal(b * (q[t] / r).normalized())
				st.add_vertex(at + b * (q[t] * r))


static var skin: ShaderMaterial
static var bare: ShaderMaterial      # sem contorno, para os pequenos
static var meshes := {}

func _bake(id: String) -> void:
	if skin == null:
		skin = ShaderMaterial.new()
		skin.shader = preload("res://shaders/bicho.gdshader")
		var l := ShaderMaterial.new()
		l.shader = S_LINE
		skin.next_pass = l
		bare = ShaderMaterial.new()
		bare.shader = skin.shader
	var n := 0
	for p in parts:
		var k := id + str(n)
		n += 1
		if not meshes.has(k):
			(parts[p] as SurfaceTool).index()
			meshes[k] = (parts[p] as SurfaceTool).commit()
		var mi := MeshInstance3D.new()
		mi.mesh = meshes[k]
		mi.material_override = skin if kind == "cao" else bare
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kind != "cao" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		(p as Node3D).add_child(mi)
	parts.clear()


func _leg(at: Vector3, len_: float, w: float, m: Color, foot: Color) -> void:
	var l := Node3D.new()
	l.position = at
	body.add_child(l)
	_put(l, Vector3(0, -len_ * 0.45, 0), Vector3(w, len_ * 0.56, w), m)
	_put(l, Vector3(0, -len_ * 0.94, -w * 0.5), Vector3(w * 1.05, w * 0.7, w * 1.6), foot)
	legs.append(l)


# frente do bicho = -Z
func build(k: String, tint := Color(0.86, 0.56, 0.26)) -> void:
	kind = k
	add_child(body)
	body.add_child(tail)
	body.add_child(head)
	var dark := _mat(Color(0.10, 0.08, 0.09))
	if k == "cao":
		var fur := _mat(tint)
		var pale := _mat(tint.lerp(Color(1.0, 0.93, 0.80), 0.62))
		body.position.y = 0.36
		_put(body, Vector3(0, 0.02, 0.02), Vector3(0.115, 0.115, 0.25), fur)
		_put(body, Vector3(0, 0.02, -0.15), Vector3(0.12, 0.135, 0.13), fur)
		_put(body, Vector3(0, -0.035, -0.17), Vector3(0.085, 0.10, 0.11), pale)
		_put(body, Vector3(0, 0.12, -0.25), Vector3(0.07, 0.12, 0.08), fur)
		head.position = Vector3(0, 0.235, -0.31)
		_put(head, Vector3.ZERO, Vector3(0.098, 0.092, 0.10), fur)
		_put(head, Vector3(0, -0.028, -0.105), Vector3(0.052, 0.045, 0.085), pale)
		_put(head, Vector3(0, -0.006, -0.188), Vector3(0.022, 0.017, 0.016), dark)
		for x in [-1.0, 1.0]:
			_put(head, Vector3(0.043 * x, 0.022, -0.083), Vector3(0.015, 0.019, 0.012), dark)
			var e := Node3D.new()
			e.position = Vector3(0.072 * x, 0.075, 0.0)
			head.add_child(e)
			_put(e, Vector3(0.022 * x, -0.02, -0.012), Vector3(0.036, 0.066, 0.018), _mat(tint.darkened(0.28)), 0.55 * x)
			ears.append(e)
			for z in [-0.17, 0.19]:
				_leg(Vector3(0.068 * x, -0.03, z), 0.33, 0.034, fur, pale)
		tail.position = Vector3(0, 0.07, 0.25)
		for i in 8:
			# rabo enrolado para cima, como todo caramelo
			var q := i / 7.0
			var an := q * 3.6
			_put(tail, Vector3(0, 0.02 + sin(an * 0.62) * 0.115, 0.02 + (1.0 - cos(an * 0.62)) * 0.052 - q * 0.03), Vector3.ONE * (0.036 - 0.013 * q), fur if i < 7 else pale)
		# capacete para o espaço
		helmet = MeshInstance3D.new()
		var hb := SphereMesh.new()
		hb.radius = 0.19
		hb.height = 0.37
		hb.radial_segments = 16
		hb.rings = 8
		helmet.mesh = hb
		helmet.position = Vector3(0, 0.0, -0.05)
		head.add_child(helmet)
		var g := StandardMaterial3D.new()
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.albedo_color = Color(0.7, 0.92, 1.0, 0.28)
		g.roughness = 0.1
		helmet.material_override = g
		helmet.visible = false
	else:
		var fe := _mat(tint)
		var red := _mat(Color(0.88, 0.16, 0.14))
		var beak := _mat(Color(0.98, 0.70, 0.20))
		body.position.y = 0.20
		_put(body, Vector3(0, 0.02, 0.0), Vector3(0.105, 0.105, 0.14), fe)
		_put(body, Vector3(0, 0.10, 0.12), Vector3(0.045, 0.10, 0.06), fe)
		for x in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(0.095 * x, 0.05, -0.02)
			body.add_child(w)
			_put(w, Vector3(0.012 * x, -0.02, 0.03), Vector3(0.022, 0.062, 0.095), _mat(tint.darkened(0.12)))
			ears.append(w)
			_leg(Vector3(0.045 * x, -0.06, 0.0), 0.15, 0.012, beak, beak)
		head.position = Vector3(0, 0.15, -0.11)
		_put(head, Vector3(0, -0.02, 0.01), Vector3(0.042, 0.075, 0.045), fe)
		_put(head, Vector3(0, 0.045, 0), Vector3(0.046, 0.044, 0.048), fe)
		_put(head, Vector3(0, 0.040, -0.055), Vector3(0.014, 0.012, 0.028), beak)
		_put(head, Vector3(0, 0.092, 0.0), Vector3(0.010, 0.026, 0.034), red)
		_put(head, Vector3(0, 0.005, -0.045), Vector3(0.010, 0.020, 0.010), red)
		for x in [-1.0, 1.0]:
			_put(head, Vector3(0.036 * x, 0.052, -0.022), Vector3(0.008, 0.010, 0.008), dark)

	_bake(k + str(tint.to_rgba32()))


func animate(d: float) -> void:
	t += d
	hop = maxf(0.0, hop - d)
	if kind == "cao":
		var w := t * (6.0 + 11.0 * pace)
		var amp := 0.18 + 0.75 * pace if pace > 0.02 else 0.0
		for i in 4:
			var ph: float = [0.0, PI, PI, 0.0][i] if pace < 0.6 else [0.0, 2.8, 0.5, 3.3][i]
			var want := sin(w + ph) * amp
			if pose == "nada":
				want = sin(t * 13.0 + ph) * 0.85      # rema o ar com as patinhas
			elif pose == "senta":
				want = -0.25 if i % 2 == 0 else -1.35
			elif pose == "cava" and i % 2 == 0:
				want = -0.8 + sin(t * 22.0 + ph) * 0.6
			legs[i].rotation.x = lerpf(legs[i].rotation.x, want, 1.0 - exp(-18.0 * d))
		var tilt := {"senta": -0.62, "cava": 0.35, "nada": 0.12}.get(pose, 0.0) as float
		body.rotation.x = lerp_angle(body.rotation.x, tilt * -1.0 if pose == "senta" else -tilt, 1.0 - exp(-9.0 * d))
		body.position.y = lerpf(body.position.y, {"senta": 0.245, "cava": 0.31}.get(pose, 0.36) + absf(sin(w)) * 0.05 * pace + sin(minf(hop, 0.3) / 0.3 * PI) * 0.18, 1.0 - exp(-16.0 * d))
		tail.rotation.y = sin(t * lerpf(5.0, 19.0, wag)) * (0.25 + 0.6 * wag)
		head.rotation.x = lerpf(head.rotation.x, {"senta": -0.42, "cava": -0.5}.get(pose, 0.0) - (0.35 if hop > 0.0 else 0.0), 1.0 - exp(-10.0 * d))
		head.rotation.z = lerpf(head.rotation.z, 0.32 * sin(floorf(t * 0.35) * 2.4) if pose == "senta" else 0.0, 1.0 - exp(-7.0 * d))
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var up := (0.9 if pose == "nada" else 0.35 * pace * absf(sin(w)))
			ears[i].rotation = Vector3(up * 0.9, 0, s * (up * 1.1 + 0.05 * sin(t * 2.0)))
	else:
		var w := t * (8.0 + 16.0 * pace)
		for i in 2:
			legs[i].rotation.x = sin(w + PI * i) * (0.7 * minf(pace * 3.0, 1.0))
			ears[i].rotation.z = (-1.0 if i == 0 else 1.0) * (absf(sin(t * 26.0)) * 1.5 if pace > 0.6 else 0.0)
		# bica o chão; andando, a cabeça vai e volta
		var peck := maxf(0.0, sin(t * 2.1) - 0.55) * 2.2 if pose == "bica" else 0.0
		head.rotation.x = -peck * 1.1 * (0.75 + 0.25 * sin(t * 24.0))
		head.position.z = -0.11 + (sin(w * 2.0) * 0.02 if pace > 0.02 else 0.0)
		body.rotation.x = -peck * 0.35
