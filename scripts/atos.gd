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


static func _chama(t: float, c: float) -> Array:
	return [t, "spine_03", Vector3(-0.115, -0.035, 0.40), Vector3(0.10, 0.10, 1), Vector3(0.05, -1, 0.10), [c * 0.92, c, c, c * 0.96, 0.22]]


static func _monta() -> void:
	# contatos que se repetem
	var nuca := [0.0, "Head", Vector3(0.118, 0.010, -0.120), Vector3(-0.72, 0.66, -0.12), Vector3(0.12, 0.1, -1), [0.20, 0.24, 0.28, 0.32, 0.10]]
	var coxa := [0.0, "thigh_l", Vector3(0.112, 0.015, 0.02), Vector3(-0.10, -1, 0.06), Vector3(1, 0, 0.1), RETA, 0.0, 0.0, Vector3(0.6, 0.0, -1)]
	var joelho := [0.0, "joelho_l", Vector3(-0.114, -0.24, 0.055), Vector3(-0.14, -1, 0.14), Vector3(0.95, 0.1, -0.35), MUDRA, 0.0, 0.0, Vector3(1, -0.2, -0.6)]
	var prece := [0.0, "spine_03", Vector3(0.024, -0.010, 0.225), Vector3(-0.05, 1, 0.30), Vector3(1, 0.05, 0), RETA, 0.0, 0.0, Vector3(0.8, -1, 0.1)]
	var canela := [0.0, "calf_l", Vector3(0.050, 0.035, 0.105), Vector3(-0.85, -0.45, 0.02), Vector3(0.25, 0, 1), [0.30, 0.34, 0.38, 0.42, 0.2]]
	var braco := [0.0, "spine_03", Vector3(-0.095, 0.085, 0.120), Vector3(-0.78, 0.48, -0.42), Vector3(-0.30, 0.25, 1), PEGA]
	var rosto := [0.0, "Head", Vector3(-0.105, -0.075, 0.055), Vector3(0.10, 0.95, -0.35), Vector3(-1, -0.05, 0.15), [0.10, 0.14, 0.18, 0.24, 0.10]]
	var peito := [0.0, "spine_03", Vector3(0.10, -0.12, 0.185), Vector3(-0.85, 0.30, -0.05), Vector3(0.10, 0.10, 1), SOLTA]
	tudo = {
		# paraquedista: palmas abertas no vento; olha a hora no pulso, sem pressa nenhuma
		"p/sky": {"vento": 1.0, "l": [_livre(0.0, ABERTA), _livre(4.0, [0.62, 0.70, 0.76, 0.80, 0.5]), _livre(6.0, ABERTA)],
			"r": [_livre(0.0, ABERTA)],
			"cara": [[0.0, ""], [4.2, "focus"], [6.3, "smile"], [7.6, ""]]},
		"p/q_cruza": {"vento": 0.45, "cara": [[0.0, "focus"], [2.6, ""], [5.2, "focus"]]},
		# mãos na nuca; coça a barriga; espreguiça bocejando
		"p/q_relaxa": {"vento": 0.5, "l": [nuca, _livre(7.2, ABERTA), _e(_e(nuca, 0), 12.2)],
			"r": [_e(nuca, 0.0), [3.4, "spine_01", Vector3(-0.045, 0.02, 0.165), Vector3(0.92, -0.28, 0), Vector3(0, 0.05, 1), MEIA, 0.022], _e(nuca, 5.6), _livre(7.2, ABERTA), _e(nuca, 12.2)],
			"cara": [[0.0, "smile"], [3.6, "dorme"], [5.6, "smile"], [7.2, "boceja"], [12.2, "smile"]]},
		"p/fly_3": {"vento": 0.5, "l": [nuca], "r": [_e(nuca, 0.0)], "cara": [[0.0, "smile"]]},
		"p/fly_fast_3": {"vento": 0.9, "l": [nuca], "r": [_e(nuca, 0.0)], "cara": [[0.0, "smile"]]},
		"p/q_mergulho": {"vento": 1.4, "l": [coxa], "r": [_e(coxa, 0.0), _livre(4.0, PUNHO), _e(coxa, 5.8)],
			"cara": [[0.0, "effort"], [2.0, "happy"], [3.6, "effort"]]},
		"p/q_senta": {"vento": 0.35, "l": [joelho, _e(_e(prece, 0), 4.2), _e(_e(joelho, 0), 7.2)], "r": [_e(joelho, 0.0), _e(prece, 4.2), _e(joelho, 7.2)],
			"cara": [[0.0, "dorme"]]},
		"p/q_estrela": {"vento": 1.2, "l": [_livre(0.0, SOLTA), _livre(3.6, RETA), _livre(6.8, SOLTA)], "r": [_livre(0.0, SOLTA), _livre(3.6, RETA), _livre(6.8, SOLTA)],
			"cara": [[0.0, "gone"], [3.4, "effort"], [6.4, "happy"]]},
		"p/q_mortal": {"vento": 0.6, "l": [canela, _livre(1.42, ABERTA), _e(_e(canela, 0), 2.86)], "r": [_e(canela, 0.0), _livre(1.42, ABERTA), _e(canela, 2.86)],
			"cara": [[0.0, "effort"], [1.75, "happy"], [3.0, "effort"]]},
		# deitado de lado: bochecha na mão; coça; vira para o outro lado
		"p/q_soneca": {"vento": 0.4,
			"l": [peito, [2.6, "pelvis", Vector3(0.165, 0.0, -0.105), Vector3(-0.35, -0.85, -0.25), Vector3(0.65, 0, -0.8), MEIA, 0.022], _e(_e(peito, 0), 4.8), _livre(6.2, SOLTA), _e(rosto, 7.1), _livre(12.6, SOLTA), _e(_e(peito, 0), 13.4)],
			"r": [rosto, _livre(6.2, SOLTA), _e(peito, 7.1), _livre(12.6, SOLTA), _e(_e(rosto, 0), 13.4)],
			"cara": [[0.0, "dorme"]]},
		# trono: queixo no punho, dedos impacientes no joelho, confere as unhas
		"p/q_trono": {"vento": 0.3,
			"l": [[0.0, "thigh_l", Vector3(0.015, -0.26, 0.092), Vector3(-0.15, -1, -0.05), Vector3(0, 0.05, 1), [0.18, 0.20, 0.24, 0.28, 0.15], 0.0, 0.30]],
			"r": [[0.0, "Head", Vector3(-0.045, -0.145, 0.105), Vector3(0.45, 0.85, 0.05), Vector3(-0.35, 0.25, 0.9), PUNHO],
				[6.6, "spine_03", Vector3(-0.06, 0.06, 0.33), Vector3(0.35, 0.92, 0.10), Vector3(0.10, 0.15, -1), [0.18, 0.22, 0.26, 0.30, 0.10], 0.0, 0.10], [9.2, "Head", Vector3(-0.045, -0.145, 0.105), Vector3(0.45, 0.85, 0.05), Vector3(-0.35, 0.25, 0.9), PUNHO]],
			"cara": [[0.0, ""], [6.7, "focus"], [9.2, "gone"]]},
		"p/q_piao": {"vento": 0.8, "l": [braco, _livre(2.45, ABERTA), _e(_e(braco, 0), 4.3)], "r": [_e(braco, 0.0), _livre(2.45, ABERTA), _e(braco, 4.3)],
			"cara": [[0.0, "effort"], [2.4, "happy"], [4.4, "effort"]]},
	}
	var concha := [0.0, "Head", Vector3(0.050, -0.115, 0.165), Vector3(-0.72, 0.30, -0.45), Vector3(0.25, -0.95, 0.25), [0.42, 0.46, 0.50, 0.54, 0.25]]
	var colo := [0.0, "thigh_l", Vector3(0.0, -0.17, 0.095), Vector3(-0.30, -1, 0), Vector3(0, 0.1, 1), SOLTA]
	var jo := [0.0, "thigh_l", Vector3(0.0, -0.13, 0.105), Vector3(-0.12, -1, 0.02), Vector3(0.1, 0.1, 1), [0.26, 0.30, 0.34, 0.40, 0.2]]
	var agachado := jo.duplicate()
	agachado[2] = Vector3(0.0, -0.27, 0.105)
	var orelha := [0.0, "Head", Vector3(0.115, -0.01, 0.045), Vector3(0.05, 0.95, -0.40), Vector3(1, 0, 0.1), RETA]
	var esfrega := [0.0, "spine_03", Vector3(0.028, -0.05, 0.27), Vector3(-0.30, 0.55, 0.75), Vector3(1, 0.1, 0.2), RETA, 0.020, 0.0, Vector3(1, -0.7, 0)]
	var palma := [0.3, "spine_03", Vector3(0.13, -0.11, 0.33), Vector3(0.05, 0.92, 0.42), Vector3(0.1, 0.35, -1), ABERTA]
	tudo.merge({
		"p/abre": {"l": [_livre(0.0, SOLTA), _livre(0.35, MEIA), _livre(1.2, SOLTA)], "r": [_livre(0.0, SOLTA), _livre(0.35, MEIA), _livre(1.2, SOLTA)], "cara": [[0.0, ""], [0.4, "effort"], [1.1, "wow"], [1.9, "happy"]]},
		"p/bebe": {"l": [_livre(0.0, SOLTA), _livre(0.5, MEIA), _e(_e(concha, 0), 0.95), _livre(2.15, SOLTA)],
			"r": [_livre(0.0, SOLTA), _livre(0.5, MEIA), _e(concha, 0.95), [2.15, "Head", Vector3(0.02, -0.075, 0.155), Vector3(0.90, 0.25, -0.35), Vector3(0.1, -0.25, 0.95), SOLTA, 0.02], _livre(2.75, SOLTA)], "cara": [[0.0, ""], [1.2, "dorme"], [2.1, "smile"]]},
		# mundo de dentro: palma com palma; a direita vira para o chão e pinga
		"p/mundo_abre": {"l": [_livre(0.0, SOLTA), [0.30, "spine_03", Vector3(0.026, -0.03, 0.25), Vector3(-0.05, 1, 0.25), Vector3(1, 0.05, 0), RETA]],
			"r": [_livre(0.0, SOLTA), [0.30, "spine_03", Vector3(-0.026, -0.03, 0.25), Vector3(0.05, 1, 0.25), Vector3(-1, 0.05, 0), RETA], [0.86, "spine_01", Vector3(-0.06, 0.06, 0.36), Vector3(0.10, -0.55, 1), Vector3(0, 1, 0.45), ABERTA]],
			"cara": [[0.0, "dorme"], [1.40, "focus"]]},
		"p/fonte": {"l": [colo], "r": [_e(colo, 0.0)], "cara": [[0.0, "dorme"], [3.6, "smile"], [5.6, "dorme"]]},
"p/aquece": {"l": [_livre(0.0, SOLTA), palma, _e(_e(esfrega, 0), 1.6), _e(_e(palma, 0), 2.95), _livre(4.3, SOLTA)], "r": [_livre(0.0, SOLTA), _e(palma, 0.3), _e(esfrega, 1.6), _e(palma, 2.95), _livre(4.3, SOLTA)], "cara": [[0.0, ""], [0.6, "smile"], [3.2, "dorme"], [4.2, "smile"]]},
		"p/pega": {"r": [_livre(0.0, SOLTA), _livre(0.4, ABERTA), _livre(0.78, MEIA), [2.3, "pelvis", Vector3(-0.17, 0.03, 0.05), Vector3(0.1, -1, 0.1), Vector3(-1, 0, 0.1), MEIA], _livre(2.75, SOLTA)], "l": [_livre(0.0, SOLTA), _e(_e(agachado, 0), 0.10), _livre(1.0, SOLTA)], "cara": [[0.0, ""], [1.3, "focus"], [2.2, "smile"]]},
		"p/espia": {"l": [_livre(0.0, SOLTA), _e(_e(jo, 0), 0.25), _livre(2.0, SOLTA)], "r": [_livre(0.0, SOLTA), _e(jo, 0.25), _livre(2.0, SOLTA)], "cara": [[0.0, ""], [0.6, "focus"], [2.1, "smile"]]},
		"p/menu": {"r": [_livre(0.0, SOLTA), _livre(0.16, [0.04, 0.07, 0.80, 0.90, 0.80]), _livre(0.56, [0.10, 0.14, 0.74, 0.84, 0.70]), _livre(0.85, SOLTA)], "cara": [[0.0, ""]]},
		"p/toca": {"r": [_livre(0.0, SOLTA), _livre(0.3, ABERTA), _livre(1.4, SOLTA)], "cara": [[0.0, "focus"], [1.35, "wow"], [1.9, "smile"]]},
		"p/sino": {"r": [_livre(0.0, SOLTA), _livre(0.2, ABERTA), _e(orelha, 0.72), _livre(2.0, SOLTA)], "l": [_livre(0.0, SOLTA), _livre(0.2, ABERTA), _e(_e(orelha, 0), 0.72), _livre(2.0, SOLTA)], "cara": [[0.0, "effort"], [0.6, "hurt"], [1.9, "smile"]]},
		"p/le": {"r": [_livre(0.0, SOLTA), _livre(0.2, [0.0, 0.85, 0.9, 0.95, 0.6]), _livre(2.2, SOLTA)], "cara": [[0.0, "focus"]]},
		# comer o bolinho: só os braços, então serve andando, voando ou lutando. A bolsa fica no quadril
		"come": {"tempo": 1.75, "r": [[0.0, "pelvis", Vector3(-0.185, 0.02, 0.04), Vector3(0.10, -1, 0.05), Vector3(-1, 0, 0.1), MEIA], [0.34, "Head", Vector3(-0.055, -0.125, 0.155), Vector3(0.55, 0.62, -0.55), Vector3(-0.45, -0.30, 0.85), MEIA], [1.25, "spine_03", Vector3(-0.17, -0.02, 0.25), Vector3(0.10, 1, 0.1), Vector3(-0.3, 0.1, -1), PUNHO]]},
	})
	# gestos: a mão encosta onde diz que encosta
	var pousa := [0.0, "thigh_l", Vector3(-0.118, -0.21, 0.056), Vector3(-0.16, -1, 0.12), Vector3(-0.95, -0.1, 0.35), [0.20, 0.24, 0.28, 0.34, 0.15], 0.0, 0.0, Vector3(1, -0.2, -0.6)]
	var chao := [0.0, "", Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, SOLTA]
	tudo.merge({
		"p/baixa": {"l": [_livre(0.0, SOLTA), _e(_e(agachado, 0), 0.02)], "r": [_livre(0.0, SOLTA), _livre(0.05, ABERTA)], "cara": [[0.0, ""]]},
		# chama com os dedos: abre, fecha do mindinho para o indicador, abre, fecha
		"p/provoca": {"r": [_livre(0.0, SOLTA), _chama(0.38, 0.06), _chama(0.88, 0.86), _chama(1.16, 0.06), _chama(1.44, 0.86), _chama(1.72, 0.10), _livre(2.10, SOLTA)],
			"cara": [[0.0, "focus"], [0.7, "smile"]]},
		"p/vitoria": {"r": [_livre(0.0, SOLTA), _livre(0.12, PUNHO), _e(nuca, 2.05), _livre(3.35, SOLTA)], "l": [_livre(0.0, SOLTA), _livre(0.12, PUNHO), _livre(2.05, SOLTA)], "cara": [[0.0, "focus"], [0.42, "yell"], [0.95, "happy"], [2.2, "smile"]]},
		"p/retoma": {"vento": 0.7, "l": [_livre(0.0, SOLTA), _livre(0.05, ABERTA), _livre(0.95, SOLTA)], "r": [_livre(0.0, SOLTA), _livre(0.05, ABERTA), _livre(0.95, SOLTA)], "cara": [[0.0, "wow"], [0.35, "effort"], [0.8, "happy"], [1.7, "smile"]]},
		"p/plana": {"leve": true, "vento": 0.7, "l": [_livre(0.0, SOLTA)], "r": [_livre(0.0, SOLTA)], "cara": [[0.0, "smile"]]},
		"p/pousa_ar": {"vento": 0.2, "l": [_livre(0.0, SOLTA), _livre(0.2, ABERTA), _livre(0.8, SOLTA)], "r": [_livre(0.0, SOLTA), _livre(0.2, ABERTA), _livre(0.8, SOLTA)]},
		"p/senta": {"l": [pousa], "r": [_e(pousa, 0.0)]},
		"p/medita": {"l": [joelho], "r": [_e(joelho, 0.0)], "cara": [[0.0, "dorme"]]},
		"p/deita": {"l": [nuca], "r": [_e(nuca, 0.0), [5.2, "spine_01", Vector3(-0.045, 0.02, 0.165), Vector3(0.92, -0.28, 0), Vector3(0, 0.05, 1), MEIA, 0.022], _e(nuca, 7.6)], "cara": [[0.0, "smile"], [2.4, "dorme"], [5.2, ""], [7.6, "smile"]]},
		"p/wave": {"r": [_livre(0.0, SOLTA), _livre(0.12, ABERTA), _livre(1.25, SOLTA)], "l": [chao]},
		"p/calm": {"leve": true, "l": [chao], "r": [chao]},
		"p/reverencia": {"l": [_livre(0.0, SOLTA), [0.15, "thigh_l", Vector3(0.105, 0.02, 0.05), Vector3(0, -1, 0.05), Vector3(1, 0, 0.1), RETA, 0.0, 0.0, Vector3(0.6, 0.0, -1)], _livre(1.45, SOLTA)], "r": [_livre(0.0, SOLTA), [0.15, "thigh_r", Vector3(-0.105, 0.02, 0.05), Vector3(0, -1, 0.05), Vector3(-1, 0, 0.1), RETA, 0.0, 0.0, Vector3(-0.6, 0.0, -1)], _livre(1.45, SOLTA)]},
	})
	# no pião a direita vai por baixo da esquerda
	for k in tudo["p/q_piao"]["r"]:
		if k[1] != "":
			k[2] += Vector3(-0.01, -0.060, -0.030)
	_encaixa()


# trecho que vale num instante, o anterior e quanto da troca já passou
static func trecho(l: Array, t: float) -> Array:
	var i := l.size() - 1
	while i > 0 and l[i][0] > t:
		i -= 1
	# quanto dura a passagem: a mão nunca é cortada no meio por um trecho mais curto que ela
	var dura := 0.56
	if i + 1 < l.size():
		dura = clampf((float(l[i + 1][0]) - float(l[i][0])) * 0.92, 0.10, 0.56)
	return [l[i], l[i - 1] if i > 0 else l[l.size() - 1], t - float(l[i][0]) if l.size() > 1 else 9.0, dura]


static func cara(n: String, t: float) -> String:
	var a := pega(n)
	if not a.has("cara"):
		return ""
	return trecho(a["cara"], t)[0][1]


# ENCAIXE: calculado contra a malha de verdade (ferramenta encaixa.gd). Para cada contato, quanto a mão
# anda para a palma encostar na roupa e quanto cada dedo dobra para a ponta tocar.
const Encaixe = preload("res://scripts/encaixe.gd")
static func _encaixa() -> void:
	for c in Encaixe.LISTA:
		var a: Dictionary = tudo.get(c[0], {})
		if a.has(c[1]) and c[2] < a[c[1]].size() and a[c[1]][c[2]][1] != "":
			a[c[1]][c[2]][2] = c[3]
			a[c[1]][c[2]][5] = c[4]
