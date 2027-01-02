extends RefCounted
const Sombra = preload("res://scripts/sombra.gd")
# Personagem de desenho: rosto com expressão na malha, cabelo em mechas e roupa de verdade, no mesmo esqueleto do jogo.
# Base: modelos de amostra do VRoid Studio (CC0), refeitos para este esqueleto. Cor, estampa, porte e rosto são do jogo.
const DIR := "res://models/anime/"
const TEX := "res://texturas/anime/"
const Look = preload("res://scripts/look.gd")
const S_PELE = preload("res://shaders/anime_pele.gdshader")
const S_OLHO = preload("res://shaders/anime_olho.gdshader")
const S_FIO = preload("res://shaders/anime_fio.gdshader")
const S_BOCA = preload("res://shaders/anime_boca.gdshader")
const S_ROUPA = preload("res://shaders/anime_roupa.gdshader")
const S_CABELO = preload("res://shaders/anime_cabelo.gdshader")
const S_TRACO = preload("res://shaders/anime_traco.gdshader")
const S_BARBA = preload("res://shaders/barba.gdshader")
const S_BARBA_T = preload("res://shaders/barba_traco.gdshader")
const Barba = preload("res://scripts/barba.gd")
const OMBRO := {"f": 0.66, "m": 0.93}
const QUADRIL := {"f": 0.80, "m": 0.93}
const CABELOS := {"Chanel": "cab_chanel", "Liso longo": "cab_liso", "Desfiado": "cab_desfiado", "Gatinha": "cab_gatinha", "Repicado": "cab_espetado", "Maria-chiquinha": "cab_marias", "Rabo alto": "cab_rabo", "Rabo alto solto": "cab_rabo_m", "Longo repicado": "cab_longo_m", "Mullet": "cab_mullet", "Joãozinho": "cab_joaozinho", "Ondas": "cab_ondas", "Arrepiado": "cab_arrepiado", "Espetos": "cab_arrepiado_c", "Dois coques": "cab_coques", "Trança única": "cab_tranca", "De lado": "cab_lateral", "Médio": "cab_medio"}
# parte de cima: [malha, textura, tipo, corte (baixo, cima, manga, decote), folga]
const CIMA := [
	["", "", 0, Vector4(-9, 9, 9, 0), 0.0],
	["blusa", "r_vestido", 0, Vector4(-9, 9, 9, 0), 0.0],
	["vestido", "r_vestido", 0, Vector4(-9, 9, 9, 0), 0.0],
	["colete", "r_colete", 2, Vector4(-9, 9, 9, 0), 0.0],
	["moletom", "r_moletom", 1, Vector4(-9, 9, 9, 0), 0.0],
	["blusa", "r_vestido", 0, Vector4(-9, 9, 0.185, 0), 0.0],
	["blusa", "r_vestido", 0, Vector4(-9, 1.50, 0.33, 0.20), 0.002],
	["moletom", "r_moletom", 1, Vector4(-9, 1.47, 0.36, 0), 0.0],
	["colete", "r_colete", 2, Vector4(-9, 9, 0.185, 0), 0.0],
	["vestido", "r_vestido", 0, Vector4(-9, 1.50, 0.40, 0.17), 0.003],
	["blusa", "r_vestido", 0, Vector4(1.13, 9, 9, 0), 0.0],
	["camisa", "r_moletom", 1, Vector4(-9, 9, 9, 0), -0.008],
	["camisa", "r_moletom", 1, Vector4(-9, 9, 0.38, 0), -0.010],
	["camisa", "r_moletom", 1, Vector4(-9, 9, 0.205, 0), 0.0],
	["camisa", "r_moletom", 1, Vector4(-9, 9, 9, 0.20), 0.004],
	["camisa", "r_moletom", 1, Vector4(-9, 9, 0.205, 0.28), 0.004],
	["corpo", "", 7, Vector4(0.96, 1.52, 0.62, 0), 0.0035],
	["corpo", "", 7, Vector4(1.17, 1.52, 0.20, 0), 0.0035],
]
const BAIXO := [["calca", "r_calca", 3, Vector4(-9, 9, 9, 0), 0.0], ["saia", "r_saia", 4, Vector4(-9, 9, 9, 0), 0.0], ["calca", "r_calca", 3, Vector4(0.50, 9, 9, 0), 0.006], ["saia", "r_saia", 4, Vector4(0.52, 9, 9, 0), 0.0], ["calca", "r_calca", 3, Vector4(0.24, 9, 9, 0), 0.014], ["corpo", "", 7, Vector4(0.10, 1.02, 0.40, 0), 0.0035], ["corpo", "", 7, Vector4(0.52, 1.02, 0.40, 0), 0.0035], ["calca", "r_calca", 3, Vector4(0.17, 9, 9, 0), 0.004, 0.062], ["calca", "r_calca", 3, Vector4(0.44, 9, 9, 0), 0.004, 0.050]]
# por tipo de olho: largura, altura, inclinação e quanto a pálpebra já vem baixa
const OLHO := [[1.0, 1.0, 0.0, 0.0], [1.08, 0.80, 0.16, 0.10], [1.04, 0.92, 0.10, 0.0], [1.06, 1.16, -0.04, 0.0], [1.08, 0.90, 0.20, 0.0], [1.08, 0.74, 0.08, 0.18], [1.04, 1.08, 0.08, 0.0], [1.04, 0.84, -0.12, 0.28], [1.16, 0.78, 0.26, 0.10], [1.0, 1.0, 0.06, 0.0]]
const FACE := [[0.0, 0.0, 0.0, 0.0], [0.006, 0.005, -0.004, 0.003], [0.001, 0.010, 0.010, 0.010], [-0.005, -0.004, 0.004, -0.002], [-0.005, 0.003, 0.005, 0.003], [0.010, 0.007, -0.003, 0.004], [-0.003, -0.004, 0.005, -0.004], [0.004, 0.006, 0.001, 0.004]]
const NARIZ := [[1.0, 1.0, 0.0], [0.9, 1.1, 0.002], [1.7, 1.0, 0.001], [1.1, 1.2, 0.005], [1.4, 1.1, 0.003]]
const BOCA := [[1.0, 0.0], [1.02, 0.0015], [0.78, 0.0], [1.26, 0.0]]
const PES := [["sapato", "r_sapato"], ["sapatilha", "r_tenis"], ["tenis", "r_tenis"], ["", ""]]
static var peles := {}
var f                          # o lutador
var sx := "f"
var nos: Array = []
var mats: Array = []           # tudo que acende com o ki e pisca quando apanha
var linhas: Array = []
var rosto: MeshInstance3D
var pele_r: ShaderMaterial
var olhos: Array = []
var fios: Array = []
var bs := {}
var soltos: Array = []


static func tem(n: String) -> bool:
	return ResourceLoader.exists(DIR + n + ".res")


func _init(quem) -> void:
	f = quem


func limpa() -> void:
	for n in nos:
		if is_instance_valid(n):
			n.queue_free()
	nos.clear()
	mats.clear()
	toca_de = -1
	linhas.clear()
	olhos.clear()
	fios.clear()
	soltos.clear()
	f.cede_n = -1
	vestidas.clear()
	cinto_v = Vector4.ZERO
	rosto = null
	rosto_todo = null
	perto = -1
	trk.clear()


# o que um braço encostado pode amassar: pele, roupa e cabelo comprido, com o traço de cada um. Olho, boca e sobrancelha não
var toca_l: Array = []
var toca_de := -1
func tocados() -> Array:
	if toca_de != mats.size():
		toca_de = mats.size()
		toca_l = []
		for m in mats:
			if m.shader in [S_PELE, S_ROUPA, S_CABELO]:
				toca_l.append(m)
				if m.next_pass in linhas:
					toca_l.append(m.next_pass)
	return toca_l


func _mat(s: Shader, traco := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = s
	mats.append(m)
	if traco:
		var l := ShaderMaterial.new()
		l.shader = S_TRACO
		m.next_pass = l
		linhas.append(l)
	return m


# esqueleto com ombro e quadril deste corpo, e a pele que corresponde
func ossos(cabeca := 1.0, largo := 0.0) -> void:
	var sk: Skeleton3D = f.skeleton
	sk.set_bone_pose_scale(sk.find_bone("Head"), Vector3.ONE * cabeca)
	for lado in [["l", 1.0], ["r", -1.0]]:
		for q in [["upperarm_", Vector3((0.031 + 0.181 * OMBRO[sx] + largo) * lado[1], 1.455, -0.065)], ["thigh_", Vector3(0.114 * QUADRIL[sx] * lado[1], 0.971, -0.036)]]:
			var i := sk.find_bone(q[0] + lado[0])
			sk.set_bone_pose_position(i, sk.get_bone_global_rest(sk.get_bone_parent(i)).affine_inverse() * q[1])


func _pele_ossos() -> Skin:
	if peles.has(sx):
		return peles[sx]
	var sk: Skeleton3D = f.skeleton
	var g: Array = []
	var s := Skin.new()
	for i in sk.get_bone_count():
		var l: Transform3D = sk.get_bone_rest(i)
		var n := sk.get_bone_name(i)
		if n.begins_with("upperarm_") or n.begins_with("thigh_"):
			var base := Vector3((0.031 + 0.181 * OMBRO[sx]) * (1.0 if n.ends_with("_l") else -1.0), 1.455, -0.065) if n.begins_with("upperarm_") else Vector3(0.114 * QUADRIL[sx] * (1.0 if n.ends_with("_l") else -1.0), 0.971, -0.036)
			l.origin = sk.get_bone_global_rest(sk.get_bone_parent(i)).affine_inverse() * base
		g.append((g[sk.get_bone_parent(i)] if sk.get_bone_parent(i) >= 0 else Transform3D.IDENTITY) * l)
		s.add_bind(i, (g[i] as Transform3D).affine_inverse())
	peles[sx] = s
	return s


func _peca(malha: String, sup: Array, fazer: Callable) -> void:
	# sup vazio: todas as superfícies; cada uma vira um nó, para esconder o que a roupa cobre
	var m: ArrayMesh = load(DIR + malha + ".res")
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.skin = _pele_ossos()
	mi.extra_cull_margin = 0.6
	f.body_mi.get_parent().add_child(mi)
	mi.skeleton = mi.get_path_to(f.skeleton)
	for i in m.get_surface_count():
		if sup.is_empty():
			mi.set_surface_override_material(i, fazer.call(m.surface_get_name(i)))
	if not sup.is_empty():
		# partes escolhidas viram uma peça só: um desenho em vez de seis
		var ch := malha + ",".join(sup)
		if not juntas.has(ch):
			juntas[ch] = _junta(m, sup)
		var mt: Material = fazer.call("")
		mi.mesh = juntas[ch]
		mi.set_surface_override_material(0, mt)
	nos.append(mi)


static var juntas := {}
static func _junta(m: ArrayMesh, sup: Array) -> ArrayMesh:
	var T := []
	T.resize(Mesh.ARRAY_MAX)
	var base := 0
	for i in m.get_surface_count():
		if not m.surface_get_name(i) in sup:
			continue
		var a := m.surface_get_arrays(i)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for j in ix.size():
			ix[j] += base
		a[Mesh.ARRAY_INDEX] = ix
		base += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
			if T[k] == null:
				T[k] = a[k]
			else:
				T[k].append_array(a[k])
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, T, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return o


func _tex(n: String) -> Texture2D:
	return load(TEX + n + ".png")


func veste(d: Dictionary) -> void:
	limpa()
	sx = "f" if d["sex"] == 1 else "m"
	var skin: Color = Look.cor(d, "skin")
	var hairc: Color = Look.cor(d, "hairc")
	var forma: Vector4 = Look.shape(d)
	var forte: float = [-0.004, 0.005, 0.018, 0.034][d["build"]] * (0.55 if sx == "f" else 1.0)
	var porte := Vector4(forte + 0.006 * forma.z, forte * 0.9, 0.004 + 0.12 * forma.y + 0.02 * forma.z, forte * 0.7 + 0.012 * forma.z) - Vector4(0.004, 0.004, 0.006, 0.004) * forma.x
	# barra de cada parte do corpo, por cima do tipo escolhido
	var med := func(k: String) -> float: return (float(d.get(k, 5)) - 5.0) / 5.0
	porte += Vector4(0.015 * med.call("b_b"), 0.017 * med.call("b_p"), 0.024 * med.call("b_c"), 0.015 * med.call("b_n"))
	braco_g = maxf(porte.x, 0.0)
	porte_v = porte
	ossos([0.94, 1.0, 1.05, 1.10][int(d.get("cabeca", 1))], [-0.006, 0.0, 0.012, 0.030][d["build"]] * (0.6 if sx == "f" else 1.0) + 0.018 * med.call("b_o"))
	for lado in ["hand_l", "hand_r"]:
		f.skeleton.set_bone_pose_scale(f.skeleton.find_bone(lado), Vector3.ONE * (1.0 + 0.22 * med.call("b_m")))
	for x in [f.body_mi, f.cloth[0], f.cloth[1], f.face_node]:
		x.visible = false
	# ---- rosto
	var nr: int = int(d.get("rosto", 0))
	qual_r = nr % (3 if sx == "f" else 2)
	var qual: String = ["f1", "f2", "f3"][nr % 3] if sx == "f" else ["m1", "m2"][nr % 2]
	var h: Node3D = f._holder("Head", true)
	rosto = MeshInstance3D.new()
	rosto.mesh = load(DIR + "rosto_" + qual + ".res")
	rosto.extra_cull_margin = 0.3
	h.add_child(rosto)
	nos.append(h.get_parent())
	h.get_parent().set_meta("fixed", true)
	bs.clear()
	bs_era.clear()
	formas_m.clear()
	var nomes: PackedStringArray = rosto.mesh.get_meta("nomes")
	for i in nomes.size():
		bs[nomes[i]] = i
	if not formas_t.has(qual):
		formas_t[qual] = ImageTexture.create_from_image(rosto.mesh.get_meta("formas"))
	var es: Array = Look.EYE_SHAPE[d["eyes"]]
	for i in rosto.mesh.get_surface_count():
		var n: String = rosto.mesh.surface_get_name(i)
		var m: ShaderMaterial
		match n:
			"pele":
				m = _mat(S_PELE)
				pele_r = m
				m.next_pass.set_shader_parameter("rosto", 1.0)
				m.set_shader_parameter("tex", _tex("rosto_" + sx))
				m.set_shader_parameter("rosto", 1.0)
				m.set_shader_parameter("marks", float(d["marks"]))
				m.set_shader_parameter("beard", float(d["beard"]) if sx == "m" else 0.0)
				m.set_shader_parameter("pelo", hairc.darkened(0.12))
				m.set_shader_parameter("age", (Look.FACE_MOLD[d["face"]][1] as float))
				m.set_shader_parameter("batom", Look.cor(d, "batom"))
				m.set_shader_parameter("batom_k", 0.75 if Look.tem(d, "batom") else 0.0)
				m.set_shader_parameter("sombra_olho", 1.0 if Look.tem(d, "sombra") else 0.0)
				m.set_shader_parameter("sombra_cor", Look.cor(d, "sombra"))
			"boca":
				m = _mat(S_BOCA, false)
				m.set_shader_parameter("tex", _tex("boca_" + sx))
				var lz := 0.0
				var ly := 0.0
				var bp: PackedVector3Array = _beira_boca()[0]
				for q in bp:
					lz = maxf(lz, q.z)
					ly += q.y / bp.size()
				m.set_shader_parameter("labio", Vector2(ly, lz))
			"branco", "iris", "brilho":
				m = _mat(S_OLHO, false)
				m.set_shader_parameter("tex", _tex({"branco": "branco_", "iris": "iris_", "brilho": "brilho_"}[n] + sx))
				m.set_shader_parameter("parte", {"branco": 0.0, "iris": 1.0, "brilho": 2.0}[n])
				m.set_shader_parameter("pupila", float(d.get("pupila", 0)) if int(d.get("pupila", 0)) > 0 else float(es[1].z))
				m.set_shader_parameter("shine", 1.0 if d["eyes"] == 2 else 0.0)
				olhos.append(m)
			_:
				m = _mat(S_FIO, false)
				m.set_shader_parameter("tex", _tex(n + "_" + sx))
				m.set_shader_parameter("cor", Look.cor(d, "sobcor").darkened(0.15) if n == "sobrancelha" and Look.tem(d, "sobcor") else (hairc.darkened(0.42) if n == "sobrancelha" else Color(0.09, 0.05, 0.07).lerp(hairc.darkened(0.7), 0.35)))
				m.set_shader_parameter("grossura", [0.0, 0.8, -0.35, 0.1, 0.4, 0.2, 1.4][mini(d["brows"], 6)] if n == "sobrancelha" else 0.35)
				m.render_priority = 1
				fios.append(m)
		rosto.set_surface_override_material(i, m)
		for q in [m, m.next_pass]:
			if q != null:
				q.set_shader_parameter("formas", formas_t[qual])
				q.set_shader_parameter("forma_b", rosto.mesh.get_meta("bases")[i])
				formas_m.append(q)
	if sx == "m" and int(d["beard"]) >= 2:
		_pelos(h, Barba.malha(rosto.mesh, int(d["beard"]), qual), hairc.darkened(0.05), qual, 14.0, true)
	if Look.HAIRS[d["hair"]] == "Raspado":
		_pelos(h, Barba.raspado(rosto.mesh, load(DIR + "corpo_" + sx + ".res"), qual), hairc, qual, 9.0, false)
	# formato do rosto: o tipo escolhido e, por cima, o ajuste fino de cada um
	var fi := func(k: String) -> float: return (float(d.get(k, 5)) - 5.0) / 5.0
	var ol: Array = OLHO[d["eyes"]]
	var ff: Array = FACE[d["face"]]
	var nn: Array = NARIZ[d["nose"]]
	var bb: Array = BOCA[d["mouth"]]
	var mo := Vector4(ol[0] * (1.0 + 0.22 * fi.call("o_l")), ol[1] * (1.0 + 0.28 * fi.call("o_a")), ol[2] + 0.30 * fi.call("o_g"), 0.0045 * fi.call("o_d"))
	var mf := Vector4(ff[0], ff[1], ff[2], ff[3]) + Vector4(0.010 * fi.call("r_b"), 0.011 * fi.call("r_m"), 0.012 * fi.call("r_q"), 0.009 * fi.call("r_l"))
	var mn := Vector4(nn[0] * (1.0 + 0.7 * fi.call("n_l")), nn[1] * (1.0 + 0.4 * fi.call("n_c")), nn[2] + 0.006 * fi.call("n_p"), 0.003 * fi.call("n_c"))
	var mb := Vector4(bb[0] * (1.0 + 0.35 * fi.call("b_l")), 0.004 * fi.call("b_a"), bb[1], 0.0)
	for m0 in mats:
		for m in [m0, m0.next_pass]:
			if m == null:
				continue
			m.set_shader_parameter("m_olho", mo)
			m.set_shader_parameter("m_olho_y", 0.005 * fi.call("o_y"))
			m.set_shader_parameter("m_face", mf)
			m.set_shader_parameter("m_nariz", mn)
			m.set_shader_parameter("m_boca", mb)
			m.set_shader_parameter("m_orelha", float(d.get("orelha", 0)) * 0.5)
	olho_m = mo
	boca_m = mb
	visto.clear()
	if fios.size() > 0:
		fios[-1].set_shader_parameter("por_cima", 1.0)
		if sx == "m":
			fios[-1].set_shader_parameter("grossura", 1.6)
		sobra_m = Vector3((0.8 if sx == "f" else 0.7) + 0.8 * fi.call("s_g"), 0.006 * fi.call("s_a"), 0.25 * fi.call("s_i"))
		var tr: Array = Look.BROW_TRACO[int(d["brows"])]
		fios[-1].set_shader_parameter("traco", int(tr[0]) if tr.size() > 0 else 0)
		sobra_reta = int(d["brows"]) in [4, 7, 8]
		if tr.size() > 0:
			var gr: float = (1.0 + 0.55 * fi.call("s_g")) * (0.85 if sx == "f" else 1.0) * 0.001
			fios[-1].set_shader_parameter("t_a", Vector4(tr[1], tr[2], tr[3], tr[4]) * 0.001)
			fios[-1].set_shader_parameter("t_b", Vector4(tr[5], tr[6] * gr, tr[7] * gr, tr[8] * gr))
			sobra_m.x = 0.0
		fios[-1].set_shader_parameter("sobe", sobra_m)
		fios[-1].set_shader_parameter("meio_y", {"m1": 1.673, "m2": 1.6765}.get(qual, 1.690))
	# ---- corpo e roupa
	var padrao: float = {"Rochoso": 1.0, "Autômato": 2.0, "Abissal": 3.0}.get(d["race"], 0.0)
	pele_r.set_shader_parameter("pattern", padrao)
	# mulher e criança nunca ficam sem nada em cima
	var ci: int = int(d.get("cima", 1)) % CIMA.size()
	if ci == 0 and sx == "f":
		ci = 17
	elif ci in [0, 17] and d.has("kid"):
		ci = 13
	var top: Array = CIMA[ci]
	var bai: Array = BAIXO[int(d.get("baixo", 0)) % BAIXO.size()]
	var pes: Array = PES[int(d.get("pes", 0)) % PES.size()]
	var partes := ["colo", "mao"]
	var manga: float = (top[3] as Vector4).z
	braco_g += 0.014 if manga > 0.6 and not top[0] in ["", "corpo", "colete"] else 0.0
	if top[0] in ["", "corpo"] or manga < 0.6 or top[0] == "colete":
		partes.append("braco")
	if top[0] in ["", "corpo"] or (top[3] as Vector4).x > 1.0 or (top[3] as Vector4).w > 0.0:
		partes.append("tronco")
	# sem manga dá para ver dentro da cava: precisa ter corpo lá
	if (top[0] == "blusa" or manga < 0.3) and not "tronco" in partes:
		partes.append("tronco")
	if (bai[3] as Vector4).x > 0.05 or bai[0] == "saia":
		partes.append("perna")
	# o tornozelo aparece sempre; o pé some dentro do calçado
	partes.append("pe")
	var mp := _mat(S_PELE)
	mp.set_shader_parameter("tex", _tex("corpo_" + sx))
	mp.set_shader_parameter("pattern", padrao)
	mp.set_shader_parameter("porte", porte)
	mp.next_pass.set_shader_parameter("porte", porte)
	var gl: float = 1.0 if ci == 7 else 0.0 if top[0] in ["", "corpo"] or (top[3] as Vector4).w > 0.0 else (2.0 if top[0] in ["camisa", "moletom"] else 1.0)
	mp.set_shader_parameter("gola", gl)
	mp.set_shader_parameter("gola_cor", Look.cor(d, "c1").darkened(0.12))
	mp.next_pass.set_shader_parameter("gola", minf(gl, 1.0))
	var bar: float = (0.60 if (bai[3] as Vector4).x > 0.1 else 0.42) if bai[0] == "saia" else (9.0 if bai[0] == "corpo" else maxf((bai[3] as Vector4).x, 0.0) + 0.05)
	mp.set_shader_parameter("barra", bar)
	mp.next_pass.set_shader_parameter("barra", bar)
	mp.set_shader_parameter("manga_x", manga - 0.035 if top[0] in ["camisa", "moletom", "blusa"] and manga < 0.6 and manga > 0.3 and ci != 7 and (top[3] as Vector4).w < 0.15 else 0.0)
	mp.next_pass.set_shader_parameter("manga_x", mp.get_shader_parameter("manga_x"))
	for x in [mp, mp.next_pass]:
		x.set_shader_parameter("manga_f", manga if manga < 0.6 and manga > 0.2 else 0.0)
	mp.next_pass.set_shader_parameter("decote", (top[3] as Vector4).w if top[0] != "vestido" else 0.0)
	mp.set_shader_parameter("decote", (top[3] as Vector4).w if top[0] != "vestido" else 0.0)
	for x in [mp, mp.next_pass]:
		x.set_shader_parameter("pano_y", (1.205 if ci == 10 else 1.165) if top[0] == "blusa" else 1.0)
		x.set_shader_parameter("barra_t", 1.150 if bai[0] == "saia" else 1.025)
	var sola: float = {"sapato": 0.050, "tenis": 0.098, "sapatilha": 0.052}.get(pes[0], -1.0)
	for x in [mp, mp.next_pass]:
		x.set_shader_parameter("sola", sola)
	mp.set_shader_parameter("malha_a", top[3] if top[0] == "corpo" else Vector4(9, -9, 0, 0))
	mp.set_shader_parameter("malha_b", bai[3] if bai[0] == "corpo" else Vector4(9, -9, 0, 0))
	mp.set_shader_parameter("descalco", 1.0)
	mp.set_shader_parameter("musc", [0.0, 0.45, 0.85, 1.0][d["build"]] * clampf(1.0 - forma.x * 0.5 - forma.y - forma.z, 0.0, 1.0) * (0.35 if sx == "f" else 1.0))
	for x in [mp, mp.next_pass]:
		x.set_shader_parameter("recolhe", 0.0 if Look.HAIRS[d["hair"]] in ["Careca", "Raspado", "Moicano", "Cristais", "Navalhado", "De lado"] else 0.013)
	_tatua([mp, pele_r], d)
	_peca("corpo_" + sx, partes, func(_n): return mp)
	var careca: bool = Look.HAIRS[d["hair"]] == "Careca"
	for m in [mp, pele_r]:
		m.set_shader_parameter("skin", skin)
		m.set_shader_parameter("couro", Color(0, 0, 0, 0) if careca else Color(hairc.darkened(0.28), 1.0))
		m.set_shader_parameter("rosto_todo", 1.0)
		m.set_shader_parameter("mark_color", Look.cor(d, "c3") if d["marks"] in [2, 3, 5, 10, 11, 12, 13, 14] else (skin.darkened(0.7) if d["marks"] == 9 else (skin.darkened(0.42) if d["marks"] == 4 else Color(0.72, 0.36, 0.34).lerp(skin, 0.25))))
	var c: Array = [Look.cor(d, "c1"), Look.cor(d, "c2"), Look.cor(d, "c3")]
	var b1: Color = Look.cor(d, "b1", c[1])
	var b2: Color = Look.cor(d, "b2", c[2])
	var s1: Color = Look.cor(d, "s1", c[1].darkened(0.25))
	if bai[0] == "saia" and top[0] in ["blusa", "camisa", "moletom", "colete", "vestido", "corpo"] and (top[3] as Vector4).x < 1.0:
		# camisa por dentro da saia: a barra comprida brigava com o cós e aparecia aos pedaços
		top = top.duplicate()
		top[3] = Vector4(1.168 if top[0] == "corpo" else 1.12, top[3].y, top[3].z, top[3].w)
	if top[0] != "":
		_roupa(top, c[0], c[1], c[2], float(d.get("est", 0)), porte, 0.6 if top[0] == "vestido" else 0.0)
		_emblema(d)
	_roupa(bai, b1, b2, c[2], float(d.get("est2", 0)), Vector4(porte.x, porte.y, porte.z * (1.10 if porte.z > 0.0 and top[0] == "" else 0.45), porte.w), 1.0 if bai[0] == "saia" else 0.0)
	if pes[0] != "":
		_roupa([pes[0], pes[1], 5, Vector4(-9, 0.060 if pes[0] == "sapatilha" else 9.0, 9, 0), (0.007 if sx == "m" else 0.002) if pes[0] != "sapato" else 0.0], s1, s1.lightened(0.6), c[2], 0.0, Vector4.ZERO, 0.0)
	var pc: int = int(d.get("pescoco", 0))
	if pc in [1, 2]:
		_roupa([["laco", "gravata"][pc - 1], ["r_laco", "r_gravata"][pc - 1], 6, Vector4(-9, 9, 9, 0), 0.004], c[2], c[2], c[2], 0.0, porte, 0.0)
	# casaco: aba comprida presa na cintura, aberta na frente
	var ab: int = int(d.get("aba", 0)) if bai[0] != "saia" else 0      # a saia já cobre: as duas juntas se atravessavam
	if ab > 0:
		_roupa(["aba", "", 4, [Vector4(-9, 9, 9, 0), Vector4(0.62, 9, 9, 0)][ab - 1], 0.0], c[0], c[1], c[2], float(d.get("est", 0)) if int(d.get("est", 0)) in [1, 7, 8, 14] else 1.0, porte, 1.0)
	# luva, braçadeira, meia, cinto: tecido colado na pele
	var lv: int = int(d.get("luva", 0))
	var clv: Color = Look.cor(d, "luvac", c[2])
	if lv > 0:
		var dv: float = 0.0 if sx == "m" else -0.049
		if lv in [1, 2, 5]:
			_roupa(["corpo", "", 7, Vector4(-9, 9, [9.0, 0.735 + dv, 0.0, 0.0, 9.0][lv - 1], 0), 0.0022], clv, clv, clv, 0.0, porte, 0.0, ["mao", "braco"], [0.66, 0.66, 0.0, 0.0, 0.50][lv - 1] + dv)
		if lv in [3, 4] and not (top[0] in ["blusa", "vestido"] and manga > 0.6):      # manga bufante cobre a faixa inteira: por baixo ela só furava o pano
			_roupa(["corpo", "", 7, Vector4(-9, 9, [0.66, 0.67][lv - 3] + dv, 0), [0.012, 0.004][lv - 3]], clv, clv.lightened(0.25), c[1], [16.0, 4.0][lv - 3], porte, 0.0, ["braco", "mao"], [0.52, 0.47][lv - 3] + dv)
	# blusa comprida cobre a cintura: cinto por baixo só furava o pano
	if int(d.get("cinto", 0)) > 0 and not ci in [2, 3, 4, 7, 9, 11, 12, 13, 14, 15]:
		_cinto(int(d["cinto"]), c, porte, 0.026 if int(d.get("baixo", 0)) in [7, 8] and not ci in [11, 12, 14, 15] else 0.0)
	# ---- cabelo
	var st: String = Look.HAIRS[d["hair"]]
	if CABELOS.has(st):
		cabelo(CABELOS[st], hairc, Look.cor(d, "tipc", Color(0, 0, 0, 0)), d)
	for l in linhas:
		l.set_shader_parameter("ink", Color(0.10, 0.05, 0.08))
	cores()


# tatuagem e cicatriz no corpo; desenho 1 a 64, 0 é nenhum
func _tatua(ms: Array, d: Dictionary) -> void:
	var a: Array = []
	var c: Array = []
	for i in Look.TATUS:
		var k := "t%d" % (i + 1)
		var des: int = int(d.get(k, 0))
		if des <= 0:
			continue
		var cic: bool = des > 56
		var cor: Color = Look.cor(d, k + "c", Color(0.62, 0.22, 0.20) if cic else Color(0.045, 0.05, 0.085))
		a.append(Vector4(des - 1, int(d.get(k + "l", 0)) + 1, pow(2.0, (float(d.get(k + "t", 5)) - 5.0) / 4.0), (float(d.get(k + "g", 12)) - 12.0) * PI / 12.0))
		cor = cor.srgb_to_linear()
		c.append(Vector4(cor.r, cor.g, cor.b, 0.62 if cic else 0.90))
	_tinge(ms, a, c)


func _tinge(ms: Array, a: Array, c: Array) -> void:
	var n := mini(a.size(), 6)
	while a.size() < 6:
		a.append(Vector4.ZERO)
		c.append(Vector4.ZERO)
	for m in ms:
		m.set_shader_parameter("tinta_n", n)
		if n > 0:
			m.set_shader_parameter("tinta_tex", load("res://texturas/tinta.png"))
			m.set_shader_parameter("tinta_a", a.slice(0, 6))
			m.set_shader_parameter("tinta_c", c.slice(0, 6))


# emblema em camadas na última roupa vestida
func _emblema(d: Dictionary) -> void:
	var el: int = int(d.get("el", 0))
	if el == 0 or mats.is_empty():
		return
	var a: Array = []
	var c: Array = []
	for lugar in [[], [1], [3], [5], [7, 8], [3, 5]][el]:
		for i in Look.EMBS:
			var k := "e%d" % (i + 1)
			if int(d.get(k, 0)) <= 0:
				continue
			var cor: Color = Look.cor(d, k + "c", Color(0.95, 0.95, 0.93)).srgb_to_linear()
			a.append(Vector4(int(d[k]) - 1, lugar, pow(2.0, (float(d.get(k + "t", 5)) - 5.0) / 4.0), (float(d.get(k + "g", 12)) - 12.0) * PI / 12.0))
			c.append(Vector4(cor.r, cor.g, cor.b, 1.0))
	_tinge([ultima], a, c)


var ultima: ShaderMaterial
var cabelos: Array = []
func _roupa(p: Array, c1: Color, c2: Color, c3: Color, est: float, porte: Vector4, solta: float, sup: Array = [], xmin := -1.0) -> void:
	var nome: String = p[0]
	var tx: String = p[1]
	if nome == "colete":
		nome = "colete_" + sx
		tx += "_" + sx
	var m := _mat(S_ROUPA)
	ultima = m
	for x in [m, m.next_pass]:
		x.set_shader_parameter("porte", porte)
		x.set_shader_parameter("corte", p[3])
		x.set_shader_parameter("folga", p[4])
		x.set_shader_parameter("pano", 0.0 if nome == "corpo" else 1.0)
		x.set_shader_parameter("bufa", p[5] if p.size() > 5 else 0.0)
		x.set_shader_parameter("bainha", (p[3] as Vector4).x)
	m.set_shader_parameter("tex", _tex(tx) if tx != "" else _branco())
	for x in [m, m.next_pass]:
		x.set_shader_parameter("xmin", xmin)
	m.set_shader_parameter("peca", float(p[2]))
	m.set_shader_parameter("c1", c1)
	m.set_shader_parameter("c2", c2)
	m.set_shader_parameter("c3", c3)
	m.set_shader_parameter("estampa", est)
	m.set_shader_parameter("solta", solta)
	if solta > 0.0:
		soltos.append(m)
		m.next_pass = null
	if nome == "corpo" and sup.is_empty():
		sup = ["colo", "tronco", "braco", "perna"]
	if int(p[2]) in [0, 1, 2, 3, 4] and nome != "corpo":
		vestidas.append([nome + "_" + sx, float(p[4]), (p[3] as Vector4).z])
	_peca(nome + "_" + sx, sup, func(_n): return m)


static var branco_t: ImageTexture
func _branco() -> Texture2D:
	if branco_t == null:
		var im := Image.create(4, 4, false, Image.FORMAT_LA8)
		im.fill(Color(0.8, 0.8, 0.8, 0.0))
		branco_t = ImageTexture.create_from_image(im)
	return branco_t


func _pelos(h: Node3D, malha: ArrayMesh, cor: Color, qual: String, ate: float, traco: bool) -> void:
	if malha == null:
		return
	var m := _mat(S_BARBA, traco)
	var bn := MeshInstance3D.new()
	bn.mesh = malha
	bn.extra_cull_margin = 0.3
	bn.visibility_range_end = ate          # daí para longe a pintura na pele dá conta
	bn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bn.set_meta("molde", true)
	bn.set_surface_override_material(0, m)
	h.add_child(bn)
	if traco:
		m.next_pass.shader = S_BARBA_T
	for q in [m, m.next_pass]:
		if q != null:
			q.set_shader_parameter("pelo", cor)
			q.set_shader_parameter("formas", formas_t[qual])
			q.set_shader_parameter("forma_b", rosto.mesh.get_meta("bases")[0])
			formas_m.append(q)


func cabelo(malha: String, cor: Color, ponta: Color, d: Dictionary) -> void:
	var h: Node3D = f._holder("Head", true)
	h.get_parent().set_meta("fixed", true)
	nos.append(h.get_parent())
	cabelos = [h.get_parent()]
	var mi := MeshInstance3D.new()
	mi.mesh = load(DIR + malha + ".res")
	mi.extra_cull_margin = 0.6
	h.add_child(mi)
	# cabelo feito para o outro corpo: acerta a cabeça
	for i in mi.mesh.get_surface_count():
		var couro: bool = mi.mesh.surface_get_name(i) == "couro"
		var nm: String = mi.mesh.surface_get_name(i)
		var pino: bool = nm.ends_with("02") and malha in ["cab_chanel", "cab_liso"]
		var m := _mat(S_CABELO, not couro)
		m.set_shader_parameter("tex", _tex("couro" if couro else "cabelo"))
		m.set_shader_parameter("couro", 1.0 if couro else 0.0)
		m.set_shader_parameter("color", Look.cor(d, "c3") if pino else cor)
		m.set_shader_parameter("tip", Color(0, 0, 0, 0) if pino else ponta)
		m.set_shader_parameter("empurra", 0.0)
		m.set_shader_parameter("mecha_cor", Look.cor(d, "mechas", Color(0, 0, 0, 0)))
		if m.next_pass:
			m.next_pass.set_shader_parameter("cabelo", 1.0)
			m.next_pass.set_shader_parameter("empurra", 0.0)
		mi.set_surface_override_material(i, m)
		for x in [m, m.next_pass]:
			if x:
				x.set_shader_parameter("coat", f.coat)
		f.hair_mats.append(m)
	f.hair_node = null


func _cinto(k: int, c: Array, porte: Vector4, mais := 0.0) -> void:
	var y: float = 1.082      # em cima do cós: mais baixo, ficava uma tábua solta no quadril
	var h: Node3D = f._holder("pelvis", true)
	h.get_parent().set_meta("fixed", true)
	nos.append(h.get_parent())
	var rx: float = (0.130 if sx == "f" else 0.143) + maxf(porte.z, 0.0) * 0.12 + mais
	var rz: float = (0.106 if sx == "f" else 0.120) + maxf(porte.z, 0.0) * 0.45 + mais
	var cor: Color = [c[1].darkened(0.45), c[2], c[1]][(k - 1) % 3].darkened(0.10)
	cinto_v = Vector4(y, rx, rz, [0.036, 0.075, 0.050][(k - 1) % 3])
	var tb := CylinderMesh.new()
	tb.top_radius = 1.0
	tb.bottom_radius = 1.03
	tb.height = [0.036, 0.075, 0.050][(k - 1) % 3]
	tb.radial_segments = 26
	tb.cap_top = false
	tb.cap_bottom = false
	var b: MeshInstance3D = f._part(h, tb, f._plain(cor, 0.0, false, 0.0))
	b.position = Vector3(0, y, -0.030)
	b.scale = Vector3(rx, 1, rz)
	b.material_override.next_pass = null
	if k == 1:
		var bx := BoxMesh.new()
		bx.size = Vector3(0.052, 0.046, 0.016)
		f._part(h, bx, f._plain(c[2], 0.0, false, 0.0)).position = Vector3(0, y, rz * 1.02 - 0.030)
	elif k == 3:
		for sg in [-1.0, 1.0]:
			var bl := BoxMesh.new()
			bl.size = Vector3(0.062, 0.078, 0.040)
			var q: MeshInstance3D = f._part(h, bl, f._plain(cor.darkened(0.2), 0.0, false, 0.0))
			q.position = Vector3(rx * 0.86 * sg, y - 0.045, rz * 0.45 - 0.03)
			q.rotation.y = 0.95 * sg


func cores() -> void:
	for m in olhos:
		m.set_shader_parameter("iris", f.base_iris)
		m.set_shader_parameter("iris2", f.base_iris2)


# de longe: sem contorno; mais longe ainda, sem boca, cílio e brilho de olho
var perto := -1
var trk := {}
static var sem_traco := false      # laboratório: mede o jogo sem contorno
func longe(nivel: int) -> void:
	if sem_traco:
		nivel = maxi(nivel, 1)
	if nivel == perto:
		return
	perto = nivel
	for m in mats:
		if m.next_pass or trk.has(m):
			if not trk.has(m):
				trk[m] = m.next_pass
			m.next_pass = trk[m] if nivel == 0 else null
	for n in nos:
		for x in ([n] if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)):
			if not x.has_meta("molde"):
				Sombra.liga(x, nivel == 0)


# de longe o rosto tem seis pontos na tela: cílio, brilho e boca viravam cinco desenhos para nada. Ficam pele, branco e íris.
# (cópia exata dos dados crus: refazer pelos vértices estragava um ponto e nascia um risco preto na cabeça)
static var so_pele := {}
var rosto_todo: Mesh
var porte_v := Vector4.ZERO
var cinto_v := Vector4.ZERO       # cinto: altura, meia largura, meia fundura, faixa
var vestidas: Array = []      # [malha, folga, até onde vai a manga], para quem precisa saber onde está a pele
var braco_g := 0.0          # quanto o braço é mais grosso que o normal (músculo e manga), para a mão pousar por fora dele
var rosto_mats: Array = []
func rosto_longe(sim: bool) -> void:
	if rosto == null or not is_instance_valid(rosto) or sim == (rosto_todo != null):
		return
	if sim:
		var m: ArrayMesh = rosto.mesh
		if not so_pele.has(m):
			var cru: Array = m.get("_surfaces")
			var fica: Array = []
			var quais: Array = []
			for i in m.get_surface_count():
				if m.surface_get_name(i) in ["pele", "branco", "iris"]:
					fica.append(cru[i])
					quais.append(i)
			var o := ArrayMesh.new()
			o.set("_surfaces", fica)
			so_pele[m] = [o, quais]
		var par: Array = so_pele[m]
		rosto_mats.clear()
		for i in m.get_surface_count():
			rosto_mats.append(rosto.get_surface_override_material(i))
		rosto_todo = m
		rosto.mesh = par[0]
		for i in par[1].size():
			rosto.set_surface_override_material(i, rosto_mats[par[1][i]])
	else:
		rosto.mesh = rosto_todo
		rosto_todo = null
		for i in rosto_mats.size():
			rosto.set_surface_override_material(i, rosto_mats[i])


func brilho(cor: Color) -> void:
	for m in mats:
		m.set_shader_parameter("glow", cor)


func aura(k: Color) -> void:
	for m in mats:
		# no rosto a borda acesa pegava o lábio e virava batom
		m.set_shader_parameter("ki", Color(k.r, k.g, k.b, k.a * (0.12 if m == pele_r else 0.0 if m.shader == S_BOCA else 1.0)))


func vento(pull: Vector3, wind: float, gust: float) -> void:
	for m in soltos:
		var preso: bool = f.tem_capuz and m.get_shader_parameter("capuz") == 1.0      # cabelo debaixo do capuz não voa
		m.set_shader_parameter("pull", Vector3.DOWN if preso else pull)
		m.set_shader_parameter("wind", 0.0 if preso else wind)
		m.set_shader_parameter("gust", gust)


# as expressões ligadas agora vão juntas para a pintura do rosto; as dez mais fortes bastam
static var formas_t := {}
var formas_m: Array = []
var formas_suja := false
func _formas() -> void:
	if not formas_suja:
		return
	formas_suja = false
	var l: Array = []
	for n in bs_era:
		if bs_era[n] > 0.004:
			l.append(Vector2(bs[n], bs_era[n]))
	if l.size() > 10:
		l.sort_custom(func(a, b): return a.y > b.y)
		l.resize(10)
	var w := PackedVector2Array(l)
	w.resize(10)
	for m in formas_m:
		m.set_shader_parameter("forma_n", l.size())
		m.set_shader_parameter("forma_w", w)


# ONDE ESTÁ O LÁBIO AGORA: os pontos da beira da boca, com a expressão e o molde deste rosto. Quem encosta na boca pergunta aqui,
# porque sorriso, raiva e fala mudam a boca de lugar em mais de um centímetro
static var beira := {}         # rosto -> [pontos em repouso, é do lábio de baixo?, deslocamento de cada expressão]
func _beira_boca() -> Array:
	var qual: String = rosto.mesh.resource_path.get_file().get_basename()
	if beira.has(qual):
		return beira[qual]
	var m: ArrayMesh = rosto.mesh
	var im: Image = m.get_meta("formas")
	var pts := PackedVector3Array()
	var baixo := PackedFloat32Array()
	var desl: Array = []
	for i in m.get_surface_count():
		if m.surface_get_name(i) != "pele":
			continue
		var ar := m.surface_get_arrays(i)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		var de := {}              # ponto soldado -> um índice
		var ar2 := {}             # aresta -> quantas vezes aparece
		for t in range(0, ix.size(), 3):
			for e in [[0, 1], [1, 2], [2, 0]]:
				var a := v[ix[t + e[0]]].snapped(Vector3.ONE * 0.00005)
				var b := v[ix[t + e[1]]].snapped(Vector3.ONE * 0.00005)
				de[a] = ix[t + e[0]]
				de[b] = ix[t + e[1]]
				var k := [a, b] if a < b else [b, a]
				ar2[k] = ar2.get(k, 0) + 1
		var ids := {}
		for k in ar2:
			if ar2[k] == 1:
				for q in k:
					if absf(q.x) < 0.04 and q.y > 1.565 and q.y < 1.615 and q.z > 0.03:
						ids[de[q]] = true
		var base: int = m.get_meta("bases")[i]
		var nomes: PackedStringArray = m.get_meta("nomes")
		for q in ids:
			pts.append(v[q])
		for f_i in nomes.size():
			var l := PackedVector3Array()
			for q in ids:
				var c := im.get_pixel(base + q, f_i * 2)
				l.append(Vector3(c.r, c.g, c.b))
			desl.append(l)
		# quem desce quando a boca abre é o lábio de baixo; o canto serve aos dois
		var abre: PackedVector3Array = desl[nomes.find("MTH_A")]
		var fundo := 0.0
		for d in abre:
			fundo = minf(fundo, d.y)
		for d in abre:
			baixo.append(clampf(d.y / minf(fundo, -0.0001), 0.0, 1.0))
	beira[qual] = [pts, baixo, desl]
	return beira[qual]


static func _sinoq(v: Vector2) -> float:
	return exp(-v.dot(v))


# devolve [lábio de cima, lábio de baixo] na altura x da boca (metros a partir do meio)
func labios(x: float) -> Array:
	var b := _beira_boca()
	var pts: PackedVector3Array = b[0]
	var baixo: PackedFloat32Array = b[1]
	var liga: Array = []
	for n in bs_era:
		if bs_era[n] > 0.004:
			liga.append([b[2][bs[n]], bs_era[n]])
	var mf = pele_r.get_shader_parameter("m_face") if pele_r else null
	var face: Vector4 = mf if mf != null else Vector4.ZERO
	var mb: Vector4 = visto.get("m_boca", boca_m)
	var mt: Vector3 = visto.get("m_torta", Vector3.ZERO)
	var ant := [[-INF, Vector3.ZERO], [-INF, Vector3.ZERO]]        # vizinho da esquerda e da direita, em cada lábio
	var dep := [[INF, Vector3.ZERO], [INF, Vector3.ZERO]]
	for i in pts.size():
		var r := pts[i]
		var p := r
		for l in liga:
			p += (l[0] as PackedVector3Array)[i] * float(l[1])
		# o mesmo molde que a placa aplica (anime.gdshaderinc, molda)
		var q := smoothstep(1.596, 1.560, r.y)
		p.y -= face.z * q
		p.x += signf(r.x) * (face.w * q * smoothstep(0.0, 0.012, absf(r.x)))
		var g := _sinoq(Vector2(r.x * 38.0, (r.y - 1.591) * 70.0))
		p += Vector3(r.x * (mb.x - 1.0), mb.y, mb.z) * g
		var bt := _sinoq(Vector2(r.x * 30.0, (r.y - 1.590) * 46.0))
		var la := r.x * (1.0 if mt.x >= 0.0 else -1.0)
		p.x += mt.x * bt + mt.z * smoothstep(1.592, 1.562, r.y)
		p.y += mt.y * bt * (smoothstep(-0.002, 0.018, la) - 0.45 * smoothstep(0.002, -0.018, la))
		p.z -= 0.35 * absf(mt.x) * bt * smoothstep(0.0, 0.02, la)
		for k in 2:
			if k == 0 and baixo[i] > 0.45 or k == 1 and baixo[i] < 0.10:
				continue
			if p.x <= x and p.x > ant[k][0]:
				ant[k] = [p.x, p]
			if p.x >= x and p.x < dep[k][0]:
				dep[k] = [p.x, p]
	var o: Array = []
	for k in 2:
		if ant[k][0] == -INF:
			o.append(dep[k][1])
		elif dep[k][0] == INF:
			o.append(ant[k][1])
		else:
			o.append((ant[k][1] as Vector3).lerp(dep[k][1], (x - ant[k][0]) / maxf(dep[k][0] - ant[k][0], 0.00001)))
	return o


var bs_era := {}
func _bs(n: String, v: float) -> void:
	# rosto parado não é redobrado: só avisa a placa de vídeo quando a expressão muda de verdade
	if bs.has(n):
		v = clampf(v, 0.0, 1.7 if n == "MTH_A" else 1.0)
		var era: float = bs_era.get(n, -1.0)
		if absf(era - v) > 0.004 or (v == 0.0 or v == 1.0) and era != v:
			bs_era[n] = v
			formas_suja = true


# molde de repouso, para a expressão puxar a partir dele
var olho_m := Vector4(1, 1, 0, 0)
var boca_m := Vector4(1, 0, 0, 0)
var qual_r := 0
var sobra_m := Vector3.ZERO
var sobra_reta := false      # a reta não entorta com o jeito da pessoa, só com raiva de verdade
var visto := {}
func _se(n: String, v, lista: Array) -> void:
	# só conversa com a placa de vídeo quando muda de verdade
	if visto.has(n) and (absf(visto[n] - v) < 0.004 if v is float else (visto[n] - v).length() < 0.004):
		return
	visto[n] = v
	for m in lista:
		m.set_shader_parameter(n, v)
		if m.next_pass:
			m.next_pass.set_shader_parameter(n, v)


# igual ao _se, para coisa de milímetro
func _se3(n: String, v: Vector3, lista: Array) -> void:
	if visto.has(n) and (visto[n] as Vector3).distance_to(v) < 0.00008:
		return
	visto[n] = v
	for m in lista:
		m.set_shader_parameter(n, v)
		if m.next_pass:
			m.next_pass.set_shader_parameter(n, v)


# traduz a expressão do jogo (pálpebra E e D, aperto, sobrancelha x3, boca x4, dentes, corado) para a malha.
# É cara de anime: arregala, afina a íris, levanta e inclina a sobrancelha, abre a boca; não é careta de gente
func expressao(n: Array, pisca: float, olhar: Vector2, junto: float, presa: float) -> void:
	if rosto == null or not is_instance_valid(rosto):
		return
	var ab: float = maxf(maxf(n[8], 0.0), f.pal_abre)
	var lid: float = (n[0] + n[1]) * 0.5
	var larga: float = clampf((n[6] - 1.0) * 1.9, -1.0, 1.0)
	var susto: float = clampf((lid - 1.02) / 0.28, 0.0, 1.0) * pisca
	var bravo: float = clampf(n[4], 0.0, 1.0)
	var triste: float = clampf(-n[4], 0.0, 1.0)
	var ar = f.face_mat.get_shader_parameter("arco")
	# olho sorrindo em arco: sorriso grande com o olho apertado ou quase fechado
	var feliz: float = clampf((n[7] - 0.65) * 4.0, 0.0, 1.0) * clampf(maxf((n[2] - 0.42) * 6.0, (0.35 - lid) * 6.0), 0.0, 1.0)
	feliz = maxf(feliz, float(ar) if ar != null else 0.0)
	for q in [["L", 0], ["R", 1]]:
		var o: float = clampf(n[q[1]] / 0.90, 0.0, 1.0)
		var fe: float = 1.0 - o * pisca
		_bs("EYE_Joy_" + q[0], feliz * pisca)
		_bs("EYE_Close_" + q[0], maxf(fe * (1.0 - feliz * pisca), 0.0))
	_bs("EYE_Surprised", susto * 0.6)
	_bs("EYE_Angry", bravo * 0.95 * pisca * (1.0 - feliz) * (1.0 - susto * 0.5))
	_bs("EYE_Sorrow", triste * 0.35 * pisca * (1.0 - feliz) * (1.0 - susto))
	var br_s: float = smoothstep(0.60, 1.0, bravo) if sobra_reta else bravo
	var tr_s: float = smoothstep(0.45, 1.0, triste) if sobra_reta else triste
	_bs("BRW_Angry", br_s)
	_bs("BRW_Sorrow", tr_s)
	_bs("BRW_Surprised", clampf(n[3], 0.0, 1.0) * (1.0 - 0.6 * bravo))
	_bs("BRW_Joy", feliz * 0.8)
	var fala: float = clampf(ab, 0.0, 1.25) * (1.0 - junto)
	var o_: float = fala * clampf(-larga, 0.0, 1.0)
	var e_: float = fala * clampf(larga, 0.0, 1.0) * 0.8
	var grito: float = clampf((ab - 0.8) * 1.6, 0.0, 1.0)
	# berro: o queixo passa do "A" da fala e a boca vira um buraco
	var berro: float = clampf((ab - 1.55) * 2.0, 0.0, 1.0)
	o_ *= 1.0 - berro
	e_ *= 1.0 - berro
	_bs("MTH_O", o_ * (0.4 + 0.6 * minf(ab, 1.0)))
	_bs("MTH_U", o_ * 0.35 * (1.0 - minf(ab, 1.0)))
	_bs("MTH_E", e_ * (1.0 - grito))
	_bs("MTH_A", lerpf(clampf(fala - o_ - e_, 0.0, 1.0) + grito * 0.3, 1.75, berro))
	_bs("MTH_Angry", clampf(n[10], 0.0, 1.0) * (0.9 if n[7] <= 0.2 else 0.3))
	_bs("MTH_I", clampf(n[10], 0.0, 1.0) * 0.35)
	_bs("MTH_Fun", clampf(n[7] * 1.3, 0.0, 1.0) * (0.95 if ab < 0.3 else 0.35))
	_bs("MTH_Joy", clampf(n[7] - 0.55, 0.0, 1.0) * clampf(ab * 2.2, 0.0, 1.0) * 1.4)
	_bs("MTH_Down", clampf(-n[7] * 1.7, 0.0, 1.0) * (1.0 if ab < 0.3 else 0.5))
	_bs("MTH_Sorrow", clampf(-n[7] - 0.3, 0.0, 1.0) * clampf(ab * 2.4, 0.0, 1.0))
	_bs("HA_Fung1", clampf(presa, 0.0, 1.0))
	_formas()
	# o desenho vai além da malha: olho cresce, sobrancelha sobe e inclina, boca alarga
	var forca: float = clampf(maxf(susto, maxf(bravo, triste) * 0.6) + absf(n[7]) * 0.3, 0.0, 1.0)
	_se("m_olho", Vector4(olho_m.x * (1.0 + 0.06 * susto), olho_m.y * (1.0 + 0.36 * susto - 0.10 * bravo * (1.0 - susto)), olho_m.z + 0.10 * bravo - 0.08 * triste, olho_m.w), mats)
	_se("m_boca", Vector4(boca_m.x * (1.0 + 0.22 * forca), boca_m.y, boca_m.z, 0.0), mats)
	_se3("m_torta", f.torta, mats)
	if fios.size() > 0:
		_se("sobe", sobra_m + Vector3(0.7 * br_s + 0.3 * tr_s, 0.0065 * clampf(n[3], -0.8, 1.0) - 0.0030 * bravo + 0.003 * susto, 0.24 * br_s - 0.26 * tr_s), [fios[-1]])
	_se("blush", float(n[11]), [pele_r])
	# lágrima, sangue, pavor, corado e força: o cinema manda no material antigo e o rosto novo acompanha
	for q in [["tears", f.face_mat, "tears"], ["blood", f.face_mat, "blood"], ["esforco", f.face_mat, "esforco"], ["pavor", f.body_mat, "pavor"], ["corado", f.body_mat, "corado"]]:
		var v = q[1].get_shader_parameter(q[2])
		if v != null:
			_se(q[0], float(v), [pele_r])
	_se("cortes", float(f.cortes), [pele_r])
	_se("tam", f.iris_k * lerpf(1.0, 0.66, susto) * f.agulha, olhos)
	_se("look", olhar, olhos)
	_se("vida", f.eye_life if f.agulha > 0.9 else 0.0, olhos)
