extends SceneTree
# Tira o lábio e a narina esculpidos do corpo: boca e nariz são desenhados pelo shader do rosto.
# Uso (uma vez): godot --headless --path . -s tools/rosto_liso.gd
func face_z(x: float, y: float) -> float:
	var ys := [1.565, 1.58, 1.60, 1.63, 1.66, 1.70, 1.74, 1.77, 1.79, 1.81]
	var zs := [0.058, 0.076, 0.087, 0.091, 0.092, 0.094, 0.0935, 0.085, 0.064, 0.025]
	var z: float = zs[0]
	for i in ys.size() - 1:
		if y >= ys[i]:
			z = lerpf(zs[i], zs[i + 1], smoothstep(0.0, 1.0, clampf((y - ys[i]) / (ys[i + 1] - ys[i]), 0.0, 1.0)))
	var k := 6.0 + maxf(0.0, 1.64 - y) * 90.0 + maxf(0.0, y - 1.75) * 60.0
	return z - k * x * x + 0.013 * exp(-pow(x / 0.0085, 2.0)) * exp(-pow((y - 1.655) / 0.013, 2.0))

func surf(x: float, y: float) -> float:
	var y0 := (y - 1.585) / 1.12 + 1.585
	var x0 := x / 1.13
	if y0 < 1.655:
		x0 /= 1.0 - clampf((1.655 - y0) * 1.7, 0.0, 0.13)
	return (face_z(x0, y0) + 0.01) * 1.12 - 0.01

func _init():
	var root = load("res://models/body.scn").instantiate()
	var mi: MeshInstance3D = root.find_child("SuperHero_Male", true, false)
	var old: ArrayMesh = mi.mesh
	var A := old.surface_get_arrays(0)
	var n := 0
	for i in A[0].size():
		var v: Vector3 = A[0][i]
		if v.z < 0.05 or A[Mesh.ARRAY_TEX_UV2][i].y < 0.5 and v.y < 1.59:
			continue
		var w := smoothstep(0.041, 0.033, absf(v.x)) * smoothstep(1.596, 1.604, v.y) * smoothstep(1.700, 1.690, v.y)
		if w <= 0.0:
			continue
		n += 1
		var e := 0.0015
		var nn := Vector3(surf(v.x - e, v.y) - surf(v.x + e, v.y), surf(v.x, v.y - e) - surf(v.x, v.y + e), 2.0 * e).normalized()
		v.z = lerpf(v.z, surf(v.x, v.y), w)
		A[0][i] = v
		A[1][i] = A[1][i].lerp(nn, w).normalized()
	# joga fora as faces de dentro da boca antiga: ficaram viradas ou sem área
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var J := PackedInt32Array()
	for t in range(0, I.size(), 3):
		var a: Vector3 = A[0][I[t]]
		var b: Vector3 = A[0][I[t + 1]]
		var c: Vector3 = A[0][I[t + 2]]
		var mid := (a + b + c) / 3.0
		var g := (c - a).cross(b - a)
		if mid.z > 0.05 and absf(mid.x) < 0.036 and mid.y > 1.60 and mid.y < 1.69 and (g.z <= g.length() * 0.12 or g.length() < 1e-9):
			continue
		J.append_array([I[t], I[t + 1], I[t + 2]])
	print("faces tiradas ", (I.size() - J.size()) / 3)
	A[Mesh.ARRAY_INDEX] = J
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	m.resource_name = old.resource_name
	mi.mesh = m
	for c in root.find_children("*", "", true, false):
		c.owner = root
	var ps := PackedScene.new()
	ps.pack(root)
	print("vertices alisados ", n, " salvo ", ResourceSaver.save(ps, "res://models/body.scn", ResourceSaver.FLAG_COMPRESS))
	quit()
