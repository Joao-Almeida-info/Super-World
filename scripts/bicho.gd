extends Node3D
# Bicho feito de bolinhas: as galinhas. Pernas e cabeça mexem por conta própria.
const S_LINE = preload("res://shaders/traco_solto.gdshader")
var kind := "galinha"
var body := Node3D.new()
var head := Node3D.new()
var tail := Node3D.new()
var legs: Array = []
var ears: Array = []
var t := randf() * 9.0
var pace := 0.0        # 0 parado, 1 correndo
var pose := ""         # bica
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
		mi.material_override = bare
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var w := t * (8.0 + 16.0 * pace)
	for i in 2:
		legs[i].rotation.x = sin(w + PI * i) * (0.7 * minf(pace * 3.0, 1.0))
		ears[i].rotation.z = (-1.0 if i == 0 else 1.0) * (absf(sin(t * 26.0)) * 1.5 if pace > 0.6 else 0.0)
	# bica o chão; andando, a cabeça vai e volta
	var peck := maxf(0.0, sin(t * 2.1) - 0.55) * 2.2 if pose == "bica" else 0.0
	head.rotation.x = -peck * 1.1 * (0.75 + 0.25 * sin(t * 24.0))
	head.position.z = -0.11 + (sin(w * 2.0) * 0.02 if pace > 0.02 else 0.0)
	body.rotation.x = -peck * 0.35
