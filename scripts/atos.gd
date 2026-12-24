extends RefCounted
# O que cada mão faz em cada animação: quando, em que parte do corpo encosta e como cada dedo dobra.
# Trecho da mão: [início, osso, ponto a partir do osso (corpo em pé, braços abertos), para onde vão os dedos,
#   para onde olham as costas da mão, dedos, vaivém, tamborila]
# osso "" = mão livre: segue a animação, só os dedos são daqui.
# Lado esquerdo do corpo é +X. Dedos: [indicador, médio, anelar, mínimo, polegar]

const SOLTA := [0.16, 0.24, 0.32, 0.40, 0.18]        # mão de quem não está fazendo nada
const ABERTA := [0.02, 0.05, 0.08, 0.14, 0.02]       # espalmada contra o vento
const PEGA := [0.34, 0.40, 0.46, 0.52, 0.30]         # abraça o que segura
const PUNHO := [1.0, 1.0, 1.0, 1.0, 1.0]
const MUDRA := [0.62, 0.16, 0.12, 0.10, 0.52]        # indicador e polegar se tocam
const RETA := [0.0, 0.02, 0.03, 0.05, 0.10]
const MEIA := [0.45, 0.55, 0.62, 0.70, 0.40]

static var tudo := {}
static func pega(n: String) -> Dictionary:
	if tudo.is_empty():
		_monta()
	return tudo.get(n, {})


# espelha um trecho para a outra mão
static func _e(k: Array, t: float) -> Array:
	var f := Vector3(-1, 1, 1)
	var o: String = k[1]
	if o.ends_with("_l"):
		o = o.trim_suffix("_l") + "_r"
	elif o.ends_with("_r"):
		o = o.trim_suffix("_r") + "_l"
	var r := k.duplicate()
	r[0] = t
	r[1] = o
	r[2] = k[2] * f
	r[3] = k[3] * f
	r[4] = k[4] * f
	if k.size() > 8:
		r[8] = k[8] * f
	return r


static func _livre(t: float, dedos: Array) -> Array:
	return [t, "", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, dedos]


static func _monta() -> void:
	# contatos que se repetem
	var nuca := [0.0, "Head", Vector3(0.105, 0.045, -0.135), Vector3(-0.90, 0.34, -0.12), Vector3(0.12, 0.1, -1), [0.20, 0.24, 0.28, 0.32, 0.10]]
	var coxa := [0.0, "thigh_l", Vector3(0.105, -0.17, 0.02), Vector3(-0.04, -1, 0.06), Vector3(1, 0, 0.1), RETA]
	var joelho := [0.0, "thigh_l", Vector3(-0.088, -0.25, 0.045), Vector3(0.05, -1, 0.10), Vector3(0.95, 0.1, -0.35), MUDRA]
	var prece := [0.0, "spine_03", Vector3(0.024, -0.010, 0.225), Vector3(-0.05, 1, 0.30), Vector3(1, 0.05, 0), RETA, 0.0, 0.0, Vector3(0.8, -1, 0.1)]
	var canela := [0.0, "calf_l", Vector3(0.050, -0.12, 0.098), Vector3(-0.85, -0.45, 0.02), Vector3(0.25, 0, 1), [0.30, 0.34, 0.38, 0.42, 0.2]]
	var braco := [0.0, "spine_03", Vector3(-0.095, 0.085, 0.120), Vector3(-0.78, 0.48, -0.42), Vector3(-0.30, 0.25, 1), PEGA]
	var rosto := [0.0, "Head", Vector3(-0.105, -0.075, 0.055), Vector3(0.10, 0.95, -0.35), Vector3(-1, -0.05, 0.15), [0.10, 0.14, 0.18, 0.24, 0.10]]
	var peito := [0.0, "spine_03", Vector3(0.10, -0.12, 0.185), Vector3(-0.85, 0.30, -0.05), Vector3(0.10, 0.10, 1), SOLTA]
	tudo = {
		# paraquedista: palmas abertas no vento; olha a hora no pulso, sem pressa nenhuma
		"p/sky": {"vento": 1.0, "l": [_livre(0.0, ABERTA), _livre(4.0, PUNHO), _livre(6.2, ABERTA)],
			"r": [_livre(0.0, ABERTA), [4.4, "lowerarm_l", Vector3(0.175, 0.045, 0.06), Vector3(0.35, 0.10, -1), Vector3(0.05, 1, 0.1), [0.0, 0.85, 0.9, 0.95, 0.6], 0.008], _livre(5.9, ABERTA)],
			"cara": [[0.0, ""], [4.2, "focus"], [6.3, "smile"], [7.6, ""]]},
		"p/q_cruza": {"vento": 0.45, "cara": [[0.0, "focus"], [2.6, ""], [5.2, "focus"]]},
		# mãos na nuca; coça a barriga; espreguiça bocejando
		"p/q_relaxa": {"vento": 0.5, "l": [nuca, _livre(7.2, ABERTA), _e(_e(nuca, 0), 9.3)],
			"r": [_e(nuca, 0.0), [3.4, "spine_01", Vector3(-0.045, 0.02, 0.165), Vector3(0.92, -0.28, 0), Vector3(0, 0.05, 1), MEIA, 0.022], _e(nuca, 5.6), _livre(7.2, ABERTA), _e(nuca, 9.3)],
			"cara": [[0.0, "smile"], [3.6, "gone"], [5.6, "smile"], [7.3, "yell"], [8.7, "gone"], [9.4, "smile"]]},
		"p/q_mergulho": {"vento": 1.4, "l": [coxa], "r": [_e(coxa, 0.0), _livre(4.0, PUNHO), _e(coxa, 5.8)],
			"cara": [[0.0, "effort"], [2.0, "happy"], [3.6, "effort"]]},
		"p/q_senta": {"vento": 0.35, "l": [joelho, _e(_e(prece, 0), 4.2), _e(_e(joelho, 0), 7.2)], "r": [_e(joelho, 0.0), _e(prece, 4.2), _e(joelho, 7.2)],
			"cara": [[0.0, "gone"]]},
		"p/q_estrela": {"vento": 1.2, "l": [_livre(0.0, SOLTA), _livre(3.6, RETA), _livre(6.4, SOLTA)], "r": [_livre(0.0, SOLTA), _livre(3.6, RETA), _livre(6.4, SOLTA)],
			"cara": [[0.0, "gone"], [3.4, "effort"], [6.4, "happy"]]},
		"p/q_mortal": {"vento": 0.6, "l": [canela, _livre(1.75, ABERTA), _e(_e(canela, 0), 3.05)], "r": [_e(canela, 0.0), _livre(1.75, ABERTA), _e(canela, 3.05)],
			"cara": [[0.0, "effort"], [1.75, "happy"], [3.0, "effort"]]},
		# deitado de lado: bochecha na mão; coça; vira para o outro lado
		"p/q_soneca": {"vento": 0.4,
			"l": [peito, [2.6, "pelvis", Vector3(0.165, 0.0, -0.105), Vector3(-0.35, -0.85, -0.25), Vector3(0.65, 0, -0.8), MEIA, 0.022], _e(_e(peito, 0), 4.8), _livre(6.2, SOLTA), _e(rosto, 7.1), _livre(12.6, SOLTA), _e(_e(peito, 0), 13.4)],
			"r": [rosto, _livre(6.2, SOLTA), _e(peito, 7.1), _livre(12.6, SOLTA), _e(_e(rosto, 0), 13.4)],
			"cara": [[0.0, "gone"]]},
		# trono: queixo no punho, dedos impacientes no joelho, confere as unhas
		"p/q_trono": {"vento": 0.3,
			"l": [[0.0, "thigh_l", Vector3(0.015, -0.26, 0.092), Vector3(-0.15, -1, -0.05), Vector3(0, 0.05, 1), [0.18, 0.20, 0.24, 0.28, 0.15], 0.0, 0.30]],
			"r": [[0.0, "Head", Vector3(-0.045, -0.145, 0.105), Vector3(0.45, 0.85, 0.05), Vector3(-0.35, 0.25, 0.9), PUNHO],
				[6.6, "spine_03", Vector3(-0.06, 0.06, 0.33), Vector3(0.35, 0.92, 0.10), Vector3(0.10, 0.15, -1), [0.18, 0.22, 0.26, 0.30, 0.10], 0.0, 0.10], [9.2, "Head", Vector3(-0.045, -0.145, 0.105), Vector3(0.45, 0.85, 0.05), Vector3(-0.35, 0.25, 0.9), PUNHO]],
			"cara": [[0.0, ""], [6.7, "focus"], [9.2, "gone"]]},
		"p/q_piao": {"vento": 0.8, "l": [braco, _livre(2.45, ABERTA), _e(_e(braco, 0), 4.3)], "r": [_e(braco, 0.0), _livre(2.45, ABERTA), _e(braco, 4.3)],
			"cara": [[0.0, "effort"], [2.4, "happy"], [4.4, "effort"]]},
	}
	# no pião e na cabeça as duas mãos não ocupam o mesmo lugar: a direita vai por baixo
	for k in tudo["p/q_piao"]["r"]:
		if k[1] != "":
			k[2] += Vector3(-0.01, -0.060, -0.030)
	for k in tudo["p/q_relaxa"]["r"]:
		if k[1] == "Head":
			k[2] += Vector3(0.0, -0.040, 0.022)


# trecho que vale num instante, o anterior e quanto da troca já passou
static func trecho(l: Array, t: float) -> Array:
	var i := l.size() - 1
	while i > 0 and l[i][0] > t:
		i -= 1
	return [l[i], l[i - 1] if i > 0 else l[l.size() - 1], t - float(l[i][0]) if l.size() > 1 else 9.0]


static func cara(n: String, t: float) -> String:
	var a := pega(n)
	if not a.has("cara"):
		return ""
	return trecho(a["cara"], t)[0][1]
