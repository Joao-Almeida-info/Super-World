extends RefCounted
# O capuz: casco fundo por cima da cabeça, sombra por dentro, e a gola que cai nos ombros. O cabelo se recolhe para dentro dele.
const C := Vector3(0.0, 1.705, -0.012)


# casco: u vai da beira do rosto até a nuca; v dá a volta por cima, de um lado ao outro do queixo
static func _ponto(u: float, v: float, folga: float) -> Vector3:
	var a := v * lerpf(2.62, PI, smoothstep(0.02, 0.22, u))      # aberto embaixo do queixo, fechado na nuca
	var fecha := sqrt(maxf(1.0 - pow(maxf(0.0, (u - 0.56) / 0.44), 2.0), 0.0))
	var rx := (0.142 + 0.016 * sin(PI * minf(u * 1.3, 1.0))) * lerpf(0.0, 1.0, fecha) + folga * minf(1.0, fecha * 4.0)
	var ry := (0.176 + 0.012 * sin(PI * u)) * lerpf(0.0, 1.0, fecha) + folga * minf(1.0, fecha * 4.0)
	var x := rx * sin(a)
	var y := C.y - 0.018 - 0.045 * u * u + ry * cos(a)
	# embaixo ele afina e encosta no pescoço
	if cos(a) < 0.0:
		ry += 0.035 * smoothstep(0.15, 0.6, u)      # a barra desce para dentro da gola
		x *= 1.0 - 0.34 * pow(-cos(a), 1.6)
		y = C.y - 0.018 - 0.045 * u * u + ry * cos(a) * 0.98
	var z := lerpf(0.128, -0.186, u) + folga * lerpf(0.2, -1.8, smoothstep(0.55, 0.9, u))
	# a beira avança em cima (faz sombra no rosto) e recua no queixo
	z += (1.0 - u) * (0.040 * cos(a) - 0.030 * maxf(0.0, -cos(a)))
	# bico leve no alto e pano que sobra atrás
	y += 0.014 * exp(-a * a * 5.0) * (1.0 - u) - 0.022 * smoothstep(0.72, 1.0, u)
	# dobras
	var d := 0.0045 * sin(a * 7.0 + u * 5.0) * smoothstep(0.06, 0.4, u) + 0.004 * sin(u * 15.0 + absf(a) * 2.0) * smoothstep(0.1, 0.5, u)
	return Vector3(x * (1.0 + d * 6.0), y + d, z)


static func _malha(folga: float, dentro: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nu := 14
	var nv := 30
	for i in nu:
		for j in nv:
			var q: Array = []
			var w: Array = []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				w.append(smoothstep(0.08, 0.50, float(i + k[0]) / nu) * (1.0 - smoothstep(0.66, 0.90, float(i + k[0]) / nu)) * (1.0 - smoothstep(0.50, 0.82, absf((float(j + k[1]) / nv) * 2.0 - 1.0))))      # a beira segura no rosto, a sobra de trás é solta
				q.append(_ponto(float(i + k[0]) / nu, (float(j + k[1]) / nv) * 2.0 - 1.0, folga))
			for k in ([0, 2, 1, 0, 3, 2] if dentro else [0, 1, 2, 0, 2, 3]):
				st.set_uv2(Vector2(w[k], 0))
				st.add_vertex(q[k])
	if not dentro:
		# barra dobrada na beira do rosto
		for j in nv:
			var q: Array = []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				q.append(_ponto(0.0, (float(j + k[1]) / nv) * 2.0 - 1.0, folga if k[0] == 1 else -0.006) + Vector3(0, 0, 0.006 if k[0] == 1 else 0.0))
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(q[k])
	st.index()
	st.generate_normals()
	return st.commit()


# gola larga, solta por cima dos ombros
static func _gola() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var nv := 40
	var P := [[0.086, 0.094, 1.590], [0.112, 0.112, 1.568], [0.140, 0.126, 1.536], [0.176, 0.140, 1.500], [0.208, 0.152, 1.462], [0.222, 0.160, 1.420]]
	for i in P.size() - 1:
		for j in nv:
			var q: Array = []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var r: Array = P[i + k[0]]
				var a: float = TAU * float(j + k[1]) / nv
				var fr: float = maxf(cos(a), 0.0)
				var dob: float = 1.0 + 0.035 * sin(a * 9.0) * (i + k[0]) / 5.0
				q.append(Vector3(sin(a) * r[0] * dob, r[2] - 0.030 * pow(fr, 6.0) * (i + k[0]) / 5.0 - 0.052 * pow(fr, 1.5) * (1.0 - (i + k[0]) / 5.0) + 0.006 * sin(a * 9.0), cos(a) * r[1] * dob - 0.012))
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_uv2(Vector2(pow(float(i + (1 if k in [1, 2] else 0)) / (P.size() - 1), 1.4), 0))
				st.add_vertex(q[k])
	st.index()
	st.generate_normals()
	return st.commit()


static func veste(f, cor: Color) -> void:
	var h: Node3D = f._holder("Head")
	var fora: MeshInstance3D = f._part(h, _malha(0.0, false), f._plain(cor))
	var m: ShaderMaterial = f._plain(cor.darkened(0.72))
	m.next_pass = null
	f._part(h, _malha(-0.006, true), m)
	fora.set_meta("capuz", true)
	var gola: MeshInstance3D = f._part(f._holder("spine_03"), _gola(), f._plain(cor.darkened(0.06)))
	f.capuz_m = [[fora.material_override, "Head"], [m, "Head"], [gola.material_override, "spine_03"]]
	for x in f.capuz_m:
		for y in [x[0], x[0].next_pass]:
			if y:
				y.set_shader_parameter("solto", 1.0 if x[1] == "Head" else 1.25)


# o cabelo entra no capuz: o que sobraria para fora é trazido para dentro do casco
static func recolhe(f) -> void:
	for g in f.skeleton.find_children("*", "MeshInstance3D", true, false):
		var mt: Material = g.material_override if g.material_override else (g.get_active_material(0) if g.mesh and g.mesh.get_surface_count() > 0 else null)
		if not (mt is ShaderMaterial and mt.shader and "cabelo" in mt.shader.resource_path or mt is ShaderMaterial and mt.shader == f.S_HAIR):
			continue
		mt.set_shader_parameter("capuz", 1.0)
		if g.mesh == null or g.mesh.has_meta("recolhido"):
			continue
		var novo := ArrayMesh.new()
		novo.set_meta("recolhido", true)
		for s in g.mesh.get_surface_count():
			var a: Array = g.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var p := v[i]
				if p.y < 1.60:
					# comprido: some para dentro da gola
					var k := Vector2(p.x, p.z + 0.02)
					var lim := 0.062
					if k.length() > lim:
						k = k.normalized() * lim
					p = Vector3(k.x, maxf(p.y, 1.50), k.y - 0.02)
				var raio := Vector3(0.112, 0.138 if p.y < C.y else 0.124, 0.118)
				var q := (p - C) / raio
				var l := q.length()
				if l > 1.0:
					p = C + q / l * (1.0 + 0.05 * minf(l - 1.0, 1.0)) * raio
				if p.z < -0.02 and p.y > 1.70:
					# atrás e no alto o pano desce: o cabelo desce junto
					p.y = minf(p.y, 1.835 + (p.z + 0.02) * 0.62)
				v[i] = p
			a[Mesh.ARRAY_VERTEX] = v
			novo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, g.mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM_BASE | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS))
			var sm: Material = g.mesh.surface_get_material(s)
			if sm:
				novo.surface_set_material(s, sm)
		g.mesh = novo
	# a sombra do capuz corta o rosto na diagonal
	for g in f.skeleton.find_children("*", "MeshInstance3D", true, false):
		for i in (g.mesh.get_surface_count() if g.mesh else 0):
			var m: Material = g.get_active_material(i)
			if m is ShaderMaterial and m.shader and (m.shader.resource_path.ends_with("anime_pele.gdshader") or m.shader.resource_path.ends_with("/barba.gdshader")):
				m.set_shader_parameter("capuz", 1.0)
