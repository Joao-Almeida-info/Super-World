extends MeshInstance3D
# Pano solto de verdade: pontos com peso, presos no corpo, que batem nas pernas e no tronco.
# A conta é feita em volta do lutador (sem depender da posição no mundo) e desenhada pelo shader.
const SHADER = preload("res://shaders/pano.gdshader")
static var grids := {}

var f                       # lutador
var bone := -1
var rest_inv := Transform3D.IDENTITY
var gw := 2
var gh := 2
var ring := false
var rest := PackedVector3Array()   # posição de descanso, no espaço do osso
var q := PackedVector3Array()
var old := PackedVector3Array()
var len_v := PackedFloat32Array()
var len_h := PackedFloat32Array()
var stiff := 0.05
var light := 1.0            # 1 = tecido leve, voa mais
var legs := true
var chest := false
var plane := 1.0            # capa: nunca passa deste plano atrás das costas
var shrink := 0.55          # quanto pode franzir de lado
var fix := 1               # fileiras presas
var pad := 0.0             # folga a mais por cima da calça e da saia
var fresh := true
var mat := ShaderMaterial.new()


# rows[j][i]: grade de pontos no espaço do modelo em repouso; a linha 0 fica presa
func setup(fighter, bone_name: String, rows: Array, closed: bool, color: Color, trim: Color, slit := 0.0) -> void:
	f = fighter
	bone = f.skeleton.find_bone(bone_name)
	gh = rows.size()
	gw = rows[0].size()
	ring = closed
	var inv: Transform3D = f.skeleton.get_bone_global_rest(bone).affine_inverse()
	rest_inv = inv
	for j in gh:
		for i in gw:
			rest.append(inv * rows[j][i])
			len_v.append(rows[j][i].distance_to(rows[j - 1][i]) if j > 0 else 0.0)
			len_h.append(rows[j][i].distance_to(rows[j][(i + 1) % gw]))
	q.resize(rest.size())
	old.resize(rest.size())
	mat.shader = SHADER
	mat.set_shader_parameter("gw", gw)
	mat.set_shader_parameter("gh", gh)
	mat.set_shader_parameter("ring", ring)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("trim", trim)
	mat.set_shader_parameter("slit", slit)
	material_override = mat
	mesh = _grid(gw * (4 if gw > 2 else 3), gh * 3)
	custom_aabb = AABB(Vector3(-2, -1.5, -2), Vector3(4, 4.5, 4))


static func _grid(nx: int, ny: int) -> ArrayMesh:
	var k := Vector2i(nx, ny)
	if grids.has(k):
		return grids[k]
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for y in ny + 1:
		for x in nx + 1:
			u.append(Vector2(float(x) / nx, float(y) / ny))
			v.append(Vector3(x, y, 0) * 0.01)
			n.append(Vector3.BACK)
			if x < nx and y < ny:
				var a := y * (nx + 1) + x
				idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	grids[k] = m
	return m


# caps: cápsulas do corpo [a, b, raio] em volta do lutador; pull: direção do pano, no mundo
func step(delta: float, caps: Array, pull: Vector3, wind: float, floor_y: float) -> void:
	var dt := clampf(delta, 0.004, 0.033)
	var basis_f: Basis = f.global_transform.basis
	var xf: Transform3D = Transform3D(basis_f, Vector3.ZERO) * f.model.transform * f.skeleton.transform * f.skeleton.get_bone_global_pose(bone)
	var acc := pull * (9.0 + 9.0 * light) * dt * dt
	var t := Time.get_ticks_msec() * 0.001
	var damp := pow(0.12, dt * (1.0 + wind))
	var total := q.size()
	for k in total:
		var home: Vector3 = xf * rest[k]
		if k < gw * fix or fresh:
			q[k] = home
			old[k] = home
			continue
		var j := k / gw
		var p := q[k]
		var v := (p - old[k]) * damp
		var fl := sin(t * (7.0 + 5.0 * wind) - j * 1.1 + (k % gw) * 0.9) * wind * 0.55 * light
		old[k] = p
		p += v.limit_length(0.2) + acc + basis_f.x * fl * dt * dt * 9.0 + Vector3(0, 1, 0) * fl * dt * dt * 5.0
		# memória da costura: volta devagar ao formato, mais perto da cintura
		q[k] = p.lerp(home, stiff / float(j))
	fresh = false
	for it in 2:
		for k in range(gw * fix, total):
			var up := q[k - gw]
			var d := q[k] - up
			var l := d.length()
			if l > 0.0001:
				q[k] = up + d * (len_v[k] / l)
			var i := k % gw
			if ring or i < gw - 1:
				var b := k + 1 if i < gw - 1 else k - gw + 1
				var e := q[b] - q[k]
				var el := e.length()
				var want := clampf(el, len_h[k] * shrink, len_h[k] * 1.12)
				if el > 0.0001 and want != el:
					var c := e * ((el - want) / el * 0.5)
					q[k] += c
					q[b] -= c
	var back_xf := xf * rest_inv
	var back_inv := back_xf.affine_inverse()
	for k in range(gw * fix, total):
		var p := q[k]
		for c in caps:
			var a: Vector3 = c[0]
			var ab: Vector3 = c[1] - a
			var s := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var o := p - (a + ab * s)
			var ol := o.length()
			var rr: float = c[2] + pad * minf(1.0, float(k / gw) * 0.4)
			if ol < rr and ol > 0.0001:
				p = a + ab * s + o * (rr / ol)
		if plane < 0.0:
			# no espaço das costas: sempre atrás, nunca por cima do ombro
			var lc := back_inv * p
			var row := k / gw
			var lim := plane - 0.012 * row
			if lc.z > lim:
				lc.z = lim
			var roof: float = 1.47 - 0.055 * row
			if lc.y > roof:
				lc.y = roof
			p = back_xf * lc
		if p.y < floor_y:
			p.y = floor_y
		q[k] = p
	send(basis_f)


func send(basis_f: Basis) -> void:
	var inv := basis_f.inverse()
	var out := PackedVector3Array()
	out.resize(64)
	for k in q.size():
		out[k] = inv * q[k]
	mat.set_shader_parameter("pts", out)
