extends MeshInstance3D
# Cauda com corpo: uma corrente de pontos com mola, que balança, encosta no chão e nas pernas
# e empurra a capa. A malha é um tubo desenhado pelo shader em volta desses pontos.
const SHADER = preload("res://shaders/cauda.gdshader")
const LINE = preload("res://shaders/cauda_traco.gdshader")
const N := 10

var f
var bone := -1
var rest := PackedVector3Array()    # no espaço do quadril
var rad := PackedFloat32Array()
var q := PackedVector3Array()
var old := PackedVector3Array()
var seg := PackedFloat32Array()
var fresh := true
var dt := 0.0167
var phase := randf() * 9.0
var corrente := 0.0          # 0 parada, 1 fita no vento
var leva := Vector3.ZERO     # rumo do ar, com atraso
var mat := ShaderMaterial.new()
var line := ShaderMaterial.new()


# pts/rs: curva e raios no espaço do modelo; spikes: [posição de 0 a 1, tamanho]
func setup(fighter, pts: Array, rs: Array, color: Color, spikes: Array = [], spike_color := Color.WHITE) -> void:
	f = fighter
	bone = f.skeleton.find_bone("pelvis")
	var inv: Transform3D = f.skeleton.get_bone_global_rest(bone).affine_inverse()
	var c := Curve3D.new()
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		c.add_point(pts[i], (a - b) / 6.0, (b - a) / 6.0)
	var last := Vector3.ZERO
	for i in N:
		var t := float(i) / (N - 1)
		var p := c.sample_baked(t * c.get_baked_length(), true)
		rest.append(inv * p)
		var u := t * (rs.size() - 1)
		var j := mini(int(u), rs.size() - 2)
		rad.append(lerpf(rs[j], rs[j + 1], smoothstep(0.0, 1.0, u - j)))
		seg.append(p.distance_to(last) if i > 0 else 0.0)
		last = p
	q.resize(N)
	old.resize(N)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 48
	var sides := 10
	for r in rings + 1:
		var t := float(r) / rings
		var u := t * (N - 1)
		var j := mini(int(u), N - 2)
		var rr := lerpf(rad[j], rad[j + 1], u - j)
		for k in sides + 1:
			var a := TAU * k / sides
			# pelo deitado para a ponta: cada tufo engrossa e solta, desencontrado do vizinho
			var tufo := fposmod(t * 17.0 + (k % sides) * 0.37, 1.0)
			if spikes.is_empty():
				rr = lerpf(rad[j], rad[j + 1], u - j) * (0.88 + 0.24 * tufo * tufo)
			st.set_uv(Vector2(t, float(k) / sides))
			st.set_color(Color(0, 0, 0))
			st.set_normal(Vector3(cos(a), sin(a), 0))
			st.add_vertex(Vector3(cos(a) * rr, sin(a) * rr, 0))
	for r in rings:
		for k in sides:
			var o := r * (sides + 1) + k
			for v in [o, o + 1, o + sides + 1, o + 1, o + sides + 2, o + sides + 1]:
				st.add_index(v)
	var base := (rings + 1) * (sides + 1)
	for s in spikes:
		var t: float = s[0]
		var u := t * (N - 1)
		var j := mini(int(u), N - 2)
		var rr := lerpf(rad[j], rad[j + 1], u - j) * 0.8
		for k in 5:
			var a := TAU * k / 5.0
			st.set_uv(Vector2(t + cos(a) * 0.03, 0))
			st.set_color(Color(1, 0, 0))
			st.set_normal(Vector3(sin(a), 0.3, 0).normalized())
			st.add_vertex(Vector3(sin(a) * s[1] * 0.25, rr, 0))
		st.set_uv(Vector2(minf(t + 0.05, 1.0), 0))
		st.set_color(Color(1, 0, 0))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(0, rr + s[1], 0))
		for k in 5:
			st.add_index(base + k)
			st.add_index(base + (k + 1) % 5)
			st.add_index(base + 5)
		base += 6
	mesh = st.commit()
	mat.shader = SHADER
	line.shader = LINE
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("spike", spike_color)
	mat.next_pass = line
	material_override = mat
	custom_aabb = AABB(Vector3(-2.5, -1.5, -2.5), Vector3(5, 5, 5))


func radius(i: int) -> float:
	return rad[i]


# legs: cápsulas das pernas; ground: Callable(ponto) -> altura do chão em volta do lutador
func step(delta: float, legs: Array, air: Vector3, push: Vector3, gn: Vector3, floor_y: float) -> void:
	var basis_f: Basis = f.global_transform.basis
	var xf: Transform3D = Transform3D(basis_f, Vector3.ZERO) * f.model.transform * f.skeleton.transform * f.skeleton.get_bone_global_pose(bone)
	var sc: float = f.model.scale.x
	# correnteza: parado ela tem forma própria; quanto mais rápido, mais vira fita no vento
	var ar := air.length()
	corrente = lerpf(corrente, smoothstep(2.4, 6.0, ar) if floor_y < -5.0 else 0.92 * smoothstep(1.3, 3.6, ar), 1.0 - exp(-5.0 * delta))
	var rumo := air / ar if ar > 0.05 else Vector3.ZERO
	# o rumo chega atrasado: na curva a ponta ainda vai para onde ele estava indo
	leva = leva.lerp(rumo, 1.0 - exp(-7.0 * delta))
	phase += minf(delta, 0.05) * (1.5 + ar * 0.5 + 4.5 * corrente)
	var was := dt
	dt = clampf(delta, 0.004, 0.03)
	var side: Vector3 = basis_f.x
	var trav := leva.cross(side).normalized() if leva.length() > 0.2 and absf(leva.normalized().dot(side)) < 0.95 else Vector3.UP
	var lado := trav.cross(leva).normalized() if leva.length() > 0.2 else side
	var tronco: Vector3 = (xf * rest[1] - xf * rest[0]).normalized()
	var fio: Vector3 = xf * rest[1]
	for i in N:
		var t := float(i) / (N - 1)
		var home: Vector3 = xf * rest[i]
		if i < 2 or fresh:
			q[i] = home
			old[i] = home
			continue
		# balanço vivo: uma onda que desce da base à ponta
		home += side * sin(phase - t * 2.6) * 0.13 * t * t + Vector3.UP * cos(phase * 0.8 - t * 2.0) * 0.05 * t
		if corrente > 0.01:
			# sai na direção do quadril e dobra até seguir o ar; a onda nasce na base e chicoteia na ponta
			var dir := tronco.lerp(leva, smoothstep(0.05, 0.45, t)).normalized()
			fio += dir * seg[i] * sc
			var onda := (lado * sin(phase - t * 6.4) * 0.30 + trav * sin(phase * 0.71 - t * 5.2 + 1.3) * 0.26 + trav * sin(phase * 1.9 - t * 9.0) * 0.07) * t * (0.35 + 0.65 * t)
			home = home.lerp(fio + onda * sc, corrente)
		var v := (q[i] - old[i]) / was
		# no chão ela é solta: o quadril sobe e desce, a ponta chega depois e chicoteia
		var stiffness := lerpf(150.0, 46.0, t) * (1.0 + (4.0 if floor_y < -5.0 else 1.2) * corrente * t)
		var acc := (home - q[i]) * stiffness - v * lerpf(16.0, 9.0, t) + air * 1.1 * t + push * 1.6 * t
		old[i] = q[i]
		q[i] += (v + acc * dt).limit_length(9.0 + 9.0 * corrente) * dt
	fresh = false
	for it in 2:
		for i in range(2, N):
			var d := q[i] - q[i - 1]
			var l := d.length()
			if l > 0.0001:
				q[i] = q[i - 1] + d * (seg[i] * sc / l)
	for i in range(2, N):
		var r := rad[i] * sc
		for c in legs:
			var a: Vector3 = c[0]
			var ab: Vector3 = c[1] - a
			var s := clampf((q[i] - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var o := q[i] - (a + ab * s)
			var ol := o.length()
			if ol < c[2] * 0.85 + r and ol > 0.0001:
				q[i] = a + ab * s + o * ((c[2] * 0.85 + r) / ol)
		if floor_y > -5.0:
			var gy := -(gn.x * q[i].x + gn.z * q[i].z) / maxf(gn.y, 0.3) + r + 0.01
			if q[i].y < gy:
				q[i].y = gy
				old[i] = old[i].lerp(q[i], 0.5)
	var inv := basis_f.inverse()
	var out := PackedVector3Array()
	out.resize(12)
	for i in N:
		out[i] = inv * q[i]
	for m in [mat, line]:
		m.set_shader_parameter("pts", out)
		m.set_shader_parameter("size", sc)


# para a capa: pedaços da cauda como cápsulas
func caps(sc: float) -> Array:
	var r: Array = []
	for i in range(1, 7):
		r.append([q[i], q[i + 1], rad[i] * sc + 0.035, true])
	return r
