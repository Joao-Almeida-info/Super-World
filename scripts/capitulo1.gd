extends RefCounted
# Capítulo 1: Três moedas. Cada função devolve o roteiro de uma cena; a câmera e o tempo saem do cena.gd.
const Cena = preload("res://scripts/cena.gd")
const Palcos = preload("res://scripts/palcos.gd")
const E := -PI * 0.5       # de frente para a direita
const D := PI * 0.5        # de frente para a esquerda
const LAMPIAO := [Vector3(-0.25, -0.8, -0.55), Color(1.0, 0.86, 0.70), 0.46]
const PORAO := [Vector3(0.3, -0.7, -0.6), Color(0.84, 0.86, 1.0), 0.30]
const BETO := {"kid": 1, "alt": 140, "build": 0, "corpo": 2, "hair": 0, "hairc": 1, "face": 5, "eyes": 3, "cut": 0, "c1": 10, "c2": 7, "c3": 3, "skin": 3}
const ATENDENTE := {"corpo": 3, "build": 1, "height": 1, "hair": 9, "hairc": 1, "beard": 4, "face": 4, "eyes": 5, "mood": 4, "cut": 3, "c1": 7, "c2": 6, "skin": 2}
const CAIO := {"base": 1, "auto": 0, "sex": 0, "rosto": 0, "corpo": 0, "build": 3, "height": 2, "hair": 15, "hairc": 1, "beard": 3, "face": 2, "eyes": 5, "mood": 0, "cut": 4, "cima": 13, "est": 0, "baixo": 0, "pes": 2, "luva": 0, "c1": 1, "c2": 6, "c3": 6, "b1": 7, "b2": 7, "s1": 8, "skin": 3, "marks": 1}
const FREGUES := [
	{"corpo": 3, "build": 3, "height": 2, "hair": 7, "hairc": 11, "beard": 3, "face": 2, "eyes": 7, "cut": 2, "c1": 1, "c2": 6, "skin": 2},
	{"corpo": 1, "sex": 1, "build": 1, "hair": 3, "hairc": 4, "eyes": 8, "cut": 3, "c1": 4, "c2": 6, "skin": 4},
	{"corpo": 0, "build": 2, "hair": 18, "hairc": 1, "eyes": 4, "cut": 5, "c1": 2, "c2": 7, "skin": 3}]
const CLARO := Color(0.95, 0.80, 0.45)
const CAIO_MENINO := {"kid": 1, "alt": 148, "build": 0, "corpo": 1, "hair": 15, "hairc": 1, "beard": 0, "face": 2, "eyes": 5, "mood": 2, "cut": 0, "base": 1, "cima": 13, "baixo": 2, "pes": 3, "c1": 6, "c2": 6, "c3": 6, "b1": 30, "skin": 3, "marks": 0}
const CORES := {"b": ["Beto", Color(1.0, 0.78, 0.45)], "i": ["Ione", Color(0.80, 0.72, 1.0)], "t": ["Atendente", Color(0.78, 0.88, 0.70)], "n": ["Caio", Color(1.0, 0.55, 0.48)], "r": ["Brann", Color(0.72, 0.76, 0.84)]}


static func _g(main, d: Dictionary) -> Dictionary:
	return main.saga._look({"look": d, "ch": 0})


static func _base(main, extra: Dictionary) -> Dictionary:
	var nomes := CORES.duplicate()
	nomes["j"] = [main.creator.hero_name(), Color(1.0, 0.82, 0.36)]
	var d := {"nomes": nomes, "hora": 0.71}
	d.merge(extra, true)
	return Cena.faz(d)


# a faixa que ela enrola: fica no pulso e na palma da mão direita dele
static func _faixa(F) -> void:
	var a = F.A["j"]
	var at := BoneAttachment3D.new()
	at.bone_name = "hand_r"
	a.skeleton.add_child(at)
	for q in [[0.01, 0.040, 0.050], [0.045, 0.043, 0.050]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = q[1]
		c.bottom_radius = q[1]
		c.height = q[2]
		c.radial_segments = 14
		m.mesh = c
		m.scale = Vector3(1.0, 1.0, 0.72)
		m.material_override = F.main.Objetos._m(Color(0.93, 0.90, 0.84), false)
		m.position = Vector3(0, q[0], 0)
		at.add_child(m)


# barro vermelho, do pé até o joelho
static func _barro(F) -> void:
	var a = F.A["b"]
	for sd in ["l", "r"]:
		var at := BoneAttachment3D.new()
		at.bone_name = "calf_" + sd
		a.skeleton.add_child(at)
		var k := StandardMaterial3D.new()
		k.albedo_color = Color(0.40, 0.17, 0.10)
		k.roughness = 1.0
		k.metallic_specular = 0.0
		for q in 34:
			var m := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.017 + 0.007 * float((q * 7) % 4)
			s.height = s.radius * 1.5
			s.radial_segments = 8
			s.rings = 4
			m.mesh = s
			m.material_override = k
			var g := q * 2.4
			m.position = Vector3(cos(g) * 0.056, 0.03 + 0.40 * q / 34.0, sin(g) * 0.056)
			at.add_child(m)


# ------------------------------------------------------------------ 0. criança
static func _menor(joao: Dictionary) -> Dictionary:
	# o mesmo rosto, o mesmo cabelo, sem nada do que ele só foi ter depois
	var d := joao.duplicate()
	d.merge({"kid": 1, "alt": 118, "build": 0, "corpo": 2, "acess": 0, "acess2": 0, "acc": 0, "extra": 0 if int(joao.get("extra", 0)) in [8, 13] else int(joao.get("extra", 0)), "beard": 0, "luva": 0, "cinto": 0, "marks": 0, "cima": 13, "est": 0, "baixo": 2, "pes": 3, "c1": 28, "b1": 8, "mood": 4}, true)
	for k in ["t1", "t2", "t3", "t4", "t5", "e1", "e2", "e3"]:
		d.erase(k)
	return d


static func _noite(F, k: float, dur := 0.0) -> void:
	var r = F.layer.get_node_or_null("noite")
	if r == null:
		r = ColorRect.new()
		r.name = "noite"
		r.color = Color.BLACK
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		F.layer.add_child(r)
		F.layer.move_child(r, 0)
		r.modulate.a = 1.0 - k
	if dur <= 0.0:
		r.modulate.a = k
	else:
		F.create_tween().tween_property(r, "modulate:a", k, dur)


static func _dedos(F) -> void:
	Surra.dedos(F, "j", "n", Vector3.ZERO, 0.70)
	F.S.dobra = 0.16


static func _dia(F, hora: float) -> void:
	F.R["hora"] = hora
	F.aperto = 0.0
	F.S.dobra = 0.16


static func _quebrou(F) -> void:
	F.S.estalo = F.S.t
	F.S.dobra = 1.0
	F.main.ajustes.buzz(260)


# no chão do quintal, três dias seguidos. Um botão só, e ele não faz nada além de aguentar
static func infancia(main, joao: Dictionary) -> Dictionary:
	var mao := {"de": "", "cam": Vector3(0.62, 0.46, -0.98), "cam2": Vector3(0.58, 0.44, -0.86), "alvo": "", "fora": Vector3(0.25, 0.22, -0.20), "fov": 34.0, "foco": Vector3(0.28, 0.25, -0.2), "abre": 0.9}
	var rosto := {"de": "", "cam": Vector3(0.78, 0.40, 0.92), "cam2": Vector3(0.74, 0.38, 0.84), "alvo": "j", "fora": Vector3(0, 0.0, 0), "fov": 30.0, "abre": 1.1}
	var dele := {"de": "", "cam": Vector3(1.05, 0.22, 0.50), "cam2": Vector3(1.0, 0.22, 0.46), "alvo": "n", "fora": Vector3(0, -0.04, 0), "fov": 32.0, "abre": 0.9}
	var longe := {"de": "", "cam": Vector3(0.5, 0.95, -3.4), "cam2": Vector3(0.45, 0.85, -3.0), "alvo": "", "fora": Vector3(0.15, 0.42, 0), "fov": 36.0, "foco": "n", "abre": 0.4}
	return _base(main, {
		"palco": true, "sobe": 90.0, "monta": Palcos.faz("quintal"), "fundo": {"passaros": -16.0}, "hora": 0.36, "expo": 1.0, "mao_vel": 7.0, "tam": {"j": 0.66, "n": 0.82},
		"sol": [Vector3(-0.62, -0.62, 0.30), Color(1.0, 0.94, 0.84), 1.0],
		"gente": {"j": [_menor(joao), Vector3.ZERO, E, 0.4], "n": [_g(main, CAIO_MENINO), Vector3.ZERO, E, 1.3]},
		"passos": [
			["x", "x", "chama", _dedos], ["x", "x", "musica", "silencio"], ["x", "j", "cara", "frio", 99.0], ["x", "n", "cara", "raiva", 99.0], ["x", "j", "olha", ""], ["x", "n", "olha", ""],
			["w", 2.6, {"plano": longe}],
			["f", "n", "Chora.", {"plano": dele, "cara": "raiva", "dura": 1.8}],
			["w", 0.5, {"plano": mao}],
			["b", "segura", 2.6],
			["f", "n", "Chora que eu paro.", {"plano": dele, "cara": "indignado", "dura": 2.2}],
			["w", 1.8, {"plano": rosto}],
			["x", "x", "chama", _noite.bind(1.0, 0.35)], ["w", 0.9],
			# o segundo dia
			["x", "x", "chama", _dia.bind(0.52)], ["x", "x", "chama", _noite.bind(0.0, 0.35)],
			["f", "n", "Todo mundo chora. Eu chorei.", {"plano": dele, "cara": "raiva", "dura": 2.6}],
			["w", 0.4, {"plano": rosto}], ["x", "j", "cara", "seca", 3.0],
			["b", "segura", 3.8],
			["x", "n", "cara", "desespero", 3.0],
			["w", 1.6, {"plano": dele}],
			["x", "x", "chama", _noite.bind(1.0, 0.35)], ["w", 0.9],
			# o terceiro
			["x", "x", "chama", _dia.bind(0.70)], ["x", "x", "chama", _noite.bind(0.0, 0.35)], ["x", "n", "cara", "desespero", 9.0],
			["w", 1.1, {"plano": longe}],
			["f", "n", "Chora! Por favor, chora!", {"plano": dele, "cara": "desespero", "dura": 2.0}],
			["w", 0.3, {"plano": mao}],
			["b", "segura", 4.6],
			["x", "x", "chama", _quebrou], ["x", "x", "som", "osso", 0.8, 4.0], ["x", "x", "tranco", 0.8], ["x", "j", "cara", "aperta", 30.0], ["x", "n", "cara", "susto", 20.0],
			["w", 0.22], ["x", "x", "chama", _noite.bind(1.0, 0.0)], ["w", 1.6],
		]})


static func _pratos(F) -> void:
	for q in [Vector3(-0.12, 0.775, -0.1), Vector3(0.25, 0.775, -0.35), Vector3(0.55, 0.775, 0.18), Vector3(0.15, 0.775, 0.2)]:
		var o: Node3D = F.main.Objetos.make("prato")
		F.add_child(o)
		o.position = q


# na mesa, com todo mundo comendo. Ela vê a mão
static func jantar(main, joao: Dictionary) -> Dictionary:
	return _base(main, {
		"palco": true, "sobe": 90.0, "monta": Palcos.faz("casa"), "fundo": {"fire": -24.0}, "sol": LAMPIAO, "hora": 0.80, "tam": {"j": 0.66, "n": 0.82},
		"gente": {"j": [_menor(joao), Vector3(-0.78, 0, -0.1), E, 0.4], "n": [_g(main, CAIO_MENINO), Vector3(1.48, 0, -0.1), D, 1.3], "i": [main.Story.CH[0]["mlook"], Vector3(0.45, 0, -1.02), PI, 3.1]},
		"passos": [
			["x", "x", "chama", _pratos], ["x", "x", "musica", "silencio"], ["x", "j", "corpo", "Sitting_Idle_Loop", 0.8, 0.0], ["x", "n", "corpo", "Sitting_Idle_Loop", 0.9, 0.0], ["x", "n", "pega", "prato"], ["x", "n", "olha", "cn"], ["x", "n", "cabeca", Vector3(0.18, 0, 0)],
			["x", "j", "cara", "frio", 99.0], ["x", "i", "cara", "seca", 99.0], ["x", "n", "cara", "culpa", 99.0], ["x", "j", "mao", "r", Vector3(-0.62, 0.56, 0.10), 1.0, Vector3.ZERO, 0.1], ["x", "j", "olha", Vector3(0.3, 0.78, -0.1)], ["x", "i", "olha", "j"], ["x+", 0.6, "x", "som", "caneca", 1.0, -10.0], ["x+", 1.9, "x", "som", "caneca", 0.95, -12.0],
			["w", 3.0, {"plano": {"de": "", "cam": Vector3(0.35, 1.42, 3.5), "cam2": Vector3(0.35, 1.36, 3.1), "alvo": "", "fora": Vector3(0.35, 0.95, -0.4), "fov": 40.0, "foco": "j", "abre": 0.4}}],
			["x", "i", "vira", -2.3, 0.5], ["x", "i", "cabeca", Vector3(0.20, 0, 0)],
			["w", 1.6, {"plano": {"de": "jd", "cam": Vector3(0.10, 0.34, 0.62), "alvo": "jd", "fov": 30.0, "abre": 1.1}}],
			["f", "i", "Que mão é essa?", {"plano": {"de": "i", "cam": Vector3(-0.42, -0.12, 0.92), "alvo": "i", "fov": 27.0, "abre": 1.1}, "cara": "desconfia"}],
			["x", "x", "som", "caneca", 0.8, -14.0], ["x", "n", "olha", "j"], ["x", "n", "cabeca", Vector3(0.05, 0, 0)],
			["w", 1.5, {"plano": {"de": "j", "cam": Vector3(0.55, 0.02, 0.62), "alvo": "j", "fov": 27.0, "abre": 1.2}}],
			["f", "j", "Caí.", {"plano": {"de": "j", "cam": Vector3(0.52, 0.02, 0.58), "alvo": "j", "fov": 26.0, "abre": 1.2}, "dura": 1.6}],
			["x", "n", "cara", "entende", 3.0],
			["w", 3.4, {"plano": {"de": "n", "cam": Vector3(-0.62, 0.02, 0.60), "cam2": Vector3(-0.52, 0.02, 0.50), "alvo": "n", "fov": 27.0, "abre": 1.3}}],
			["w", 2.6, {"plano": {"de": "", "cam": Vector3(0.35, 1.36, 3.1), "cam2": Vector3(0.35, 1.44, 3.7), "alvo": "", "fora": Vector3(0.35, 0.95, -0.4), "fov": 40.0, "foco": "j", "abre": 0.4}}],
		]})


# ------------------------------------------------------------------ 1. o contrato
static func contrato(main, joao: Dictionary) -> Dictionary:
	return _base(main, {
		"palco": true, "sobe": 90.0, "monta": Palcos.faz("guilda"), "fundo": {"taverna": -12.0, "fire": -30.0}, "sol": LAMPIAO, "tam": {"b": 0.72},
		"gente": {"j": [joao, Vector3(-1.35, 0, -2.05), 0.0, 0.4], "t": [_g(main, ATENDENTE), Vector3(3.35, 0, -1.05), D, 1.1], "b": [_g(main, BETO), Vector3(1.95, 0, -1.05), E, 0.7],
			"u": [_g(main, FREGUES[0]), Vector3(-5.10, 0, -0.9), E, 0.2], "v": [_g(main, FREGUES[1]), Vector3(-3.10, 0, -0.9), D, 1.6], "w": [_g(main, FREGUES[2]), Vector3(-4.65, 0, 2.6), E, 2.2]},
		"passos": [
			["x", "u", "corpo", "Sitting_Idle_Loop", 0.9, 0.0], ["x", "v", "corpo", "Sitting_Idle_Loop", 1.0, 0.0], ["x", "w", "corpo", "Sitting_Idle_Loop", 0.8, 0.0],
			["x", "u", "olha", "v"], ["x", "v", "olha", "u"], ["x", "x", "chama", _barro], ["x", "j", "cara", "frio", 99.0], ["x", "b", "olha", "t"], ["x", "t", "olha", "b"], ["x", "b", "pega", "moedas3"], ["x", "t", "cara", "seca", 99.0], ["x", "b", "cara", "culpa", 99.0],
			["x+", 0.8, "x", "som", "moeda", 0.7, -14.0], ["x+", 1.9, "x", "som", "moeda", 0.6, -15.0], ["x+", 1.2, "u", "cara", "arco", 8.0], ["x+", 1.2, "x", "som", "risadinha", 0.75, -12.0],
			["x+", 3.6, "u", "cara", "neutro", 6.0],
			["w", 3.8, {"plano": {"de": "", "cam": Vector3(0.6, 1.75, 4.3), "cam2": Vector3(0.2, 1.62, 3.5), "alvo": "", "fora": Vector3(-0.2, 1.25, -1.4), "fov": 50.0, "foco": "j", "abre": 0.3}}],
			["w", 1.8, {"plano": {"de": "j", "cam": Vector3(0.55, 0.05, 0.85), "cam2": Vector3(0.50, 0.05, 0.78), "alvo": "j", "fora": Vector3(-0.12, 0.02, -0.4), "fov": 32.0, "abre": 0.8}}],
			["f", "t", "Menino, com isso não paga nem o papel.", {"plano": "dois", "corpo": "p/a_nega"}],
			["w", 1.3, {"plano": {"de": "cb", "cam": Vector3(-0.30, 0.22, 0.50), "alvo": "cb", "fora": Vector3(0, 0.02, 0), "fov": 26.0, "abre": 1.0}}],
			["f", "b", "É tudo que eu tenho.", {"plano": "perto", "cara": "medo"}],
			# de mesa em mesa: um ri, outro vira a cara
			["x", "b", "vira", D, 0.3], ["x", "b", "corpo", "Walk_Loop", 1.1, 0.25], ["x", "b", "vai", Vector3(-2.35, 0, -0.30), 2.6], ["x", "b", "olha", "v"],
			["x+", 2.5, "b", "corpo", "g/calm", 1.0, 0.3],
			["w", 2.7, {"plano": {"de": "", "cam": Vector3(-1.0, 1.35, 3.3), "cam2": Vector3(-2.2, 1.30, 2.9), "alvo": "b", "fora": Vector3(-0.35, 0.05, 0), "fov": 34.0, "abre": 0.6}}],
			["x", "u", "cabeca", Vector3(-0.18, 0, 0.05)], ["x", "u", "olha", "b"], ["x", "x", "som", "risadinha", 0.72, -4.0], ["x", "u", "cara", "arco", 9.0],
			["w", 1.9, {"plano": {"de": "u", "cam": Vector3(1.05, 0.02, 1.0), "alvo": "u", "fora": Vector3(0.05, -0.08, 0), "fov": 30.0, "abre": 1.0}}],
			["x", "u", "cabeca", Vector3.ZERO], ["x", "v", "olha", Vector3(-3.0, 1.1, 3.5)], ["x", "v", "cabeca", Vector3(0.14, 0.75, 0)], ["x", "v", "cara", "seca", 6.0], ["x", "b", "cabeca", Vector3(0.22, 0, 0)],
			["w", 1.8, {"plano": {"de": "b", "cam": Vector3(1.15, 0.30, 1.25), "alvo": "v", "fora": Vector3(0.18, -0.10, 0), "fov": 36.0, "abre": 0.7}}],
			# dois dedos
			["x", "b", "cabeca", Vector3.ZERO], ["x", "b", "olha", "j"], ["x", "b", "larga"], ["x", "b", "poe", Vector3(0.55, 0, -1.35), 1.15], ["x", "b", "corpo", "Walk_Loop", 1.0, 0.0], ["x", "b", "vai", Vector3(-0.66, 0, -2.02), 1.5], ["x+", 1.4, "b", "corpo", "g/calm", 1.0, 0.3],
			["x+", 1.4, "b", "vira", D, 0.3], ["x+", 1.6, "b", "mao", "l", "jd", 1.0, Vector3(0.035, -0.055, 0.02), 0.72], ["x+", 1.2, "j", "mao", "r", Vector3(-1.06, 0.80, -1.92), 1.0, Vector3.ZERO, 0.12],
			["w", 2.1, {"plano": {"de": "", "cam": Vector3(-0.7, 1.35, 1.2), "cam2": Vector3(-0.85, 1.20, 0.6), "alvo": "", "fora": Vector3(-1.0, 1.05, -2.0), "fov": 34.0, "foco": "b", "abre": 0.7}}],
			["w", 2.2, {"plano": {"de": "jd", "cam": Vector3(0.05, 0.08, 0.66), "cam2": Vector3(0.05, 0.06, 0.56), "alvo": "jd", "fora": Vector3(0.03, -0.03, 0), "fov": 25.0, "abre": 1.3}}],
			["x", "j", "olha", "jd"], ["x", "j", "cabeca", Vector3(0.24, -0.35, 0)], ["x", "j", "vira", E + 0.25, 0.9],
			["w", 2.4, {"plano": {"de": "j", "cam": Vector3(0.72, -0.10, 0.80), "alvo": "j", "fora": Vector3(0.02, -0.02, 0), "fov": 25.0, "abre": 1.3}}],
			["x", "j", "cabeca", Vector3(0.22, 0, 0)], ["x", "j", "olha", "b"],
			["f", "b", "Moço. Levaram o papai.", {"plano": {"de": "b", "cam": Vector3(-0.52, 0.12, 0.78), "cam2": Vector3(-0.47, 0.11, 0.70), "alvo": "b", "fora": Vector3(0, -0.03, 0), "fov": 26.0, "abre": 1.3}, "cara": "chora", "olha": "j"}],
			["f", "j", "Quantos?", {"plano": {"de": "j", "cam": Vector3(0.78, -0.12, 0.72), "alvo": "j", "fov": 24.0, "abre": 1.3}}],
			["x", "b", "mao", "l", null], ["x", "j", "mao", "r", null], ["x", "b", "mao", "l", Vector3(-0.92, 1.16, -1.84), 1.0, Vector3.ZERO, 4.0], ["x", "b", "cara", "medo", 6.0],
			["w", 1.9, {"plano": {"de": "b", "cam": Vector3(-0.50, 0.08, 1.0), "alvo": "b", "fora": Vector3(-0.08, -0.04, 0), "fov": 30.0, "abre": 0.9}}],
			["p", "Barro vermelho até o joelho. Ele foi atrás deles sozinho.", {"plano": {"de": "", "cam": Vector3(-0.80, 0.42, -0.60), "cam2": Vector3(-0.78, 0.38, -0.75), "alvo": "", "fora": Vector3(-0.68, 0.30, -2.02), "fov": 32.0, "foco": "b", "abre": 0.8}}],
			["x", "b", "mao", "l", null],
			["f", "j", "Foi na estrada de baixo.", {"plano": {"de": "j", "cam": Vector3(0.78, -0.12, 0.74), "alvo": "j", "fov": 25.0, "abre": 1.3}}],
			["f", "b", "Como você sabe?", {"plano": {"de": "j", "cam": Vector3(-0.38, 0.14, 0.62), "alvo": "b", "fov": 32.0, "abre": 0.9}, "cara": "entende"}],
			["f", "j", "Eu recebo adiantado.", {"plano": {"de": "j", "cam": Vector3(0.80, -0.12, 0.70), "cam2": Vector3(0.72, -0.11, 0.64), "alvo": "j", "fov": 23.0, "abre": 1.4}}],
			["x", "j", "pega", "moedas3"], ["x", "b", "poe", Vector3(-0.22, 0, -2.12), D], ["x", "b", "cara", "le", 6.0], ["x", "b", "olha", "cj"], ["x", "b", "mao", "r", "cj", 1.0, Vector3(0.05, 0.05, 0.03), 0.6],
			["x+", 0.3, "x", "som", "moeda_cai", 1.0, -4.0], ["x+", 1.25, "x", "som", "moeda_cai", 1.05, -4.0], ["x+", 2.2, "x", "som", "moeda_cai", 0.97, -4.0],
			["f", "b", "Uma. Duas. Três.", {"plano": {"de": "cj", "cam": Vector3(0.02, 0.26, 0.66), "cam2": Vector3(0.02, 0.24, 0.58), "alvo": "cj", "fora": Vector3(0.03, 0.02, 0), "fov": 30.0, "abre": 0.9}, "dura": 3.0}],
			["x", "b", "mao", "r", null], ["x", "b", "cabeca", Vector3.ZERO], ["x", "b", "olha", "j"],
			["w", 2.0, {"plano": {"de": "", "cam": Vector3(-1.6, 1.30, 2.9), "cam2": Vector3(-1.5, 1.28, 2.6), "alvo": "", "fora": Vector3(-1.1, 1.05, -1.9), "fov": 32.0, "foco": "j", "abre": 0.6}}],
			# assina
			["x", "j", "larga"], ["x", "j", "poe", Vector3(2.02, 0, -1.05), E], ["x", "j", "corpo", "p/a_assina", 0.9, 0.0], ["x", "j", "olha", Vector3(2.70, 1.12, -1.05)], ["x", "j", "cabeca", Vector3(0.22, 0, 0)], ["x", "b", "poe", Vector3(1.30, 0, -0.75), E], ["x", "b", "olha", "j"],
			["x", "u", "olha", "j"], ["x", "v", "olha", "j"], ["x", "v", "cabeca", Vector3.ZERO], ["x", "w", "olha", "j"],
			["w", 1.9, {"plano": {"de": "", "cam": Vector3(2.35, 1.62, 0.75), "cam2": Vector3(2.35, 1.58, 0.60), "alvo": "", "fora": Vector3(2.55, 1.14, -1.05), "fov": 30.0, "foco": "j", "abre": 0.7}}],
			["w", 1.7, {"plano": {"de": "", "cam": Vector3(-1.9, 1.35, 2.2), "alvo": "", "fora": Vector3(-4.1, 1.12, -0.9), "fov": 32.0, "foco": "u", "abre": 0.6}}],
			["x", "j", "corpo", "g/calm", 1.0, 0.4], ["x", "j", "olha", "t"], ["x", "j", "cabeca", Vector3.ZERO],
			["f", "t", "Você sabe quem compra gente nessa estrada, né?", {"plano": {"de": "t", "cam": Vector3(-1.05, 0.0, 0.85), "cam2": Vector3(-0.96, 0.0, 0.78), "alvo": "t", "fov": 26.0, "abre": 1.2}, "cara": "desconfia"}],
			["w", 1.5, {"plano": {"de": "j", "cam": Vector3(0.95, -0.02, 0.62), "alvo": "j", "fov": 23.0, "abre": 1.4}}],
			# arranca o cartaz
			["x", "j", "poe", Vector3(-1.75, 0, -2.25), 0.0], ["x", "j", "olha", Vector3(-1.75, 1.9, -3.0)], ["x", "j", "mao", "r", Vector3(-1.72, 1.80, -2.92), 1.0, Vector3.ZERO, 0.5], ["x+", 1.05, "x", "som", "rasga", 1.1, -2.0],
			["x+", 1.05, "j", "mao", "r", null], ["x+", 1.10, "j", "pega", "brann"],
			["w", 1.5, {"plano": {"de": "j", "cam": Vector3(0.45, 0.10, 0.95), "alvo": "j", "fora": Vector3(0, 0.02, -0.5), "fov": 32.0, "abre": 0.8}}],
			["x", "j", "poe", Vector3(-1.2, 0, -1.7), -2.6],
			["w", 2.4, {"plano": {"de": "cj", "cam": Vector3(0.38, 0.06, 0.95), "cam2": Vector3(0.34, 0.05, 0.84), "alvo": "cj", "fora": Vector3(0, 0.04, 0), "fov": 32.0, "foco": "cj", "abre": 0.8}}],
			["x", "j", "larga"], ["x", "x", "som", "pano", 1.2, -6.0], ["x", "j", "olha", ""], ["x", "j", "corpo", "Walk_Loop", 0.9, 0.3], ["x", "j", "vira", PI, 0.3], ["x", "j", "vai", Vector3(-0.6, 0, 3.0), 3.4], ["x", "b", "poe", Vector3(0.9, 0, -0.9), 2.4],
			["w", 2.6, {"plano": {"de": "", "cam": Vector3(0.5, 1.30, 4.3), "alvo": "j", "fora": Vector3(0.1, -0.12, 0), "fov": 36.0, "abre": 0.8}}],
		]})


# ------------------------------------------------------------------ 2. o reencontro
static func reencontro(main, joao: Dictionary) -> Dictionary:
	var S := Vector3(0.62, 0, 0)
	var p: Array = [
		["x", "j", "cara", "frio", 99.0], ["x", "j", "olha", "n"], ["x", "n", "olha", "j"], ["x", "n", "cara", "deboche", 99.0],
		["w", 1.6, {"plano": {"de": "n", "cam": Vector3(-0.66, 0.0, 0.52), "cam2": Vector3(-0.62, 0.0, 0.48), "alvo": "n", "fov": 26.0, "abre": 1.4}}],
		["f", "n", "Eu conheço essa cara. Dedinho? É você, Dedinho?", {"plano": {"de": "n", "cam": Vector3(-0.62, 0.0, 0.48), "cam2": Vector3(-0.58, 0.0, 0.45), "alvo": "n", "fov": 26.0, "abre": 1.4}}],
		["f", "n", "Todo dia eu dobrava os dedos dele para trás. Dois eu quebrei.", {"plano": {"de": "n", "cam": Vector3(-0.58, 0.0, 0.45), "cam2": Vector3(-0.54, 0.0, 0.42), "alvo": "n", "fov": 25.0, "abre": 1.4}, "cara": "esperanca"}],
		["f", "n", "E sabe o que ele fazia? Nada. O menino que não chorava.", {"plano": {"de": "n", "cam": Vector3(-0.54, 0.0, 0.42), "cam2": Vector3(-0.50, 0.0, 0.39), "alvo": "n", "fov": 24.0, "abre": 1.5}, "cara": "deboche"}],
		["f", "n", "Era por isso que eu volt-", {"plano": {"de": "n", "cam": Vector3(-0.50, 0.0, 0.39), "alvo": "n", "fov": 24.0, "abre": 1.5}, "dura": 1.1}],
		# corte seco para o olhar
		["x", "j", "cara", "anjo", 99.0], ["x", "j", "efeito", {"iris": 0.30, "vida": 0.0}], ["x", "j", "cabeca", Vector3(0.10, 0, 0)], ["x", "x", "som", "an_vacuo", 0.8, 0.0], ["x", "x", "musica", "silencio"],
		["w", 3.0, {"plano": {"de": "j", "cam": Vector3(0.52, -0.02, 0.24), "cam2": Vector3(0.45, -0.02, 0.21), "alvo": "j", "fora": Vector3(0, 0.0, 0), "fov": 25.0, "abre": 1.5, "mao": 0.0, "cor": 0.62}}],
		["f", "n", "Que foi? Ficou mudo também?", {"plano": "dois", "corpo": "p/a_abre", "cara": "deboche"}],
		# empurra
		["x", "n", "mao", "r", "j", 1.0, Vector3(0.10, -0.32, 0.02), 0.05], ["x+", 0.40, "j", "cabeca", Vector3(-0.12, 0, 0)], ["x+", 0.38, "x", "som", "tapa", 0.7, -2.0], ["x+", 0.38, "x", "tranco", 0.6], ["x+", 0.40, "j", "vai", Vector3(-0.86, 0, 0), 0.22], ["x+", 0.9, "n", "mao", "r", null], ["x+", 0.8, "j", "cabeca", Vector3(0.10, 0, 0)],
		["w", 1.5, {"plano": {"de": "j", "cam": Vector3(0.70, 0.0, 2.5), "alvo": "j", "fora": Vector3(0.70, -0.12, 0), "fov": 33.0, "foco": "j", "abre": 0.8}}],
		# cospe, e ele não pisca
		["x", "n", "cabeca", Vector3(-0.22, 0, 0)], ["x+", 0.45, "n", "cabeca", Vector3(0.20, 0, 0)], ["x+", 0.48, "x", "som", "splat", 1.7, -3.0], ["x+", 0.48, "x", "chama", _cuspe],
		["w", 0.72, {"plano": {"de": "n", "cam": Vector3(-0.30, 0.02, 0.72), "alvo": "n", "fov": 26.0, "abre": 1.2}}],
		["w", 2.6, {"plano": {"de": "j", "cam": Vector3(0.45, -0.02, 0.21), "cam2": Vector3(0.40, -0.02, 0.19), "alvo": "j", "fov": 25.0, "abre": 1.5, "mao": 0.0, "cor": 0.62}}],
		# Beto se mete no meio
		["x", "b", "poe", Vector3(-2.7, 0, 1.1), E - 0.35], ["x", "b", "corpo", "Jog_Fwd_Loop", 1.1, 0.0], ["x", "b", "vai", Vector3(-0.12, 0, 0.16), 1.15], ["x", "b", "olha", "n"], ["x", "b", "cara", "raiva", 99.0], ["x+", 1.1, "b", "vira", E, 0.2], ["x+", 1.12, "b", "corpo", "p/a_abre", 0.6, 0.2],
		["w", 1.3, {"plano": {"de": "j", "cam": Vector3(0.40, -0.45, 3.4), "alvo": "j", "fora": Vector3(0.55, -0.55, 0), "fov": 40.0, "foco": "b", "abre": 0.6}}],
		["f", "b", "Larga ele!", {"plano": {"de": "b", "cam": Vector3(0.52, 0.10, 0.80), "alvo": "b", "fov": 28.0, "abre": 1.1}, "cara": "raiva"}],
		["f", "n", "Olha só. Esse aqui tem dedo também.", {"plano": {"de": "n", "cam": Vector3(-0.72, -0.30, 0.52), "alvo": "n", "fov": 27.0, "abre": 1.2}, "cara": "deboche"}],
		["x", "b", "corpo", "g/calm", 1.0, 0.3], ["x", "n", "corpo", "p/a_inclina", 0.6, 0.4], ["x", "b", "mao", "r", Vector3(0.20, 1.06, 0.26), 1.0, Vector3.ZERO, 0.05], ["x", "n", "mao", "l", "bd", 1.0, Vector3(0.07, 0.05, 0.03), 0.75], ["x", "n", "cabeca", Vector3(0.28, 0, 0)], ["x", "n", "olha", "bd"], ["x+", 0.7, "b", "cara", "medo", 7.0],
		["w", 1.9, {"plano": {"de": "bd", "cam": Vector3(-0.06, 0.12, 0.70), "cam2": Vector3(-0.05, 0.10, 0.60), "alvo": "bd", "fov": 27.0, "abre": 1.1}}],
		["x", "b", "cara", "dor", 6.0], ["x", "b", "mao", "r", Vector3(0.16, 1.12, 0.24), 1.0, Vector3.ZERO, 0.0], ["x", "b", "cabeca", Vector3(-0.18, 0, 0.12)],
		["f", "b", "Ai! Ai, ai, para!", {"plano": {"de": "b", "cam": Vector3(0.34, 0.05, 0.72), "alvo": "b", "fov": 26.0, "abre": 1.2}, "cara": "desespero"}],
	]
	p.append_array(_surra())
	return _base(main, {"pisa": true, "fundo": {"passaros": -18.0}, "afasta": 38.0, "teima": _teima, "mao_vel": 7.0, "limpa": 16.0, "hora": 0.48, "expo": 1.0, "tam": {"b": 0.72, "n": 1.06},
		"gente": {"j": [joao, Vector3(-0.62, 0, 0), E, 0.4], "n": [_g(main, CAIO), S, D, 1.3], "b": [_g(main, BETO), Vector3(-4.2, 0, 2.6), E, 0.7]}, "passos": p})


# o pau caído no mato, onde a mão dele vai achar
static func _pau_chao(F, onde: Vector3) -> void:
	var v = F.get_node_or_null("pau_chao")
	if v:
		v.name = "x"
		v.queue_free()
	if onde == Vector3.INF:
		return
	var o: Node3D = F.main.Objetos.make("pau")
	o.name = "pau_chao"
	F.add_child(o)
	o.position = onde
	var g: Vector3 = o.global_position
	o.global_position.y = F.main.world.ground(g.x, g.z) + 0.05
	o.rotation = Vector3(PI * 0.5, 0.5, 0)


# pau na mão: preso ao osso, para acompanhar o golpe inteiro
static func _pau(F, k: String, tipo: String) -> void:
	var a = F.A[k]
	var velho = a.skeleton.get_node_or_null("pau")
	if velho:
		velho.name = "pau_velho"
		velho.queue_free()
	if tipo == "":
		return
	var at := BoneAttachment3D.new()
	at.name = "pau"
	at.bone_name = "hand_r"
	a.skeleton.add_child(at)
	var o: Node3D = F.main.Objetos.make(tipo)
	at.add_child(o)
	# atravessado na palma, saindo pelo lado do polegar
	o.position = Vector3(0.0, 0.085, 0.030)
	o.rotation = Vector3(PI * 0.5, 0, 0)


# a surra: um botão só. Quem aperta decide quando; quem para é a pessoa que joga
static func _surra() -> Array:
	const R := Color(0.42, 0.015, 0.03)
	var p: Array = [
		# o olho: o botão aparece sozinho na tela
		["x", "j", "encara", 9.0], ["x", "j", "efeito", {"iris": 0.23, "vida": 0.0, "pavor": 0.7}], ["x+", 0.2, "x", "som", "coracao", 0.8, 2.0], ["x+", 1.1, "x", "som", "coracao", 0.8, 4.0],
		["w", 1.6, {"plano": {"de": "j", "cam": Vector3(0.40, 0.0, 0.18), "cam2": Vector3(0.30, 0.01, 0.13), "alvo": "j", "fora": Vector3(0, -0.03, 0), "fov": 23.0, "abre": 1.6, "mao": 0.0, "cor": 0.45}}],
		["b"],
		# ---- 1. a barriga: o punho entra, o homem dobra em volta dele, sai do chão, e só depois o corpo entende (surra.gd)
		["x", "j", "cara", "raiva", 99.0], ["x", "j", "aura", R, 1.4], ["x", "b", "mao", "r", null], ["x", "b", "poe", Vector3(-1.6, 0, 1.3), E], ["x", "b", "corpo", "p/block", 0.7, 0.0], ["x", "b", "cara", "medo", 99.0], ["x", "b", "olha", "j"], ["x", "b", "cabeca", Vector3.ZERO],
		["x", "n", "olha", ""], ["x", "n", "cabeca", Vector3.ZERO], ["x", "j", "olha", ""], ["x", "j", "cabeca", Vector3.ZERO],
		["x", "x", "chama", _em_pe], ["x+", 0.24, "x", "som", "whoosh", 0.7, 0.0],
		["x+", 0.42, "n", "cara", "urro", 99.0], ["x+", 0.42, "n", "efeito", {"iris": 0.25, "vida": 0.0}], ["x+", 0.42, "x", "som", "heavy", 0.62, 4.0], ["x+", 0.42, "x", "som", "an_impacto", 0.6, 0.0], ["x+", 0.42, "x", "clarao", 0.8], ["x+", 0.42, "x", "tinta"], ["x+", 0.42, "x", "tranco", 1.6], ["x+", 0.40, "n", "afunda", 0.17, 0.08, Vector3.RIGHT], ["x+", 0.47, "x", "trava", 0.30],
		["w", 0.95, {"plano": {"de": "", "cam": Vector3(-0.15, 0.95, 2.75), "cam2": Vector3(-0.05, 0.98, 2.5), "alvo": "", "fora": Vector3(0.28, 1.05, 0), "fov": 42.0, "foco": "n", "abre": 0.4, "torta": 0.04}}],
		# de perto: o punho enterrado até o pulso, as duas mãos dele agarrando o braço
		["w", 1.0, {"plano": {"de": "nb", "cam": Vector3(-0.30, 0.02, 1.05), "cam2": Vector3(-0.26, 0.01, 0.92), "alvo": "nb", "fora": Vector3(-0.16, -0.06, 0), "fov": 34.0, "foco": "nb", "abre": 0.7, "torta": -0.05, "cor": 0.6}}],
		["x+", 0.95, "n", "afunda", 0.0, 0.35, Vector3.RIGHT], ["x+", 1.62, "x", "som", "corpo", 1.0, -3.0], ["x+", 1.62, "x", "tranco", 0.5], ["x+", 1.7, "n", "cara", "aperta", 7.0], ["x", "j", "cara", "anjo", 4.0],
		# solta: os joelhos batem no chão
		["w", 2.9, {"plano": {"de": "", "cam": Vector3(1.05, 0.62, 2.55), "cam2": Vector3(0.85, 0.66, 2.45), "alvo": "", "fora": Vector3(0.18, 0.92, 0), "fov": 44.0, "foco": "n", "abre": 0.4}}],
		["b"],
		# ---- 2. o joelho: as duas mãos na nuca, e o rosto desce para encontrar
		["x", "x", "chama", func(F): F.S.hj = F.S.t + 0.46], ["x", "j", "cara", "raiva", 9.0], ["x+", 0.30, "x", "som", "whoosh", 0.8, 0.0],
		["x+", 0.46, "x", "som", "hit2", 0.75, 3.0], ["x+", 0.46, "x", "som", "osso", 1.0, -6.0], ["x+", 0.46, "x", "tranco", 1.3], ["x+", 0.46, "x", "clarao", 0.4], ["x+", 0.50, "x", "trava", 0.14], ["x+", 0.46, "n", "pele", "blood", 0.0, 0.4, 0.3], ["x+", 0.46, "n", "cara", "dor", 20.0], ["x+", 0.95, "x", "som", "corpo", 0.95, 0.0], ["x+", 0.95, "x", "tranco", 0.6], ["x+", 1.4, "j", "cara", "anjo", 4.0],
		["w", 2.7, {"plano": {"de": "", "cam": Vector3(0.45, 0.72, 3.05), "cam2": Vector3(0.75, 0.70, 3.05), "alvo": "", "fora": Vector3(0.55, 0.80, 0), "fov": 46.0, "foco": "n", "abre": 0.35}}],
		["x", "x", "chama", _solta_dois], ["x", "j", "poe", Vector3(-0.02, 0, 0), E], ["x", "j", "corpo", "g/calm", 0.6, 0.0], ["x", "n", "poe", Vector3(2.0, 0, -0.1), D], ["x", "n", "corpo", "p/caido", 1.0, 0.0],
		# ---- 3. o pau: ele tateia o chão, acha, e quebra em quem não pisca
		["x", "n", "olha", "nd"], ["x", "n", "cara", "medo", 9.0], ["x", "n", "efeito", {}], ["x", "x", "chama", _pau_chao.bind(Vector3(2.22, 0.05, -0.62))], ["x+", 0.35, "n", "mao", "r", Vector3(2.20, 0.09, -0.58), 1.0, Vector3.ZERO, 0.8], ["x+", 0.95, "x", "chama", func(F): _pau(F, "n", "pau"); _pau_chao(F, Vector3.INF)], ["x+", 0.95, "x", "som", "pau", 1.0, -4.0],
		["w", 1.3, {"plano": {"de": "", "cam": Vector3(2.55, 0.40, -1.75), "cam2": Vector3(2.48, 0.36, -1.55), "alvo": "", "fora": Vector3(2.14, 0.16, -0.50), "fov": 40.0, "foco": Vector3(2.2, 0.1, -0.6), "abre": 0.8}}],
		["x", "n", "mao", "r", null], ["x", "n", "olha", ""], ["x", "n", "cabeca", Vector3.ZERO], ["x", "j", "olha", ""], ["x", "j", "cabeca", Vector3.ZERO], ["x", "x", "chama", _paulada], ["x", "j", "encara", 7.0], ["x", "n", "cara", "urro", 99.0], ["x", "j", "cara", "anjo", 99.0], ["x", "j", "aura", R, 0.0], ["x+", 0.42, "x", "som", "pisada", 1.0, -6.0], ["x+", 0.68, "x", "som", "whoosh", 0.75, 2.0],
		["w", 0.86, {"plano": {"de": "", "cam": Vector3(0.62, 1.22, 3.25), "cam2": Vector3(0.52, 1.24, 3.0), "alvo": "", "fora": Vector3(0.52, 1.18, 0), "fov": 42.0, "foco": "j", "abre": 0.4}}],
		["x", "x", "farpas", Vector3(0.0, 1.45, -0.18), Vector3(-1, 0.2, -0.3)], ["x", "x", "som", "pau_quebra", 1.0, 1.0], ["x", "x", "som", "block", 0.9, -2.0], ["x", "x", "tranco", 1.2], ["x", "x", "clarao", 0.4], ["x", "x", "trava", 0.14],
		["w", 0.55],
		["w", 1.9, {"plano": {"de": "j", "cam": Vector3(0.46, -0.02, 0.24), "cam2": Vector3(0.42, -0.02, 0.21), "alvo": "j", "fov": 26.0, "abre": 1.5, "mao": 0.0, "cor": 0.6}}],
		["x+", 0.55, "n", "cara", "desespero", 8.0],
		["w", 1.9, {"plano": {"de": "", "cam": Vector3(0.05, 1.42, 1.95), "cam2": Vector3(0.20, 1.42, 2.05), "alvo": "", "fora": Vector3(1.12, 1.30, 0), "fov": 42.0, "foco": "n", "abre": 0.6}}],
		# ---- 4. a fuga: corre, tropeça; ele se abaixa, pega o que sobrou e vem andando
		["x", "x", "chama", _solta_dois], ["x", "x", "chama", func(F): _toco(F, Vector3(0.52, 0.03, 0.10))], ["x", "j", "poe", Vector3(-0.02, 0, 0), E], ["x", "j", "corpo", "g/calm", 0.6, 0.0],
		["x", "n", "poe", Vector3(1.1, 0, 0), E], ["x", "n", "corpo", "Jog_Fwd_Loop", 1.25, 0.0], ["x", "n", "vai", Vector3(3.9, 0, 0.1), 1.25], ["x", "n", "olha", ""], ["x+", 1.12, "x", "chama", func(F): Surra.cai(F, "n", Vector3(3.55, 0, 0.09))], ["x+", 1.52, "x", "som", "corpo", 1.05, -4.0],
		["x+", 0.6, "j", "corpo", "p/pega", 0.9, 0.3], ["x+", 1.5, "x", "chama", func(F): _pau(F, "j", "pau_meio"); _toco(F, Vector3.INF)], ["x+", 1.5, "x", "som", "pau", 1.1, -6.0], ["x+", 2.0, "j", "corpo", "g/calm", 0.6, 0.5],
		["w", 2.7, {"plano": {"de": "", "cam": Vector3(-1.3, 1.25, 2.5), "cam2": Vector3(-1.1, 1.20, 2.4), "alvo": "", "fora": Vector3(1.1, 0.95, 0), "fov": 44.0, "foco": "j", "abre": 0.3}}],
		["x", "j", "corpo", "Walk_Formal_Loop", 0.62, 0.4], ["x", "j", "vai", Vector3(4.15, 0, 0.05), 11.6], ["x", "j", "cara", "anjo", 99.0], ["x", "x", "chama", func(F): Surra.livra(F, "n"); F.S = null], ["x", "n", "poe", Vector3(4.5, 0, 0.1), D], ["x", "n", "corpo", "p/caido", 0.8, 0.0], ["x", "n", "olha", "j"], ["x", "n", "vai", Vector3(5.0, 0, 0.1), 3.6],
		["x+", 0.6, "x", "som", "pisada", 1.0, -4.0], ["x+", 1.7, "x", "som", "pisada", 0.95, -4.0], ["x+", 2.8, "x", "som", "pisada", 1.0, -3.0],
		# de trás do vilão: ele pequeno e longe, vindo
		["w", 3.0, {"plano": {"de": "n", "cam": Vector3(0.62, 0.25, 0.42), "cam2": Vector3(0.62, 0.18, 0.40), "alvo": "j", "fora": Vector3(0.5, -0.45, 0), "fov": 36.0, "foco": "j", "abre": 0.7}}],
		["x", "n", "cabeca", Vector3(-0.42, 0, 0)],
		["f", "n", "Espera. Espera! A gente era criança!", {"plano": {"de": "n", "cam": Vector3(-0.74, 0.04, 0.60), "alvo": "n", "fov": 30.0, "abre": 1.1}, "cara": "desespero"}],
		# só os pés
		["x", "x", "som", "pisada", 0.95, -1.0], ["x+", 0.95, "x", "som", "pisada", 0.9, -1.0],
		["w", 1.9, {"plano": {"de": "", "cam": Vector3(3.0, 0.16, 1.35), "cam2": Vector3(3.2, 0.16, 1.30), "alvo": "", "fora": Vector3(2.7, 0.30, 0.0), "fov": 40.0, "foco": Vector3(2.7, 0.2, 0.0), "abre": 0.7}}],
		["f", "n", "Fala alguma coisa! Fala!", {"plano": {"de": "n", "cam": Vector3(-0.62, 0.02, 0.52), "alvo": "n", "fov": 28.0, "abre": 1.2}, "cara": "chora"}],
		["w", 1.5, {"plano": {"de": "j", "cam": Vector3(0.66, -0.28, 0.42), "alvo": "j", "fov": 30.0, "abre": 1.0, "cor": 0.6}}],
		# chegou. ele vira para se arrastar
		["x", "x", "chama", func(F): _pau(F, "j", "")], ["x", "n", "olha", ""], ["x", "n", "cabeca", Vector3.ZERO], ["x", "x", "chama", func(F): Surra.ultima(F, "n", "j", CHAO); F.S.bate_chao = func(): F.main.fx.sound("pau", 1.15, -6.0)],
		["w", 0.9, {"plano": {"de": "", "cam": Vector3(4.5, 1.15, 3.0), "alvo": "", "fora": Vector3(4.6, 1.0, 0), "fov": 42.0, "foco": "j", "abre": 0.4}}],
		["b"],
		# ---- 5. o pau quebra nele
		["x", "x", "chama", func(F): F.S.desce_pau()], ["x", "j", "cara", "raiva", 99.0], ["x+", 0.35, "n", "cara", "medo", 9.0], ["x+", 0.64, "x", "som", "whoosh", 0.7, 2.0], ["w", 0.81],
		["x", "x", "farpas", Vector3(5.05, 0.85, 0.2), Vector3(1, 0.3, 0.3)], ["x", "x", "som", "pau_quebra", 0.92, 2.0], ["x", "x", "som", "heavy", 0.8, 3.0], ["x", "x", "tinta"], ["x", "x", "tranco", 1.5], ["x", "x", "trava", 0.22], ["x", "n", "cara", "urro", 9.0],
		["x+", 0.40, "x", "som", "corpo", 0.95, -1.0], ["x+", 0.40, "x", "tranco", 0.5], ["x+", 0.6, "n", "cara", "dor", 30.0], ["x+", 0.9, "j", "cara", "anjo", 99.0],
		["w", 1.75],
		# ---- 6. no chão: dois corpos no mesmo lugar (surra.gd). Ele passa a perna por cima e desce um joelho de cada vez
		["x", "x", "chama", _chao], ["x", "j", "olha", ""], ["x", "n", "olha", ""], ["x", "n", "cara", "medo", 5.0], ["x", "j", "cara", "anjo", 99.0], ["x", "j", "efeito", {"iris": 0.42, "vida": 0.0}],
		["x+", 0.60, "x", "som", "joelho", 1.0, -6.0], ["x+", 1.0, "x", "som", "joelho", 0.9, -2.0], ["x+", 1.02, "x", "tranco", 0.35], ["x+", 1.04, "n", "cara", "urro", 14.0], ["x+", 1.5, "n", "cara", "desespero", 6.0], ["x+", 1.25, "x", "som", "pano", 0.8, -3.0],
		["w", 2.1, {"plano": {"de": "", "cam": Vector3(4.15, 0.85, 3.15), "cam2": Vector3(4.35, 0.80, 2.95), "alvo": "", "fora": Vector3(5.2, 0.68, 0.1), "fov": 40.0, "foco": "j", "abre": 0.35}}],
	]
	# cada toque é um soco: os dois primeiros secos, os do meio com o corpo todo, os últimos já sem braço
	var golpes := [["r", 0.80], ["r", 0.92], ["r", 1.0], ["r", 1.12], ["r", 0.92], ["r", 0.72]]      # a esquerda não larga a camisa
	for q in golpes.size():
		var g: Array = golpes[q]
		var o := {}
		if q == 2:
			# por cima do ombro de quem apanha: quem bate, inteiro, contra o céu
			o = {"plano": {"de": "", "cam": Vector3(6.75, 0.62, -0.75), "cam2": Vector3(6.65, 0.62, -0.72), "alvo": "", "fora": Vector3(5.15, 0.78, 0.10), "fov": 38.0, "foco": "j", "abre": 0.5, "cor": 0.75}}
		elif q == 4:
			o = {"plano": {"de": "", "cam": Vector3(4.55, 0.62, 2.35), "cam2": Vector3(4.65, 0.60, 2.2), "alvo": "", "fora": Vector3(5.25, 0.62, 0.10), "fov": 40.0, "foco": "j", "abre": 0.5, "cor": 0.5}}
		p.append(["x", "x", "chama", _arma.bind(g[0], g[1])])
		p.append(["w", 0.46, o] if not o.is_empty() else ["w", 0.46])
		p.append(["b"])
		p.append(["x", "x", "chama", _solta])
		p.append(["w", [0.62, 0.70, 0.95, 1.25, 1.05, 1.30][q]])
	p.append_array([
		# o sétimo sobe, treme, e o quadro abre para o menino. O botão continua na tela, e ninguém avisa nada
		["x", "x", "chama", _arma.bind("r", 1.0)], ["x", "x", "som", "an_vacuo", 0.7, 0.0], ["x", "x", "chama", _menino],
		["w", 1.1, {"plano": {"de": "", "cam": Vector3(6.55, 0.55, 1.05), "cam2": Vector3(6.45, 0.56, 1.0), "alvo": "", "fora": Vector3(5.05, 0.86, 0.05), "fov": 36.0, "foco": "j", "abre": 0.7, "cor": 0.4}}],
		["x", "x", "chama", _treme.bind(1.0)], ["x+", 0.5, "x", "chama", _olha_menino],
		["w", 2.0, {"plano": {"de": "", "cam": Vector3(2.35, 0.55, 3.05), "cam2": Vector3(2.50, 0.53, 2.80), "alvo": "", "fora": Vector3(3.75, 0.55, 0.50), "fov": 44.0, "foco": "b", "abre": 0.8, "cor": 0.35}}],
		["b", "para"],
		# parou: o punho baixa sozinho
		["x", "x", "chama", _desiste], ["x", "j", "cara", "entende", 3.0], ["x", "j", "efeito", {"iris": 0.72}],
		["w", 1.9, {"plano": {"de": "", "cam": Vector3(6.40, 0.56, 0.98), "cam2": Vector3(6.25, 0.58, 0.92), "alvo": "", "fora": Vector3(5.05, 0.84, 0.05), "fov": 34.0, "foco": "j", "abre": 0.8, "cor": 0.55}}],
		["x+", 0.2, "x", "chama", func(F): F.S.solta_mao = F.S.t], ["x+", 0.6, "b", "olha", "j"], ["x", "b", "cara", "medo", 4.0],
		["f", "b", "Moço...", {"plano": {"de": "b", "cam": Vector3(0.62, 0.10, 0.72), "alvo": "b", "fora": Vector3(0, -0.06, 0), "fov": 32.0, "abre": 1.0, "cor": 0.6}, "dura": 2.2}],
		# quem chora é ele
		["x", "n", "cara", "chora", 3.0], ["x", "n", "pele", "tears", 0.0, 1.0, 1.2], ["x", "x", "chama", func(F): F.S.olha_para = Vector3.INF],
		["f", "n", "Por que você nunca chorou?", {"plano": {"de": "n", "cam": Vector3(-0.10, 0.62, 0.62), "cam2": Vector3(-0.08, 0.56, 0.56), "alvo": "n", "fov": 32.0, "abre": 1.0, "cor": 0.7}, "cara": "chora", "dura": 3.2}],
		["x", "j", "cara", "frio", 3.0], ["x", "j", "efeito", {}],
		["w", 1.5, {"plano": {"de": "j", "cam": Vector3(0.62, -0.30, 0.42), "alvo": "j", "fov": 30.0, "abre": 1.1, "cor": 0.7}}],
		["f", "j", "Você parava?", {"plano": {"de": "j", "cam": Vector3(0.62, -0.30, 0.42), "cam2": Vector3(0.58, -0.28, 0.40), "alvo": "j", "fov": 28.0, "abre": 1.2, "cor": 0.7}, "dura": 2.4}],
		["w", 1.4, {"plano": {"de": "n", "cam": Vector3(-0.08, 0.56, 0.56), "alvo": "n", "fov": 30.0, "abre": 1.1, "cor": 0.7}}],
		["f", "n", "Parava.", {"plano": {"de": "n", "cam": Vector3(-0.08, 0.54, 0.54), "cam2": Vector3(-0.06, 0.50, 0.50), "alvo": "n", "fov": 29.0, "abre": 1.2, "cor": 0.7}, "cara": "chora", "dura": 2.6}],
		# solta a gola, fica de pé e vai embora sem responder
		["x", "x", "chama", func(F): F.S.levanta = F.S.t], ["x+", 0.1, "x", "som", "pano", 0.8, -5.0], ["x+", 0.35, "n", "cara", "aperta", 4.0],
		["w", 1.9, {"plano": {"de": "", "cam": Vector3(4.2, 0.95, 3.1), "alvo": "", "fora": Vector3(5.1, 0.85, 0.1), "fov": 42.0, "foco": "j", "abre": 0.4, "cor": 0.7}}],
		["x", "x", "chama", _de_pe], ["x", "j", "mao", "l", Vector3(4.42, 1.26, 0.46), 1.0, Vector3.ZERO, 0.25], ["x", "j", "olha", "ju"], ["x", "j", "cabeca", Vector3(0.10, 0, 0)], ["x", "b", "cara", "culpa", 3.0], ["x", "b", "olha", "j"],
		["w", 2.0, {"plano": {"de": "ju", "cam": Vector3(-0.10, 0.10, 0.72), "alvo": "ju", "fora": Vector3(0.03, 0.05, 0), "fov": 34.0, "abre": 1.0}}],
		["w", 1.9, {"plano": {"de": "j", "cam": Vector3(-0.50, -0.08, 0.80), "cam2": Vector3(-0.52, -0.08, 0.88), "alvo": "j", "fov": 26.0, "abre": 1.2}}],
		["x", "j", "mao", "l", null], ["x", "j", "cabeca", Vector3.ZERO], ["x", "j", "olha", ""], ["x", "j", "corpo", "Walk_Formal_Loop", 0.8, 0.4], ["x", "j", "vai", Vector3(2.0, 0, 0.30), 4.2], ["x+", 2.2, "b", "corpo", "Walk_Loop", 0.8, 0.4], ["x+", 1.9, "b", "vira", D, 0.5], ["x+", 2.2, "b", "vai", Vector3(1.0, 0, 1.15), 2.6],
		["w", 4.2, {"plano": {"de": "", "cam": Vector3(3.6, 1.7, 4.9), "cam2": Vector3(3.5, 2.0, 5.8), "alvo": "", "fora": Vector3(3.6, 0.7, 0.3), "fov": 40.0, "foco": "j", "abre": 0.3}}],
	])
	return p


static func _em_pe(F) -> void:
	Surra.de_pe(F, "n", "j", Vector3(0.62, 0, 0))
	F.S.hb = 0.42


static func _paulada(F) -> void:
	_pau(F, "n", "")
	Surra.paulada(F, "n", "j", Vector3(-0.02, 0, 0))
	F.S.toco.name = "toco"
	F.S.toco.add_to_group("toco_surra")
	F.S.bate_chao = func(): F.main.fx.sound("pau", 0.95, -3.0)


# o pedaço que ficou no chão: um dos dois vai se abaixar para pegar
static func _toco(F, onde: Vector3) -> void:
	for n in F.get_tree().get_nodes_in_group("toco_surra"):
		n.visible = onde != Vector3.INF
		if n.visible:
			n.position = onde - n.get_parent().position


static func _solta_dois(F) -> void:
	Surra.livra(F, "n")
	Surra.livra(F, "j")
	F.S = null


const CHAO := Vector3(5.05, 0, 0.10)
const Surra := preload("res://scripts/surra.gd")
static func _chao(F) -> void:
	Surra.prende(F, "n", "j", CHAO)
	F.S.montou = 0.0
	F.S.bateu = _contato.bind(F)
	F.S.caiu = _nuca.bind(F)


static func _arma(F, mao: String, forca: float) -> void:
	F.S.arma_soco(mao, forca)
	F.main.fx.sound("pano", 1.1, -14.0)
	F.st["n"]["quer"] = F.CARA["medo" if F.S.n_socos < 3 else "dor"]
	F.st["j"]["quer"] = F.CARA["raiva"]


static func _solta(F) -> void:
	F.S.solta()
	F.main.fx.sound("whoosh", 0.85, -4.0 - 2.0 * F.S.n_socos)


# o instante do contato. (força, qual) vêm da coreografia
static func _contato(forca: float, n: int, F) -> void:
	# o mundo vai ficando surdo
	var some: float = -2.6 * (n - 1)
	F.main.fx.sound(["hit", "hit2", "heavy"][n % 3], 0.92 - n * 0.04, 3.0 + some)
	F.tranco = 0.75 * forca
	F.trava = 0.035 + 0.02 * forca
	F.st["n"]["quer"] = F.CARA["aperta" if n < 5 else "dor"]
	F.st["n"]["vel"] = 30.0
	F.st["j"]["quer"] = F.CARA["forca"]
	F.pele.append(["n", "blood", clampf((n - 1) / 6.0, 0.0, 1.0) * 0.8, clampf(n / 6.0, 0.0, 1.0) * 0.8, F.t, 0.2])
	_respingo(F, 5 + n)


static func _nuca(forca: float, F) -> void:
	F.main.fx.sound("corpo", 1.15, -9.0 - 1.5 * F.S.n_socos)
	var p: Vector3 = F.A["n"].bone_at("Head")
	F.main.fx.dust(p - Vector3(0, 0.08, 0), 4, 0.25 * forca)


# saliva que sai para o lado do golpe e cai
static func _respingo(F, n: int) -> void:
	var lado := -1.0 if F.S.socos[F.S.n_socos - 1][2] == "r" else 1.0
	for i in n:
		var m := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = randf_range(0.003, 0.007)
		e.height = e.radius * 3.0
		e.radial_segments = 6
		e.rings = 3
		m.mesh = e
		var k := StandardMaterial3D.new()
		k.albedo_color = Color(0.94, 0.96, 1.0)
		k.roughness = 0.1
		m.material_override = k
		F.add_child(m)
		m.global_position = F.A["n"].bone_at("Head") + F.global_transform.basis * Vector3(0.0, 0.10, 0.05 * lado)
		F.bits.append([m, F.global_transform.basis * Vector3(randf_range(-0.2, 0.7), randf_range(0.7, 1.9), lado * randf_range(0.5, 1.8)), Vector3(randf(), randf(), 0) * 6.0, 0])


static func _menino(F) -> void:
	F.S.crianca("b", Vector3(2.75, 0, 0.95), PI * 0.5 + 0.35)
	F.st["b"]["quer"] = F.CARA["aperta"]
	F.pele.append(["b", "tears", 0.0, 0.8, F.t, 0.4])


static func _treme(F, k: float) -> void:
	F.S.treme = k


static func _olha_menino(F) -> void:
	F.S.olha_para = Vector3(2.75, 0.45, 0.95) - CHAO


static func _desiste(F) -> void:
	F.S.desiste()


static func _de_pe(F) -> void:
	Surra.livra(F, "j")
	Surra.livra(F, "b")
	var j = F.A["j"]
	j.position = Vector3(4.80, 0, 0.10)
	j.rotation.y = D - 0.35
	j.play("g/calm", 0.5, true, 0.0)
	var b = F.A["b"]
	b.rotation.y = E - 0.2
	b.play("g/calm", 0.5, true, 0.0)


# quem insiste no botão: o punho treme mais e não desce; o menino se encolhe mais
static func _teima(F, n: int) -> void:
	F.main.fx.sound("coracao", 0.8, minf(6.0, -2.0 + n))
	F.tranco = 0.25
	F.S.treme = minf(1.0 + 0.45 * n, 3.4)
	F.S.susto_m = 1.0


# o cuspe: uma gota só, que escorre devagar pelo rosto
static func _cuspe(F) -> void:
	var a = F.A["j"]
	var at := BoneAttachment3D.new()
	at.bone_name = "Head"
	a.skeleton.add_child(at)
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.008
	s.height = 0.022
	m.mesh = s
	var k := StandardMaterial3D.new()
	k.albedo_color = Color(0.93, 0.96, 1.0, 0.85)
	k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	k.roughness = 0.1
	m.material_override = k
	at.add_child(m)
	# na bochecha do lado da câmera
	m.global_position = a.bone_at("Head") + F.global_transform.basis * (Vector3(0.088, 0.055, 0.050) * a.model.scale.y)
	var tw: Tween = m.create_tween()
	tw.tween_property(m, "global_position", m.global_position + Vector3(0, -0.035, 0), 2.6)


# ------------------------------------------------------------------ 3. a faixa
static func faixa(main, joao: Dictionary) -> Dictionary:
	return _base(main, {
		"palco": true, "sobe": 90.0, "monta": Palcos.faz("casa"), "fundo": {"fire": -24.0}, "sol": LAMPIAO, "hora": 0.72,
		"gente": {"j": [joao, Vector3(-1.25, 0, 0.75), E, 0.4], "i": [main.Story.CH[0]["mlook"], Vector3(1.9, 0, -1.2), 0.0, 3.1]},
		"passos": [
			["x", "j", "cara", "frio", 99.0], ["x", "i", "cara", "seca", 99.0], ["x", "j", "olha", "i"], ["x", "x", "som", "ferve", 0.8, -16.0],
			["x+", 1.6, "i", "vira", 2.0, 0.6], ["x+", 1.5, "i", "olha", "jd"],
			["w", 3.0, {"plano": {"de": "", "cam": Vector3(-0.2, 1.65, 4.3), "cam2": Vector3(0.0, 1.55, 3.9), "alvo": "", "fora": Vector3(0.2, 1.12, -0.3), "fov": 42.0, "foco": "i", "abre": 0.4}}],
			["w", 1.4, {"plano": {"de": "jd", "cam": Vector3(0.30, 0.10, 0.70), "alvo": "jd", "fov": 25.0, "abre": 1.2}}],
			["f", "i", "Que mão é essa?", {"plano": "rosto", "cara": "desconfia"}],
			["f", "j", "Caí.", {"plano": "perto"}],
			["w", 1.2, {"plano": {"de": "i", "cam": Vector3(-0.62, 0.0, 0.72), "alvo": "i", "fov": 22.0, "abre": 1.4}}],
			# puxa a mão e começa a enfaixar
			["x", "i", "poe", Vector3(-0.18, 0, 0.75), D], ["x", "i", "olha", "jd"], ["x", "i", "cabeca", Vector3(0.24, 0, 0)], ["x", "i", "cara", "seca", 99.0], ["x", "j", "mao", "r", Vector3(-0.68, 1.02, 0.86), 1.0, Vector3.ZERO, 0.25], ["x", "i", "mao", "l", "jd", 1.0, Vector3(0.05, 0.015, 0.03), 0.4], ["x", "i", "mao", "r", "jd", 1.0, Vector3(0.04, 0.06, -0.05), 0.5],
			["x+", 0.5, "x", "chama", _faixa], ["x+", 0.5, "x", "som", "pano", 1.1, -4.0], ["x+", 1.5, "x", "som", "pano", 1.3, -7.0],
			["w", 2.2, {"plano": {"de": "jd", "cam": Vector3(0.05, 0.22, 0.66), "cam2": Vector3(0.03, 0.20, 0.58), "alvo": "jd", "fov": 30.0, "abre": 1.1}}],
			["f", "j", "Eu vi o Caio.", {"plano": "perto"}],
			# ela para de enrolar
			["x", "i", "mao", "r", "jd", 1.0, Vector3(0.03, 0.04, 0.0), 0.7], ["x", "i", "cara", "entende", 3.0],
			["w", 1.6, {"plano": {"de": "i", "cam": Vector3(-0.58, 0.0, 0.66), "alvo": "i", "fov": 22.0, "abre": 1.4}}],
			["f", "i", "Ele tá comendo?", {"plano": {"de": "i", "cam": Vector3(-0.70, 0.02, 0.78), "alvo": "i", "fov": 25.0, "abre": 1.3}, "cara": "medo", "olha": "j", "cabeca": Vector3(-0.02, 0, 0)}],
			["w", 2.0, {"plano": {"de": "j", "cam": Vector3(0.62, -0.05, 0.60), "alvo": "j", "fov": 24.0, "abre": 1.4}}],
			["x", "i", "cara", "seca", 4.0], ["x", "i", "olha", "jd"], ["x", "i", "cabeca", Vector3(0.24, 0, 0)],
			["f", "j", "O pai do Beto tá com o Brann.", {"plano": "dois"}],
			["x", "i", "mao", "r", "jd", 1.0, Vector3(0.02, 0.05, 0.02), 0.6],
			["f", "i", "Não. Esse serviço você não vai fazer.", {"plano": "perto", "olha": "j", "cabeca": Vector3(0.02, 0, 0)}],
			["f", "j", "Já assinei.", {"plano": "perto"}],
			["f", "i", "Então devolve o dinheiro do menino. O Elói entrou numa masmorra e não saiu. Só voltou a bota dele.", {"plano": "rosto", "cara": "raiva"}],
			["f", "i", "Da minha guilda foi um atrás do outro. Gente que comia aqui, nessa mesa. Eu não quero você lá.", {"plano": "perto", "cara": "medo"}],
			["f", "j", "O que ele foi fazer lá?", {"plano": "olho"}],
			["x", "i", "olha", "jd"], ["x", "i", "cabeca", Vector3(-0.04, 0, 0)], ["x", "i", "cara", "aperta", 7.0], ["x", "i", "mao", "r", "jd", 1.0, Vector3(0.05, 0.02, 0.08), 0.95], ["x+", 0.3, "x", "som", "pano", 0.8, 0.0], ["x+", 0.35, "x", "tranco", 0.25],
			["w", 1.5, {"plano": {"de": "jd", "cam": Vector3(0.04, 0.18, 0.52), "alvo": "jd", "fov": 28.0, "abre": 1.2}}],
			["f", "i", "Trabalhar.", {"plano": "olho", "cara": "seca", "dura": 1.9}],
			["x", "j", "olha", "jd"], ["x", "j", "cabeca", Vector3(0.24, 0, 0)],
			["w", 1.8, {"plano": {"de": "j", "cam": Vector3(0.68, -0.12, 0.60), "alvo": "j", "fov": 24.0, "abre": 1.4}}],
			["x", "i", "mao", "l", null], ["x", "i", "mao", "r", null], ["x", "j", "mao", "r", null], ["x", "j", "cabeca", Vector3.ZERO], ["x", "j", "olha", ""],
			["x", "j", "vira", 0.45, 0.5], ["x", "j", "corpo", "Walk_Loop", 0.8, 0.3], ["x", "j", "vai", Vector3(-2.45, 0, -1.30), 2.6],
			["f", "i", "Leva um casaco. Lá embaixo faz frio.", {"plano": {"de": "i", "cam": Vector3(0.62, 0.12, 1.05), "alvo": "j", "fora": Vector3(0.45, 0.02, 0.5), "fov": 38.0, "foco": "i", "abre": 0.8}, "olha": "j", "cabeca": Vector3.ZERO, "cara": "cansada"}],
			# as botas: ele passa por elas como passa todo dia
			["x", "j", "poe", Vector3(-1.55, 0, -1.72), D - 0.35], ["x", "j", "corpo", "Walk_Loop", 0.8, 0.0], ["x", "j", "vai", Vector3(-2.65, 0, -1.95), 2.2],
			["w", 2.1, {"plano": {"de": "", "cam": Vector3(-1.62, 0.34, -1.02), "cam2": Vector3(-1.66, 0.30, -1.16), "alvo": "", "fora": Vector3(-1.86, 0.19, -2.10), "fov": 40.0, "foco": Vector3(-1.86, 0.19, -2.10), "abre": 0.2}}],
			["x", "j", "some"], ["x", "x", "som", "porta_fecha", 0.9, -4.0],
			["w", 2.6, {"plano": {"de": "", "cam": Vector3(-1.60, 0.46, -1.05), "cam2": Vector3(-1.68, 0.40, -1.25), "alvo": "", "fora": Vector3(-1.86, 0.17, -2.12), "fov": 34.0, "foco": Vector3(-1.86, 0.17, -2.10), "abre": 0.2}}],
		]})


# ------------------------------------------------------------------ 4. a masmorra
static func masmorra(main, joao: Dictionary) -> Dictionary:
	var deitado := {"de": "r", "cam": Vector3(-0.62, 0.52, 0.86), "cam2": Vector3(-0.56, 0.48, 0.78), "alvo": "r", "fora": Vector3(-0.04, -0.03, 0), "fov": 30.0, "abre": 1.0}
	return _base(main, {
		"palco": true, "sobe": 90.0, "monta": Palcos.faz("masmorra"), "fundo": {"gruta": -8.0, "goteira": -10.0}, "eco": 1.0, "sol": PORAO, "hora": 0.02, "tam": {"r": 1.22},
		"gente": {"j": [joao, Vector3(-1.30, 0, 0.15), E, 0.4], "r": [main.Story.CH[0]["look"], Vector3(1.75, 0.66, -0.25), D, 1.3]},
		"passos": [
			["x", "x", "chama", _faixa], ["x", "j", "cara", "frio", 99.0], ["x", "r", "cara", "deboche", 99.0], ["x", "j", "olha", "r"], ["x", "r", "corpo", "p/deita", 0.6, 0.0], ["x", "r", "pega", "campainha"], ["x", "r", "olha", "cr"], ["x", "x", "musica", "silencio"],
			["x+", 0.9, "x", "som", "campainha", 1.0, -8.0], ["x+", 2.6, "x", "som", "campainha", 1.0, -8.0],
			["w", 2.2, {"plano": {"de": "cr", "cam": Vector3(-0.22, 0.24, 0.50), "cam2": Vector3(-0.20, 0.22, 0.46), "alvo": "cr", "fov": 28.0, "abre": 1.2}}],
			["w", 2.4, {"plano": {"de": "", "cam": Vector3(-0.2, 1.7, 4.5), "cam2": Vector3(-0.1, 1.6, 4.1), "alvo": "", "fora": Vector3(0.3, 1.05, -0.2), "fov": 42.0, "foco": "r", "abre": 0.4}}],
			["f", "r", "Ah. Visita. E eu aqui, desse jeito.", {"plano": deitado}],
			["p", "Deitado. Nem levantou a cabeça. Quer que eu veja que não tem medo."],
			["f", "j", "Pode ficar deitado. Eu não demoro.", {"plano": "rosto"}],
			["f", "r", "Que educado. E veio fazer o quê?", {"plano": deitado, "olha": "j"}],
			["f", "j", "Vender. Me falaram que você compra gente forte. Cinquenta por cabeça.", {"plano": "perto"}],
			["p", "Mentira. Se ele se acha tanto assim, vai me corrigir."],
			["f", "r", "Cinquenta? Que maldade. Semana passada saiu um por quatrocentas.", {"plano": deitado}],
			["f", "r", "Homem apegado. Quase levou a mão junto com isso aqui.", {"plano": {"de": "cr", "cam": Vector3(-0.24, 0.22, 0.48), "alvo": "cr", "fov": 28.0, "abre": 1.2}, "olha": "cr"}],
			["p", "Semana passada. É o pai do Beto. Já não está mais aqui."],
			["f", "j", "Quatrocentas, por um homem de vila? Só tem um que paga isso. Você vendeu pro Vorath.", {"plano": "rosto"}],
			["f", "r", "Olha só. Esse pensa.", {"plano": deitado, "olha": "j"}],
			["p", "Não negou."],
			["f", "r", "E essa mãozinha? Machucou? Tadinho. Ela apertou demais.", {"plano": {"de": "jd", "cam": Vector3(0.34, 0.12, 0.70), "alvo": "jd", "fov": 27.0, "abre": 1.1}}],
			["p", "“Ela”. Eu não falei quem enfaixou."],
			["f", "j", "Tem nove homens na sua porta e nenhum sabe lutar. Toda guilda te caça, e você dorme com a porta assim.", {"plano": "rosto"}],
			["f", "j", "Você não está se escondendo. Está esperando alguém.", {"plano": "perto"}],
			["f", "r", "Alguém. Que modesto.", {"plano": deitado}],
			["f", "j", "E você sabe quem me enfaixou.", {"plano": "perto"}],
			["w", 1.3, {"plano": {"de": "cr", "cam": Vector3(-0.22, 0.20, 0.44), "alvo": "cr", "fov": 27.0, "abre": 1.2}}],
			["f", "r", "Eu? Imagina. Eu ia lembrar de um rosto tão triste.", {"plano": deitado}],
			["p", "Mentiu. Foi a primeira vez que ele parou de mexer na campainha."],
			["f", "j", "Isso na sua mão é de um menino. Me dá.", {"plano": "olho", "cara": "anjo"}],
			# levanta, sem pressa: é o dobro do que parecia
			["x", "r", "larga"], ["x", "r", "poe", Vector3(0.62, 0, 0.45), D], ["x", "r", "corpo", "p/levanta", 0.55, 0.0], ["x", "r", "olha", "j"], ["x+", 1.6, "r", "corpo", "g/calm", 0.8, 0.5], ["x", "x", "som", "pedrao", 0.7, -3.0], ["x+", 0.9, "x", "tranco", 0.5],
			["w", 2.7, {"plano": {"de": "", "cam": Vector3(-1.75, 0.55, 2.6), "cam2": Vector3(-1.75, 0.60, 2.4), "alvo": "", "fora": Vector3(0.15, 1.30, 0.3), "fov": 44.0, "foco": "r", "abre": 0.4}}],
			["f", "r", "Vai ficar me olhando ou vem pegar? Eu tenho a noite toda. O pai do menino é que não tem.", {"plano": {"de": "j", "cam": Vector3(-0.45, -0.10, 0.62), "alvo": "r", "fora": Vector3(0, -0.05, 0), "fov": 34.0, "abre": 0.8}, "base": "g/calm"}],
			["w", 1.2, {"plano": {"de": "j", "cam": Vector3(0.52, -0.02, 0.30), "cam2": Vector3(0.44, -0.02, 0.26), "alvo": "j", "fov": 23.0, "abre": 1.5}}],
		]})


# ------------------------------------------------------------------ 5. a lista
static func lista(main, joao: Dictionary) -> Dictionary:
	return _base(main, {
		"palco": true, "sobe": 90.0, "monta": Palcos.faz("masmorra"), "fundo": {"gruta": -8.0, "goteira": -10.0}, "eco": 1.0, "sol": PORAO, "hora": 0.02, "tam": {"r": 1.22},
		"gente": {"j": [joao, Vector3(-0.95, 0, 0.35), E, 0.4], "r": [main.Story.CH[0]["look"], Vector3(1.05, 0, 1.05), D, 1.3]},
		"passos": [
			["x", "x", "chama", _faixa], ["x", "j", "cara", "frio", 99.0], ["x", "r", "cara", "cansada", 99.0], ["x", "j", "olha", "r"], ["x", "r", "congela", "p/carinho", 1.4], ["x", "r", "olha", "j"], ["x", "x", "musica", "silencio"],
			["w", 2.2, {"plano": {"de": "", "cam": Vector3(0.0, 1.6, 4.7), "cam2": Vector3(0.0, 1.5, 4.3), "alvo": "", "fora": Vector3(0.05, 1.0, 0.4), "fov": 40.0, "foco": "r", "abre": 0.4}}],
			["f", "j", "Você parou de lutar no meio.", {"plano": "rosto"}],
			["f", "r", "Parei.", {"plano": "perto", "cara": "seca"}],
			["f", "j", "Por quê?", {"plano": "perto"}],
			["f", "r", "Porque eu já vi o que eu queria. Senta. Eu quero te mostrar uma coisa.", {"plano": "rosto", "cara": "deboche"}],
			["x", "r", "poe", Vector3(0.95, 0, 0.75), D], ["x", "r", "corpo", "g/calm", 0.7, 0.0], ["x", "r", "pega", "lista"], ["x", "j", "olha", "cr"],
			["w", 1.8, {"plano": "dois", "quem": "r"}],
			["x", "r", "larga"], ["x", "j", "poe", Vector3(-0.95, 0, 0.35), PI], ["x", "j", "pega", "lista"], ["x", "x", "som", "pano", 1.4, -6.0],
			["w", 3.6, {"plano": {"de": "cj", "cam": Vector3(0.10, 0.03, 0.72), "cam2": Vector3(0.08, 0.02, 0.62), "alvo": "cj", "fora": Vector3(0, 0.02, 0), "fov": 27.0, "foco": "cj", "abre": 0.7}}],
			["x", "j", "poe", Vector3(-0.95, 0, 0.35), E],
			["x", "j", "cara", "entende", 5.0], ["x", "j", "efeito", {"iris": 0.72}],
			["w", 2.2, {"plano": "olho", "quem": "j"}],
			["f", "r", "Muita gente procurou esse menino. Eu achava que ele era maior.", {"plano": "rosto", "cara": "deboche"}],
			["x", "j", "larga"], ["x", "j", "cabeca", Vector3.ZERO], ["x", "j", "cara", "frio", 3.0], ["x", "j", "efeito", {}], ["x", "j", "olha", "r"],
			["f", "j", "A campainha.", {"plano": "perto"}],
			["x", "r", "pega", "campainha"],
			["w", 1.4, {"plano": {"de": "cr", "cam": Vector3(-0.24, 0.24, 0.48), "alvo": "cr", "fov": 28.0, "abre": 1.2}}],
			["x", "r", "larga"], ["x", "j", "pega", "campainha"], ["x", "j", "olha", "cj"], ["x", "x", "som", "campainha", 1.0, -6.0],
			["w", 1.8, {"plano": {"de": "cj", "cam": Vector3(0.26, 0.24, 0.46), "alvo": "cj", "fov": 28.0, "abre": 1.2}}],
		]})


# ------------------------------------------------------------------ 6. a volta
static func volta(main, joao: Dictionary) -> Dictionary:
	return _base(main, {
		"pisa": true, "monta": Palcos.faz("cerca"), "fundo": {"passaros": -20.0}, "limpa": 16.0, "hora": 0.685, "tam": {"b": 0.72},
		"gente": {"j": [joao, Vector3(-6.2, 0, 0.35), E, 0.4], "b": [_g(main, BETO), Vector3(2.45, 0, -0.62), PI - 0.4, 0.7]},
		"passos": [
			["x", "x", "chama", _faixa], ["x", "j", "cara", "frio", 99.0], ["x", "b", "alto", 0.40], ["x", "b", "corpo", "Sitting_Idle_Loop", 0.8, 0.0], ["x", "b", "cara", "culpa", 99.0], ["x", "b", "olha", ""], ["x", "b", "cabeca", Vector3(0.15, 0, 0)],
			["x", "j", "corpo", "Walk_Loop", 0.8, 0.0], ["x", "j", "vai", Vector3(-1.5, 0, 0.35), 7.6], ["x", "j", "olha", "b"],
			["w", 2.6, {"plano": {"de": "b", "cam": Vector3(-0.35, 0.10, 1.9), "cam2": Vector3(-0.30, 0.06, 1.7), "alvo": "b", "fora": Vector3(0, -0.16, 0), "fov": 30.0, "abre": 0.8}}],
			["x", "b", "olha", "j"], ["x", "b", "cabeca", Vector3(-0.05, 0, 0)], ["x", "b", "cara", "esperanca", 9.0],
			["w", 1.1, {"plano": "perto", "quem": "b"}],
			["x", "b", "alto", 0.0], ["x", "b", "poe", Vector3(2.3, 0, 0.30), D], ["x", "b", "corpo", "Jog_Fwd_Loop", 1.1, 0.0], ["x", "b", "vai", Vector3(0.55, 0, 0.35), 1.6], ["x+", 1.5, "b", "corpo", "Walk_Loop", 0.8, 0.5], ["x+", 1.6, "b", "vai", Vector3(-0.35, 0, 0.35), 1.7], ["x+", 3.2, "b", "corpo", "g/calm", 1.0, 0.4],
			["x+", 1.8, "b", "olha", Vector3(-7.5, 1.2, -0.6)], ["x+", 2.0, "b", "cara", "entende", 4.0],
			["w", 2.1, {"plano": {"de": "", "cam": Vector3(-0.3, 1.45, 5.2), "alvo": "", "fora": Vector3(-0.5, 1.0, 0.3), "fov": 42.0, "foco": "b", "abre": 0.4}}],
			["w", 1.7, {"plano": "perto", "quem": "b"}],
			["x+", 0.2, "j", "corpo", "g/calm", 1.0, 0.4],
			["f", "b", "Cadê o papai?", {"plano": "perto", "cara": "medo", "olha": "j"}],
			["x+", 1.2, "j", "pega", "campainha"],
			["w", 1.7, {"plano": {"de": "j", "cam": Vector3(0.85, -0.06, 0.66), "alvo": "j", "fov": 24.0, "abre": 1.4}}],
			["x", "b", "olha", "cj"], ["x", "j", "olha", "b"],
			["w", 1.8, {"plano": {"de": "cj", "cam": Vector3(0.10, 0.22, 0.66), "alvo": "cj", "fov": 30.0, "abre": 1.1}}],
			["x", "j", "larga"], ["x", "b", "pega", "campainha"], ["x", "b", "olha", "cb"], ["x", "b", "cabeca", Vector3(0.24, 0, 0)], ["x+", 1.0, "x", "som", "campainha", 1.0, -5.0],
			["w", 2.2, {"plano": {"de": "cb", "cam": Vector3(-0.16, 0.24, 0.46), "alvo": "cb", "fov": 30.0, "abre": 1.1}}],
			["x", "b", "cara", "chora", 3.0], ["x", "b", "pele", "tears", 0.0, 0.7, 1.4],
			["f", "b", "O papai tá vivo?", {"plano": "perto", "olha": "j", "cabeca": Vector3.ZERO}],
			["f", "j", "Tava, semana passada.", {"plano": "perto"}],
			# agarra a calça dele e chora; ele não sabe onde pôr os braços
			["x", "b", "larga"], ["x", "b", "vai", Vector3(-1.24, 0, 0.38), 0.55], ["x", "b", "corpo", "Walk_Loop", 1.3, 0.1], ["x+", 0.5, "b", "corpo", "g/calm", 1.0, 0.3], ["x+", 0.45, "b", "mao", "l", Vector3(-1.40, 0.86, 0.22), 1.0, Vector3.ZERO, 0.9], ["x+", 0.45, "b", "mao", "r", Vector3(-1.38, 0.86, 0.50), 1.0, Vector3.ZERO, 0.9], ["x+", 0.4, "b", "cabeca", Vector3(0.35, 0, 0)], ["x", "b", "cara", "urro", 5.0], ["x", "b", "pele", "tears", 0.7, 1.0, 0.5], ["x", "b", "olha", ""],
			["x+", 0.6, "j", "mao", "l", Vector3(-1.45, 1.05, -0.28), 1.0, Vector3.ZERO, 0.12], ["x+", 0.6, "j", "mao", "r", Vector3(-1.45, 1.05, 0.98), 1.0, Vector3.ZERO, 0.12], ["x+", 0.6, "j", "cabeca", Vector3(0.12, 0, 0)], ["x+", 0.6, "j", "cara", "entende", 4.0],
			["w", 3.4, {"plano": {"de": "j", "cam": Vector3(0.30, -0.25, 3.3), "cam2": Vector3(0.22, -0.28, 2.9), "alvo": "j", "fora": Vector3(0.10, -0.42, 0), "fov": 36.0, "foco": "j", "abre": 0.6}}],
			["w", 2.0, {"plano": {"de": "j", "cam": Vector3(0.70, 0.02, 0.62), "alvo": "j", "fora": Vector3(0, -0.02, 0), "fov": 26.0, "abre": 1.3}}],
			# as três moedas de volta: é a única coisa que ele sabe fazer
			["x", "j", "mao", "l", null], ["x", "j", "mao", "r", null], ["x", "b", "mao", "l", null], ["x", "b", "mao", "r", null], ["x", "b", "vai", Vector3(-0.50, 0, 0.38), 0.6], ["x", "b", "cabeca", Vector3.ZERO], ["x", "b", "cara", "chora", 5.0], ["x", "b", "olha", "cj"], ["x", "j", "pega", "moedas3"], ["x", "j", "cara", "frio", 3.0], ["x", "j", "cabeca", Vector3(0.14, 0, 0)],
			["w", 2.0, {"plano": {"de": "cj", "cam": Vector3(-0.06, 0.30, 0.56), "alvo": "cj", "fov": 30.0, "abre": 1.0}}],
			["x", "b", "mao", "r", "cj", 1.0, Vector3(0.09, 0.0, 0.02), 0.1], ["x+", 0.5, "x", "som", "moeda", 1.2, -8.0],
			["w", 1.3, {"plano": {"de": "j", "cam": Vector3(0.45, -0.35, 1.9), "alvo": "j", "fora": Vector3(0.35, -0.45, 0), "fov": 34.0, "abre": 0.8}}],
			["x", "j", "larga"], ["x", "b", "mao", "r", null],
			["f", "b", "Não. Se eu pegar, você não vai mais procurar ele.", {"plano": "perto", "olha": "j", "cara": "desespero"}],
			["x", "b", "mao", "r", null], ["x", "j", "larga"], ["x", "j", "mao", "r", Vector3(-1.14, 1.02, 0.42), 1.0, Vector3.ZERO, 0.95],
			["w", 1.8, {"plano": {"de": "jd", "cam": Vector3(0.20, 0.16, 0.52), "alvo": "jd", "fov": 27.0, "abre": 1.2}}],
			["w", 2.0, {"plano": {"de": "j", "cam": Vector3(0.66, -0.08, 0.60), "cam2": Vector3(0.60, -0.08, 0.54), "alvo": "j", "fov": 24.0, "abre": 1.4}}],
		]})


# ------------------------------------------------------------------ 7. na mesa de Ione
static func mesa(main, joao: Dictionary) -> Dictionary:
	return _base(main, {
		"palco": true, "sobe": 90.0, "monta": Palcos.faz("casa"), "fundo": {"fire": -24.0}, "sol": [Vector3(-0.25, -0.8, -0.55), Color(1.0, 0.80, 0.60), 0.36], "hora": 0.80, "tam": {"b": 0.72},
		"gente": {"j": [joao, Vector3(-2.35, 0, -1.35), PI - 0.5, 0.4], "i": [main.Story.CH[0]["mlook"], Vector3(1.35, 0, -0.95), D, 3.1], "b": [_g(main, BETO), Vector3(-1.90, 0, -1.10), PI - 0.5, 0.7]},
		"passos": [
			["x", "x", "chama", _faixa], ["x", "j", "cara", "frio", 99.0], ["x", "i", "cara", "seca", 99.0], ["x", "b", "cara", "chora", 99.0], ["x", "b", "pele", "tears", 0.6, 0.6, 0.1], ["x", "b", "cabeca", Vector3(0.22, 0, 0)], ["x", "i", "olha", "b"], ["x", "j", "olha", "i"],
			["w", 2.8, {"plano": {"de": "", "cam": Vector3(0.3, 1.65, 4.3), "cam2": Vector3(0.2, 1.55, 3.9), "alvo": "", "fora": Vector3(-0.4, 1.0, -0.6), "fov": 44.0, "foco": "i", "abre": 0.4}}],
			["w", 1.6, {"plano": {"de": "i", "cam": Vector3(-0.85, 0.0, 0.75), "alvo": "i", "fov": 25.0, "abre": 1.3}}],
			["x", "i", "vira", 0.0, 0.6], ["x", "i", "vai", Vector3(1.9, 0, -1.25), 1.0], ["x", "i", "corpo", "Walk_Loop", 0.8, 0.2], ["x+", 1.0, "i", "corpo", "g/calm", 1.0, 0.4], ["x", "i", "olha", ""],
			["w", 1.7, {"plano": {"de": "", "cam": Vector3(0.9, 1.5, 1.9), "alvo": "i", "fora": Vector3(0, -0.10, 0), "fov": 36.0, "abre": 0.6}}],
			# ele come soluçando
			["x", "b", "poe", Vector3(-0.78, 0, -0.1), E], ["x", "b", "corpo", "Sitting_Idle_Loop", 0.9, 0.0], ["x", "b", "pega", "prato"], ["x", "b", "olha", "cb"], ["x", "b", "cabeca", Vector3(0.20, 0, 0)], ["x", "j", "poe", Vector3(-2.2, 0, -0.75), E - 0.1],
			["w", 2.6, {"plano": {"de": "", "cam": Vector3(0.35, 1.38, 1.75), "cam2": Vector3(0.25, 1.32, 1.55), "alvo": "b", "fora": Vector3(0.10, -0.12, 0), "fov": 34.0, "abre": 0.8}}],
			# a mão vai até a cabeça dele e para
			["x", "j", "corpo", "Walk_Loop", 0.7, 0.2], ["x", "j", "vai", Vector3(-1.16, 0, -0.50), 1.6], ["x+", 1.5, "j", "corpo", "g/calm", 1.0, 0.4], ["x", "j", "olha", "b"], ["x", "i", "vira", 1.9, 0.5],
			["x+", 1.7, "j", "mao", "r", "b", 1.0, Vector3(-0.03, 0.24, -0.02), 0.12],
			["w", 2.2, {"plano": {"de": "", "cam": Vector3(-0.75, 1.60, 3.1), "alvo": "", "fora": Vector3(-0.90, 1.28, -0.2), "fov": 36.0, "foco": "j", "abre": 0.6}}],
			["w", 2.4, {"plano": {"de": "b", "cam": Vector3(0.28, 0.30, 0.86), "cam2": Vector3(0.25, 0.28, 0.78), "alvo": "b", "fora": Vector3(-0.02, 0.14, 0), "fov": 32.0, "abre": 1.0}}],
			["x", "j", "mao", "r", null], ["x", "i", "olha", "jd"], ["x", "i", "cara", "medo", 3.0],
			["w", 1.5, {"plano": {"de": "", "cam": Vector3(-0.75, 1.60, 2.9), "alvo": "", "fora": Vector3(-0.90, 1.30, -0.2), "fov": 36.0, "foco": "j", "abre": 0.6}}],
			["w", 1.8, {"plano": {"de": "i", "cam": Vector3(-0.72, 0.0, 0.70), "cam2": Vector3(-0.66, 0.0, 0.64), "alvo": "i", "fov": 23.0, "abre": 1.4}}],
			# Beto dorme; só então a lista vai para a mesa
			["x", "b", "larga"], ["x", "b", "corpo", "Sitting_Idle_Loop", 0.4, 0.0], ["x", "b", "olha", ""], ["x", "b", "cabeca", Vector3(0.55, 0, 0.10)], ["x", "b", "pega", "campainha"], ["x", "b", "cara", "morto", 99.0], ["x", "b", "pele", "tears", 0.0, 0.0, 0.1],
			["x", "j", "poe", Vector3(0.05, 0, 0.95), E], ["x", "i", "poe", Vector3(1.35, 0, 0.95), D], ["x", "j", "pega", "lista"], ["x", "i", "cara", "seca", 99.0], ["x", "i", "olha", "cj"], ["x", "j", "olha", "i"],
			["w", 2.4, {"plano": {"de": "", "cam": Vector3(0.4, 1.55, 3.9), "cam2": Vector3(0.45, 1.50, 3.6), "alvo": "", "fora": Vector3(0.45, 1.12, 0.6), "fov": 38.0, "foco": "j", "abre": 0.5}}],
			["x", "j", "larga"], ["x", "i", "poe", Vector3(1.35, 0, 0.95), PI], ["x", "i", "pega", "lista"], ["x", "i", "cara", "le", 6.0],
			["w", 2.8, {"plano": {"de": "ci", "cam": Vector3(-0.10, 0.03, 0.72), "cam2": Vector3(-0.08, 0.02, 0.62), "alvo": "ci", "fora": Vector3(0, 0.02, 0), "fov": 27.0, "foco": "ci", "abre": 0.7}}],
			["x", "i", "poe", Vector3(1.35, 0, 0.95), D], ["x", "i", "olha", "ci"],
			["x", "i", "cara", "medo", 5.0], ["x", "i", "efeito", {"iris": 0.7}],
			["w", 1.9, {"plano": "olho", "quem": "i"}],
			# senta, pela primeira vez
			["x", "i", "larga"], ["x", "i", "poe", Vector3(1.48, 0, -0.1), D], ["x", "i", "corpo", "Sitting_Idle_Loop", 0.7, 0.0], ["x", "i", "olha", Vector3(0.4, 0.8, -0.1)], ["x", "x", "som", "pisada", 0.8, -10.0], ["x", "j", "poe", Vector3(0.35, 0, 1.0), -0.95], ["x", "i", "efeito", {}],
			["w", 2.4, {"plano": {"de": "", "cam": Vector3(0.5, 1.50, 4.4), "alvo": "", "fora": Vector3(0.55, 1.18, 0), "fov": 40.0, "foco": "i", "abre": 0.5}}],
			["f", "i", "Rubra. Procura o Tavo.", {"plano": {"de": "i", "cam": Vector3(-0.88, 0.02, 0.80), "cam2": Vector3(-0.80, 0.02, 0.72), "alvo": "i", "fov": 25.0, "abre": 1.3}, "olha": "j", "cara": "cansada", "cabeca": Vector3.ZERO}],
			["f", "i", "Pergunta do quinto retrato.", {"plano": {"de": "i", "cam": Vector3(-0.62, 0.02, 0.56), "cam2": Vector3(-0.55, 0.02, 0.50), "alvo": "i", "fov": 23.0, "abre": 1.5}, "cara": "cansada", "dura": 3.2}],
			["w", 1.6, {"plano": "olho", "quem": "j"}],
		]})
