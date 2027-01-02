extends Node3D
# A masmorra do Brann, para andar por dentro. Uma malha só, com a luz das tochas já pintada no vértice:
# por dentro não há sol nem mundo para desenhar, só isto aqui.
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
const ALTO := 300.0          # fica longe do relevo, e a câmera só enxerga 80 m
const TETO := 5.0            # cabe um salto e um corpo arremessado
const FIADAS := 8
const PISO := "passo_chao"
const PEDRA := Color(0.36, 0.35, 0.39)
# salas: x0, x1, z0, z1. Onde duas se encostam, há passagem
# A largura é de briga: a câmera de luta fica de lado, de 4 a 7 m, e precisa caber entre as paredes
const SALAS := [
	[-3.0, 3.0, -7.0, 1.0],          # 0 pé da escada
	[-4.5, 4.5, -18.0, -7.0],        # 1 guarda de baixo
	[-7.0, 7.0, -35.0, -18.0],       # 2 salão das celas
	[-4.0, 4.0, -45.0, -35.0],       # 3 guarda de cima
	[4.0, 13.5, -43.5, -35.5],       # 4 quarto dos nove
	[-10.0, 10.0, -65.0, -45.0],     # 5 a sala dele
	[-10.0, -7.0, -23.0, -19.0], [-10.0, -7.0, -28.5, -24.5], [-10.0, -7.0, -34.0, -30.0],     # celas da esquerda
	[7.0, 10.0, -23.0, -19.0], [7.0, 10.0, -28.5, -24.5], [7.0, 10.0, -34.0, -30.0]]           # celas da direita
const TOCHAS := [Vector3(-2.75, 2.3, -3.5), Vector3(4.25, 2.3, -10.0), Vector3(-4.25, 2.3, -10.0), Vector3(-4.25, 2.3, -15.5), Vector3(4.25, 2.3, -15.5),
	Vector3(-6.75, 2.4, -23.75), Vector3(6.75, 2.4, -23.75), Vector3(6.75, 2.4, -29.25), Vector3(-6.75, 2.4, -29.25),
	Vector3(-3.75, 2.3, -37.5), Vector3(-3.75, 2.3, -42.5), Vector3(13.25, 2.3, -38.2),
	Vector3(-9.75, 2.5, -48.5), Vector3(9.75, 2.5, -48.5), Vector3(-9.75, 2.5, -55.0), Vector3(9.75, 2.5, -55.0), Vector3(-9.75, 2.5, -61.5), Vector3(9.75, 2.5, -61.5)]
# bacias de fogo penduradas: clareiam o meio, onde se briga
const BACIAS := [Vector3(0, 3.9, -26.5), Vector3(0, 3.9, -40.0), Vector3(8.7, 3.9, -39.4), Vector3(0, 3.9, -51.5), Vector3(0, 3.9, -58.0)]
# os nove: nome, jeito de lutar, onde fica, para onde olha, o que está fazendo, grupo, vida
const NOVE := [
	["Soneca", "", Vector3(4.05, 0, -8.6), PI * 0.5, "p/senta", 0, 0.8],
	["Zóio", "trovao", Vector3(-0.8, 0, -14.5), 0.0, "g/calm", 0, 0.8],
	["Manco", "fera", Vector3(4.6, 0, -22.0), -PI * 0.5, "p/fold", 1, 0.9],
	["Prego", "atirador", Vector3(-3.4, 0, -27.0), 0.0, "g/calm", 1, 0.8],
	["Cotoco", "piao", Vector3(1.6, 0, -31.5), 0.6, "p/hip", 1, 0.9],
	["Dobra", "", Vector3(6.4, 0, -40.8), PI, "p/fold", 2, 0.8],
	["Chaveiro", "muralha", Vector3(12.5, 0, -39.1), PI * 0.5, "p/senta", 2, 1.3],
	["Gêmeo de cá", "trovao", Vector3(-1.5, 0, -43.8), PI, "p/fold", 3, 0.9],
	["Gêmeo de lá", "piao", Vector3(1.5, 0, -43.8), PI, "p/hip", 3, 0.9]]
# quem está preso: cela, quem é, o que diz
const PRESOS := [
	["Batedora", Vector3(-8.6, 0, -21.0), -PI * 0.5, 1, ["Onze. Todo mundo da mesma guilda.", "A gente desceu atrás de quem sumiu. E sumiu junto."]],
	["Carroceiro", Vector3(8.6, 0, -26.5), PI * 0.5, 0, ["Dois dedos de cada um. Sempre os mesmos.", "Quem não fecha a mão não segura nada. Nem a porta."]],
	["Velho", Vector3(8.6, 0, -32.0), PI * 0.5, 0, ["O da bicicleta? Levaram semana passada.", "Falava do menino o dia inteiro. No dia que levaram, ficou quieto."]]]
# o que dá para reparar. Cada coisa destas vira uma frase na luta com ele
const PISTAS := [
	{"em": Vector3(-9.6, 0, -26.5), "label": "Olhar", "pensa": "Uma bicicleta, riscada na parede com um prego. Uma roda ficou sem acabar.", "fala": "Ele desenhou a bicicleta na sua parede."},
	{"em": Vector3(8.6, 0, -37.4), "label": "Olhar", "pensa": "Nove camas. E a porta não tem tranca do lado de dentro.", "fala": "Nove camas e nenhuma tranca. Você queria que alguém entrasse."},
	{"em": Vector3(11.4, 0, -41.0), "label": "Ler", "pensa": "Um mapa da estrada. A minha vila tem um círculo em volta. Só uma casa.", "fala": "Tem um círculo no mapa. É a casa dela."}]

var main
var on := false
var base := Vector3.ZERO           # x e z de onde se desceu
var volta := Vector2.ZERO
var gente: Array = []              # {a, d, vivo, grupo, em}
var presos: Array = []
var pistas := {}
var chave := false
var portao: Node3D
var portao_corpo: StaticBody3D
const SOBE := 4.6
var portao_y := 0.0
var grupo := -1                    # grupo que está lutando
var fila: Array = []
var atual := -1
var espera := 0.0
var chefe := false
var falou := 0
var fala_cd := 0.0
var fim := false
var tocha: OmniLight3D
var bom := Vector3.ZERO
var bom_e := Vector3.ZERO
var passo_t := 0.0
var longe0 := 4000.0
var escondido: Array = []
var celas_abertas := {}
var tique := 0
var visto := false
var em_cena := false           # a cena filmada tem a luz dela


func chao() -> float:
	return global_position.y


# dentro da planta, com folga: serve para as paredes e para não deixar ninguém sair delas
func dentro(p: Vector3, folga := 0.0) -> bool:
	for i in SALAS.size():
		var s: Array = SALAS[i]
		if p.x > s[0] - folga and p.x < s[1] + folga and p.z > s[2] - folga and p.z < s[3] + folga:
			return true
	return false


func sala(p: Vector3) -> int:
	for i in SALAS.size():
		var s: Array = SALAS[i]
		if p.x >= s[0] and p.x <= s[1] and p.z >= s[2] and p.z <= s[3]:
			return i
	return -1


# ------------------------------------------------------------------ obra
func _ready() -> void:
	process_priority = 901
	_ergue()


const LUZ2 := 100.0           # até onde a tocha chega, ao quadrado
func _luz_em(p: Vector3, nn: Vector3) -> Color:
	# frio de porão por toda parte, quente perto das tochas, e escuro no canto do chão e do teto
	var c := Color(0.165, 0.175, 0.235)
	var canto := minf(p.y, TETO - p.y)
	c *= 0.55 + 0.45 * clampf(canto / 0.9, 0.0, 1.0)
	for t in TOCHAS + BACIAS:
		var d: Vector3 = t - p
		var r2 := d.length_squared()
		if r2 > LUZ2:
			continue
		var fora := Vector3(-signf(t.x) * 0.35 if absf(t.x) > 0.5 else 0.0, 0, 0)
		d += fora
		var l := maxf(sqrt(d.length_squared()), 0.05)
		var nl := clampf(nn.dot(d / l) * 0.85 + 0.15, 0.0, 1.0)
		if nl <= 0.0:
			continue
		# a parede entre uma sala e outra segura a luz
		if r2 > 2.0:
			var cego := false
			for k in 5:
				var q := p.lerp(t + fora, 0.16 + 0.16 * k) + nn * 0.05
				if not dentro(q, 0.12):
					cego = true
					break
			if cego:
				continue
		var k2 := pow(clampf(1.0 - r2 / LUZ2, 0.0, 1.0), 2.0) * nl * (6.0 if t.y > 3.0 else 2.3) / (0.7 + r2 * 0.42)
		c += Color(1.0, 0.50, 0.20) * k2
	return c


func _ergue() -> void:
	var P = load("res://scripts/palcos.gd").new()
	P.rng.seed = 23
	P.n = Node3D.new()
	add_child(P.n)
	P.st = SurfaceTool.new()
	P.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng: RandomNumberGenerator = P.rng
	# lajes do chão e do teto
	for i in SALAS.size():
		var s: Array = SALAS[i]
		var nx := maxi(1, roundi((s[1] - s[0]) / 1.3))
		var nz := maxi(1, roundi((s[3] - s[2]) / 1.15))
		var w: float = (s[1] - s[0]) / nx
		var h: float = (s[3] - s[2]) / nz
		for x in nx:
			for z in nz:
				var at := Vector3(s[0] + (x + 0.5) * w, -0.07 + rng.randf() * 0.014, s[2] + (z + 0.5) * h)
				P.cx(at, Vector3(w - 0.02, 0.12, h - 0.02), PEDRA.darkened(0.12), Vector3.ZERO, 0.28)
		var nt := maxi(1, roundi((s[3] - s[2]) / 2.4))
		for z in nt:
			var hz: float = (s[3] - s[2]) / nt
			P.cx(Vector3((s[0] + s[1]) * 0.5, TETO + 0.1, s[2] + (z + 0.5) * hz), Vector3(s[1] - s[0], 0.2, hz - 0.03), PEDRA.darkened(0.35), Vector3.ZERO, 0.12)
			if i in [1, 2, 3, 5]:
				P.cx(Vector3((s[0] + s[1]) * 0.5, TETO - 0.12, s[2] + z * hz), Vector3(s[1] - s[0], 0.26, 0.30), Color(0.26, 0.18, 0.12), Vector3.ZERO, 0.2)
	# paredes: onde o chão acaba, de meio em meio metro, juntando os trechos seguidos
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	add_child(corpo)
	for t in _trechos():
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var fora: Vector3 = t[2]
		var L := a.distance_to(b)
		var meio := (a + b) * 0.5
		var bx := BoxShape3D.new()
		bx.size = Vector3(L + 0.1, TETO + 1.0, 0.8) if absf(fora.z) > 0.5 else Vector3(0.8, TETO + 1.0, L + 0.1)
		var cs := CollisionShape3D.new()
		cs.shape = bx
		cs.position = meio + fora * 0.4 + Vector3(0, TETO * 0.5, 0)
		corpo.add_child(cs)
		var dir := (b - a) / L
		var nb := maxi(1, roundi(L / 1.15))
		var wb := L / nb
		for y in FIADAS:
			var desl := wb * 0.5 if y % 2 == 1 else 0.0
			var x := -desl
			while x < L - 0.02:
				var x0 := maxf(x, 0.0)
				var x1 := minf(x + wb, L)
				x += wb
				if x1 - x0 < 0.05:
					continue
				var c0 := a + dir * (x0 + x1) * 0.5 + fora * (0.30 - rng.randf() * 0.035) + Vector3(0, (y + 0.5) * TETO / FIADAS, 0)
				var tam := Vector3(x1 - x0 - 0.018, TETO / FIADAS - 0.018, 0.6) if absf(fora.z) > 0.5 else Vector3(0.6, TETO / FIADAS - 0.018, x1 - x0 - 0.018)
				P.cx(c0, tam, PEDRA, Vector3.ZERO, 0.26)
	# colunas da sala dele e a pedra onde ele se deita
	for x in [-7.4, 7.4]:
		for z in [-50.0, -55.5, -61.0]:
			P.tubo(Vector3(x, TETO * 0.5, z), 0.40, 0.36, TETO, PEDRA.darkened(0.05), 10)
			P.tubo(Vector3(x, 0.14, z), 0.56, 0.50, 0.28, PEDRA.darkened(0.2), 10)
			_bloco(corpo, Vector3(x, TETO * 0.5, z), Vector3(0.7, TETO, 0.7))
	P.cx(Vector3(0, 0.30, -62.4), Vector3(3.4, 0.60, 1.7), PEDRA.lightened(0.10), Vector3.ZERO, 0.0)
	P.cx(Vector3(0, 0.62, -62.4), Vector3(3.55, 0.10, 1.82), PEDRA.lightened(0.16), Vector3.ZERO, 0.0)
	_bloco(corpo, Vector3(0, 0.33, -62.4), Vector3(3.5, 0.68, 1.8))
	# a escada por onde se desceu
	for i in 7:
		P.cx(Vector3(0, 0.12 + i * 0.22, 0.75 + i * 0.30 - 0.9), Vector3(5.6, 0.24, 0.34), PEDRA.darkened(0.05), Vector3.ZERO, 0.15)
	_bloco(corpo, Vector3(0, 1.0, 1.4), Vector3(6.0, 2.4, 2.2))
	# grades das celas
	var FERRO := Color(0.24, 0.20, 0.18)
	for i in range(6, 12):
		var s: Array = SALAS[i]
		var gx: float = -7.0 if s[0] < 0.0 else 7.0
		var aberta: bool = i in [7, 8, 9]            # a do pai do Beto está vazia e aberta
		var z: float = s[2]
		while z <= s[3] + 0.01:
			if not (aberta and z > s[2] + 1.3 and z < s[2] + 2.7) and not (not aberta and z > s[2] + 1.3 and z < s[2] + 2.7):
				P.cx(Vector3(gx, TETO * 0.5, z), Vector3(0.05, TETO, 0.05), FERRO)
			z += 0.235
		for y in [0.3, 1.5, 2.7, 4.2]:
			P.cx(Vector3(gx, y, s[2] + 0.65), Vector3(0.06, 0.07, 1.3), FERRO)
			P.cx(Vector3(gx, y, s[3] - 0.65), Vector3(0.06, 0.07, 1.3), FERRO)
		_bloco(corpo, Vector3(gx, TETO * 0.5, s[2] + 0.65), Vector3(0.12, TETO, 1.3))
		_bloco(corpo, Vector3(gx, TETO * 0.5, s[3] - 0.65), Vector3(0.12, TETO, 1.3))
		# palha no canto
		P.cx(Vector3((s[0] + s[1]) * 0.5 + signf(gx) * 0.6, 0.04, s[2] + 0.9), Vector3(1.5, 0.08, 0.9), Color(0.62, 0.50, 0.26), Vector3(0, 0.15, 0), 0.2)
	# a bicicleta riscada na parede da cela vazia
	_bicicleta(P, Vector3(-9.985, 1.25, -26.5))
	# o quarto dos nove: nove camas de tábua, uma mesa com o mapa
	for k in 9:
		var at := Vector3(4.9 + k * 1.55, 0, -36.25) if k < 5 else Vector3(7.2 + (k - 5) * 1.55, 0, -42.75)
		P.cx(at + Vector3(0, 0.20, 0), Vector3(0.82, 0.10, 1.35), Color(0.40, 0.28, 0.17))
		P.cx(at + Vector3(0, 0.30, 0), Vector3(0.74, 0.12, 1.25), [Color(0.45, 0.20, 0.18), Color(0.25, 0.32, 0.38), Color(0.42, 0.38, 0.24)][k % 3])
		P.cx(at + Vector3(0, 0.40, -0.48 if k < 5 else 0.48), Vector3(0.52, 0.10, 0.26), Color(0.72, 0.68, 0.58))
	P.mesa(Vector3(11.4, 0, -40.0), Vector2(1.5, 0.85), Color(0.42, 0.29, 0.18))
	_bloco(corpo, Vector3(11.4, 0.4, -40.0), Vector3(1.5, 0.8, 0.85))
	_bloco(corpo, Vector3(8.0, 0.18, -36.25), Vector3(7.1, 0.36, 1.35))      # nas camas se sobe, não se atravessa
	_bloco(corpo, Vector3(9.52, 0.18, -42.75), Vector3(5.5, 0.36, 1.35))
	P.banco(Vector3(12.55, 0, -39.7), Color(0.36, 0.25, 0.16))
	P.caneca(Vector3(11.8, 0.77, -39.8))
	P.caneca(Vector3(11.0, 0.77, -40.2))
	P.cx(Vector3(11.35, 0.785, -40.0), Vector3(0.62, 0.012, 0.44), Color(0.84, 0.76, 0.58), Vector3(0, 0.2, 0), 0.0)
	# tochas
	for t in TOCHAS:
		var lado := Vector3(-signf(t.x) * 0.16, 0, 0)
		P.cx(t + Vector3(0, -0.30, 0) + lado * 0.5, Vector3(0.07, 0.46, 0.07), Color(0.30, 0.20, 0.12), Vector3(0, 0, signf(t.x) * 0.28))
		P.brasa(t + lado, 0.085, Color(1.0, 0.60, 0.22))
		P.brasa(t + lado + Vector3(0.01, 0.12, 0.0), 0.05, Color(1.0, 0.84, 0.46))
	for t in BACIAS:
		var F2 := Color(0.24, 0.20, 0.18)
		P.tubo(t + Vector3(0, -0.12, 0), 0.20, 0.42, 0.20, F2, 12)
		for k in 3:
			var a := TAU * k / 3.0
			var pe: Vector3 = t + Vector3(cos(a) * 0.40, -0.03, sin(a) * 0.40)
			for q in 7:      # corrente, elo por elo, até a viga
				P.cx(pe.lerp(Vector3(t.x, TETO, t.z), (q + 0.5) / 7.0), Vector3(0.05, 0.15, 0.022) if q % 2 == 0 else Vector3(0.022, 0.15, 0.05), F2)
		for q in [Vector3(-0.14, 0.02, 0.05), Vector3(0.12, 0.03, -0.08), Vector3(0.02, 0.05, 0.14)]:
			P.brasa(t + q, 0.13, Color(1.0, 0.55, 0.20))
		P.brasa(t + Vector3(0, 0.15, 0), 0.12, Color(1.0, 0.72, 0.32))
		P.brasa(t + Vector3(0.02, 0.29, 0), 0.07, Color(1.0, 0.86, 0.50))
	var arr: Array = P.st.commit_to_arrays()
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var C: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	# o mesmo canto aparece em vários triângulos: a conta de luz é feita uma vez só
	var ja := {}
	for i in V.size():
		var ch := Vector4(snappedf(V[i].x, 0.02), snappedf(V[i].y, 0.02), snappedf(V[i].z, 0.02), N[i].x + N[i].y * 3.0 + N[i].z * 9.0)
		var l: Color
		if ja.has(ch):
			l = ja[ch]
		else:
			l = _luz_em(V[i], N[i])
			ja[ch] = l
		var c := C[i].srgb_to_linear()
		c = Color(minf(c.r * l.r * 2.4, 1.0), minf(c.g * l.g * 2.4, 1.0), minf(c.b * l.b * 2.4, 1.0))
		C[i] = c.linear_to_srgb()
	arr[Mesh.ARRAY_COLOR] = C
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_faz_portao()
	# atrás das pedras é terra: sem isto o céu aparece nas frestas
	var casca := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(36, 14, 86)
	casca.mesh = cb
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.cull_mode = BaseMaterial3D.CULL_FRONT
	cm.albedo_color = Color(0.035, 0.03, 0.035)
	casca.material_override = cm
	casca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casca.position = Vector3(0, 1.0, -29.0)
	add_child(casca)
	# uma luz só, que anda para a tocha mais perto de quem joga: ilumina gente, que a pedra já está pintada
	tocha = OmniLight3D.new()
	tocha.light_color = Color(1.0, 0.62, 0.34)
	tocha.omni_range = 12.0
	tocha.omni_attenuation = 0.8
	add_child(tocha)


func _bloco(corpo: StaticBody3D, at: Vector3, s: Vector3) -> CollisionShape3D:
	var bx := BoxShape3D.new()
	bx.size = s
	var cs := CollisionShape3D.new()
	cs.shape = bx
	cs.position = at
	corpo.add_child(cs)
	return cs


func _trechos() -> Array:
	var r: Array = []
	for lado in 4:
		var fora: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][lado]
		var ao_z := lado < 2          # parede que corre ao longo do z
		var nu := 56 if ao_z else 140
		var nw := 140 if ao_z else 56
		for iu in nu + 1:
			var u := (-14.0 if ao_z else -66.0) + iu * 0.5
			var ini := INF
			for iw in nw + 1:
				var w := (-66.0 if ao_z else -14.0) + iw * 0.5
				var p := Vector3(u, 0, w + 0.25) if ao_z else Vector3(w + 0.25, 0, u)
				var borda := dentro(p - fora * 0.25) and not dentro(p + fora * 0.25)
				if borda and ini == INF:
					ini = w
				elif not borda and ini != INF:
					r.append([Vector3(u, 0, ini) if ao_z else Vector3(ini, 0, u), Vector3(u, 0, w) if ao_z else Vector3(w, 0, u), fora])
					ini = INF
	return r


# riscos finos de prego: duas rodas, o quadro, e a roda da frente que não fecha
func _bicicleta(P, at: Vector3) -> void:
	var cor := Color(0.92, 0.88, 0.78)
	var risco := func(a: Vector2, b: Vector2) -> void:
		var m := (a + b) * 0.5
		var d := b - a
		P.cx(at + Vector3(0.0, m.y, m.x), Vector3(0.012, 0.014, d.length() + 0.01), cor, Vector3(-atan2(d.y, d.x), 0, 0), 0.0)
	for q in [[-0.36, 1.0], [0.36, 0.72]]:
		var n := 14
		for i in int(n * q[1]):
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			risco.call(Vector2(q[0] + cos(a0) * 0.24, sin(a0) * 0.24), Vector2(q[0] + cos(a1) * 0.24, sin(a1) * 0.24))
	for q in [[Vector2(-0.36, 0), Vector2(-0.10, 0.36)], [Vector2(-0.10, 0.36), Vector2(0.26, 0.38)], [Vector2(0.36, 0), Vector2(0.24, 0.52)], [Vector2(-0.36, 0), Vector2(0.02, 0.0)], [Vector2(0.02, 0.0), Vector2(0.26, 0.38)], [Vector2(0.02, 0.0), Vector2(-0.12, 0.44)], [Vector2(-0.20, 0.45), Vector2(-0.04, 0.45)], [Vector2(0.14, 0.55), Vector2(0.32, 0.51)]]:
		risco.call(q[0], q[1])


func _faz_portao() -> void:
	portao = Node3D.new()
	portao.position = Vector3(0, 0, -45.0)
	add_child(portao)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var P = load("res://scripts/palcos.gd").new()
	P.st = st
	var F := Color(0.17, 0.12, 0.10)
	for i in 33:
		P.cx(Vector3(-3.84 + i * 0.24, TETO * 0.5, 0), Vector3(0.06, TETO, 0.06), F)
	for y in [0.35, 1.45, 2.55, 3.9]:
		P.cx(Vector3(0, y, 0), Vector3(8.0, 0.09, 0.09), F)
	P.cx(Vector3(0.36, 1.25, 0.07), Vector3(0.24, 0.30, 0.10), F.lightened(0.25))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	portao.add_child(mi)
	portao_corpo = StaticBody3D.new()
	portao_corpo.collision_layer = 1
	add_child(portao_corpo)
	_bloco(portao_corpo, Vector3(0, TETO * 0.5, -45.0), Vector3(8.0, TETO, 0.25))


# ------------------------------------------------------------------ gente
func _boneco(look: Dictionary, at: Vector3, yaw: float, pose: String) -> Node3D:
	var a = Ator.new()
	add_child(a)
	a.build_body()
	var d: Dictionary = Look.DEFAULTS["Humano"].duplicate()
	d.merge(look, true)
	d["race"] = "Humano"
	a.apply_look(Look.full(d))
	a.grounded = true
	a.position = at
	a.rotation.y = yaw
	a.play(pose, 0.7, true, 0.0)
	a.anim.seek(randf() * 2.0, true)
	return a


static func cara_de(i: int) -> Dictionary:
	# cada um com o seu jeito, e todos com o mesmo pano vermelho no braço
	var L := [
		{"hair": 7, "beard": 3, "corpo": 3, "build": 1, "face": 5}, {"hair": 40, "beard": 0, "corpo": 1, "build": 0, "face": 3, "eyes": 3},
		{"hair": 3, "beard": 2, "corpo": 0, "build": 2, "face": 2}, {"hair": 15, "beard": 1, "corpo": 1, "build": 1, "face": 3},
		{"hair": 7, "beard": 2, "corpo": 2, "build": 1, "face": 0, "height": 0}, {"hair": 20, "beard": 0, "corpo": 0, "build": 1, "face": 6},
		{"hair": 7, "beard": 3, "corpo": 3, "build": 3, "face": 2, "height": 2}, {"hair": 35, "beard": 0, "corpo": 1, "build": 1, "face": 1}, {"hair": 35, "beard": 0, "corpo": 1, "build": 1, "face": 1}]
	var d: Dictionary = L[i].duplicate()
	d.merge({"base": 1, "sex": 0, "hairc": [0, 18, 1, 22, 0, 19, 11, 21, 0][i], "skin": [3, 1, 15, 4, 2, 14, 5, 12, 12][i], "eyes": d.get("eyes", 5), "cima": [2, 13, 8, 5, 13, 12, 8, 4, 4][i] if i != 0 else 13, "baixo": 0, "pes": 0, "c1": [7, 6, 25, 20, 29, 38, 6, 37, 37][i], "c2": 1, "c3": 1, "b1": [7, 38, 7, 26, 8, 7, 38, 7, 7][i], "s1": 39, "luva": 4, "luvac": 2, "cinto": 1, "mood": 2, "tail": 0, "acc": 0, "extra": 0}, true)
	return d


# desce: some o mundo, aparece a pedra
func entra(main_, abs_pos: Vector2) -> void:
	main = main_
	on = true
	volta = abs_pos
	var w = main.world
	global_position = Vector3(abs_pos.x - w.ox, w.ground(abs_pos.x - w.ox, abs_pos.y - w.oz) + ALTO, abs_pos.y - w.oz)
	base = global_position
	w.chao_fixo = global_position.y
	longe0 = main.camera.far
	main.camera.far = 80.0
	for c in w.get_children():
		if c is GeometryInstance3D or (c is Node3D and not c is Light3D and not c is WorldEnvironment):
			if c.visible and c.find_children("*", "Light3D", true, false).is_empty():
				escondido.append(c)
				c.visible = false
	for i in NOVE.size():
		var q: Array = NOVE[i]
		var a = _boneco(cara_de(i), q[2], q[3], q[4])
		gente.append({"a": a, "vivo": true, "grupo": q[5], "em": q[2]})
		await get_tree().process_frame
	for q in PRESOS:
		var look: Dictionary = {"base": 1, "sex": q[3], "hair": [38, 34, 5][presos.size()], "hairc": [1, 18, 3][presos.size()], "beard": [0, 1, 3][presos.size()], "corpo": [1, 0, 5][presos.size()], "face": [6, 0, 4][presos.size()], "cima": [13, 11, 11][presos.size()], "baixo": 0, "pes": 3, "c1": [20, 7, 29][presos.size()], "b1": 38, "luva": 4, "luvac": 3, "skin": [2, 16, 1][presos.size()], "eyes": 7}
		var a = _boneco(look, q[1], q[2], "p/carinho")
		a.anim.seek(1.4, true)
		a.anim.speed_scale = 0.0
		a.who = q[0]
		presos.append({"a": a, "solto": false, "falas": q[4], "em": q[1]})
		await get_tree().process_frame
	_poe(Vector3(0, 0.0, -1.6))
	main.fx.lugar({"gruta": -9.0, "goteira": -10.0})
	main.fx.caverna(1.0)


func _poe(p: Vector3) -> void:
	var pl = main.player
	pl.global_position = to_global(p)
	pl.velocity = Vector3.ZERO
	pl.flying = false
	pl.falling = false
	pl.action = ""
	pl.face(Vector3(0, 0, -1))
	bom = p
	main.cam_yaw = 0.0
	main.cam_pitch = 0.18
	main.cam_focus = pl.global_position + Vector3(0, 1.4, 0)


# sobe de volta, com ou sem história
func sai() -> void:
	on = false
	main.world.chao_fixo = -INF
	main.camera.far = longe0
	for c in escondido:
		if is_instance_valid(c):
			c.visible = true
	main.fx.lugar({})
	main.fx.caverna(0.0)
	main.fight = {}
	main._remove_enemy()
	main.masmorra = null
	main.in_room = false
	var w = main.world
	var x: float = volta.x - w.ox
	var z: float = volta.y - w.oz + 5.0
	main.player.global_position = Vector3(x, w.ground(x, z), z)
	main.player.velocity = Vector3.ZERO
	main.cam_focus = main.player.global_position + Vector3(0, 1.4, 0)
	queue_free()


# caiu: volta para a escada, e quem já está amarrado continua amarrado
func recomeca() -> void:
	main._remove_enemy()
	main.fight = {}
	if atual >= 0 and gente[atual]["vivo"]:
		_mostra(atual)
	atual = -1
	fila.clear()
	grupo = -1
	chefe = false
	_poe(Vector3(0, 0, -36.0) if portao_y > 0.5 else Vector3(0, 0, -1.6))


func _mostra(i: int) -> void:
	var g: Dictionary = gente[i]
	g["a"].on(true)
	g["a"].position = g["em"]
	g["a"].rotation.y = NOVE[i][3]
	g["a"].play(NOVE[i][4], 0.7, true, 0.2)


# ------------------------------------------------------------------ a cada quadro
func _process(delta: float) -> void:
	if not on or em_cena or main == null or main.player == null:
		return
	# por dentro não há sol: um resto frio que vem de cima e a tocha mais perto
	var w = main.world
	w.sun.global_transform.basis = Basis.looking_at(Vector3(0.25, -0.85, -0.45).normalized(), Vector3.UP)
	w.sun.light_color = Color(0.72, 0.78, 1.0)
	w.sun.light_energy = 0.62
	var p: Vector3 = to_local(main.player.global_position)
	var perto := TOCHAS[0] as Vector3
	for t in TOCHAS + BACIAS:
		if t.distance_squared_to(p) < perto.distance_squared_to(p):
			perto = t
	var alvo: Vector3 = perto + Vector3(-signf(perto.x) * 0.5, 0.1, 0)
	tocha.position = tocha.position.lerp(alvo, 1.0 - exp(-5.0 * delta))
	var tt := Time.get_ticks_msec() * 0.001
	tocha.light_energy = 3.0 + 0.22 * sin(tt * 11.0) + 0.16 * sin(tt * 17.3 + 1.0) + 0.10 * sin(tt * 29.0)
	# ninguém atravessa a parede, nem arremessado, nem sumindo
	if dentro(p, -0.10):
		bom = Vector3(p.x, 0, p.z)
	elif not dentro(p, 0.25):
		main.player.global_position = to_global(bom + Vector3(0, maxf(p.y, 0.0), 0))
	if p.y > TETO - 1.7:
		main.player.global_position.y = to_global(Vector3(0, TETO - 1.7, 0)).y
		main.player.velocity.y = minf(main.player.velocity.y, 0.0)
	if is_instance_valid(main.enemy):
		var e: Vector3 = to_local(main.enemy.global_position)
		if dentro(e, -0.10) and not (portao_y < 0.5 and e.z < -44.8):
			bom_e = Vector3(e.x, 0, e.z)
		elif not dentro(e, 0.25) or (portao_y < 0.5 and e.z < -44.8):
			main.enemy.global_position = to_global(bom_e + Vector3(0, maxf(e.y, 0.0), 0))
		if e.y > TETO - 1.6:
			main.enemy.global_position.y = to_global(Vector3(0, TETO - 1.6, 0)).y
	# quem está longe não precisa ser desenhado
	tique += 1
	if tique % 6 == 0:
		for i in gente.size():
			var g: Dictionary = gente[i]
			var ve: bool = i != atual and (g["em"] as Vector3).distance_to(p) < 20.0
			if g["a"].visible != ve:
				g["a"].on(ve)
				if ve and not g["vivo"]:
					_amarra(g["a"], false)
		for q in presos:
			var ve: bool = not q["solto"] and (q["em"] as Vector3).distance_to(p) < 16.0
			if q["a"].visible != ve:
				q["a"].on(ve)
				if ve:
					q["a"].play("p/carinho", 1.0, true, 0.0)
					q["a"].anim.seek(1.4, true)
					q["a"].anim.speed_scale = 0.0
	if portao_y > 0.0 and portao_y < SOBE:
		portao_y = minf(portao_y + delta * 2.3, SOBE)
		portao.position.y = portao_y


# chamado pelo jogo no lugar das coisas do mundo aberto: botão de usar, vigias, lutas
func tick(delta: float) -> void:
	var pl = main.player
	var p: Vector3 = to_local(pl.global_position)
	fala_cd -= delta
	main.use_now = {} if fim else _uso(p)
	main.buttons["use"].visible = not main.use_now.is_empty()
	if not main.use_now.is_empty():
		main.buttons["use"].set_caption(str(main.use_now["label"]))
	main.buttons["heal"].set_caption("x%d" % main.progress.flasks)
	main.buttons["heal"].set_ready(1.0 if main.progress.flasks > 0 else 0.0)
	if pl.flying:
		pl.flying = false
		main._msg("O teto é baixo demais", 1.4)
	if fim:
		return
	if chefe:
		_luta_brann()
		return
	if atual >= 0:
		var e = main.enemy
		if is_instance_valid(e) and not e.dead:
			gente[atual]["em"] = Vector3(to_local(e.global_position).x, 0, to_local(e.global_position).z)
			espera = 0.9
			return
		espera -= delta
		if espera <= 0.0:
			_vencido(atual)
		return
	if not fila.is_empty():
		espera -= delta
		if espera <= 0.0:
			_chama(fila.pop_front())
		return
	# vigias: enxergam na frente, escutam quem corre
	var vel := Vector2(pl.velocity.x, pl.velocity.z).length()
	# de capuz, no escuro, eles só veem de perto
	var alcance := 4.6 if pl.tem_capuz else 7.0
	for i in gente.size():
		var g: Dictionary = gente[i]
		if not g["vivo"]:
			continue
		var d: Vector3 = p - (g["em"] as Vector3)
		d.y = 0.0
		var dist := d.length()
		if dist > 9.0 or not _vista(p, g["em"]):
			continue
		var frente := Vector3(-sin(NOVE[i][3]), 0, -cos(NOVE[i][3]))
		var dorme: bool = NOVE[i][4] == "p/senta"
		var viu: bool = not dorme and dist < alcance and frente.dot(d / maxf(dist, 0.01)) > 0.45
		var ouviu: bool = vel > 4.6 and dist < (3.2 if dorme else 5.0) or pl.action in ["atk", "flurry", "beam"] and dist < 8.0
		if viu or ouviu or dist < 0.9:
			_alarme(g["grupo"], i)
			return
	if portao_y > 0.5 and p.z < -47.5:
		_encontra_brann()


func _vista(a: Vector3, b: Vector3) -> bool:
	for k in 9:
		if not dentro(a.lerp(b, (k + 1) / 10.0), -0.02):
			return false
	if portao_y < 0.5 and (a.z + 45.0) * (b.z + 45.0) < 0.0:
		return false
	return true


func _alarme(gr: int, primeiro: int) -> void:
	grupo = gr
	fila = [primeiro]
	for i in gente.size():
		if i != primeiro and gente[i]["vivo"] and gente[i]["grupo"] == gr:
			fila.append(i)
	espera = 0.35
	for i in fila:
		var a = gente[i]["a"]
		a.play("p/fold" if i != primeiro else "g/calm", 0.8, true, 0.25)
		var d: Vector3 = main.player.global_position - a.global_position
		a.rotation.y = atan2(-d.x, -d.z)
	main._msg(["EI!", "TEM GENTE AQUI!", "QUEM É VOCÊ?"][gr % 3], 1.2)
	main.fx.sound("rest", 0.8, -4.0)


func _chama(i: int) -> void:
	atual = i
	espera = 0.9
	var g: Dictionary = gente[i]
	var q: Array = NOVE[i]
	main.fight = {"id": "", "kind": "masmorra", "left": 0, "at": volta}
	main._spawn_enemy({"name": q[0], "look": Look.full(Look.DEFAULTS["Humano"].merged(cara_de(i), true).merged({"race": "Humano"}, true)), "hp": q[6], "beat": 5.0, "style": q[1], "fraco": true})
	main.enemy.global_position = to_global(g["em"])
	bom_e = g["em"]
	main.enemy.face(main.player.global_position - main.enemy.global_position)
	g["a"].on(false)
	main.locked = true


# perdeu: fica no chão, amarrado. São nove, e nenhum morre
func _vencido(i: int) -> void:
	main._remove_enemy()
	main.fight = {}
	atual = -1
	_derruba(i)
	espera = 0.7


func _derruba(i: int) -> void:
	var g: Dictionary = gente[i]
	g["vivo"] = false
	g["a"].on(true)
	var em: Vector3 = g["em"]
	if not dentro(em, -0.8):
		# caiu encostado na parede: puxa um passo para dentro
		var s: Array = SALAS[maxi(sala(em), 0)]
		em.x = clampf(em.x, s[0] + 0.85, s[1] - 0.85)
		em.z = clampf(em.z, s[2] + 0.85, s[3] - 0.85)
		g["em"] = em
	g["a"].position = em
	_amarra(g["a"], true)
	main.fx.sound("couro", 0.9, 0.0)
	if NOVE[i][0] == "Chaveiro" and not chave:
		chave = true
		main.fx.sound("chave", 1.0, 2.0)
		main._msg("O molho de chaves estava no cinto dele.", 3.0)


func _amarra(a, nova: bool) -> void:
	a.play("p/calm", 1.0, true, 0.0)
	if a.guia == null:
		a.guia = load("res://scripts/corpo.gd").new(a, a)
		a.guia_f = load("res://scripts/surra.gd").embrulhado
	if not nova or a.skeleton.has_node("corda"):
		return
	# a corda dá três voltas nos pulsos e duas nos tornozelos
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.74, 0.60, 0.38)
	m.roughness = 1.0
	for q in [["corda", "hand_l", 3, 0.062, Vector3(-0.012, -0.01, 0.0)], ["corda2", "foot_l", 2, 0.082, Vector3(-0.055, -0.02, 0.0)]]:
		var at := BoneAttachment3D.new()
		at.name = q[0]
		at.bone_name = q[1]
		a.skeleton.add_child(at)
		for y in q[2]:
			var t := TorusMesh.new()
			t.inner_radius = q[3] - 0.018
			t.outer_radius = q[3]
			t.rings = 14
			t.ring_segments = 5
			var mi := MeshInstance3D.new()
			mi.mesh = t
			mi.material_override = m
			mi.position = q[4] + Vector3(0, 0.016 * y, 0)
			mi.rotation = Vector3(0.12 * (y - 1), 0, 0.16 * (y - 1))
			at.add_child(mi)


# ------------------------------------------------------------------ o que o botão faz aqui
func _uso(p: Vector3) -> Dictionary:
	if chefe:
		if falou < _achadas().size() and fala_cd <= 0.0 and is_instance_valid(main.enemy) and main.enemy.partido_t <= 0.0:
			return {"kind": "masmorra", "o": "fala", "label": "Falar"}
		return {}
	if atual >= 0 or not fila.is_empty():
		return {}
	# por trás, em silêncio
	for i in gente.size():
		var g: Dictionary = gente[i]
		if not g["vivo"]:
			continue
		var d: Vector3 = p - (g["em"] as Vector3)
		var frente := Vector3(-sin(NOVE[i][3]), 0, -cos(NOVE[i][3]))
		if d.length() < 1.7 and (NOVE[i][4] == "p/senta" or frente.dot(d.normalized()) < 0.3):
			return {"kind": "masmorra", "o": "derruba", "i": i, "label": "Apagar"}
	for i in presos.size():
		var q: Dictionary = presos[i]
		if not q["solto"] and (q["em"] as Vector3).distance_to(p) < 2.9:
			return {"kind": "masmorra", "o": "preso", "i": i, "npc": q["a"], "label": "Soltar" if chave else "Falar"}
	for i in PISTAS.size():
		if not pistas.has(i) and (PISTAS[i]["em"] as Vector3).distance_to(p) < 1.9:
			return {"kind": "masmorra", "o": "pista", "i": i, "label": PISTAS[i]["label"]}
	if portao_y <= 0.0 and p.z < -43.0 and p.x < 4.0:
		return {"kind": "masmorra", "o": "portao", "label": "Abrir"}
	if p.z > -2.2 and sala(p) == 0 and bom.z > -2.2:
		return {"kind": "masmorra", "o": "sobe", "label": "Subir"}
	return {}


func _achadas() -> Array:
	var r: Array = []
	for i in PISTAS.size():
		if pistas.has(i):
			r.append(i)
	return r


func usa(u: Dictionary) -> void:
	var pl = main.player
	match u["o"]:
		"derruba":
			var i: int = u["i"]
			var a = gente[i]["a"]
			var d: Vector3 = a.global_position - pl.global_position
			pl.face(d)
			pl.gesture("p/toca")
			main.fx.sound("tapa", 0.8, -4.0)
			await get_tree().create_timer(0.22, false).timeout
			main.fx.sound("corpo", 1.0, -6.0)
			main._gain(18)
			_derruba(i)
		"pista":
			var i: int = u["i"]
			pistas[i] = true
			main.progress.n["pista%d" % i] = 1
			var d: Vector3 = to_global(PISTAS[i]["em"]) - pl.global_position
			d.y = 0.0
			if d.length() > 0.3:
				pl.face(d)
			pl.gesture("p/espia")
			main.fx.sound("pagina" if PISTAS[i]["label"] == "Ler" else "pau", 1.0, -6.0)
			main._msg(PISTAS[i]["pensa"], 5.5)
		"preso":
			var q: Dictionary = presos[u["i"]]
			var a = q["a"]
			var novo: bool = not q.has("ouvido")
			q["ouvido"] = true
			if novo:
				await main._say(a.who, q["falas"])
				if u["i"] == 1:
					main._msg("Os mesmos dois.", 3.0)
			if not chave:
				main._msg("Trancado. Alguém aqui anda com as chaves.", 2.6)
				return
			main.fx.sound("fechadura", 1.0, 0.0)
			await get_tree().create_timer(0.5, false).timeout
			main.fx.sound("grade", 1.0, -4.0)
			q["solto"] = true
			main._curtain_corta()
			a.on(false)
			main._gain(40)
			var n := 0
			for x in presos:
				n += int(x["solto"])
			main._msg(["", "Ela sobe a escada sem olhar para trás." if u["i"] == 0 else "Ele sobe a escada segurando a parede.", "Falta um.", "Não sobrou ninguém nas celas."][n], 3.0)
		"portao":
			if not chave:
				main.fx.sound("corrente", 1.0, 0.0)
				main._msg("Trancado. Alguém aqui anda com as chaves.", 2.6)
				return
			main.fx.sound("fechadura", 0.9, 2.0)
			await get_tree().create_timer(0.45, false).timeout
			portao_y = 0.01
			main.fx.sound("grade", 0.8, 0.0)
			main.fx.sound("corrente", 0.8, 0.0)
			portao_corpo.collision_layer = 0
			await get_tree().create_timer(1.4, false).timeout
			main.fx.sound("campainha", 1.0, -10.0)
			main._msg("Lá no fundo, uma campainha de bicicleta.", 3.0)
		"sobe":
			main.talking = true
			main.veil(Color.BLACK, 0.4)
			await get_tree().create_timer(0.45).timeout
			main.talking = false
			sai()
			main.lift(0.6)
		"fala":
			var L := _achadas()
			var i: int = L[falou]
			falou += 1
			fala_cd = 14.0
			main._msg("“%s”" % PISTAS[i]["fala"], 3.4)
			await get_tree().create_timer(0.9, false).timeout
			if is_instance_valid(main.enemy) and not main.enemy.dead and chefe:
				# ele para para escutar: é a brecha
				main.enemy._quebra()
				main._msg("“%s”\nEle parou para escutar." % PISTAS[i]["fala"], 2.4)


# ------------------------------------------------------------------ Brann
func _encontra_brann() -> void:
	chefe = true
	fim = true
	falou = 0
	em_cena = true
	main.fx.lugar({})
	if not visto:          # quem caiu e voltou não ouve a conversa de novo
		visto = true
		await main.cenas(["masmorra"])
	em_cena = false
	main.fx.lugar({"gruta": -9.0, "goteira": -10.0})
	main.fx.caverna(1.0)
	if not on:
		return
	fim = false
	fala_cd = 9.0
	var ch: Dictionary = main.Story.CH[0]
	main.fight = {"id": "", "kind": "masmorra", "left": 0, "at": volta}
	main._spawn_enemy({"name": ch["boss"], "look": ch["look"], "hp": 5.0, "style": "muralha", "piso": 0.42, "beat": 105.0})
	_poe(Vector3(0, 0, -50.0))
	main.enemy.global_position = to_global(Vector3(0, 0, -57.0))
	bom_e = Vector3(0, 0, -57.0)
	main.enemy.face(main.player.global_position - main.enemy.global_position)
	main.locked = true
	main.fx.voice("voz_impeto", 0.72)
	main.fx.shake(0.7)


func _luta_brann() -> void:
	var e = main.enemy
	if not is_instance_valid(e):
		return
	if e.hp <= e.max_hp * 0.425:
		# ele para. Não caiu: parou
		fim = true
		chefe = false
		main.fx.slowmo(0.3, 0.8)
		e.velocity = Vector3.ZERO
		main.talking = true
		await get_tree().create_timer(0.9, true, false, true).timeout
		main._gain(160)
		main.dons.caiu("Brann", 5.0, e.global_position)
		main._remove_enemy()
		main.fight = {}
		em_cena = true
		await main.cenas(["lista"])
		main.progress.cleared[str(main.goal.get("id", "masmorra"))] = true
		main._next_step()
		sai()
		main.progress.save()


# o que o painel de cima diz enquanto se está aqui
func objetivo() -> String:
	if chefe or portao_y > 0.5:
		return "Vá até o fundo"
	if chave:
		return "Abra o portão"
	return "Ache as chaves"
