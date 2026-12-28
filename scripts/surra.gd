extends RefCounted
# Os dois no chão. Espaço da cena: ele deitado de costas com a cabeça para +X; o outro montado, olhando para +X.
# Primeiro se resolve quem apanha (o alvo existe antes do golpe), depois quem bate, e o que o golpe faz volta por molas.
var F                       # o filme (ou o palco de teste)
var t := 0.0
var socos: Array = []       # [hora do impacto, força, mão "r"/"l"]
var alvo := Vector3.ZERO    # bochecha, no espaço da cena
var gola := Vector3.ZERO
var nariz := Vector3.ZERO
var y0 := 0.0


# valor por horas: [[hora, valor, jeito]...]; jeito: s suave, i acelera, o freia, x passa do ponto
static func K(tt: float, k: Array):
	if tt <= k[0][0]:
		return k[0][1]
	for i in range(1, k.size()):
		if tt < k[i][0]:
			var u: float = (tt - k[i - 1][0]) / (k[i][0] - k[i - 1][0])
			match k[i][2] if k[i].size() > 2 else "s":
				"s": u = u * u * (3.0 - 2.0 * u)
				"i": u = u * u * u
				"o": u = 1.0 - pow(1.0 - u, 3.0)
				"x": u = 1.0 + 2.2 * pow(u - 1.0, 3.0) + 1.2 * pow(u - 1.0, 2.0)
			return k[i - 1][1] + (k[i][1] - k[i - 1][1]) * u
	return k[-1][1]


# mola solta: 0 antes, sobe seco e balança até parar
static func mola(d: float, freq: float, some: float) -> float:
	return 0.0 if d <= 0.0 else sin(d * freq * TAU) * exp(-d * some)


# empurrão que fica um pouco e volta devagar
static func pulso(d: float, sobe: float, desce: float) -> float:
	if d <= 0.0:
		return 0.0
	return (1.0 - exp(-d / sobe)) * exp(-d / desce)


# ---------- a entrada: ele passa a perna por cima e desce um joelho de cada vez
var montou := -9.0          # hora em que começou a se ajoelhar (-9: já está montado)
var largou := 99.0          # hora em que o punho desiste
var treme := 0.0            # o punho armado que não desce
var levanta := 99.0         # hora em que solta a gola e fica de pé
var olha_para := Vector3.INF
var olha_k := 0.0
var n_socos := 0
var bateu := Callable()     # chamado no instante do contato: (força, qual)
var caiu := Callable()      # a cabeça encontra o chão


# ---------- relógio: a cena anda por aqui, e o próximo soco espera o toque com o punho armado
var espera := false
func passo(delta: float) -> void:
	var t0 := t
	t += delta
	susto_m *= exp(-delta * 4.0)
	olha_k = move_toward(olha_k, 0.0 if olha_para == Vector3.INF else 1.0, delta * 2.2)
	for s in socos:
		if s[0] > t0 and s[0] <= t and not espera and bateu.is_valid():
			n_socos += 1
			bateu.call(s[1], n_socos)
		if s[0] + 0.075 > t0 and s[0] + 0.075 <= t and caiu.is_valid():
			caiu.call(s[1])
	if espera and not socos.is_empty():
		socos[-1][0] = maxf(socos[-1][0], t + 0.17)


func arma_soco(mao: String, forca: float) -> void:
	socos.append([t + 0.66, forca, mao])
	espera = true


func solta() -> void:
	if not espera:
		return
	espera = false
	socos[-1][0] = maxf(t + 0.15, socos[-1][0] if socos[-1][0] > t + 0.30 else 0.0)


# desiste: o punho armado baixa sem bater
func desiste() -> void:
	largou = t
	treme = 0.0


func _antes(h: float) -> Array:
	# o soco mais recente e o próximo, vistos desta hora
	var foi: Array = [-9.0, 0.0, "r"]
	var vem: Array = [99.0, 0.0, "r"]
	for s in socos:
		if s[0] <= h:
			foi = s
		else:
			vem = s
			break
	return [foi, vem]


# ------------------------------------------------------------------ quem apanha
func vilao(c) -> void:
	var q := _antes(t)
	var foi: Array = q[0]
	var vem: Array = q[1]
	var d: float = t - foi[0]
	var f: float = foi[1]
	var lado := -1.0 if foi[2] == "r" else 1.0          # a cabeça foge do punho
	var cansa: float = clampf(socos.find(foi) / 7.0, 0.0, 1.0) if d < 90.0 and foi[1] > 0.0 else 0.0
	var resp := sin(t * TAU * 0.55)
	# puxado pela gola: o peito sobe; no soco a cabeça volta ao chão e o tronco cai junto
	var puxa: float = K(t, [[0.0, 0.25], [0.45, 1.0, "o"]]) * (1.0 - 0.85 * pulso(d, 0.05, 0.42) * f)
	var senta: float = pulso(t - montou - 1.02, 0.05, 0.45) if montou > -5.0 else 0.0      # o peso senta: o ar sai
	if montou > -5.0:
		puxa *= smoothstep(1.15, 1.6, t - montou)
	puxa *= 1.0 - 0.85 * smoothstep(0.0, 0.7, t - levanta)
	var medo: float = clampf(1.0 - (vem[0] - t) / 0.55, 0.0, 1.0) * float(vem[0] < 90.0) * (1.0 - cansa) * (1.0 - smoothstep(0.0, 0.8, t - largou))
	var torce := lado * f * (16.0 * pulso(d - 0.03, 0.05, 0.35) + 5.0 * mola(d - 0.03, 2.4, 5.0))
	# quadril: o peso de cima prende; o golpe sacode e arrasta um tico
	var pel := Vector3(0.0 + 0.018 * f * pulso(d, 0.06, 0.5), 0.135 + 0.006 * resp - 0.018 * f * pulso(d, 0.03, 0.10) - 0.012 * senta, 0.02 * lado * -f * pulso(d - 0.02, 0.05, 0.3))
	var bas := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	bas = bas * Basis(Vector3.UP, deg_to_rad(torce * 0.35))
	c.quadril(pel, bas)
	c.tronco(Vector3(6.0 + 27.0 * puxa + 1.5 * resp + 13.0 * senta, torce, 0.0))
	# cabeça: chicote para o lado, bate no chão, quica pequeno e volta mole
	var gira := lado * f * (64.0 * pulso(d, 0.028, 0.55) + 12.0 * mola(d - 0.05, 3.0, 6.0))
	var tomba := lado * f * 16.0 * pulso(d - 0.01, 0.04, 0.5)
	var nuca := lerpf(16.0, -4.0, puxa) - 26.0 * f * pulso(d, 0.03, 0.40) + 9.0 * mola(d - 0.10, 3.4, 9.0) * f
	c.cabeca(Vector3(nuca + 14.0 * senta + 10.0 * medo - 14.0 * cansa * (1.0 - medo), gira - lado * -8.0 * medo, tomba))
	alvo = c.onde("Head", Vector3(0.070 * -lado, 0.055, 0.075))
	nariz = c.onde("Head", Vector3(0.0, 0.085, 0.13))
	gola = c.onde("spine_03", Vector3(-0.01, 0.185, 0.085))
	# mão do lado do punho tenta cobrir e chega tarde; a outra segura o pulso de quem prende
	var cobre: float = medo * (1.0 - pulso(d, 0.03, 0.3) * f)
	var esq0 := Vector3(0.30, 0.16, 0.46)
	var esq1: Vector3 = nariz + Vector3(-0.02, 0.10, 0.13)
	var joga := Vector3(0.10, 0.16, 0.26) * f * pulso(d, 0.04, 0.35)
	var pl: Vector3 = esq0.lerp(esq1, cobre * 0.9) + joga
	pl.y = maxf(pl.y, 0.055)
	c.braco("l", pl, Vector3(-0.35, -0.25, 1.0), Vector3(0.25, 0.75 * cobre + 0.05, -0.55 - 0.3 * cobre).normalized() if cobre > 0.3 else Vector3(0.8, 0.05, -0.4), Vector3(0.1, 0.5, 0.8) if cobre > 0.3 else Vector3(0, 1, 0.1), 0.28, Vector3(0, 10.0 * cobre, 6.0), 0.35)
	var pr: Vector3 = gola + Vector3(-0.13, 0.10, -0.10)
	pr = pr.lerp(Vector3(0.24, 0.06, -0.50), K(cansa, [[0.0, 0.0], [0.45, 0.15], [0.75, 1.0]]))
	c.braco("r", pr + Vector3(0.02, -0.02, -0.02) * f * pulso(d, 0.04, 0.3), Vector3(-0.3, -0.2, -1.0), Vector3(-0.35, 0.65, 0.65), Vector3(0.3, 0.55, -0.75), lerpf(0.80, 0.2, cansa), Vector3.ZERO, 0.2)
	# pernas: um joelho sobe com o choque e o calcanhar arrasta; a outra só estica
	var chute: float = f * pulso(d - 0.05, 0.06, 0.45)
	var tr := 0.02 * f * mola(d - 0.05, 5.0, 5.0)
	c.perna("l", Vector3(-0.66 + 0.17 * chute + 0.05 * medo, 0.075, 0.20 + tr), Vector3(-0.1, 1.0, 0.35), Vector3(-0.35, 0.90, 0.25), Vector3(-0.9, -0.35, 0.1))
	c.perna("r", Vector3(-0.86 + 0.06 * chute, 0.080 + 0.05 * chute, -0.19 - tr), Vector3(-0.1, 1.0, -0.25), Vector3(-0.30, 0.85, -0.42), Vector3(-0.9, -0.35, -0.1))


# ------------------------------------------------------------------ quem bate
func heroi(c) -> void:
	var q := _antes(t)
	var foi: Array = q[0]
	var vem: Array = q[1]
	var d: float = t - foi[0]
	var ate: float = vem[0] - t
	var f: float = foi[1]
	var g: float = vem[1]
	var s: String = foi[2] if d < 0.38 or vem[0] > 90.0 else vem[2]
	var sg := 1.0 if s == "r" else -1.0           # direita = +Z
	# armar: 0.62 a 0.16 s antes; descer: 0.13 s
	var arma: float = 0.0
	if vem[0] < 90.0:
		arma = smoothstep(0.66, 0.17, ate) * lerpf(0.72, 1.0, clampf(g, 0.0, 1.0)) * (1.0 - smoothstep(0.0, 1.5, t - largou))
	var desce: float = 0.0
	if vem[0] < 90.0:
		desce = pow(clampf(1.0 - ate / 0.135, 0.0, 1.0), 2.0)
	var bate: float = exp(-maxf(d, 0.0) / 0.26) * f if d >= 0.0 and f > 0.0 else 0.0
	var fundo: float = pulso(d, 0.035, 0.20) * f          # o corpo passa do ponto
	var peso := maxf(desce * g, bate)
	var carga := arma * (1.0 - desce)
	# cansa de verdade: o peito sobe mais a cada soco
	var folego := clampf(n_socos / 6.0, 0.0, 1.0)
	var resp := sin(t * TAU * lerpf(0.50, 0.85, folego) + 1.0) * (1.0 + 2.2 * folego)
	var tr := treme * (sin(t * 71.0) + 0.6 * sin(t * 113.0 + 1.0))
	# quadril: sobe e gira para trás ao armar, senta com o golpe
	var pel := Vector3(-0.115 - 0.045 * carga + 0.075 * peso + 0.03 * fundo, 0.375 + 0.060 * carga - 0.030 * peso - 0.02 * fundo + 0.004 * resp, 0.030 * sg * carga - 0.02 * sg * peso)
	var bas := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	bas = Basis(Vector3.UP, deg_to_rad(sg * (-20.0 * carga + 17.0 * peso))) * bas
	bas = bas * Basis(Vector3.RIGHT, deg_to_rad(15.0 - 13.0 * carga + 17.0 * peso + 6.0 * fundo))
	# m: 0 de pé com um pé de cada lado, 1 montado
	var m := 1.0
	if montou > -5.0:
		m = smoothstep(0.05, 1.05, t - montou)
	m *= 1.0 - smoothstep(0.25, 1.35, t - levanta)
	var pe_m := 1.0 - m
	if pe_m > 0.0:
		pel = pel.lerp(Vector3(-0.20, 0.90, 0.0), pe_m) + Vector3(-0.10, 0, 0) * sin(m * PI)
		bas = bas.slerp(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)) * Basis(Vector3.RIGHT, deg_to_rad(8.0 + 26.0 * sin(m * PI))), pe_m)
	c.quadril(pel, bas)
	# tronco: abre girando para trás, fecha torcendo e caindo em cima
	c.tronco(Vector3(20.0 - 17.0 * carga + 21.0 * peso + 8.0 * fundo + 1.6 * resp, sg * (-34.0 * carga + 27.0 * peso + 5.0 * fundo), sg * (6.0 * carga - 9.0 * peso)), [0.26, 0.33, 0.41])
	c.cabeca_para(nariz.lerp(olha_para if olha_para != Vector3.INF else nariz, smoothstep(0.0, 1.0, olha_k)), Vector3(-4.0 * carga + 5.0 * fundo, 0, sg * -5.0 * carga))
	# o punho: arco por fora, de trás da orelha até a bochecha. O alvo manda depois que encosta
	var folga := Vector3(-0.045, 0.055, 0.055 * sg)
	var hit: Vector3 = alvo + folga * 0.40
	var alto := Vector3(-0.24, 1.17, 0.40 * sg)
	var guarda := Vector3(0.12, 0.70, 0.27 * sg)
	var pos: Vector3 = guarda.lerp(alto, smoothstep(0.0, 1.0, arma))
	if desce > 0.0:
		var meio := Vector3(0.20, 0.98, 0.46 * sg)
		pos = alto.lerp(meio, desce).lerp(meio.lerp(hit, desce), desce)
	if d >= 0.0 and f > 0.0 and d < 0.62:
		var solta := smoothstep(0.10, 0.62, d)
		var enfia: Vector3 = hit + Vector3(0.012, -0.02, -0.05 * sg) * fundo
		enfia.y = maxf(enfia.y, 0.10)
		pos = enfia.lerp(guarda, solta)
	pos += Vector3(0.004, 0.006, 0.005) * tr
	pos = pos.lerp(Vector3(-0.12, 0.80, 0.30 * sg), pe_m)
	var outro := "l" if s == "r" else "r"
	var dedos: Vector3 = Vector3(0.55, 0.75, 0.10 * sg).lerp(Vector3(0.62, -0.62, -0.42 * sg), maxf(desce, bate)).normalized()
	c.braco(s, pos, Vector3(-0.75, -0.15 - 0.4 * peso, 0.85 * sg), dedos, Vector3(0.2, 0.55, 0.75 * sg), 1.0, Vector3(0, -14.0 * carga + 18.0 * peso, 7.0 * carga), -1.0)
	# a mão que prende a gola: puxa para cima ao armar, empurra para baixo no golpe
	var ag := smoothstep(0.95, 1.25, t - montou) if montou > -5.0 else 1.0
	ag *= 1.0 - smoothstep(0.0, 0.35, t - levanta)
	var pg: Vector3 = Vector3(-0.10, 0.62 + 0.20 * pe_m, -0.28 * sg).lerp(gola + Vector3(-0.035, 0.030 + 0.03 * carga - 0.015 * peso, 0.0), ag)
	c.braco(outro, pg, Vector3(-0.7, 0.1, -0.9 * sg), Vector3(0.55, -0.80, 0.15 * sg), Vector3(0.55, 0.45, -0.60 * sg), 0.95, Vector3(0, 8.0, 0.0))
	# joelhos no chão dos dois lados da cintura, peito do pé deitado atrás. Na entrada desce um, depois o outro
	for pq in [["r", 1.0, 0.10, 0.62], ["l", -1.0, 0.50, 1.02]]:
		var z: float = pq[1]
		var b := 1.0
		if montou > -5.0:
			b = smoothstep(pq[2], pq[3], t - montou)
		b *= 1.0 - smoothstep(0.20 + (0.45 if z > 0.0 else 0.0), 0.75 + (0.45 if z > 0.0 else 0.0), t - levanta)
		var torn := Vector3(-0.10, 0.085, 0.27 * z).lerp(Vector3(-0.37, 0.075, 0.235 * z), b) + Vector3(0, 0.05 * sin(b * PI), 0)
		var ponta := Vector3(1.0, -0.05, 0.12 * z).lerp(Vector3(0.0, -1.0, 0.0), minf(b * 1.6, 1.0)) if b < 0.62 else Vector3(0.0, -1.0, 0.0).lerp(Vector3(-1.0, -0.12, 0.0), (b - 0.62) / 0.38)
		var peito := Vector3(0.05, 1.0, 0.0).lerp(Vector3(1.0, 0.0, 0.0), minf(b * 1.6, 1.0)) if b < 0.62 else Vector3(1.0, 0.0, 0.0).lerp(Vector3(0.05, -1.0, 0.0), (b - 0.62) / 0.38)
		c.perna(pq[0], torn, Vector3(1.0, -0.35 * b, 0.42 * z), ponta.normalized(), peito.normalized())


# ------------------------------------------------------------------ o menino: agachado, queixo no peito, as mãos tampando os ouvidos
var susto_m := 0.0          # sobressalto pedido de fora
var solta_mao := 99.0       # hora em que ele tira as mãos dos ouvidos
func menino(c) -> void:
	var k: float = c.a.model.scale.y
	var d: float = t - float(_antes(t)[0][0])
	var susto: float = pulso(d - 0.10, 0.04, 0.32) * float(_antes(t)[0][1]) + 0.8 * susto_m
	var choro := absf(sin(t * TAU * 0.9)) * 0.6 + 0.4 * sin(t * TAU * 2.3)
	var ol := smoothstep(0.0, 1.1, t - solta_mao)
	c.quadril(Vector3(0, 0.215 - 0.012 * susto, -0.16) * k, Basis(Vector3.RIGHT, deg_to_rad(18.0)))
	c.tronco(Vector3(62.0 + 7.0 * susto + 2.0 * choro - 24.0 * ol, 0, 0))
	c.cabeca(Vector3(lerpf(34.0, -34.0, ol) + 9.0 * susto, 0, 0))
	for sd in ["l", "r"]:
		var s := 1.0 if sd == "l" else -1.0
		# palma na orelha, dedos para trás e para cima, cotovelo fechado para a frente
		var ore: Vector3 = c.onde("Head", Vector3(0.112 * s, 0.075, 0.000))
		var joe := Vector3(0.15 * s, 0.44, 0.24) * k
		c.braco(sd, ore.lerp(joe, ol), Vector3(0.45 * s, -0.9, 0.75), Vector3(0.0, 0.85, -0.5).lerp(Vector3(-0.5 * s, 0.0, 0.8), ol), Vector3(s, 0.1, 0.1).lerp(Vector3(0.0, 1.0, 0.2), ol), 0.12, Vector3(0, 8.0, 9.0 + 16.0 * susto) * (1.0 - ol))
		c.perna(sd, Vector3(0.12 * s, 0.085, 0.02) * k, Vector3(0.22 * s, 0.6, 1.0), Vector3(0.22 * s, -0.05, 1.0), Vector3(0, 1, 0))


# ------------------------------------------------------------------ no filme
const Corpo := preload("res://scripts/corpo.gd")
static func prende(F_, quem_apanha: String, quem_bate: String, onde: Vector3) -> void:
	var S = load("res://scripts/surra.gd").new()
	S.F = F_
	F_.S = S
	var b := Node3D.new()
	F_.add_child(b)
	b.position = onde
	S.assenta(b)
	S.liga(quem_apanha, b, S.vilao)
	S.liga(quem_bate, b, S.heroi)
	F_.S_ordem = [quem_apanha, quem_bate]


# o chão inclina: os dois inclinam junto
func assenta(b: Node3D) -> void:
	if not F.R.get("pisa", false):
		return
	var w = F.main.world
	var p := b.global_position
	var h := 0.45
	var n := Vector3(w.ground(p.x - h, p.z) - w.ground(p.x + h, p.z), 2.0 * h, w.ground(p.x, p.z - h) - w.ground(p.x, p.z + h)).normalized()
	b.global_position.y = w.ground(p.x, p.z)
	b.global_transform.basis = Basis(Quaternion(Vector3.UP, n)) * b.global_transform.basis


func liga(k: String, b: Node3D, f: Callable) -> void:
	var a = F.A[k]
	a.position = b.position
	a.reach.clear()
	F.maos.erase(k)
	a.guia = Corpo.new(a, b)
	a.guia_f = f


func crianca(k: String, onde: Vector3, yaw: float) -> void:
	var b := Node3D.new()
	F.add_child(b)
	b.position = onde
	b.rotation.y = yaw
	assenta(b)
	liga(k, b, menino)
	F.S_ordem.append(k)


static func livra(F_, k: String) -> void:
	F_.A[k].guia = null
	F_.S_ordem.erase(k)
