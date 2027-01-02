extends CharacterBody3D
# Base comum: boneco com traço de anime, animações, aura e contato com o relevo.

const BODY = preload("res://models/body.scn")
const FACE = preload("res://models/face.res")
const PASSOS = preload("res://models/passos.res")   # andar, trotar e correr gravados de gente de verdade
const GENTE = preload("res://models/gente.res")   # movimento gravado de gente de verdade
const ANIMS = preload("res://models/anims.res")
const Lab = preload("res://scripts/lab.gd")
const Poses = preload("res://scripts/poses.gd")
const Passo = preload("res://scripts/passo.gd")
const Sombra = preload("res://scripts/sombra.gd")
const Atos = preload("res://scripts/atos.gd")
const Look = preload("res://scripts/look.gd")
const S_BODY = preload("res://shaders/body.gdshader")
const S_FACE = preload("res://shaders/face.gdshader")
const S_PLAIN = preload("res://shaders/plain.gdshader")
const S_LINE = preload("res://shaders/outline.gdshader")
const S_HAIR = preload("res://shaders/cabelo.gdshader")
const S_HAIR_LINE = preload("res://shaders/cabelo_traco.gdshader")
const S_CLOTH = preload("res://shaders/roupa.gdshader")
const S_CLOTH_LINE = preload("res://shaders/roupa_traco.gdshader")
const Hair = preload("res://scripts/hair.gd")
const Pano = preload("res://scripts/pano.gd")
const Ombro = preload("res://scripts/ombro.gd")
const Cauda = preload("res://scripts/cauda.gd")
const Ki = preload("res://scripts/ki.gd")
const Anime = preload("res://scripts/anime.gd")
var an = null                 # corpo de desenho, quando é o caso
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
var extras: Array = []      # peças presas na pele
var tails: Array = []       # caudas com mola
var sem_pano := false
var panos: Array = []       # panos soltos com física
var pull := Vector3.DOWN    # para onde o vento, o peso e a inércia puxam tudo que é mole
var pull_v := Vector3.ZERO
var pull_b := Vector3.DOWN  # segunda mola, mais lenta, para as mechas não andarem juntas
var pull_bv := Vector3.ZERO
var on_solid := false
var wind := 0.0
static var brisa := Vector3.ZERO      # o vento do lugar (a neve sopra): bate em todo mundo que está no chão
var capuz_m: Array = []      # panos do capuz: [material, osso]
var jato := 0.0            # 0 a 1: voo rápido, tudo que é mole vira bandeira
var gust := 0.0
var last_pos := Vector3.INF
var last_vel := Vector3.ZERO
var vento_falso := Vector3.ZERO
var vento_forma := 0.0        # o estouro de quem se transforma sopra a própria roupa
var vento_de := ""
var skip := 0
var thick := 0.0           # quanto a roupa deste corte engrossa o tronco
var leg_thick := 0.0
var aura_size := 0.0
var aura_goal := 0.0
var lean := Vector2.ZERO
var lean_vel := Vector3.ZERO
var push_lean := Vector2.ZERO
var pitch_extra := 0.0
var grounded := true
var cortes := 0.0              # riscos no rosto, 0 a 3: a luta fica na cara de quem lutou
var bank := 0.0
var hair_mats: Array = []
var tone := 1.0
var gaze := Vector3.INF     # ponto para onde a cabeça olha
var gaze_now := Vector2.ZERO
var idle_t := 0.0
var tired := 0.0            # 0 descansado, 1 exausto
var breath := 0.0
var rest_pick := ""
var rests: Array = ["p/stretch", "p/scout", "p/fold", "p/hip", "p/palmfist"]
var rest_wait := 14.0


func build_body() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	model = BODY.instantiate()
	model.rotation.y = PI  # o modelo olha para +Z; o jogo usa -Z
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	anim = AnimationPlayer.new()
	model.add_child(anim)
	var full: AnimationLibrary = Poses.library(skeleton)
	var want := anim_set()
	if not want.is_empty() and acts_on:
		want = want + ACTS + ["Walk_Loop", "calm", "fold", "hip_l"]
	anim.add_animation_library("", _subset(ANIMS, want))
	anim.add_animation_library("p", _subset(full, want))
	anim.add_animation_library("g", GENTE)
	anim.add_animation_library("c", PASSOS)
	anim.play("Idle_Loop")
	anim.mixer_applied.connect(_secondary)
	line_mat.shader = S_LINE
	body_mat.shader = S_BODY
	body_mat.next_pass = line_mat
	face_mat.shader = S_FACE
	model.find_child("SuperHero_Male", true, false).material_override = body_mat
	var holder := _holder("Head")
	var f := MeshInstance3D.new()
	f.mesh = FACE
	f.material_override = face_mat
	f.position.z = 0.002
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(f)
	holder.get_parent().set_meta("fixed", true)
	face_node = f

	collision_layer = 8          # lutadores
	collision_mask = 1 | 2 | 4 | 8   # construções, árvores, pedras e outros lutadores
	var cs := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.8
	cs.shape = shape
	cs.position.y = 0.9
	add_child(cs)

	var body: MeshInstance3D = model.find_child("SuperHero_Male", true, false)
	body_mi = body
	rough = body.mesh
	for i in 2:
		var c := MeshInstance3D.new()
		c.skin = body.skin
		c.extra_cull_margin = 0.5
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = S_CLOTH
		var l := ShaderMaterial.new()
		l.shader = S_CLOTH_LINE
		m.next_pass = l
		c.material_override = m
		c.visible = false          # presa ao esqueleto e sem malha, ela não pode aparecer: estraga a lista de peças do motor e o jogo fecha
		body.get_parent().add_child(c)
		c.skeleton = c.get_path_to(skeleton)
		cloth.append(c)


# nomes que este tipo de personagem usa; vazio = todos. Menos animação = aparece sem travar
func anim_set() -> Array:
	return []


static var subsets := {}


static func _subset(lib: AnimationLibrary, want: Array) -> AnimationLibrary:
	if want.is_empty():
		return lib
	var k := "%d:%d" % [lib.get_instance_id(), want.hash()]
	if not subsets.has(k):
		var out := AnimationLibrary.new()
		for n in want:
			if lib.has_animation(n):
				out.add_animation(n, lib.get_animation(n))
		subsets[k] = out
	return subsets[k]


# cabeça do corpo novo: um pouco menor e mais baixa; o que foi feito para a antiga vem junto
const CABECA_NOVA := Transform3D(Basis(Vector3(0.95, 0, 0), Vector3(0, 0.95, 0), Vector3(0, 0, 0.95)), Vector3(0, 1.69 - 1.73 * 0.95, -0.030 + 0.006 * 0.95))
var novo := false
var an_mulher := false

func _holder(bone: String, cru := false) -> Node3D:
	var b := skeleton.find_bone(bone)
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skeleton.add_child(att)
	var h := Node3D.new()
	h.transform = skeleton.get_bone_global_rest(b).affine_inverse()
	if novo and bone == "Head" and not cru:
		h.transform = h.transform * CABECA_NOVA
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


# ombro mais estreito e quadril um pouco mais aberto: muda o osso, a roupa acompanha
const SMOOTH = preload("res://models/corpo_liso.res")
var body_mi: MeshInstance3D
var rough: Mesh
var stoop := 0.0
var coat := 0.0

func _frame_bones(woman: bool, slim := 0.0) -> void:
	# cabeça um tiquinho maior em mulher e em gente de idade: o corpo encolhe, a cabeça não
	skeleton.set_bone_pose_scale(skeleton.find_bone("Head"), Vector3.ONE * (1.0 + (0.035 if woman else 0.0) + 0.045 * stoop))
	for q in [["clavicle_l", 1.0], ["clavicle_r", 1.0], ["upperarm_l", 0.79], ["upperarm_r", 0.79], ["thigh_l", 1.05], ["thigh_r", 1.05]]:
		var i := skeleton.find_bone(q[0])
		if i < 0:
			continue
		var o: Vector3 = skeleton.get_bone_rest(i).origin
		skeleton.set_bone_pose_position(i, o * (float(q[1] if woman else 1.0) * (1.0 - 0.08 * stoop) * (1.0 - (0.10 if woman else 0.16) * slim if q[0].begins_with("upperarm") else 1.0)))


# aplica a aparência escolhida no menu
func apply_look(d: Dictionary) -> void:
	d = Look.full(d.duplicate())
	if int(d.get("auto", 0)) == 1:
		Look.traje(d)
	novo = int(d["base"]) == 1
	# corpo ou roupa mudou com os braços cruzados: a mão mede de novo
	acerto = []
	cint_n = 0
	dq_quieto = {"l": [0, 0, 0, 0], "r": [0, 0, 0, 0]}
	medidas_ch = str(d.get("luva", 0))
	for k in Look.MEDIDA:
		medidas_ch += "," + str(d.get(k, 5))
	an_mulher = int(d["sex"]) == 1
	mood = Look.MOOD[d["mood"]]
	for c in skeleton.get_children():
		if c is BoneAttachment3D and not c.has_meta("fixed"):
			c.queue_free()
	hair_mats.clear()
	for x in panos:
		x.queue_free()
	panos.clear()
	for x in tails:
		x.queue_free()
	tails.clear()
	for x in extras:
		x.queue_free()
	extras.clear()
	tone = [1.12, 1.0, 0.92, 0.8][d["build"]] * float([0.86, 1.0, 1.24][d["voice"]]) * float({"Rochoso": 0.85, "Autômato": 0.88, "Astral": 1.1, "Ferino": 1.05}.get(d["race"], 1.0))
	tone *= 1.0 + 0.032 * (float(d.get("tom", 5)) - 5.0)
	var hairc: Color = Look.cor(d, "hairc")
	var skin: Color = Look.cor(d, "skin")
	var suit: Array = [Look.cor(d, "c1"), Look.cor(d, "c2"), Look.cor(d, "c3")]
	body_mat.set_shader_parameter("cut", float(d["cut"]))
	face_mat.set_shader_parameter("beard", float(d["beard"]))
	face_mat.set_shader_parameter("skin", skin)
	body_mat.set_shader_parameter("skin", skin)
	body_mat.set_shader_parameter("suit", suit[0])
	body_mat.set_shader_parameter("detail", suit[1])
	body_mat.set_shader_parameter("accent", suit[2])
	var es: Array = Look.EYE_SHAPE[d["eyes"]]
	var woman: bool = d["sex"] == 1
	var mold: Array = Look.FACE_MOLD[d["face"]]
	for x in [body_mat, line_mat, face_mat, cloth[0].material_override, cloth[0].material_override.next_pass, cloth[1].material_override, cloth[1].material_override.next_pass]:
		if x == null:
			continue
		x.set_shader_parameter("fem", 1.0 if woman else 0.0)
		x.set_shader_parameter("fem_top", 1.0 if woman and x == body_mat else 0.0)
		x.set_shader_parameter("mold", (mold[0] as Vector4) + Vector4(0.015, 0.013, -0.002, 0.001) * minf(Look.shape(d).z, 1.4) + Vector4(-0.009, -0.003, 0.0, -0.002) * maxf(Look.shape(d).x - 0.6, 0.0))
		x.set_shader_parameter("corpo", Look.shape(d))
	var skinned: MeshInstance3D = body_mi
	skinned.mesh = SMOOTH if d["corpo"] > 0 else rough
	stoop = (Look.BODY_SHAPE[d["corpo"]][0] as Vector4).w
	face_mat.set_shader_parameter("age", mold[1])
	for b in inner.get("balls", []):
		b.queue_free()
	if inner.has("all"):
		inner["all"].queue_free()
	inner = {}
	inner_t = 0.0
	_frame_bones(woman, minf(Look.shape(d).x, 1.0))
	var eb: Vector4 = es[1]
	face_mat.set_shader_parameter("eye_a", es[0] + (Vector4(0.0003, 0.0011, 0.0004, 0.01) if woman else Vector4.ZERO))
	face_mat.set_shader_parameter("eye_b", Vector4(eb.x * 1.04, eb.y * 1.05, eb.z, maxf(eb.w * 1.3, 1.3)) if woman else eb)
	face_mat.set_shader_parameter("shine", 1.0 if d["eyes"] == 2 else 0.0)
	eyes_lit = d["eyes"] == 2
	form = 0
	rise = 0.0
	hair_node = null
	base_hair = hairc
	base_iris = Look.cor(d, "iris")
	base_iris2 = Look.cor(d, "iris2", base_iris)
	face_mat.set_shader_parameter("iris2", base_iris2)
	base_tip = Look.cor(d, "tipc", Color(0, 0, 0, 0))
	face_mat.set_shader_parameter("brow_a", Look.BROW_SHAPE[mini(d["brows"], 6)] * (Vector4(0.74, 1.0, 1.03, 0.96) if woman else Vector4.ONE))
	face_mat.set_shader_parameter("nose", float(d["nose"]))
	body_mat.set_shader_parameter("larga", 1.14 if d["mouth"] == 3 else (0.86 if d["mouth"] == 2 else 1.0))
	face_mat.set_shader_parameter("lips", 1.0 if woman and d["mouth"] == 0 else float(d["mouth"]))
	face_now.clear()
	face_mat.set_shader_parameter("brow", hairc.darkened(0.45))
	face_mat.set_shader_parameter("iris", base_iris)
	face_mat.set_shader_parameter("marks", float(d["marks"]))
	face_mat.set_shader_parameter("mark_color", suit[2] if d["marks"] in [3, 5] else skin.darkened(0.7) if d["marks"] == 9 else Color(0.72, 0.36, 0.34).lerp(skin, 0.25) if d["marks"] in [1, 6, 7, 8] else skin.darkened(0.45))
	for i in 2:
		if i == 1 or d["cut"] != 5:
			cloth[i].mesh = load("res://models/roupas/%d_%s.res" % [d["cut"], ["cima", "baixo"][i]])
			cloth[i].visible = true
		var m: ShaderMaterial = cloth[i].material_override
		for x in [m, m.next_pass]:
			if x == null:
				continue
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
	line_mat.set_shader_parameter("cut", float(d["cut"]))
	model.scale = Vector3.ONE * Look.cm(d) / 180.0
	body_mat.set_shader_parameter("pattern", {"Rochoso": 1.0, "Autômato": 2.0, "Abissal": 3.0}.get(d["race"], 0.0))
	var style: String = Look.HAIRS[d["hair"]]
	if woman and d["beard"] > 0:
		face_mat.set_shader_parameter("beard", 0.0)
	thick = [0.024, 0.032, 0.024, 0.017, 0.014, 0.0, 0.032, 0.028][d["cut"]] * 0.9 + 0.012 + maxf(bulk, 0.0)
	leg_thick = [0.050, 0.062, 0.052, 0.036, 0.024, 0.078, 0.062, 0.050][d["cut"]] * 0.85 + 0.008 + maxf(bulk, 0.0)
	if novo:
		thick = 0.020 + maxf(bulk, 0.0)
		leg_thick = 0.045 if d["baixo"] in [1, 3] else 0.030
		# a ponta da faixa só aparece quando a blusa não cobre a cintura
		if int(d["faixa"]) > 0 and int(d["aba"]) == 0 and int(d["cima"]) in [0, 1, 5, 6, 10, 16, 17]:
			for k in 2:
				_ribbon("pelvis", Vector3(0.070 + 0.040 * k, 1.078, 0.095 + thick * 0.8), Vector3(0, 0, 1), Vector3(1, 0, 0), 0.30 - 0.07 * k, 0.034, suit[2].darkened(0.10), suit[1])
	else:
		_hanging(d["cut"], suit)
	coat = 1.0 if d["acc"] in [1, 5, 7] or Look.ACESS.find("Capuz") in [int(d["acess"]), int(d.get("acess2", 0))] else 0.0
	if not style in ["Careca", "Raspado"] and not Anime.CABELOS.has(style):
		_hair(style, hairc, Look.cor(d, "tipc", Color(0, 0, 0, 0)))
	var capuz: bool = Look.ACESS[d["acess"]] == "Capuz" or Look.ACESS[int(d.get("acess2", 0))] == "Capuz"
	tem_capuz = capuz
	bufante = int(d.get("baixo", 0)) in [7, 8]
	capuz_m.clear()
	if not capuz:
		_extra(Look.EXTRAS[d["extra"]], hairc, skin, suit[2])
	var ja: Array = skeleton.get_children()
	if not capuz:
		_tail(Look.TAILS[Look.rabo(d)], hairc, skin)
	# o manto cobre o corpo todo: o que ele leva nas costas e o rabo ficam por baixo
	if not capuz:
		_accessory(Look.ACCS[d["acc"]], suit, skin)
	atras = skeleton.get_children().filter(func(n): return not n in ja)
	_trinket(Look.ACESS[d["acess"]], suit, skin)
	if int(d.get("acess2", 0)) > 0 and d.get("acess2", 0) != d["acess"]:
		_trinket(Look.ACESS[d["acess2"]], suit, skin)
	if int(d["base"]) == 1:
		if an == null:
			an = Anime.new(self)
		an.veste(d)
	elif an != null:
		an.limpa()
		an = null
		for x in [body_mi, cloth[1], face_node]:
			x.visible = true
		cloth[0].visible = d["cut"] != 5
		_frame_bones(woman, minf(Look.shape(d).x, 1.0))
	if tem_capuz:
		Capuz.recolhe(self)
	aura_b = Color(0, 0, 0, 0) if d["aura2"] == 0 else Look.AURAS[d["aura2"] - 1]
	embers = d["aurat"] == 2
	if ki_fx:
		ki_fx.color(ki_color)
	# o cabelo pode chegar um instante depois
	Sombra.poe.call_deferred(model)


func _accessory(kind: String, suit: Array, _skin: Color) -> void:
	match kind:
		"Capa curta":
			_cape(suit[2], suit[1], -0.235, 0.235, 1.02)
		"Manto de um ombro":
			_cape(suit[1], suit[2], -0.02, 0.24, 0.66)
			_shoulder(1.0, suit[2], suit[1])
		"Cachecol":
			_scarf(suit[2])
		"Ombreiras":
			_shoulder(1.0, suit[1], suit[2])
			_shoulder(-1.0, suit[1], suit[2])
		"Faixa na testa":
			var h := _holder("Head")
			var band := TorusMesh.new()
			band.inner_radius = 0.083
			band.outer_radius = 0.104
			band.rings = 24
			band.ring_segments = 6
			var b := _part(h, band, _plain(suit[2], 0.0, false, 0.0))
			b.position = Vector3(0, 1.758, -0.004)
			b.scale = Vector3(1.02, 1.9, 1.17)
			b.rotation.x = -0.12
			for k in 2:
				_ribbon("Head", Vector3(0.014 - 0.028 * k, 1.755, -0.14), Vector3(0.1 - 0.2 * k, 0, -1).normalized(), Vector3(0.7, 0, 0.7 - 1.4 * k), 0.34 - 0.06 * k, 0.04, suit[2], suit[2])
		"Mochila":
			var h := _holder("spine_03")
			var bx := CapsuleMesh.new()
			bx.radius = 0.12
			bx.height = 0.36
			var p := _part(h, bx, _plain(suit[1], 0.0, false, 0.0))
			p.position = Vector3(0, 1.27, -0.258 - thick)
			_skinned("alcas", suit[1].darkened(0.25), suit[1])
			p.scale = Vector3(1.25, 1.0, 0.8)
			var roll := CylinderMesh.new()
			roll.top_radius = 0.055
			roll.bottom_radius = 0.055
			roll.height = 0.38
			roll.radial_segments = 10
			var r := _part(h, roll, _plain(suit[2], 0.0, false, 0.0))
			r.position = Vector3(0, 1.475, -0.262 - thick)
			r.rotation.z = PI * 0.5
		"Nada":
			pass
		_:
			_acc2(kind, suit)


# enfeite no rosto, na orelha ou no pescoço
var atras: Array = []        # rabo e o que vai nas costas: somem enquanto se escolhe o desenho das costas
func mostra_costas(livre: bool) -> void:
	for n in atras + tails + (an.cabelos if an else []):
		if is_instance_valid(n):
			n.visible = not livre


func _trinket(kind: String, suit: Array, skin: Color) -> void:
	if kind == "Nada":
		return
	if kind == "Capuz":
		var mt = Manto.new()
		add_child(mt)
		mt.veste(self)
		panos.append(mt)
		return
	var h := _holder("spine_03" if kind.begins_with("Colar") else "Head")
	var solid := func(c: Color) -> Material: return _plain(c, 0.0, false, 0.0)
	var ball := func(at: Vector3, r: Vector3, c: Color) -> MeshInstance3D:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 14
		s.rings = 7
		var p := _part(h, s, solid.call(c))
		p.position = at
		p.scale = r
		return p
	var ring := func(at: Vector3, r: float, w: float, c: Color) -> MeshInstance3D:
		var t := TorusMesh.new()
		t.inner_radius = r - w
		t.outer_radius = r + w
		t.rings = 20
		t.ring_segments = 6
		var p := _part(h, t, solid.call(c))
		p.position = at
		return p
	var box := func(at: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
		var b := BoxMesh.new()
		b.size = s
		var p := _part(h, b, solid.call(c))
		p.position = at
		return p
	var dark := Color(0.07, 0.07, 0.10)
	var gold := Color(1.0, 0.80, 0.28)
	match kind:
		"Óculos escuros":
			for x in [-1.0, 1.0]:
				var l: MeshInstance3D = ball.call(Vector3(0.0345 * x, 1.690, 0.098), Vector3(0.029, 0.021, 0.012), dark)
				l.rotation.y = 0.30 * x
				box.call(Vector3(0.079 * x, 1.694, 0.045), Vector3(0.006, 0.007, 0.10), dark)
			box.call(Vector3(0, 1.696, 0.112), Vector3(0.018, 0.005, 0.006), dark)
		"Óculos de piloto":
			var strap: MeshInstance3D = ring.call(Vector3(0, 1.762, -0.004), 0.112, 0.010, Color(0.30, 0.20, 0.14))
			strap.scale = Vector3(1.03, 1.3, 1.15)
			strap.rotation.x = -0.16
			for x in [-1.0, 1.0]:
				var r: MeshInstance3D = ring.call(Vector3(0.037 * x, 1.782, 0.122), 0.026, 0.006, gold)
				r.rotation = Vector3(PI * 0.5 - 0.35, 0.0, -0.30 * x)
				var l: MeshInstance3D = ball.call(Vector3(0.037 * x, 1.782, 0.121), Vector3(0.024, 0.024, 0.010), suit[2].lightened(0.35))
				l.rotation = Vector3(-0.35, 0.30 * x, 0)
		"Máscara":
			var m: MeshInstance3D = ball.call(Vector3(0, 1.622, 0.034), Vector3(0.084, 0.060, 0.092), dark.lightened(0.10))
			m.rotation.x = 0.10
			for x in [-1.0, 1.0]:
				box.call(Vector3(0.068 * x, 1.650, 0.025), Vector3(0.012, 0.010, 0.085), dark.lightened(0.05))
				ball.call(Vector3(0.042 * x, 1.612, 0.106), Vector3(0.007, 0.007, 0.006), suit[2])
		"Pano no rosto":
			ball.call(Vector3(0, 1.612, 0.030), Vector3(0.086, 0.062, 0.094), suit[1])
			_ribbon("Head", Vector3(0.0, 1.625, -0.105), Vector3(0, 0, -1), Vector3(1, 0, 0), 0.22, 0.07, suit[1], suit[1].darkened(0.3))
		"Chapéu de palha":
			var straw := Color(0.93, 0.78, 0.42)
			var brim := CylinderMesh.new()
			brim.top_radius = 0.10
			brim.bottom_radius = 0.225
			brim.height = 0.045
			brim.radial_segments = 26
			var b := _part(h, brim, solid.call(straw))
			b.position = Vector3(0, 1.802, -0.012)
			b.rotation.x = -0.10
			var top: MeshInstance3D = ball.call(Vector3(0, 1.822, -0.014), Vector3(0.116, 0.112, 0.126), straw)
			top.rotation.x = -0.10
			var bn: MeshInstance3D = ring.call(Vector3(0, 1.832, -0.014), 0.110, 0.010, suit[1])
			bn.scale = Vector3(1.0, 1.5, 1.08)
			bn.rotation.x = -0.10
		"Brincos":
			for x in [-1.0, 1.0]:
				ball.call(Vector3(0.090 * x, 1.640, 0.0), Vector3(0.006, 0.006, 0.006), gold)
				ball.call(Vector3(0.091 * x, 1.618, 0.0), Vector3(0.008, 0.016, 0.008), suit[2])
		"Argolas":
			for x in [-1.0, 1.0]:
				var r: MeshInstance3D = ring.call(Vector3(0.092 * x, 1.620, 0.0), 0.021, 0.0032, gold)
				r.rotation = Vector3(0, 0, PI * 0.5)
		"Fones":
			var band: MeshInstance3D = ring.call(Vector3(0, 1.725, -0.012), 0.116, 0.009, dark)
			band.rotation.x = PI * 0.5
			band.scale = Vector3(0.93, 1.5, 1.04)
			for x in [-1.0, 1.0]:
				ball.call(Vector3(0.101 * x, 1.680, -0.006), Vector3(0.018, 0.036, 0.036), suit[1])
				ball.call(Vector3(0.112 * x, 1.680, -0.006), Vector3(0.012, 0.022, 0.022), suit[2])
		"Tiara":
			var t: MeshInstance3D = ring.call(Vector3(0, 1.768, 0.0), 0.110, 0.006, gold)
			t.scale = Vector3(1.03, 1.0, 1.16)
			t.rotation.x = -0.12
			for i in 5:
				var a := (i - 2) * 0.33
				ball.call(Vector3(sin(a) * 0.112, 1.784 + 0.010 * (2 - absi(i - 2)), cos(a) * 0.127), Vector3(0.007, 0.014 + 0.006 * (2 - absi(i - 2)), 0.006), suit[2] if i == 2 else gold)
		"Tapa-olho":
			var l: MeshInstance3D = ball.call(Vector3(0.0345, 1.689, 0.095), Vector3(0.026, 0.024, 0.013), dark)
			l.rotation.y = 0.30
			var r: MeshInstance3D = ring.call(Vector3(0, 1.716, -0.004), 0.096, 0.004, dark)
			r.scale = Vector3(1.03, 1.0, 1.13)
			r.rotation = Vector3(0.10, 0, -0.30)
		"Viseira":
			var g: MeshInstance3D = ball.call(Vector3(0, 1.692, 0.032), Vector3(0.104, 0.024, 0.100), suit[2].lightened(0.15))
			g.rotation.x = -0.05
			for x in [-1.0, 1.0]:
				ball.call(Vector3(0.104 * x, 1.690, 0.005), Vector3(0.014, 0.026, 0.026), dark.lightened(0.15))
		"Curativo":
			var c: MeshInstance3D = box.call(Vector3(0, 1.664, 0.118), Vector3(0.034, 0.012, 0.004), Color(0.95, 0.80, 0.62) if skin.get_luminance() < 0.55 else Color(0.80, 0.50, 0.32))
			c.rotation = Vector3(-0.15, 0, 0.10)
		"Palito na boca":
			_palito()
		"Colar de contas":
			for i in 22:
				var a := TAU * i / 22.0
				ball.call(Vector3(sin(a) * (0.118 + thick * 0.6), 1.522 - 0.105 * pow(cos(a) * 0.5 + 0.5, 1.4), -0.030 + cos(a) * (0.112 + thick * 1.35 + 0.025 * maxf(cos(a), 0.0))), Vector3.ONE * (0.019 if i == 0 else 0.014), suit[2] if i % 5 == 0 else Color(0.45, 0.22, 0.14))
		"Colar de presas":
			var r: MeshInstance3D = ring.call(Vector3(0, 1.488, -0.018), 0.110 + thick * 0.6, 0.004, dark)
			r.rotation.x = 0.36
			for i in 5:
				var a := (i - 2) * 0.30
				var c := CylinderMesh.new()
				c.top_radius = 0.009
				c.bottom_radius = 0.0
				c.height = 0.040 + 0.010 * (2 - absi(i - 2))
				c.radial_segments = 8
				var p := _part(h, c, solid.call(Color(0.96, 0.93, 0.84)))
				p.position = Vector3(sin(a) * (0.112 + thick * 0.6), 1.424, -0.018 + cos(a) * (0.112 + thick * 0.9))
		_:
			_enf2(kind, suit, h, ball, ring, box)


# ombreira: presa na clavícula, por fora da manga
func _shoulder(sg: float, color: Color, trim: Color) -> void:
	var r := (0.080 if novo else 0.128) + thick * 1.1
	var m := _part(_holder("clavicle_l" if sg > 0.0 else "clavicle_r"), _dome(r), _plain(color, 0.0, false, 0.0))
	m.position = Vector3((0.185 if novo and an_mulher else 0.225) * sg, 1.452, -0.062)
	m.rotation.z = -0.62 * sg
	m.scale = Vector3(1.0, 0.92, 1.04)
	var rim := TorusMesh.new()
	rim.inner_radius = r * 0.94
	rim.outer_radius = r * 1.1
	rim.rings = 22
	rim.ring_segments = 6
	_part(m, rim, _plain(trim, 0.0, false, 0.0))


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
	p.stiff = 0.035
	p.mat.set_shader_parameter("ink_w", 0.55)
	p.pad = 0.03 if bone == "pelvis" else 0.012


# saia da túnica, abas do colete, pontas da faixa: o que cada corte tem de pendurado
func _hanging(cut: int, suit: Array) -> void:
	var hip := maxf(0.0, thick - 0.012)       # cintura mais larga em porte maior
	var out := Vector3(0, 0, hip)
	# aba reta: tira larga que cai do cinto, com os lados abertos
	var flap := func(y: float, length: float, w0: float, w1: float, back: float, color: Color, trim: Color):
		var rows: Array = []
		for j in 7:
			var t := j / 6.0
			var row: Array = []
			for i in 5:
				var x := lerpf(-1.0, 1.0, i / 4.0) * lerpf(w0, w1, t) * back
				var z := sqrt(maxf(0.0, 1.0 - pow(x / 0.215, 2.0))) * (0.142 + hip + 0.012 + 0.02 * minf(t * 4.0, 1.0))
				row.append(Vector3(x, y - length * t, z * back - 0.027))
			rows.append(row)
		var p = _pano("pelvis", rows, false, color, trim)
		p.stiff = 0.11
		p.light = 0.3
		p.shrink = 0.97
		p.side = back
		p.wall = 0.115
		p.roof = y
		p.pad = 0.006
	match cut:
		0:
			_ribbon("pelvis", Vector3(0.11, 0.99, 0.115) + out, Vector3(0.3, 0, 1).normalized(), Vector3(1, 0, -0.3).normalized(), 0.36, 0.055, suit[1], suit[2])
			_ribbon("pelvis", Vector3(0.145, 0.99, 0.09) + out, Vector3(0.5, 0, 1).normalized(), Vector3(1, 0, -0.5).normalized(), 0.28, 0.05, suit[1], suit[2])
		1:
			# cauda do colete: uma aba comprida atrás, saindo de dentro da barra
			flap.call(0.93, 0.50, 0.150, 0.165, -1.0, suit[0], suit[2])
		3:
			for s in [1.0, -1.0]:
				var rows: Array = []
				for j in 5:
					var t := j / 4.0
					rows.append([Vector3(-0.075, 0.985 - 0.4 * t, (0.132 + hip + 0.05 * t) * s - 0.02), Vector3(0, 0.985 - 0.42 * t, (0.142 + hip + 0.05 * t) * s - 0.02), Vector3(0.075, 0.985 - 0.4 * t, (0.132 + hip + 0.05 * t) * s - 0.02)])
				_pano("pelvis", rows, false, suit[0], suit[2])
		5:
			_ribbon("pelvis", Vector3(0.12, 1.0, 0.105) + out, Vector3(0.3, 0, 1).normalized(), Vector3(1, 0, -0.3).normalized(), 0.46, 0.07, suit[2], suit[1])
			_ribbon("pelvis", Vector3(0.155, 1.0, 0.075) + out, Vector3(0.6, 0, 1).normalized(), Vector3(1, 0, -0.6).normalized(), 0.36, 0.06, suit[2], suit[1])
		6:
			flap.call(0.965, 0.52, 0.105, 0.125, 1.0, suit[0], suit[2])
			flap.call(0.965, 0.54, 0.125, 0.145, -1.0, suit[0], suit[2])
			_ribbon("pelvis", Vector3(-0.05, 0.99, 0.15) + out, Vector3(0, 0, 1), Vector3(1, 0, 0), 0.42, 0.055, suit[1], suit[2])
			panos[-1].pad = 0.075


# ponto da pele do ombro onde a capa se prende, com os ossos que movem aquela pele
func _yoke(x: float, row: int) -> Array:
	var u := minf(absf(x), 0.1649) / Ombro.STEP
	var i := int(u)
	var a: Array = Ombro.P[i * 3 + row]
	var b: Array = Ombro.P[mini(i + 1, 11) * 3 + row]
	var t := u - i
	var p: Vector3 = a[0].lerp(b[0], t) + a[1].lerp(b[1], t).normalized() * (thick + 0.010)
	var near: Array = a if t < 0.5 else b
	var bones: Array = near[2]
	if x < 0.0:
		p.x = -p.x
		bones = bones.map(func(o): return o + 24 if o >= 7 and o <= 10 else (o - 24 if o >= 31 and o <= 34 else o))
	return [bones, near[3], p]


# capa: veste os ombros da frente até as costas, presa por broches, e dali cai reta pelo peso.
# Com cauda, ela tem uma fenda no meio por onde a cauda passa
func _cape(color: Color, trim: Color, x0: float, x1: float, length: float) -> void:
	var slit := not tails.is_empty() and x0 < 0.0 and x1 > 0.0
	var lim := 0.128 if novo and an_mulher else 0.165
	x0 = maxf(x0, -lim)
	x1 = minf(x1, lim)
	var parts: Array = [[x1, 0.0], [0.0, x0]] if slit else [[x1, x0]]
	var prev = null
	for q in parts:
		var nx := 4 if slit else 7
		var rows: Array = []
		var pin: Array = []
		for j in 8:
			var row: Array = []
			for i in nx:
				var x := lerpf(q[0], q[1], float(i) / (nx - 1))
				if j < 3:
					var y := _yoke(x, j)
					pin.append(y)
					row.append(y[2])
				else:
					var t := (j - 2) / 5.0
					var top: Vector3 = _yoke(x, 2)[2]
					row.append(Vector3(x * (1.15 + 0.55 * t), top.y - (length - 0.08) * t, minf(top.z, -0.186 - thick) - 0.01 * t))
			rows.append(row)
		var p = _pano("spine_03", rows, false, color, trim)
		p.pin = pin
		p.stiff = 0.0
		p.chest = true
		p.fix = 3
		p.light = 0.6
		p.side = -1.0
		p.wall = 0.172 + thick
		p.roof = 1.50
		p.shrink = 0.9
		if slit:
			p.half = 1.0 if prev == null else -1.0
			p.mat.set_shader_parameter("seam", 1.0 if prev == null else -1.0)
			p.mat.set_shader_parameter("seam_v", 4.4 / 7.0)
			if prev:
				p.twin = prev
				p.sewn = 5
			prev = p
	if x0 < 0.0 and x1 > 0.1 and x0 < -0.1 and not novo:
		_skinned("capa", trim, trim.lightened(0.2))


# peça pronta costurada na pele (gola e broches da capa, alças da mochila)
func _skinned(what: String, color: Color, color2: Color) -> void:
	var body: MeshInstance3D = model.find_child("SuperHero_Male", true, false)
	var c := MeshInstance3D.new()
	c.mesh = load("res://models/roupas/%s_%s.res" % [what, "nu" if thick < 0.016 else "vestido"])
	c.skin = body.skin
	c.extra_cull_margin = 0.5
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.material_override = _plain(color, 0.0, false, 0.0)
	body.get_parent().add_child(c)
	c.skeleton = c.get_path_to(skeleton)
	c.set_meta("extra", true)
	extras.append(c)


func _hair(style: String, color: Color, tip := Color(0, 0, 0, 0)) -> void:
	var h := _holder("Head")
	var m := ShaderMaterial.new()
	m.shader = S_HAIR
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("tip", Color(tip.r, tip.g, tip.b, tip.a))
	m.set_shader_parameter("buzz", 1.0 if style == "Raspado" else 0.0)
	var l := ShaderMaterial.new()
	l.shader = S_HAIR_LINE
	m.next_pass = l
	hair_mats.append(m)
	for x in [m, l]:
		x.set_shader_parameter("coat", coat)
	var mi := _part(h, Hair.mesh(style), m)
	mi.extra_cull_margin = 0.5
	hair_node = mi
	hair_style = style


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
			_pedras(skin)
		"Nada":
			pass
		_:
			_extra2(kind, hairc, skin, accent)


# pedra que nasce do crânio: lascas facetadas com a raiz enterrada, em anel na linha do cabelo e uma crista no meio
func _pedras(skin: Color) -> void:
	var h := _holder("Head", novo)
	var c := Vector3(0, 1.692, -0.026) if novo else Vector3(0, 1.70, 0.0)
	var raio := Vector3(0.080, 0.088, 0.096) if novo else Vector3(0.085, 0.10, 0.09)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var l: Array = []      # [giro em volta, altura (0 lado, 1 topo), comprimento, grossura]
	for i in 11:
		var a := TAU * i / 11.0
		var frente := maxf(cos(a), 0.0)
		l.append([a, 0.40 + 0.10 * frente + rng.randf_range(-0.03, 0.03), (0.078 if i % 2 == 0 else 0.050) + 0.020 * frente, 0.024 if i % 2 == 0 else 0.018])
	for i in 4:
		l.append([0.0 if i < 2 else PI, [0.78, 0.96, 0.92, 0.72][i], [0.058, 0.080, 0.074, 0.056][i], 0.024])
	for i in 6:
		l.append([TAU * (i + 0.5) / 6.0, 0.72 + 0.05 * (i % 2), 0.034, 0.018])
	for q in l:
		var el: float = q[1] * PI * 0.5
		var d := Vector3(sin(q[0]) * cos(el), sin(el), cos(q[0]) * cos(el))
		var m := CylinderMesh.new()
		m.top_radius = 0.0012
		m.bottom_radius = q[3]
		m.height = q[2] + 0.022
		m.radial_segments = 5
		m.rings = 1
		var p := _part(h, _facetas(m), _plain(skin.darkened(rng.randf_range(0.10, 0.30)), 0.0, false, 0.0))
		# aponta para fora e um pouco para cima, como coisa que cresceu
		var up := (d + Vector3(0, 0.55, 0)).normalized()
		var lado := up.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		p.basis = Basis(lado, up, lado.cross(up)).rotated(up, rng.randf() * TAU)
		p.position = c + d * raio + up * (m.height * 0.5 - 0.022)


# cada face com a sua luz: pedra lascada, não cone liso
static func _facetas(m: Mesh) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.deindex()
	var a := st.commit_to_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var o := SurfaceTool.new()
	o.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, v.size() - 2, 3):
		var n := (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).normalized()
		for k in 3:
			o.set_normal(n)
			o.add_vertex(v[i + k])
	return o.commit()


# o resto do que vai na cabeça
func _extra2(kind: String, hairc: Color, _skin: Color, accent: Color) -> void:
	var h := _holder("Head")
	var ball := func(at: Vector3, r: Vector3, c: Color) -> MeshInstance3D:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 12
		s.rings = 6
		var p := _part(h, s, _plain(c, 0.0, false, 0.0))
		p.position = at
		p.scale = r
		return p
	match kind:
		"Orelhas de coelho":
			for x in [-1.0, 1.0]:
				var a: MeshInstance3D = ball.call(Vector3(0.052 * x, 1.975, -0.030), Vector3(0.030, 0.140, 0.016), hairc.lightened(0.05))
				a.rotation.z = -0.16 * x
				var b: MeshInstance3D = ball.call(Vector3(0.053 * x, 1.972, -0.018), Vector3(0.018, 0.108, 0.010), Color(0.98, 0.70, 0.72))
				b.rotation.z = -0.16 * x
				b.material_override.next_pass = null
		"Orelhas caídas":
			for x in [-1.0, 1.0]:
				var a: MeshInstance3D = ball.call(Vector3(0.128 * x, 1.735, -0.010), Vector3(0.024, 0.092, 0.046), hairc.darkened(0.12))
				a.rotation.z = 0.30 * x
		"Auréola":
			var t := TorusMesh.new()
			t.inner_radius = 0.088
			t.outer_radius = 0.104
			t.rings = 26
			t.ring_segments = 6
			var p := _part(h, t, _plain(Color(1.0, 0.92, 0.50), 0.0, false, 0.0))
			p.position = Vector3(0, 1.945, -0.02)
			p.rotation.x = -0.16
		"Chifre único":
			_locks_on("Head", [[Vector3(0, 1.80, 0.075), Vector3(0, 0.85, 0.75), Vector3.ZERO, 0.022, 0.20]], _plain(Color(0.97, 0.93, 0.86)), true)
		"Chifrinhos":
			_locks_on("Head", _pair([Vector3(0.048, 1.795, 0.050), Vector3(0.25, 0.95, 0.25), Vector3(-0.1, 0.1, 0.0), 0.018, 0.075]), _plain(accent), true)
		"Antenas":
			for x in [-1.0, 1.0]:
				for i in 14:
					var t := i / 13.0
					var p0 := Vector3((0.034 + 0.13 * t * t) * x, 1.815 + 0.21 * sin(t * 1.75), 0.045 + 0.10 * t * t)
					ball.call(p0, Vector3.ONE * (0.0060 if i < 13 else 0.019) * (1.0 if i < 13 else 1.0) + (Vector3(0, 0.008, 0) if i < 13 else Vector3.ZERO), hairc.darkened(0.3) if i < 13 else accent)
		"Chifres de carneiro":
			for x in [-1.0, 1.0]:
				for i in 9:
					var a := 0.5 + i * 0.52
					var r := 0.074 - 0.0045 * i
					ball.call(Vector3((0.098 + 0.006 * i) * x, 1.735 + sin(a) * r, -0.020 - cos(a) * r), Vector3.ONE * (0.034 - 0.0030 * i), Color(0.80, 0.72, 0.58).darkened(0.05 * (i % 2)))
		"Folhinha":
			_locks_on("Head", [[Vector3(0, 1.82, -0.01), Vector3(0.1, 1.0, 0.0), Vector3(0.0, 0.0, 0.1), 0.006, 0.09]], _plain(Color(0.30, 0.55, 0.22)), true)
			for x in [-1.0, 1.0]:
				var l: MeshInstance3D = ball.call(Vector3(0.036 * x + 0.010, 1.945, 0.0), Vector3(0.038, 0.007, 0.018), Color(0.40, 0.75, 0.28))
				l.rotation.z = 0.35 * x
		"Coroa de flores":
			for i in 14:
				var a := TAU * i / 14.0
				var c: Color = [Color(1.0, 0.55, 0.65), Color(1.0, 0.92, 0.95), Color(1.0, 0.82, 0.30), accent][i % 4]
				ball.call(Vector3(sin(a) * 0.110, 1.795 + 0.006 * sin(i * 2.3), -0.006 + cos(a) * 0.124), Vector3(0.022, 0.017, 0.022), c)
				if i % 2 == 0:
					var l: MeshInstance3D = ball.call(Vector3(sin(a + 0.2) * 0.114, 1.786, -0.006 + cos(a + 0.2) * 0.128), Vector3(0.020, 0.006, 0.010), Color(0.35, 0.62, 0.28))
					l.rotation.y = a


func _acc2(kind: String, suit: Array) -> void:
	match kind:
		"Capa longa":
			if tem_capuz:
				# com capuz a capa é a mesma peça, do mesmo pano
				var preto: Color = suit[2].lerp(Color(0.075, 0.07, 0.085), 0.93)
				_cape(preto, preto.lightened(0.10), -0.235, 0.235, 1.34)
			else:
				_cape(suit[2], suit[1], -0.235, 0.235, 1.34)
		"Cachecol longo":
			_scarf(suit[1])
			_ribbon("spine_03", Vector3(0.0, 1.545, -0.128 - thick * 0.6), Vector3(0, 0, -1), Vector3(1, 0, 0), 1.05, 0.13, suit[1], suit[2])
		"Asas de pena", "Asas de morcego":
			var pena := kind == "Asas de pena"
			for x in [-1.0, 1.0]:
				var l: Array = []
				var c: Color = suit[2] if pena else suit[1].darkened(0.25)
				if pena:
					for i in 11:
						var t := i / 10.0
						l.append([Vector3(0.05 + 0.42 * t, 1.40 + 0.20 * sin(t * 2.2), -0.15 - thick - 0.05 * t) * Vector3(x, 1, 1), Vector3(0.35 * x + 0.35 * x * t, -1.0 + 0.55 * t, -0.18), Vector3(0.05 * x, -0.2, 0), 0.060 - 0.018 * t, 0.34 + 0.22 * sin(t * 2.6)])
				else:
					# asa de couro: braço, três dedos e a pele esticada entre eles
					var o0 := Vector3(0.05 * x, 1.36, -0.15 - thick)
					var pu := Vector3(0.40 * x, 1.66, -0.26 - thick)
					var tip := [Vector3(0.92 * x, 1.50, -0.34 - thick), Vector3(0.74 * x, 1.10, -0.32 - thick), Vector3(0.44 * x, 0.92, -0.26 - thick), Vector3(0.10 * x, 1.00, -0.17 - thick)]
					l.append([o0, pu - o0, Vector3.ZERO, 0.026, o0.distance_to(pu) * 1.05])
					for q in tip.slice(0, 3):
						l.append([pu, q - pu, Vector3(0, -0.08, 0), 0.018, pu.distance_to(q) * 1.02])
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					for i in 3:
						var a: Vector3 = tip[i]
						var b: Vector3 = tip[i + 1]
						var ant := a
						for j in range(1, 7):
							var t := j / 6.0
							var e := a.lerp(b, t).lerp(pu, 0.24 * sin(PI * t))
							for v in [pu, ant, e, pu, e, ant]:
								st.add_vertex(v)
							ant = e
					for v in [o0, pu, tip[3], o0, tip[3], pu]:
						st.add_vertex(v)
					st.generate_normals()
					var pele := _part(_holder("spine_03"), st.commit(), _plain(suit[1].lightened(0.12), 0.0, false, 0.0))
					pele.material_override.next_pass = null
				_locks_on("spine_03", l, _plain(c))
		"Espada nas costas":
			var h := _holder("spine_03")
			var n := Node3D.new()
			h.add_child(n)
			n.position = Vector3(0, 1.30, -0.165 - thick)
			n.rotation.z = 0.72
			var cy := func(at: Vector3, r: float, hh: float, c: Color, sx := 1.0) -> void:
				var m := CylinderMesh.new()
				m.top_radius = r
				m.bottom_radius = r
				m.height = hh
				m.radial_segments = 10
				var p := _part(n, m, _plain(c, 0.0, false, 0.0))
				p.position = at
				p.scale = Vector3(sx, 1, 0.6)
			cy.call(Vector3(0, -0.10, 0), 0.026, 0.78, suit[1].darkened(0.3), 1.0)
			cy.call(Vector3(0, 0.31, 0), 0.050, 0.020, Color(1.0, 0.80, 0.28), 1.5)
			cy.call(Vector3(0, 0.43, 0), 0.018, 0.22, suit[2], 1.0)
			cy.call(Vector3(0, 0.55, 0), 0.026, 0.030, Color(1.0, 0.80, 0.28), 1.0)
		"Laço nas costas":
			var h := _holder("spine_01")
			for x in [-1.0, 1.0]:
				var s := SphereMesh.new()
				s.radius = 1.0
				s.height = 2.0
				s.radial_segments = 12
				s.rings = 6
				var p := _part(h, s, _plain(suit[2], 0.0, false, 0.0))
				p.position = Vector3(0.085 * x, 1.09, -0.165 - thick)
				p.scale = Vector3(0.095, 0.062, 0.030)
				p.rotation.z = 0.28 * x
			for k in 2:
				_ribbon("spine_01", Vector3(0.05 - 0.10 * k, 1.07, -0.165 - thick), Vector3(0, -0.2, -1), Vector3(1, 0, 0), 0.62, 0.085, suit[2], suit[1])
		"Bandeira nas costas":
			var h := _holder("spine_03")
			var m := CylinderMesh.new()
			m.top_radius = 0.009
			m.bottom_radius = 0.011
			m.height = 1.25
			m.radial_segments = 8
			var p := _part(h, m, _plain(Color(0.45, 0.32, 0.22), 0.0, false, 0.0))
			p.position = Vector3(0.0, 1.72, -0.165 - thick)
			_ribbon("spine_03", Vector3(0.0, 2.30, -0.175 - thick), Vector3(0, 0, -1), Vector3(0, 1, 0), 0.52, 0.30, suit[2], suit[1])


func _enf2(kind: String, suit: Array, h: Node3D, ball: Callable, ring: Callable, box: Callable) -> void:
	var dark := Color(0.07, 0.07, 0.10)
	var gold := Color(1.0, 0.80, 0.28)
	var cone := func(at: Vector3, r0: float, r1: float, hh: float, c: Color, n := 22) -> MeshInstance3D:
		var m := CylinderMesh.new()
		m.top_radius = r1
		m.bottom_radius = r0
		m.height = hh
		m.radial_segments = n
		var p := _part(h, m, _plain(c, 0.0, false, 0.0))
		p.position = at
		return p
	match kind:
		"Chapéu de bruxo":
			var b: MeshInstance3D = cone.call(Vector3(0, 1.800, -0.012), 0.235, 0.205, 0.018, suit[1])
			b.rotation.x = -0.12
			var a: MeshInstance3D = cone.call(Vector3(0, 1.880, -0.022), 0.122, 0.070, 0.150, suit[1])
			a.rotation.x = -0.14
			var c: MeshInstance3D = cone.call(Vector3(0.012, 2.005, -0.060), 0.070, 0.008, 0.150, suit[1])
			c.rotation = Vector3(-0.50, 0, -0.18)
			var f: MeshInstance3D = cone.call(Vector3(0, 1.826, -0.015), 0.125, 0.118, 0.034, suit[2])
			f.rotation.x = -0.14
			box.call(Vector3(0, 1.848, 0.106), Vector3(0.040, 0.034, 0.010), gold)
		"Boina":
			var a: MeshInstance3D = ball.call(Vector3(0.022, 1.832, -0.016), Vector3(0.142, 0.050, 0.146), suit[2])
			a.rotation = Vector3(-0.12, 0, -0.20)
			ball.call(Vector3(0.034, 1.884, -0.020), Vector3(0.008, 0.014, 0.008), suit[2].darkened(0.2))
		"Coroa":
			cone.call(Vector3(0, 1.836, -0.008), 0.094, 0.102, 0.040, gold)
			for i in 8:
				var a := TAU * i / 8.0
				var p: MeshInstance3D = cone.call(Vector3(sin(a) * 0.100, 1.874, -0.008 + cos(a) * 0.100), 0.018, 0.001, 0.046, gold, 5)
				p.rotation = Vector3(cos(a) * 0.12, 0, -sin(a) * 0.12)
				ball.call(Vector3(sin(a) * 0.102, 1.838, -0.008 + cos(a) * 0.102), Vector3.ONE * 0.008, suit[2] if i % 2 == 0 else Color(0.9, 0.95, 1.0))
		"Máscara de raposa":
			var m: MeshInstance3D = ball.call(Vector3(0.078, 1.775, 0.045), Vector3(0.056, 0.070, 0.026), Color(0.97, 0.95, 0.92))
			m.rotation = Vector3(0, 0.95, -0.15)
			for q in [[0.045, 0.075], [0.102, 0.010]]:
				var e: MeshInstance3D = cone.call(Vector3(q[0], 1.850, q[1]), 0.020, 0.001, 0.055, Color(0.97, 0.95, 0.92), 6)
				e.rotation.z = -0.1
			ball.call(Vector3(0.108, 1.752, 0.078), Vector3(0.015, 0.012, 0.018), Color(0.85, 0.15, 0.18))
			for q in [[0.080, 0.080], [0.112, 0.045]]:
				ball.call(Vector3(q[0], 1.785, q[1]), Vector3(0.013, 0.005, 0.013), Color(0.85, 0.15, 0.18))
		"Monóculo":
			var r: MeshInstance3D = ring.call(Vector3(0.0355, 1.690, 0.104), 0.025, 0.003, gold)
			r.rotation = Vector3(PI * 0.5, 0, -0.25)
			for i in 6:
				ball.call(Vector3(0.060 + 0.004 * i, 1.672 - 0.015 * i, 0.094 - 0.008 * i), Vector3.ONE * 0.0026, gold)
		"Flor no cabelo":
			for i in 6:
				var a := TAU * i / 6.0
				var p: MeshInstance3D = ball.call(Vector3(-0.100, 1.765 + sin(a) * 0.024, 0.032 + cos(a) * 0.024), Vector3(0.008, 0.019, 0.019), suit[2])
				p.rotation.x = a
			ball.call(Vector3(-0.107, 1.765, 0.032), Vector3(0.009, 0.012, 0.012), Color(1.0, 0.86, 0.35))
		"Fita no cabelo":
			for x in [-1.0, 1.0]:
				var p: MeshInstance3D = ball.call(Vector3(0.050 * x, 1.858, -0.055), Vector3(0.052, 0.034, 0.016), suit[2])
				p.rotation.z = 0.45 * x
			ball.call(Vector3(0, 1.850, -0.052), Vector3(0.016, 0.018, 0.016), suit[2].darkened(0.15))
		"Gorro":
			var a: MeshInstance3D = ball.call(Vector3(0, 1.792, -0.014), Vector3(0.120, 0.112, 0.130), suit[2])
			a.rotation.x = -0.12
			var b: MeshInstance3D = ring.call(Vector3(0, 1.782, -0.010), 0.112, 0.018, suit[2].lightened(0.18))
			b.scale = Vector3(1.02, 1.3, 1.12)
			b.rotation.x = -0.14
			ball.call(Vector3(0, 1.918, -0.030), Vector3.ONE * 0.030, suit[2].lightened(0.35))
		"Boné":
			var a: MeshInstance3D = ball.call(Vector3(0, 1.786, -0.012), Vector3(0.117, 0.098, 0.127), suit[1])
			a.rotation.x = -0.06
			var b: MeshInstance3D = ball.call(Vector3(0, 1.790, 0.135), Vector3(0.082, 0.009, 0.074), suit[2])
			b.rotation.x = 0.14
			ball.call(Vector3(0, 1.884, -0.014), Vector3(0.010, 0.006, 0.010), suit[2])
		"Óculos redondos", "Óculos de grau":
			var red := kind == "Óculos redondos"
			for x in [-1.0, 1.0]:
				var r: MeshInstance3D = ring.call(Vector3(0.0365 * x, 1.688, 0.104), 0.025, 0.0024, gold if red else dark)
				r.rotation = Vector3(PI * 0.5, 0, -0.22 * x)
				if not red:
					r.scale = Vector3(1.15, 1.6, 0.82)
				box.call(Vector3(0.082 * x, 1.692, 0.050), Vector3(0.004, 0.004, 0.10), gold if red else dark)
			box.call(Vector3(0, 1.692, 0.114), Vector3(0.022, 0.003, 0.004), gold if red else dark)
		"Piercing":
			ball.call(Vector3(-0.053, 1.727, 0.088), Vector3.ONE * 0.0040, Color(0.85, 0.88, 0.95))
			ball.call(Vector3(-0.056, 1.718, 0.086), Vector3.ONE * 0.0040, Color(0.85, 0.88, 0.95))
			for i in 3:
				ball.call(Vector3(-0.099, 1.700 - 0.016 * i, -0.010), Vector3.ONE * 0.0050, Color(0.85, 0.88, 0.95))


func _ears(color: Color) -> void:
	_locks_on("Head", [
		[Vector3(0.06, 1.79, -0.01), Vector3(0.45, 0.9, -0.05), Vector3(-0.1, 0.1, 0.1), 0.045, 0.15],
		[Vector3(-0.06, 1.79, -0.01), Vector3(-0.45, 0.9, -0.05), Vector3(0.1, 0.1, 0.1), 0.045, 0.15],
	], _plain(color.darkened(0.12)), true)


func _scarf(color: Color) -> void:
	var h := _holder("spine_03")
	var t := TorusMesh.new()
	t.inner_radius = 0.052 if novo else 0.07
	t.outer_radius = (0.098 if novo else 0.128) + thick * 0.4
	t.rings = 18
	t.ring_segments = 8
	var w := _part(h, t, _plain(color, 0.0, false, 0.0))
	w.position = Vector3(0, 1.538 + thick * 0.4, -0.036)
	w.rotation.x = 0.25
	if novo:
		# duas voltas desencontradas: pano enrolado, não boia
		w.position.y = 1.492
		w.scale = Vector3(1.0, 1.5, 1.0)
		var w2 := _part(h, t, _plain(color.darkened(0.12), 0.0, false, 0.0))
		w2.position = Vector3(0.006, 1.520, -0.040)
		w2.rotation = Vector3(0.10, 0.6, 0.14)
		w2.scale = Vector3(0.90, 1.3, 0.90)
	for k in 2:
		_ribbon("spine_03", Vector3(0.045 - 0.085 * k, 1.545, -0.128 - thick * 0.6), Vector3(0, 0, -1), Vector3(1, 0, 0.3 - 0.6 * k).normalized(), 0.62 - 0.12 * k, 0.1, color, color.darkened(0.3))
		panos[-1].chest = true
		panos[-1].side = -1.0
		panos[-1].wall = 0.12
		panos[-1].roof = 1.56


func _tail(kind: String, hairc: Color, skin: Color) -> void:
	var pts: Array = []
	var rad: Array = []
	var col := hairc
	match kind:
		"Comprido":
			# sai do fim da coluna, cai, e só a ponta sobe: rabo de quem se equilibra com ele
			pts = [Vector3(0, 1.0, -0.09), Vector3(0, 0.93, -0.25), Vector3(0.03, 0.78, -0.40), Vector3(0.07, 0.62, -0.54), Vector3(0.10, 0.56, -0.71), Vector3(0.10, 0.64, -0.86), Vector3(0.07, 0.79, -0.90), Vector3(0.03, 0.88, -0.83)]
			rad = [0.030, 0.037, 0.041, 0.042, 0.042, 0.041, 0.037, 0.010]
			col = hairc.darkened(0.30).lerp(Color(0.34, 0.20, 0.11), 0.40)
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
			_tail_mesh(pts, rad, col, [[0.1, 0.09], [0.25, 0.1], [0.4, 0.1], [0.55, 0.09], [0.7, 0.07], [0.84, 0.05]], hairc)
			return
		"Curto":
			pts = [Vector3(0, 1.0, -0.12), Vector3(0, 1.03, -0.19), Vector3(0, 1.07, -0.25), Vector3(0, 1.12, -0.29)]
			rad = [0.034, 0.044, 0.042, 0.012]
			col = hairc.darkened(0.30).lerp(Color(0.34, 0.20, 0.11), 0.40)
		"Dois rabos":
			_tail_mesh([Vector3(0.03, 0.98, -0.12), Vector3(0.14, 0.86, -0.32), Vector3(0.26, 0.9, -0.56), Vector3(0.34, 1.12, -0.7), Vector3(0.36, 1.36, -0.68)], [0.035, 0.06, 0.08, 0.07, 0.008], hairc)
			_tail_mesh([Vector3(-0.03, 0.98, -0.12), Vector3(-0.14, 0.86, -0.32), Vector3(-0.26, 0.9, -0.56), Vector3(-0.34, 1.12, -0.7), Vector3(-0.36, 1.36, -0.68)], [0.035, 0.06, 0.08, 0.07, 0.008], hairc)
			return
		_:
			return
	_tail_mesh(pts, rad, col)


func _tail_mesh(pts: Array, rad: Array, col: Color, spikes: Array = [], sc := Color.WHITE) -> void:
	var t = Cauda.new()
	add_child(t)
	t.setup(self, pts, rad, col, spikes, sc)
	tails.append(t)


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


# formas: o cabelo levanta e troca de cor, os olhos acendem, os raios correm no corpo
var form := 0
var rise := 0.0
var surge_now := 0.0
var hair_node: MeshInstance3D
var tem_capuz := false
const Capuz = preload("res://scripts/capuz.gd")
const Manto = preload("res://scripts/manto.gd")
var hair_style := ""
var base_hair := Color.BLACK
var base_tip := Color(0, 0, 0, 0)
var base_iris := Color.BLACK
var bolts: MeshInstance3D
var bolt_t := 0.0


# a cor da forma vem da aura escolhida; se já for a cor do cabelo, vira dourado
static func form_color(aura: Color, hair: Color) -> Color:
	var c := aura.lightened(0.28)
	return Color(1.0, 0.86, 0.30) if Vector3(c.r - hair.r, c.g - hair.g, c.b - hair.b).length() < 0.62 else c


func set_form(n: int, aura := Color(1.0, 0.8, 0.12)) -> void:
	form = n
	rise = [0.0, 0.7, 1.1, 0.4][n]
	if hair_node and is_instance_valid(hair_node):
		hair_node.mesh = Hair.mesh(hair_style if n == 0 else Hair.FORMS[n - 1])
		if tem_capuz:
			Capuz.recolhe(self)
	var c := form_color(aura, base_hair)
	var hair_c: Color = [base_hair, c, Color(0.97, 0.98, 1.0), Color(0.97, 0.98, 1.0)][n]
	var tip: Color = [base_tip, Color(1.0, 0.97, 0.72, 0.6), Color(c.r, c.g, c.b, 1.0), Color(0.86, 0.93, 1.0, 1.0)][n]
	for m in hair_mats:
		m.set_shader_parameter("buzz", 1.0 if n == 0 and hair_style == "Raspado" else 0.0)
		m.set_shader_parameter("color", hair_c)
		m.set_shader_parameter("tip", tip)
		m.set_shader_parameter("glow", Color(0, 0, 0, 0) if n == 0 else Color(hair_c.r, hair_c.g, hair_c.b, 0.22))
	face_mat.set_shader_parameter("brow", base_hair.darkened(0.45) if n == 0 else c.darkened(0.74))
	face_mat.set_shader_parameter("iris", base_iris if n == 0 else c)
	face_mat.set_shader_parameter("iris2", base_iris2 if n == 0 else c)
	if an:
		for q in an.olhos:
			q.set_shader_parameter("iris", base_iris if n == 0 else c)
			q.set_shader_parameter("iris2", base_iris2 if n == 0 else c)
	face_mat.set_shader_parameter("shine", 1.0 if eyes_lit else 0.0)
	if n == 0 and bolts:
		(bolts.mesh as ImmediateMesh).clear_surfaces()


# raios colados no corpo: nascem num membro e saltam para fora; poucos triângulos
func crackle(delta: float, power: float, color: Color) -> void:
	if bolts == null:
		bolts = MeshInstance3D.new()
		bolts.mesh = ImmediateMesh.new()
		bolts.top_level = true
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false
		bolts.material_override = m
		bolts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bolts)
		bolts.global_transform = Transform3D.IDENTITY
	bolt_t -= delta
	if bolt_t > 0.0:
		return
	bolt_t = randf_range(0.04, 0.075)
	var im: ImmediateMesh = bolts.mesh
	im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if power <= 0.0 or cam == null or randf() > 0.45 + power * 0.4:
		return
	bolts.global_transform = Transform3D(Basis.IDENTITY, global_position)
	var names := ["hand_l", "hand_r", "lowerarm_l", "lowerarm_r", "upperarm_l", "upperarm_r", "calf_l", "calf_r", "spine_03", "Head", "thigh_l", "foot_r"]
	for i in 1 + int(randf() * power * 4.0):
		var a: Vector3 = bone_at(names[randi() % names.size()]) - global_position
		var out := Vector3(randf() - 0.5, randf_range(-0.35, 0.6), randf() - 0.5).normalized()
		_bolt(im, a + out * 0.06, a + out * randf_range(0.35, 0.55 + power * 0.75), 0.010 + 0.010 * power, color, cam)


func _bolt(im: ImmediateMesh, a: Vector3, b: Vector3, w: float, color: Color, cam: Camera3D) -> void:
	var side := (b - a).cross(cam.global_transform.basis.z).normalized()
	w *= clampf(cam.global_position.distance_to(global_position) / 4.5, 0.32, 2.0)
	var pts := []
	for i in 7:
		var k := i / 6.0
		var p := a.lerp(b, k)
		if i > 0 and i < 6:
			p += (side * randf_range(-1, 1) + cam.global_transform.basis.z * randf_range(-0.5, 0.5)) * a.distance_to(b) * 0.17
		pts.append(p)
	# contorno na cor, miolo branco
	for lay in 2:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		im.surface_set_color(color if lay == 0 else Color.WHITE)
		for i in 7:
			var ww: float = w * (2.4 if lay == 0 else 1.0) * (1.0 - i / 6.6)
			var lift: Vector3 = cam.global_transform.basis.z * 0.012 * lay
			im.surface_add_vertex(pts[i] - side * ww + lift)
			im.surface_add_vertex(pts[i] + side * ww + lift)
		im.surface_end()


func hair_glow(c: Color) -> void:
	for m in hair_mats:
		m.set_shader_parameter("glow", c)


var base_iris2 := Color.BLACK
var aura_b := Color(0, 0, 0, 0)
var embers := false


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
	var k := Color(ki_color.r, ki_color.g, ki_color.b, minf(aura_size, 1.0) * 0.5)
	for m in [body_mat, cloth[0].material_override, cloth[1].material_override] + hair_mats + [face_mat]:
		m.set_shader_parameter("ki", k)
	if an:
		an.aura(k)
	for x in panos + tails:
		x.mat.set_shader_parameter("ki", k)


func effort(on: bool) -> void:
	feel = "effort" if on else ""


# rosto vivo: parte do jeito da pessoa e reage ao que acontece
var mood: Array = Look.MOOD[0]
var lip := Vector2(-1, 0)   # boca de quem está falando; x negativo = calado
var feel := ""              # effort, shout, hurt, talk, happy, focus; vazio = o jeito dela
var face_now: Array = []
var eyes_lit := false
var blink_t := 2.0
var micro_t := 3.0
var micro := [0.0, 0.0, 0.0, Vector2.ZERO]   # sobrancelha, sorriso de canto, pálpebra, olhar

const Boca3D = preload("res://scripts/boca3d.gd")
var face_node: MeshInstance3D
var inner := {}               # dentes, língua e globos: só existe em quem está perto da câmera
var inner_t := 0.0

# olho e boca de verdade de perto; de longe volta o desenho, que pesa nada
func _inner(delta: float) -> void:
	inner_t -= delta
	if inner_t <= 0.0:
		inner_t = 0.25
		var c := get_viewport().get_camera_3d()
		var near: bool = c != null and c.global_position.distance_to(global_position) * tan(deg_to_rad(c.fov * 0.5)) < 4.2
		if near and inner.is_empty():
			inner = Boca3D.build(face_node)
			for e in inner["eyes"]:
				for k in ["eye_a", "eye_b", "shine"]:
					e.set_shader_parameter(k, face_mat.get_shader_parameter(k))
		if not inner.is_empty():
			inner["on"] = near
			for b in inner["balls"]:
				b.visible = near
			for m in [face_mat, body_mat]:
				m.set_shader_parameter("buraco", 1.0 if near else 0.0)
			body_mat.set_shader_parameter("eye_a", face_mat.get_shader_parameter("eye_a"))
	if inner.is_empty() or not inner["on"]:
		if not inner.is_empty():
			inner["all"].visible = false
		return
	var op := bocav.x * (1.0 - bocav.w)
	inner["all"].visible = op > 0.04
	inner["mat"].set_shader_parameter("abertura", op)
	# dobradiça da mandíbula: na frente da orelha
	var hinge := Vector3(0, 1.655, 0.004)
	var jb := Basis(Vector3.RIGHT, 0.165 * op)
	inner["jaw"].transform = Transform3D(jb, hinge - jb * hinge + Vector3(0, 0, -0.001 * op))
	# língua: encosta atrás dos dentes no l, n, t, d; no resto descansa no assoalho
	var tn: Node3D = inner["tongue"]
	tn.position = Vector3(0, 1.6225 - 0.0105 + tongue_now * (0.0050 + 0.0105 * op), 0.0655 + 0.0035 * tongue_now - 0.004 * maxf(-bocav.y, 0.0))
	tn.rotation.x = -0.38 * tongue_now
	var o = face_mat.get_shader_parameter("open")
	var sq = face_mat.get_shader_parameter("squint")
	body_mat.set_shader_parameter("open", o)
	body_mat.set_shader_parameter("squint", sq)
	for i in 2:
		var e: ShaderMaterial = inner["eyes"][i]
		e.set_shader_parameter("open", o)
		e.set_shader_parameter("squint", sq)
		e.set_shader_parameter("look", look_now)
		e.set_shader_parameter("iris_k", iris_k)
		e.set_shader_parameter("vida", eye_life)
		e.set_shader_parameter("iris", face_mat.get_shader_parameter("iris" if i == 1 else "iris2"))


var still_head := 0.0         # quanto da cabeça gravada é ignorada
var iris_k := 1.0             # tamanho da íris
var agulha := 1.0               # raiva: pupila de ponta de agulha, sem brilho
var eye_life := 1.0           # 0 morto, 1 normal, 2 marejado
var expr: Array = []          # expressão mandada por uma cena; vazia: a do humor
var head_add := Vector3.ZERO  # cabeça mandada por uma cena
var bocav := Vector4.ZERO
var testav := Vector4.ZERO
var press_now := 0.0          # lábios juntos: m, b, p
var bite_now := 0.0           # dente no lábio: f, v
var tongue_now := 0.0         # língua em cima: l, n, t, d
var hiss_now := 0.0           # dente com dente: s, z, ch
var head_i := -1

func _face(delta: float) -> void:
	# pálpebra E e D, aperto, sobrancelha x3, boca x4, dentes, corado
	var m := mood
	var want := [m[0], m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], 0.0, m[10]]
	var clock := Time.get_ticks_msec() * 0.001 + get_instance_id() % 100
	var fe := act_feel if act_feel != "" else feel
	if fe != "boceja":
		boceja_t = 0.0
	match fe:
		"wow":
			want = [0.55, 0.55, 1.0, 1.0, -0.3, 0.0, 0.85, 0.0, 0.75, 0.0, 0.0, 0.0]
		"bravo":
			want = [0.85, 0.80, 0.6, -0.8, 1.3, 0.0, 1.2, -0.3, 0.9, 0.0, 0.2, 0.0]
		"sad":
			want = [0.72, 0.70, 0.8, 0.45, -1.0, 0.0, 0.9, -0.55, 0.0, 0.0, 0.0, 0.0]
		"dor":
			want = [0.45, 0.45, 0.75, -0.3, 0.5, 0.2, 1.05, -0.5, 0.2, 0.0, 0.4, 0.0]
		"effort":
			want = [0.92, 0.86, 0.55, -0.7, 1.15, 0.0, 1.25, -0.25, 0.62 + 0.05 * sin(clock * 40.0), 0.0, 1.0, 0.0]
		"rage":
			want = [0.80, 0.74, 0.7, -1.0, 1.45, 0.0, 1.2, -0.45, 0.6 + 0.06 * sin(clock * 38.0), 0.0, 1.0, 0.0]
		"yell":
			want = [0.62, 0.55, 0.85, -0.5, 1.2, 0.0, 1.25, 0.05, 1.45 + 0.07 * sin(clock * 36.0), 0.0, 0.0, 0.0]
		"berro":
			# garganta rasgando: o queixo cai tudo, o olho aperta
			want = [0.50, 0.46, 0.95, -0.9, 1.45, 0.0, 1.30, 0.0, 2.15 + 0.10 * sin(clock * 39.0), 0.0, 0.0, 0.0]
		"shout":
			want = [1.0, 0.94, 0.4, -0.6, 1.2, 0.0, 1.3, 0.1, 1.25 + 0.08 * sin(clock * 34.0), 0.0, 0.0, 0.0]
		"hurt":
			want = [0.1, 0.62, 0.8, 0.1, -0.6, 0.5, 1.05, -0.7, 0.5, 0.35, 1.0, 0.0]
		"happy":
			want = [0.75, 0.75, 0.85, 0.75, -0.2, 0.0, 1.35, 1.2, 0.8, 0.0, 0.0, 0.5]
		"hate":
			# ódio: olho arregalado e parado, testa toda franzida, dente travado
			want = [0.78, 0.70, 0.95, -0.95, 1.5, 0.0, 1.42, -0.95, 0.95 + 0.06 * sin(clock * 37.0), 0.0, 1.0, 0.0]
		"cry":
			want = [0.62, 0.60, 0.95, 0.75, -1.1, 0.0, 1.10, -0.85, 0.42 + 0.10 * sin(clock * 17.0), 0.0, 1.0, 0.4]
		"smile":
			# sorrindo com dor
			want = [0.66, 0.64, 0.85, 0.70, -0.75, 0.0, 1.10, 0.85, 0.0, 0.0, 0.0, 0.2]
		"gone":
			want = [0.95, 0.95, 0.0, 0.25, -0.2, 0.0, 0.85, -0.1, 0.12, 0.0, 0.0, 0.0]
		"dorme":
			# olho fechado de verdade; a boca entreabre com a respiração
			want = [0.0, 0.0, 0.15, 0.10, -0.25, 0.0, 0.88, 0.12, 0.05 + 0.07 * maxf(0.0, sin(clock * 1.7)), 0.0, 0.0, 0.0]
		"boceja":
			# puxa o ar devagar, a boca vai abrindo, os olhos apertam; pico curto; solta depressa
			var ab := smoothstep(0.0, 2.6, boceja_t) * (1.0 - smoothstep(3.7, 4.3, boceja_t))
			boceja_t += delta
			want = [lerpf(0.55, 0.0, smoothstep(0.6, 2.2, boceja_t)) + 0.5 * smoothstep(4.2, 4.9, boceja_t), 0.0, 0.3 + 0.7 * ab, 0.55 * ab, -0.5 * ab, 0.0, lerpf(1.0, 0.86, ab), -0.1, 1.38 * ab, 0.0, 0.0, 0.12 * ab]
			want[1] = want[0]
		"focus":
			want = [0.88, 0.84, 0.3, -0.4, 0.85, m[5] * 0.5, m[6], m[7] * 0.4 - 0.2, 0.0, m[9] * 0.6, 0.0, 0.0]
		"talk":
			want[3] += 0.4 * maxf(0.0, sin(clock * 1.9))
			want[5] += 0.35 * maxf(0.0, sin(clock * 1.3))
	if not expr.is_empty():
		want = expr.duplicate()
	if lip.x >= 0.0:
		# falando: a boca segue a voz (x = abertura, y = largura), por cima da expressão
		want[8] = lip.x
		want[6] = lerpf(want[6], lerpf(0.62, 1.28, lip.y), 0.75)
		want[7] = want[7] * 0.6
		want[9] *= 0.3
		want[10] = 0.0
	if not expr.is_empty():
		micro = [0.0, 0.0, 0.0, Vector2.ZERO]
	if fe == "" and expr.is_empty():
		# pequenas reações de quem está pensando em alguma coisa
		micro_t -= delta
		if micro_t <= 0.0:
			micro_t = randf_range(1.4, 4.5)
			var r := randf()
			micro = [0.0, 0.0, 0.0, Vector2.ZERO]
			if r < 0.4:
				micro[3] = Vector2(randf_range(-0.9, 0.9), randf_range(-0.5, 0.5))
				micro_t = randf_range(0.6, 1.6)
			elif r < 0.6:
				micro[0] = randf_range(0.35, 0.8)
			elif r < 0.78:
				micro[1] = 0.45
			elif r < 0.88:
				micro[2] = -0.3
		want[3] += micro[0]
		want[5] += micro[0] * 0.5
		want[7] += micro[1]
		want[9] += micro[1] * 0.6
		want[0] += micro[2]
		want[1] += micro[2]
		if tired > 0.6:
			want[0] *= 0.7
			want[1] *= 0.7
			want[3] += 0.5
			want[4] -= 0.4
			want[8] = 0.35 + 0.2 * sin(breath)
	if face_now.is_empty():
		face_now = want.duplicate()
	var k := 1.0 - exp(-(22.0 if feel in ["hurt", "effort", "shout", "rage", "yell", "berro"] else 11.0) * delta)
	for i in want.size():
		face_now[i] = lerpf(face_now[i], want[i], 1.0 - exp(-30.0 * delta) if lip.x >= 0.0 and i in [6, 8, 9] else k)
	# piscada: fecha rápido, abre mais devagar; às vezes pisca duas vezes
	blink_t -= delta
	if blink_t < -0.2:
		blink_t = 0.12 if randf() < 0.18 else randf_range(1.6, 5.0)
	var b := 1.0
	if blink_t < 0.0 and not feel in ["effort", "shout", "rage", "yell", "berro", "hate", "gone", "dorme", "boceja"]:
		b = smoothstep(0.0, 1.0, absf(blink_t + 0.07) / (0.07 if blink_t > -0.07 else 0.13))
	var n := face_now
	# no desenho o corpo clássico está invisível: pintar o que ninguém vê era conta jogada fora em todo quadro
	var pinta: bool = an == null
	if pinta:
		face_mat.set_shader_parameter("open", Vector2(n[0], n[1]) * b)
		face_mat.set_shader_parameter("squint", n[2])
		face_mat.set_shader_parameter("brow_e", Vector3(n[3], n[4], n[5]))
		face_mat.set_shader_parameter("mouth", Vector4(n[6], n[7], maxf(n[8], 0.0), n[9]))
		face_mat.set_shader_parameter("teeth", n[10])
	# o mesmo rosto, agora na malha
	bocav = Vector4(clampf(n[8] * 0.85, 0.0, 1.25 if fe != "berro" else 1.9), clampf((n[6] - 1.0) * 2.2, -1.0, 1.0), clampf(n[7] * 0.85, -1.0, 1.0), press_now)
	testav = Vector4(clampf(n[3], -1.0, 1.0), clampf(n[4], 0.0, 1.5), clampf(n[2] * 0.5 + maxf(n[7], 0.0) * 0.4, 0.0, 1.0), bite_now)
	if pinta:
		face_mat.set_shader_parameter("boca_l", tongue_now)
		face_mat.set_shader_parameter("boca_s", hiss_now)
		for x in [face_mat, body_mat, line_mat]:
			x.set_shader_parameter("boca", bocav)
			x.set_shader_parameter("testa", testav)
		face_mat.set_shader_parameter("fang", m[9])
		face_mat.set_shader_parameter("blush", n[11])
	look_now = look_now.lerp((micro[3] if feel == "" else (Vector2(0, 0.95) if feel == "rage" else Vector2.ZERO)) + Vector2(clampf(gaze_now.x * 1.1, -1.0, 1.0), clampf(-gaze_now.y, -0.8, 0.8)), 1.0 - exp(-24.0 * delta))
	if pinta:
		face_mat.set_shader_parameter("look", look_now)
	if an:
		an.expressao(n, b, Vector2(look_now.x, -look_now.y), press_now, m[9])
	else:
		_inner(delta)

var look_now := Vector2.ZERO
var cores_e: Array = []
func cores_espelho() -> Array:
	if cores_e.is_empty():
		var d = get("look")
		cores_e = [Look.cor(d, "hairc"), Look.cor(d, "c1"), Look.cor(d, "c2")] if d is Dictionary and d.has("c1") else [Color(0.1, 0.08, 0.08), Color(0.35, 0.10, 0.10), Color(0.12, 0.10, 0.12)]
	return cores_e
var boceja_t := 0.0


# humano voa em pé na espada; ela nasce na primeira vez que alguém precisa dela
const Prancha = preload("res://scripts/prancha.gd")
const Patas = preload("res://scripts/patas.gd")
const PedraVoo = preload("res://scripts/pedra_voo.gd")
var prancha: Node3D
var armado := false    # espada na mão
var apoio: Node3D      # o que segura as outras raças no ar: marca de pata ou pedra
func _ganha_espada() -> void:
	if prancha == null and is_inside_tree():
		prancha = Prancha.new()
		add_child(prancha)
		prancha.monta(self)


# o nome da animação no jeito da espada que ele carrega: i, saca, guarda, 1 2 3 4, c, x
func lam_letra() -> String:
	if prancha:
		return prancha.letra
	var m = get_parent()
	return Prancha.Estilos.LETRA.get(m.progress.espada, "v") if m and m.get("player") == self and m.get("progress") else "v"


func lam_nome(q: String) -> String:
	var l := lam_letra()
	return "p/lam_nidle" if l == "n" and q == "i" else "p/lam_" + l + q


func play(n: String, speed := 1.0, restart := false, blend := 0.16) -> void:
	if (n.begins_with("p/esp_") or n.begins_with("p/lam_")) and prancha == null:
		_ganha_espada()
	elif apoio == null and n.substr(2, 4) in ["cri_", "abi_", "ast_", "aut_"] and is_inside_tree():
		apoio = preload("res://scripts/voo_raca.gd").new()
		add_child(apoio)
		apoio.monta(self, n.substr(2, 3))
	elif apoio == null and (n.begins_with("p/fer_") or n.begins_with("p/roc_")) and is_inside_tree():
		apoio = (Patas if n.begins_with("p/fer_") else PedraVoo).new()
		add_child(apoio)
		apoio.monta(self)
	if anim.assigned_animation.begins_with("p/pulo_") and n != anim.assigned_animation:
		anim.speed_scale = 1.0      # o passo do pulo era da física
	if restart:
		anim.stop(true)
	if restart or anim.assigned_animation != n or not anim.is_playing():
		if not restart and anim.assigned_animation == n and anim.get_animation(n).loop_mode == Animation.LOOP_NONE:
			return
		if blend >= 0.2 and anim.assigned_animation != "" and is_inside_tree() and not shown.is_empty():
			# parte da pose que está na tela e o corpo chega nela em ondas: quadril, tronco, braços, mãos
			ease_from = shown.duplicate()
			ease_ant = shown.duplicate()
			ease_junto = false
			ease_bracos = false
			sonho_w = 0.0          # o balanço da mão já está na pose de partida
			ease_hip = shown_hip
			ease_t = 0.0
			ease_len = clampf(blend * 1.5, 0.35, 0.95)
			blend = 0.0
		else:
			ease_from = []
		anim.play(n, blend, speed)


# pose que estava na tela, por osso, e o atraso de cada parte do corpo
var shown: Array = []
var shown_hip := Vector3.ZERO
var ease_from: Array = []
var ease_hip := Vector3.ZERO
var ease_t := 0.0
var ease_len := 0.6
var ease_ant: Array = []      # para onde cada osso ia no quadro anterior
var ease_junto := false
var ease_bracos := false     # só os braços: quando a mão larga o galho
var ease_lag: PackedFloat32Array = []

# troca curta de corpo inteiro, todos os ossos juntos: para quem emenda um movimento grande no outro
func emenda(n: String, dur: float) -> void:
	if anim.assigned_animation == n and anim.is_playing():
		return
	if anim.assigned_animation.begins_with("p/pulo_"):
		anim.speed_scale = 1.0
	var tem := not shown.is_empty()
	if tem:
		ease_from = shown.duplicate()
		ease_ant = shown.duplicate()
		ease_hip = shown_hip
		ease_t = 0.0
		ease_len = dur
		ease_junto = true
		ease_bracos = false
		sonho_w = 0.0
	anim.play(n, 0.0, 1.0)


func larga_bracos(dur: float) -> void:
	if shown.is_empty():
		return
	ease_from = shown.duplicate()
	ease_ant = shown.duplicate()
	ease_t = 0.0
	ease_len = dur
	ease_junto = true
	ease_bracos = true


func _ease(delta: float) -> void:
	var n := skeleton.get_bone_count()
	var hip := skeleton.find_bone("pelvis")
	if ease_lag.is_empty():
		for i in n:
			var b := skeleton.get_bone_name(i).to_lower()
			var lag := 0.0
			if b.begins_with("spine") or b.begins_with("neck"):
				lag = 0.10
			elif b.begins_with("head"):
				lag = 0.05   # o olhar chega antes do peito
			elif b.begins_with("clavicle"):
				lag = 0.14
			elif b.begins_with("upperarm"):
				lag = 0.18
			elif b.begins_with("lowerarm"):
				lag = 0.26
			elif b.contains("hand") or b.contains("thumb") or b.contains("index") or b.contains("middle") or b.contains("ring") or b.contains("pinky"):
				lag = 0.34
			if b.ends_with("_l") and lag > 0.12:
				lag += 0.07   # os dois braços nunca saem juntos
			ease_lag.append(lag)
	if not ease_from.is_empty():
		ease_t += delta
		var going := false
		for i in n:
			if ease_bracos and ease_lag[i] < 0.12:
				continue
			var k := clampf((ease_t - (0.0 if ease_junto else ease_lag[i]) * ease_len) / ease_len, 0.0, 1.0)
			if k >= 1.0:
				continue
			going = true
			k = k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
			# o caminho tem memória: se o alvo passa do outro lado, ele continua por onde ia (trocar de lado virava o braço do avesso)
			var ate := skeleton.get_bone_pose_rotation(i)
			if ate.dot(ease_ant[i] if ease_ant.size() == n else ease_from[i]) < 0.0:
				ate = -ate
			if ease_ant.size() == n:
				ease_ant[i] = ate
			skeleton.set_bone_pose_rotation(i, (ease_from[i] as Quaternion).slerpni(ate, k))
			if i == hip:
				skeleton.set_bone_pose_position(i, ease_hip.lerp(skeleton.get_bone_pose_position(i), k))
		if not going:
			ease_from = []
	shown.resize(n)
	for i in n:
		shown[i] = skeleton.get_bone_pose_rotation(i)
	shown_hip = skeleton.get_bone_pose_position(hip)


func flash(color: Color) -> void:
	body_mat.set_shader_parameter("glow", color)
	if an:
		an.brilho(color)
	for c in cloth:
		c.material_override.set_shader_parameter("glow", color)
	for x in panos + tails:
		x.mat.set_shader_parameter("glow", color)


func apply_lean(delta: float, strength := 1.0) -> void:
	var lv := global_transform.basis.inverse() * velocity
	var want := Vector2(clampf(-lv.z * 0.018, -0.25, 0.25), clampf(lv.x * 0.022, -0.3, 0.3)) * strength
	# arrancando o tronco vai na frente; freando ele fica para trás
	var ac := (global_transform.basis.inverse() * (velocity - lean_vel) / maxf(delta, 0.001)).limit_length(30.0)
	lean_vel = velocity
	# correndo ele deita de verdade na curva, joga o peito na arrancada e senta para trás na freada
	var gosto := 1.0 + 0.7 * smoothstep(3.5, 9.0, velocity.length()) if grounded else 1.0
	push_lean = push_lean.lerp((Vector2(-ac.z * 0.011, ac.x * 0.0115) * strength * gosto).clamp(Vector2(-0.42, -0.44), Vector2(0.38, 0.44)), 1.0 - exp(-9.0 * delta))
	want += push_lean
	lean = lean.lerp(want, 1.0 - exp(-10.0 * delta))
	model.rotation = Vector3(lean.x + pitch_extra, PI, lean.y + bank + spin)


func face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.05:
		rotation.y = atan2(-dir.x, -dir.z)


func turn(dir: Vector3, delta: float, rate := 14.0, teto := 99.0) -> void:
	dir.y = 0.0
	if dir.length() > 0.05:
		var falta := wrapf(atan2(-dir.x, -dir.z) - rotation.y, -PI, PI) * (1.0 - exp(-rate * delta))
		rotation.y += clampf(falta, -teto * delta, teto * delta)      # corpo tem peso: ninguém vira de costas em um quadro


# velocidade natural de cada passada (medida no pé que está no chão): evita escorregar
const STRIDE := {"c/anda": 1.43, "c/calma": 1.25, "c/trota": 3.5, "c/corre": 4.3, "Walk_Loop": 0.97, "Jog_Fwd_Loop": 5.2, "Sprint_Loop": 7.2, "p/trote": 3.3, "p/run": 6.0, "p/rush": 10.2, "p/fuga": 15.8, "p/side_l": 1.63, "p/side_r": 1.63, "p/back": 1.94}


var passada := 1.0           # quanto o passo abre ou fecha em relação ao clipe
var passada_v := 1.0
func step_anim(n: String, speed: float, blend := 0.2) -> void:
	var was := anim.assigned_animation
	var phase := anim.current_animation_position / maxf(anim.current_animation_length, 0.01) if was in STRIDE and anim.is_playing() else -1.0
	# de uma passada para outra as duas correm juntas, no mesmo pé, enquanto uma vira a outra. Partir da pose parada
	# (como nos gestos) prendia o corpo: com o dedo quase no fim ele passava 40% do tempo travado
	if was == "p/land":
		emenda(n, 0.24)        # do agachado da queda para a passada, sem o braço dar a volta
	elif phase >= 0.0 and was != n and not ease_from.is_empty():
		anim.play(n, 0.19, 1.0)        # troca de marcha no meio de uma emenda: a emenda continua, não é jogada fora
	else:
		play(n, 1.0, false, minf(blend, 0.19) if phase >= 0.0 else blend)
	if phase >= 0.0 and was != n:
		anim.seek(phase * anim.get_animation(n).length)   # mesma fase: não troca de perna no meio do passo
	# velocidade fora da natural do clipe: metade vai no ritmo, metade no tamanho do passo (o pé não patina)
	var rt := speed / float(STRIDE[n])
	passada = clampf(sqrt(rt), 0.55, 1.26)
	# na última velocidade o passo acelera junto com ele
	anim.speed_scale = clampf(rt / passada, 0.55, 2.15 if n == "p/fuga" else 1.75)


const MARCHA := [2.25, 4.5, 8.0, 16.5]      # andar | trotar | correr | disparar | fugir
var marcha := 0
func walk_anim(speed: float, blend := 0.2) -> void:
	# folga entre as marchas: quem está no limite não fica trocando
	while marcha < 4 and speed > MARCHA[marcha] * 1.07:
		marcha += 1
	while marcha > 0 and speed < MARCHA[marcha - 1] * 0.93:
		marcha -= 1
	step_anim(["c/anda", "c/trota", "c/corre", "p/rush", "p/fuga"][marcha], speed, blend)


# verdadeiro se o pé esquerdo está na frente
func foot_ahead() -> bool:
	return skeleton.get_bone_global_pose(skeleton.find_bone("foot_l")).origin.z > skeleton.get_bone_global_pose(skeleton.find_bone("foot_r")).origin.z


# movimento devagar encarando o inimigo: escolhe o passo certo para cada direção
func pesada() -> bool:
	return false


func play_guard_step() -> void:
	var lv := global_transform.basis.inverse() * velocity
	var sp := Vector2(lv.x, lv.z).length()
	if sp < 0.5:
		anim.speed_scale = 1.0
		play(lam_nome("i") if armado else "p/idle", 1.0, false, 0.22)
	elif -lv.z > absf(lv.x) * 0.8:
		walk_anim(sp)
	elif lv.z > absf(lv.x) * 1.2:
		step_anim("p/back", sp)
	else:
		step_anim("p/side_r" if lv.x > 0.0 else "p/side_l", sp)


# move e encosta no relevo
func move_on_world(world) -> void:
	var before := velocity
	# o motor anda pelo tempo do quadro; aqui o quadro pode estar dividido em pedaços
	var pedaco := maxf(Passo.dt / maxf(get_process_delta_time(), 0.0001), 0.0001)
	var estava := global_position
	velocity *= pedaco
	move_and_slide()
	velocity /= pedaco
	if get_slide_collision_count() > 0:
		# bateu e não saiu do lugar: as pernas ficam sabendo (antes ele disparava parado contra a pedra)
		var andou := (global_position - estava) / maxf(Passo.dt, 0.0001)
		var hz := Vector2(velocity.x, velocity.z).length()
		var hr := Vector2(andou.x, andou.z).length()
		if hz > 1.0 and hr < hz * 0.7:
			velocity.x = andou.x
			velocity.z = andou.z
			if hz > 7.0 and get_slide_collision(0).get_collider() is CollisionObject3D and get_slide_collision(0).get_collider().collision_layer & 2:
				world.tranco(get_slide_collision(0).get_position(), hz * 0.07, 5.0)      # trombou na árvore: a copa sente
	if before.length() > quebra_v:
		for i in get_slide_collision_count():
			if world.smash(get_slide_collision(i).get_collider_shape(), get_parent().fx, before):
				velocity = before * 0.92
	var g: float = world.ground(global_position.x, global_position.z)
	# em cima de casa, muro ou pedra o apoio é o objeto, não o relevo
	var s: float = world.stand(get_world_3d().direct_space_state, global_position)
	on_solid = s > g + 0.03
	var was := grounded
	grounded = false
	if global_position.y <= g + 0.02:
		global_position.y = g
		grounded = velocity.y <= 0.5
	elif global_position.y <= s + 0.03 and before.y <= 0.5:
		global_position.y = s
		grounded = true
		velocity.y = 0.0
	elif before.y <= 0.0 and _on_top():
		grounded = true
		velocity.y = 0.0
	elif was and velocity.y <= 0.1 and global_position.y - s < (0.5 if on_solid else 0.9 + Vector2(velocity.x, velocity.z).length() * Passo.dt * 0.55):
		global_position.y = s
		grounded = true


func _on_top() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y > 0.6 and c.get_collider() is StaticBody3D:
			return true
	return false


# por cima da animação: a cabeça e o pescoço acompanham o que interessa
# ---------------------------------------------------------------- atuação
const ACTS := ["a_aponta", "a_ombros", "a_susto", "a_pensa", "a_nega", "a_testa", "a_coca", "a_inclina", "a_grita", "a_abre", "a_explica", "a_conta", "a_peito", "a_triste", "a_recua", "a_oferece", "a_joelho", "a_dorme", "a_ri", "a_cutuca", "a_olha", "a_assina"]
const FEEL := {"a_susto": "wow", "a_grita": "bravo", "a_triste": "sad", "a_peito": "sad", "a_dorme": "gone", "a_ri": "happy", "a_abre": "happy", "a_recua": "wow", "a_joelho": "dor", "a_testa": "dor"}
var acts_on := false
var acting := ""
var act_feel := ""
var act_yaw := 0.0           # virado de lado ou de costas para quem ouve
var act_walk := 0.0          # quanto ainda anda: para a frente ou para trás
var act_home := 0.0          # quanto já saiu do lugar
var voice_env := 0.0
var beat_t := 0.0
var nod_t := 9.0
var nod_no := false
var sway_t := randf() * 20.0


func act(n: String) -> void:
	match n:
		"costas":
			act_yaw = 2.6
		"lado":
			act_yaw = 1.15
		"frente":
			act_yaw = 0.0
		"perto":
			act_walk = 0.55
		"longe":
			act_walk = -0.6
		"sim", "nao":
			nod_t = 0.0
			nod_no = n == "nao"
		"nada":
			acting = ""
			act_feel = ""
		"braços":
			acting = "p/fold"
			act_feel = ""
			play(acting, 1.0, false, 0.35)
		"caido":
			acting = "p/deita"
			act_feel = "hurt"
			play(acting, 1.0, true, 0.12)
		"levanta":
			acting = ""
			act_feel = ""
		"cintura":
			acting = "p/hip_l"
			act_feel = ""
			play(acting, 1.0, false, 0.35)
		_:
			acting = "p/a_" + n
			act_feel = FEEL.get("a_" + n, "")
			if anim.has_animation(acting):
				play(acting, 1.0, true, 0.22)
			else:
				acting = ""


func end_act() -> void:
	acting = ""
	act_feel = ""
	act_yaw = 0.0
	act_walk = 0.0
	let_go()


# corpo durante a conversa: encara, anda, faz o gesto e volta a respirar
func talk_body(delta: float, with: Node3D, ground: float) -> void:
	velocity = Vector3.ZERO
	var to: Vector3 = with.global_position - global_position
	to.y = 0.0
	turn(to.rotated(Vector3.UP, act_yaw), delta, 5.0 if act_yaw != 0.0 or acting != "" else 7.0)
	gaze = with.global_position + Vector3(0, 1.55 * with.model.scale.y, 0) if act_yaw < 1.5 else Vector3.INF
	if absf(act_walk) > 0.02 and (act_walk < 0.0 or to.length() > 1.25 * model.scale.y):
		var s := signf(act_walk) * minf(1.15 * delta, absf(act_walk))
		act_walk -= s
		global_position += to.normalized() * s
		if ground > -9000.0:
			global_position.y = ground
		play("c/calma", 0.92 * signf(s), false, 0.22)
		return
	act_walk = 0.0
	if acting != "":
		if anim.assigned_animation != acting:
			play(acting, 1.0, false, 0.25)
			return
		if anim.is_playing():
			return
		acting = ""
		act_feel = ""
	play("p/calm", 1.0, false, 0.4)


# por cima do gesto: a cabeça marca a fala, o peso troca de perna, quem ouve concorda
func _speak(delta: float) -> void:
	if not acts_on:
		return
	var on := lip.x >= 0.0
	voice_env = lerpf(voice_env, clampf(lip.x, 0.0, 1.0) if on else 0.0, 1.0 - exp(-9.0 * delta))
	beat_t += delta * (1.0 + voice_env * 2.0)
	nod_t += delta
	sway_t += delta
	if voice_env > 0.01:
		_rot("spine_03", Vector3(0.05 * voice_env, 0.05 * sin(beat_t * 1.7) * voice_env, 0))
		_rot("Head", Vector3(0.13 * (voice_env - 0.35) * minf(1.0, voice_env * 4.0), 0.09 * sin(beat_t * 2.3) * voice_env, 0.07 * sin(beat_t * 1.1 + 1.0) * voice_env))
	if nod_t < 0.95:
		var e := sin(nod_t / 0.95 * PI)
		_rot("Head", (Vector3(0, 0.30, 0) if nod_no else Vector3(0.20, 0, 0)) * sin(nod_t * 13.5) * e)
	if acts_on and acting == "" and act_walk == 0.0:
		_rot("spine_01", Vector3(0, 0.025 * sin(sway_t * 0.43), 0.022 * sin(sway_t * 0.61)))


func _secondary() -> void:
	if Lab.medindo == null:
		_acabamento()
		return
	var a := Time.get_ticks_usec()
	_acabamento()
	Lab.medindo["corpo"] = Lab.medindo.get("corpo", 0) + Time.get_ticks_usec() - a


func _acabamento() -> void:
	_body_layers()
	if an == null and (bocav != Vector4.ZERO or testav != Vector4.ZERO):
		if head_i < 0:
			head_i = skeleton.find_bone("Head")
		var hb := skeleton.get_bone_global_pose(head_i).basis * skeleton.get_bone_global_rest(head_i).basis.inverse()
		body_mat.set_shader_parameter("hb", hb)
		line_mat.set_shader_parameter("hb", hb)


const COLUNA := ["spine_01", "spine_02", "spine_03", "neck_01", "Head"]
var osso_limpo := {}
var osso_nosso := {}


# há gravações que não mexem na coluna: sem isto, a curva somada num quadro somaria de novo no outro
func _limpa() -> void:
	for b in COLUNA:
		var i := skeleton.find_bone(b)
		var q := skeleton.get_bone_pose_rotation(i)
		if osso_nosso.has(b) and q.is_equal_approx(osso_nosso[b]):
			skeleton.set_bone_pose_rotation(i, osso_limpo[b])
		else:
			osso_limpo[b] = q


# quanto um osso está virado de lado em relação a outro, contado pelo corpo em pé
func _vira(de: String, ate: String) -> float:
	var a := skeleton.find_bone(de)
	var b := skeleton.find_bone(ate)
	var qa := skeleton.get_bone_global_pose(a).basis.orthonormalized() * skeleton.get_bone_global_rest(a).basis.orthonormalized().inverse()
	var qb := skeleton.get_bone_global_pose(b).basis.orthonormalized() * skeleton.get_bone_global_rest(b).basis.orthonormalized().inverse()
	var r := (qa.inverse() * qb).get_rotation_quaternion()
	return wrapf(2.0 * atan2(r.y, r.w), -PI, PI)


# coluna de gente: o peito vira uns 45 graus sobre o quadril, e a cabeça uns 60 sobre o peito. O que passar disso volta
const VIRA_PEITO := 0.78
const VIRA_CABECA := 1.05
func _limite_coluna() -> void:
	if not anim.assigned_animation in STRIDE or longe_da_camera():
		return
	var v := _vira("pelvis", "spine_03")
	if absf(v) > VIRA_PEITO:
		var x := -(v - signf(v) * VIRA_PEITO)
		for b in ["spine_01", "spine_02", "spine_03"]:
			_rot(b, Vector3(0, x / 3.0, 0))
	v = _vira("spine_03", "Head")
	if absf(v) > VIRA_CABECA:
		var x := -(v - signf(v) * VIRA_CABECA)
		_rot("neck_01", Vector3(0, x * 0.5, 0))
		_rot("Head", Vector3(0, x * 0.5, 0))


# PORTE: braço e peito fazem uma coisa enquanto as pernas continuam a delas (puxar a espada voando, por exemplo)
var porte := ""
var porte_t := 0.0
var porte_w := 0.0
var porte_a := ""            # o que ainda está saindo do corpo
static var porte_osso := {}
var porte_de := ""           # de onde ele vem: uma pose de braço vira a outra, sem pulo
var porte_dt := 0.0
var porte_m := 1.0
const NO_PASSO := ["p/lam_corre", "p/lam_anda", "p/lam_fuga", "p/lam_pcorre", "p/lam_panda", "p/lam_pfuga", "p/lam_fanda", "p/lam_fcorre", "p/lam_ffuga"]      # estas não têm relógio: leem o pé
var porte_f := 0.0
func porta(n: String) -> void:
	if n != porte:
		if n != "" and porte_a != "" and porte_a != n and porte_w > 0.05:
			porte_de = porte_a
			porte_dt = porte_t
			porte_m = 0.0
		if n != "":
			porte_t = 0.0
	porte = n
	if n != "":
		porte_a = n


func _porte_onde(n: String, a: Animation, t: float) -> float:
	if n in NO_PASSO:
		return porte_f * a.length
	return fmod(t, a.length) if a.loop_mode != Animation.LOOP_NONE else minf(t, a.length)


func _porte(delta: float) -> void:
	if porte == "" and porte_w <= 0.0:
		return
	porte_t += delta
	porte_w = move_toward(porte_w, 1.0 if porte != "" else 0.0, delta * (9.0 if porte != "" else 6.0))
	var a := anim.get_animation(porte_a)
	var ch := porte_a + str(skeleton.get_bone_count())
	if not porte_osso.has(ch):
		var l := []
		for i in a.get_track_count():
			var b := str(a.track_get_path(i).get_concatenated_subnames())
			var k := skeleton.find_bone(b)
			if k >= 0 and a.track_get_type(i) == Animation.TYPE_ROTATION_3D and ease_lag.size() > k and ease_lag[k] >= 0.10 and not b.begins_with("neck"):
				l.append([i, k])
		porte_osso[ch] = l
	if anim.assigned_animation in STRIDE and anim.is_playing():
		porte_f = clampf(anim.current_animation_position / maxf(anim.current_animation_length, 0.01), 0.0, 1.0)
	elif anim.assigned_animation == "p/calm":
		porte_f = lerpf(porte_f, 0.25 + 0.035 * sin(porte_t * 1.7), 1.0 - exp(-4.0 * delta))      # parado: só a respiração mexe nela
	var x := _porte_onde(porte_a, a, porte_t)
	var w := porte_w * porte_w * (3.0 - 2.0 * porte_w)
	porte_m = move_toward(porte_m, 1.0, delta * 5.5)
	var antes: Animation = null
	var x0 := 0.0
	var m := smoothstep(0.0, 1.0, porte_m)
	if porte_m < 1.0 and anim.has_animation(porte_de):
		antes = anim.get_animation(porte_de)
		porte_dt += delta
		x0 = _porte_onde(porte_de, antes, porte_dt)
	for q in porte_osso[ch]:
		var r := a.rotation_track_interpolate(q[0], x)
		if antes:
			var i0 := antes.find_track(a.track_get_path(q[0]), Animation.TYPE_ROTATION_3D)
			if i0 >= 0:
				r = antes.rotation_track_interpolate(i0, x0).slerp(r, m)
		skeleton.set_bone_pose_rotation(q[1], skeleton.get_bone_pose_rotation(q[1]).slerp(r, w))


func _body_layers() -> void:
	# sempre: a caminhada não grava a coluna, e a entrada na curva ia se somando até torcer a cintura meia volta
	_limpa()
	_ease(get_process_delta_time())
	_dedos_sem_dono(get_process_delta_time())
	if torta.x != 0.0:
		_rot("Head", Vector3(0.0, torta.x * 5.0, -torta.x * 9.0))      # a cabeça acompanha um tiquinho
	if tem_capuz:
		# debaixo do manto fechado a pessoa anda com os braços juntos do corpo
		for x in panos:
			if x is Manto and x.abre < 1.0:
				var j: float = (1.0 - x.abre) * 0.30
				for sd in ["l", "r"]:
					# e o braço balança menos: o pano segura
					var om := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin
					var mao := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin - om
					var cot := skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin - om
					if x.corre > 0.2:
						# correndo: o cotovelo de trás não sobe, quem trabalha é o antebraço, na abertura da frente
						for vez in 2:
							cot = skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin - om
							if vez == 0:      # e o punho vai mais baixo, debaixo do pano
								var ia := skeleton.find_bone("lowerarm_" + sd)
								skeleton.set_bone_pose_rotation(ia, skeleton.get_bone_pose_rotation(ia).slerp(skeleton.get_bone_rest(ia).basis.get_rotation_quaternion(), 0.72 * x.corre))
							_rot("upperarm_" + sd, Vector3(clampf(atan2(cot.z, maxf(-cot.y, 0.02)), -1.4, 1.4) * (0.62 if cot.z < 0.0 else 0.80) * x.corre, 0, 0))
					elif mao.y < -0.2:
						_rot("upperarm_" + sd, Vector3(atan2(mao.z, -mao.y) * 0.72 * (1.0 - x.abre), 0, 0))
					_rot("upperarm_" + sd, Vector3(0, 0, -j if sd == "l" else j))
	if stoop > 0.0 and not in_air():
		# costas de quem carregou muita panela
		_rot("spine_01", Vector3(0.05 * stoop, 0, 0))
		_rot("spine_02", Vector3(0.13 * stoop, 0, 0))
		_rot("spine_03", Vector3(0.15 * stoop, 0, 0))
		_rot("neck_01", Vector3(0.04 * stoop, 0, 0))
		_rot("Head", Vector3(-0.30 * stoop, 0, 0))
	if talking_now:
		_speak(get_process_delta_time())
	if still_head > 0.0:
		# a gravação vira a cabeça para onde o ator olhava no estúdio: aqui quem manda é o olhar da cena
		for b in ["neck_01", "Head"]:
			var bi := skeleton.find_bone(b)
			skeleton.set_bone_pose_rotation(bi, skeleton.get_bone_pose_rotation(bi).slerp(skeleton.get_bone_rest(bi).basis.get_rotation_quaternion(), still_head))
	if head_add != Vector3.ZERO:
		_rot("neck_01", head_add * 0.35)
		_rot("Head", head_add * 0.65)
	_porte(get_process_delta_time())
	_air(get_process_delta_time())
	_look_at_gaze()
	_flinch(get_process_delta_time())
	_ginga(get_process_delta_time())
	_cresce(get_process_delta_time())
	_feet(get_process_delta_time())
	_cruza(get_process_delta_time())
	_atua(get_process_delta_time())
	_hands(get_process_delta_time())
	_aponta(get_process_delta_time())
	_contact()
	_galho()
	_colide(get_process_delta_time())
	_sob_manto(get_process_delta_time())
	_empunha(get_process_delta_time())
	_na_bainha(get_process_delta_time())
	_limite_coluna()
	for b in COLUNA:
		osso_nosso[b] = skeleton.get_bone_pose_rotation(skeleton.find_bone(b))
	_soft(get_process_delta_time())
	# braços guardados depois do contato das mãos: a próxima pose sai de onde a mão está de verdade
	if not shown.is_empty():
		for b in shown.size():
			if ease_lag[b] > 0.12:
				shown[b] = skeleton.get_bone_pose_rotation(b)


# ---------------------------------------------------------------- contato
# golpe -> [membro, alcance à frente (m), altura natural, onde mira, força no espaço de quem bate (direita, cima, frente)]
static var LIMB := _membros({
	"jab": ["hand_l", 0.49, 1.40, "head", Vector3(0, 0, 1)], "cross": ["hand_r", 0.66, 1.38, "head", Vector3(-0.15, 0, 1)],
	"hook": ["hand_l", 0.50, 1.44, "head", Vector3(1, 0, 0.35)], "body": ["hand_l", 0.62, 1.00, "gut", Vector3(0.7, 0.25, 0.65)],
	"upper": ["hand_r", 0.40, 1.50, "chin", Vector3(0, 1, 0.3)], "knee": ["foot_r", 1.08, 1.13, "chest", Vector3(0, 0.35, 1)],
	"kick": ["foot_r", 1.22, 1.40, "head", Vector3(-1, 0.05, 0.4)], "palm": ["foot_r", 1.33, 1.20, "chest", Vector3(0, 0.1, 1)],
	"hammer": ["foot_r", 1.02, 1.18, "chest", Vector3(0, -1, 0.3)], "spin": ["foot_r", 0.85, 1.50, "head", Vector3(1, 0.05, 0.4)],
	# lâmina: quem encosta é o aço, a mão fica longe
	"lam_1": ["lamina", 1.30, 1.22, "chest", Vector3(-0.7, -0.6, 0.4)], "lam_2": ["lamina", 1.30, 1.28, "chest", Vector3(0.95, 0.05, 0.3)],
	"lam_3": ["lamina", 1.30, 1.18, "chest", Vector3(-0.3, 0.9, 0.35)], "lam_4": ["lamina", 1.25, 1.18, "chest", Vector3(-0.95, 0.05, 0.3)],
	"lam_n1": ["lamina", 1.55, 1.20, "chest", Vector3(-0.75, -0.6, 0.4)], "lam_n2": ["lamina", 1.55, 1.20, "chest", Vector3(0.5, 0.8, 0.35)],
	"lam_n3": ["lamina", 1.50, 1.15, "chest", Vector3(0, -0.95, 0.4)],
	"lam_5": ["lamina", 1.25, 1.25, "chest", Vector3(0, -0.9, 0.45)], "lam_6": ["lamina", 1.45, 1.26, "chest", Vector3(0, 0.05, 1)],
	"lam_r": ["lamina", 1.30, 1.18, "chest", Vector3(0.85, 0.35, 0.4)], "lam_rp": ["lamina", 1.50, 1.05, "chest", Vector3(0.1, 0.95, 0.35)],
	"lam_n6": ["lamina", 1.75, 1.20, "chest", Vector3(0, 0.08, 1)],
})


# os golpes de cada espada vêm de `estilos.gd`
static func _membros(d: Dictionary) -> Dictionary:
	var G: Dictionary = preload("res://scripts/estilos.gd").GOLPES
	for q in G:
		d["lam_" + q] = ["lamina", G[q][5], G[q][6], G[q][7], G[q][8]]
	return d
var foe_hit: Node3D = null    # em quem este golpe vai encostar
var hold := 0.0               # pausa do impacto: congela só os dois lutadores
var hold_len := 0.1
var hold_amp := 0.0
var hold_dir := Vector3.ZERO
var fl_c := Vector3.ZERO      # molas de quem apanha: tronco, cabeça e quadril
var fl_cv := Vector3.ZERO
var fl_h := Vector3.ZERO
var fl_hv := Vector3.ZERO
var fl_p := Vector3.ZERO
var fl_pv := Vector3.ZERO
var guard_up := false
var latch := Vector3.INF      # onde o golpe encostou, no mundo
var latch_n := ""
var push_in := 0.0


# some e volta com tudo: corpo e panos soltos
func show_body(on: bool) -> void:
	model.visible = on
	for x in panos + tails:
		x.visible = on


func _bone_at(b: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(b)).origin


func strike_dir(n: String) -> Vector3:
	var f: Vector3 = LIMB[n][4]
	return (global_transform.basis.orthonormalized() * Vector3(f.x, f.y, -f.z)).normalized()


# ponto do corpo em que o golpe acerta: [ponto na pele, região]
func hit_spot(from: Node3D, n: String) -> Array:
	var f: Vector3 = from.strike_dir(n)
	var sc: float = model.scale.y
	if guard_up:
		return [(_bone_at("hand_l") + _bone_at("hand_r")) * 0.5 - f * 0.05, "guard"]
	var head := _bone_at("Head") + skeleton.global_transform.basis.orthonormalized() * skeleton.get_bone_global_pose(skeleton.find_bone("Head")).basis.orthonormalized() * skeleton.get_bone_global_rest(skeleton.find_bone("Head")).basis.orthonormalized().inverse() * Vector3(0, 0.07, 0.02) * sc
	var chest := _bone_at("spine_03")
	var gut := _bone_at("spine_01")
	var aim: String = from.LIMB[n][3]
	var p: Vector3 = {"head": head, "chin": head - Vector3(0, 0.06, 0) * sc, "top": head, "chest": chest, "gut": gut}[aim]
	# contra alguém muito maior ou menor, bate até onde o corpo alcança
	var natural: float = from.global_position.y + from.LIMB[n][2] * from.model.scale.y
	var y := clampf(p.y, natural - 0.42, natural + 0.36)
	if absf(y - p.y) > 0.02:
		y = clampf(y, _bone_at("pelvis").y, head.y)
		p = gut.lerp(chest, clampf(inverse_lerp(gut.y, chest.y, y), 0.0, 1.0)) if y < chest.y else chest.lerp(head, clampf(inverse_lerp(chest.y, head.y, y), 0.0, 1.0))
	var k := clampf(inverse_lerp(chest.y, head.y, p.y), 0.0, 1.0)
	var region := "head" if k > 0.6 else ("chest" if p.y > lerpf(gut.y, chest.y, 0.6) else "gut")
	return [p - f * lerpf(0.125 + thick, 0.105, k) * sc, region]


# quanto falta (+) ou sobra (-) de chão para o golpe chegar exatamente na pele
func strike_gap(foe: Node3D, n: String) -> float:
	var L: Array = LIMB[n]
	var fw := -global_transform.basis.z
	var to: Vector3 = foe.hit_spot(self, n)[0] - global_position
	return Vector2(to.x, to.z).dot(Vector2(fw.x, fw.z).normalized()) - (float(L[1]) + (0.07 if (L[4] as Vector3).z > 0.6 else 0.0)) * model.scale.y


# chega na pele? para a frente e também para o lado: quem saiu da linha não leva
func reaches(foe: Node3D, n: String) -> bool:
	var to: Vector3 = foe.hit_spot(self, n)[0] - global_position
	return strike_gap(foe, n) < 0.42 and absf(to.dot(global_transform.basis.x)) < 0.55 * model.scale.y + (0.25 if n in ["kick", "spin", "hook"] else 0.0)


# o punho ou o pé vai até o ponto e fica preso nele enquanto dura o contato
func _contact() -> void:
	if foe_hit == null or not is_instance_valid(foe_hit) or not anim.is_playing():
		return
	var a := String(anim.assigned_animation).trim_prefix("p/")
	var pos := anim.current_animation_position
	var n := a
	var w := 0.0
	if a == "flurry":
		var l := absf(fposmod(pos + 0.195, 0.44) - 0.22)
		var r := absf(pos - 0.245)
		n = "jab" if l < r else "cross"
		w = 1.0 - smoothstep(0.03, 0.10, minf(l, r))
	elif LIMB.has(a):
		var tm: Array = Poses.times[a]
		w = smoothstep(tm[0], tm[1] - 0.02, pos) * (1.0 - smoothstep(tm[2] - 0.02, tm[2] + 0.12, pos))
	if w <= 0.01:
		latch = Vector3.INF
		return
	var limb: String = LIMB[n][0]
	if limb == "lamina":
		return
	var sd := limb.right(1)
	var Si := skeleton.global_transform.affine_inverse()
	# depois da pancada o membro fica no lugar em que bateu e empurra só mais um pouco
	var spot: Vector3 = Si * ((latch + strike_dir(n) * push_in) if latch != Vector3.INF and latch_n == n else (foe_hit.hit_spot(self, n)[0] as Vector3))
	if latch != Vector3.INF and hold <= 0.0:
		push_in = move_toward(push_in, 0.14, get_process_delta_time() * 1.6)
	var end := skeleton.get_bone_global_pose(skeleton.find_bone(limb)).origin
	var up := skeleton.get_bone_global_pose(skeleton.find_bone(("lowerarm_" if limb.begins_with("hand") else "calf_") + sd)).origin
	var tip := (end - up).normalized() * 0.085      # nós dos dedos, calcanhar
	if n in ["knee", "kick"]:
		tip = (skeleton.get_bone_global_pose(skeleton.find_bone("ball_" + sd)).origin - end) * (0.95 if n == "knee" else 0.45)
	var goal := spot - tip
	var off := goal.distance_to(end)
	if off > 0.72:
		return            # longe demais: errou, o braço não estica
	w *= 1.0 - smoothstep(0.52, 0.72, off)
	if limb.begins_with("hand"):
		_arm(sd, goal, w, null)
	else:
		_leg(sd, skeleton.find_bone(limb), end.lerp(goal, w), Vector3.UP, 0.0)


# descrição completa de um golpe em alguém: ponto, força, região
func blow_on(foe: Node3D, n: String, power := 1.0) -> Dictionary:
	var s: Array = foe.hit_spot(self, n)
	latch = s[0]
	latch_n = n
	push_in = 0.0
	return {"n": n, "at": s[0], "region": s[1], "dir": strike_dir(n), "power": power}


# congela este lutador; quem apanha treme na direção da força e o tremor vai morrendo
func freeze(d: float, amp := 0.0, dir := Vector3.ZERO) -> void:
	hold = maxf(hold, d)
	hold_len = maxf(hold, 0.01)
	hold_amp = amp
	hold_dir = dir if grounded else Vector3.UP
	anim.speed_scale = 0.0 if amp > 0.0 else 0.07


func frozen(delta: float) -> bool:
	if hold <= 0.0:
		return false
	hold -= delta
	if hold <= 0.0:
		hold_amp = 0.0
		anim.speed_scale = 1.0
	return true


# a força entra no ponto em que bateu: torce o tronco pela alavanca, joga a cabeça e empurra o quadril
func knock(b: Dictionary) -> void:
	var to_s := skeleton.global_transform.basis.orthonormalized().inverse()
	var f: Vector3 = to_s * (b["dir"] as Vector3)
	var at: Vector3 = skeleton.global_transform.affine_inverse() * (b["at"] as Vector3)
	var p: float = b["power"]
	var piv := skeleton.get_bone_global_pose(skeleton.find_bone("spine_01")).origin
	var neck := skeleton.get_bone_global_pose(skeleton.find_bone("neck_01")).origin
	var tq := (at - piv).limit_length(0.5).cross(f)
	if b["region"] == "head":
		fl_cv += tq * 11.0 * p
		fl_hv += (at - neck + f * 0.05).normalized().cross(f) * 13.0 * p
		fl_pv += f * 0.7 * p
	elif b["region"] == "guard":
		fl_cv += Vector3.UP.cross(f) * 2.4 * p
		fl_pv += f * 0.9 * p
	else:
		# no tronco o corpo dobra em volta do golpe e a cabeça fica para trás
		fl_cv -= Vector3.UP.cross(f) * 4.5 * p
		fl_hv -= Vector3.UP.cross(f) * 6.0 * p
		fl_pv += f * 2.2 * p
	fl_cv = fl_cv.limit_length(9.0)
	fl_hv = fl_hv.limit_length(17.0)
	fl_pv = fl_pv.limit_length(3.2)


func _flinch(delta: float) -> void:
	if hold > 0.0 and hold_amp > 0.0:
		var k := hold / hold_len
		var cam := get_viewport().get_camera_3d()
		var far := clampf((cam.global_position.distance_to(global_position) if cam else 5.0) / 6.0, 0.7, 2.2)
		var s := (1.0 if Engine.get_process_frames() % 2 == 0 else -1.0) * hold_amp * k * far
		model.position += global_transform.basis.orthonormalized().inverse() * hold_dir * s
	if delta <= 0.0 or fl_c.length_squared() + fl_cv.length_squared() + fl_h.length_squared() + fl_hv.length_squared() + fl_p.length_squared() + fl_pv.length_squared() < 0.00004:
		return
	var left := minf(delta, 0.066) * (0.25 if hold > 0.0 else 1.0)
	while left > 0.0:
		var dt := minf(left, 0.011)
		left -= dt
		fl_cv += (fl_c * -170.0 - fl_cv * 13.0) * dt
		fl_c += fl_cv * dt
		fl_hv += (fl_h * -230.0 - fl_hv * 14.0) * dt
		fl_h += fl_hv * dt
		fl_pv += (fl_p * -190.0 - fl_pv * 15.0) * dt
		fl_p += fl_pv * dt
	fl_p = fl_p.limit_length(0.15)
	if fl_p.length() > 0.002:
		# o quadril cede e os pés ficam onde estavam
		var fl := skeleton.find_bone("foot_l")
		var fr := skeleton.find_bone("foot_r")
		var al := skeleton.get_bone_global_pose(fl).origin
		var ar := skeleton.get_bone_global_pose(fr).origin
		var pel := skeleton.find_bone("pelvis")
		var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(pel)) if skeleton.get_bone_parent(pel) >= 0 else Transform3D.IDENTITY
		skeleton.set_bone_pose_position(pel, skeleton.get_bone_pose_position(pel) + par.basis.inverse() * fl_p)
		if grounded:
			_leg("l", fl, al, Vector3.UP, 0.0)
			_leg("r", fr, ar, Vector3.UP, 0.0)
	_rot("spine_02", fl_c * 0.5)
	_rot("spine_03", fl_c * 0.5)
	_rot("neck_01", fl_h * 0.4)
	_rot("Head", fl_h * 0.6)


func _rot(bone: String, v: Vector3) -> void:
	var l := v.length()
	if l < 0.001:
		return
	var i := skeleton.find_bone(bone)
	var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(i)).basis.orthonormalized()
	var g := Basis(v / l, minf(l, 0.7)) * skeleton.get_bone_global_pose(i).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(i, (par.inverse() * g).orthonormalized().get_rotation_quaternion())


# escolhe como o corpo dobra: pelo lugar que levou e para onde a força vai
func hurt_name(b: Dictionary) -> String:
	var f: Vector3 = global_transform.basis.orthonormalized().inverse() * (b["dir"] as Vector3)
	if f.y > 0.6:
		return "p/hurt_up"
	if f.y < -0.6:
		return "p/hurt_down"
	if f.z < -0.55:
		return "p/hurt_back"
	if b["region"] == "gut":
		return "p/hurt_gut"
	if absf(f.x) > 0.6:
		return "p/hurt_l" if f.x < 0.0 else "p/hurt_r"
	return "p/hurt_gut" if b["n"] in ["knee", "palm"] else "p/hurt_head"


# entra na dor sem mistura, já no meio do movimento: é isso que tira a cara de boneco
func play_hurt(b: Dictionary) -> void:
	var n := hurt_name(b)
	play(n, clampf(1.35 - 0.35 * float(b["power"]), 0.75, 1.3), true, 0.0)
	anim.seek(0.012, true)      # congela no começo da dor, com o punho ainda no rosto


# golpe que veio sem membro (ki, onda, explosão)
func plain_blow(from: Vector3, power: float) -> Dictionary:
	var d := global_position - from
	d.y *= 0.3
	d = d.normalized() if d.length() > 0.05 else global_transform.basis.z
	return {"n": "", "at": _bone_at("spine_03") - d * 0.14, "region": "chest", "dir": d, "power": power}


var world_ref = null
var foot_w := 0.0
var mola := 0.0              # joelho que cede: quanto o quadril está abaixo (m) e a que velocidade
var mola_v := 0.0
var crava := {"l": [false, Vector3.ZERO, Vector3.ZERO], "r": [false, Vector3.ZERO, Vector3.ZERO]}     # [preso, onde, quanto está fora do clipe]
var pisou := {"l": false, "r": false}
var pe_z := {"l": 0.0, "r": 0.0}
signal passo(lado: String, onde: Vector3)
var drop := 0.0
var foot_y := {"l": 0.0, "r": 0.0}


# pé no chão de verdade: cada pé acha a altura e a inclinação do terreno embaixo dele, o quadril
# desce até o pé mais baixo alcançar e o joelho dobra o do outro lado (cinemática inversa de dois ossos)
# GINGA: por cima do passo. A cabeça olha a curva antes, o ombro entra nela, o quadril chega depois; e nenhum passo é cópia do outro
var gi_y := 0.0
var gi_v := 0.0
var gi_a := 0.0
var gi_t := 0.0
var gi_w := 0.0
func _ginga(delta: float) -> void:
	if delta <= 0.0:
		return
	var vira := clampf(wrapf(rotation.y - gi_a, -PI, PI) / delta, -7.0, 7.0)
	gi_a = rotation.y
	var corre: bool = grounded and anim.assigned_animation in ["c/anda", "c/calma", "c/trota", "c/corre", "p/rush", "p/fuga"]
	var d := minf(delta, 0.033)
	gi_v += (((vira if corre else 0.0) - gi_y) * 90.0 - gi_v * 11.0) * d      # mola solta: passa do ponto e volta
	gi_y += gi_v * d
	if longe_da_camera():
		return
	_foge(delta)
	gi_w = move_toward(gi_w, 1.0 if corre else 0.0, delta * 5.0)
	if gi_w <= 0.0:
		return
	gi_t += delta
	var f := smoothstep(1.5, 9.0, velocity.length()) * gi_w
	var g := clampf(gi_y * 0.10, -0.42, 0.42) * gi_w
	_rot("spine_01", Vector3(0.03 * sin(gi_t * 1.3) * f, g * 0.35 + 0.05 * sin(gi_t * 0.9) * f, 0))
	_rot("spine_03", Vector3(0.03 * sin(gi_t * 2.1 + 1.0) * f, g * 0.55, 0.045 * sin(gi_t * 1.1) * f))
	_rot("Head", Vector3(0, g * 0.60, 0))


# O CORPO CRESCE COM A VELOCIDADE (aprendido num vídeo que o João mandou): andar, trotar e correr não são a mesma pose mais depressa.
# O tronco deita, o braço abre e o ombro torce contra o quadril, sempre aos poucos: nenhuma marcha troca de pose de repente.
const CRESCE := [[1.5, 0.0, 0.0, 0.0], [3.6, 0.0, 0.45, 6.0], [5.5, 6.0, 0.75, 8.0], [7.9, 10.0, 1.25, 6.0]]      # m/s, tronco, braço (quanto abre a mais), para a frente
var cor_w := 0.0
var cor_g := Vector3.ZERO
func _cresce(delta: float) -> void:
	var a: String = anim.assigned_animation
	var v := Vector2(velocity.x, velocity.z).length()
	cor_w = move_toward(cor_w, 1.0 if grounded and a in ["c/trota", "c/corre", "p/rush", "p/fuga"] and not is_instance_valid(carry) else 0.0, delta * 4.0)
	if cor_w <= 0.0:
		return
	var q := Vector3.ZERO
	for i in CRESCE.size():
		if v <= CRESCE[i][0] or i == CRESCE.size() - 1:
			var b: Array = CRESCE[i]
			var c: Array = CRESCE[maxi(i - 1, 0)]
			var u := clampf((v - c[0]) / maxf(b[0] - c[0], 0.01), 0.0, 1.0)
			q = Vector3(lerpf(c[1], b[1], u), lerpf(c[2], b[2], u), lerpf(c[3], b[3], u))
			break
	if a in ["p/rush", "p/fuga"]:
		q = Vector3(lerpf(5.0, 9.0, smoothstep(9.0, 14.0, v)) if a == "p/rush" else 0.0, 0.0, 0.0)      # esta já nasceu aberta
	cor_g = cor_g.lerp(q, 1.0 - exp(-7.0 * delta))
	var w := smoothstep(0.0, 1.0, cor_w)
	var t := deg_to_rad(cor_g.x) * w
	_rot("spine_01", Vector3(t * 0.45, 0, 0))
	_rot("spine_02", Vector3(t * 0.35, 0, 0))
	_rot("spine_03", Vector3(t * 0.20, 0, 0))
	_rot("neck_01", Vector3(-t * 0.30, 0, 0))
	_rot("Head", Vector3(-t * 0.45, 0, 0))      # o olho continua no caminho
	if porte_w > 0.3 or tem_capuz:
		return          # braço ocupado, ou debaixo do manto
	var ang := {}
	for sd in ["l", "r"]:
		var c: Vector3 = skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin - skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin
		ang[sd] = atan2(c.z, maxf(-c.y, 0.02))
	var torce: float = clampf((ang.l - ang.r) * 0.16 * cor_g.y, -0.20, 0.20) * w
	_rot("spine_02", Vector3(0, -torce * 0.4, 0))
	_rot("spine_03", Vector3(0, -torce * 0.6, 0))
	_rot("Head", Vector3(0, torce * 0.8, 0))
	for sd in ["l", "r"]:
		_rot("upperarm_" + sd, Vector3(-((ang[sd] + 0.50) * cor_g.y + deg_to_rad(cor_g.z)) * w, 0, 0))


# quem foge olha para trás: um relance por cima do ombro, e o medo o vira de volta mais depressa do que virou
var medo_t := 3.0
var medo_l := 1.0
var medo_w := 0.0
func _foge(delta: float) -> void:
	var a: String = anim.assigned_animation
	var foge: bool = a.begins_with("p/lua_ar")
	medo_t -= delta if foge or medo_t < 0.9 else 0.0
	if medo_t <= 0.0:
		medo_t = randf_range(4.5, 9.0)
		medo_l = -medo_l if randf() < 0.7 else medo_l
	# se a árvore chega no meio do relance, a cabeça volta depressa, mas volta: não pula
	medo_w = move_toward(medo_w, 1.0 if foge or a.begins_with("p/lua_") and not a.begins_with("p/lua_vira") and not a.begins_with("p/lua_mola") else 0.0, delta * 7.0)
	if medo_t < 0.9 and medo_w > 0.0:
		var u := 0.9 - medo_t
		var k := smoothstep(0.0, 0.34, u) * (1.0 - smoothstep(0.62, 0.88, u)) * smoothstep(0.0, 1.0, medo_w)
		_rot("spine_03", Vector3(0, 0.30 * medo_l * k, 0))
		_rot("neck_01", Vector3(0, 0.38 * medo_l * k, 0))
		_rot("Head", Vector3(-0.06 * k, 0.62 * medo_l * k, 0.10 * medo_l * k))
	sonho_w = move_toward(sonho_w, 1.0 if a.begins_with("p/lua_ar") or a.begins_with("p/lua_sai") or a.begins_with("p/lua_chega") else 0.0, delta * 4.0)
	if sonho_w > 0.0:
		# mão mole: balança pela inércia do próprio braço, e cada uma no seu tempo
		sonho_t += delta
		var sw := sonho_w * sonho_w * (3.0 - 2.0 * sonho_w)
		for sd in ["l", "r"]:
			var g := 1.0 if sd == "l" else -1.0
			_rot("lowerarm_" + sd, Vector3(0.10 * sin(sonho_t * 4.1 + g), 0.12 * sin(sonho_t * 3.3 + g * 1.7), 0) * sw)
			_rot("hand_" + sd, Vector3(0.26 * sin(sonho_t * 6.3 + g * 1.3), 0.12 * sin(sonho_t * 5.1), 0.22 * sin(sonho_t * 4.7 + g * 2.0)) * sw)


var sonho_t := 0.0
var sonho_w := 0.0


# palma no galho: o pulso fica onde a árvore está, o cotovelo dobra para fora, e os dedos abraçam
var galho = null
func _galho() -> void:
	if galho == null:
		return
	# a variação desta vez: pernas e tronco um pouco para lá ou para cá, só no meio do movimento
	var an_: String = anim.assigned_animation
	if an_.begins_with("p/lua_mola") and anim.is_playing():
		var u := clampf(anim.current_animation_position / 0.84, 0.0, 1.0)
		var e := sin(u * PI) * 0.26
		var v: Array = galho.varia
		_rot("thigh_l", Vector3(v[0], 0, v[1] * 0.5) * e)
		_rot("thigh_r", Vector3(v[2], 0, v[3] * 0.5) * e)
		if galho.fase == 1:
			_rot("spine_02", Vector3(0, v[4], v[5] * 0.6) * e * smoothstep(0.0, 0.14, galho.solto))
	if galho.mao_w <= 0.0:
		return
	var w0: float = galho.mao_w
	var inv := skeleton.global_transform.affine_inverse()
	# a palma acompanha os ombros: no pião e na estrela o corpo roda em cima dela, e o punho não pode ficar para trás
	var om_ := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_l")).origin - skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_r")).origin
	var fr: Vector3 = (inv.basis * galho.rumo).normalized()
	var ci: Vector3 = (inv.basis * Vector3.UP).normalized()
	om_ -= ci * om_.dot(ci)
	if om_.length() > 0.12:
		fr = om_.normalized().cross(ci).normalized()
	for sd in ["l", "r"]:
		var w: float = w0 * float(galho.peso(sd))
		if w <= 0.0:
			continue
		var g := 1.0 if sd == "l" else -1.0
		var la := ci.cross(fr).normalized() * g
		# o cotovelo sai de onde a pose o deixou e vai abrindo para fora conforme a palma assume o peso
		var om := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin
		var al: Vector3 = inv * (galho.mao(sd) as Vector3)
		if galho.fase == 2:
			# antes do toque o braço vai chegando ao limite aos poucos: esticar até travar dava um estalo no ombro
			var lon := 0.4945 * model.scale.y
			var x := al.distance_to(om) / lon
			var macio := x if x < 0.80 else 1.0 - 0.20 * exp(-(x - 0.80) / 0.20)
			al = om + (al - om).normalized() * lon * lerpf(minf(x, 0.99), macio, smoothstep(0.0, 0.06, galho.resta))
		var ei := (skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin.lerp(al, w) - om).normalized()
		var ja := skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin - om
		ja -= ei * ja.dot(ei)
		var qr := la * 0.8 - fr * 0.55
		qr -= ei * qr.dot(ei)
		_arm(sd, al, w, _palm(sd, (fr + la * 0.35).normalized(), (ci - fr * 0.1).normalized()), ja.normalized().slerp(qr.normalized(), w) if ja.length() > 0.004 else qr)
		_dedos(sd, [0.34, 0.38, 0.42, 0.46, 0.30], 0.0, w)


func longe_da_camera() -> bool:
	var c := get_viewport().get_camera_3d()
	return c == null or c.global_position.distance_squared_to(global_position) > 600.0


var quebra_v := 17.0         # a partir daqui pedra e árvore não seguram ninguém
var chao_sabe := {"l": [], "r": []}
var parada = null            # os últimos passos de quem está parando (parada.gd)
func _feet(delta: float) -> void:
	if world_ref == null:
		var p = get_parent()
		while p and not (p.get("world") and p.get("world").has_method("ground")):
			p = p.get_parent()
		if p == null:
			return
		world_ref = p.world
	var cam := get_viewport().get_camera_3d()
	var on: bool = grounded and absf(pitch_extra) < 0.15 and not (anim.assigned_animation in ["Death01", "Hit_Knockback"]) and (cam == null or cam.global_position.distance_to(global_position) < 26.0)
	foot_w = move_toward(foot_w, 1.0 if on else 0.0, delta * 7.0)
	# mola do corpo: aterrissagem, freada e arranque dobram o joelho de verdade
	# em passos curtos: com o jogo a 12 quadros, um passo só passava do ponto e a perna dobrava e esticava sem parar
	var nm := clampi(ceili(delta / 0.016), 1, 12)
	for _k in nm:
		mola_v += (-mola * 260.0 - mola_v * 23.0) * delta / nm
		mola = clampf(mola + mola_v * delta / nm, -0.06, 0.34)
	var andando: bool = anim.assigned_animation in STRIDE and anim.is_playing()
	passada_v = lerpf(passada_v, passada if andando else 1.0, 1.0 - exp(-10.0 * delta))
	var rumo := Vector3(velocity.x, 0, velocity.z)
	rumo = rumo.normalized() if rumo.length() > 0.4 else Vector3.ZERO
	if foot_w <= 0.0:
		drop = 0.0
		return
	var S := skeleton.global_transform
	var Si := S.affine_inverse()
	var space := get_world_3d().direct_space_state
	var plan: Array = []
	var low := 0.0
	var gravado: bool = andando and anim.assigned_animation.begins_with("c/")
	# na velocidade máxima o corpo anda um passo inteiro por quadro: prender a sola no chão torcia o tornozelo
	var rema: bool = anim.assigned_animation == "p/fuga"
	for sd in ["l", "r"]:
		var fi := skeleton.find_bone("foot_" + sd)
		var A: Vector3 = S * skeleton.get_bone_global_pose(fi).origin
		# altura do pé medida no corpo, não no mundo: na curva ele deita, e o pé de fora parecia estar no ar
		var alto_p: float = (Si * A).y * S.basis.y.length()
		var toe: Vector3 = S * skeleton.get_bone_global_pose(skeleton.find_bone("ball_" + sd)).origin
		var puxa := rumo * ((A - global_position).dot(rumo) * (passada_v - 1.0))
		# sola no chão não anda: fica onde encostou até a perna esticar; no ar ela alcança o clipe de novo
		var cr: Array = crava[sd]
		# gente passa o pé rente ao chão: só pousou quando ele para de ir para a frente e começa a ficar para trás
		var z_: float = (A - global_position).dot(rumo)
		var indo: bool = gravado and (z_ - float(pe_z[sd])) / maxf(delta, 0.0001) > -0.45 * velocity.length()
		pe_z[sd] = z_
		var baixo: bool = andando and alto_p < (0.150 if gravado else 0.125) * model.scale.y and rumo != Vector3.ZERO and not indo and not rema
		if baixo and not pisou[sd] and not cr[0]:
			cr[0] = true
			cr[1] = A + puxa + cr[2]
		if cr[0]:
			var falta: Vector3 = cr[1] - A - puxa
			falta.y = 0.0
			if not andando or rema or (cr[1] - global_position).dot(rumo) < -lerpf(0.46, 0.60, clampf((velocity.length() - 5.0) / 6.0, 0.0, 1.0)) * model.scale.y or alto_p > 0.17 * model.scale.y or falta.length() > 1.1:
				cr[0] = false
			else:
				cr[2] = falta
		if not cr[0]:
			cr[2] *= exp(-(lerpf(16.0, 42.0, clampf((velocity.length() - 2.0) / 7.0, 0.0, 1.0)) if andando else 30.0) * delta)
		puxa += cr[2]
		A += puxa
		toe += puxa
		var fw := Vector3(toe.x - A.x, 0, toe.z - A.z)
		fw = fw.normalized() if fw.length() > 0.02 else global_transform.basis.z * -1.0
		var rt := fw.cross(Vector3.UP)
		var sabe: Array = chao_sabe[sd]
		if on_solid or sabe.is_empty() or (sabe[0] as Vector3).distance_squared_to(A) > 0.0002 or (sabe[1] as Vector3).dot(fw) < 0.995:
			# pé parado não pergunta de novo a altura do mesmo chão
			if andando and not on_solid and not sabe.is_empty() and alto_p > 0.17 * model.scale.y:
				# pé no ar, no meio da passada: basta a altura embaixo dele. A inclinação da sola se resolve quando ele desce
				var meio := _floor(space, A)
				sabe = [A, fw, meio, meio + float(sabe[3]) - float(sabe[2]), meio + float(sabe[4]) - float(sabe[2]), sabe[5]]
			else:
				sabe = [A, fw, _floor(space, A), _floor(space, A + fw * 0.16), _floor(space, A - fw * 0.07), _floor(space, A + rt * 0.07) - _floor(space, A - rt * 0.07)]
			chao_sabe[sd] = sabe if not on_solid else []
		var h: float = sabe[2]
		var hf: float = sabe[3]
		var hb: float = sabe[4]
		var hs: float = sabe[5]
		var pitch := clampf((hf - hb) / 0.23, -0.9, 0.9)
		var n := (Vector3.UP - fw * pitch - rt * clampf(hs / 0.14, -0.6, 0.6)).normalized()
		# numa quina, vale o ponto mais alto debaixo da sola
		var want := maxf(h, maxf(hf, hb) - 0.16 * absf(pitch)) - global_position.y + 0.088 * model.scale.y * (1.0 / maxf(n.y, 0.5) - 1.0) + 0.006
		want = clampf(want, -0.45, 0.5) if not rema else clampf(want, -0.16, 0.16)
		if not cr[0] and andando:
			want += minf(cr[2].length() * 0.30, 0.14)      # soltou lá atrás: levanta em vez de arrastar
		foot_y[sd] = lerpf(foot_y[sd], want, 1.0 - exp(-(38.0 if not on_solid else 16.0) * delta))
		plan.append([sd, fi, A, foot_y[sd], n, A.y - global_position.y, puxa])
		# o instante em que a sola encosta
		var alto: float = alto_p
		if alto < (0.150 if gravado else 0.125) * model.scale.y and not pisou[sd] and not indo:
			pisou[sd] = true
			if velocity.length() > 0.7:
				var pai = get_parent()
				if "molhado" in pai and pai.molhado != null and pai.molhado.nivel > 0.3:
					pai.molhado.pisa(self, Vector3(A.x, global_position.y + foot_y[sd], A.z))
				if "pegadas" in pai and pai.pegadas != null and pai.world.frio > 0.3:
					pai.pegadas.pisa(self, sd, Vector3(A.x, global_position.y + foot_y[sd], A.z), clampf(0.75 + velocity.length() * 0.03, 0.75, 1.0))
				passo.emit(sd, Vector3(A.x, global_position.y + foot_y[sd], A.z))
		elif alto > 0.17 * model.scale.y:
			pisou[sd] = false
		low = minf(low, foot_y[sd])
	drop = lerpf(drop, low, 1.0 - exp(-14.0 * delta))
	var desce := drop - mola * model.scale.y
	model.position.y += desce * foot_w
	S = skeleton.global_transform
	Si = S.affine_inverse()
	for q in plan:
		_leg(q[0], q[1], Si * (S * skeleton.get_bone_global_pose(q[1]).origin + q[6] * foot_w + Vector3(0, (q[3] - desce) * foot_w, 0)), (Si.basis * q[4]).normalized(), foot_w * (1.0 - smoothstep(0.05, 0.24, q[5] - 0.09 * model.scale.y)))
	if parada != null and parada.w > 0.0:
		parada.perna(delta)


func _floor(space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	if not on_solid:
		return world_ref.ground(p.x, p.z)
	return world_ref.stand(space, Vector3(p.x, global_position.y, p.z), 0.45, 0.5)


# dois ossos: leva o tornozelo ao alvo sem mudar para onde o joelho aponta; depois deita a sola na ladeira
func _leg(sd: String, fi: int, goal: Vector3, n: Vector3, flat: float) -> void:
	var ti := skeleton.find_bone("thigh_" + sd)
	var ci := skeleton.find_bone("calf_" + sd)
	var gt := skeleton.get_bone_global_pose(ti)
	var gc := skeleton.get_bone_global_pose(ci)
	var gf := skeleton.get_bone_global_pose(fi)
	var H := gt.origin
	var K := gc.origin
	var A := gf.origin
	var a := H.distance_to(K)
	var b := K.distance_to(A)
	var to := goal - H
	var L := clampf(to.length(), absf(a - b) + 0.02, (a + b) * 0.9985)
	var d := to.normalized()
	var bend := (K - H) - d * (K - H).dot(d)
	if bend.length() < 0.012:
		bend = bend + (Vector3(0, 0, 1) - d * d.z) * 0.02     # perna esticada: o joelho dobra para a frente
	if anim.assigned_animation in STRIDE or parada != null and parada.w > 0.0:
		# correndo ou andando, joelho dobra para a frente: na ladeira a perna encolhia e ele abria para o lado
		bend = Vector3(bend.x * 0.3, bend.y, maxf(bend.z, 0.35 * bend.length()))
		bend -= d * bend.dot(d)
	bend = bend.normalized()
	var co := clampf((a * a + L * L - b * b) / (2.0 * a * L), -1.0, 1.0)
	var K2 := H + d * (a * co) + bend * (a * sqrt(1.0 - co * co))
	var A2 := H + d * L
	var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(ti)).basis.orthonormalized()
	var bt := Basis(_arc(K - H, K2 - H)) * gt.basis.orthonormalized()
	var bc := Basis(_arc(A - K, A2 - K2)) * gc.basis.orthonormalized()
	var tilt := Quaternion.IDENTITY.slerp(_arc(Vector3.UP, n), flat)
	var bf := Basis(tilt) * gf.basis.orthonormalized()
	skeleton.set_bone_pose_rotation(ti, (par.inverse() * bt).orthonormalized().get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(ci, (bt.inverse() * bc).orthonormalized().get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(fi, (bc.inverse() * bf).orthonormalized().get_rotation_quaternion())


# mão que encosta no corpo encosta de verdade: gesto -> [lado, osso, ponto do pulso, dedos, costas da mão, início, fim]
const TOUCH := {
	"p/scout": ["r", "Head", Vector3(-0.140, 1.674, 0.116), Vector3(0.93, 0.34, 0.06), Vector3(-0.28, 0.88, 0.38), 0.30, 3.25],
	# gesto que encosta: a mão chega na testa, no queixo, na cabeça, no peito. [.., dedos, vaivém]
	"p/a_testa": ["r", "Head", Vector3(-0.070, 1.648, 0.150), Vector3(0.62, 0.78, -0.12), Vector3(0.05, 0.12, 0.99), 0.05, 2.35, 0.16, 0.0],
	"p/a_pensa": ["r", "Head", Vector3(-0.050, 1.490, 0.132), Vector3(0.36, 0.92, -0.14), Vector3(-0.45, 0.10, 0.88), 0.10, 2.0, 0.72, 0.0],
	"p/a_coca": ["r", "Head", Vector3(-0.168, 1.592, 0.050), Vector3(0.36, 0.86, -0.36), Vector3(-0.86, 0.36, 0.36), 0.05, 1.45, 0.42, 0.016],
	"p/a_peito": ["r", "spine_03", Vector3(-0.085, 1.345, 0.150), Vector3(0.93, 0.34, 0.0), Vector3(0.0, 0.05, 1.0), 0.15, 2.5, 0.10, 0.0],
	"p/hip": ["l", "pelvis", Vector3(0.205, 1.075, -0.070), Vector3(-0.15, -0.45, 0.88), Vector3(0.95, 0.15, 0.22), 0.30, 4.70],
	"p/hip_l": ["l", "pelvis", Vector3(0.205, 1.075, -0.070), Vector3(-0.15, -0.45, 0.88), Vector3(0.95, 0.15, 0.22), 0.20, 99.0],
}
var touch_w := 0.0
var fold_w := 0.0
var cast_t := 9.0                 # tempo desde a última rajada de ki
var cast_side := "r"
var cast_dir := Vector3.FORWARD
var touch_a := ""
var clear := {"l": Vector3.ZERO, "r": Vector3.ZERO}


var cast_ritmo := 1.0
var cast_duas := false            # a última do combo sai das duas mãos
func _hands(delta: float) -> void:
	if cast_t < 0.55:
		# braço da rajada: vai ao alvo, dá o coice e volta, por cima de qualquer movimento
		var w := smoothstep(0.0, 0.09 / cast_ritmo, cast_t) * (1.0 - smoothstep(0.30, 0.55, cast_t))
		var aim := (skeleton.global_transform.basis.orthonormalized().inverse() * cast_dir).normalized()
		var ch := skeleton.find_bone("spine_03")
		var G := skeleton.get_bone_global_pose(ch).basis.orthonormalized()
		var up := G * skeleton.get_bone_global_rest(ch).basis.orthonormalized().inverse() * Vector3.UP
		var fw := G * skeleton.get_bone_global_rest(ch).basis.orthonormalized().inverse() * Vector3(0, 0, 1)
		var fl := aim - up * aim.dot(up)
		var yaw := clampf(fw.signed_angle_to(fl, up), -0.95, 0.95) if fl.length() > 0.2 else 0.0
		var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(ch)).basis.orthonormalized()
		skeleton.set_bone_pose_rotation(ch, (par.inverse() * Basis(up, yaw * 0.7 * w) * G).orthonormalized().get_rotation_quaternion())
		var toca := cast_t * cast_ritmo
		var kick := 0.09 * smoothstep(0.09, 0.13, toca) * (1.0 - smoothstep(0.13, 0.28, toca))
		# em sequência, a mão que acabou de atirar recolhe enquanto a outra vai: as duas trabalham juntas
		var outra := "l" if cast_side == "r" else "r"
		for sd in [cast_side, outra]:
			var ww := w
			var alc := 0.475 - kick
			if sd == outra:
				if cast_duas:
					alc = 0.475 - kick
				elif cast_ritmo > 1.05:
					ww = 1.0 - smoothstep(0.30, 0.55, cast_t)
					alc = lerpf(0.42, 0.24, smoothstep(0.0, 0.10 / cast_ritmo, cast_t))
				else:
					continue
			if cast_duas:
				alc -= 0.20 * (1.0 - smoothstep(0.10, 0.17, cast_t))
			var sh := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin
			if cast_duas:
				sh = sh.lerp((sh + skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + ("l" if sd == "r" else "r"))).origin) * 0.5, 0.55)
			_arm(sd, sh + aim * alc, ww, _palm(sd, (up + aim * 0.15).normalized(), -aim))
	var a := String(anim.assigned_animation)
	var on := false
	if TOUCH.has(a) and not a in CRUZA:
		var c: Array = TOUCH[a]
		on = anim.current_animation_position > c[5] and anim.current_animation_position < c[6]
		# solta o gesto anterior antes de encostar no novo
		if touch_a != a and touch_w > 0.0:
			on = false
		else:
			touch_a = a
	touch_w = move_toward(touch_w, 1.0 if on else 0.0, delta * 3.2)
	if touch_w > 0.0 and touch_a != "":
		var c: Array = TOUCH[touch_a]
		var b := skeleton.find_bone(c[1])
		var m := skeleton.get_bone_global_pose(b) * skeleton.get_bone_global_rest(b).affine_inverse()
		var p: Vector3 = c[2]
		if c[1] == "pelvis":
			p += Vector3(0.022 + leg_thick * 0.45, 0, 0)
		var hs: String = c[0]
		var fd: Vector3 = c[3]
		var bk: Vector3 = c[4]
		if c[1] == "spine_03":
			p.z += thick
		if c.size() > 7:
			p += fd * sin(sway_t * 26.0) * float(c[8])
			if is_instance_valid(carry) and carry.has_meta("grip") and carry.has_meta("r"):
				# a direita está ocupada: usa a esquerda
				hs = "l"
				p.x = -p.x
				fd.x = -fd.x
				bk.x = -bk.x
		var tw := touch_w * touch_w * (3.0 - 2.0 * touch_w)
		_arm(hs, m * p, tw, m.basis.orthonormalized() * _palm(hs, fd, bk))
		if c.size() > 7:
			_fingers(hs, float(c[7]) * tw)
	# braços cruzados: a direita entra debaixo do braço esquerdo, a esquerda pousa no bíceps direito
	fold_w = move_toward(fold_w, 0.0, delta * 3.0)
	if fold_w > 0.0:
		var fw := fold_w * fold_w * (3.0 - 2.0 * fold_w)
		var cb := skeleton.find_bone("spine_03")
		var m := skeleton.get_bone_global_pose(cb).basis.orthonormalized() * skeleton.get_bone_global_rest(cb).basis.orthonormalized().inverse()
		var at := func(sd: String, k: float) -> Vector3:
			return skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin.lerp(skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin, k)
		_arm("r", at.call("l", 0.74) + m * Vector3(-0.115, -0.035, 0.050 + thick), fw, m * _palm("r", Vector3(0.88, -0.05, -0.46), Vector3(0.42, 0.15, 0.90)))
		_arm("l", at.call("r", 0.66) + m * Vector3(0.090, 0.010, 0.088 + thick * 1.6), fw, m * _palm("l", Vector3(-0.93, 0.10, -0.34), Vector3(-0.32, 0.12, 0.94)))
	# fora dos golpes, a mão nunca entra na perna, no quadril nem na calça larga
	var busy_now: bool = String(get("action")) in ["atk", "flurry", "pursue", "beam", "dash"] if get("action") != null else false
	for sd in ["l", "r"]:
		var push := Vector3.ZERO
		if fold_w < 0.3 and cruz < 0.3 and ato_w < 0.3 and not busy_now and not (touch_w > 0.3 and TOUCH[touch_a][0] == sd) and not (cast_t < 0.5 and cast_side == sd):
			var h := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin
			var k := h + (h - skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin).normalized() * 0.09
			for q in [["thigh_" + sd, "calf_" + sd, 0.092 + leg_thick * 0.8], ["pelvis", "spine_02", 0.150 + thick]]:
				var A := skeleton.get_bone_global_pose(skeleton.find_bone(q[0])).origin
				var B := skeleton.get_bone_global_pose(skeleton.find_bone(q[1])).origin
				if q[0] == "pelvis":
					A.y -= 0.06
				for pt in [h, k]:
					var s := clampf((pt - A).dot(B - A) / maxf((B - A).length_squared(), 0.0001), 0.0, 1.0)
					var o: Vector3 = pt - (A + (B - A) * s)
					var d := o.length()
					var need: float = q[2] + 0.045
					if d < need and d > 0.001:
						var v := o * ((need - d) / d)
						if v.length() > push.length():
							push = v
		clear[sd] = clear[sd].lerp(push.limit_length(0.16), 1.0 - exp(-14.0 * delta))
		if clear[sd].length() > 0.003:
			_arm(sd, skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin + clear[sd], 1.0, null)
	_carry(delta)


# punho de gente: dobra até um limite, nunca fica virado para trás
func _wrist(sd: String, most: float) -> void:
	var i := skeleton.find_bone("hand_" + sd)
	var r := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	var q := skeleton.get_bone_pose_rotation(i)
	var a := rad_to_deg(r.angle_to(q))
	if a > most:
		skeleton.set_bone_pose_rotation(i, r.slerp(q, most / a))


# fecha ou abre os dedos de uma mão só
# mão de gente nunca fecha igual: o mindinho puxa a fila e o indicador fica para trás
const DEDO := {"index": 0.70, "middle": 0.90, "ring": 1.08, "pinky": 1.24, "thumb": 1.0}

func _fingers(sd: String, curl_all: float, junto := false) -> void:
	for f in ["index", "middle", "ring", "pinky", "thumb"]:
		var curl: float = curl_all * lerpf(DEDO[f], 1.0, smoothstep(0.7, 1.0, curl_all)) + (0.05 if curl_all < 0.3 and f != "thumb" else 0.0)
		if junto:
			curl = curl_all      # apertando uma coisa dura, os dedos fecham todos iguais
		for j in 3:
			var i := skeleton.find_bone("%s_0%d_%s" % [f, j + 1, sd])
			if i < 0:
				continue
			var pr := skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized()
			var c := Poses.polegar(skeleton, sd, j, curl) if f == "thumb" else Basis(Vector3(0, 0, 1), (-1.35 if sd == "l" else 1.35) * curl * Poses.DOBRA[j])
			skeleton.set_bone_pose_rotation(i, (pr.inverse() * c * pr * skeleton.get_bone_rest(i).basis.orthonormalized()).get_rotation_quaternion())




# vira múmia: some roupa, cabelo e acessório; fica a faixa e os olhos
func wrap_up() -> void:
	for c in cloth:
		c.visible = false
	for x in panos + tails + extras:
		if x is Node3D:
			x.visible = false
	for c in skeleton.get_children():
		if c is BoneAttachment3D and not c.has_meta("fixed"):
			c.visible = false
	body_mat.set_shader_parameter("pattern", 5.0)
	body_mat.set_shader_parameter("bulk", 0.022)
	line_mat.set_shader_parameter("bulk", 0.022)
	face_mat.set_shader_parameter("mummy", 1.0)


# dentro de uma fantasia: o tronco some, ficam a cabeça e as pernas
func in_costume() -> void:
	for c in cloth:
		c.visible = false
	for x in panos + tails + extras:
		if x is Node3D:
			x.visible = false
	for b in skeleton.get_children():
		if b is BoneAttachment3D and not b.has_meta("fixed") and not b.bone_name in ["Head", "neck_01"]:
			b.visible = false
	body_mat.next_pass = null
	body_mat.set_shader_parameter("pattern", 6.0)


# objeto da conversa: fica preso ao peito (ou à cabeça) e as mãos vão até ele
var carry: Node3D = null
var talking_now := false
var carry_w := 0.0
var carry_read := false      # lendo: o objeto vira para quem segura

func give(n: Node3D, read := false) -> void:
	let_go()
	carry = n
	carry_read = read
	carry_w = 0.0
	if n:
		add_child(n)
		n.top_level = true
		if n.get_meta("id") == "capacete" and is_instance_valid(hair_node):
			hair_node.visible = false
		_carry(0.0)


func let_go() -> void:
	if is_instance_valid(hair_node):
		hair_node.visible = true
	if is_instance_valid(carry):
		carry.queue_free()
	carry = null


func _carry(delta: float) -> void:
	if not is_instance_valid(carry):
		return
	carry_w = move_toward(carry_w, 1.0, delta * 3.5)
	var w := smoothstep(0.0, 1.0, carry_w)
	var bi := skeleton.find_bone(carry.get_meta("bone", "spine_03"))
	var rest: Vector3 = skeleton.get_bone_global_rest(bi).origin
	var m := skeleton.get_bone_global_pose(bi) * skeleton.get_bone_global_rest(bi).affine_inverse()
	m.basis = m.basis.orthonormalized()
	var at: Vector3 = carry.get_meta("at")
	var turn := Basis()
	if not carry.has_meta("bone"):
		at.z += thick
		# de pé, mesmo com o peito balançando
		m.basis = m.basis.slerp(Basis(), 0.75)
		if carry_read:
			turn = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.45)
			at += Vector3(0, -0.02, 0.02)
	# gira em volta do peito, não do chão
	m.origin = skeleton.get_bone_global_pose(bi).origin - m.basis * rest
	var t := Transform3D(m.basis * turn, m * (at - Vector3(0, 0.22 * (1.0 - w), 0.0)))
	if carry.has_meta("grip"):
		# o objeto vem até onde os dois braços alcançam
		var short := 0.0
		for sd in ["r", "l"]:
			if carry.has_meta(sd):
				var gk := _grab(sd, t)
				var sh := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + (sd if not carry_read or not carry.has_meta("l") else ("l" if sd == "r" else "r")))).origin
				short = maxf(short, sh.distance_to(gk[0]) - _arm_len() * 0.93)
		t.origin.z -= clampf(short * 1.25, 0.0, 0.16) * w
	carry.global_transform = skeleton.global_transform * t
	# só aparece quando a mão já está chegando nele
	carry.visible = model.visible and (w > 0.30 or carry.has_meta("bone"))
	for sd in ["r", "l"]:
		# virado para quem lê, os lados trocam
		var k: String = sd if not carry_read or not carry.has_meta("l") else ("l" if sd == "r" else "r")
		if carry.has_meta(k):
			if carry.has_meta("grip"):
				_grip(sd, k, t, w)
				continue
			_arm(sd, t * (carry.get_meta(k) as Vector3), w, null)
			_wrist(sd, 20.0)
			_fingers(sd, 0.75 * w)


# [para onde vão os dedos, para onde olham as costas da mão, do pulso até o objeto, meia palma, dedos]
const GRIPS := {
	"folha": [Vector3(0.30, 0.30, 0.90), Vector3(-0.94, 0.10, 0.30), 0.085, 0.030, 0.90],
	"base": [Vector3(0.75, 0.0, 0.65), Vector3(0, -1, 0), 0.10, 0.026, 0.16],
	"haste": [Vector3(0.35, 0.10, 0.94), Vector3(-0.94, 0, 0.35), 0.085, 0.036, 0.98],
	"alca": [Vector3(0.30, -0.10, 0.95), Vector3(-0.80, 0.60, 0.2), 0.080, 0.030, 0.95],
	"abraco": [Vector3(0.93, 0.10, -0.30), Vector3(0.30, 0.0, 0.95), 0.090, 0.020, 0.22],
	"colo": [Vector3(0.90, 0.05, 0.40), Vector3(0.0, -0.80, 0.60), 0.060, 0.030, 0.22],
	"palma": [Vector3(0.45, 0.0, 0.89), Vector3(0, -1, 0), 0.105, 0.030, 0.22],
}

# DEDO NO MENU: a ponta do indicador direito vai até um ponto do mundo. O tronco ajuda quando o braço sozinho não alcança
var dedo_em := Vector3.INF     # onde (INF: solta)
var dedo_w := 0.0
var dedo_p := Vector3.ZERO     # onde a ponta está agora, no espaço do corpo
var ponta_l := 0.0
var mao_abre := 0.0            # 0 aponta com o indicador, 1 palma aberta virada para a frente (rolar a lista)
var mao_p := 0.3               # o quanto o punho dobra agora, em radianos a partir do antebraço
var mao_fase := 0.3            # 0 estendida, 1 dobrada para baixo
var mao_gancho := 0.0          # 1: dedos curvos, a mão voltando para outra puxada
var mao_g := 0.0
var mao_para := 0.0            # 1: menu parado, a mão espera no ar (foto da mão do João)
var mao_pa := 0.0
const MAO_PARADA := [[0.13, 0.30, 0.20], [0.15, 0.33, 0.21], [0.64, 0.72, 0.46], [0.76, 0.76, 0.50]]
var mao_at := 0.0              # o atraso dos dedos
const MAO_DOIS := [[0.08, 0.13, 0.10], [0.13, 0.17, 0.12], [0.86, 0.80, 0.50], [0.92, 0.84, 0.52]]
const MAO_GANCHO := [[0.36, 0.60, 0.42], [0.42, 0.64, 0.44], [0.88, 0.84, 0.54], [0.94, 0.88, 0.56]]
var mao_pv := 0.0
var mao_y := 0.0
var mao_yv := 0.0
var mao_va := 0.0              # quanto está aberta agora
var mao_v := Vector2.ZERO      # para onde a mão vai: o punho dobra no fim do empurrão
func _aponta(delta: float) -> void:
	var quer := dedo_em != Vector3.INF
	if not quer and dedo_w <= 0.0:
		mao_gancho = 0.0
		return
	dedo_w = move_toward(dedo_w, 1.0 if quer else 0.0, delta * (7.0 if quer else 3.0))
	if ponta_l <= 0.0:
		ponta_l = skeleton.get_bone_global_rest(skeleton.find_bone("hand_r")).origin.distance_to(skeleton.get_bone_global_rest(skeleton.find_bone("index_03_r")).origin) + 0.024
	if quer:
		var a := skeleton.global_transform.affine_inverse() * dedo_em
		dedo_p = a if dedo_w < 0.15 else dedo_p.lerp(a, 1.0 - exp(-lerpf(22.0, 8.5, mao_va) * delta))      # rolando, o braço vai atrás com calma
	mao_va = lerpf(mao_va, mao_abre, 1.0 - exp(-16.0 * delta))
	var w := smoothstep(0.0, 1.0, dedo_w)
	var ombro := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_r")).origin
	var falta := clampf(ombro.distance_to(dedo_p) - (_arm_len() + ponta_l) * 0.93, 0.0, 0.30)
	var vira := clampf(atan2(dedo_p.x - ombro.x, maxf(dedo_p.z - ombro.z, 0.05)), -0.9, 0.9)
	# estica: o ombro direito vai na frente e o corpo cai um pouco para o lado do ponto
	for b in ["spine_01", "spine_02", "spine_03"]:
		# para baixo ele se inclina um pouco; para o alto só estica o ombro, ninguém se curva para alcançar uma prateleira
		_rot(b, Vector3(falta * 0.30 * smoothstep(1.55, 1.10, dedo_p.y) + clampf(1.10 - dedo_p.y, 0.0, 0.4) * 0.16, vira * 0.13 + falta * 0.70, 0.0) * w)
	ombro = skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_r")).origin
	var dir := (dedo_p - ombro).normalized().lerp(Vector3(0, 0, 1), 0.35).normalized()
	var alvo := dedo_p - dir * ponta_l
	var mao := _palm("r", dir, Vector3(-0.25, 1, 0.1))
	var ded_m: Array = dedo_f.duplicate()
	if mao_va > 0.01:
		# DOIS DEDOS, como no vídeo do João: o punho puxa, indicador e médio varrem o ar atrás dele, anelar e mindinho ficam recolhidos.
		# mao_fase diz ONDE o gesto está (0 estendido para a folha, 1 dobrado para baixo): dedo parado, mão parada no meio do caminho.
		var dm := minf(delta, 0.033)
		mao_pv += ((lerpf(-0.28, 1.02, mao_fase) - mao_p) * 210.0 - mao_pv * 21.0) * dm
		mao_p += mao_pv * dm
		mao_yv += ((0.95 * clampf(mao_v.x, -0.8, 0.8) - mao_y) * 120.0 - mao_yv * 12.5) * dm
		mao_y += mao_yv * dm
		mao_g += (mao_gancho - mao_g) * (1.0 - exp(-13.0 * dm))
		mao_pa += (mao_para - mao_pa) * (1.0 - exp(-7.0 * dm))
		# quem manda é o antebraço: a mão dobra a partir dele, e o pulso quase não sai do lugar
		var ante := Vector3(0, 0.35, 0.94).normalized()
		var goal := dedo_p
		var cima := Vector3.UP
		for n in 2:
			cima = (Vector3.UP - ante * ante.y).normalized()
			goal = dedo_p - (ante * cos(0.35) - cima * sin(0.35)) * 0.085
			ante = (goal - _cotovelo("r", goal, COTO)).normalized()
		cima = (Vector3.UP - ante * ante.y).normalized()
		var fl := (ante * cos(mao_p) - cima * sin(mao_p) + Vector3(mao_y + 0.10, 0, 0)).normalized()
		var pb := _palm("r", fl, cima * cos(mao_p) + ante * sin(mao_p) + Vector3(-0.38, 0, 0))      # o polegar fica um pouco mais alto, sem força
		alvo = alvo.lerp(goal, mao_va)
		mao = Basis(mao.orthonormalized().get_rotation_quaternion().slerp(pb.orthonormalized().get_rotation_quaternion(), smoothstep(0.0, 1.0, mao_va)))
		# os dedos vêm atrás do punho: dobrando, eles ficam para trás, esticados; abrindo, chegam ainda curvos e só então esticam
		mao_at += (clampf(-mao_pv * 0.055, -0.20, 0.34) - mao_at) * (1.0 - exp(-20.0 * dm))
		for i in 5:
			var q := smoothstep(0.0, 1.0, clampf(mao_va * 1.5 - i * 0.12, 0.0, 1.0))
			if i == 4:
				ded_m[4] = lerpf(ded_m[4], clampf(lerpf(lerpf(0.16, 0.44, mao_g), 0.40, mao_pa) + mao_at * 0.25, 0.05, 0.9), q)
				continue
			var atr: float = mao_at * [1.0, 0.85, 0.25, 0.35][i]
			for j in 3:
				var ab: float = lerpf(lerpf(MAO_DOIS[i][j], MAO_GANCHO[i][j], mao_g), MAO_PARADA[i][j], mao_pa) + atr * [1.0, 0.7, 0.4][j]
				var era: float = ded_m[i][j] if ded_m[i] is Array else ded_m[i]
				if not ded_m[i] is Array:
					ded_m[i] = [era, era, era]
				ded_m[i][j] = lerpf(era, ab, q)
	_arm("r", alvo, w, mao, COTO)
	_dedos("r", ded_m, 0.0, w)


# QUEM SEGURA UMA ESPADA: os dedos fecham no cabo e o braço inteiro ajuda a virar a mão. Passou de uns 70 graus, o pulso dói:
# o cotovelo procura o lugar que alivia e o antebraço leva metade do giro. A mão e a lâmina ficam onde a pose mandou.
var emp_s := {"r": 0.0, "l": 0.0}
func _empunha(delta: float) -> void:
	if prancha == null or prancha.mao <= 0.0 or prancha.k >= 1.0:
		emp_s["r"] = 0.0
		emp_s["l"] = 0.0
		return
	var w: float = smoothstep(0.0, 1.0, prancha.mao)
	for sd in (["r", "l"] if prancha.par else ["r"]):
		var hi := skeleton.find_bone("hand_" + sd)
		var S := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin
		var E := skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin
		var gh := skeleton.get_bone_global_pose(hi)
		var bh := gh.basis.orthonormalized()
		var L := bh * skeleton.get_bone_global_rest(hi).basis.orthonormalized().inverse() * Vector3(0, 0, 1)
		var d := (gh.origin - S).normalized()
		var polo := (E - S) - d * (E - S).dot(d)
		var fora := Vector3(-0.7 if sd == "r" else 0.7, -0.6, -0.4)
		if polo.length() < 0.012:
			polo = fora - d * fora.dot(d)
		polo = polo.normalized()
		var lp := L - d * L.dot(d)
		var melhor := 0.0
		if lp.length() > 0.15:
			var ganha := INF
			for n in 15:
				var g := (n - 7) * 0.20
				var q := polo.rotated(d, g)
				var sobra := maxf(0.0, (-q).angle_to(lp) - 1.20) * lp.length()
				# cotovelo não entra no corpo nem sobe acima do ombro
				var custo := sobra * sobra * 2.2 + g * g * 0.35 + maxf(0.0, q.y - 0.15) * 2.0 + maxf(0.0, -q.dot(fora) + 0.05) * 1.6
				if custo < ganha:
					ganha = custo
					melhor = g
		emp_s[sd] = lerpf(emp_s[sd], melhor, 1.0 - exp(-12.0 * delta))
		_arm(sd, gh.origin, 1.0, bh, polo.rotated(d, emp_s[sd] * w))
		_fecha_mao(sd, w)


# A BAINHA É DE VERDADE: andando com a lâmina na mão, a outra segura a bainha para ela não bater na perna (é assim que se anda
# com espada na cintura). Nos outros movimentos, a mão que passaria por dentro dela desvia por fora.
const SEGURA_CASA := ["p/lam_anda", "p/lam_corre", "p/lam_fuga", "p/lam_panda"]
var casa_w := 0.0
var casa_fora := {"l": 0.0, "r": 0.0}
# de manto fechado ninguém cruza a mão nas costas: o pano (e a espada por cima dele) não deixa. O braço cai ao lado do corpo
var sob_w := {"l": 0.0, "r": 0.0}
func _sob_manto(delta: float) -> void:
	if not tem_capuz:
		return
	var fecha := 0.0
	for x in panos:
		if x is Manto:
			fecha = 1.0 - smoothstep(0.05, 0.40, x.abre)
	for sd in ["l", "r"]:
		var m := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin
		var c := skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin
		var o := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin
		var atras: float = maxf(smoothstep(0.03, -0.05, m.z - o.z), smoothstep(-0.05, -0.13, c.z - o.z))
		sob_w[sd] = lerpf(sob_w[sd], atras * fecha, 1.0 - exp(-16.0 * delta))
		if sob_w[sd] > 0.01:
			var s := 1.0 if sd == "l" else -1.0
			_arm(sd, Vector3(o.x + s * 0.05, o.y - 0.50, o.z + 0.09), sob_w[sd], null, Vector3(s * 0.9, -0.2, -0.25))


func _na_bainha(delta: float) -> void:
	if prancha == null or prancha.casas.is_empty() or prancha.dorme == "costas" or not prancha.visible or dedo_w > 0.0 or is_instance_valid(carry):
		casa_w = 0.0
		return
	var inv := skeleton.global_transform.affine_inverse()
	var segura: bool = prancha.dorme == "quadril" and armado and porte in SEGURA_CASA and prancha.mao > 0.9 and cast_t >= 0.55
	casa_w = move_toward(casa_w, 1.0 if segura else 0.0, delta * 4.5)
	var w := smoothstep(0.0, 1.0, casa_w)
	var tam: float = prancha.tam
	for c in prancha.casas.size():
		var T: Transform3D = inv * (prancha.descansa(1.0 if c == 0 else -1.0) as Transform3D)
		var z := T.basis.z.normalized()
		var x := T.basis.x.normalized()
		var n := T.basis.y.normalized()
		if n.dot(T.origin - skeleton.get_bone_global_pose(skeleton.find_bone("pelvis")).origin) < 0.0:
			n = -n
		for sd in ["l", "r"]:
			if prancha.par and prancha.mao > 0.5 or sd == "r" and prancha.mao > 0.5:
				continue          # mão ocupada com o cabo
			if sd == "l" and w > 0.0:
				continue
			var g := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd))
			var meio := g.origin + (skeleton.get_bone_global_pose(skeleton.find_bone("middle_01_" + sd)).origin - g.origin) * 1.35
			var v := meio - T.origin
			var perto: float = smoothstep(0.17, 0.09, absf(v.dot(x))) * smoothstep(-0.64 * tam, -0.50 * tam, v.dot(z)) * (1.0 - smoothstep(0.98 * tam, 1.10 * tam, v.dot(z)))
			var falta: float = maxf(0.0, 0.085 - v.dot(n)) * perto if v.dot(n) > -0.10 else 0.0
			casa_fora[sd] = lerpf(casa_fora[sd], falta, 1.0 - exp(-16.0 * delta))
			if casa_fora[sd] > 0.002:
				_arm(sd, g.origin + n * casa_fora[sd], 1.0, g.basis.orthonormalized())
		if c == 0 and w > 0.0:
			# a palma por fora, os dedos descendo e fechando por baixo, o polegar por cima apontando para a boca
			var dedo_d := (x * 0.94 - n * 0.16 + z * 0.20).normalized()
			var costa := (n - z * 0.10 - x * 0.20).normalized()
			var pulso := T.origin - z * 0.10 * tam - x * (0.098 * tam + 0.004) + n * (0.030 * tam + 0.030)
			_arm("l", pulso, w, _palm("l", dedo_d, costa), Vector3(0.45, -0.25, -1.0))
			_dedos("l", [[0.10, 0.52, 0.56], [0.10, 0.56, 0.58], [0.12, 0.58, 0.58], [0.16, 0.60, 0.58], 0.32], 0.0, w)


# fecha a mão num cabo, por cima do que a animação deixou
func _fecha_mao(sd: String, w: float) -> void:
	var antes := []
	for f in ["index", "middle", "ring", "pinky", "thumb"]:
		for j in 3:
			var i := skeleton.find_bone("%s_0%d_%s" % [f, j + 1, sd])
			if i >= 0:
				antes.append([i, skeleton.get_bone_pose_rotation(i)])
	_fingers(sd, 1.0)
	if w < 1.0:
		for q in antes:
			skeleton.set_bone_pose_rotation(q[0], (q[1] as Quaternion).slerp(skeleton.get_bone_pose_rotation(q[0]), w))


# a mão que aponta: indicador reto, os outros recolhidos junta por junta, o polegar deitado por cima do médio
var dedo_f: Array = [0.03, [0.95, 0.85, 0.60], [0.98, 0.88, 0.60], [1.0, 0.90, 0.60], 0.92]
const COTO := Vector3(-0.55, -1.0, -0.25)
# onde o cotovelo vai parar, com a mesma conta do _arm
func _cotovelo(sd: String, goal: Vector3, polo: Vector3) -> Vector3:
	var S := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_" + sd)).origin
	var E := skeleton.get_bone_global_pose(skeleton.find_bone("lowerarm_" + sd)).origin
	var a := S.distance_to(E)
	var b := E.distance_to(skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin)
	var L := clampf(S.distance_to(goal), absf(a - b) + 0.03, (a + b) * 0.995)
	var d := (goal - S).normalized()
	var co := clampf((a * a + L * L - b * b) / (2.0 * a * L), -1.0, 1.0)
	return S + d * (a * co) + (polo - d * polo.dot(d)).normalized() * (a * sqrt(1.0 - co * co))


func ponta_dedo() -> Vector3:
	var a := _bone_at("index_02_r")
	var b := _bone_at("index_03_r")
	return b + (b - a).normalized() * 0.024 * model.scale.y


func _arm_len() -> float:
	var a := skeleton.get_bone_global_rest(skeleton.find_bone("upperarm_r")).origin
	var b := skeleton.get_bone_global_rest(skeleton.find_bone("lowerarm_r")).origin
	return a.distance_to(b) + b.distance_to(skeleton.get_bone_global_rest(skeleton.find_bone("hand_r")).origin)


# onde fica o pulso para a palma encostar no objeto: [pulso, dedos, costas]
func _grab(k: String, t: Transform3D) -> Array:
	var g: Array = GRIPS[carry.get_meta("grip")]
	var x := Vector3(1.0 if k == "r" else -1.0, 1, 1)
	var f: Vector3 = (g[0] as Vector3) * x
	var b: Vector3 = (g[1] as Vector3) * x
	if carry_read:
		# quem lê segura por trás: os dedos saem do corpo dele, não do papel
		f.z = -f.z
		b.z = -b.z
	f = (t.basis * f).normalized()
	b = (t.basis * b).normalized()
	return [t * (carry.get_meta(k) as Vector3) - f * float(g[2]) + b * float(g[3]), f, b]


func _grip(sd: String, k: String, t: Transform3D, w: float) -> void:
	var q := _grab(k, t)
	_arm(sd, q[0], w, _palm(sd, q[1], q[2]))
	_fingers(sd, float(GRIPS[carry.get_meta("grip")][4]) * w)


# orientação da mão: para onde vão os dedos e para onde olham as costas dela
func _palm(sd: String, fingers: Vector3, back: Vector3) -> Basis:
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("hand_" + sd)).basis.orthonormalized()
	var sg := 1.0 if sd == "l" else -1.0
	var f := fingers.normalized()
	var u := (back - f * back.dot(f)).normalized()
	var from := Basis(Vector3(sg, 0, 0), Vector3.UP, Vector3(sg, 0, 0).cross(Vector3.UP))
	return Basis(f, u, f.cross(u)) * from.inverse() * rest


# braços cruzados no corpo novo: cada ombro tem a sua largura, então a mão procura o braço de verdade
const CRUZA := ["Idle_FoldArms_Loop", "p/fold", "p/flutua", "p/q_cruza", "p/fly_2", "p/fly_fast_2"]
var cruz := 0.0
var jeito := -1
var novo_cruz := true
func _cruza(delta: float) -> void:
	cruz = move_toward(cruz, 1.0 if String(anim.assigned_animation) in CRUZA else 0.0, delta * (2.4 if String(anim.assigned_animation) in CRUZA else 4.5))      # cruzar leva quase meio segundo
	if cruz <= 0.0:
		# quem desmancha a dobra da roupa é a conta de contato, logo adiante: desmanchar aqui e refazer lá mandava tudo duas vezes por quadro
		novo_cruz = true
		return
	if novo_cruz:
		# são dois jeitos de cruzar: cada vez sai um, e na rua cada pessoa tem o seu
		novo_cruz = false
		jeito = 1 - jeito if jeito >= 0 else randi() % 2
		acerto = []
	var w := smoothstep(0.0, 1.0, cruz)
	var ch := skeleton.find_bone("spine_03")
	var G := skeleton.get_bone_global_pose(ch).basis.orthonormalized() * skeleton.get_bone_global_rest(ch).basis.orthonormalized().inverse()
	var sl := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_l")).origin
	var sr := skeleton.get_bone_global_pose(skeleton.find_bone("upperarm_r")).origin
	var x := (sl - sr).normalized()
	var fw := (G * Vector3(0, 0, 1)).normalized()
	var up := fw.cross(x).normalized()
	var m := (sl + sr) * 0.5
	var h := (sl - sr).length() * 0.5
	# as duas mãos somem para dentro, entre o braço do outro lado e as costelas; muda só qual antebraço fica por cima
	var A := "l" if jeito == 0 else "r"
	var B := "r" if jeito == 0 else "l"
	var X := x if A == "l" else -x             # aponta para o lado do braço de cima
	# mede onde cada mão e cada dedo encosta quando a pose começa e mede de novo com o braço já parado no lugar: no começo ele ainda está subindo
	if acerto.is_empty() or acerto[0] != jeito:
		acerto_n = 0
		acerto_v = []
	acerto_n += 1
	# a conta é repartida: um quadro para a palma (3 voltas por vez), depois um dedo por quadro. Ninguém trava por causa de um braço cruzado
	for ini in [1, 14, 40]:
		if acerto_n >= ini and acerto_n < ini + 8:
			_acerta(A, B, m, h, X, up, fw, acerto_n - ini, ini == 40)
	if acerto_v.is_empty():
		acerto_v = acerto.duplicate(true)
	for i in [1, 2, 3, 5]:
		acerto_v[i] = lerpf(acerto_v[i], acerto[i], 0.14)
	_poe_cruz(A, B, m, h, X, up, fw, w, acerto_v[1], acerto_v[2], acerto_v[3], acerto_v[5])
	if w > 0.5:
		var fe := cruz_magro * 5.0      # braço fino: os dedos dobram mais, para caber atrás dele
		_dedos(B, [0.34 + fe, 0.38 + fe, 0.42 + fe, 0.46 + fe, 1.0])      # contorna as costelas para trás, por dentro do braço, sem furar ele
		_dedos(A, [0.22 + fe, 0.25 + fe, 0.28 + fe, 0.32 + fe, 0.75])      # rente ao peito, some atrás do braço; o polegar vai recolhido por dentro
	_pano_cede(w, fw)


static var acertos := {}
# ---------------------------------------------------------------- O CORPO NÃO SE ATRAVESSA
# Vale para qualquer pose: mão, punho e antebraço que entrarem no tronco, na cabeça, na coxa ou no outro braço são postos de volta
# na pele, os dedos abrem até só encostar, e a roupa cede onde é tocada.
const DEDOS := ["index", "middle", "ring", "pinky"]
var fora := {"l": Vector3.ZERO, "r": Vector3.ZERO}
var fora_alvo := {"l": Vector3.ZERO, "r": Vector3.ZERO}
var fora_v := {"l": Vector3.ZERO, "r": Vector3.ZERO}
var pousada := {"l": false, "r": false}
var resto_v := Vector3.ZERO
var colide_on := true
func _toque_pronto() -> bool:
	if an == null:
		return false
	if toque == null or toque_de != an.vestidas or toque.an != an:
		toque = preload("res://scripts/toque.gd").new(self)
		toque_de = an.vestidas.duplicate()
		toque.malhas = [[toque.mede("corpo_" + an.sx, load(an.DIR + "corpo_" + an.sx + ".res")), 0.0, 9.0]]
		for v in an.vestidas:
			toque.malhas.append([toque.mede(v[0], load(an.DIR + v[0] + ".res")), v[1], v[2]])
	return true


var toque_de: Array = [null]
func _colide(delta: float) -> void:
	if not colide_on or cruz > 0.0 or an == null or longe_da_camera() or int(get("passo_q") if "passo_q" in self else 1) > 1:
		if cedendo and cruz <= 0.0:
			_pano_cede(0.0, Vector3.FORWARD)
		return
	if an.porte_v.z > 0.012 or barrigudo:
		barrigudo = true
		var sp := skeleton.find_bone("spine_02")
		var bt := skeleton.get_bone_global_pose(sp).basis.orthonormalized() * skeleton.get_bone_global_rest(sp).basis.orthonormalized().inverse()
		for m in an.mats + an.linhas:
			m.set_shader_parameter("giro_t", bt)
	_cintura("l", delta)
	# peneira barata: mão longe do eixo do corpo não encosta em nada
	var peito := _ponto("spine_03")
	var quadril := _ponto("pelvis")
	var cabeca := _ponto("Head")
	var perto: Array = []
	for sd in ["l", "r"]:
		var h := _ponto("hand_" + sd)
		var e := _ponto("lowerarm_" + sd)
		var d := minf(_reta(h, quadril, cabeca), _reta((h + e) * 0.5, quadril, cabeca) + 0.04)
		var o := "r" if sd == "l" else "l"
		var c := minf(_reta(h, _ponto("thigh_l"), _ponto("calf_l")), _reta(h, _ponto("thigh_r"), _ponto("calf_r")))
		if d < 0.31 or c < 0.24 or h.distance_to(_ponto("hand_" + o)) < 0.24:
			perto.append(sd)
	if String(anim.assigned_animation).begins_with("p/lam_") or porte_w > 0.4:
		perto.clear()      # duas mãos no mesmo cabo: encostar uma na outra é o certo
	if dq_pose != anim.assigned_animation:
		dq_pose = anim.assigned_animation
		dq_t = 0.0
		for sd in ["l", "r"]:
			dq_quieto[sd] = [0, 0, 0, 0]
			dq_passo[sd] = [1.0, 1.0, 1.0, 1.0]
			pousada[sd] = false
	dq_t += delta
	for sd in ["l", "r"]:
		if not sd in perto:
			# saiu de perto: volta andando, sem estalo
			fora[sd] = (fora[sd] as Vector3).lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
			fora_alvo[sd] = Vector3.ZERO
			fora_v[sd] = Vector3.ZERO
			if sd == "l":
				resto_v = Vector3.ZERO
			_poe_fora(sd)
			_dedos_abrem(sd, delta, false, true)
	if perto.is_empty():
		if cedendo:
			_pano_cede(0.0, Vector3.FORWARD)
		return
	if not _toque_pronto():
		return
	# a conta cheia roda um quadro sim, dois não: entre uma e outra vale o último resultado, que muda devagar
	# parado, com a mão já no lugar e os dedos quietos, basta conferir de vez em quando
	var calmo: bool = dq_t > 1.5 and velocity.length_squared() < 0.04 if "velocity" in self else dq_t > 1.5
	if calmo:
		for sd in perto:
			if (dq_quieto[sd] as Array).min() < 3 or (fora_alvo[sd] as Vector3).distance_squared_to(fora[sd]) > 0.000004:
				calmo = false
	colide_v += 1
	var conta: bool = colide_v >= (9 if calmo else 3) or delta > 0.03 and not calmo
	if conta:
		colide_v = 0
	if conta:
		toque.olha()
	for sd in ["l", "r"]:
		if not sd in perto:
			continue
		if conta:
			var alvo := _tira(sd, sd == "r" or not "r" in perto)
			if sd in ENCOSTA.get(String(anim.assigned_animation), "") and alvo.length() < (0.030 if pousada[sd] else 0.004):
				alvo = _pousa(sd)
				pousada[sd] = true      # pousou, fica: não troca de ideia por causa de meio centímetro
			if sd == "l":
				alvo += resto_v
			if cint[sd] > 0.3:
				alvo = alvo.limit_length(0.006)      # na cintura quem mede a pele é a própria pose; o empurrão geral a tirava do corpo
			# menos de meio centímetro de diferença não vale o tremor
			if (fora_alvo[sd] as Vector3).distance_to(alvo) > 0.005 or alvo == Vector3.ZERO:
				fora_alvo[sd] = alvo
		var passo: Vector3 = ((fora_alvo[sd] as Vector3) - fora[sd]) * (1.0 - exp(-14.0 * delta))
		fora_v[sd] = (fora_v[sd] as Vector3).lerp(passo / maxf(delta, 0.001), 1.0 - exp(-20.0 * delta)).limit_length(1.4 if dq_t < 0.6 else 0.6)
		fora[sd] = (fora[sd] as Vector3) + (fora_v[sd] as Vector3) * delta
		_poe_fora(sd)
		if conta and sd == "l" and "r" in perto:
			toque.olha_braco()      # as duas juntas: a esquerda acha o lugar, a direita se ajeita em volta dela
	if conta and perto.size() == 2:
		# a direita já está no lugar: se a esquerda ainda encosta nela, cede o resto
		toque.olha()
		var resto := _tira("l", true)
		if resto.length() > 0.004:
			resto_v = (resto_v + resto * 0.35).limit_length(0.10)
		elif resto == Vector3.ZERO:
			resto_v *= 0.985
	# correndo, a mão passa pela coxa num piscar: quem desvia é o braço, dedo por dedo ninguém vê
	var corre: bool = "velocity" in self and velocity.length_squared() > 12.0 and anim.assigned_animation in STRIDE
	for sd in perto:
		_dedos_abrem(sd, delta, conta and not corre, corre)
	_pano_cede(1.0, Vector3.FORWARD)


# mão na cintura: o corpo entra no vão entre o polegar e o indicador. Quatro dedos na frente, polegar atrás.
# Nada de lugar decorado: com as medidas DESTE corpo (barriga, músculo, roupa, cinto, tamanho da mão) experimenta alguns encaixes
# na conta, sem mostrar, dá nota a cada um (entrou na pele? ficou no ar? o polegar está mesmo atrás?) e usa o melhor
var cint := {"l": 0.0, "r": 0.0}
var barrigudo := false
var cint_n := 0
var cint_e := Vector4.ZERO             # encaixe em uso: ângulo da raiz do indicador, afastamento, giro da mão, dobra dos dedos
var cint_alvo := Vector4.ZERO
var cint_T1 := Transform3D()
var cint_T2 := Transform3D()
# fim de cada falange do polegar DESENHADO, que não passa por cima dos ossos dele (fica uns 3 cm ao lado)
const FALANGE := [Vector3(0.768, 1.434, -0.008), Vector3(0.804, 1.432, 0.022), Vector3(0.828, 1.432, 0.046)]
const TETO_POL := [1.30, 0.70, 0.55]
func _cintura(sd: String, delta: float) -> void:
	var quer: bool = String(anim.assigned_animation) in ["p/hip", "p/hip_l"]
	cint[sd] = move_toward(cint[sd], 1.0 if quer else 0.0, delta * 3.2)
	if cint[sd] < 0.01 or not _toque_pronto():
		cint_n = 0
		cint_e = Vector4.ZERO
		return
	# a cintura dobra entre o quadril e a coluna: cada altura segue os dois ossos na medida em que a pele segue
	var pb := skeleton.find_bone("pelvis")
	var sb := skeleton.find_bone("spine_01")
	cint_T1 = skeleton.get_bone_global_pose(pb) * skeleton.get_bone_global_rest(pb).affine_inverse()
	cint_T2 = skeleton.get_bone_global_pose(sb) * skeleton.get_bone_global_rest(sb).affine_inverse()
	# a cintura não muda de tamanho: procura enquanto a mão chega e, com ela pousada, trava (medir sempre fazia os dedos passearem)
	cint_n += 1
	if cint_n in [1, 40]:
		if ded.is_empty():
			_prepara_dedos()
		cint_alvo = _encaixe(sd)
	if cint_e == Vector4.ZERO:
		cint_e = cint_alvo
	cint_e = cint_e.lerp(cint_alvo, 1.0 - exp(-6.0 * delta))
	var k := smoothstep(0.0, 1.0, cint[sd])
	var m := _mao_cintura(sd, cint_e)
	_arm(sd, m.origin, k, m.basis, cint_T1.basis.orthonormalized() * Vector3(1.0 if sd == "l" else -1.0, 0.05, -0.55))
	var dobra := cint_e.w
	var c := [dobra * 0.72, dobra * 0.50, dobra * 0.28]
	_dedos(sd, [c, c, c, [c[0] * 1.05, c[1] * 1.05, c[2]], 0.30], 0.0, k)
	var h := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd))
	var giros: Array = _polegar_volta(sd, h)[0]
	for j in giros.size():
		var i := skeleton.find_bone("thumb_0%d_%s" % [j + 1, sd])
		skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(giros[j], k))


# um ponto da pele em pose: ângulo em volta do corpo (0 = o lado da mão, + = frente), altura e quanto para fora
func _pele(sd: String, ang: float, y: float, fora_p := 0.0) -> Vector3:
	var sg := 1.0 if sd == "l" else -1.0
	var r: float = toque.raio(ang if sg > 0.0 else PI - ang, y) + fora_p
	var p := Vector3(sg * cos(ang) * r, y, -0.02 + sin(ang) * r)
	return (cint_T1 * p).lerp(cint_T2 * p, smoothstep(1.00, 1.16, y))


# distância até a pele (negativa = dentro) e o ângulo em volta do corpo
func _folga_cint(sd: String, p: Vector3) -> Vector2:
	var q := cint_T1.affine_inverse() * p
	q = q.lerp(cint_T2.affine_inverse() * p, smoothstep(1.00, 1.16, q.y))
	var dz := q.z + 0.02
	return Vector2(sqrt(q.x * q.x + dz * dz) - toque.raio(atan2(dz, q.x), q.y), atan2(dz, q.x if sd == "l" else -q.x))


# a mão chega de lado, com a palma para baixo em cima do osso do quadril, e abraça: dedos seguem pela frente, polegar por trás.
# De mão espalmada para a frente o polegar teria de virar 120 graus para ficar atrás, coisa que polegar nenhum faz
func _mao_cintura(sd: String, e: Vector4) -> Transform3D:
	var G := cint_T1.basis.orthonormalized()
	var fora_l := G * Vector3(1.0 if sd == "l" else -1.0, 0, 0)
	var frente := G * Vector3(0, 0, 1)
	var cima := G * Vector3.UP
	# roupa que abre para baixo (moletom, vestido): os dedos deitam por cima da aba em vez de mergulhar nela
	var g := e.x + 0.35
	g = g if sd == "l" else PI - g
	var aba: float = clampf((toque.raio(g, 1.00) - toque.raio(g, 1.07)) * 9.0, 0.0, 0.30)
	var dedos := (-fora_l * (0.62 + e.z) - cima * (0.32 - aba) + frente * (0.70 - e.z)).normalized()
	var costas := fora_l * 0.60 + cima * 0.72 + frente * 0.42
	costas = (costas - dedos * costas.dot(dedos)).normalized()
	var esc := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).basis.get_scale().x      # mão grande, passo grande
	var base := _palm(sd, dedos, costas) * Basis.from_scale(Vector3.ONE * esc)
	return Transform3D(base, _pele(sd, e.x, 1.066, e.y) - base * skeleton.get_bone_rest(skeleton.find_bone("index_01_" + sd)).origin)


# o polegar dá a volta: o fim de cada falange vai para o próximo ponto da pele, a tantos graus quanto o comprimento dela cobre neste corpo.
# Nunca abre além do que um polegar abre. Devolve [giros, pontos]
func _polegar_volta(sd: String, mao: Transform3D) -> Array:
	var giros: Array = []
	var pontos: Array = []
	var pai := mao
	var ang := 0.0
	var esc := mao.basis.get_scale().x
	for j in (pol[sd] as Array).size():
		var i: int = pol[sd][j][0]
		var g := pai * Transform3D(Basis(pol[sd][j][1][4] as Quaternion), skeleton.get_bone_rest(i).origin)
		var fim: Vector3 = skeleton.get_bone_global_rest(i).affine_inverse() * ((FALANGE[j] as Vector3) * Vector3(1.0 if sd == "l" else -1.0, 1, 1))
		if j == 0:
			ang = _folga_cint(sd, g.origin).y
		ang -= [0.036, 0.047, 0.034][j] * esc / maxf(toque.raio(ang if sd == "l" else PI - ang, 1.10) + 0.012, 0.09)
		var alvo := _pele(sd, ang, 1.100, [0.013, 0.014, 0.015][j])
		var q := Quaternion((g.basis * fim).normalized(), (alvo - g.origin).normalized())
		if q.get_angle() > TETO_POL[j]:
			q = Quaternion(q.get_axis(), TETO_POL[j])
		g.basis = Basis(q) * g.basis
		giros.append((pai.basis.orthonormalized().inverse() * g.basis.orthonormalized()).orthonormalized().get_rotation_quaternion())
		pontos.append(g * fim)
		pai = g
	return [giros, pontos]


func _nota_cintura(sd: String, e: Vector4) -> Array:
	var m := _mao_cintura(sd, e)
	var n := 0.0
	# raiz dos dedos: encosta, não entra
	for q in [["index_01_", 0.012, 1.0], ["pinky_01_", 0.030, 0.15]]:
		var f := _folga_cint(sd, m * skeleton.get_bone_rest(skeleton.find_bone(q[0] + sd)).origin).x - float(q[1])
		n += pow(f * 100.0, 2.0) * (6.0 if f < 0.0 else float(q[2]))
	var t: Array = _polegar_volta(sd, m)[1]
	for j in t.size():
		var f := _folga_cint(sd, t[j])
		var d := f.x - 0.012
		n += pow(d * 100.0, 2.0) * (9.0 if d < 0.0 else 1.2)
		if j == 2:
			n += pow(maxf(f.y + 0.46, 0.0) * 18.0, 2.0)       # a ponta fica pelo menos 26 graus para trás
	n += pow(maxf(0.40 - e.x, 0.0) * 9.0, 2.0)                # e os dedos, pela frente
	n += pow((e.x - 0.54) * 2.2, 2.0) + pow(e.z * 3.0, 2.0) + pow((e.y - 0.014) * 60.0, 2.0)
	# quanto os dedos fecham: a ponta do médio e a do mínimo param encostadas
	var melhor := 0.45
	var menor := INF
	for v in [0.06, 0.22, 0.38, 0.54, 0.72, 0.88]:
		var c := 0.0
		for d in [0, 1, 3]:
			var g := m
			for j in 3:
				var o: Array = ded[sd][d * 3 + j]
				g = g * Transform3D(((o[1] as Basis) * Basis(Vector3(0, 0, 1), (-1.35 if sd == "l" else 1.35) * v * [0.72, 0.50, 0.28][j] * Poses.DOBRA[j]) * (o[2] as Basis)).orthonormalized(), skeleton.get_bone_rest(o[0]).origin)
			var ponta := g * (skeleton.get_bone_rest(ded[sd][d * 3 + 2][0]).origin * 0.9)
			for p in [g.origin, ponta]:
				var f := _folga_cint(sd, p).x - 0.011
				c += pow(f * 100.0, 2.0) * (8.0 if f < 0.0 else [0.50, 0.15, 0.0, 0.04][d])
		if c < menor:
			menor = c
			melhor = v
	return [n + menor, melhor]


func _encaixe(sd: String) -> Vector4:
	var e := Vector4.ZERO
	var r: Array = []
	var nota := INF
	# começa de lugares bem diferentes: descer sempre do mesmo ponto parava no primeiro buraco
	for x0 in [0.54, 0.26, 0.80]:
		for z0 in [0.0, -0.24, 0.20]:
			var t := Vector4(x0, 0.018, z0, 0.45)
			r = _nota_cintura(sd, t)
			if float(r[0]) < nota:
				nota = r[0]
				e = t
				e.w = r[1]
	# uma coisa de cada vez, passo grande e depois pequeno
	for passo in [1.0, 0.7, 0.4, 0.2]:
		for d in [Vector4(0.24, 0, 0, 0), Vector4(0, 0.014, 0, 0), Vector4(0, 0, 0.16, 0)]:
			for sinal in [1.0, -1.0]:
				var t: Vector4 = e + d * passo * sinal
				t.x = clampf(t.x, 0.22, 1.05)
				t.y = clampf(t.y, 0.010, 0.060)
				t.z = clampf(t.z, -0.36, 0.40)
				r = _nota_cintura(sd, t)
				if float(r[0]) < nota:
					nota = r[0]
					e = t
					e.w = r[1]
					break
	return e


# poses em que a mão deve estar NA pele: se parou antes, vai até ela (um corpo magro não deixa a mão boiando)
const ENCOSTA := {"p/a_peito": "r", "p/a_pensa": "l"}
func _pousa(sd: String) -> Vector3:
	var h := _ponto("hand_" + sd)
	var palma := h.lerp(_ponto("middle_01_" + sd), 0.75)
	if anim.assigned_animation == &"p/a_pensa":
		return (_ponto("lowerarm_r") + Vector3(0, -0.052 - an.braco_g, 0.01) - palma).limit_length(0.28)      # segura o cotovelo do braço que pensa
	var d: float = toque.entrou(palma, sd) + 0.013
	if d > -0.004 or d < -0.13:
		return Vector3.ZERO
	# desce pelo lado em que a pele chega mais rápido
	var melhor := Vector3.ZERO
	var g := 0.0
	for v in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(0, -1, 0)]:
		var k: float = toque.entrou(palma + v * 0.02, sd) + 0.013 - d
		melhor += v * k
	if melhor.length() < 0.001:
		return Vector3.ZERO
	var dir := melhor.normalized()
	while g < 0.13 and toque.entrou(palma + dir * g, sd) + 0.013 < 0.0:
		g += 0.006
	return dir * g * smoothstep(-0.13, -0.08, d) if g < 0.13 else Vector3.ZERO


var colide_v := 0
func _poe_fora(sd: String) -> void:
	if (fora[sd] as Vector3).length() > 0.002:
		_arm(sd, _ponto("hand_" + sd) + fora[sd], 1.0, skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).basis.orthonormalized())


# para onde a mão tem que ir para não entrar em nada
func _tira(sd: String, com_braco: bool) -> Vector3:
	var h := _ponto("hand_" + sd)
	var e := _ponto("lowerarm_" + sd)
	var pts := [[h, 0.024, 1.0], [_ponto("middle_01_" + sd), 0.013, 1.0], [_ponto("index_03_" + sd), 0.0, 1.0], [_ponto("ring_03_" + sd), 0.0, 1.0], [h.lerp(e, 0.33), 0.030, 1.25], [h.lerp(e, 0.62), 0.036, 1.7]]
	var sai := Vector3.ZERO
	for volta in 3:
		var antes := sai
		for q in pts:
			var r: Vector3 = toque.empurra(q[0] + sai * (1.0 / q[2]), q[1], sd, com_braco)
			sai += r * q[2] * (1.0 if volta < 2 else 0.7)
		if antes.distance_to(sai) < 0.002:
			break
	return sai.limit_length(0.16)

static func _reta(p: Vector3, a: Vector3, b: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))


# Cada dedo procura a pele UMA vez e fica quieto. dq: 0 = como a pose manda, +1 = aberto reto, -1 = todo fechado.
# A cada erro para o outro lado o passo cai pela metade, então ele sempre para; depois de parado só mexe se a pele sair mesmo do lugar.
var dq := {"l": [0.0, 0.0, 0.0, 0.0], "r": [0.0, 0.0, 0.0, 0.0]}
var dq_alvo := {"l": [0.0, 0.0, 0.0, 0.0], "r": [0.0, 0.0, 0.0, 0.0]}
var dq_passo := {"l": [1.0, 1.0, 1.0, 1.0], "r": [1.0, 1.0, 1.0, 1.0]}
var dq_lado := {"l": [0, 0, 0, 0], "r": [0, 0, 0, 0]}
const ZERO4 := [0.0, 0.0, 0.0, 0.0]
var dq_limpo := {"l": false, "r": false}
var dq_quieto := {"l": [0, 0, 0, 0], "r": [0, 0, 0, 0]}
var dq_base := {"l": [], "r": []}
var dq_meu := {"l": [], "r": []}
var dq_pose := &""
var dq_t := 0.0
func _dedos_abrem(sd: String, delta: float, conta := true, livre := false) -> void:
	if ded.is_empty():
		_prepara_dedos()
	# dedo nenhum mexido por mim e ninguém pedindo: a pose já está certa, não há doze ossos para ler e escrever
	var zerado: bool = dq[sd] == ZERO4 and dq_alvo[sd] == ZERO4
	if zerado and dq_limpo[sd] and (livre or not conta):
		return
	dq_limpo[sd] = zerado
	var l: Array = ded[sd]
	if (dq_meu[sd] as Array).is_empty():
		for k in 12:
			dq_meu[sd].append(Quaternion(0, 0, 0, 0))
			dq_base[sd].append(Quaternion.IDENTITY)
	# só fecha quem pousou a mão de propósito; nas outras poses o desenho dos dedos é da pose (o sinal de quem medita, por exemplo)
	var fecha: bool = String(anim.assigned_animation) in ["p/a_peito", "p/a_pensa"]
	var anda := (5.0 if dq_t < 0.6 else 1.1) * delta
	for n in 4:
		var v: float = move_toward(dq[sd][n], 0.0 if livre else dq_alvo[sd][n], anda)
		dq[sd][n] = v
		for j in 3:
			var k := n * 3 + j
			var o: Array = l[k]
			var q := skeleton.get_bone_pose_rotation(o[0])
			# gravação que não mexe nos dedos deixa aqui o que EU escrevi no quadro passado: a conta sai da pose original, nunca de cima dela mesma
			if (dq_meu[sd][k] as Quaternion).is_equal_approx(q):
				q = dq_base[sd][k]
			else:
				dq_base[sd][k] = q
			if absf(v) > 0.01:
				var reto := ((o[1] as Basis) * (o[2] as Basis)).get_rotation_quaternion()
				if v > 0.0:
					q = q.slerp(reto, v)
				else:
					# não fecha além do que um dedo dobra
					q = q * Quaternion((o[2] as Basis).inverse() * Vector3(0, 0, 1), (-1.0 if sd == "l" else 1.0) * minf(-v * [0.85, 0.75, 0.45][j], maxf(0.0, [1.35, 1.45, 0.95][j] - q.angle_to(reto))))
			skeleton.set_bone_pose_rotation(o[0], q)
			dq_meu[sd][k] = skeleton.get_bone_pose_rotation(o[0])
		if livre:
			dq_alvo[sd][n] = 0.0
			dq_quieto[sd][n] = 0
			dq_passo[sd][n] = 1.0
			continue
		if not conta:
			continue
		var p1 := _ponto(DEDOS[n] + "_02_" + sd)
		var p2 := _ponto(DEDOS[n] + "_03_" + sd)
		var den: float = maxf(toque.entrou(p2, sd), toque.entrou(p2 + (p2 - p1) * 0.8, sd)) + toque.GORDO
		var base: float = toque.entrou(_ponto(DEDOS[n] + "_01_" + sd), sd)
		var quieto: int = dq_quieto[sd][n]
		var parado := quieto >= 3
		# para que lado precisa ir: 1 abre (entrou na pele), -1 fecha (palma pousada e dedo no ar), 0 está bom
		var lado := 0
		if den > (0.009 if parado else 0.001):
			lado = 1
		elif fecha and base > -0.035 and den < (-0.022 if parado else -0.008) and v > -0.95:
			lado = -1
		elif base < -0.050 and den < -0.012 and absf(v) > 0.02:
			lado = -1 if v > 0.0 else 1      # a mão saiu de perto: volta para a pose
		if lado == 0:
			dq_alvo[sd][n] = v
			dq_quieto[sd][n] = mini(quieto + 1, 3)
			continue
		if parado:
			# parado não acorda por um susto: a pele tem de continuar fora do lugar por um tempo
			dq_quieto[sd][n] = quieto + 1
			if quieto < 9:
				continue
			dq_passo[sd][n] = 0.6
			dq_lado[sd][n] = 0
		if dq_lado[sd][n] == -lado:
			dq_passo[sd][n] = float(dq_passo[sd][n]) * 0.5
			if float(dq_passo[sd][n]) < 0.13:
				dq_quieto[sd][n] = 3
				dq_alvo[sd][n] = v
				continue
		dq_lado[sd][n] = lado
		dq_quieto[sd][n] = 0
		dq_alvo[sd][n] = clampf(v + lado * 0.16 * float(dq_passo[sd][n]), -1.0, 1.0)
	if conta and not livre:
		# dedo nenhum fica sozinho apontando: acompanha os vizinhos
		for n in 4:
			var viz: float = dq_alvo[sd][1] if n == 0 else (dq_alvo[sd][2] if n == 3 else (float(dq_alvo[sd][n - 1]) + float(dq_alvo[sd][n + 1])) * 0.5)
			var solta := 0.06 if cint[sd] > 0.5 else 0.40      # na cintura a mão abre inteira, não dedo por dedo
			dq_alvo[sd][n] = clampf(dq_alvo[sd][n], viz - solta, viz + solta)


var acerto_n := 0
var acerto_v: Array = []
var acerto: Array = []        # [jeito, folga da mão de cima, folga do antebraço de baixo, folga entre os dois, dedos]
var toque
var cruz_magro := 0.0
func _poe_cruz(A: String, B: String, m: Vector3, h: float, X: Vector3, up: Vector3, fw: Vector3, w: float, mao: float, baixo: float, entre: float, alto: float) -> void:
	# quem manda é o COTOVELO: os dois caem junto das costelas, um pouco à frente, na mesma altura. Dali o antebraço vai para o outro lado
	# até onde o tamanho dele deixa. Antes a mão era levada ao outro braço à força: em ombro largo o braço esticava e o cotovelo subia
	var gr: float = an.braco_g if an else 0.0
	var R := 0.046 + thick * 0.4 + gr
	# quem cruza o braço fecha os ombros para a frente: sem isso o punho não chega e a mão fica pendurada no ar
	_rot("clavicle_" + A, X.cross(fw).normalized() * 0.36 * w)
	_rot("clavicle_" + B, (-X).cross(fw).normalized() * 0.36 * w)
	var SA := _ponto("upperarm_" + A)
	var SB := _ponto("upperarm_" + B)
	var a := SA.distance_to(_ponto("lowerarm_" + A))
	var b := _ponto("lowerarm_" + A).distance_to(_ponto("hand_" + A))
	# o cotovelo vem para dentro o quanto precisar para o punho encostar no braço do outro lado
	var dentro := clampf((SA.distance_to(SB) - b - 0.150) / a, 0.05, 0.40)
	var estreito := clampf((0.42 - SA.distance_to(SB)) / 0.06, 0.0, 1.0)
	var magro := clampf(0.092 - R + estreito * 0.004, 0.0, 0.050)
	cruz_magro = magro + estreito * 0.030
	# braço fino esconde menos mão: o punho para antes, senão a ponta do dedo sai do outro lado
	var EA := SA + (-up * 0.74 + fw * (0.50 + R * 0.8 + entre * 2.2 + baixo * 2.0) - X * dentro).normalized() * a
	var EB := SB + (-up * 0.80 + fw * (0.40 + R * 0.6 + baixo * 3.4) + X * dentro).normalized() * a
	var xa := (SA - EA).normalized()
	var xb := (SB - EB).normalized()
	# a de baixo se enfia entre o braço de cima e as costelas
	var WB := EB + (EA + xa * 0.075 - X * (R + 0.03 + magro * 0.7) + fw * (0.025 + baixo) - EB).normalized() * b
	var volta := fw * 0.40 * (1.0 - w)      # no caminho as mãos passam pela frente da barriga, não por dentro
	_arm(B, WB + volta, w, _palm(B, X * 0.62 - fw * 0.78 - up * 0.06, X * 0.78 + fw * 0.62), (_ponto("lowerarm_" + B) - SB).lerp(EB - SB, w))
	# a de cima passa por cima do antebraço e também some, entre o braço do outro lado e as costelas (pedido do João: as duas para dentro)
	# ombro estreito: o punho já chega perto do braço, então a mão entra mais baixa (abaixo do busto) e vira para trás mais cedo
	var fino := clampf((0.41 - SA.distance_to(SB)) / 0.06, 0.0, 1.0)
	# alto: quanto a mão sobe para pousar no antebraço, na dobra do cotovelo, em vez de entrar nele
	# o punho para na beirada de dentro do braço do outro lado; dali para a ponta, a mão some entre ele e as costelas
	var WA := EB + xb * 0.085 + X * (R + 0.004 + magro * 1.1) + up * alto * 0.35 + fw * (-0.012 + entre * 0.5 + mao * 0.5 * (1.0 - fino))
	var longe := WA - SA
	WA = SA + longe.normalized() * minf(longe.length(), (a + b) * 0.93)
	_arm(A, WA + volta * 1.3, w, _palm(A, -X * 0.66 - fw * 0.75 - up * 0.05, fw * 0.66 - X * 0.75), (_ponto("lowerarm_" + A) - SA).lerp(EA - SA, w))

func _ponto(b: String) -> Vector3:
	return skeleton.get_bone_global_pose(skeleton.find_bone(b)).origin


# encosta de verdade: afasta o que entrou no corpo e fecha cada dedo só até ele tocar a pele
func _acerta(A: String, B: String, m: Vector3, h: float, X: Vector3, up: Vector3, fw: Vector3, parte: int, ultima: bool) -> void:
	if acerto.is_empty() or acerto[0] != jeito:
		acerto = [jeito, 0.0, 0.0, 0.0, 0.043 + (an.braco_g * 0.7 if an else 0.0), 0.0]
	if an == null or int(get("passo_q") if "passo_q" in self else 1) > 1:
		return      # gente longe: ninguém vê dedo
	var ch := str([jeito, an.sx, an.porte_v, an.vestidas, snappedf(h, 0.001), snappedf(an.braco_g, 0.001), snappedf(thick, 0.001), medidas_ch])
	if acertos.has(ch):
		acerto = (acertos[ch] as Array).duplicate(true)      # corpo e roupa iguais já foram medidos
		return
	_toque_pronto()
	var guarda: Array = []
	for b in BRACOS:
		for sd in ["l", "r"]:
			var i := skeleton.find_bone(b + sd)
			if i >= 0:
				guarda.append([i, skeleton.get_bone_pose_rotation(i)])
	if parte < 4:
		var mao: float = acerto[1]
		var baixo: float = acerto[2]
		var entre: float = acerto[3]
		var vestido := false      # tem manga até o punho?
		for q in an.vestidas:
			vestido = vestido or float(q[2]) > 0.6
		var gb: float = maxf(0.040 + an.braco_g * 0.8, float(acerto[4]) * (0.85 if vestido else 1.0))      # com a manga: ela amassa um pouco, mas não some
		for volta in 2:
			for q in guarda:
				skeleton.set_bone_pose_rotation(q[0], q[1])      # sempre a partir da pose da animação, como no quadro de verdade
			_poe_cruz(A, B, m, h, X, up, fw, 1.0, mao, baixo, entre, acerto[5])
			toque.olha()
			# antebraço de baixo contra o peito
			var e1 := _ponto("lowerarm_" + B)
			var h1 := _ponto("hand_" + B)
			acerto[4] = clampf(toque.no_braco(e1.lerp(h1, 0.45), B), 0.040, 0.085)
			var fura := -1.0
			for k in [0.25, 0.45, 0.65, 0.85]:
				fura = maxf(fura, toque.no_tronco(e1.lerp(h1, k)) + gb * 0.55)
			if fura > 0.0:
				baixo = minf(baixo + maxf(fura - (0.022 if vestido else 0.006), 0.0) * 0.6, 0.045)      # o pano cede dois dedos, a pele quase nada: o resto quem resolve é o braço
			elif fura < -0.004:
				baixo = maxf(baixo + (fura + 0.004) * 0.6, -0.040)      # sobrou ar: o antebraço encosta na barriga
			# o de cima contra o de baixo
			var e2 := _ponto("lowerarm_" + A)
			var h2 := _ponto("hand_" + A)
			var c := Geometry3D.get_closest_points_between_segments(e1, h1, e2, h2)
			var falta: float = gb * 1.9 - (c[1] - c[0]).dot(fw)
			# a mão de cima desliza rente ao peito até sumir atrás do braço: nem dentro dele, nem no ar
			var pa := -1.0
			for n in ["index_01_", "middle_01_", "pinky_01_"]:
				var no := _ponto(n + A)
				for k in [0.0, 0.35, 0.7, 1.0]:
					pa = maxf(pa, toque.no_tronco(h2.lerp(no, k)) + 0.017)
			# a beirada da mão (lado do mindinho) descansa em cima do antebraço de baixo
			var pb := -1.0
			var mi := _ponto("pinky_01_" + A)
			for k in [0.0, 0.25, 0.5, 0.75, 1.0]:
				pb = maxf(pb, toque.no_braco(h2.lerp(mi, k), B) + 0.016)
			acerto[5] = clampf(float(acerto[5]) + clampf(pb, -0.015, 0.03) * 0.7, 0.0, 0.075)
			mao = clampf(mao + clampf(pa, -0.02, 0.03) * 0.8, 0.004, 0.11)
			entre = clampf(entre + clampf(falta, -0.02, 0.02) * 0.5, 0.0, 0.055)
		acerto[1] = mao
		acerto[2] = baixo
		acerto[3] = entre
	else:
		if ultima and parte == 7:
			acertos[ch] = acerto.duplicate(true)
	for q in guarda:
		skeleton.set_bone_pose_rotation(q[0], q[1])


const BRACOS := ["clavicle_", "upperarm_", "lowerarm_", "hand_", "upperarm_twist_01_", "lowerarm_twist_01_"]
# mão de gente: dedo nenhum fica duro nem apontando sozinho; quem parou cedo demais acompanha o vizinho, e a ponta sempre dobra um pouco
var medidas_ch := ""
# diz à roupa onde estão os antebraços: ela afunda ali em vez de ser atravessada
var cedendo := false
var cede_n := -1
var cede_q := 0
var cede_de := -1
var cede_a: Array = []
var cede_b: Array = []
var cede_f: Array = []
# braço cruzado: além dos dois antebraços na barriga, a mão aperta o peito, as costelas e a manga, e uma manga aperta a outra
func _apertos(fw: Vector3) -> Array:
	var A := "l" if jeito == 0 else "r"
	var B := "r" if jeito == 0 else "l"
	var la := 1.0 if A == "l" else -1.0
	var r := [[], [], [], []]
	var poe := func(p: Vector3, q: Vector3, raio: float, f: Vector3, lado: float) -> void:
		r[0].append(Vector4(p.x, p.y, p.z, raio))
		r[1].append(q)
		r[2].append(f.normalized())
		r[3].append(lado)
	var hA := _ponto("hand_" + A)
	var hB := _ponto("hand_" + B)
	var dA := _ponto("middle_02_" + A)
	var dB := _ponto("middle_02_" + B)
	var x := _ponto("upperarm_" + A) - _ponto("upperarm_" + B)
	poe.call(hA, dA, 0.024, fw, 0.0)
	poe.call(hB, dB, 0.024, fw * 0.5 + x.normalized() * 0.8, 0.0)
	var m := _ponto("middle_01_" + A)
	poe.call(m, dA, 0.026, m - Geometry3D.get_closest_point_to_segment(m, _ponto("upperarm_" + B), _ponto("lowerarm_" + B)), -la)
	m = _ponto("middle_01_" + B)
	poe.call(m, dB, 0.026, m - Geometry3D.get_closest_point_to_segment(m, _ponto("upperarm_" + A), _ponto("lowerarm_" + A)), la)
	var eA := _ponto("lowerarm_" + A)
	var eB := _ponto("lowerarm_" + B)
	var c := Geometry3D.get_closest_points_between_segments(eB, hB, eA, hA)
	poe.call(eA, hA, 0.040, (c[1] - c[0]) if c[1].distance_to(c[0]) > 0.01 else fw, -la)
	return r


func _pano_cede(w: float, fw: Vector3) -> void:
	if an == null:
		return
	var era := cedendo
	cedendo = w > 0.0
	if w <= 0.0 and not era:
		return
	var a: Array = []
	var b: Array = []
	var dirs: Array = []
	for sd in ["l", "r"]:
		var e := _ponto("lowerarm_" + sd)
		a.append(Vector4(e.x, e.y, e.z, 0.043 + an.braco_g * 0.7 if cruz <= 0.0 or acerto.is_empty() else float(acerto[4]) * 0.9))
		var hh := _ponto("hand_" + sd)
		b.append(hh)
		# cruzado, o peito olha para a frente; nas outras poses, o lado de fora é o lado em que a mão está
		var eixo := (e + hh) * 0.5 - Geometry3D.get_closest_point_to_segment((e + hh) * 0.5, _ponto("pelvis"), _ponto("neck_01"))
		dirs.append(fw if cruz > 0.0 else eixo.normalized())
	var n: int = 2 if w > 0.35 and (cruz > 0.0 or not barrigudo) else 0      # barriga grande não afunda: o braço é que se apoia nela
	# cada pintura mexida é um pacote inteiro mandado de novo à placa: só corpo e roupa afundam, e só quando o braço andou
	if cede_de == an.tocados().size() and n == cede_n:
		if n == 0:
			return
		var andou := 0.0
		for i in 2:
			andou = maxf(andou, maxf((cede_a[i] as Vector4).distance_to(a[i]), maxf((cede_b[i] as Vector3).distance_to(b[i]), (cede_f[i] as Vector3).distance_to(dirs[i]) * 0.03)))
		cede_q += 1
		if andou < 0.0022 or cede_q < 3 and andou < 0.012:
			return
	cede_q = 0
	cede_n = n
	cede_de = an.tocados().size()
	cede_a = a
	cede_b = b
	cede_f = dirs
	var ap: Array = _apertos(fw) if n > 0 and cruz > 0.35 else [[], [], [], []]
	for m in an.tocados():
		m.set_shader_parameter("toca_n", n)
		m.set_shader_parameter("aperta_n", ap[0].size())
		if ap[0].size() > 0:
			m.set_shader_parameter("aperta_a", ap[0])
			m.set_shader_parameter("aperta_b", ap[1])
			m.set_shader_parameter("aperta_f", ap[2])
			m.set_shader_parameter("aperta_l", ap[3])
		if n > 0:
			m.set_shader_parameter("toca_a", a)
			m.set_shader_parameter("toca_b", b)
			m.set_shader_parameter("toca_f", dirs)


var giro := {"l": 0.0, "r": 0.0}
func _arm(sd: String, goal: Vector3, w: float, hand, cotovelo := Vector3.ZERO) -> void:
	var ui := skeleton.find_bone("upperarm_" + sd)
	var li := skeleton.find_bone("lowerarm_" + sd)
	var hi := skeleton.find_bone("hand_" + sd)
	var gu := skeleton.get_bone_global_pose(ui)
	var gl := skeleton.get_bone_global_pose(li)
	var gh := skeleton.get_bone_global_pose(hi)
	goal = gh.origin.lerp(goal, w)
	var S := gu.origin
	var E := gl.origin
	var a := S.distance_to(E)
	var b := E.distance_to(gh.origin)
	var L := clampf(S.distance_to(goal), absf(a - b) + 0.03, (a + b) * 0.995)
	var d := (goal - S).normalized()
	var sg := 1.0 if sd == "l" else -1.0
	var bend := (E - S) - d * (E - S).dot(d)
	if cotovelo != Vector3.ZERO:
		bend = cotovelo - d * cotovelo.dot(d)
	if bend.length() < 0.02:
		bend = Vector3(sg * 0.4, -0.3, -0.8)
		bend -= d * bend.dot(d)
	bend = bend.normalized()
	var co := clampf((a * a + L * L - b * b) / (2.0 * a * L), -1.0, 1.0)
	var E2 := S + d * (a * co) + bend * (a * sqrt(1.0 - co * co))
	var H2 := S + d * L
	var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(ui)).basis.orthonormalized()
	var bu := Basis(_arc(E - S, E2 - S)) * gu.basis.orthonormalized()
	var bl := Basis(_arc(gh.origin - E, H2 - E2)) * gl.basis.orthonormalized()
	var bh := gh.basis.orthonormalized()
	if hand != null:
		bh = Basis(bh.get_rotation_quaternion().slerp((hand as Basis).orthonormalized().get_rotation_quaternion(), w))
		# o antebraço acompanha metade do giro da mão, para o punho não torcer sozinho
		var ax := (H2 - E2).normalized()
		var q := (bh * (bl * skeleton.get_bone_rest(hi).basis.orthonormalized()).inverse()).orthonormalized().get_rotation_quaternion()
		var tw := wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(ax), q.w), -PI, PI)
		# palma virada quase meia volta: o antebraço continua torcendo para o lado em que já ia
		if absf(tw) > 2.2 and absf(tw - giro[sd]) > PI:
			tw -= signf(tw) * TAU
		giro[sd] = tw
		bl = Basis(ax, tw * 0.5) * bl
	skeleton.set_bone_pose_rotation(ui, (par.inverse() * bu).orthonormalized().get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(li, (bu.inverse() * bl).orthonormalized().get_rotation_quaternion())
	skeleton.set_bone_pose_rotation(hi, (bl.inverse() * bh).orthonormalized().get_rotation_quaternion())


static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	a = a.normalized()
	b = b.normalized()
	if a.dot(b) > 0.99999:
		return Quaternion.IDENTITY
	return Quaternion(a, b)


# ---------- atuação das mãos: cada uma tem um serviço, com hora, lugar e dedos (atos.gd)
var ato := ""
var ato_w := 0.0
var ato_t := 0.0
# ação só de braços, por cima de qualquer movimento
var extra := ""
var extra_t := 0.0
func faz(n: String) -> void:
	extra = n
	extra_t = 0.0
	ato_w = minf(ato_w, 0.3)


# as contas que nunca mudam ficam prontas: [osso, antes, depois, dobra da junta]; o polegar vira tabela
var ded := {}
var pol := {}
func _prepara_dedos() -> void:
	for sd in ["l", "r"]:
		var l: Array = []
		for f in ["index", "middle", "ring", "pinky"]:
			for j in 3:
				var i := skeleton.find_bone("%s_0%d_%s" % [f, j + 1, sd])
				var pr := skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized()
				l.append([i, pr.inverse(), pr * skeleton.get_bone_rest(i).basis.orthonormalized(), j])
		ded[sd] = l
		var t: Array = []
		for j in 3:
			var i := skeleton.find_bone("thumb_0%d_%s" % [j + 1, sd])
			if i < 0:
				continue
			var pr := skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized()
			var q: Array = []
			for n in 13:
				q.append((pr.inverse() * Poses.polegar(skeleton, sd, j, n / 12.0) * pr * skeleton.get_bone_rest(i).basis.orthonormalized()).get_rotation_quaternion())
			t.append([i, q])
		pol[sd] = t


func _dedos(sd: String, d: Array, bate := 0.0, peso := 1.0, vivo := true) -> void:
	if ded.is_empty():
		_prepara_dedos()
	var lado := -1.35 if sd == "l" else 1.35
	var fase := 0.0 if sd == "l" else 2.0
	var l: Array = ded[sd]
	for n in 4:
		# mão viva: cada dedo respira no seu tempo; tamborilando, um cai depois do outro
		var junta = d[n]          # um número: o dedo dobra por igual; três: cada junta tem a sua dobra
		var solto: bool = not junta is Array
		var c: float = (float(junta) if solto else 0.0) + (0.022 * sin(sway_t * (1.1 + n * 0.23) + n * 1.7 + fase) if vivo else 0.0)
		var tam: float = bate * maxf(0.0, sin(sway_t * 9.0 + n * 0.85)) if bate > 0.0 else 0.0
		c -= tam
		if solto and float(junta) >= 0.99:
			c = 1.0
		for j in 3:
			if not solto:
				c = float(junta[j]) - (tam if j == 0 else 0.0)
			var o: Array = l[n * 3 + j]
			# a ponta dobra dois terços do que dobra o meio; no punho, um pouco menos
			var g: float = lado * c * (Poses.DOBRA[j] if j < 2 else lerpf(Poses.DOBRA[1] * 0.667, Poses.DOBRA[2], smoothstep(0.75, 1.0, c)))
			var q := ((o[1] as Basis) * Basis(Vector3(0, 0, 1), g) * (o[2] as Basis)).get_rotation_quaternion()
			skeleton.set_bone_pose_rotation(o[0], skeleton.get_bone_pose_rotation(o[0]).slerp(q, peso) if peso < 1.0 else q)
	var cp: float = clampf(d[4] + (0.022 * sin(sway_t * 2.02 + 6.8 + fase) if d[4] < 0.99 else 0.0), 0.0, 1.0) * 12.0
	var k := mini(int(cp), 11)
	for o in pol[sd]:
		var q := (o[1][k] as Quaternion).slerp(o[1][k + 1], cp - k)
		skeleton.set_bone_pose_rotation(o[0], skeleton.get_bone_pose_rotation(o[0]).slerp(q, peso) if peso < 1.0 else q)


# gravação de corpo sem dedos: eles ficavam com o que sobrou da pose anterior (e com as correções de contato empilhadas). Aqui descansam
static var com_dedos := {}
var solto_w := 0.0
func _dedos_sem_dono(delta: float) -> void:
	var nome: StringName = anim.assigned_animation
	if nome == &"":
		return
	if not com_dedos.has(nome):
		var a := anim.get_animation(nome)
		var tem := false
		for t in a.get_track_count():
			if String(a.track_get_path(t)).ends_with("index_02_l"):
				tem = true
				break
		com_dedos[nome] = tem
	solto_w = move_toward(solto_w, 0.0 if com_dedos[nome] else 1.0, delta * 4.0)
	if solto_w > 0.0 and not com_dedos[nome]:
		for sd in ["l", "r"]:
			_dedos(sd, Atos.SOLTA, 0.0, solto_w)


# lugar e giro da mão num trecho; mão livre fica onde a animação deixou
func _alvo_mao(sd: String, k: Array) -> Array:
	if k[1] == "":
		var g := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd))
		return [g.origin, g.basis.orthonormalized()]
	if String(k[1]).begins_with("joelho"):
		# sentado de pernas cruzadas: o punho descansa em cima do joelho, onde quer que ele esteja, com a palma para o céu
		var lj := String(k[1]).right(1)
		var kn := _ponto("calf_" + lj)
		var pv := skeleton.find_bone("pelvis")
		var up := (skeleton.get_bone_global_pose(pv).basis.orthonormalized() * skeleton.get_bone_global_rest(pv).basis.orthonormalized().inverse() * Vector3.UP).normalized()
		var co := kn - _ponto("thigh_" + lj)
		co = (co - up * co.dot(up)).normalized()
		return [kn - co * 0.055 + up * (0.066 + leg_thick * 0.7), _palm(sd, co - up * 0.10, -up)]
	var b := skeleton.find_bone(k[1])
	var r := skeleton.get_bone_global_rest(b)
	var m := skeleton.get_bone_global_pose(b).basis.orthonormalized() * r.basis.orthonormalized().inverse()
	var p: Vector3 = k[2]
	if String(k[1]).begins_with("spine"):
		p.z += thick * signf(p.z)
	elif String(k[1]).begins_with("thigh") or String(k[1]).begins_with("calf"):
		var fora := Vector3(p.x, 0, p.z)
		# calça larga tem barriga na frente da coxa: a mão pousa no pano, não no osso
		var pano := (0.6 if String(k[1]).begins_with("thigh") else 0.25)
		if an == null and p.z > 0.09 and String(k[1]).begins_with("thigh"):
			pano += 0.75 * smoothstep(0.03, 0.09, leg_thick)
			p.z += 0.030 * smoothstep(0.03, 0.06, leg_thick)
		p += fora.normalized() * leg_thick * pano
	if k.size() > 6 and k[6] > 0.0:
		p += (k[3] as Vector3).normalized() * sin(sway_t * 17.0) * float(k[6]) * smoothstep(-0.2, 0.3, sin(sway_t * 2.6))
	return [skeleton.get_bone_global_pose(b).origin + m * p, m * _palm(sd, k[3], k[4])]


func _atua(delta: float) -> void:
	var a := String(anim.assigned_animation)
	if a == "p/calm" and get("gesto") == null:
		a = ""          # na rua, os dedos de quem só está parado já vêm da pose
	if extra != "":
		extra_t += delta
		a = extra
		if extra_t > float(Atos.pega(extra).get("tempo", 1.0)):
			extra = ""
	var d := Atos.pega(a)
	if not d.is_empty() and (a == ato or ato_w <= 0.0):
		ato = a
		ato_t = extra_t if extra != "" else (anim.current_animation_position if anim.current_animation == a else ato_t)
		ato_w = move_toward(ato_w, 1.0, delta * (2.6 if extra == "" else 7.0))
	else:
		ato_w = move_toward(ato_w, 0.0, delta * 5.0)
	if ato_w <= 0.0:
		return
	d = Atos.pega(ato)
	var w := smoothstep(0.0, 1.0, ato_w)
	var v: float = float(d.get("vento", 0.0)) * w
	if v > 0.0 and no_vento():
		# o vento sacode o que está solto: braço, canela, tronco, cada um no seu ritmo
		var s := sway_t * 21.0
		_rot("spine_02", Vector3(sin(s * 0.31), sin(s * 0.23 + 1.0), sin(s * 0.27 + 2.0)) * 0.012 * v)
		for sd in ["l", "r"]:
			var o := 0.0 if sd == "l" else 2.4
			_rot("upperarm_" + sd, Vector3(sin(s * 0.63 + o), 0, sin(s * 0.47 + o)) * 0.020 * v)
			_rot("lowerarm_" + sd, Vector3(sin(s + o), 0, sin(s * 0.81 + o)) * 0.030 * v)
			_rot("calf_" + sd, Vector3(sin(s * 0.9 + o), 0, 0) * 0.030 * v)
			_rot("foot_" + sd, Vector3(sin(s * 0.7 + o), 0, 0) * 0.045 * v)
	var ch := skeleton.find_bone("spine_03")
	var G := skeleton.get_bone_global_pose(ch).basis.orthonormalized() * skeleton.get_bone_global_rest(ch).basis.orthonormalized().inverse()
	for sd in ["l", "r"]:
		if not d.has(sd):
			if cruz <= 0.0:
				_dedos(sd, Atos.SOLTA, 0.0, w)
				_desvia(sd, false, delta)
			continue
		var tr := Atos.trecho(d[sd], ato_t)
		var k: Array = tr[0]
		var antes: Array = tr[1]
		var x := smoothstep(0.0, float(tr[3]), float(tr[2]))
		var dedos: Array = k[5]
		if x < 1.0:
			var m: Array = []
			for i in 5:
				# o mindinho chega um pouco depois do indicador: mão de gente não fecha em bloco
				m.append(lerpf(antes[5][i], dedos[i], smoothstep(0.0, 1.0, clampf(x * 1.35 - i * 0.07, 0.0, 1.0))))
			dedos = m
		var toca: bool = k[1] != ""
		var tocava: bool = antes[1] != "" and x < 1.0
		if toca or tocava:
			var ref: Array = k if toca else antes
			var alvo := _alvo_mao(sd, ref)
			var forca := 1.0
			if toca and tocava:
				var de := _alvo_mao(sd, antes)
				# a mão faz a volta por fora: não corta caminho por dentro do corpo
				alvo[0] = (de[0] as Vector3).lerp(alvo[0], x) + G * (_volta(sd, k) + _volta(sd, antes)).normalized() * sin(x * PI) * 0.17
				alvo[1] = Basis((de[1] as Basis).orthonormalized().get_rotation_quaternion().slerp((alvo[1] as Basis).orthonormalized().get_rotation_quaternion(), x))
			else:
				# chegando ou soltando: quem anda são as juntas, do ombro para a mão, sem tranco
				forca = x if toca else 1.0 - x
				alvo[0] += G * _volta(sd, ref) * sin(forca * PI) * 0.11
			var ossos := [skeleton.find_bone("upperarm_" + sd), skeleton.find_bone("lowerarm_" + sd), skeleton.find_bone("hand_" + sd)]
			var livre: Array = []
			for b in ossos:
				livre.append(skeleton.get_bone_pose_rotation(b))
			_arm(sd, alvo[0], 1.0, alvo[1], G * (ref[8] as Vector3) if ref.size() > 8 else Vector3.ZERO)
			_wrist(sd, 71.0)
			forca *= w
			if forca < 1.0:
				for b in 3:
					# o ombro puxa, a mão chega por último
					var fb := smoothstep(0.0, 1.0, clampf(forca * 1.24 - b * 0.12, 0.0, 1.0))
					skeleton.set_bone_pose_rotation(ossos[b], (livre[b] as Quaternion).slerp(skeleton.get_bone_pose_rotation(ossos[b]), fb))
		_dedos(sd, dedos, float(k[7]) * smoothstep(-0.1, 0.3, sin(sway_t * 1.3)) if k.size() > 7 else 0.0, w)
		if not d.has("leve"):        # braço solto ao lado do corpo não tem de que desviar
			_desvia(sd, toca and x > 0.98, delta)


# a mão tem volume e o corpo também: palma, dedos e pulso escorregam por fora da perna, do tronco e da cabeça
var desvio := {"l": Vector3.ZERO, "r": Vector3.ZERO}
const CORPO := [["spine_01", "spine_03", 0.105, 1], ["pelvis", "spine_01", 0.105, 1], ["neck_01", "Head", 0.055, 0], ["thigh_l", "calf_l", 0.066, 2], ["thigh_r", "calf_r", 0.066, 2], ["calf_l", "foot_l", 0.048, 3], ["calf_r", "foot_r", 0.048, 3]]
func _desvia(sd: String, encostada: bool, delta: float) -> void:
	var total := Vector3.ZERO
	if not encostada:
		for volta in 2:
			var h := skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin
			var pts := [h, skeleton.get_bone_global_pose(skeleton.find_bone("middle_01_" + sd)).origin, skeleton.get_bone_global_pose(skeleton.find_bone("middle_03_" + sd)).origin, skeleton.get_bone_global_pose(skeleton.find_bone("index_03_" + sd)).origin]
			for c in CORPO:
				var A := skeleton.get_bone_global_pose(skeleton.find_bone(c[0])).origin
				var B := skeleton.get_bone_global_pose(skeleton.find_bone(c[1])).origin
				var raio: float = c[2] + [0.0, thick * 0.5, leg_thick * 0.5, leg_thick * 0.2][c[3]]
				var pior := Vector3.ZERO
				for pt in pts:
					var q: Vector3 = pt + total
					var s := clampf((q - A).dot(B - A) / maxf((B - A).length_squared(), 0.0001), 0.0, 1.0)
					var o := q - (A + (B - A) * s)
					var dd := o.length()
					if dd < raio and dd > 0.001 and raio - dd > pior.length():
						pior = o * ((raio - dd) / dd)
				total += pior
	# sai na hora, volta devagar
	var antes: Vector3 = desvio[sd]
	total = total.limit_length(0.20)
	desvio[sd] = antes.lerp(total, 1.0 - exp(-(45.0 if total.length() > antes.length() else 10.0) * delta))
	if desvio[sd].length() > 0.002:
		_arm(sd, skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + sd)).origin + desvio[sd], 1.0, null)


# por onde a mão passa quando vai ou volta de um lugar do corpo
func _volta(sd: String, k: Array) -> Vector3:
	var lado := 1.0 if sd == "l" else -1.0
	var p: Vector3 = k[2]
	if k[1] == "Head" and p.z < 0.0 or k[1] == "pelvis" or absf(p.x) > absf(p.z) and String(k[1]).begins_with("thigh"):
		return Vector3(lado, 0.15, 0.25 if k[1] == "Head" else -0.45)
	return Vector3(0.35 * lado, 0.0, 0.95)


# PALITO: nasce entre os lábios deste rosto. Parado, ele passeia de um canto da boca ao outro; andando ou falando, fica preso no canto
var palito: Node3D
var pal_x := 1.0              # -1 canto direito, 1 canto esquerdo
var pal_de := 1.0
var pal_para := 1.0
var pal_t := 1.0              # 0 a 1: a passada de um lado ao outro
var pal_espera := 1.6
var pal_v := 0.0
var pal_abre := 0.0           # a boca entreabre um instante antes da passada e fecha no palito depois
var torta := Vector3.ZERO      # boca torta: puxada para o lado, canto que sobe, queixo
func _palito() -> void:
	var h := _holder("Head", novo)
	palito = Node3D.new()
	h.add_child(palito)
	var m := CylinderMesh.new()
	m.top_radius = 0.0006
	m.bottom_radius = 0.0016
	m.height = 0.056
	m.radial_segments = 6
	m.rings = 1
	var tinta := _plain(Color(0.98, 0.85, 0.58), 0.0, false, 0.0)
	tinta.next_pass = null            # fino demais para contorno: o preto engolia a madeira
	var c := _part(palito, m, tinta)
	c.rotation.x = PI * 0.5          # deitado, com a ponta para a frente
	c.position.z = 0.016              # um centímetro e pouco fica dentro da boca
	_move_palito(0.0)


func _move_palito(delta: float) -> void:
	if palito == null or not is_instance_valid(palito):
		pal_abre = 0.0
		# quem provoca sorri de um lado só
		torta = torta.lerp(Vector3(0.0044, 0.0040, 0.0014) if anim.assigned_animation == &"p/provoca" else Vector3.ZERO, 1.0 - exp(-7.0 * delta))
		if torta.length() < 0.0001:
			torta = Vector3.ZERO
		return
	var quieto: bool = String(anim.assigned_animation) in ["p/calm", "p/fold", "p/hip", "p/hip_l", "p/idle", "p/flutua", "Idle_FoldArms_Loop"] and not talking_now
	if pal_t < 1.0:
		pal_t = minf(1.0, pal_t + delta / 0.70)
	elif quieto:
		pal_espera -= delta
		if pal_espera <= 0.0:
			pal_de = pal_para
			pal_para = -signf(pal_para) * randf_range(0.82, 1.0)
			pal_t = 0.0
			pal_espera = randf_range(1.5, 3.8)
	else:
		pal_espera = maxf(pal_espera, 1.0)
	var abre := 0.34 if (pal_t < 0.78 or (quieto and pal_espera < 0.20)) else 0.07
	pal_abre = lerpf(pal_abre, abre, 1.0 - exp(-15.0 * delta))
	var u := pal_t * pal_t * (3.0 - 2.0 * pal_t)
	var x := lerpf(pal_de, pal_para, u)
	pal_v = lerpf(pal_v, (x - pal_x) / maxf(delta, 0.001), 1.0 - exp(-14.0 * delta))
	pal_x = x
	# quem puxa primeiro é a boca, o palito vai atrás: ela já vira para o outro lado no começo da passada
	var bx := lerpf(pal_de, pal_para, smoothstep(0.0, 0.72, pal_t))
	torta = Vector3(0.0046 * bx, 0.0036 * absf(bx), 0.0030 * bx + 0.0012 * sin(sway_t * 9.0) * maxf(0.0, sin(sway_t * 1.1)) * (1.0 if quieto else 0.0))
	var meio := sin(pal_t * PI)          # no meio da passada a língua levanta a ponta
	# mordiscada: de vez em quando a ponta sobe e desce duas vezes
	var morde := maxf(0.0, sin(sway_t * 1.1)) * sin(sway_t * 9.0) * 0.10 * (1.0 if quieto and pal_t >= 1.0 else 0.25)
	var larga: float = (0.0088 if an_mulher else 0.0108) * (an.boca_m.x if an else 1.0)
	var px: float = x * larga
	if novo and an and an.rosto and is_instance_valid(an.rosto):
		# preso entre os lábios de verdade: a boca sobe, desce e entorta com a expressão, e ele vai junto
		var l: Array = an.labios(px + torta.x * 0.8)
		var m: Vector3 = (l[1] as Vector3).lerp(l[0], 0.42)
		m.y = clampf(m.y, minf(l[1].y + 0.0012, l[0].y), maxf(l[1].y + 0.0050, l[1].y))
		m.z = maxf(l[0].z, l[1].z)
		palito.position = m
	else:
		palito.position = Vector3(px, 1.606, 0.100 - 13.0 * px * px)
	# fica para trás na passada e chega balançando
	palito.rotation = Vector3(0.13 - 0.36 * meio + morde, x * 0.62 - clampf(pal_v * 0.07, -0.35, 0.35), 0.0)


# tudo que é mole: vento, peso e inércia numa mola; roupa, cabelo e panos leem daqui
var cara_d := 0.0
func _soft(delta: float) -> void:
	if delta <= 0.0 or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(global_position) if cam else 0.0
	if far > 45.0:
		return
	if an == null or an.rosto_todo == null:      # de longe o rosto é o simplificado, sem lábio para segurar o palito
		_move_palito(delta)
	# velocidade da física: pela posição na tela ela tremia quando o FPS oscilava
	# na vitrine ele está parado, mas a queda é queda: o ar passa por ele do mesmo jeito
	if vento_de != "" and anim.assigned_animation != vento_de:
		vento_de = ""
		vento_falso = Vector3.ZERO
	var vel := velocity + vento_falso
	if far < 22.0:
		# a cara muda trinta vezes por segundo no máximo; de rosto colado na câmera, todo quadro
		cara_d += delta
		if far < 2.6 or cara_d > 0.030:
			_face(cara_d)
			cara_d = 0.0
	var acc := ((vel - last_vel) * 14.0).limit_length(45.0)
	last_vel = last_vel.lerp(vel, 1.0 - exp(-14.0 * delta))
	var sp := last_vel.length()
	var ar_l := brisa if not no_vento() else Vector3.ZERO
	wind = lerpf(wind, clampf(sp / 13.0 + ar_l.length() * 0.11, 0.0, 1.8) + aura_size * 0.55 + vento_forma * 1.1, 1.0 - exp(-6.0 * delta))
	# fase acumulada: se fosse tempo x vento, cada mudança de velocidade dava um tranco no pano
	var voando := no_vento()
	jato = lerpf(jato, smoothstep(12.0, 70.0, sp) if voando else 0.0, 1.0 - exp(-4.0 * delta))
	gust = fmod(gust + minf(delta, 0.05) * (2.2 + 5.5 * minf(wind, 1.6) + 7.0 * jato), TAU * 100.0)
	var goal := Vector3.DOWN / (1.0 + sp * 0.03) - last_vel.limit_length(26.0) * 0.05 - acc * 0.011
	# o ki empurra tudo para cima
	goal += Vector3.UP * (aura_size * (1.75 if sp < 4.0 else 0.4) + vento_forma * 0.9)
	goal += Vector3.UP * rise + ar_l * (0.075 + 0.030 * sin(gust * 0.7))
	if jato > 0.01:
		# o ar não é liso: rajadas de tamanhos diferentes puxam o cabelo para os lados
		goal += Vector3(sin(gust * 0.37) + 0.6 * sin(gust * 0.83 + 2.0), sin(gust * 0.51 + 1.0) + 0.5 * sin(gust * 1.07), cos(gust * 0.43 + 0.5)) * 0.16 * jato
	goal = goal.limit_length(1.9 + rise * 0.4)
	var dt := minf(delta, 0.033)
	pull_v += ((goal - pull) * 95.0 - pull_v * 8.5) * dt
	pull += pull_v * dt
	pull_bv += ((goal - pull_b) * 48.0 - pull_bv * 5.5) * dt
	pull_b += pull_bv * dt
	var to_model := (global_transform.basis * (model.transform * skeleton.transform).basis.orthonormalized()).inverse()
	for c in cloth if an == null else []:
		var m: ShaderMaterial = c.material_override
		for x in [m, m.next_pass]:
			if x == null:
				continue
			x.set_shader_parameter("pull", to_model * pull)
			x.set_shader_parameter("wind", wind)
			x.set_shader_parameter("gust", gust)
	for x in capuz_m:
		var hi := skeleton.find_bone(x[1])
		var so := (skeleton.get_bone_global_pose(hi).basis * skeleton.get_bone_global_rest(hi).basis.inverse()).orthonormalized().inverse() * to_model * pull - Vector3.DOWN
		for y in [x[0], x[0].next_pass]:
			if y:
				y.set_shader_parameter("sopro", so.limit_length(1.5))
				y.set_shader_parameter("brisa_k", wind)
				y.set_shader_parameter("brisa_t", gust)
	if an and not an.soltos.is_empty():
		an.vento(to_model * pull, wind, gust)
	# o ki corre no cabelo: pouco com a aura, muito transformado; estoura quando carrega
	surge_now = lerpf(surge_now, clampf(aura_size, 0.0, 1.4) * 0.8 + [0.0, 0.55, 0.95, 0.35][form], 1.0 - exp(-7.0 * delta))
	skip += 1
	if far > 14.0 and skip % 3 != 0:
		return
	var hb := skeleton.find_bone("Head")
	var head := (skeleton.get_bone_global_pose(hb).basis * skeleton.get_bone_global_rest(hb).basis.inverse()).orthonormalized().inverse() * to_model
	for m in hair_mats:
		for x in [m, m.next_pass]:
			if x == null:
				continue
			x.set_shader_parameter("flow", head * pull - Vector3.DOWN if not tem_capuz else Vector3.ZERO)
			x.set_shader_parameter("flow2", head * pull_b - Vector3.DOWN if not tem_capuz else Vector3.ZERO)
			x.set_shader_parameter("air", wind + 2.6 * jato if not tem_capuz else 0.0)
			x.set_shader_parameter("surge", surge_now)
			x.set_shader_parameter("gust", gust)
	if panos.is_empty() and tails.is_empty():
		return
	# longe, a conta roda a cada poucos quadros
	var xf := Transform3D(global_transform.basis, Vector3.ZERO) * model.transform * skeleton.transform
	var at := func(n: String) -> Vector3: return xf * skeleton.get_bone_global_pose(skeleton.find_bone(n)).origin
	var sc := model.scale.x
	var lt := leg_thick
	var leg_caps := [[at.call("thigh_l"), at.call("calf_l"), (0.118 + lt) * sc], [at.call("thigh_r"), at.call("calf_r"), (0.118 + lt) * sc], [at.call("calf_l"), at.call("foot_l"), (0.092 + lt) * sc], [at.call("calf_r"), at.call("foot_r"), (0.092 + lt) * sc]]
	# tronco de verdade: largo nos ombros e fundo nas costas, com a grossura da roupa
	var on := func(n: String, p: Vector3) -> Vector3:
		var i := skeleton.find_bone(n)
		return xf * (skeleton.get_bone_global_pose(i) * (skeleton.get_bone_global_rest(i).affine_inverse() * p))
	var chest_caps := [[on.call("spine_03", Vector3(0.2, 1.42, -0.062)), on.call("spine_03", Vector3(-0.2, 1.42, -0.062)), (0.124 + thick) * sc],
		[on.call("spine_02", Vector3(0.08, 1.28, 0.0)), on.call("spine_02", Vector3(-0.08, 1.28, 0.0)), (0.176 + thick) * sc],
		[on.call("pelvis", Vector3(0.075, 1.0, -0.035)), on.call("pelvis", Vector3(-0.075, 1.0, -0.035)), (0.120 + lt * 0.7) * sc],
		[leg_caps[0][0], leg_caps[0][1], leg_caps[0][2] * 0.88], [leg_caps[1][0], leg_caps[1][1], leg_caps[1][2] * 0.88]]
	var chao := grounded and vento_de == ""
	var floor_y := -0.0 if chao else -50.0
	if floor_y > -1.0:
		floor_y += 0.03
	# o ar que chega no pano cresce com a velocidade, mas satura: disparar não vira prancha
	var air := -last_vel.normalized() * (6.5 * (1.0 - exp(-sp / 9.0)) + 7.0 * jato) if sp > 0.05 else Vector3.ZERO
	air += Vector3(0.35 * sin(gust * 0.31), 0.0, 0.3 * cos(gust * 0.23)) + Vector3.UP * aura_size * (3.4 if sp < 1.5 else 0.3)
	air += ar_l
	var push := (-acc * 0.07).limit_length(3.0)
	if chao:            # subir e descer morro não sopra o pano
		air.y = maxf(air.y, 0.0) if aura_size > 0.1 else air.y * 0.2
		push.y *= 0.2
	var gn := Vector3.UP
	if chao and not on_solid and world_ref:
		gn = world_ref.normal(global_position.x, global_position.z)
	for x in tails:
		x.step(delta, leg_caps, air, push, gn, floor_y)
		if x.rad[2] < 0.2 and not panos.is_empty():
			chest_caps += x.caps(sc)
	for sd in ["l", "r"]:      # os braços também empurram a capa
		chest_caps.append([at.call("upperarm_" + sd), at.call("lowerarm_" + sd), 0.052 * sc])
	var hang := 0.55 if chao and (aura_size < 0.3 or sp > 1.5) else -9.0
	if sem_pano:
		return
	for x in panos:
		x.step(delta, chest_caps + _caps_manto(at, sc) if x is Manto else (chest_caps if x.chest else leg_caps), air, push, gust, floor_y, hang, gn)


# o que empurra o manto por dentro: braço, mão, canela e pé, com folga, porque a malha do pano é larga
var bufante := false
var manto_pts: Array = []      # [lugar, folga]: o pano passa sempre por fora destes pontos, em curva lisa
func _caps_manto(at: Callable, sc: float) -> Array:
	var l := []
	manto_pts.clear()
	for sd in ["l", "r"]:
		var cot: Vector3 = at.call("lowerarm_" + sd)
		var pun: Vector3 = at.call("hand_" + sd)
		var joe: Vector3 = at.call("calf_" + sd)
		var tor: Vector3 = at.call("foot_" + sd)
		var dedo: Vector3 = at.call("ball_" + sd)
		l.append([at.call("upperarm_" + sd), cot, (0.090 + thick) * sc])
		l.append([cot, pun + (pun - cot) * 0.55, (0.135 + thick * 0.5) * sc])
		var pe := (dedo - tor).normalized()
		manto_pts.append([pun + (pun - cot) * 0.55, 0.075 * sc])
		var fofa := 0.10 if bufante else 0.0      # calça bufante ocupa muito mais do que a perna
		manto_pts.append([joe, (0.095 + leg_thick + fofa) * sc])
		if bufante:
			manto_pts.append([joe.lerp(tor, 0.35), 0.180 * sc])
			manto_pts.append([joe.lerp(tor, 0.70), 0.165 * sc])
			manto_pts.append([joe.lerp(at.call("thigh_" + sd), 0.45), 0.180 * sc])
		manto_pts.append([tor - pe * 0.07 * sc, 0.085 * sc])
		manto_pts.append([dedo + pe * 0.10 * sc, 0.065 * sc])
	return l


# tudo o que divide espaço com o manto: [lugar, folga, lado]. Lado 1 fica por dentro dele, -1 por cima
func manto_coisas(abre: float) -> Array:
	var l := []
	var o := global_position
	var sc := model.scale.x
	for sd in ["l", "r"]:
		var cox: Vector3 = bone_at("thigh_" + sd) - o
		var joe: Vector3 = bone_at("calf_" + sd) - o
		var tor: Vector3 = bone_at("foot_" + sd) - o
		var ded: Vector3 = bone_at("ball_" + sd) - o
		var g := leg_thick + (0.07 if bufante else 0.0)
		if abre < 0.3:      # fechado, o braço anda por dentro dele
			var pul: Vector3 = bone_at("hand_" + sd) - o
			var cot: Vector3 = bone_at("lowerarm_" + sd) - o
			for z in [0.0, 0.5, 1.0, 1.5]:
				l.append([cot.lerp(pul, z), 0.050 * sc, 1])
		l.append([cox.lerp(joe, 0.35), (0.090 + g) * sc, 1])
		l.append([cox.lerp(joe, 0.68), (0.080 + g) * sc, 1])
		l.append([joe, (0.065 + g) * sc, 1])
		l.append([joe.lerp(tor, 0.33), (0.060 + g) * sc, 1])
		l.append([joe.lerp(tor, 0.66), (0.055 + g) * sc, 1])
		l.append([tor, 0.055 * sc, 1])
		l.append([ded + (ded - tor) * 0.5, 0.03 * sc, 1])
	if prancha and is_instance_valid(prancha):
		l += prancha.coisas(o)
	return l


var airy := 0.0
var limb := Vector3.ZERO       # força de inércia nas coxas e braços
var limb_v := Vector3.ZERO
var limb2 := Vector3.ZERO      # mais atrasada: canelas e mãos
var limb2_v := Vector3.ZERO
var air_t := 0.0
var spin := 0.0                # giro completo em volta do eixo do voo


func in_air() -> bool:
	return false


# o ar passa por ele: voando, caindo ou na vitrine das quedas
func no_vento() -> bool:
	return in_air() and not grounded or vento_de != ""


# voo: membros têm peso próprio. Quem puxa é o quadril; o resto chega depois e passa do ponto
func _air(delta: float) -> void:
	airy = move_toward(airy, 1.0 if in_air() else 0.0, delta * 3.0)
	var pivot := Vector3(0, 0.95, 0) * model.scale.y
	var bob := Vector3(sin(air_t * 0.9) * 0.05, sin(air_t * 1.7) * 0.07, 0) * clampf(1.0 - velocity.length() / 9.0, 0.0, 1.0)
	model.position = (pivot - Basis.from_euler(model.rotation) * pivot + bob) * airy
	if airy <= 0.0 or delta <= 0.0:
		return
	var dt := minf(delta, 0.033)
	air_t += dt
	var goal := (-(last_vel - vel_slow) * 0.045).limit_length(0.5)
	vel_slow = vel_slow.lerp(last_vel, 1.0 - exp(-5.0 * dt))
	limb_v += ((goal - limb) * 60.0 - limb_v * 12.0) * dt
	limb += limb_v * dt
	limb2_v += ((goal * 1.2 - limb2) * 38.0 - limb2_v * 9.5) * dt
	limb2 += limb2_v * dt
	var to_m := (global_transform.basis * (model.transform * skeleton.transform).basis.orthonormalized()).inverse()
	var f1 := to_m * limb * airy
	var f2 := to_m * limb2 * airy
	var sp := clampf(velocity.length() / 14.0, 0.0, 1.0)
	# ondulação que desce do peito aos pés, como quem nada no ar
	var wv := lerpf(1.6, 3.4, sp)
	var amp := lerpf(0.035, 0.03, sp) * airy
	_twist("spine_01", "spine_02", f1 * -0.10 + Vector3(0, 0, 1) * sin(air_t * wv) * amp * 0.4)
	_twist("spine_03", "neck_01", f1 * -0.12 + Vector3(0, 0, 1) * sin(air_t * wv + 0.5) * amp * 0.4)
	for sd in ["l", "r"]:
		var g := 1.0 if sd == "l" else -1.0
		var kick := Vector3(0, 1, 0).lerp(Vector3(0, 0, 1), 1.0 - sp) * g
		_twist("thigh_" + sd, "calf_" + sd, f1 * 0.5 + kick * sin(air_t * wv - 0.9) * amp)
		_twist("calf_" + sd, "foot_" + sd, f2 * 0.55 + kick * sin(air_t * wv - 1.7) * amp * 1.7)
		_twist("upperarm_" + sd, "lowerarm_" + sd, f1 * 0.55 + Vector3(g, 0, 0) * (0.06 + 0.05 * sin(air_t * wv * 0.8 + g)) * airy)
		_twist("lowerarm_" + sd, "hand_" + sd, f2 * 0.6)


var vel_slow := Vector3.ZERO


# inclina um osso na direção de uma força, como pêndulo
func _twist(bone: String, child: String, force: Vector3) -> void:
	var i := skeleton.find_bone(bone)
	var gp := skeleton.get_bone_global_pose(i)
	var d := (skeleton.get_bone_global_pose(skeleton.find_bone(child)).origin - gp.origin).normalized()
	var ax := d.cross(force)
	var l := ax.length()
	if l < 0.002:
		return
	var par := skeleton.get_bone_global_pose(skeleton.get_bone_parent(i)).basis.orthonormalized()
	var nb := Basis(ax / l, clampf(l, 0.0, 0.32)) * gp.basis.orthonormalized()
	skeleton.set_bone_pose_rotation(i, (par.inverse() * nb).orthonormalized().get_rotation_quaternion())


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
	if armado:
		# com a lâmina na mão ninguém estala o dedo nem cruza o braço: descansa em pé, com ela baixa (`player._porte_chao`)
		rest_pick = ""
		idle_t = 0.0
		play("p/calm", 1.0, false, 0.5)
		return
	idle_t += delta
	if rest_pick != "":
		if anim.assigned_animation == rest_pick and anim.is_playing() and (rest_pick != "p/fold" or idle_t < 16.0):
			return
		rest_pick = ""
		idle_t = 0.0
	if idle_t > rest_wait:
		rest_pick = rests[randi() % rests.size()]
		idle_t = 0.0
		play(rest_pick, 0.72, true, 0.7)
	elif rest_pick == "":
		play(stand_pose, 1.0, false, 0.6)


var stand_pose := "p/calm"


func bone_at(n: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(n)).origin

