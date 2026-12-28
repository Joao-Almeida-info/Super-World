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


# ---------- relógio: a cena anda por aqui, e o próximo soco espera o toque com o punho armado
var espera := false
func passo(delta: float) -> void:
	t += delta
	if espera and not socos.is_empty():
		socos[-1][0] = maxf(socos[-1][0], t + 0.17)


func arma_soco(mao: String, forca: float) -> void:
	socos.append([t + 0.66, forca, mao])
	espera = true


func solta() -> void:
	espera = false
	socos[-1][0] = maxf(t + 0.15, socos[-1][0] if socos[-1][0] > t + 0.30 else 0.0)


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
	var medo: float = clampf(1.0 - (vem[0] - t) / 0.55, 0.0, 1.0) * float(vem[0] < 90.0) * (1.0 - cansa)
	var torce := lado * f * (16.0 * pulso(d - 0.03, 0.05, 0.35) + 5.0 * mola(d - 0.03, 2.4, 5.0))
	# quadril: o peso de cima prende; o golpe sacode e arrasta um tico
	var pel := Vector3(0.0 + 0.018 * f * pulso(d, 0.06, 0.5), 0.135 + 0.006 * resp - 0.018 * f * pulso(d, 0.03, 0.10), 0.02 * lado * -f * pulso(d - 0.02, 0.05, 0.3))
	var bas := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	bas = bas * Basis(Vector3.UP, deg_to_rad(torce * 0.35))
	c.quadril(pel, bas)
	c.tronco(Vector3(6.0 + 27.0 * puxa + 1.5 * resp, torce, 0.0))
	# cabeça: chicote para o lado, bate no chão, quica pequeno e volta mole
	var gira := lado * f * (64.0 * pulso(d, 0.028, 0.55) + 12.0 * mola(d - 0.05, 3.0, 6.0))
	var tomba := lado * f * 16.0 * pulso(d - 0.01, 0.04, 0.5)
	var nuca := lerpf(16.0, -4.0, puxa) - 26.0 * f * pulso(d, 0.03, 0.40) + 9.0 * mola(d - 0.10, 3.4, 9.0) * f
	c.cabeca(Vector3(nuca + 10.0 * medo - 14.0 * cansa * (1.0 - medo), gira - lado * -8.0 * medo, tomba))
	alvo = c.onde("Head", Vector3(0.070 * -lado, 0.055, 0.075))
	nariz = c.onde("Head", Vector3(0.0, 0.085, 0.13))
	gola = c.onde("spine_03", Vector3(-0.02, 0.165, 0.135))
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
		arma = smoothstep(0.66, 0.17, ate) * g
	var desce: float = 0.0
	if vem[0] < 90.0:
		desce = pow(clampf(1.0 - ate / 0.135, 0.0, 1.0), 2.0)
	var bate: float = exp(-maxf(d, 0.0) / 0.26) * f if d >= 0.0 and f > 0.0 else 0.0
	var fundo: float = pulso(d, 0.035, 0.20) * f          # o corpo passa do ponto
	var peso := maxf(desce * g, bate)
	var carga := arma * (1.0 - desce)
	var resp := sin(t * TAU * 0.62 + 1.0)
	# quadril: sobe e gira para trás ao armar, senta com o golpe
	var pel := Vector3(-0.115 - 0.045 * carga + 0.075 * peso + 0.03 * fundo, 0.375 + 0.060 * carga - 0.030 * peso - 0.02 * fundo + 0.004 * resp, 0.030 * sg * carga - 0.02 * sg * peso)
	var bas := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	bas = Basis(Vector3.UP, deg_to_rad(sg * (-20.0 * carga + 17.0 * peso))) * bas
	bas = bas * Basis(Vector3.RIGHT, deg_to_rad(15.0 - 13.0 * carga + 17.0 * peso + 6.0 * fundo))
	c.quadril(pel, bas)
	# tronco: abre girando para trás, fecha torcendo e caindo em cima
	c.tronco(Vector3(20.0 - 17.0 * carga + 21.0 * peso + 8.0 * fundo + 1.6 * resp, sg * (-34.0 * carga + 27.0 * peso + 5.0 * fundo), sg * (6.0 * carga - 9.0 * peso)), [0.26, 0.33, 0.41])
	c.cabeca_para(nariz, Vector3(-4.0 * carga + 5.0 * fundo, 0, sg * -5.0 * carga))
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
	var outro := "l" if s == "r" else "r"
	var dedos: Vector3 = Vector3(0.55, 0.75, 0.10 * sg).lerp(Vector3(0.62, -0.62, -0.42 * sg), maxf(desce, bate)).normalized()
	c.braco(s, pos, Vector3(-0.75, -0.15 - 0.4 * peso, 0.85 * sg), dedos, Vector3(0.2, 0.55, 0.75 * sg), 1.0, Vector3(0, -14.0 * carga + 18.0 * peso, 7.0 * carga), -1.0)
	# a mão que prende a gola: puxa para cima ao armar, empurra para baixo no golpe
	c.braco(outro, gola + Vector3(-0.035, 0.030 + 0.03 * carga - 0.015 * peso, 0.0), Vector3(-0.7, 0.1, -0.9 * sg), Vector3(0.55, -0.80, 0.15 * sg), Vector3(0.55, 0.45, -0.60 * sg), 0.95, Vector3(0, 8.0, 0.0))
	# joelhos no chão dos dois lados da cintura, peito do pé deitado atrás
	c.perna("r", Vector3(-0.37, 0.075, 0.235), Vector3(1.0, -0.35, 0.42), Vector3(-1.0, -0.12, 0.0), Vector3(0.05, -1.0, 0.0))
	c.perna("l", Vector3(-0.37, 0.075, -0.235), Vector3(1.0, -0.35, -0.42), Vector3(-1.0, -0.12, 0.0), Vector3(0.05, -1.0, 0.0))
