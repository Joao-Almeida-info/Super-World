extends RefCounted
# Os dois no chão. Espaço da cena: ele deitado de costas com a cabeça para +X; o outro montado, olhando para +X.
# Primeiro se resolve quem apanha (o alvo existe antes do golpe), depois quem bate, e o que o golpe faz volta por molas.
var F                       # o filme (ou o palco de teste)
var t := 0.0
var socos: Array = []       # [hora do impacto, força, mão "r"/"l"]
var alvo := Vector3.ZERO    # bochecha, no espaço da cena
var gola := Vector3.ZERO
var pano_ok := false
var pano_c = null            # o corpo de quem está com a camisa na mão do outro
var pano_era := Vector3.ZERO
var pulso_h := Vector3.ZERO     # o pulso da mão que segura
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
	# pendurado no punho o tempo quase para: é onde dói
	if t - hb > 0.07 and t - hb < 0.82:
		delta *= 0.34
	t += delta
	susto_m *= exp(-delta * 4.0)
	if F != null and F.get("aperto") != null and F._e_de_segurar():
		dobra = lerpf(dobra, 0.18 + 0.82 * F.aperto, 1.0 - exp(-9.0 * delta))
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
	if not pano_ok:
		pano_ok = true
		var g3: Vector3 = c._rest("spine_03")
		c.a.prepara_garra(Vector3(0.0, 1.385, g3.z))
		pano_c = c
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
	var firme := 0.0
	if pulso_h != Vector3.ZERO and t < levanta:
		# agarra o pulso de quem segura a camisa: a palma encosta por fora, os dedos dão a volta
		firme = smoothstep(1.25, 1.6, t - montou) if montou > -5.0 else 1.0
		pr = pr.lerp(pulso_h + Vector3(-0.030, 0.012, -0.040), firme)
	pr = pr.lerp(Vector3(0.24, 0.06, -0.50), K(cansa, [[0.0, 0.0], [0.45, 0.15], [0.75, 1.0]]))
	c.braco("r", pr + Vector3(0.02, -0.02, -0.02) * f * pulso(d, 0.04, 0.3), Vector3(-0.3, -0.2, -1.0), Vector3(-0.35, 0.65, 0.65), Vector3(0.3, 0.55, -0.75), lerpf(0.80, 0.2, cansa), Vector3.ZERO, 0.2)
	# pernas: um joelho sobe com o choque e o calcanhar arrasta; a outra só estica
	var chute: float = f * pulso(d - 0.05, 0.06, 0.45)
	var tr := 0.02 * f * mola(d - 0.05, 5.0, 5.0)
	c.perna("l", Vector3(-0.66 + 0.17 * chute + 0.05 * medo, 0.075, 0.20 + tr), Vector3(-0.1, 1.0, 0.35), Vector3(-0.35, 0.90, 0.25), Vector3(-0.9, -0.35, 0.1))
	c.perna("r", Vector3(-0.86 + 0.06 * chute, 0.080 + 0.05 * chute, -0.19 - tr), Vector3(-0.1, 1.0, -0.25), Vector3(-0.30, 0.85, -0.42), Vector3(-0.9, -0.35, -0.1))


static func cena_p(c, p: Vector3) -> Vector3:
	return c.cena.global_transform * p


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
	var pg: Vector3 = Vector3(-0.10, 0.62 + 0.20 * pe_m, -0.28 * sg).lerp(gola + Vector3(-0.055 - 0.035 * carga, 0.080 + 0.045 * carga - 0.035 * peso + 0.004 * tr, -0.012 * sg), ag)
	c.braco(outro, pg, Vector3(-0.7, 0.1, -0.9 * sg), Vector3(0.55, -0.80, 0.15 * sg), Vector3(0.55, 0.45, -0.60 * sg), 1.0, Vector3(0, 8.0 - 10.0 * carga, 6.0 * carga))
	# o pano vai junto: entra na mão quando ela fecha, estica quando ele arma, e volta mole quando ele solta
	if pano_c != null:
		var dd := Vector3(0.55, -0.80, 0.15 * sg).normalized()
		var kk := Vector3(0.55, 0.45, -0.60 * sg)
		kk = (kk - dd * kk.dot(dd)).normalized()
		var palma: Vector3 = pg - dd * 0.004 - kk * 0.020
		var quanto := smoothstep(0.86, 1.0, ag) if t < levanta else exp(-7.0 * (t - levanta)) * cos(20.0 * (t - levanta))
		if t < levanta:
			pano_era = palma
		pulso_h = c.onde("hand_" + outro)
		pano_c.a.agarra(cena_p(c, pano_era), quanto, 0.55 * smoothstep(0.0, 0.3, t - levanta) if t >= levanta else 0.0)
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


# ------------------------------------------------------------------ em pé: o soco que levanta do chão, e a joelhada
# Origem = pés de quem apanha. Ele olha para -X; o outro vem de -X olhando para +X.
var hb := 99.0              # hora do soco na barriga
var hj := 99.0              # hora da joelhada
var ventre := Vector3.ZERO
var ombro_v := Vector3.ZERO
var cara_v := Vector3.ZERO

static func _giro(yaw: float, frente: float, lado := 0.0) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(frente)) * Basis(Vector3.BACK, deg_to_rad(lado))


func vilao_pe(c) -> void:
	var u := t - hb
	var k := t - hj
	var resp := sin(t * TAU * 1.1)
	var pend := 1.0 if u > 0.14 and u < 0.95 else 0.0          # pendurado no punho: treme
	var vib := pend * sin(t * 58.0) * 0.004
	var pel: Vector3 = K(u, [[-0.3, Vector3(0, 0.985, 0)], [0.0, Vector3(0.0, 0.985, 0)], [0.05, Vector3(0.10, 1.0, 0), "o"], [0.20, Vector3(0.13, 1.09, 0), "o"], [0.92, Vector3(0.12, 1.07, 0)], [1.12, Vector3(0.10, 0.84, 0), "i"], [1.42, Vector3(0.06, 0.475, 0.0), "i"], [1.56, Vector3(0.06, 0.495, 0.0)]])
	var incl: float = K(u, [[0.0, 0.0], [0.06, 16.0, "o"], [0.25, 24.0], [0.95, 20.0], [1.42, 26.0]])
	var tr: float = K(u, [[0.0, -4.0], [0.07, 50.0, "o"], [0.25, 60.0, "o"], [0.90, 52.0], [1.42, 58.0], [1.9, 48.0]])
	var cab: float = K(u, [[0.0, -4.0], [0.045, -34.0, "o"], [0.17, 30.0, "o"], [0.34, 12.0], [0.9, -6.0], [1.42, 34.0], [2.2, 22.0]])
	# a joelhada desmonta tudo para trás: a cabeça vai primeiro, o peito atrás dela, o quadril por último
	var voa := 0.0
	if k > 0.0:
		pel = K(k, [[0.0, pel], [0.10, Vector3(0.12, 0.60, 0), "o"], [0.30, Vector3(0.46, 0.42, 0)], [0.46, Vector3(0.66, 0.145, 0), "i"], [0.56, Vector3(0.70, 0.175, 0), "o"], [0.68, Vector3(0.72, 0.135, 0), "i"]])
		incl = K(k, [[0.0, incl], [0.12, -8.0, "o"], [0.32, -52.0], [0.46, -78.0, "i"], [0.60, -88.0]])
		tr = K(k, [[0.0, tr], [0.09, -14.0, "o"], [0.30, -20.0], [0.46, 10.0], [0.62, 4.0], [1.3, 12.0]])
		cab = K(k, [[0.0, cab], [0.05, -48.0, "o"], [0.30, -34.0], [0.46, 16.0, "i"], [0.55, -16.0, "o"], [0.68, 6.0], [1.4, 10.0]])
		voa = smoothstep(0.0, 0.12, k)
	c.quadril(pel + Vector3(0, vib, vib * 0.5), _giro(-90.0, incl, 2.0 * pend * sin(t * 9.0)))
	c.tronco(Vector3(tr + 1.6 * resp * float(u > 1.3), 0, 0))
	c.cabeca(Vector3(cab, 6.0 * smoothstep(0.1, 0.5, u), 0))
	ventre = c.onde("spine_02", Vector3(0.0, 0.0, 0.115))
	ombro_v = c.onde("spine_03", Vector3(-0.15, 0.20, -0.01))
	cara_v = c.onde("Head", Vector3(0.0, 0.06, 0.10))
	for sd in ["l", "r"]:
		var s := 1.0 if sd == "l" else -1.0          # esquerda dele = +Z
		var solto: Vector3 = Vector3(-0.10, 0.84, 0.33 * s)
		var joga: Vector3 = Vector3(-0.52, 1.02, 0.24 * s)
		var agarra: Vector3 = ventre + Vector3(-0.17, 0.06 if s > 0.0 else -0.03, 0.075 * s)
		var aperta: Vector3 = c.onde("spine_02", Vector3(0.07 * s, -0.02 + 0.03 * s, 0.165))
		var m: Vector3 = K(u, [[0.0, solto], [0.09, joga, "o"], [0.22, joga + Vector3(0, -0.10, 0)], [0.46, agarra], [0.94, agarra], [1.25, aperta]])
		if u > 1.25:
			m = aperta
		if u > 0.46 and u < 0.94:
			m = agarra
		if k > 0.0:
			var caido := Vector3(0.95, 0.06, 0.46 * s)
			m = K(k, [[0.0, m], [0.16, pel + Vector3(-0.25, 0.42, 0.50 * s), "o"], [0.36, pel + Vector3(0.15, 0.55, 0.62 * s)], [0.56, Vector3(1.10, 0.06, 0.60 * s), "i"], [0.68, Vector3(1.10, 0.09, 0.58 * s)], [0.9, caido]])
			m.y = maxf(m.y, 0.055)
		var seg := smoothstep(0.30, 0.46, u) * (1.0 - smoothstep(0.90, 1.0, u))
		var dedo: Vector3 = Vector3(-0.2, -1.0, 0.0).lerp(Vector3(-0.9, 0.1, -0.3 * s), smoothstep(0.0, 0.08, u))
		dedo = dedo.lerp(Vector3(0.1, -0.35, -1.0 * s), smoothstep(0.30, 0.46, u))
		var costas: Vector3 = Vector3(0.0, 0.0, s).lerp(Vector3(-0.6, 0.8, 0.0), smoothstep(0.0, 0.3, u))
		dedo = dedo.lerp(Vector3(0.6, 0.1, 0.8 * s), voa)
		costas = costas.lerp(Vector3(0, 1, 0), voa)
		c.braco(sd, m, Vector3(0.5, -0.7, 0.75 * s).lerp(Vector3(0.2, -0.3, s), voa), dedo, costas, lerpf(lerpf(0.30, 0.05, smoothstep(0.0, 0.05, u)), 0.70, seg) * (1.0 - 0.8 * voa), Vector3(0, 10.0 * seg, 0), 0.25)
		# pernas: o pé sai do chão pendurado, volta, o joelho cede
		var tz := 0.135 * s
		var an: Vector3 = K(u, [[0.0, Vector3(0.02 + 0.03 * s, 0.085, tz)], [0.06, Vector3(0.05 + 0.03 * s, 0.10, tz)], [0.22, Vector3(0.13 + 0.05 * s, 0.205, tz * 0.8), "o"], [0.92, Vector3(0.11 + 0.03 * s, 0.185, tz * 0.8)], [1.08, Vector3(0.12 + 0.03 * s, 0.10, tz), "i"], [1.42, Vector3(0.44, 0.080, tz)]])
		var pt: Vector3 = K(u, [[0.0, Vector3(-1, -0.05, 0.25 * s)], [0.22, Vector3(-0.45, -0.95, 0.05 * s)], [0.92, Vector3(-0.45, -0.95, 0.05 * s)], [1.08, Vector3(-1, -0.3, 0.1 * s)], [1.25, Vector3(-0.1, -1.0, 0.0)], [1.42, Vector3(1.0, -0.15, 0.0)]])
		var pe: Vector3 = K(u, [[0.0, Vector3(0, 1, 0)], [0.22, Vector3(-0.95, 0.45, 0)], [0.92, Vector3(-0.95, 0.45, 0)], [1.08, Vector3(-0.3, 1, 0)], [1.25, Vector3(-1.0, 0.1, 0)], [1.42, Vector3(-0.1, -1.0, 0.0)]])
		var jo := Vector3(-1.0, 0.10, 0.22 * s)
		if k > 0.0:
			an = K(k, [[0.0, an], [0.16, Vector3(0.36, 0.14, tz * 1.2)], [0.40, Vector3(0.12, 0.24 + 0.05 * s, tz * 1.5)], [0.60, Vector3(0.04 + 0.10 * s, 0.080, tz * 1.6), "i"]])
			pt = K(k, [[0.0, pt], [0.16, Vector3(0.1, -1.0, 0.0)], [0.40, Vector3(-0.8, 0.2, 0.2 * s)], [0.60, Vector3(-0.35, 0.90, 0.28 * s)]])
			pe = K(k, [[0.0, pe], [0.16, Vector3(-1.0, 0.0, 0)], [0.40, Vector3(-0.2, 1.0, 0)], [0.60, Vector3(-0.9, -0.35, 0)]])
			jo = jo.lerp(Vector3(-0.15, 1.0, 0.25 * s), smoothstep(0.1, 0.4, k))
		c.perna(sd, an, jo, pt.normalized(), pe.normalized())


func heroi_pe(c) -> void:
	var u := t - hb
	var k := t - hj
	var resp := sin(t * TAU * 0.42)
	# o soco: o quadril entra antes do ombro, o braço vai por último; depois as pernas esticam e levantam o homem
	var pel: Vector3 = K(u, [[-0.45, Vector3(-0.80, 0.925, -0.10)], [-0.16, Vector3(-0.88, 0.80, -0.12)], [0.0, Vector3(-0.68, 0.80, -0.20), "i"], [0.06, Vector3(-0.645, 0.815, -0.22), "o"], [0.22, Vector3(-0.625, 0.895, -0.24), "o"], [0.92, Vector3(-0.64, 0.88, -0.24)], [1.35, Vector3(-0.98, 0.925, -0.16)]])
	var gir: float = K(u, [[-0.45, 0.0], [-0.16, -34.0], [-0.04, 14.0, "i"], [0.05, 26.0, "o"], [0.92, 20.0], [1.4, 0.0]])
	var inc: float = K(u, [[-0.45, 2.0], [-0.16, 16.0], [0.0, 14.0], [0.22, 2.0, "o"], [0.92, 4.0], [1.4, 2.0]])
	var tor: float = K(u, [[-0.45, 0.0], [-0.13, -30.0], [0.0, 16.0, "i"], [0.05, 26.0, "o"], [0.92, 18.0], [1.4, 0.0]])
	var cur: float = K(u, [[-0.45, 4.0], [-0.16, 20.0], [0.0, 22.0], [0.22, 6.0, "o"], [0.92, 8.0], [1.4, 5.0]])
	var tro: float = K(k, [[-0.42, 0.0], [-0.16, 1.0], [0.05, 0.6], [0.45, 0.0]])          # puxa para baixo
	var joe: float = K(k, [[-0.22, 0.0], [0.0, 1.0, "i"], [0.10, 1.0], [0.42, 0.0]])
	pel = pel.lerp(Vector3(-1.00, 0.89, -0.10), tro).lerp(Vector3(-0.90, 0.945, -0.10), joe)
	c.quadril(pel, _giro(90.0 + gir + 16.0 * joe, inc - 14.0 * joe + 8.0 * tro))
	c.tronco(Vector3(cur + 1.2 * resp + 16.0 * tro + 8.0 * joe, tor - 6.0 * joe, 0), [0.26, 0.33, 0.41])
	c.cabeca_para(cara_v if u > -0.1 else ventre + Vector3(0, 0.35, 0), Vector3(3.0, 0, 0))
	# a direita bate: mora embaixo, sobe para dentro da barriga com a palma para cima
	var guarda: Vector3 = pel + Vector3(0.04, -0.09, 0.29)
	var funda: float = K(u, [[-0.02, 0.0], [0.05, 0.085, "o"], [0.22, 0.105], [0.80, 0.095], [0.98, -0.05]])
	var dentro: Vector3 = ventre + Vector3(-0.035 + funda, -0.015, 0.0)
	var m: Vector3 = guarda
	if u < 0.0:
		m = K(u, [[-0.45, guarda], [-0.16, Vector3(-1.00, 0.80, 0.24)], [0.0, dentro, "i"]])
	elif u < 0.80:
		m = dentro
	else:
		m = dentro.lerp(guarda, smoothstep(0.80, 1.45, u))
	var nuca: Vector3 = cara_v + Vector3(0.12, 0.10, 0.0)
	var puxa := clampf(tro, 0.0, 1.0)
	m = m.lerp(nuca + Vector3(0, 0, 0.06), puxa)
	var sobe := smoothstep(-0.16, 0.0, u) * (1.0 - smoothstep(0.85, 1.4, u))
	if puxa > 0.02:
		c.braco("r", m, Vector3(-0.3, -0.5, 1.0), Vector3(0.75, 0.0, -0.55), Vector3(0.45, 0.6, 0.5), lerpf(0.9, 0.55, puxa), Vector3(0, 10.0 * puxa, 0), 0.2)
	else:
		c.braco("r", m, Vector3(-0.8, -0.75, 0.45), Vector3(0.2, -1.0, 0.0).lerp(Vector3(0.9, 0.35, 0.0), sobe), Vector3(0.1, 0.1, 1.0).lerp(Vector3(0.25, -1.0, 0.15), sobe), 1.0, Vector3(0, 16.0 * sobe, 0), -1.0 if u < 1.0 else 0.3)
	# a esquerda segura o ombro dele: é o que não deixa o corpo escapar do soco
	var seg := smoothstep(-0.06, 0.10, u) * (1.0 - smoothstep(0.86, 1.05, u))
	var me: Vector3 = (pel + Vector3(0.04, -0.09, -0.29)).lerp(ombro_v + Vector3(-0.02, 0.045, 0.0), seg).lerp(nuca + Vector3(0, 0, -0.06), puxa)
	c.braco("l", me, Vector3(-0.4, -0.6, -1.0), Vector3(0.15, -1.0, 0.1).lerp(Vector3(0.9, -0.25, 0.25), maxf(seg, puxa)), Vector3(0.0, 0.1, -1.0).lerp(Vector3(0.1, 1.0, 0.0), maxf(seg, puxa)), lerpf(0.55, 0.62, seg), Vector3(0, 12.0 * maxf(seg, puxa), 0), 0.2)
	# pernas: passo comprido, calcanhar de trás levanta com o golpe
	var fr: Vector3 = K(u, [[-0.45, Vector3(-0.66, 0.085, -0.13)], [-0.16, Vector3(-0.46, 0.085, -0.34)], [0.95, Vector3(-0.46, 0.085, -0.34)], [1.12, Vector3(-0.72, 0.13, -0.32)], [1.35, Vector3(-0.90, 0.085, -0.28)]])
	var tr: Vector3 = K(u, [[-0.45, Vector3(-0.82, 0.085, 0.13)], [-0.16, Vector3(-1.09, 0.10, 0.09)], [0.10, Vector3(-1.04, 0.15, 0.05)], [0.95, Vector3(-1.00, 0.14, 0.05)], [1.35, Vector3(-1.06, 0.085, -0.02)]])
	var solta := smoothstep(-0.02, 0.12, u) * (1.0 - smoothstep(0.95, 1.3, u))
	fr = fr.lerp(Vector3(-0.93, 0.085, -0.20), maxf(tro, joe))
	c.perna("l", fr, Vector3(1.0, 0.1, -0.18), Vector3(1.0, -0.05, -0.20), Vector3(0, 1, 0))
	var joelho := Vector3(-0.60, 0.42, 0.02)
	c.perna("r", tr.lerp(Vector3(-1.32, 0.13, 0.04), tro).lerp(joelho, joe), Vector3(1.0, 0.1 + 0.9 * joe, 0.20 * (1.0 - joe)), Vector3(1.0, -0.05 - 0.75 * solta - 1.6 * joe, 0.25 * (1.0 - joe)).normalized(), Vector3(0.75 * solta + 1.6 * joe, 1.0, 0).normalized())


# corre, o pé prende, as mãos chegam antes do peito; e ele se vira no chão para ver quem vem
var tp := 99.0
func tropeca(c) -> void:
	var u := t - tp
	var pel: Vector3 = K(u, [[0.0, Vector3(0, 0.93, 0)], [0.16, Vector3(0.34, 0.84, 0)], [0.40, Vector3(0.80, 0.44, 0), "i"], [0.52, Vector3(0.92, 0.36, 0), "o"], [0.90, Vector3(0.98, 0.42, 0)], [1.30, Vector3(1.10, 0.26, 0.02)], [1.55, Vector3(1.18, 0.135, 0.0), "i"], [2.2, Vector3(1.26, 0.135, 0.0)]])
	var vira: float = K(u, [[0.0, 90.0], [0.80, 90.0], [1.18, 20.0], [1.55, -90.0]])
	var inc: float = K(u, [[0.0, 14.0], [0.16, 34.0, "i"], [0.42, 78.0], [0.60, 70.0], [0.85, 62.0], [1.18, 18.0], [1.55, -34.0]])
	var tr: float = K(u, [[0.0, 10.0], [0.20, 14.0], [0.42, -14.0], [0.62, 14.0], [1.18, 26.0], [1.55, 14.0]])
	c.quadril(pel, _giro(vira, inc))
	c.tronco(Vector3(tr, 0, 0))
	c.cabeca(Vector3(K(u, [[0.0, -10.0], [0.42, -44.0], [0.62, -8.0], [1.0, 10.0], [1.55, 14.0]]), 0, 0))
	for sd in ["l", "r"]:
		var s := 1.0 if sd == "l" else -1.0
		# enquanto olha para +X a esquerda dele é -Z; virado, vira +Z
		var chao := Vector3(1.42, 0.055, -0.24 * s)
		var atras := pel + Vector3(0.42, 0.0, 0.30 * s)
		atras.y = 0.055
		var corre: Vector3 = pel + Vector3(0.22 * s, 0.20, -0.25 * s)
		var m: Vector3 = K(u, [[0.0, corre], [0.18, pel + Vector3(0.55, 0.20, -0.26 * s), "o"], [0.40, chao, "i"], [0.85, chao], [1.18, Vector3(1.30, 0.30, 0.05 + 0.30 * s)], [1.55, atras]])
		if u > 1.55:
			m = atras
		var ap := smoothstep(0.1, 0.35, u)
		var dedo: Vector3 = Vector3(0.6, -0.6, 0).lerp(Vector3(1.0, 0.0, -0.3 * s), ap).lerp(Vector3(0.6, 0.0, 0.8 * s), smoothstep(1.0, 1.5, u))
		c.braco(sd, m, Vector3(-0.3, 0.2, -1.0 * s).lerp(Vector3(0.3, 0.2, 1.0 * s), smoothstep(0.95, 1.45, u)), dedo, Vector3(0, 1, 0), 0.10, Vector3.ZERO, 0.1)
		# o pé direito prende na terra; o esquerdo ainda tenta o passo
		var an: Vector3
		if s < 0.0:
			an = K(u, [[0.0, Vector3(-0.42, 0.12, 0.10)], [0.22, Vector3(-0.30, 0.13, 0.10)], [0.44, Vector3(0.10, 0.12, 0.13)], [0.85, Vector3(0.42, 0.08, 0.13)], [1.18, Vector3(0.72, 0.10, 0.02)], [1.55, Vector3(0.62, 0.080, -0.18)], [2.2, Vector3(0.60, 0.080, -0.18)]])
		else:
			an = K(u, [[0.0, Vector3(0.30, 0.20, -0.10)], [0.20, Vector3(0.52, 0.10, -0.12)], [0.44, Vector3(0.30, 0.13, -0.14)], [0.85, Vector3(0.50, 0.08, -0.14)], [1.18, Vector3(0.88, 0.16, 0.38)], [1.55, Vector3(0.50, 0.080, 0.20)], [2.2, Vector3(0.44, 0.080, 0.20)]])
		var fim := smoothstep(1.05, 1.5, u)
		var pt := Vector3(1.0, -0.4, 0).lerp(Vector3(-0.6, -0.8, 0), smoothstep(0.2, 0.5, u)).lerp(Vector3(-0.8, 0.55, 0.2 * s), fim)
		var pe := Vector3(0.3, 1, 0).lerp(Vector3(0.6, -0.7, 0), smoothstep(0.2, 0.5, u)).lerp(Vector3(0.5, 0.8, 0), fim)
		c.perna(sd, an, Vector3(1.0, -0.35, -0.15 * s).lerp(Vector3(-0.2, 1.0, 0.22 * s), fim), pt.normalized(), pe.normalized())


static func cai(F_, k: String, onde: Vector3) -> void:
	var S = load("res://scripts/surra.gd").new()
	S.F = F_
	F_.S = S
	S.tp = 0.0
	var b := Node3D.new()
	F_.add_child(b)
	b.position = onde
	S.assenta(b)
	S.liga(k, b, S.tropeca)
	F_.S_ordem = [k]


# ------------------------------------------------------------------ amarrados. Frente do lugar = -Z
# sentado contra a estaca, os braços presos atrás dela, a cabeça caída
static func atado(c) -> void:
	var tt := Time.get_ticks_msec() * 0.001
	var r := sin(tt * 1.7)
	c.quadril(Vector3(0, 0.115, 0.045), _giro(180.0, -14.0))
	c.tronco(Vector3(26.0 + 2.0 * r, 3.0, -4.0))
	c.cabeca(Vector3(34.0 + 1.5 * r, 9.0, 6.0))
	for sd in ["l", "r"]:
		var s := -1.0 if sd == "l" else 1.0
		c.braco(sd, Vector3(0.045 * s, 0.24 - 0.03 * s, 0.35), Vector3(0.9 * s, -0.1, 0.45), Vector3(-0.55 * s, -0.75, 0.1), Vector3(0.1 * s, 0.1, 1.0), 0.35, Vector3(0, -22.0, 0), 0.1)
	c.perna("l", Vector3(-0.17, 0.080, -0.86), Vector3(-0.35, 1.0, 0.0), Vector3(-0.35, 0.90, -0.25), Vector3(0, 0.35, 0.9))
	c.perna("r", Vector3(0.20, 0.085, -0.52), Vector3(0.30, 1.0, -0.2), Vector3(0.20, 0.02, -1.0), Vector3(0, 1, 0))


# de bruços, os pulsos cruzados nas costas, o rosto para o lado
static func embrulhado(c) -> void:
	var tt := Time.get_ticks_msec() * 0.001 + float(c.a.get_instance_id() % 7)
	var r := sin(tt * 1.5)
	c.quadril(Vector3(0, 0.125, 0.25), Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)) * Basis(Vector3.UP, deg_to_rad(7.0)))
	c.tronco(Vector3(-5.0 - 0.8 * r, 3.0, 5.0))
	c.cabeca(Vector3(-13.0, 66.0, 0.0))
	for sd in ["l", "r"]:
		var s := -1.0 if sd == "l" else 1.0
		c.braco(sd, Vector3(-0.045 * s, 0.285 + 0.02 * s, 0.10), Vector3(1.0 * s, 0.25, 0.15), Vector3(-0.85 * s, 0.05, 0.45), Vector3(0, 1.0, 0.1), 0.42, Vector3(0, -16.0, 0), 0.1)
		c.perna(sd, Vector3(0.075 * s, 0.11, 1.08 - 0.03 * s), Vector3(0.1 * s, -1.0, 0.0), Vector3(0.1 * s, -0.55, 0.85), Vector3(0, -0.85, -0.5))


static func de_pe(F_, quem_apanha: String, quem_bate: String, onde: Vector3) -> void:
	var S = load("res://scripts/surra.gd").new()
	S.F = F_
	F_.S = S
	var b := Node3D.new()
	F_.add_child(b)
	b.position = onde
	S.assenta(b)
	S.liga(quem_apanha, b, S.vilao_pe)
	S.liga(quem_bate, b, S.heroi_pe)
	F_.S_ordem = [quem_apanha, quem_bate]


# ------------------------------------------------------------------ criança: um prende o outro no chão e dobra dois dedos para trás
var dobra := 0.0            # 0 a 1
var estalo := 99.0          # hora em que quebra
var pulso_m := Vector3.ZERO
func preso(c) -> void:
	var k := dobra
	var resp := sin(t * TAU * lerpf(0.5, 1.0, k))
	var q := pulso(t - estalo, 0.02, 0.35)
	var bas := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	c.quadril(Vector3(0.0, 0.135 + 0.006 * resp, 0.0), bas * Basis(Vector3.UP, deg_to_rad(-6.0)))
	c.tronco(Vector3(7.0 + 1.6 * resp + 12.0 * q, -8.0 - 4.0 * k, 0))
	# não grita: vira o rosto para o outro lado e trava o pescoço
	c.cabeca(Vector3(10.0 - 6.0 * k + 14.0 * q, 20.0 + 26.0 * k, 5.0 * k + 0.6 * k * sin(t * 47.0)))
	pulso_m = Vector3(0.40, 0.30 + 0.004 * k * sin(t * 53.0), -0.30)
	c.braco("r", pulso_m, Vector3(-0.4, -0.15, -0.8), Vector3(0.10, 0.98, 0.0), Vector3(-0.95, 0.10, 0.2), 0.14, Vector3.ZERO, 0.0)
	c.dobra_dedos("r", ["ring", "pinky"], 58.0 * k + 45.0 * q + (34.0 if t > estalo else 0.0))
	# a outra mão arranha a terra
	c.braco("l", Vector3(0.12 + 0.03 * k, 0.055, 0.40), Vector3(-0.2, 0.2, 1.0), Vector3(0.6, -0.2, 0.3), Vector3(0, 1, 0.1), 0.15 + 0.6 * k, Vector3.ZERO, 0.2)
	for sd in ["l", "r"]:
		var s := 1.0 if sd == "l" else -1.0
		c.perna(sd, Vector3(-0.72 + 0.10 * k * (1.0 if s > 0.0 else 0.2) - 0.05 * s, 0.075, 0.17 * s), Vector3(-0.1, 1.0, 0.3 * s), Vector3(-0.35, 0.90, 0.25 * s), Vector3(-0.9, -0.35, 0.1 * s))


func quem_prende(c) -> void:
	var k := dobra
	var resp := sin(t * TAU * 0.55 + 1.0)
	var bas := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	bas = Basis(Vector3.UP, deg_to_rad(12.0)) * bas * Basis(Vector3.RIGHT, deg_to_rad(20.0 + 8.0 * k))
	c.quadril(Vector3(-0.08, 0.375 + 0.004 * resp, -0.03), bas)
	c.tronco(Vector3(20.0 + 12.0 * k + 1.5 * resp, 8.0, -4.0))
	c.cabeca_para(nariz if olha_k < 0.5 else pulso_m, Vector3(0, 0, 4.0))
	nariz = Vector3(0.62, 0.22, 0.02)
	# a direita prende o pulso no lugar; a esquerda empurra os dois dedos
	c.braco("l", pulso_m + Vector3(-0.015, 0.085 + 0.02 * k, -0.035), Vector3(-0.5, 0.5, -1.0), Vector3(0.85, 0.25 - 0.5 * k, 0.45), Vector3(-0.2, 0.9, -0.4), 0.72, Vector3(0, 10.0, 0), 0.0)
	c.braco("r", pulso_m + Vector3(-0.03, -0.085, 0.02), Vector3(-0.6, -0.2, 0.9), Vector3(0.70, -0.10, -0.70), Vector3(-0.2, 0.9, 0.3), 0.74, Vector3(0, 12.0, 0), 0.0)
	for z in [1.0, -1.0]:
		c.perna("r" if z > 0.0 else "l", Vector3(-0.37, 0.075, 0.235 * z), Vector3(1.0, -0.35, 0.42 * z), Vector3(-1.0, -0.12, 0.0), Vector3(0.05, -1.0, 0.0))


static func dedos(F_, embaixo: String, em_cima: String, onde: Vector3, escala: float) -> void:
	var S = load("res://scripts/surra.gd").new()
	S.F = F_
	F_.S = S
	var b := Node3D.new()
	F_.add_child(b)
	b.position = onde
	b.scale = Vector3.ONE * escala
	S.liga(embaixo, b, S.preso)
	S.liga(em_cima, b, S.quem_prende)
	F_.S_ordem = [embaixo, em_cima]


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


# ------------------------------------------------------------------ o pau. Quem segura manda na direção dele: a mão fecha em volta, não o contrário
var hp := 99.0              # hora em que o pau quebra no ombro de quem não sai do lugar
var hf := 99.0              # hora em que o que sobrou quebra no braço de quem está no chão
var ombro_h := Vector3.ZERO
var olhos_h := Vector3.ZERO
var antebraco := Vector3.ZERO
var pau: Node3D             # inteiro
var toco: Node3D            # o que fica na mão
var larga := 99.0           # hora em que a mão abre
var cai_de := Transform3D()
var bate_chao := Callable()


func traz_pau(b: Node3D, inteiro: String, resto: String) -> void:
	var O = load("res://scripts/objetos.gd")
	pau = O.make(inteiro)
	b.add_child(pau)
	toco = O.make(resto)
	b.add_child(toco)
	toco.visible = false


# mão fechada no pau: pos é o punho, d para onde o pau aponta, costas o lado de fora da mão
func _segura(c, sd: String, pos: Vector3, d: Vector3, cotovelo: Vector3, costas: Vector3, ombro := Vector3.ZERO) -> Vector3:
	d = d.normalized()
	var k := (costas - d * costas.dot(d)).normalized()
	var dedos := d.cross(k) if sd == "r" else k.cross(d)
	c.braco(sd, pos, cotovelo, dedos, k, 1.0, ombro, 0.0)
	return pos - dedos * 0.028 - k * 0.034


func _poe_pau(n: Node3D, onde: Vector3, d: Vector3) -> void:
	if n == null:
		return
	d = d.normalized()
	var x := d.cross(Vector3(0.0, 0.0, 1.0) if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	n.transform = Transform3D(Basis(x, d, x.cross(d)), onde)


# solto no ar: cai girando, bate, deita
func _cai_toco(h: float) -> void:
	if toco == null:
		return
	var u := t - h
	var y0t := cai_de.origin.y
	var tq := sqrt(maxf(y0t - 0.03, 0.01) / 4.9)
	var g := minf(u / tq, 1.0)
	var o := cai_de.origin + Vector3(0.10, 0, 0.05) * g
	o.y = lerpf(y0t, 0.03, g * g) + 0.05 * maxf(sin(clampf((u - tq) / 0.18, 0.0, 1.0) * PI), 0.0)
	var d0: Vector3 = cai_de.basis.y
	var d1 := Vector3(0.75, 0.02, 0.66)
	_poe_pau(toco, o, d0.lerp(d1, g * g))
	if g >= 1.0 and bate_chao.is_valid():
		bate_chao.call()
		bate_chao = Callable()


# ---- A. Origem = pés de quem apanha sem piscar, que olha para +X. O outro vem de +X, com as duas mãos no pau
func heroi_pau(c) -> void:
	var u := t - hp
	var resp := sin(t * TAU * 0.30)
	var e := pulso(u, 0.035, 0.42)
	var b := mola(u, 2.6, 6.0)
	# o pé não sai do lugar: o golpe desce pelo ombro, o quadril desvia, o joelho cede um dedo
	c.quadril(Vector3(-0.012 * e, 0.925 - 0.028 * e + 0.004 * b, 0.030 * e + 0.004 * b), _giro(90.0 + 4.0 * e, 2.0, 0.0))
	c.tronco(Vector3(5.0 + 1.2 * resp + 6.0 * e, 7.0 * e, 11.0 * e + 2.0 * b))
	c.cabeca_para(olhos_v if olhos_v != Vector3.ZERO else Vector3(0.9, 1.6, 0), Vector3(3.0 + 8.0 * e, 0, 13.0 * e + 3.0 * b))
	ombro_h = c.onde("spine_03", Vector3(0.135, 0.215, 0.0))
	olhos_h = c.onde("Head", Vector3(0.0, 0.10, 0.09))
	for sd in ["l", "r"]:
		var s := -1.0 if sd == "l" else 1.0          # esquerda dele = -Z
		var m := Vector3(0.055 + 0.03 * e, 0.80 - (0.035 if sd == "l" else 0.0) * e, 0.275 * s + 0.03 * e)
		c.braco(sd, m, Vector3(-0.9, 0.0, 0.45 * s), Vector3(0.18, -1.0, -0.06 * s), Vector3(0.05, 0.1, s), 0.62 + 0.3 * smoothstep(0.1, 0.9, u), Vector3(0, 0, -7.0 * e if sd == "l" else 0.0), 0.2)
		c.perna(sd, Vector3(-0.03 - 0.05 * s, 0.085, 0.125 * s), Vector3(1.0, 0.1, 0.22 * s), Vector3(1.0, -0.05, 0.30 * s), Vector3(0, 1, 0))


var olhos_v := Vector3.ZERO
func vilao_pau(c) -> void:
	var u := t - hp
	var resp := sin(t * TAU * 1.0)
	var rec := smoothstep(2.35, 3.25, u)          # recua dois passos
	var pel: Vector3 = K(u, [[-0.85, Vector3(1.38, 0.72, 0.0)], [-0.34, Vector3(1.16, 0.95, -0.04)], [-0.16, Vector3(1.06, 0.95, -0.04)], [0.0, Vector3(1.02, 0.885, 0.0), "i"], [0.12, Vector3(0.97, 0.83, 0.05), "o"], [0.55, Vector3(1.00, 0.86, 0.04)], [1.15, Vector3(1.06, 0.92, 0.0)]])
	pel += Vector3(0.62 * rec, 0.012 * resp - 0.02 * sin(rec * TAU), 0)
	var gir: float = K(u, [[-0.85, -8.0], [-0.34, -40.0], [-0.14, -30.0], [0.0, 12.0, "i"], [0.12, 30.0, "o"], [0.6, 20.0], [1.2, 2.0]])
	var inc: float = K(u, [[-0.85, 26.0], [-0.34, -4.0], [0.0, 12.0, "i"], [0.12, 20.0, "o"], [0.6, 14.0], [1.2, 3.0], [2.4, 3.0], [2.7, -6.0], [3.2, 0.0]])
	var cur: float = K(u, [[-0.85, 30.0], [-0.34, -16.0], [-0.12, -10.0], [0.0, 16.0, "i"], [0.12, 30.0, "o"], [0.6, 22.0], [1.2, 14.0]])
	var tor: float = K(u, [[-0.85, 0.0], [-0.34, -26.0], [-0.12, -20.0], [0.0, 10.0, "i"], [0.12, 22.0, "o"], [0.6, 14.0], [1.2, 0.0]])
	c.quadril(pel, _giro(-90.0 + gir, inc))
	c.tronco(Vector3(cur + 2.4 * resp * float(u > 0.3), tor, 0), [0.28, 0.33, 0.39])
	# o impacto volta pelo pau: treme no braço de quem bateu
	var vib := 0.016 * mola(u, 11.0, 9.0)
	var alvo_p := ombro_h + Vector3(0.0, 0.01, -0.02)
	var dc := Vector3(-0.96, 0.03, 0.09).normalized()
	var fixo: Vector3 = alvo_p - dc * 0.46 + Vector3(0.0, 0.0, 0.0)
	var m: Vector3 = K(u, [[-0.85, Vector3(1.12, 0.62, -0.22)], [-0.34, Vector3(1.22, 1.60, -0.17)], [-0.15, Vector3(1.02, 1.82, -0.16)], [0.0, fixo, "i"], [0.12, Vector3(0.60, 0.98, 0.16), "o"], [0.55, Vector3(0.64, 0.95, 0.14)], [1.15, Vector3(0.70, 1.16, -0.06)]])
	var d: Vector3 = K(u, [[-0.85, Vector3(-0.35, 0.25, -0.9)], [-0.34, Vector3(0.86, 0.30, 0.14)], [-0.15, Vector3(0.35, 0.95, 0.02)], [0.0, dc, "i"], [0.12, Vector3(-0.40, -0.62, 0.68), "o"], [0.55, Vector3(-0.38, -0.55, 0.66)], [1.15, Vector3(-0.42, 0.90, 0.12)]])
	m += Vector3(0.62 * rec, vib + 0.01 * resp * float(u > 0.5), vib)
	var solta := smoothstep(0.0, 0.10, t - larga)
	var bai := smoothstep(0.0, 0.7, t - larga)
	var defende: Vector3 = pel + Vector3(-0.42, 0.36, -0.20)
	var cot: Vector3 = Vector3(-0.35, 0.15, -1.0).lerp(Vector3(0.35, -0.75, -0.55), smoothstep(-0.12, 0.2, u))
	if solta <= 0.0:
		var g := _segura(c, "r", m, d, cot, Vector3(0.15, 0.25, -1.0), Vector3(0, 8.0, 8.0 * smoothstep(-0.7, -0.3, u) * (1.0 - smoothstep(-0.1, 0.1, u))))
		var n: Node3D = pau if u < 0.02 else toco
		if pau:
			pau.visible = u < 0.02
			toco.visible = u >= 0.02
		_poe_pau(n, g, d)
		if n:
			cai_de = n.transform
	else:
		c.braco("r", m.lerp(defende, bai), cot, Vector3(-0.5, 0.75, 0.1), Vector3(0.85, 0.35, -0.3), 0.12, Vector3.ZERO, 0.3 * (1.0 - bai))
		_cai_toco(larga)
	# a outra mão no cabo; depois do golpe ela solta e fica no ar, sem saber
	var sl := smoothstep(0.62, 1.05, u)
	var cl: Vector3 = Vector3(-0.35, 0.10, 1.0).lerp(Vector3(0.35, -0.75, 0.55), smoothstep(-0.12, 0.2, u))
	if sl <= 0.0:
		_segura(c, "l", m - d.normalized() * 0.105, d, cl, Vector3(0.15, 0.25, 1.0), Vector3(0, 12.0, 0))
	else:
		var ar: Vector3 = (pel + Vector3(-0.20, 0.05, 0.36)).lerp(pel + Vector3(-0.40, 0.34, 0.24), smoothstep(2.3, 2.8, u))
		c.braco("l", (m - d.normalized() * 0.105 - Vector3(0.62 * rec, 0, 0)).lerp(ar, sl), cl, Vector3(-0.4, -0.9, 0.0).lerp(Vector3(-0.5, 0.8, 0.0), smoothstep(2.3, 2.8, u)), Vector3(0.2, 0.2, 1.0).lerp(Vector3(0.85, 0.35, 0.3), smoothstep(2.3, 2.8, u)), lerpf(0.9, 0.22, sl), Vector3.ZERO, 0.2)
	# olha o alvo, depois o toco na mão, depois quem não caiu
	var toco_p: Vector3 = m + Vector3(-0.05, 0.12, 0)
	var v: Vector3 = olhos_h.lerp(toco_p, smoothstep(0.55, 0.95, u) * (1.0 - smoothstep(2.25, 2.5, u)))
	c.cabeca_para(v if olhos_h != Vector3.ZERO else Vector3(0, 1.6, 0), Vector3(-6.0 * pulso(u, 0.03, 0.2), 0, 0))
	olhos_v = c.onde("Head", Vector3(0.0, 0.10, 0.09))
	# o passo entra junto com o golpe; o calcanhar de trás sai do chão
	var r1 := smoothstep(2.40, 2.75, u)
	var r2 := smoothstep(2.75, 3.10, u)
	var fr: Vector3 = K(u, [[-0.42, Vector3(1.10, 0.085, 0.17)], [-0.20, Vector3(0.84, 0.19, 0.18)], [-0.02, Vector3(0.68, 0.085, 0.21), "i"]])
	fr += Vector3(0.70 * r1, 0.09 * sin(r1 * PI), 0)
	var tr: Vector3 = K(u, [[-0.2, Vector3(1.46, 0.085, -0.16)], [0.05, Vector3(1.38, 0.14, -0.13)], [0.6, Vector3(1.36, 0.12, -0.13)], [1.2, Vector3(1.30, 0.085, -0.15)]])
	tr += Vector3(0.52 * r2, 0.09 * sin(r2 * PI), 0)
	var calc := smoothstep(-0.05, 0.08, u) * (1.0 - smoothstep(0.7, 1.2, u))
	c.perna("l", fr, Vector3(-1.0, 0.1, 0.20), Vector3(-1.0, -0.05, 0.22), Vector3(0, 1, 0))
	c.perna("r", tr, Vector3(-1.0, 0.1, -0.22), Vector3(-1.0, -0.05 - 0.55 * calc, -0.30).normalized(), Vector3(-0.55 * calc, 1.0, 0).normalized())


static func paulada(F_, quem_bate: String, quem_apanha: String, onde: Vector3) -> void:
	var S = load("res://scripts/surra.gd").new()
	S.F = F_
	F_.S = S
	var b := Node3D.new()
	F_.add_child(b)
	b.position = onde
	S.assenta(b)
	S.traz_pau(b, "pau", "pau_meio")
	S.hp = 0.85
	S.larga = 0.85 + 2.75
	S.liga(quem_apanha, b, S.heroi_pau)
	S.liga(quem_bate, b, S.vilao_pau)
	F_.S_ordem = [quem_apanha, quem_bate]


# ---- B. Origem = quadril de quem está sentado no chão, de costas para +X. O outro bate de cima, com uma mão só
func vilao_fim(c) -> void:
	var u := t - hf
	var resp := sin(t * TAU * 1.2)
	var e := pulso(u, 0.03, 0.30)
	var pel: Vector3 = K(u, [[-0.9, Vector3(-0.07, 0.135, 0)], [0.0, Vector3(-0.03, 0.135, 0)], [0.10, Vector3(0.02, 0.128, -0.02), "o"], [0.5, Vector3(0.0, 0.135, 0)]])
	var inc: float = K(u, [[-0.9, -34.0], [-0.22, -27.0], [0.0, -32.0], [0.10, -52.0, "o"], [0.40, -88.0, "i"], [0.50, -80.0, "o"], [0.64, -88.0, "i"]])
	var tr: float = K(u, [[-0.9, 15.0], [-0.22, 27.0], [0.0, 30.0], [0.10, 14.0, "o"], [0.40, -6.0], [0.62, 9.0], [1.5, 16.0]])
	var tw: float = K(u, [[-0.4, 0.0], [-0.1, 12.0], [0.0, 14.0], [0.10, -14.0, "o"], [0.6, -5.0], [1.4, -9.0]])
	c.quadril(pel, _giro(-90.0, inc))
	c.tronco(Vector3(tr + 2.2 * resp, tw, 0))
	c.cabeca(Vector3(K(u, [[-0.9, 14.0], [-0.2, 22.0], [0.0, 24.0], [0.06, -12.0, "o"], [0.40, -22.0], [0.47, 20.0, "o"], [0.62, 2.0], [1.4, 16.0]]), K(u, [[-0.4, 0.0], [-0.1, -26.0], [0.0, -28.0], [0.08, -52.0, "o"], [0.7, -30.0], [1.5, -18.0]]), 0))
	var cara := c.onde("Head", Vector3(0.0, 0.07, 0.10)) as Vector3
	var peito := c.onde("spine_02", Vector3(-0.02, 0.05, 0.150)) as Vector3
	# a esquerda (+Z) sobe para tapar o rosto e leva; depois ele abraça o braço
	var chao_l := pel + Vector3(0.42, -0.08, 0.30)
	var tapa: Vector3 = cara + Vector3(-0.17, 0.13, 0.02)
	var foge: Vector3 = cara + Vector3(0.10, 0.10, -0.26)
	var ml: Vector3 = K(u, [[-0.55, chao_l], [-0.20, tapa, "o"], [0.0, tapa], [0.10, foge, "o"], [0.45, peito + Vector3(-0.05, 0.12, -0.10)], [0.9, peito]])
	if u > 0.9:
		ml = peito
	elif u > -0.20 and u <= 0.0:
		ml = tapa
	var ap := smoothstep(-0.5, -0.22, u)
	var fim := smoothstep(0.30, 0.8, u)
	c.braco("l", ml, Vector3(0.2, -0.3, 1.0).lerp(Vector3(-0.35, -0.55, 0.9), ap), Vector3(0.5, 0.0, 0.85).lerp(Vector3(0.10, 0.85, -0.55), ap).lerp(Vector3(0.25, 0.15, -0.95), fim), Vector3(0, 1, 0).lerp(Vector3(-0.85, 0.25, 0.25), ap).lerp(Vector3(-0.2, 0.95, 0.1), fim), lerpf(0.10, 0.5, fim), Vector3(0, 8.0 * ap, 6.0 * ap), 0.2)
	antebraco = (c.onde("lowerarm_l") as Vector3).lerp(c.onde("hand_l"), 0.55)
	# a direita segura o corpo, escorrega, e volta para agarrar onde doeu
	var chao_r := Vector3(0.36, 0.055, -0.32)
	var doi: Vector3 = antebraco + Vector3(-0.02, 0.055, -0.02)
	var mr: Vector3 = K(u, [[0.04, chao_r], [0.35, Vector3(0.62, 0.06, -0.48)], [0.60, Vector3(0.60, 0.07, -0.46)], [1.0, doi]])
	if u > 1.0:
		mr = doi
	var ag := smoothstep(0.65, 1.0, u)
	c.braco("r", mr, Vector3(0.2, -0.2, -1.0).lerp(Vector3(-0.2, 0.1, -1.0), ag), Vector3(0.5, 0.0, -0.85).lerp(Vector3(-0.35, 0.05, 0.9), ag), Vector3(0, 1, 0), lerpf(0.10, 0.72, ag), Vector3(0, 10.0 * ag, 0), 0.15)
	# as pernas: o calcanhar empurra a terra, sobe com a pancada, e os joelhos se fecham
	var emp := 0.5 + 0.5 * sin((u + 0.9) * 7.0)
	emp *= 1.0 - smoothstep(-0.35, -0.1, u)
	c.perna("l", K(u, [[0.0, Vector3(-0.78 + 0.10 * emp, 0.080, 0.20)], [0.14, Vector3(-0.66, 0.20, 0.22), "o"], [0.45, Vector3(-0.70, 0.080, 0.21), "i"], [1.3, Vector3(-0.48, 0.080, 0.14)]]), Vector3(-0.2, 1.0, 0.22), Vector3(-0.75, 0.35 + 0.4 * e, 0.2), Vector3(-0.2, 1.0, 0.1))
	c.perna("r", K(u, [[0.0, Vector3(-0.66 - 0.10 * emp, 0.080, -0.18)], [0.16, Vector3(-0.60, 0.14, -0.20), "o"], [0.45, Vector3(-0.74, 0.080, -0.18), "i"], [1.5, Vector3(-0.60, 0.080, -0.10)]]), Vector3(-0.2, 1.0, -0.22), Vector3(-0.75, 0.35 + 0.3 * e, -0.2), Vector3(-0.2, 1.0, -0.1))
	cara_v = cara


func heroi_fim(c) -> void:
	var u := t - hf
	var resp := sin(t * TAU * 0.45)
	var pel: Vector3 = K(u, [[-0.9, Vector3(-0.90, 0.925, 0.0)], [-0.24, Vector3(-0.95, 0.915, 0.04)], [-0.13, Vector3(-0.90, 0.91, 0.03)], [0.0, Vector3(-0.70, 0.80, -0.02), "i"], [0.10, Vector3(-0.66, 0.765, -0.03), "o"], [0.55, Vector3(-0.68, 0.785, -0.03)], [1.4, Vector3(-0.84, 0.92, 0.0)]])
	var gir: float = K(u, [[-0.8, 0.0], [-0.24, -34.0], [-0.12, -26.0], [0.0, 14.0, "i"], [0.10, 26.0, "o"], [0.55, 20.0], [1.4, 0.0]])
	var inc: float = K(u, [[-0.8, 2.0], [-0.24, -3.0], [0.0, 24.0, "i"], [0.10, 30.0, "o"], [0.55, 27.0], [1.4, 5.0]])
	var cur: float = K(u, [[-0.8, 5.0], [-0.24, -12.0], [-0.10, -6.0], [0.0, 30.0, "i"], [0.10, 40.0, "o"], [0.55, 34.0], [1.4, 10.0]])
	var tor: float = K(u, [[-0.8, 0.0], [-0.24, -30.0], [-0.10, -24.0], [0.0, 16.0, "i"], [0.10, 26.0, "o"], [0.55, 18.0], [1.4, 0.0]])
	c.quadril(pel, _giro(90.0 + gir, inc))
	c.tronco(Vector3(cur + 1.4 * resp, tor, 0), [0.26, 0.33, 0.41])
	c.cabeca_para(cara_v, Vector3(3.0, 0, 0))
	var dc := Vector3(0.80, -0.42, -0.40).normalized()
	var fixo := antebraco - dc * 0.27 + Vector3(0, 0.03, 0)
	var baixo: Vector3 = pel + Vector3(0.10, -0.07, 0.30)
	var m: Vector3 = K(u, [[-0.85, baixo], [-0.24, Vector3(-1.10, 1.66, 0.30)], [-0.13, Vector3(-0.86, 1.86, 0.30)], [0.0, fixo, "i"], [0.10, Vector3(-0.22, 0.62, -0.10), "o"], [0.55, Vector3(-0.26, 0.60, -0.08)], [1.4, baixo]])
	var d: Vector3 = K(u, [[-0.85, Vector3(0.55, -0.80, 0.10)], [-0.45, Vector3(0.2, 0.95, 0.2)], [-0.24, Vector3(-0.80, 0.50, -0.10)], [-0.13, Vector3(-0.30, 0.95, 0.0)], [0.0, dc, "i"], [0.10, Vector3(0.55, -0.70, -0.45), "o"], [1.4, Vector3(0.50, -0.85, 0.0)]])
	m += Vector3(0, 1, 0) * 0.012 * mola(u, 11.0, 9.0)
	var cot := Vector3(0.2, -0.1, 1.0).lerp(Vector3(-0.5, -0.4, 0.8), smoothstep(-0.12, 0.1, u))
	var solta := smoothstep(0.0, 0.12, t - larga)
	if solta <= 0.0:
		var g := _segura(c, "r", m, d, cot, Vector3(-0.15, 0.25, 1.0), Vector3(0, 6.0, 8.0 * smoothstep(-0.7, -0.3, u) * (1.0 - smoothstep(-0.1, 0.1, u))))
		var n: Node3D = pau if u < 0.02 else toco
		if pau:
			pau.visible = u < 0.02
			toco.visible = u >= 0.02
		_poe_pau(n, g, d)
		if n:
			if n == toco:
				n.scale_object_local(Vector3(1, 0.46, 1))
			cai_de = Transform3D(n.transform.basis.orthonormalized(), n.transform.origin)
	else:
		c.braco("r", m, cot, d.cross(Vector3(-0.15, 0.25, 1.0)).normalized(), Vector3(-0.15, 0.25, 1.0), lerpf(0.9, 0.35, solta), Vector3.ZERO, 0.2 * solta)
		_cai_toco(larga)
		if toco:
			toco.scale_object_local(Vector3(1, 0.46, 1))
	# o outro braço equilibra: vai para trás quando o golpe desce
	var ml: Vector3 = K(u, [[-0.8, pel + Vector3(0.05, -0.09, -0.29)], [-0.24, pel + Vector3(0.38, 0.20, -0.30)], [0.0, pel + Vector3(-0.10, 0.10, -0.42)], [0.55, pel + Vector3(-0.06, 0.06, -0.40)], [1.4, pel + Vector3(0.05, -0.09, -0.29)]])
	c.braco("l", ml, Vector3(-0.8, -0.1, -0.8), Vector3(0.25, -0.95, 0.0), Vector3(0.0, 0.15, -1.0), 0.6, Vector3.ZERO, 0.2)
	var fr: Vector3 = K(u, [[-0.30, Vector3(-0.90, 0.085, -0.13)], [-0.15, Vector3(-0.72, 0.17, -0.18)], [-0.02, Vector3(-0.50, 0.085, -0.41), "i"], [0.8, Vector3(-0.50, 0.085, -0.41)], [1.05, Vector3(-0.64, 0.14, -0.30)], [1.3, Vector3(-0.78, 0.085, -0.15)]])
	var calc := smoothstep(-0.08, 0.06, u) * (1.0 - smoothstep(0.7, 1.2, u))
	c.perna("l", fr, Vector3(1.0, 0.1, -0.20), Vector3(1.0, -0.05, -0.22), Vector3(0, 1, 0))
	c.perna("r", Vector3(-1.02 + 0.03 * calc, 0.085 + 0.05 * calc, 0.15), Vector3(1.0, 0.1, 0.20), Vector3(1.0, -0.05 - 0.55 * calc, 0.28).normalized(), Vector3(0.55 * calc, 1.0, 0).normalized())


func desce_pau() -> void:
	hf = t + 0.80
	larga = hf + 0.95


static func ultima(F_, quem_apanha: String, quem_bate: String, onde: Vector3) -> void:
	var S = load("res://scripts/surra.gd").new()
	S.F = F_
	F_.S = S
	var b := Node3D.new()
	F_.add_child(b)
	b.position = onde
	S.assenta(b)
	S.traz_pau(b, "pau_meio", "pau_meio")
	S.liga(quem_apanha, b, S.vilao_fim)
	S.liga(quem_bate, b, S.heroi_fim)
	F_.S_ordem = [quem_apanha, quem_bate]
