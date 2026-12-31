extends Node3D
# O PODER DE CADA ESPADA. Segurou o Pesado e soltou: cada uma faz uma coisa que só ela faz, e o golpe só machuca quando a coisa chega.
#   vento: redemoinho que prende e levanta      geada: o gelo corre pelo chão e fecha em volta
#   folha: ele já passou; as folhas é que cortam   maré: a onda sobe, dobra e leva
#   sino: o sino cai por cima; o segundo toque é que dói   bigorna: o chão levanta em blocos
#   brasa: o fogo corre e explode embaixo       nanquim: a página rasga
# `marca` é o pedaço pequeno do mesmo poder, no lugar onde um golpe forte entrou.
const Forja = preload("res://scripts/forja.gd")
const Pagina = preload("res://scripts/pagina.gd")
const PAPEL := Color(0.95, 0.90, 0.78)
static var malha := {}
var main
var pl
var foe
var l := "v"
var t := 0.0
var fim := 1.6
var cor := Color.WHITE
var mats: Array = []
var fez := {}
var bate := Callable()
var de := Vector3.ZERO
var ate := Vector3.ZERO
var rumo := Vector3.FORWARD
var peca: Node3D
var pag
var mini := false
var solto := false
var anda := Callable()


# ---------------------------------------------------------------- formas
static func _forma(n: String) -> ArrayMesh:
	if malha.has(n):
		return malha[n]
	var r: ArrayMesh
	match n:
		"gelo":
			r = Forja.cano([Vector3(0, -0.15, 0), Vector3(0.02, 0.25, 0.01), Vector3(-0.01, 0.62, 0.0), Vector3(0.03, 1.0, 0.02)], [0.13, 0.17, 0.11, 0.004], 5, true)
		"pedra":
			r = Forja.cano([Vector3(0, -0.35, 0), Vector3(0.03, 0.30, 0), Vector3(0.12, 0.72, 0.02), Vector3(0.34, 1.0, 0.04)], [[0.46, 0.26], [0.50, 0.24], [0.40, 0.17], [0.03, 0.12]], 5, true)
		"fogo":
			r = Forja.cano(range(9).map(func(i): return Vector3(0.10 * sin(i * 0.9), i / 8.0, 0.08 * cos(i * 1.1) - 0.08)), range(9).map(func(i): return 0.22 * pow(sin(PI * pow(lerpf(0.10, 1.0, i / 8.0), 0.65)), 0.9) + 0.003), 8)
		"folha":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var N := 6
			for i in N:
				for lado in [-1.0, 1.0]:
					var q := []
					for p in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
						var u: float = p[0] / float(N)
						var w: float = 0.17 * pow(sin(PI * pow(u, 0.8)), 0.9)
						q.append(Vector3(lado * w * p[1], u - 0.5, 0.05 * p[1] * w * 6.0 + 0.18 * u * u))
					for k in ([0, 1, 2, 0, 2, 3] if lado > 0.0 else [0, 2, 1, 0, 3, 2]):
						st.add_vertex(q[k])
			st.generate_normals()
			r = st.commit()
		"sino":
			# corpo de sino virado para baixo, oco, com beiço e alça
			var c := [[2.45, 0.05], [2.42, 0.34], [2.30, 0.62], [2.05, 0.78], [1.5, 0.88], [0.8, 0.98], [0.30, 1.14], [0.06, 1.30], [0.0, 1.30], [0.02, 1.20], [0.30, 1.05], [0.8, 0.90], [1.5, 0.80], [2.0, 0.70], [2.25, 0.05]]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ant := []
			for q in c:
				var an := []
				for j in 28:
					an.append(Vector3(cos(TAU * j / 28.0) * q[1], q[0], sin(TAU * j / 28.0) * q[1]))
				if not ant.is_empty():
					Forja._liga(st, an, ant)
				ant = an
			for y in [0.42, 0.52, 1.62, 1.70]:
				st.append_from(Forja.anel(Vector3(0, y, 0), 1.10 - (y - 0.30) * 0.19 if y < 1.0 else 0.875 - (y - 1.6) * 0.1, 0.028, Vector3.UP, 28), 0, Transform3D())
			st.append_from(Forja.anel(Vector3(0, 2.58, 0), 0.17, 0.05, Vector3.RIGHT, 14), 0, Transform3D())
			for k in 8:
				var a := TAU * k / 8.0
				st.append_from(Forja.cano([Vector3(cos(a) * 0.88, 1.52, sin(a) * 0.88), Vector3(cos(a) * 1.02, 0.60, sin(a) * 1.02)], [0.025, 0.025], 5), 0, Transform3D())
			st.generate_normals()
			r = st.commit()
		"aro":
			# uma onda de som: lente fina, mais grossa no meio
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ant := []
			for q in [[1.0, 0.0], [0.985, 0.022], [0.96, 0.0], [0.985, -0.022], [1.0, 0.0]]:
				var an := []
				for j in 48:
					an.append(Vector3(cos(TAU * j / 48.0) * q[0], q[1], sin(TAU * j / 48.0) * q[0]))
				if not ant.is_empty():
					Forja._liga(st, an, ant)
				ant = an
			st.generate_normals()
			r = st.commit()
		"onda":
			# o perfil sobe, engorda e dobra a ponta para a frente; nas pontas de lado ela morre
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var N := 96
			var pts := []
			var perfil := [Vector2(-1.5, 0.0), Vector2(-1.05, 0.22), Vector2(-0.62, 0.66), Vector2(-0.30, 1.20), Vector2(0.02, 1.68), Vector2(0.42, 1.94), Vector2(0.86, 1.92), Vector2(1.14, 1.66), Vector2(1.18, 1.38), Vector2(1.02, 1.22), Vector2(0.86, 1.34), Vector2(0.60, 1.50), Vector2(0.30, 1.30), Vector2(0.16, 0.85), Vector2(0.24, 0.35), Vector2(0.55, 0.0)]
			for i in N + 1:
				var u := float(i) / N
				var al := pow(sin(PI * lerpf(0.03, 0.97, u)), 0.36) * (1.0 + 0.05 * sin(u * 13.0))
				var li := []
				for j in perfil.size():
					var dobra := smoothstep(3.0, 8.0, j) * smoothstep(13.0, 9.0, j)
					var d: Vector2 = perfil[j]
					# a crista se abre em dedos
					var dedo := (0.5 + 0.5 * sin(u * 60.0 + sin(u * 9.0) * 3.0)) * dobra * 0.34
					var bico := pow(0.5 + 0.5 * sin(u * 60.0 + sin(u * 9.0) * 3.0), 3.0) * smoothstep(3.0, 5.0, j) * smoothstep(7.0, 5.0, j) * 0.26
					li.append([Vector3((u - 0.5) * 5.6, d.y * al - dedo * 0.55 + bico, -(d.x + dedo) * lerpf(0.55, 1.0, al)), Vector2(u, smoothstep(0.0, 9.0, j) * 0.98 if j <= 9 else lerpf(0.80, 0.0, (j - 9) / 6.0))])
				pts.append(li)
			for i in N:
				for j in perfil.size() - 1:
					for q in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
						st.set_uv(pts[q[0]][q[1]][1])
						st.add_vertex(pts[q[0]][q[1]][0])
			st.index()
			st.generate_normals()
			r = st.commit()
		"fita":
			# uma volta e meia subindo, colada num cone que abre para cima
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var N := 44
			var pts := []
			for i in N + 1:
				var u := float(i) / N
				var a := u * TAU * 1.5
				var y := u * 0.95
				var rr := 0.16 + 0.30 * pow(y, 1.3)
				var o := Vector3(cos(a) * rr, y, sin(a) * rr)
				var larg := 0.050 + 0.045 * u
				pts.append([o - Vector3(0, larg, 0), o + Vector3(cos(a) * larg * 0.5, larg, sin(a) * larg * 0.5), u])
			for i in N:
				for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
					st.set_uv(Vector2(pts[q[0]][2], q[1]))
					st.set_normal(Vector3.UP)
					st.add_vertex(pts[q[0]][q[1]])
			r = st.commit()
	malha[n] = r
	return r


const MODO := {"gelo": 0, "onda": 1, "fogo": 2, "pedra": 3, "sino": 4, "aro": 7, "folha": 5, "fita": 6}
func _mat(n: String, cresce: float, em_pe := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/tinta_viva.gdshader")
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("modo", MODO[n])
	m.set_shader_parameter("cresce", cresce)
	m.set_shader_parameter("em_pe", 1.0 if em_pe else 0.0)
	mats.append(m)
	return m


# lista: [Transform3D, hora de nascer]
func _muitos(n: String, lista: Array, cresce: float, em_pe := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _forma(n)
	mm.instance_count = lista.size()
	for i in lista.size():
		var tr: Transform3D = lista[i][0]
		if solto:
			tr.origin -= global_position      # as peças vêm em lugar de mundo; o nó fica perto delas para não ser cortado da tela
		mm.set_instance_transform(i, tr)
		mm.set_instance_custom_data(i, Color(lista[i][1], randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(n, cresce, em_pe)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -16.0, Vector3.ONE * 32.0)
	add_child(mi)
	return mi


func _chao(p: Vector3) -> Vector3:
	if main.masmorra != null or main.dentro != null or pl and pl.flying:
		return p
	return Vector3(p.x, main.world.ground(p.x, p.z), p.z)


static func _em(o: Vector3, dir: Vector3, s: Vector3, gira := 0.0) -> Transform3D:
	var y := dir.normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x * s.x, y * s.y, x.cross(y) * s.z) * Basis(Vector3.UP, gira), o)


# ---------------------------------------------------------------- começa
# golpe(forca) é chamado quando a coisa chega no outro
static func solta(pl_, foe_, letra: String, c: Color, golpe: Callable) -> Node3D:
	var p = new()
	p.pl = pl_
	p.main = pl_.get_parent()
	p.foe = foe_
	p.l = letra
	p.cor = c
	p.bate = golpe
	p.main.add_child(p)
	p.rumo = -pl_.global_transform.basis.z
	p.de = pl_.global_position
	p.ate = foe_.global_position if foe_ else p.de + p.rumo * 6.0
	p._monta(1.0)
	return p


static func marca(main_, onde: Vector3, frente: Vector3, letra: String, c: Color, tam := 1.0) -> Node3D:
	var p = new()
	p.main = main_
	p.pl = main_.player
	p.l = letra
	p.cor = c
	p.mini = true
	p.main.add_child(p)
	p.rumo = frente
	p.ate = onde
	p.de = onde
	p._pequena(tam)
	return p


func _monta(_k: float) -> void:
	var pobre: bool = main.gfx == 0
	match l:
		"v":
			fim = 1.75
			global_position = _chao(ate)
			var q := []
			for i in (7 if pobre else 12):
				var s := 2.3 + 1.1 * (i % 3)
				q.append([Transform3D(Basis(Vector3.UP, TAU * i / 12.0 * 5.0).scaled(Vector3(s, 4.6 + 0.4 * (i % 4), s)), Vector3(0, 0.05 * i, 0)), 0.012 * i])
			peca = _muitos("fita", q, 0.32)
			var fl := []
			for i in 26:
				fl.append([_em(Vector3(randf_range(0.5, 1.7), 0, 0).rotated(Vector3.UP, randf() * TAU) + Vector3(0, randf_range(0.2, 4.0), 0), Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)), Vector3.ONE * randf_range(0.14, 0.26)), randf() * 0.4])
			anda = func(_d): pass
			_muitos("folha", fl, 0.12, false)
			_som("gr_abre", 1.25, 0.0)
		"g":
			fim = 1.95
			global_position = ate
			solto = true
			var q := []
			var d := ate - de
			d.y = 0.0
			var pas := int(clampf(d.length() / 0.34, 5, 26))
			for i in range(2, pas):
				var u := float(i) / pas
				for j in 2:
					var p := _chao(de + d * u + d.normalized().cross(Vector3.UP) * randfn(0.0, 0.20 + 0.22 * u))
					var s := lerpf(0.30, 1.05, u) * randf_range(0.75, 1.25)
					q.append([_em(p, Vector3(randfn(0, 0.22), 1.0, randfn(0, 0.22)) + d.normalized() * 0.35, Vector3(s * 0.85, s, s * 0.85), randf() * TAU), 0.03 + u * 0.36])
			var c := _chao(ate)
			for i in 15:
				# fecham por cima dele, de fora para dentro
				var a := TAU * i / 15.0 + randf_range(-0.12, 0.12)
				var ro := randf_range(0.75, 1.15)
				var alt := randf_range(1.7, 3.0) if i % 2 else randf_range(1.0, 1.6)
				q.append([_em(c + Vector3(cos(a), 0, sin(a)) * ro, Vector3(-cos(a) * 0.42, 1.0, -sin(a) * 0.42), Vector3(1.5, alt, 1.5), randf() * TAU), 0.42 + randf() * 0.09])
			for i in 12:
				# e estouram para fora, como coroa
				var a := TAU * i / 12.0 + randf_range(-0.2, 0.2)
				q.append([_em(c + Vector3(cos(a), 0, sin(a)) * 0.95, Vector3(cos(a), randf_range(0.35, 1.0), sin(a)), Vector3(1.1, randf_range(0.9, 1.9), 1.1), randf() * TAU), 0.47 + randf() * 0.08])
			_muitos("gelo", q, 0.11)
			_som("gr_risco", 1.35, 0.0)
		"f":
			fim = 1.75
			global_position = ate + Vector3(0, 1.0, 0)
			var q := []
			for i in (34 if pobre else 72):
				var u := i / 72.0
				var a := u * TAU * 6.0
				var r := randf_range(0.8, 2.1)
				q.append([_em(Vector3(cos(a) * r, randf_range(-0.9, 1.5), sin(a) * r), Vector3(-sin(a), randf_range(-0.4, 0.4), cos(a)), Vector3.ONE * randf_range(0.26, 0.46), randf() * TAU), 0.04 + u * 0.55])
			peca = _muitos("folha", q, 0.14, false)
			_som("pano", 1.4, 0.0)
		"m":
			fim = 1.55
			var mi := MeshInstance3D.new()
			mi.mesh = _forma("onda")
			mi.material_override = _mat("onda", 0.34)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			peca = mi
			# o que a crista solta
			var go := []
			for i in (14 if pobre else 30):
				go.append([_em(Vector3(randf_range(-2.5, 2.5), randf_range(1.5, 2.5), randf_range(-1.4, 0.2)), Vector3(randfn(0, 0.5), 1.0, randfn(0, 0.5)), Vector3.ONE * randf_range(0.10, 0.28)), 0.25 + randf() * 0.5])
			var gm := _muitos("gelo", go, 0.10, false)
			remove_child(gm)
			mi.add_child(gm)
			var d := ate - de
			d.y = 0.0
			rumo = d.normalized() if d.length() > 0.3 else rumo
			global_position = _chao(de + rumo * 1.2)
			look_at(global_position + rumo, Vector3.UP)
			_som("gr_abre", 0.62, 2.0)
		"s":
			fim = 2.0
			global_position = _chao(ate)
			var mi := MeshInstance3D.new()
			mi.mesh = _forma("sino")
			mi.material_override = _mat("sino", 0.10, false)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position.y = 7.0
			add_child(mi)
			peca = mi
		"b":
			fim = 2.1
			global_position = ate
			solto = true
			var q := []
			var d := ate - de
			d.y = 0.0
			rumo = d.normalized() if d.length() > 0.3 else rumo
			var lado := rumo.cross(Vector3.UP)
			var comp := maxf(d.length(), 3.0)
			var pas := int(clampf(comp / 0.55, 4, 16))
			for i in range(2, pas + 1):
				var u := float(i) / pas
				for j in [-1.0, 0.0, 1.0]:
					if j != 0.0 and i % 2 == 0:
						continue
					var p := _chao(de + rumo * comp * u + lado * (j * (0.45 + 0.35 * u) + randfn(0.0, 0.10)))
					var s := lerpf(0.45, 1.25, u) * (0.7 if j != 0.0 else 1.0) * randf_range(0.85, 1.15)
					q.append([_em(p, Vector3.UP + rumo * randf_range(0.25, 0.60) + lado * j * 0.4, Vector3(s * 0.9, s * 1.15, s * 0.9), randf() * TAU), 0.02 + u * 0.34])
			var c := _chao(ate)
			# embaixo dele o chão vira: lajes grandes, cada uma para um lado, quebradas em bico
			for i in 14:
				var a := TAU * i / 7.0 + (0.45 if i >= 7 else 0.0) + randf_range(-0.15, 0.15)
				var g := i < 7
				var o := Vector3(cos(a), 0, sin(a))
				q.append([_em(c + o * (0.55 if g else 1.35), o * (0.50 if g else 0.95) + Vector3.UP, Vector3(1.5, randf_range(2.1, 3.1), 1.7) if g else Vector3(1.0, randf_range(1.0, 1.7), 1.1), a + randf_range(-0.4, 0.4)), 0.40 + 0.008 * i])
			_muitos("pedra", q, 0.12)
			main.fx.smash_ground(_chao(de + rumo * 1.3), 1.3)
			_som("pedrao", 0.7, 3.0)
			_treme(0.7, 70)
		"q":
			fim = 1.9
			global_position = ate
			solto = true
			var q := []
			var d := ate - de
			d.y = 0.0
			rumo = d.normalized() if d.length() > 0.3 else rumo
			var lado := rumo.cross(Vector3.UP)
			var pas := int(clampf(d.length() / 0.24, 8, 40))
			for i in range(3, pas):
				var u := float(i) / pas
				# serpenteia: dois caminhos que se cruzam e se encontram nele
				for j in [-1.0, 1.0]:
					var p := _chao(de + d * u + lado * j * sin(u * PI * 2.0) * 0.85)
					var s := lerpf(0.6, 1.25, u) * randf_range(0.7, 1.2)
					q.append([_em(p, Vector3.UP + rumo * 0.25, Vector3(s * 0.95, s * 1.15, s * 0.95), randf() * TAU), 0.02 + u * 0.36])
			var c := _chao(ate)
			for i in 18:
				var a := TAU * i / 18.0
				var ro := 0.22 + 0.75 * float(i % 3) / 2.0
				q.append([_em(c + Vector3(cos(a), 0, sin(a)) * ro, Vector3(cos(a) * 0.20, 1.0, sin(a) * 0.20), Vector3(1.9, 4.6 - 1.7 * (i % 3), 1.9) * randf_range(0.85, 1.15), a), 0.46 + 0.02 * (i % 3)])
			_muitos("fogo", q, 0.13)
			_som("kistart", 0.7, 0.0)
			_som("gr_abre", 0.9, -2.0)


func _pequena(k: float) -> void:
	fim = 0.95
	var chao := main.world.ground(ate.x, ate.z) as float if main.masmorra == null and main.dentro == null else ate.y - 1.1 * k
	var baixo: bool = ate.y - chao < 1.9 * k
	var pe := Vector3(ate.x, chao if baixo else ate.y - 1.0 * k, ate.z)
	global_position = ate
	solto = true
	var q := []
	match l:
		"v":
			for i in 5:
				q.append([Transform3D(Basis(Vector3.UP, i * 1.25).scaled(Vector3(2.2, 2.6, 2.2) * k), pe), 0.02 * i])
			_muitos("fita", q, 0.16)
		"g":
			for i in 9:
				var d := (Vector3(randfn(0, 1), randfn(0.2, 0.8), randfn(0, 1)).normalized() + rumo * 0.9).normalized()
				q.append([_em(ate - d * 0.10, d, Vector3(0.55, randf_range(0.6, 1.25), 0.55) * k, randf() * TAU), 0.004 * i])
			_muitos("gelo", q, 0.07)
		"f":
			for i in 18:
				var d := (Vector3(randfn(0, 1), randfn(0.2, 1.0), randfn(0, 1)) + rumo * 0.8).normalized()
				q.append([_em(d * randf_range(0.35, 1.25) * k, d, Vector3.ONE * randf_range(0.20, 0.36) * k, randf() * TAU), 0.0])
			solto = false
			peca = _muitos("folha", q, 0.16, false)
		"m":
			# a água abre em coroa
			for i in 11:
				var a := TAU * i / 11.0
				q.append([_em(pe + Vector3(cos(a), 0, sin(a)) * 0.35 * k, Vector3(cos(a) * 0.7, 1.0, sin(a) * 0.7), Vector3(0.9, randf_range(1.0, 1.9), 0.9) * k, randf() * TAU), 0.006 * i])
			var m := _muitos("fogo", q, 0.12)
			(m.material_override as ShaderMaterial).set_shader_parameter("modo", 0)
		"s":
			for i in 3:
				var b := Basis.looking_at(rumo + Vector3(0, 0.001, 0), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
				q.append([Transform3D(b * (0.8 + 0.55 * i) * k, ate + rumo * 0.18 * i), 0.07 * i])
			_muitos("aro", q, 0.20, false)
			_som("sino", 1.5, -5.0)
		"b":
			for i in 7:
				var a := TAU * i / 7.0 + 0.3
				q.append([_em(pe + Vector3(cos(a), 0, sin(a)) * 0.95 * k, Vector3(cos(a) * 0.9, 1.0, sin(a) * 0.9), Vector3(0.75, randf_range(0.7, 1.35), 0.75) * k, a), 0.008 * i])
			if baixo:
				_muitos("pedra", q, 0.09)
		"q":
			for i in 11:
				var d := (Vector3(randfn(0, 0.8), randf_range(0.5, 1.5), randfn(0, 0.8)) + rumo * 0.7).normalized()
				q.append([_em(ate - Vector3(0, 0.35 * k, 0), d, Vector3(1.0, randf_range(1.0, 2.0), 1.0) * k, randf() * TAU), 0.006 * i])
			_muitos("fogo", q, 0.10)
		"n":
			var olha: Vector3 = main.camera.global_position - ate
			var lado: Vector3 = main.camera.global_transform.basis.x
			var a := randf_range(0.4, 1.1) * (1.0 if randf() < 0.5 else -1.0)
			pag = Pagina.nova(main, ate + olha.normalized() * 0.45, lado * cos(a) + Vector3.UP * sin(a), olha, 1.5 * k, 0.40 * k, cor, 0.85, 0.05)


func _som(n: String, p: float, v: float) -> void:
	main.fx.sound(n, p, v)


func _treme(k: float, b: int) -> void:
	main.fx.shake(k)
	main.ajustes.buzz(b)


func _vez(n: String, quando: float) -> bool:
	if t >= quando and not fez.has(n):
		fez[n] = true
		return true
	return false


func _vivo() -> bool:
	return is_instance_valid(foe) and not foe.dead


func _bate(f: float) -> void:
	if bate.is_valid():
		bate.call(f)


func _process(delta: float) -> void:
	t += delta
	for m in mats:
		m.set_shader_parameter("tempo", t)
		m.set_shader_parameter("some", smoothstep(fim - (0.35 if mini else 0.45), fim, t))
	if t >= fim:
		queue_free()
		return
	if mini:
		if l == "f" and peca:
			peca.rotation.y += delta * 3.0
			peca.position += (rumo * 1.2 + Vector3(0, -0.7 * t, 0)) * delta
		return
	match l:
		"v":
			peca.rotation.y -= delta * 13.0
			if _vivo() and t < 1.05:
				# preso no meio: roda e sobe
				foe.global_position = foe.global_position.lerp(Vector3(global_position.x, global_position.y + 1.6 * smoothstep(0.1, 1.0, t), global_position.z), minf(1.0, delta * 9.0))
				foe.velocity = Vector3.ZERO
			main.fx.shake(0.05)
			for i in 4:
				if _vez("v%d" % i, 0.18 + i * 0.22):
					_som("whoosh", 1.2 + 0.1 * i, -3.0)
					if grounded_():
						main.fx.dust(global_position, 3, 1.8)
			if _vez("fim", 1.05):
				_som("lam_corte", 0.8, 2.0)
				_treme(0.55, 50)
				_bate(1.0)
		"g":
			for i in 4:
				if _vez("g%d" % i, 0.06 + i * 0.09):
					_som("lam_toque", 1.7 + 0.12 * i, -8.0)
			if _vez("pega", 0.44):
				_som("pedrao", 1.5, -2.0)
				_treme(0.35, 35)
				main.fx.dust(ate, 5, 1.2, Color(0.9, 0.97, 1.0, 0.7))
			if _vez("fim", 1.10):
				# o gelo trinca e ele sai de dentro
				_som("lam_toque", 1.1, 3.0)
				_som("gr_abre", 1.5, 0.0)
				main.fx.lascas(ate + Vector3(0, 1.2, 0), 26, Color(0.80, 0.95, 1.0))
				_treme(0.75, 70)
				fim = minf(fim, t + 0.35)
				_bate(1.0)
		"f":
			# as folhas rodam devagar em volta; no estalo elas fecham de uma vez
			peca.rotation.y += delta * (1.2 + 2.0 * t)
			if t > 1.06:
				peca.scale = Vector3.ONE * maxf(0.06, 1.0 - (t - 1.06) * 7.0) if t < 1.20 else Vector3.ONE * minf(1.7, 0.1 + (t - 1.20) * 9.0)
			for i in 6:
				if _vez("f%d" % i, 0.22 + i * 0.12) and _vivo():
					_som("lam_corte", 1.5 + 0.06 * i, -7.0)
					main.fx.fio(global_position + Vector3(randfn(0, 0.2), randfn(0, 0.3), randfn(0, 0.2)), Vector3(randfn(0, 1), randfn(0, 0.8), randfn(0, 1)).normalized(), cor, 1.3)
			if _vez("fim", 1.20):
				_som("lam_corte", 1.0, 4.0)
				_treme(0.6, 60)
				main.soco_fov(5.0)
				_bate(1.0)
		"m":
			var v := 13.0 * smoothstep(0.0, 0.30, t) * (1.0 - smoothstep(1.0, 1.5, t))
			var p := global_position + rumo * v * delta
			global_position = _chao(p) if not pl.flying else p
			peca.scale = Vector3.ONE * lerpf(1.15, 1.75, smoothstep(0.0, 0.6, t))
			if fmod(t, 0.10) < delta:
				main.fx.dust(global_position + global_transform.basis.x * randf_range(-3.0, 3.0), 2, 1.4, Color(0.92, 0.97, 1.0, 0.7))
			main.fx.shake(0.06)
			if _vivo():
				var d: Vector3 = foe.global_position - global_position
				if not fez.has("pegou") and d.dot(rumo) < 1.5 and absf(d.dot(rumo.cross(Vector3.UP))) < 4.0 and absf(d.y) < 3.5:
					fez["pegou"] = true
					_som("pedrao", 1.1, 2.0)
					_treme(0.7, 60)
					_bate(1.0)
			elif _vez("quebra", 1.0):
				_som("pedrao", 1.2, -4.0)
		"s":
			var y := maxf(0.0, 7.0 - 40.0 * t * t)
			var toque := maxf(0.0, 1.0 - (t - 0.42) * 1.8) if t > 0.42 else 0.0
			var toque2 := maxf(0.0, 1.0 - (t - 1.10) * 2.2) if t > 1.10 else 0.0
			peca.position.y = y
			peca.rotation.z = sin((t - 0.42) * 38.0) * 0.020 * toque + sin((t - 1.10) * 46.0) * 0.045 * toque2
			if _vez("cai", 0.42):
				_som("sino", 0.62, 3.0)
				_som("pedrao", 0.9, -2.0)
				_treme(0.5, 50)
				_aros(1.6)
				main.fx.dust(global_position, 7, 1.8)
			if _vez("fim", 1.10):
				_som("sino", 0.80, 6.0)
				_treme(0.95, 90)
				main.soco_fov(7.0)
				_aros(2.0)
				fim = 1.72
				_bate(1.0)
		"b":
			for i in 4:
				if _vez("b%d" % i, 0.06 + 0.09 * i):
					_som("pedrao", 0.85 + 0.08 * i, -5.0)
					main.fx.dust(_chao(de.lerp(ate, 0.25 + i * 0.2)), 4, 1.5)
			if _vez("fim", 0.44):
				_som("pedrao", 0.55, 5.0)
				_treme(1.0, 110)
				main.soco_fov(8.0)
				main.fx.debris(ate, 14, 1.4)
				_bate(1.0)
		"q":
			if _vez("fim", 0.50):
				_som("blast", 0.6, 3.0)
				_som("pedrao", 0.8, 0.0)
				_treme(0.85, 90)
				main.soco_fov(7.0)
				main.fx.lascas(ate + Vector3(0, 0.6, 0), 18, cor)
				_bate(1.0)
			if _vez("de novo", 0.95):
				_bate(0.35)


func grounded_() -> bool:
	return pl != null and not pl.flying


func _aros(k: float) -> void:
	var q := []
	for i in 5:
		var r := (1.25 + i * 0.62) * k * 0.62
		q.append([Transform3D(Basis().scaled(Vector3(r, 2.6, r)), Vector3(0, 0.35 + 0.42 * i, 0)), t + 0.07 * i])
	_muitos("aro", q, 0.30, false)


# ---------------------------------------------------------------- a primeira vez de cada pintura trava: mostra um grão de cada
static func aquece(main_, onde: Vector3, letra: String) -> void:
	var p = new()
	p.main = main_
	p.pl = main_.player
	p.l = "v"
	p.mini = true
	p.fim = 0.25
	main_.add_child(p)
	p.global_position = onde
	p.solto = true
	for n in {"v": ["fita", "folha"], "g": ["gelo"], "f": ["folha"], "m": ["onda", "fogo"], "s": ["sino", "aro"], "b": ["pedra"], "q": ["fogo"], "n": []}.get(letra, []):
		p._muitos(n, [[Transform3D(Basis().scaled(Vector3.ONE * 0.002), onde), 0.0]], 0.01)
	if letra == "n":
		Pagina.nova(main_, onde, Vector3.RIGHT, main_.camera.global_transform.basis.z, 0.01, 0.004, Color.RED, 0.2, 0.01)
