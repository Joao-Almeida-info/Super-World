extends CharacterBody3D
# Base comum: boneco com traço de anime, animações, aura e contato com o relevo.

const BODY = preload("res://models/body.scn")
const FACE = preload("res://models/face.res")
const ANIMS = preload("res://models/anims.res")
const Poses = preload("res://scripts/poses.gd")
const Look = preload("res://scripts/look.gd")
const S_BODY = preload("res://shaders/body.gdshader")
const S_FACE = preload("res://shaders/face.gdshader")
const S_PLAIN = preload("res://shaders/plain.gdshader")
const S_LINE = preload("res://shaders/outline.gdshader")
const S_HAIR = preload("res://shaders/cabelo.gdshader")
const S_HAIR_LINE = preload("res://shaders/cabelo_traco.gdshader")
const S_CLOTH = preload("res://shaders/roupa.gdshader")
const S_CLOTH_LINE = preload("res://shaders/roupa_traco.gdshader")
const CLOTH_MESH := [preload("res://models/roupa_cima.res"), preload("res://models/roupa_baixo.res")]
const Hair = preload("res://scripts/hair.gd")
const Pano = preload("res://scripts/pano.gd")
const Ki = preload("res://scripts/ki.gd")
const HEAD_PIVOT := Vector3(0, 1.585, -0.01)

var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer
var body_mat := ShaderMaterial.new()
var face_mat := ShaderMaterial.new()
var line_mat := ShaderMaterial.new()
var ki_fx = null            # aura em 3D, criada na primeira vez que acende
var ki_color := Color(1.0, 0.8, 0.12)
var cloth: Array = []       # casca da roupa: cima e baixo
var panos: Array = []       # panos soltos com física
var pull := Vector3.DOWN    # para onde o vento, o peso e a inércia puxam tudo que é mole
var pull_v := Vector3.ZERO
var pull_b := Vector3.DOWN  # segunda mola, mais lenta, para as mechas não andarem juntas
var pull_bv := Vector3.ZERO
var wind := 0.0
var last_pos := Vector3.INF
var last_vel := Vector3.ZERO
var skip := 0
var aura_size := 0.0
var aura_goal := 0.0
var lean := Vector2.ZERO
var lean_vel := Vector3.ZERO
var push_lean := Vector2.ZERO
var pitch_extra := 0.0
var grounded := true
var bank := 0.0
var hair_mats: Array = []
var tone := 1.0
var gaze := Vector3.INF     # ponto para onde a cabeça olha
var gaze_now := Vector2.ZERO
var idle_t := 0.0
var tired := 0.0            # 0 descansado, 1 exausto
var breath := 0.0
var rest_pick := ""


func build_body() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	model = BODY.instantiate()
	model.rotation.y = PI  # o modelo olha para +Z; o jogo usa -Z
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = AnimationPlayer.new()
	model.add_child(anim)
	anim.add_animation_library("", ANIMS)
	anim.add_animation_library("p", Poses.library(skeleton))
	anim.play("Idle_Loop")
	anim.mixer_applied.connect(_secondary)
	line_mat.shader = S_LINE
	body_mat.shader = S_BODY
	body_mat.next_pass = line_mat
	face_mat.shader = S_FACE
	face_mat.set_shader_parameter("seed", randf())
	model.find_child("SuperHero_Male", true, false).material_override = body_mat
	var holder := _holder("Head")
	var f := MeshInstance3D.new()
	f.mesh = FACE
	f.material_override = face_mat
	f.position.z = 0.002
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(f)
	holder.get_parent().set_meta("fixed", true)

	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)

	var body: MeshInstance3D = model.find_child("SuperHero_Male", true, false)
	for i in 2:
		var c := MeshInstance3D.new()
		c.mesh = CLOTH_MESH[i]
		c.skin = body.skin
		c.extra_cull_margin = 0.5
		var m := ShaderMaterial.new()
		m.shader = S_CLOTH
		m.set_shader_parameter("part", float(i))
		var l := ShaderMaterial.new()
		l.shader = S_CLOTH_LINE
		l.set_shader_parameter("part", float(i))
		m.next_pass = l
		c.material_override = m
		body.get_parent().add_child(c)
		c.skeleton = c.get_path_to(skeleton)
		cloth.append(c)


func _holder(bone: String) -> Node3D:
	var b := skeleton.find_bone(bone)
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skeleton.add_child(att)
	var h := Node3D.new()
	h.transform = skeleton.get_bone_global_rest(b).affine_inverse()
	att.add_child(h)
	return h


func _plain(color: Color, sway := 0.0, hair := false, taper := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = S_PLAIN
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("strands", 1.0 if hair else 0.0)
	var l := ShaderMaterial.new()
	l.shader = S_LINE
	l.set_shader_parameter("sway", sway)
	l.set_shader_parameter("taper", taper)
	m.next_pass = l
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	return mi


# aplica a aparência escolhida no menu
func apply_look(d: Dictionary) -> void:
	for c in skeleton.get_children():
		if c is BoneAttachment3D and not c.has_meta("fixed"):
			c.queue_free()
	hair_mats.clear()
	for x in panos:
		x.queue_free()
	panos.clear()
	tone = [1.12, 1.0, 0.92, 0.8][d["build"]] * float([0.86, 1.0, 1.24][d["voice"]]) * float({"Rochoso": 0.85, "Autômato": 0.88, "Astral": 1.1, "Ferino": 1.05}.get(d["race"], 1.0))
	var hairc: Color = Look.HAIRC[d["hairc"]]
	var skin: Color = Look.SKINS[d["skin"]]
	var suit: Array = [Look.CLOTH[d["c1"]], Look.CLOTH[d["c2"]], Look.CLOTH[d["c3"]]]
	body_mat.set_shader_parameter("cut", float(d["cut"]))
	face_mat.set_shader_parameter("beard", float(d["beard"]))
	face_mat.set_shader_parameter("skin", skin)
	body_mat.set_shader_parameter("skin", skin)
	body_mat.set_shader_parameter("suit", suit[0])
	body_mat.set_shader_parameter("detail", suit[1])
	body_mat.set_shader_parameter("accent", suit[2])
	face_mat.set_shader_parameter("eye_style", float(d["eyes"]))
	face_mat.set_shader_parameter("brow", hairc.darkened(0.45))
	face_mat.set_shader_parameter("iris", Look.IRIS[d["iris"]])
	face_mat.set_shader_parameter("marks", float(d["marks"]))
	face_mat.set_shader_parameter("mark_color", suit[2] if d["marks"] in [3, 5] else skin.darkened(0.45))
	for i in 2:
		var m: ShaderMaterial = cloth[i].material_override
		for x in [m, m.next_pass]:
			x.set_shader_parameter("cut", float(d["cut"]))
			x.set_shader_parameter("skin", skin)
			x.set_shader_parameter("suit", suit[0])
			x.set_shader_parameter("detail", suit[1])
			x.set_shader_parameter("accent", suit[2])
			x.set_shader_parameter("bulk", Look.BUILD_BULK[d["build"]])
	cloth[0].visible = d["cut"] != 5
	# porte: engrossa músculos e muda a altura
	var bulk: float = Look.BUILD_BULK[d["build"]]
	body_mat.set_shader_parameter("bulk", bulk)
	line_mat.set_shader_parameter("bulk", bulk)
	model.scale = Vector3.ONE * float(Look.BUILD_SIZE[d["build"]]) * float([0.93, 1.0, 1.07][d["height"]])
	body_mat.set_shader_parameter("pattern", {"Rochoso": 1.0, "Autômato": 2.0, "Abissal": 3.0}.get(d["race"], 0.0))
	var style: String = Look.HAIRS[d["hair"]]
	if style != "Careca":
		_hair(style, hairc)
	_hanging(d["cut"], suit)
	_extra(Look.EXTRAS[d["extra"]], hairc, skin, suit[2])
	if d["race"] == "Áureo":
		# marcas douradas nas têmporas
		_locks_on("Head", [[Vector3(0.078, 1.70, 0.02), Vector3(0.5, 0.5, -0.6), Vector3.ZERO, 0.014, 0.07], [Vector3(-0.078, 1.70, 0.02), Vector3(-0.5, 0.5, -0.6), Vector3.ZERO, 0.014, 0.07]], _plain(Color(1.0, 0.8, 0.3)), true)
	_tail(Look.TAILS[d["tail"]], hairc, skin)
	_accessory(Look.ACCS[d["acc"]], suit, skin)


func _accessory(kind: String, suit: Array, _skin: Color) -> void:
	match kind:
		"Capa curta":
			_cape(suit[2], suit[1], -0.19, 0.19, 0.78)
		"Manto de um ombro":
			_cape(suit[1], suit[2], -0.02, 0.24, 0.66)
			_locks_on("clavicle_l", [[Vector3(0.05, 1.53, -0.08), Vector3(0.9, -0.12, 0.15), Vector3(0.1, -0.35, 0), 0.09, 0.25]], _plain(suit[2], 0.0, false, 0.0))
		"Cachecol":
			_scarf(suit[2])
		"Ombreiras":
			for sg in [[1.0, "upperarm_l"], [-1.0, "upperarm_r"]]:
				var m := _part(_holder(sg[1]), _dome(0.115), _plain(suit[1], 0.0, false, 0.0))
				m.position = Vector3(0.235 * sg[0], 1.475, -0.06)
				m.rotation.z = -0.55 * sg[0]
				var rim := TorusMesh.new()
				rim.inner_radius = 0.105
				rim.outer_radius = 0.128
				rim.rings = 20
				rim.ring_segments = 6
				var t := _part(m, rim, _plain(suit[2], 0.0, false, 0.0))
				t.position.y = 0.0
		"Faixa na testa":
			var h := _holder("Head")
			var band := TorusMesh.new()
			band.inner_radius = 0.083
			band.outer_radius = 0.1
			band.rings = 24
			band.ring_segments = 6
			var b := _part(h, band, _plain(suit[2], 0.0, false, 0.0))
			b.position = Vector3(0, 1.765, -0.012)
			b.scale = Vector3(1.0, 2.0, 1.16)
			b.rotation.x = -0.12
			for k in 2:
				_ribbon("Head", Vector3(0.012 - 0.024 * k, 1.755, -0.128), Vector3(0.1 - 0.2 * k, 0, -1).normalized(), Vector3(0.7, 0, 0.7 - 1.4 * k), 0.34 - 0.06 * k, 0.04, suit[2], suit[2])
		"Mochila":
			var h := _holder("spine_03")
			var bx := CapsuleMesh.new()
			bx.radius = 0.12
			bx.height = 0.36
			var p := _part(h, bx, _plain(suit[1], 0.0, false, 0.0))
			p.position = Vector3(0, 1.3, -0.24)
			p.scale = Vector3(1.25, 1.0, 0.8)
			var roll := CylinderMesh.new()
			roll.top_radius = 0.055
			roll.bottom_radius = 0.055
			roll.height = 0.38
			roll.radial_segments = 10
			var r := _part(h, roll, _plain(suit[2], 0.0, false, 0.0))
			r.position = Vector3(0, 1.52, -0.235)
			r.rotation.z = PI * 0.5


func _dome(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r
	m.is_hemisphere = true
	m.radial_segments = 18
	m.rings = 6
	return m


func _pano(bone: String, rows: Array, closed: bool, color: Color, trim: Color, slit := 0.0) -> Node:
	var p = Pano.new()
	add_child(p)
	p.setup(self, bone, rows, closed, color, trim, slit)
	panos.append(p)
	return p


# tira presa por uma ponta: faixa, laço, cachecol
func _ribbon(bone: String, at: Vector3, out: Vector3, side: Vector3, length: float, width: float, color: Color, trim: Color) -> void:
	var rows: Array = []
	for j in 6:
		var t := j / 5.0
		var c := at + out * minf(t * length, 0.05) + Vector3.DOWN * length * t
		var w := side * width * 0.5 * (0.7 + 0.5 * t)
		rows.append([c - w, c + w])
	var p = _pano(bone, rows, false, color, trim)
	p.stiff = 0.0
	p.mat.set_shader_parameter("ink_w", 0.55)
	p.pad = 0.075 if bone == "pelvis" else 0.02


# saia da túnica, abas do colete, pontas da faixa: o que cada corte tem de pendurado
func _hanging(cut: int, suit: Array) -> void:
	var skirt := func(y: float, length: float, flare: float, slit: float, color: Color, trim: Color, k: float):
		var rows: Array = []
		for j in 5:
			var t := j / 4.0
			var row: Array = []
			for i in 12:
				var a := TAU * i / 12.0
				var r := Vector3(0.178, 0, 0.142) * k + Vector3(1, 0, 1) * flare * t
				row.append(Vector3(sin(a) * r.x, y - length * t, cos(a) * r.z - 0.027))
			rows.append(row)
		var p = _pano("pelvis", rows, true, color, trim, slit)
		p.stiff = 0.045
		p.pad = 0.034
	match cut:
		0:
			_ribbon("pelvis", Vector3(0.11, 0.99, 0.115), Vector3(0.3, 0, 1).normalized(), Vector3(1, 0, -0.3).normalized(), 0.36, 0.055, suit[1], suit[2])
			_ribbon("pelvis", Vector3(0.145, 0.99, 0.09), Vector3(0.5, 0, 1).normalized(), Vector3(1, 0, -0.5).normalized(), 0.28, 0.05, suit[1], suit[2])
		1:
			# abas do colete: abertas na frente, compridas atrás
			var rows: Array = []
			for j in 6:
				var t := j / 5.0
				var row: Array = []
				for i in 10:
					var a := lerpf(0.42, TAU - 0.42, i / 9.0)
					var long := 0.42 + 0.12 * (0.5 - 0.5 * cos(a))
					row.append(Vector3(sin(a) * (0.185 + 0.07 * t), 0.94 - long * t, cos(a) * (0.15 + 0.08 * t) - 0.027))
				rows.append(row)
			var v = _pano("pelvis", rows, false, suit[0], suit[2])
			v.stiff = 0.03
			v.pad = 0.045
		3:
			for s in [1.0, -1.0]:
				var rows: Array = []
				for j in 5:
					var t := j / 4.0
					rows.append([Vector3(-0.075, 0.985 - 0.4 * t, (0.125 + 0.03 * t) * s - 0.02), Vector3(0, 0.985 - 0.42 * t, (0.135 + 0.03 * t) * s - 0.02), Vector3(0.075, 0.985 - 0.4 * t, (0.125 + 0.03 * t) * s - 0.02)])
				_pano("pelvis", rows, false, suit[0], suit[2])
		5:
			_ribbon("pelvis", Vector3(0.12, 1.0, 0.105), Vector3(0.3, 0, 1).normalized(), Vector3(1, 0, -0.3).normalized(), 0.46, 0.07, suit[2], suit[1])
			_ribbon("pelvis", Vector3(0.155, 1.0, 0.075), Vector3(0.6, 0, 1).normalized(), Vector3(1, 0, -0.6).normalized(), 0.36, 0.06, suit[2], suit[1])
		6:
			skirt.call(0.985, 0.50, 0.09, 0.055, suit[0], suit[2], 1.0)
			_ribbon("pelvis", Vector3(-0.05, 0.99, 0.13), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.42, 0.055, suit[1], suit[2])


# capa: grade presa nos ombros
func _cape(color: Color, trim: Color, x0: float, x1: float, length: float) -> void:
	var rows: Array = []
	for j in 7:
		var t := j / 6.0
		var row: Array = []
		for i in 7:
			var u := i / 6.0
			var x := lerpf(x0, x1, u)
			row.append(Vector3(x * (1.0 + 0.5 * t), 1.5 - length * t - absf(x) * 0.12, -0.165 - 0.1 * t + absf(x) * 0.25 * (1.0 - t)))
		rows.append(row)
	var p = _pano("spine_03", rows, false, color, trim)
	p.stiff = 0.012
	p.chest = true
	p.light = 1.25


func _hair(style: String, color: Color) -> void:
	var h := _holder("Head")
	var m := ShaderMaterial.new()
	m.shader = S_HAIR
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("buzz", 1.0 if style == "Raspado" else 0.0)
	var l := ShaderMaterial.new()
	l.shader = S_HAIR_LINE
	m.next_pass = l
	hair_mats.append(m)
	var mi := _part(h, Hair.mesh(style), m)
	mi.extra_cull_margin = 0.5


func _locks_on(bone: String, locks: Array, mat: Material, head := false) -> Node3D:
	var h := _holder(bone)
	if head:  # acompanha a cabeça um pouco maior do estilo anime
		h.transform = h.transform * Transform3D(Basis.from_scale(Vector3.ONE * 1.12), HEAD_PIVOT - HEAD_PIVOT * 1.12)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in locks:
		_lock(st, l[0], l[1].normalized(), l[2], l[3], l[4])
	st.index()
	st.generate_normals()
	if not locks.is_empty():
		_part(h, st.commit(), mat)
	return h


func _pair(l: Array) -> Array:
	var f := Vector3(-1, 1, 1)
	return [l, [l[0] * f, l[1] * f, l[2] * f, l[3], l[4]]]


func _extra(kind: String, hairc: Color, skin: Color, accent: Color) -> void:
	match kind:
		"Orelhas":
			_ears(hairc)
		"Chifres curvos":
			_locks_on("Head", _pair([Vector3(0.065, 1.785, 0.03), Vector3(0.8, 0.3, -0.2), Vector3(-0.3, 1.1, 0.3), 0.032, 0.2]), _plain(Color(0.85, 0.8, 0.7)), true)
		"Chifres retos":
			_locks_on("Head", _pair([Vector3(0.045, 1.80, 0.06), Vector3(0.35, 0.9, 0.35), Vector3.ZERO, 0.026, 0.2]), _plain(accent), true)
		"Barbatanas":
			var fin: Array = _pair([Vector3(0.075, 1.71, -0.01), Vector3(0.75, 0.35, -0.7), Vector3(0, 0.3, -0.1), 0.034, 0.2])
			fin += _pair([Vector3(0.075, 1.685, -0.015), Vector3(0.8, 0.0, -0.7), Vector3.ZERO, 0.03, 0.17])
			fin += _pair([Vector3(0.072, 1.66, -0.02), Vector3(0.75, -0.3, -0.7), Vector3.ZERO, 0.026, 0.13])
			_locks_on("Head", fin, _plain(skin.lerp(accent, 0.55)), true)
		"Coroa de pedra":
			var c: Array = []
			for i in 7:
				var a := PI * (0.1 + 0.8 * i / 6.0)
				c.append([Vector3(cos(a) * 0.075, 1.79, sin(a) * 0.06 + 0.01), Vector3(cos(a) * 0.6, 0.9, sin(a) * 0.35), Vector3.ZERO, 0.024, 0.09 + 0.05 * (i % 2)])
			for i in 4:
				c.append([Vector3(0, 1.80 - i * 0.02, -0.02 - i * 0.03), Vector3(0, 0.9 - i * 0.2, -0.3 - i * 0.2), Vector3.ZERO, 0.035, 0.12])
			_locks_on("Head", c, _plain(skin.darkened(0.25)), true)


func _ears(color: Color) -> void:
	_locks_on("Head", [
		[Vector3(0.06, 1.79, -0.01), Vector3(0.45, 0.9, -0.05), Vector3(-0.1, 0.1, 0.1), 0.045, 0.15],
		[Vector3(-0.06, 1.79, -0.01), Vector3(-0.45, 0.9, -0.05), Vector3(0.1, 0.1, 0.1), 0.045, 0.15],
	], _plain(color.darkened(0.12)), true)


func _scarf(color: Color) -> void:
	var h := _holder("spine_03")
	var t := TorusMesh.new()
	t.inner_radius = 0.07
	t.outer_radius = 0.135
	t.rings = 18
	t.ring_segments = 8
	var w := _part(h, t, _plain(color, 0.0, false, 0.0))
	w.position = Vector3(0, 1.525, -0.03)
	w.rotation.x = 0.25
	for k in 2:
		_ribbon("spine_03", Vector3(0.05 - 0.1 * k, 1.5, -0.15), Vector3(0, 0, -1), Vector3(1, 0, 0.3 - 0.6 * k).normalized(), 0.62 - 0.12 * k, 0.1, color, color.darkened(0.3))
		panos[-1].chest = true


func _tail(kind: String, hairc: Color, skin: Color) -> void:
	var pts: Array = []
	var rad: Array = []
	var col := hairc
	match kind:
		"Felino":
			pts = [Vector3(0, 0.98, -0.12), Vector3(0, 0.86, -0.34), Vector3(0.04, 0.86, -0.6), Vector3(0.08, 1.06, -0.76), Vector3(0.08, 1.28, -0.72), Vector3(0.06, 1.4, -0.6)]
			rad = [0.035, 0.032, 0.03, 0.03, 0.034, 0.02]
		"Raposa":
			pts = [Vector3(0, 0.98, -0.12), Vector3(0, 0.88, -0.32), Vector3(0, 0.84, -0.55), Vector3(0, 0.94, -0.78), Vector3(0, 1.14, -0.92), Vector3(0, 1.36, -0.94)]
			rad = [0.035, 0.07, 0.115, 0.13, 0.095, 0.01]
		"Réptil":
			pts = [Vector3(0, 1.0, -0.08), Vector3(0, 0.78, -0.3), Vector3(0, 0.5, -0.52), Vector3(0, 0.3, -0.8), Vector3(0, 0.26, -1.1), Vector3(0, 0.36, -1.36)]
			rad = [0.1, 0.095, 0.075, 0.055, 0.035, 0.008]
			col = skin.darkened(0.12)
		"Dragão":
			pts = [Vector3(0, 1.0, -0.08), Vector3(0, 0.74, -0.34), Vector3(0, 0.46, -0.62), Vector3(0, 0.4, -0.98), Vector3(0, 0.62, -1.28), Vector3(0, 0.94, -1.42)]
			rad = [0.115, 0.105, 0.085, 0.06, 0.04, 0.008]
			col = skin.darkened(0.2)
			_locks_on("pelvis", [[Vector3(0, 0.98, -0.22), Vector3(0, 0.8, -0.7), Vector3.ZERO, 0.03, 0.12], [Vector3(0, 0.78, -0.42), Vector3(0, 0.8, -0.6), Vector3.ZERO, 0.03, 0.12], [Vector3(0, 0.56, -0.64), Vector3(0, 0.9, -0.4), Vector3.ZERO, 0.026, 0.11]], _plain(hairc))
		"Curto":
			pts = [Vector3(0, 1.0, -0.12), Vector3(0, 1.03, -0.19), Vector3(0, 1.07, -0.25), Vector3(0, 1.12, -0.29)]
			rad = [0.04, 0.062, 0.055, 0.008]
		"Dois rabos":
			_tail_mesh([Vector3(0.03, 0.98, -0.12), Vector3(0.14, 0.86, -0.32), Vector3(0.26, 0.9, -0.56), Vector3(0.34, 1.12, -0.7), Vector3(0.36, 1.36, -0.68)], [0.035, 0.06, 0.08, 0.07, 0.008], hairc)
			_tail_mesh([Vector3(-0.03, 0.98, -0.12), Vector3(-0.14, 0.86, -0.32), Vector3(-0.26, 0.9, -0.56), Vector3(-0.34, 1.12, -0.7), Vector3(-0.36, 1.36, -0.68)], [0.035, 0.06, 0.08, 0.07, 0.008], hairc)
			return
		_:
			return
	_tail_mesh(pts, rad, col)


func _tail_mesh(pts: Array, rad: Array, col: Color) -> void:
	var c := Curve3D.new()
	for i in pts.size():
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		c.add_point(pts[i], (a - b) / 6.0, (b - a) / 6.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var prev: Array = []
	for r in n + 1:
		var t := float(r) / n * (pts.size() - 1)
		var i := mini(int(t), pts.size() - 2)
		var ctr := c.sample(i, t - i)
		var tan := (c.sample(i, minf(t - i + 0.05, 1.0)) - c.sample(i, maxf(t - i - 0.05, 0.0))).normalized()
		var x := Vector3.RIGHT
		var y := tan.cross(x).normalized()
		var rr := lerpf(rad[i], rad[i + 1], smoothstep(0.0, 1.0, t - i))
		var cur: Array = []
		for k in 9:
			var a := TAU * k / 9.0
			cur.append(ctr + (x * cos(a) + y * sin(a)) * rr)
		_strip(st, prev, cur, float(r) / n)
		prev = cur
	st.index()
	st.generate_normals()
	_part(_holder("pelvis"), st.commit(), _plain(col, 0.22))


func _strip(st: SurfaceTool, prev: Array, cur: Array, t: float) -> void:
	if prev.is_empty():
		return
	var s := cur.size()
	var t0 := maxf(0.0, t - 0.05)
	for k in s:
		var n := (k + 1) % s
		var v := float(k) / s
		for q in [[prev[k], t0], [cur[k], t], [cur[n], t], [prev[k], t0], [cur[n], t], [prev[n], t0]]:
			st.set_uv(Vector2(q[1], v))
			st.add_vertex(q[0])


func _lock(st: SurfaceTool, root: Vector3, dir: Vector3, bend: Vector3, width: float, length: float) -> void:
	var rings := 8
	var sides := 7
	var prev: Array = []
	for r in rings + 1:
		var t := float(r) / rings
		var center := root + dir * length * t + bend * length * t * t
		var tangent := (dir + bend * 2.0 * t).normalized()
		var ref := Vector3.UP if absf(tangent.y) < 0.9 else Vector3.BACK
		var x := tangent.cross(ref).normalized()
		var y := x.cross(tangent).normalized()
		var rad := width * (1.0 - pow(t, 1.7)) * (0.85 + 0.35 * sin(t * PI)) + 0.0006
		var cur: Array = []
		for k in sides:
			var a := TAU * k / sides
			cur.append(center + x * cos(a) * rad + y * sin(a) * rad * 0.62)
		_strip(st, prev, cur, t)
		prev = cur


func hair_glow(c: Color) -> void:
	for m in hair_mats:
		m.set_shader_parameter("glow", c)


func set_aura(on: bool, color := Color(1.0, 0.8, 0.12), size := 1.0) -> void:
	aura_goal = size if on else 0.0
	if on and (ki_fx == null or color != ki_color):
		ki_color = color
		if ki_fx == null:
			ki_fx = Ki.new()
			add_child(ki_fx)
			ki_fx.setup(self)
		ki_fx.color(color)


func update_aura(delta: float) -> void:
	aura_size = lerpf(aura_size, aura_goal, 1.0 - exp(-9.0 * delta))
	if ki_fx == null:
		return
	var w = get_parent().get("world") if get_parent() else null
	ki_fx.update(delta, aura_size, grounded, w.normal(global_position.x, global_position.z) if w and grounded else Vector3.UP)
	# a luz do ki bate na borda do corpo, da roupa e do cabelo
	var k := Color(ki_color.r, ki_color.g, ki_color.b, minf(aura_size, 1.0) * 0.75)
	for m in [body_mat, cloth[0].material_override, cloth[1].material_override] + hair_mats:
		m.set_shader_parameter("ki", k)
	for x in panos:
		x.mat.set_shader_parameter("ki", k)


func effort(on: bool) -> void:
	face_mat.set_shader_parameter("effort", 1.0 if on else 0.0)


func play(n: String, speed := 1.0, restart := false, blend := 0.16) -> void:
	if restart:
		anim.stop(true)
	if restart or anim.assigned_animation != n or not anim.is_playing():
		if not restart and anim.assigned_animation == n and anim.get_animation(n).loop_mode == Animation.LOOP_NONE:
			return
		anim.play(n, blend, speed)


func flash(color: Color) -> void:
	body_mat.set_shader_parameter("glow", color)
	for c in cloth:
		c.material_override.set_shader_parameter("glow", color)
	for x in panos:
		x.mat.set_shader_parameter("glow", color)


func apply_lean(delta: float, strength := 1.0) -> void:
	var lv := global_transform.basis.inverse() * velocity
	var want := Vector2(clampf(-lv.z * 0.018, -0.25, 0.25), clampf(lv.x * 0.022, -0.3, 0.3)) * strength
	# arrancando o tronco vai na frente; freando ele fica para trás
	var ac := (global_transform.basis.inverse() * (velocity - lean_vel) / maxf(delta, 0.001)).limit_length(30.0)
	lean_vel = velocity
	push_lean = push_lean.lerp(Vector2(-ac.z * 0.011, ac.x * 0.008) * strength, 1.0 - exp(-9.0 * delta))
	want += push_lean
	lean = lean.lerp(want, 1.0 - exp(-10.0 * delta))
	model.rotation = Vector3(lean.x + pitch_extra, PI, lean.y + bank)


func face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.05:
		rotation.y = atan2(-dir.x, -dir.z)


func turn(dir: Vector3, delta: float, rate := 14.0) -> void:
	dir.y = 0.0
	if dir.length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-rate * delta))


# velocidade natural de cada passada (medida no pé que está no chão): evita escorregar
const STRIDE := {"Walk_Loop": 0.97, "Jog_Fwd_Loop": 5.2, "Sprint_Loop": 7.2, "p/side_l": 1.63, "p/side_r": 1.63, "p/back": 1.94}


func step_anim(n: String, speed: float, blend := 0.2) -> void:
	var was := anim.assigned_animation
	var phase := anim.current_animation_position / maxf(anim.current_animation_length, 0.01) if was in STRIDE and anim.is_playing() else -1.0
	play(n, 1.0, false, blend)
	if phase >= 0.0 and was != n:
		anim.seek(phase * anim.get_animation(n).length)   # mesma fase: não troca de perna no meio do passo
	anim.speed_scale = clampf(speed / float(STRIDE[n]), 0.55, 1.7)


func walk_anim(speed: float, blend := 0.2) -> void:
	step_anim("Walk_Loop" if speed < 1.9 else ("Jog_Fwd_Loop" if speed < 5.0 else "Sprint_Loop"), speed, blend)


# verdadeiro se o pé esquerdo está na frente
func foot_ahead() -> bool:
	return skeleton.get_bone_global_pose(skeleton.find_bone("foot_l")).origin.z > skeleton.get_bone_global_pose(skeleton.find_bone("foot_r")).origin.z


# movimento devagar encarando o inimigo: escolhe o passo certo para cada direção
func play_guard_step() -> void:
	var lv := global_transform.basis.inverse() * velocity
	var sp := Vector2(lv.x, lv.z).length()
	if sp < 0.5:
		anim.speed_scale = 1.0
		play("p/idle", 1.0, false, 0.22)
	elif -lv.z > absf(lv.x) * 0.8:
		walk_anim(sp)
	elif lv.z > absf(lv.x) * 1.2:
		step_anim("p/back", sp)
	else:
		step_anim("p/side_r" if lv.x > 0.0 else "p/side_l", sp)


# move e encosta no relevo
func move_on_world(world) -> void:
	var fall := velocity.y
	move_and_slide()
	var g: float = world.ground(global_position.x, global_position.z)
	var was := grounded
	grounded = false
	if global_position.y <= g + 0.02:
		global_position.y = g
		grounded = velocity.y <= 0.5
	elif fall <= 0.0 and _on_top():
		grounded = true  # em cima de casa, muro ou pedra
		velocity.y = 0.0
	elif was and velocity.y <= 0.1 and global_position.y - g < 0.9:
		global_position.y = g
		grounded = true


func _on_top() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6 and c.get_collider() is StaticBody3D:
			return true
	return false


# por cima da animação: a cabeça e o pescoço acompanham o que interessa
func _secondary() -> void:
	_look_at_gaze()
	_soft(get_process_delta_time())


# tudo que é mole: vento, peso e inércia numa mola; roupa, cabelo e panos leem daqui
func _soft(delta: float) -> void:
	if delta <= 0.0 or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	if far > 45.0:
		return
	var moved := global_position - last_pos
	var vel := moved / delta if last_pos != Vector3.INF and moved.length() < 6.0 else last_vel
	last_pos = global_position
	var acc := ((vel - last_vel) / delta).limit_length(60.0)
	last_vel = last_vel.lerp(vel, 1.0 - exp(-20.0 * delta))
	var sp := last_vel.length()
	wind = lerpf(wind, clampf(sp / 13.0, 0.0, 1.8) + aura_size * 0.55, 1.0 - exp(-6.0 * delta))
	var goal := Vector3.DOWN / (1.0 + sp * 0.03) - last_vel * 0.055 - acc * 0.012
	# o ki empurra tudo para cima
	goal += Vector3.UP * aura_size * (1.75 if sp < 4.0 else 0.4)
	goal = goal.limit_length(1.9)
	var dt := minf(delta, 0.033)
	pull_v += ((goal - pull) * 95.0 - pull_v * 8.5) * dt
	pull += pull_v * dt
	pull_bv += ((goal - pull_b) * 48.0 - pull_bv * 5.5) * dt
	pull_b += pull_bv * dt
	var to_model := (global_transform.basis * (model.transform * skeleton.transform).basis.orthonormalized()).inverse()
	for c in cloth:
		var m: ShaderMaterial = c.material_override
		for x in [m, m.next_pass]:
			x.set_shader_parameter("pull", to_model * pull)
			x.set_shader_parameter("wind", wind)
	var hb := skeleton.find_bone("Head")
	var head := (skeleton.get_bone_global_pose(hb).basis * skeleton.get_bone_global_rest(hb).basis.inverse()).orthonormalized().inverse() * to_model
	for m in hair_mats:
		for x in [m, m.next_pass]:
			x.set_shader_parameter("flow", head * pull - Vector3.DOWN)
			x.set_shader_parameter("flow2", head * pull_b - Vector3.DOWN)
			x.set_shader_parameter("air", wind)
	if panos.is_empty():
		return
	# longe, a conta roda a cada poucos quadros
	skip += 1
	if far > 16.0 and skip % 3 != 0:
		return
	var xf := Transform3D(global_transform.basis, Vector3.ZERO) * model.transform * skeleton.transform
	var at := func(n: String) -> Vector3: return xf * skeleton.get_bone_global_pose(skeleton.find_bone(n)).origin
	var sc := model.scale.x
	var pelvis: Vector3 = at.call("pelvis")
	var leg_caps := [[at.call("thigh_l"), at.call("calf_l"), 0.112 * sc], [at.call("thigh_r"), at.call("calf_r"), 0.112 * sc], [at.call("calf_l"), at.call("foot_l"), 0.098 * sc], [at.call("calf_r"), at.call("foot_r"), 0.098 * sc]]
	var chest_caps := [[pelvis, at.call("spine_03"), 0.165 * sc], [at.call("spine_03"), at.call("neck_01"), 0.17 * sc], leg_caps[0], leg_caps[1]]
	var floor_y := -0.0 if grounded else -50.0
	if floor_y > -1.0:
		floor_y += 0.03
	for x in panos:
		# saia infla com o ki, mas não vira do avesso
		var pl := Vector3(pull.x, minf(pull.y, 0.25 if x.chest or x.bone == hb else -0.12), pull.z)
		x.step(delta, chest_caps if x.chest else leg_caps, pl, wind, floor_y)


func _look_at_gaze() -> void:
	var want := Vector2.ZERO
	if gaze != Vector3.INF:
		var l := (global_transform.basis.inverse() * (gaze - global_position - Vector3(0, 1.6, 0))).normalized()
		if l.z < 0.25:
			want = Vector2(clampf(atan2(-l.x, -l.z), -1.0, 1.0), clampf(-asin(clampf(l.y, -0.9, 0.9)), -0.5, 0.5))
	gaze_now = gaze_now.lerp(want, 0.12)
	breath += get_process_delta_time() * lerpf(1.7, 6.5, tired)
	var ch := skeleton.find_bone("spine_03")
	skeleton.set_bone_pose_rotation(ch, skeleton.get_bone_pose_rotation(ch) * Quaternion(Vector3.RIGHT, sin(breath) * lerpf(0.012, 0.06, tired)))
	if gaze_now.length() < 0.01:
		return
	for b in [["spine_03", 0.18], ["neck_01", 0.32], ["Head", 0.5]]:
		var i := skeleton.find_bone(b[0])
		var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(i)).basis.orthonormalized()
		var turn_g := Basis(Vector3.UP, gaze_now.x * b[1]) * Basis(Vector3.RIGHT, gaze_now.y * b[1])
		var g := turn_g * par * Basis(skeleton.get_bone_pose_rotation(i))
		skeleton.set_bone_pose_rotation(i, (par.inverse() * g).orthonormalized().get_rotation_quaternion())


# parado sem inimigo: postura natural, com gestos de gente de tempos em tempos
func play_rest(delta: float) -> void:
	anim.speed_scale = 1.0
	if tired > 0.72:
		idle_t = 0.0
		play("p/tired", 1.0, false, 0.4)
		return
	idle_t += delta
	if rest_pick != "":
		if anim.assigned_animation == rest_pick and anim.is_playing() and (rest_pick != "Idle_FoldArms_Loop" or idle_t < 9.0):
			return
		rest_pick = ""
		idle_t = 0.0
	if idle_t > 6.5:
		rest_pick = ["p/stretch", "p/scout", "Idle_FoldArms_Loop"][randi() % 3]
		idle_t = 0.0
		play(rest_pick, 1.0, true, 0.45)
	elif rest_pick == "":
		play("Idle_Loop", 1.0, false, 0.4)
