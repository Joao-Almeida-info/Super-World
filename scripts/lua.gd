extends RefCounted
# FUGA DE SONHO: corrida sobre-humana, salto de lua e a mola na árvore.
#
# FICHA (escrita antes de animar; cada linha é o que se vê, e o porquê)
# 1 DISPARO DE SONHO  0,66 s por ciclo, 18% no chão. Passos de 5 m: o pé só belisca o chão e o corpo boia entre um e outro.
#     Tronco 19 graus à frente (o medo puxa), joelho até o peito, calcanhar no bumbum, mão aberta e solta.
#     De vez em quando olha por cima do ombro: ele FOGE de alguma coisa.
# 2 SAÍDA  0,00 afunda na perna de apoio, braços atrás. 0,12 a perna de trás estica até a ponta do dedo, o outro joelho
#     sobe ao peito, um braço rasga para cima e o outro para trás. 0,34 o peito abre, os braços sobem sem peso. 0,62 boia.
# 3 NO AR  1,15 s por ciclo. As pernas seguem correndo devagar no vazio (é o que segura o corpo de não tombar) e os braços
#     fazem moinho, cada um no seu tempo; o cotovelo chega depois do ombro, a mão depois do cotovelo, moles.
# 4 VIRADA  -0,50 vê a árvore e estica os braços. -0,16 passa da horizontal, pernas em tesoura. 0,00 de cabeça para baixo,
#     corpo comprido, olhando para as mãos.
# 5 MOLA  0,00 palmas no galho. 0,00-0,11 o cotovelo dobra, o joelho vem ao peito: é o agachar antes de voar, ao contrário.
#     0,11-0,19 segura; a árvore verga junto. 0,19-0,30 ESTOURA: pernas disparam, braço estica, o corpo vira flecha.
#     0,33 a mão solta e a árvore volta balançando, chovendo folha. 0,33-0,80 arco nas costas, pés passam na frente, abre os braços.
# 6 CHEGADA  -0,35 s um pé procura o chão, os braços sobem com o ar. Toca, afunda na mola do joelho e já está correndo.
const Poses = preload("res://scripts/poses.gd")
const NOMES := ["fuga", "lua_sai", "lua_ar", "lua_chega", "lua_vira", "lua_mola"]
const G := 9.4               # gravidade do sonho (a normal do jogo é 24)
const VIRA := 0.50           # quanto antes da árvore ele começa a virar
const APOIO := 0.33          # palmas no galho
const EMENDA := 2.53         # em que ponto do moinho ele volta a correr no ar depois da mola


# ------------------------------------------------------------------ poses
# curva que PASSA pelas poses sem parar nelas (a comum freia em cada uma, e um giro inteiro virava soluço)
static func _curva(keys: Array, laco := false) -> Array:
	var out: Array = []
	var n := keys.size()
	var fim: float = keys[n - 1][0]
	var passos := int(ceil(fim * 60.0))
	for s in passos + 1:
		var t := minf(fim, s / 60.0)
		var i := 0
		while i < n - 2 and float(keys[i + 1][0]) <= t:
			i += 1
		var t1: float = keys[i][0]
		var t2: float = keys[i + 1][0]
		var u := (t - t1) / (t2 - t1)
		var h := t2 - t1
		var ia := i - 1 if i > 0 else (n - 2 if laco else 0)
		var ib := i + 2 if i + 2 < n else (1 if laco else n - 1)
		var ta: float = keys[ia][0] - (fim if laco and i == 0 else 0.0)
		var tb: float = keys[ib][0] + (fim if laco and i + 2 >= n else 0.0)
		var po := {}
		for c in keys[i][1]:
			var p0 = keys[ia][1][c]
			var p1 = keys[i][1][c]
			var p2 = keys[i + 1][1][c]
			var p3 = keys[ib][1][c]
			if p1 is bool:
				po[c] = p1
			elif p1 is Array:
				var v: Array = []
				for k in p1.size():
					v.append((_h(p0[k], p1[k], p2[k], p3[k], ta, t1, t2, tb, u, h) as Vector3).normalized())
				po[c] = v
			else:
				po[c] = _h(p0, p1, p2, p3, ta, t1, t2, tb, u, h)
		out.append([t, po])
	return out


static func _h(p0, p1, p2, p3, ta: float, t1: float, t2: float, tb: float, u: float, h: float):
	var m1 = (p2 - p0) / maxf(t2 - ta, 0.001) * h
	var m2 = (p3 - p1) / maxf(tb - t1, 0.001) * h
	var u2 := u * u
	var u3 := u2 * u
	return p1 * (2.0 * u3 - 3.0 * u2 + 1.0) + m1 * (u3 - 2.0 * u2 + u) + p2 * (3.0 * u2 - 2.0 * u3) + m2 * (u3 - u2)


# perna em graus: coxa para a frente, joelho para trás, abertura para o lado
static func _p(sg: float, coxa: float, joelho: float, abre := 0.06) -> Array:
	var a := deg_to_rad(coxa)
	var b := deg_to_rad(coxa - joelho)
	return [Vector3(abre * sg, -cos(a), sin(a)).normalized(), Vector3(abre * 0.3 * sg, -cos(b), sin(b)).normalized()]


# braço em graus: 0 pendurado, 90 para a frente, 180 em pé, -90 para trás. O cotovelo só dobra para o lado em que cotovelo dobra
static func _b(sg: float, giro: float, dobra: float, fora := 0.5, fora2 := 0.3) -> Array:
	var a := deg_to_rad(giro)
	var b := deg_to_rad(giro + dobra)
	return [Vector3(fora * sg, -cos(a), sin(a)).normalized(), Vector3(fora2 * sg, -cos(b), sin(b)).normalized()]


static func _ar(fi: float) -> Dictionary:
	var po := {"air": true, "y": 0.0, "fist": 0.10 + 0.05 * sin(fi * 2.0),
		"hip": Vector3(8.0 + 4.0 * sin(fi * 2.0 + 0.5), -9.0 * cos(fi), 4.0 * sin(fi)),
		"spine": Vector3(-9.0 + 6.0 * sin(fi * 2.0 - 0.4), 20.0 * cos(fi - 0.35), 7.0 * sin(fi - 0.5)),
		"head": Vector3(-2.0 - 3.0 * sin(fi * 2.0 - 0.8), -14.0 * cos(fi - 0.6), -4.0 * sin(fi - 0.7))}
	for q in [["l", 1.0, 0.0], ["r", -1.0, PI]]:
		var f: float = fi + q[2]
		# perna: esticada quando vai para trás, dobrada quando volta
		po["l" + q[0]] = _p(q[1], 12.0 + 45.0 * cos(f), 42.0 - 36.0 * sin(f), 0.10)
		po["f" + q[0]] = 18.0 + 14.0 * sin(f)
		# braços em moinho, de cima para a frente e para baixo; um não espelha o outro, como quem se equilibra no susto
		var gi: float = (165.0 if q[0] == "l" else -100.0) - rad_to_deg(fi - PI)
		var s2: float = sin(deg_to_rad(gi) - 0.6)
		po["a" + q[0]] = _b(q[1], gi, 34.0 + 20.0 * s2, 0.78 + 0.10 * s2, 0.52)
	return po


static func poses(sk: Skeleton3D) -> void:
	# ---- no ar
	var ar: Array = []
	for i in 33:
		ar.append([1.15 * i / 32.0, _ar(TAU * i / 32.0)])
	Poses._add(sk, "lua_ar", ar, true)
	# ---- saída
	var s0 := {"air": true, "y": -0.13, "fist": 0.5, "hip": Vector3(22, 8, 0), "spine": Vector3(16, -14, 0), "head": Vector3(-26, 6, 0),
		"al": _b(1.0, -52.0, 44.0, 0.42, 0.25), "ar": _b(-1.0, -56.0, 40.0, 0.42, 0.25),
		"ll": _p(1.0, 34.0, 62.0), "lr": _p(-1.0, 20.0, 104.0), "fl": -6.0, "fr": 24.0}
	var s1 := {"air": true, "y": 0.03, "fist": 0.25, "hip": Vector3(15, -12, 3), "spine": Vector3(-13, 24, 0), "head": Vector3(-10, -10, 0),
		"al": _b(1.0, 152.0, 24.0, 0.34, 0.16), "ar": _b(-1.0, -64.0, 42.0, 0.50, 0.35),
		"ll": _p(1.0, -22.0, 5.0), "lr": _p(-1.0, 104.0, 98.0), "fl": 46.0, "fr": 6.0}
	var sm := Poses.p(s0, {"y": -0.06, "hip": Vector3(19, -2, 1), "spine": Vector3(3, 4, 0), "head": Vector3(-18, -2, 0), "al": _b(1.0, 52.0, 66.0, 0.36, 0.16), "ar": _b(-1.0, -62.0, 42.0, 0.46, 0.30), "ll": _p(1.0, 10.0, 34.0), "lr": _p(-1.0, 66.0, 108.0), "fl": 22.0, "fr": 14.0})
	var s2 := {"air": true, "y": 0.04, "fist": 0.10, "hip": Vector3(9, -10, 4), "spine": Vector3(-21, 18, 4), "head": Vector3(-8, -10, 0),
		"al": _b(1.0, 168.0, 26.0, 0.66, 0.40), "ar": _b(-1.0, -84.0, 40.0, 0.80, 0.55),
		"ll": _p(1.0, -36.0, 34.0, 0.10), "lr": _p(-1.0, 78.0, 66.0, 0.10), "fl": 38.0, "fr": 16.0}
	# entra no moinho com a perna direita na frente
	var ap := _ar(PI)
	Poses._add(sk, "lua_sai", _curva([[0.0, s0], [0.06, sm], [0.13, s1], [0.34, s2], [0.66, ap], [0.78, _ar(PI + TAU * 0.12 / 1.15)]]))
	# ---- chegada
	var c1 := {"air": true, "y": 0.0, "fist": 0.12, "hip": Vector3(5, 8, 0), "spine": Vector3(2, -10, 0), "head": Vector3(8, 4, 0),
		"al": _b(1.0, 128.0, 34.0, 0.95, 0.60), "ar": _b(-1.0, 104.0, 40.0, 0.98, 0.66),
		"ll": _p(1.0, -16.0, 66.0), "lr": _p(-1.0, 46.0, 30.0), "fl": 30.0, "fr": -4.0}
	var c2 := {"air": true, "y": 0.0, "fist": 0.2, "hip": Vector3(9, 8, 0), "spine": Vector3(8, -12, 0), "head": Vector3(6, 4, 0),
		"al": _b(1.0, 146.0, 26.0, 0.80, 0.45), "ar": _b(-1.0, 128.0, 32.0, 0.88, 0.50),
		"ll": _p(1.0, -4.0, 92.0), "lr": _p(-1.0, 38.0, 16.0), "fl": 26.0, "fr": -8.0}
	Poses._add(sk, "lua_chega", _curva([[0.0, c1], [0.36, c2], [0.7, Poses.p(c2, {"spine": Vector3(12, -12, 0)})]]))
	# ---- virada
	var v0 := {"air": true, "y": 0.0, "fist": 0.12, "hip": Vector3(14, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-14, 0, 0),
		"al": _b(1.0, 104.0, 44.0, 0.60, 0.30), "ar": _b(-1.0, 98.0, 48.0, 0.60, 0.30),
		"ll": _p(1.0, 34.0, 40.0), "lr": _p(-1.0, -24.0, 46.0), "fl": 24.0, "fr": 34.0}
	var v1 := {"air": true, "y": 0.0, "fist": 0.05, "hip": Vector3(48, 4, 0), "spine": Vector3(4, 0, 0), "head": Vector3(-34, 0, 0),
		"al": _b(1.0, 136.0, 24.0, 0.30, 0.12), "ar": _b(-1.0, 130.0, 28.0, 0.30, 0.12),
		"ll": _p(1.0, 4.0, 34.0), "lr": _p(-1.0, -26.0, 30.0), "fl": 34.0, "fr": 38.0}
	var v2 := {"air": true, "y": 0.0, "fist": 0.02, "hip": Vector3(106, 3, 0), "spine": Vector3(4, 0, 0), "head": Vector3(-42, 0, 0),
		"al": _b(1.0, 156.0, 20.0, 0.20, 0.06), "ar": _b(-1.0, 154.0, 21.0, 0.20, 0.06),
		"ll": _p(1.0, 12.0, 18.0), "lr": _p(-1.0, -30.0, 22.0), "fl": 38.0, "fr": 40.0}
	var v3 := {"air": true, "y": 0.0, "fist": 0.0, "hip": Vector3(158, 0, 0), "spine": Vector3(0, 0, 0), "head": Vector3(-40, 0, 0),
		"al": _b(1.0, 170.0, 17.0, 0.16, 0.04), "ar": _b(-1.0, 170.0, 17.0, 0.16, 0.04),
		"ll": _p(1.0, 6.0, 20.0), "lr": _p(-1.0, -14.0, 14.0), "fl": 38.0, "fr": 40.0}
	# ---- mola
	var m1 := {"air": true, "y": 0.0, "fist": 0.10, "hip": Vector3(177, 0, 0), "spine": Vector3(8, 0, 0), "head": Vector3(-34, 0, 0),
		"al": _b(1.0, 140.0, 66.0, 0.40, -0.10), "ar": _b(-1.0, 140.0, 66.0, 0.40, -0.10),
		"ll": _p(1.0, 88.0, 112.0, 0.16), "lr": _p(-1.0, 80.0, 116.0, 0.16), "fl": 6.0, "fr": 10.0}
	var m2 := Poses.p(m1, {"hip": Vector3(191, 0, 0), "spine": Vector3(12, 0, 0), "ll": _p(1.0, 104.0, 130.0, 0.18), "lr": _p(-1.0, 98.0, 132.0, 0.18), "fl": -4.0, "fr": 0.0})
	var m3 := {"air": true, "y": 0.0, "fist": 0.10, "hip": Vector3(214, 0, 0), "spine": Vector3(-2, 0, 0), "head": Vector3(-30, 0, 0),
		"al": _b(1.0, 171.0, 17.0, 0.16, 0.04), "ar": _b(-1.0, 171.0, 17.0, 0.16, 0.04),
		"ll": _p(1.0, 2.0, 5.0), "lr": _p(-1.0, -6.0, 5.0), "fl": 46.0, "fr": 46.0}
	var m4 := {"air": true, "y": 0.0, "fist": 0.06, "hip": Vector3(250, 4, 0), "spine": Vector3(-30, 0, 0), "head": Vector3(-26, 0, 0),
		"al": _b(1.0, 186.0, 18.0, 0.34, 0.18), "ar": _b(-1.0, 197.0, 20.0, 0.42, 0.24),
		"ll": _p(1.0, -18.0, 26.0), "lr": _p(-1.0, 16.0, 12.0), "fl": 42.0, "fr": 38.0}
	var m5 := {"air": true, "y": 0.0, "fist": 0.06, "hip": Vector3(322, -4, 3), "spine": Vector3(-20, 10, 0), "head": Vector3(-6, -6, 0),
		"al": _b(1.0, 200.0, 24.0, 0.74, 0.48), "ar": _b(-1.0, 242.0, 30.0, 0.86, 0.55),
		"ll": _p(1.0, -26.0, 50.0, 0.10), "lr": _p(-1.0, 46.0, 26.0, 0.10), "fl": 32.0, "fr": 20.0}
	var fim := _ar(EMENDA)
	fim["hip"] += Vector3(360, 0, 0)
	var fim2 := _ar(EMENDA + TAU * 0.12 / 1.15)
	fim2["hip"] += Vector3(360, 0, 0)
	# virada e mola são uma curva só, cortada no instante do toque: assim nada muda de velocidade na emenda
	var tudo := _curva([[0.0, v0], [0.17, v1], [0.34, v2], [0.50, v3], [0.60, m1], [0.69, m2], [0.83, m3], [0.93, m4], [1.10, m5], [1.34, fim], [1.46, fim2]])
	var va: Array = []
	var mo: Array = []
	for k in tudo:
		if k[0] <= VIRA + 0.0001:
			va.append([k[0], k[1]])
		if k[0] >= VIRA - 0.0001:
			mo.append([k[0] - VIRA, k[1].duplicate(true)])
	Poses._add(sk, "lua_vira", va)
	Poses._add(sk, "lua_mola", mo)


# ------------------------------------------------------------------ voo
var p                        # o herói
var fase := 0                # 0 nada, 1 no ar, 2 virando para a árvore, 3 mãos no galho
var alvo := {}
var resta := 0.0             # segundos até a palma encostar
var g := G
var rumo := Vector3.FORWARD
var vel := 0.0
var erro := Vector3.ZERO     # diferença entre onde ele chegou e onde a conta queria: some aos poucos, nunca num pulo
var chegou := false
var ta := 0.0                # tempo de apoio
var vem := Vector3.ZERO
var bate := 15
var procura := 0.0
var solto := 9.0             # tempo desde que saiu do chão ou do galho
var mao_w := 0.0             # quanto a mão obedece ao galho
var seguidas := 0
var topo := {}               # altura de cada espécie


func _init(quem) -> void:
	p = quem


func comeca() -> void:
	var main = p.get_parent()
	var v := Vector3(p.velocity.x, 0, p.velocity.z)
	rumo = v.normalized()
	vel = clampf(v.length() * 1.06, 12.5, 16.5)
	fase = 1
	solto = 0.0
	mao_w = 0.0
	seguidas = 0
	alvo = {}
	if not mira():
		g = G
		p.velocity = Vector3(p.velocity.x, 10.0, p.velocity.z)
	p.play("p/lua_sai", 1.0, false, 0.10)
	main.fx.sound("pano", 0.8, -4.0)
	main.fx.sound("whoosh", 0.7, -7.0)
	main.fx.dust(p.global_position, 5, 1.8)
	main.fx.ring(p.global_position + Vector3(0, 0.1, 0), Color(1, 1, 1, 0.35), 2.6, 0.4)


# procura a árvore em que este salto pode cair. A mira perdoa um pouco: quem corre fugindo não calcula
func mira(voando := false, sobe := 0.0) -> bool:
	var w = p.get_parent().world
	var de: Vector3 = p.global_position
	var melhor := 1e9
	alvo = {}
	for k in w.chunks:
		var no: Node3D = w.chunks[k]
		var kind: int = no.get_meta("kind", -1)
		var q := Vector2(de.x - no.global_position.x, de.z - no.global_position.z)
		if kind < 0 or q.distance_to(q.clamp(Vector2.ZERO, Vector2(w.CHUNK, w.CHUNK))) > (64.0 if sobe > 0.0 else 44.0):
			continue
		var mms: Array = no.get_meta("mms")[0]
		if mms.is_empty():
			continue
		if not topo.has(kind):
			# o galho de verdade: o miolo das folhas mais altas, não o eixo do tronco (muita copa cresce torta)
			var m: Mesh = w.trees[kind][0] if w.trees[kind][0] else w.trees[kind][1]
			var y1: float = m.get_aabb().end.y
			var soma := Vector3.ZERO
			var n := 0
			for v in (m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				if v.y > y1 * 0.88:
					soma += v
					n += 1
			topo[kind] = Vector3(soma.x / maxi(n, 1), y1 * 0.93, soma.z / maxi(n, 1))
		var lista: Array = no.get_meta("props")[0]
		for i in lista.size():
			var tr: Transform3D = lista[i]
			var at: Vector3 = no.global_position + tr.origin
			var d := Vector3(at.x - de.x, 0, at.z - de.z)
			var longe := d.dot(rumo)
			if longe < 7.0 or longe > (62.0 if sobe > 0.0 else 42.0):
				continue
			var lado := (d - rumo * longe).length()
			if lado > 2.6 + longe * 0.12:
				continue
			var c: Vector3 = at + tr.basis * (topo[kind] as Vector3)
			var t := Vector2(c.x - de.x, c.z - de.z).length() / vel
			var dy := c.y + SOBRE - de.y
			# chega na árvore bem no alto do arco, onde o corpo não pesa
			var gg := 2.0 * dy / (t * t)
			if sobe > 0.0:
				# vindo de outra árvore ele já sai com o coice: a próxima é onde esse arco cai
				gg = 2.0 * (sobe * t - dy) / (t * t)
				if gg < 7.0 or gg > 21.0 or dy < -9.0 or sobe - gg * t < -19.0:
					continue
			elif gg < 5.5 or gg > 25.0 or dy < 1.2:
				continue
			if voando and (absf(gg * t - p.velocity.y) > 5.0 or t < 0.45):
				continue      # já no ar ele só aproveita a árvore que está no caminho dele
			var nota := absf(gg - G) * 0.6 + lado * 1.4 + longe * 0.05
			if nota < melhor and mms[0].get_instance_transform(i).basis.x.length() > 0.01:
				melhor = nota
				alvo = {"mms": mms, "i": i, "tr": tr, "c": c, "alto": c.y - at.y, "t": t, "g": gg}
	if alvo.is_empty():
		return false
	resta = alvo["t"]
	g = alvo["g"]
	return true


const SOBRE := -0.057        # do galho até a origem do corpo, no instante do toque


# chamado no lugar da gravidade comum
func anda(delta: float, stick: float) -> void:
	var main = p.get_parent()
	procura -= delta
	if alvo.is_empty() and fase == 1 and solto > 0.25 and p.velocity.y > 1.0 and procura <= 0.0 and stick > 0.3:
		procura = 0.12
		var hv := Vector3(p.velocity.x, 0, p.velocity.z)
		if hv.length() > 8.0:
			rumo = hv.normalized()
			vel = clampf(hv.length(), 12.5, 16.8)
			if mira(true):
				solto = 0.0
	if alvo.is_empty():
		# a mola ainda está empurrando: ele não pula de uma velocidade para outra
		var hz := Vector3(p.velocity.x, 0, p.velocity.z)
		if hz.length() < vel and hz.length() > 1.0:
			var novo := hz.normalized() * move_toward(hz.length(), vel, delta * 60.0)
			p.velocity.x = novo.x
			p.velocity.z = novo.z
		mao_w = 1.0 - smoothstep(0.0, 0.13, solto) if mao_w > 0.0 else 0.0
		solto += delta
		_larga(delta)
		p.velocity.y -= G * (1.9 if p.velocity.y > 0.0 and not main.btn["pulo"] else 1.0) * delta
		var a: String = p.anim.assigned_animation
		var chao: float = p.altitude()
		if p.velocity.y < 0.0 and chao < -p.velocity.y * 0.36 + 0.3:
			p.play("p/lua_chega", 1.0, false, 0.19)
		elif a in ["p/lua_sai", "p/lua_mola"] and p.anim.is_playing():
			pass
		elif a != "p/lua_chega":
			var sai: bool = a == "p/lua_sai"
			p.play("p/lua_ar", 1.0, false, 0.12)
			if a != "p/lua_ar":
				p.anim.seek(fmod((0.575 if sai else 1.15 * EMENDA / TAU) + 0.12, 1.15))      # segue do ponto em que a saída parou
		return
	# quem vira o direcional para longe desiste da árvore
	var quer: Vector3 = main.move_dir()
	if fase == 1 and stick > 0.5 and quer.normalized().dot(rumo) < 0.35:
		alvo = {}
		g = G
		return
	resta -= delta
	var n := _no()
	# o último passo termina exatamente no galho, tenha o quadro o tamanho que tiver
	var falta := maxf(resta, delta)
	if resta < delta:
		resta = 0.0
	var d: Vector3 = n - p.global_position
	if d.length() / falta > 46.0 or p.get_slide_collision_count() > 0 and fase == 1 and solto > 0.3:
		# alguma coisa barrou o caminho: sem árvore desta vez
		alvo = {}
		g = G
		fase = 1
		p.velocity = p.velocity.limit_length(vel + 4.0)
		if p.anim.assigned_animation == "p/lua_vira":
			p.play("p/lua_ar", 1.0, false, 0.19)
		return
	if true:
		var quero := Vector3(d.x / falta, d.y / falta + 0.5 * g * falta - 0.5 * g * delta, d.z / falta)
		solto += delta
		_larga(delta)
		p.velocity = p.velocity.lerp(quero, 1.0 - exp(-22.0 * delta)) if solto < 0.22 else quero
	if fase == 1 and p.anim.assigned_animation == "p/lua_ar" and resta > VIRA + 0.02:
		# o moinho acerta o ritmo para os dois braços estarem subindo pela frente bem na hora de virar
		var tr := (resta - VIRA) / 1.15
		var anda_ := fposmod(0.82 - p.anim.current_animation_position / 1.15, 1.0)
		if anda_ + 1.0 - tr < tr - anda_:
			anda_ += 1.0
		p.anim.speed_scale = clampf(anda_ / tr, 0.45, 1.7)
	if fase == 1 and resta <= VIRA:
		fase = 2
		p.play("p/lua_vira", 1.0, false, 0.18)
		main.fx.sound("pano", 1.1, -5.0)
	elif fase == 1 and p.anim.assigned_animation == "p/lua_sai" and not p.anim.is_playing():
		p.play("p/lua_ar", 1.0, false, 0.12)
		p.anim.seek(0.575 + 0.12)
	mao_w = smoothstep(0.16, 0.0, resta) if fase == 2 else (1.0 - smoothstep(0.0, 0.13, solto) if mao_w > 0.0 else 0.0)
	if resta <= 0.0:
		encosta()


# onde fica a origem do corpo com as palmas no galho
func _no() -> Vector3:
	return alvo["c"] + Vector3(0, SOBRE, 0) - rumo * 0.42


func encosta() -> void:
	var main = p.get_parent()
	fase = 3
	ta = 0.0
	chegou = false
	vem = p.velocity
	mao_w = 1.0
	seguidas += 1
	p.start_action("mola", APOIO + 0.3)
	bate = p.collision_mask if p.collision_mask != 0 else bate
	p.collision_mask = 0          # um terço de segundo em cima da copa: quem manda é a mão
	p.play("p/lua_mola", 1.0, true, 0.0)
	verga.append({"mms": alvo["mms"], "i": alvo["i"], "tr": alvo["tr"], "t": 0.0, "rumo": rumo, "alto": alvo["alto"]})
	main.fx.sound("folhas", 1.15, 0.0)
	main.fx.sound("dodge", 0.7, -5.0)
	main.fx.sound("crack", 0.45, -15.0)
	main.fx.shake(0.12)
	main.ajustes.buzz(25)
	folhas(alvo["c"], 16)


# A CONTA DA MOLA. O corpo passa por cima das mãos: chega a 15,5 m/s, os braços absorvem, seguram, e a árvore devolve a 14 m/s para cima.
# Cada linha: [instante, valor, velocidade]. A altura do corpo SAI do braço, do galho e do giro, então a palma nunca descola
const FRENTE := [[0.0, -0.42, 15.5], [0.13, 0.02, 1.0], [0.21, 0.07, 1.0], [0.33, 0.34, 10.0]]
const BRACO := [[0.0, 0.482, -6.0], [0.12, 0.31, -0.7], [0.20, 0.23, 0.2], [0.33, 0.482, 3.0]]
const CEDE := [[0.0, 0.0, -0.8], [0.18, -0.42, 0.0], [0.33, 0.0, 12.0]]
const COICE := 14.1          # velocidade para cima ao sair: dois saltos de lua de altura (10,6 m acima da copa)
const TOMBO := [[0.0, 158.0], [0.10, 177.0], [0.19, 191.0], [0.33, 214.0]]
static func _seg(k: Array, t: float) -> float:
	for i in k.size() - 1:
		if t <= float(k[i + 1][0]):
			var h: float = k[i + 1][0] - k[i][0]
			var u := (t - float(k[i][0])) / h
			var u2 := u * u
			var u3 := u2 * u
			return k[i][1] * (2.0 * u3 - 3.0 * u2 + 1.0) + k[i][2] * h * (u3 - 2.0 * u2 + u) + k[i + 1][1] * (3.0 * u2 - 2.0 * u3) + k[i + 1][2] * h * (u3 - u2)
	return k[-1][1]


static func funda(t: float) -> float:
	return clampf(-_seg(CEDE, t) / 0.42, -0.2, 1.1)


# onde o corpo está em volta do galho
func _corpo(t: float) -> Vector2:
	t = clampf(t, 0.0, APOIO)
	var s = p.skeleton
	var no_peito: Vector3 = s.get_bone_global_pose(s.find_bone("upperarm_l")).origin.lerp(s.get_bone_global_pose(s.find_bone("upperarm_r")).origin, 0.5)
	var x := _seg(FRENTE, t)
	# ombro de verdade, medido no corpo deste quadro; o braço dá o resto
	var dx := x + no_peito.z
	var a := _seg(BRACO, t)
	return Vector2(x, _seg(CEDE, t) + sqrt(maxf(a * a - dx * dx, 0.002)) - no_peito.y)


# palmas no galho: o corpo desce na mola dos braços, a árvore verga junto, e os dois devolvem
func apoia(delta: float) -> void:
	var main = p.get_parent()
	ta += delta
	var c := _corpo(ta)
	var n: Vector3 = alvo["c"] + rumo * c.x + Vector3(0, c.y, 0)
	if not chegou:
		chegou = true
		erro = p.global_position + p.velocity * 0.0 - n
		erro += vem * delta
	n += erro * (1.0 - smoothstep(0.0, 0.12, ta))
	# quem chega despencando afunda mais: o braço engole a queda antes de devolver
	n.y += minf(vem.y, 0.0) * ta * exp(-ta / 0.022)
	p.velocity = ((n - p.global_position) / maxf(delta, 0.0001)).limit_length(40.0)
	p.face(rumo)
	if ta >= APOIO:
		_solta(main)


func _solta(main) -> void:
	fase = 1
	p.action = ""
	p.collision_mask = bate
	var quer: Vector3 = main.move_dir()
	if quer.length() > 0.3:
		rumo = rumo.slerp(quer.normalized(), 0.5).normalized() if quer.normalized().dot(rumo) > -0.3 else rumo
	vel = clampf(vel * 1.05, 14.0, 16.8)
	solto = 0.0
	var antes := alvo
	alvo = {}
	g = G
	# segurando pular, ele emenda na próxima árvore
	if main.btn["pulo"] and mira(false, COICE) and alvo["mms"] == antes["mms"] and alvo["i"] == antes["i"]:
		alvo = {}
	if alvo.is_empty():
		g = G
		p.velocity = rumo * 10.0 + Vector3(0, COICE, 0)
	else:
		p.velocity = rumo * 10.0 + Vector3(0, COICE, 0)
	main.fx.sound("whoosh", 0.9, -2.0)
	main.fx.sound("pano", 0.7, -2.0)
	main.fx.ring_facing(p.global_position + Vector3(0, 0.6, 0), (rumo + Vector3(0, 0.6, 0)).normalized(), Color(1, 1, 1, 0.5), 3.2)
	main.ajustes.buzz(35)
	folhas(antes["c"], 26)
	p.kick = 0.8


# a mão não para no ar quando solta: sai com o coice do galho e passa a acompanhar o corpo
func _larga(delta: float) -> void:
	if mao_w > 0.0 and fase == 1:
		var k := smoothstep(0.0, 0.05, solto)
		c_ult += (Vector3(0, 12.0, 0).lerp(p.velocity, k)) * delta


func pousa() -> void:
	if p.collision_mask == 0:
		p.collision_mask = bate
	fase = 0
	alvo = {}
	mao_w = 0.0


# ponto do pulso de cada mão, no mundo
func mao(sd: String) -> Vector3:
	var lado := rumo.cross(Vector3.UP).normalized() * (-1.0 if sd == "l" else 1.0)
	return alvo_c() + lado * 0.19


var c_ult := Vector3.ZERO
func alvo_c() -> Vector3:
	if not alvo.is_empty() and fase in [2, 3]:
		c_ult = alvo["c"] + (_vergou(ta) if fase == 3 else Vector3.ZERO)
	return c_ult


# ------------------------------------------------------------------ a árvore sente
var verga: Array = []
func _vergou(t: float) -> Vector3:
	return Vector3(0, _seg(CEDE, clampf(t, 0.0, APOIO)), 0)


func arvores(delta: float) -> void:
	for v in verga.duplicate():
		v["t"] += delta
		var t: float = v["t"]
		var tomba := 0.0
		var desce := -_seg(CEDE, t) if t < APOIO else 0.0
		if t >= APOIO:
			# solta: volta passando do ponto, cada vez menos
			var s := t - APOIO
			var s1 := exp(-1.9 * s) * smoothstep(0.0, 0.10, s)
			tomba = -0.95 * sin(s * 7.6) * s1
			desce = -0.28 * sin(s * 13.0) * s1
		var tr: Transform3D = v["tr"]
		var ax := Vector3.UP.cross(v["rumo"]).normalized()
		var alto: float = v["alto"]
		var bs := Basis(ax, tomba / alto) * Basis.from_scale(Vector3(1.0 + desce * 0.04, 1.0 - desce / alto, 1.0 + desce * 0.04)) * tr.basis
		if t > 3.2:
			bs = tr.basis
			verga.erase(v)
		for mm in v["mms"]:
			if is_instance_valid(mm) and v["i"] < mm.instance_count:
				mm.set_instance_transform(v["i"], Transform3D(bs, tr.origin))


func folhas(at: Vector3, n: int) -> void:
	var main = p.get_parent()
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.85
	c.amount = n
	c.lifetime = 2.6
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.9
	c.direction = Vector3(0, 0.6, 0) - rumo * 0.4
	c.spread = 75.0
	c.initial_velocity_min = 1.0
	c.initial_velocity_max = 4.2
	c.gravity = Vector3(0, -2.4, 0)
	c.damping_min = 0.8
	c.damping_max = 1.8
	c.angular_velocity_min = -260.0
	c.angular_velocity_max = 260.0
	c.angle_max = 360.0
	c.scale_amount_min = 0.7
	c.scale_amount_max = 1.7
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.13)
	c.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://sky/petala.png")
	c.material_override = m
	c.color = Color(0.92, 0.96, 1.0) if main.world.planet == 2 else Color(0.40, 0.52, 0.22)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(c)
	c.global_position = at
	c.emitting = true
	main.get_tree().create_timer(3.4).timeout.connect(c.queue_free)
