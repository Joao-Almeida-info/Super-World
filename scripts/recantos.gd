extends "res://scripts/cidade.gd"
# Recantos: o que gente (ou o tempo) deixou no meio do caminho. Cada um tem um porquê de estar ali
# e uma coisa para olhar. É isto que preenche o mapa entre um lugar grande e outro.
const CELA := 215.0
# o que combina com cada planeta; os repetidos aparecem mais
const TEM := [
	["poco", "espantalho", "carroca", "varal", "moinho", "feno", "colmeia", "balanco", "tronco", "jizo", "torii", "placa", "fogueira", "mirante", "horta", "lenha"],
	["sucata", "placa", "carroca", "fogueira", "mirante", "ossos", "poco", "tenda", "estatua", "pneus", "catavento", "sombrinha", "sucata"],
	["boneco", "iglu", "treno", "fogueira", "nave", "mirante", "lenha", "placa", "tronco", "pesca", "boneco", "estatua"],
	["cogumelos", "jizo", "torii", "balanco", "colmeia", "lanternas", "tronco", "mao", "placa", "horta", "cogumelos", "espantalho"],
	["correntes", "estatua", "lanternas", "forja", "ossos", "placa", "guiche", "caldeirao", "tenda", "mirante", "correntes"],
]
# [o que o botão diz, o que você descobre]
const VER := {
	"poco": ["Gritar no poço", ["Você grita. O eco espera você terminar e responde: 'Fala baixo.'", "Você joga uma moeda. O poço devolve duas. Você olha para os lados e vai embora rápido."]],
	"espantalho": ["Olhar o espantalho", ["Tem um corvo dormindo no ombro dele. Os dois parecem bem casados.", "O espantalho tá com o seu cartaz de procurado no bolso."]],
	"carroca": ["Olhar a carroça", ["Quebrou a roda. Deixaram um bilhete: 'Volto já.' O bilhete tem musgo.", "Só sobraram abóboras. Alguém fez uma cara em cada uma. Todas parecem o mesmo cunhado."]],
	"varal": ["Olhar o varal", ["Cinco camisas e uma meia. A outra meia é um mistério maior que a porta do Barão.", "Uma das camisas tem um remendo no lugar do coração. Costurado com capricho."]],
	"moinho": ["Ouvir o moinho", ["As pás rangem no ritmo de uma música. Você conhece essa música e não sabe de onde.", "Lá dentro alguém ronca mais alto que a pedra."]],
	"feno": ["Mexer no feno", ["Tem um buraco do tamanho de uma pessoa. E uma galinha ofendida.", "Você acha uma agulha. Sério. De primeira."]],
	"colmeia": ["Chegar perto", ["Uma abelha pousa no seu nariz, te avalia e desiste.", "A placa diz: 'Elas sabem quando você tem medo.' Você não tem. Elas também sabem disso."]],
	"balanco": ["Balançar", ["Você balança uma vez só. Depois mais uma. Depois ninguém precisa saber.", "Alguém riscou a altura de uma criança no tronco, ano por ano. Parou no oitavo."]],
	"tronco": ["Sentar no tronco", ["Uma fila de formigas desvia de você como quem desvia de um buraco na rua.", "Os cogumelos cresceram em roda. No meio alguém deixou um dente de leite."]],
	"jizo": ["Arrumar o gorro", ["Você endireita o gorrinho vermelho da menor. As outras ficam olhando. São de pedra, mas ficam.", "Tem um pratinho na frente de cada uma. Um deles ainda está quente."]],
	"torii": ["Passar por baixo", ["Você abaixa a cabeça sem saber por quê. O vento para um segundo.", "Tem fitas amarradas, cada uma com um pedido. Um deles é 'que ela esquente a sopa'."]],
	"placa": ["Ler a placa", ["'Vila: 1 km. Mar: longe. Voltar: sempre dá.'", "'CUIDADO.' Só isso. Você olha em volta por um bom tempo."]],
	"fogueira": ["Esquentar as mãos", ["A brasa ainda tá acesa. Quem quer que fosse, saiu correndo e deixou o peixe.", "Três assentos. Um deles tem uma almofada e um nome bordado: 'Visita'."]],
	"mirante": ["Olhar longe", ["Lá de cima dá para ver a vila e uma mulher estendendo roupa. Ela acena. Ela acena para todo mundo.", "Alguém marcou na madeira cada navio que passou. Só um voltou. Tá riscado duas vezes."]],
	"horta": ["Provar um tomate", ["Tava ótimo. Uma voz lá longe grita: 'EU VI!'", "Tem uma fileira de cebolinha. Você passa direto."]],
	"lenha": ["Olhar a lenha", ["Tudo cortado do mesmo tamanho, menos um pedaço. Esse tem um coração entalhado.", "O machado tá fincado tão fundo que virou parte do toco."]],
	"sucata": ["Fuçar a sucata", ["Uma antena, meio motor e uma buzina. Você aperta. FOM. Você aperta de novo.", "Tem uma asa de nave. Pequena. Parece tímida."]],
	"ossos": ["Olhar os ossos", ["Um bicho enorme se deitou aqui e não levantou. Nasceu flor no olho dele.", "Alguém pendurou uma rede nas costelas."]],
	"tenda": ["Espiar a tenda", ["Vazia. Em cima da cama, uma mala feita. Pó de um dedo.", "Um mapa na parede com um X. O X é aqui."]],
	"estatua": ["Ler a base", ["O nome foi raspado. Embaixo sobrou: '...que ficou para segurar a porta.'", "Só ficaram os pés. São pés muito dignos."]],
	"pneus": ["Olhar a pista", ["'LARGADA'. A tinta tá velha, mas a marca do arranque é de hoje.", "Trinta voltas riscadas na pedra. A última parou no meio."]],
	"catavento": ["Ouvir as latas", ["São latas de sopa amarradas em cordão. Batem uma na outra e quase formam uma música.", "Serve para espantar passarinho. Tem um ninho dentro."]],
	"sombrinha": ["Pegar a sombrinha", ["Tá fincada na areia, aberta, no meio do nada. No cabo: 'Lurdes'. ...Foi aqui que ele caiu.", "Fazia trinta anos que não chovia. Ela tá molhada."]],
	"boneco": ["Cumprimentar", ["O boneco tem cachecol, chapéu e a sua cara de quando acabou a comida.", "São dois, de mãos dadas. Um derreteu mais. O outro foi se inclinando junto."]],
	"iglu": ["Bater na porta", ["'TEM GENTE!' Você pede desculpa para um iglu.", "Lá dentro tem uma lareira acesa. Você tem perguntas."]],
	"treno": ["Olhar o trenó", ["As marcas descem o morro, dão três voltas e terminam numa árvore. A árvore tá bem.", "Tem oito coleiras. Uma tá escrita 'Estagiário'."]],
	"nave": ["Tentar ligar", ["'Bip.' Você se anima. 'Bip' era tudo que ela tinha para dizer.", "No banco, um bilhete: 'Só falta a asa.' Embaixo, outra letra: 'E o motor.'"]],
	"pesca": ["Olhar o buraco", ["Alguém deixou a vara e a cadeira. A linha tá puxando. Você solta o peixe e não conta para ninguém.", "Um peixe te olha lá de baixo. Vocês dois piscam."]],
	"cogumelos": ["Subir no cogumelo", ["É macio. Você afunda um palmo e pensa na vida.", "Quando você chega perto eles apagam. Quando você vai embora, acendem. São tímidos."]],
	"lanternas": ["Acender a lanterna", ["Ela já tava acesa. Agora tá mais.", "Cada uma tem um nome. Tem uma sem nome, bem no fim da fila."]],
	"mao": ["Encostar na marca", ["Cinco dedos afundados na pedra. Você põe a sua por cima. Não é nem perto do tamanho do estrago.", "Embaixo alguém escreveu: 'Foi o vento.'"]],
	"correntes": ["Puxar a corrente", ["Do outro lado alguma coisa puxa de volta, sem força, como quem dá boa-noite.", "O cadeado tá aberto. A corrente continua ali por costume."]],
	"forja": ["Olhar a bigorna", ["Uma espada pela metade. Do lado, uma panela inteira. Alguém mudou de ideia a tempo.", "O martelo ainda tá morno."]],
	"guiche": ["Pegar uma senha", ["'Próximo!' Não tem ninguém. Você é o número 4.081. O painel marca 12.", "Um carimbo de INDEFERIDO e, na gaveta, um pedido de demissão. Indeferido."]],
	"caldeirao": ["Provar o caldo", ["Feijoada. Quarenta pratos lavados e empilhados. Você sabe exatamente quem passou por aqui.", "Raspa de panela. A melhor parte."]],
}
var leaves := Color(0.36, 0.58, 0.28, 0.3)


# ---- onde cada um fica
static var tem_solto: Array = TEM.duplicate(true)      # lida por várias linhas: constante não serve
static func na_cela(w, c: Vector2i) -> Dictionary:
	var h := hash(Vector3i(c.x * 3 + 1, c.y * 5 + 2, w.planet * 11 + 9))
	if h % 100 >= 84:
		return {}
	var lista: Array = tem_solto[w.planet]
	for q in 3:
		var r := hash(Vector3i(h, q, 7))
		var p := Vector2((c.x + 0.14 + 0.72 * float(r % 997) / 997.0) * CELA, (c.y + 0.14 + 0.72 * float((r / 997) % 991) / 991.0) * CELA)
		if p.distance_to(w.spawn) < 118.0 or p.distance_to(w._poi_pos(Vector2i(int(floor(p.x / w.POI)), int(floor(p.y / w.POI))))) < 96.0:
			continue
		if not w.Jardins.em(w, p.x, p.y, 8.0).is_empty():
			continue
		var y: float = w.height(p.x, p.y)
		if y < 2.4 or y > 165.0:
			continue
		var lo := y
		var hi := y
		for k in 6:
			var a := TAU * k / 6.0
			var z: float = w.height(p.x + cos(a) * 4.6, p.y + sin(a) * 4.6)
			lo = minf(lo, z)
			hi = maxf(hi, z)
		if hi - lo > 1.7:
			continue
		# vizinho nunca é igual: a cela ímpar anda meia lista
		var kind: String = lista[(absi(c.x) * 5 + absi(c.y) * 7 + (r % 3)) % lista.size()]
		return {"kind": "recanto", "tipo": kind, "pos": p, "h": lo + (y - lo) * 0.35, "id": "r%d:%d:%d" % [w.planet, c.x, c.y], "seed": r}
	return {}


static func perto(w, a: Vector2, raio: float) -> Array:
	var out: Array = []
	var n := int(ceil(raio / CELA))
	var c := Vector2i(int(floor(a.x / CELA)), int(floor(a.y / CELA)))
	for dz in range(-n, n + 1):
		for dx in range(-n, n + 1):
			var k := Vector3i(c.x + dx, c.y + dz, w.planet)
			if not memo.has(k):
				memo[k] = na_cela(w, Vector2i(k.x, k.y))
			var pl: Dictionary = memo[k]
			if not pl.is_empty() and a.distance_to(pl["pos"]) < raio:
				out.append(pl)
	if memo.size() > 4000:
		memo.clear()
	return out


static var memo := {}


# ---- a beira da estrada: lanterna para quem anda de noite, cerca onde o barranco engana, placa na saída
const BEIRA := ["poste", "poste", "cerca", "marcok", "poste", "cerca", "banco"]
static func beira(w, a: Vector2, raio: float) -> Array:
	var out: Array = []
	for e in w.trilhas(a, raio):
		var l: float = e[0].distance_to(e[1])
		var u: Vector2 = (e[1] - e[0]) / l
		var s0: float = (a - e[0]).dot(u)
		for i in range(maxi(1, int((s0 - raio) / 46.0)), mini(int(l / 46.0), int((s0 + raio) / 46.0) + 1)):
			var h := hash(Vector3i(i, int(e[0].x) ^ int(e[1].y), w.planet * 7 + 3))
			if h % 100 >= 74:
				continue
			var lado := 3.3 if (h / 100) % 2 == 0 else -3.3
			var q: Array = w.trilha_em(e, i * 46.0 + float((h / 200) % 17), lado)
			var p: Vector2 = q[0]
			if p.distance_to(a) > raio or p.distance_to(w.spawn) < 60.0:
				continue
			var y: float = w.height(p.x, p.y)
			if y < 2.8 or y > 165.0 or absf(w.height(p.x + 2.0, p.y) - w.height(p.x - 2.0, p.y)) > 1.6:
				continue
			var d: Vector2 = q[1] * (1.0 if lado > 0.0 else -1.0)
			out.append({"kind": "recanto", "tipo": BEIRA[(h / 7) % BEIRA.size()], "pos": p, "h": y - 0.04, "id": "rb%d:%d:%d" % [int(p.x), int(p.y), w.planet], "seed": absi(h), "yaw": atan2(-d.y, d.x)})
	return out


# ---- a malha
func faz(tipo: String, planet: int, v: int, rock_: Color) -> Dictionary:
	begin(planet, v + 40, rock_)
	rng.seed = hash(tipo) + v * 31
	call("_" + tipo, v)
	for q in parts[0].slice(0, 2):
		q.index()
	return {"st": parts[0][0].commit(), "dt": parts[0][1].commit(), "gl": gl.commit(), "boxes": boxes, "fires": fires, "trees": trees}


func _pedra(at: Vector3, r: float, c := Color(0, 0, 0, 0)) -> void:
	var cc := c if c.a > 0.0 else Color(rock, 0.5)
	_ball(at + Vector3(0, r * 0.35, 0), Vector3(r * rng.randf_range(0.9, 1.3), r * rng.randf_range(0.6, 0.9), r * rng.randf_range(0.9, 1.2)), cc.darkened(rng.randf() * 0.2), 7, 5, dt)


func _tora(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	# tora deitada entre dois pontos
	var d := b - a
	var yaw := atan2(-d.z, d.x)
	for i in 6:
		_box(dt, (a + b) * 0.5, Vector3(d.length(), r * 1.15, r * 1.98), c.darkened(0.03 * i), yaw, 0.0) if i == 0 else null
	var B := Basis(Vector3.UP, yaw)
	for i in 8:
		var an := TAU * i / 8.0
		_box(dt, (a + b) * 0.5 + B * Vector3(0, cos(an) * r * 0.72, sin(an) * r * 0.72), Vector3(d.length() * (0.985 + 0.02 * (i % 2)), r * 0.62, r * 0.62), c.darkened(0.05 * (i % 3)), yaw)


func _poco(_v: int) -> void:
	well(Vector3.ZERO)
	_barrel(Vector3(2.6, 0, 0.8), 0.9)
	_path(Vector3(0, 0, 1.9), Vector3(0.6, 0, 6.0), 1.6)


func _espantalho(v: int) -> void:
	_garden(Vector3(0, 0, 0), 0.0)
	var at := Vector3(0.0, 0, 3.4)
	_box(dt, at + Vector3(0, 1.1, 0), Vector3(0.12, 2.2, 0.12), wood)
	_box(dt, at + Vector3(0, 1.55, 0), Vector3(1.9, 0.10, 0.10), wood, 0.0, 0.05)
	_box(dt, at + Vector3(0, 1.42, 0), Vector3(0.62, 0.85, 0.34), [Color(0.72, 0.30, 0.26), Color(0.32, 0.46, 0.68), Color(0.50, 0.56, 0.32)][v % 3], 0.0, 0.03)
	for s in [-1.0, 1.0]:
		_box(dt, at + Vector3(s * 0.62, 1.50, 0), Vector3(0.62, 0.26, 0.22), [Color(0.72, 0.30, 0.26), Color(0.32, 0.46, 0.68), Color(0.50, 0.56, 0.32)][v % 3], 0.0, -0.10 * s)
		_ball(at + Vector3(s * 0.98, 1.44, 0), Vector3(0.12, 0.10, 0.10), Color(0.84, 0.72, 0.40, 0.4), 5, 3, dt)
	_ball(at + Vector3(0, 2.10, 0), Vector3(0.24, 0.27, 0.24), Color(0.86, 0.76, 0.54, 0.4), 8, 6, dt)
	_tube(at, 2.28, 2.31, 0.48, 0.46, Color(0.70, 0.56, 0.30, 0.4), 10, dt)
	_tube(at, 2.31, 2.72, 0.25, 0.10, Color(0.70, 0.56, 0.30, 0.4), 9, dt)
	_ball(at + Vector3(0.78, 1.72, 0.0), Vector3(0.10, 0.12, 0.20), Color(0.10, 0.10, 0.14), 6, 4, dt)


func _horta(_v: int) -> void:
	_garden(Vector3(0, 0, 0), 0.4)
	_barrel(Vector3(3.9, 0, 1.0), 0.8)
	_box(dt, Vector3(-3.7, 0.5, 1.4), Vector3(0.05, 1.3, 0.05), wood, 0.0, 0.25)


func _carroca(v: int) -> void:
	_cart(Vector3.ZERO, 0.5 + v)
	for i in 9:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.8, 3.6)
		var p := Vector3(cos(a) * r, 0.22, sin(a) * r)
		_ball(p, Vector3(0.32, 0.25, 0.32) * rng.randf_range(0.7, 1.15), Color(0.90, 0.48, 0.16).darkened(rng.randf() * 0.15), 9, 5, dt)
		_tube(p, 0.20, 0.32, 0.04, 0.03, Color(0.36, 0.46, 0.22), 5, dt)
	_crate(Vector3(2.5, 0, 1.6), 0.3, 0.7)


func _varal(v: int) -> void:
	_laundry(Vector3(-3.2, 0, 0), Vector3(3.2, 0, 0.6))
	if v % 2 == 0:
		_laundry(Vector3(-2.8, 0, 2.2), Vector3(3.0, 0, 2.6))
	_tube(Vector3(-3.9, 0, 1.2), 0.0, 0.42, 0.40, 0.52, wood.lightened(0.2), 9, dt)
	_box(dt, Vector3(-3.9, 0.46, 1.2), Vector3(0.6, 0.18, 0.5), Color(0.94, 0.94, 0.97), 0.4)


func _moinho(v: int) -> void:
	mill(Vector3.ZERO, 0.6 * v)
	hay(Vector3(5.4, 0, 1.4))
	_barrel(Vector3(3.9, 0, 3.2))
	_crate(Vector3(4.6, 0, 3.9), 0.4)


func _feno(_v: int) -> void:
	hay(Vector3(-1.8, 0, 0))
	hay(Vector3(1.9, 0, 1.2))
	for i in 3:
		_tube(Vector3(0.6 - i * 1.3, 0, -2.6), 0.0, 0.9, 0.62, 0.62, Color(0.78, 0.64, 0.34, 0.4), 12, dt)
		_tube(Vector3(0.6 - i * 1.3, 0, -2.6), 0.9, 0.901, 0.62, 0.0, Color(0.84, 0.70, 0.40, 0.4), 12, dt)
	_box(dt, Vector3(3.6, 0.9, 0.2), Vector3(0.05, 1.8, 0.05), wood.lightened(0.2), 0.0, 0.2)
	_fence(Vector3(-4.5, 0, 3.6), Vector3(4.5, 0, 3.6))


func _colmeia(_v: int) -> void:
	for i in 4:
		var at := Vector3(-2.4 + i * 1.6, 0, 0.5 * (i % 2))
		for s in [-0.3, 0.3]:
			_box(dt, at + Vector3(s, 0.22, 0), Vector3(0.07, 0.44, 0.45), wood)
		for q in 3:
			_box(dt, at + Vector3(0, 0.58 + q * 0.27, 0), Vector3(0.74, 0.25, 0.60), [Color(0.96, 0.92, 0.80, 0.8), Color(0.62, 0.78, 0.86, 0.8), Color(0.95, 0.80, 0.42, 0.8)][(i + q) % 3])
		_box(dt, at + Vector3(0, 1.32, 0), Vector3(0.86, 0.07, 0.72), wood.darkened(0.1))
	_flores(18, 4.2)


func _flores(n: int, r0: float) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * r0
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		_tube(p, 0.0, 0.36, 0.02, 0.015, Color(0.30, 0.52, 0.22, 0.3), 4, dt)
		_ball(p + Vector3(0, 0.40, 0), Vector3(0.11, 0.07, 0.11), [Color(0.95, 0.45, 0.55), Color(1.0, 0.86, 0.38), Color(0.72, 0.56, 0.96), Color(0.98, 0.97, 0.94)][i % 4], 6, 3, dt)


func _balanco(_v: int) -> void:
	trees.append(Vector3(0, 0, 0))
	boxes.append([Vector3(0, 1.8, 0), Vector3(0.7, 3.6, 0.7), 0.0])
	_box(dt, Vector3(1.7, 3.5, 0), Vector3(3.0, 0.20, 0.20), wood, 0.0, 0.04)
	for s in [-0.32, 0.32]:
		_box(dt, Vector3(2.2 + s, 2.05, 0), Vector3(0.03, 2.9, 0.03), Color(0.80, 0.72, 0.52))
	_box(dt, Vector3(2.2, 0.60, 0), Vector3(0.86, 0.06, 0.30), wood.lightened(0.2))
	bench(Vector3(-2.4, 0, 1.8), 2.2)


func _tronco(_v: int) -> void:
	var c := wood.darkened(0.05)
	_tora(Vector3(-2.6, 0.42, 0), Vector3(2.4, 0.46, 0.5), 0.48, c)
	boxes.append([Vector3(-0.1, 0.45, 0.25), Vector3(5.0, 0.9, 0.95), -0.1])
	_tube(Vector3(3.3, 0, 0.7), 0.0, 0.62, 0.62, 0.50, c, 9, dt)
	_tube(Vector3(3.3, 0, 0.7), 0.62, 0.621, 0.50, 0.0, wood.lightened(0.32), 9, dt)
	for i in 11:
		var a := TAU * i / 11.0
		_cogumelo(Vector3(-0.6 + cos(a) * 1.7, 0, 2.6 + sin(a) * 1.7), rng.randf_range(0.16, 0.30), Color(0.86, 0.26, 0.20))
	_ball(Vector3(-0.8, 0.86, 0.1), Vector3(0.9, 0.12, 0.42), leaves, 7, 4, dt)


func _cogumelo(at: Vector3, k: float, c: Color) -> void:
	_tube(at, 0.0, k * 1.5, k * 0.36, k * 0.26, Color(0.94, 0.90, 0.80), 7, dt)
	_ball(at + Vector3(0, k * 1.5, 0), Vector3(k, k * 0.62, k), c, 9, 6, dt)
	for q in 5:
		var a := q * 1.26 + at.x
		_ball(at + Vector3(cos(a) * k * 0.62, k * 1.94, sin(a) * k * 0.62), Vector3.ONE * k * 0.13, Color(0.98, 0.95, 0.88), 5, 3, dt)


func _jizo(_v: int) -> void:
	for i in 6:
		var k := 0.95 if i != 4 else 0.62
		var at := Vector3(-3.0 + i * 1.2, 0, 0.12 * (i % 2))
		_box(dt, at + Vector3(0, 0.14, 0), Vector3(0.72, 0.28, 0.60), rock)
		_tube(at, 0.28, 0.28 + 0.80 * k, 0.28 * k, 0.20 * k, rock.lightened(0.12), 9, dt)
		_ball(at + Vector3(0, 0.28 + 1.02 * k, 0), Vector3(0.23, 0.27, 0.23) * k, rock.lightened(0.18), 9, 6, dt)
		_ball(at + Vector3(0, 0.28 + 1.16 * k, 0), Vector3(0.255, 0.18, 0.255) * k, Color(0.78, 0.16, 0.15), 9, 5, dt)
		_box(dt, at + Vector3(0, 0.28 + 0.66 * k, 0.21 * k), Vector3(0.34, 0.26, 0.05) * k, Color(0.78, 0.16, 0.15))
		_tube(at + Vector3(0, 0, 0.55), 0.0, 0.05, 0.12, 0.16, Color(0.92, 0.91, 0.86), 8, dt)
	_pedra(Vector3(-4.2, 0, -0.4), 0.7)
	_pedra(Vector3(4.3, 0, 0.3), 0.5)


func _torii(_v: int) -> void:
	var red := Color(0.72, 0.22, 0.16, 0.8)
	for i in 4:
		var z := -4.2 + i * 2.8
		var k := 1.0 - 0.05 * i
		for s in [-1.0, 1.0]:
			_tube(Vector3(s * 1.45 * k, 0, z), 0.0, 3.3 * k, 0.17, 0.14, red, 9)
			_tube(Vector3(s * 1.45 * k, 0, z), 0.0, 0.3, 0.24, 0.22, Color(0.18, 0.16, 0.18), 9)
			boxes.append([Vector3(s * 1.45 * k, 1.6, z), Vector3(0.4, 3.2, 0.4), 0.0])
		_box(st, Vector3(0, 3.36 * k, z), Vector3(4.1 * k, 0.24, 0.34), red)
		_box(st, Vector3(0, 3.54 * k, z), Vector3(4.4 * k, 0.12, 0.44), Color(0.18, 0.16, 0.18))
		_box(st, Vector3(0, 2.72 * k, z), Vector3(3.3 * k, 0.17, 0.20), red)
	for i in 7:
		_slab(Vector3(0.1 * (i % 2), 0, -5.2 + i * 1.5), Vector2(1.5, 1.1), rock.lightened(0.2), 0.1 * i)
	for s in [-1.0, 1.0]:
		var at := Vector3(s * 2.6, 0, 4.6)
		_box(dt, at + Vector3(0, 0.15, 0), Vector3(0.8, 0.3, 0.8), rock)
		_tube(at, 0.3, 1.2, 0.16, 0.14, rock.lightened(0.1), 8, dt)
		_box(gl, at + Vector3(0, 1.42, 0), Vector3(0.34, 0.34, 0.34), Color(1.0, 0.82, 0.48))
		_tube(at, 1.62, 1.95, 0.52, 0.06, rock, 6, dt)


func _placa(v: int) -> void:
	_tube(Vector3.ZERO, 0.0, 3.1, 0.10, 0.08, wood, 7, dt)
	for i in 4:
		var y := 2.8 - i * 0.44
		var yaw := i * 1.9 + v
		var b := Basis(Vector3.UP, yaw)
		_box(dt, Vector3(0, y, 0) + b * Vector3(0.55, 0, 0), Vector3(1.3, 0.30, 0.07), wood.lightened(0.24 - 0.05 * i), yaw)
		_box(dt, Vector3(0, y, 0) + b * Vector3(1.22, 0, 0), Vector3(0.22, 0.22, 0.07), wood.lightened(0.24 - 0.05 * i), yaw, PI * 0.25)
		for q in 4:
			_box(dt, Vector3(0, y, 0) + b * Vector3(0.18 + q * 0.24, 0.02, 0.045), Vector3(0.15, 0.10, 0.02), Color(0.20, 0.16, 0.14), yaw)
	_pedra(Vector3(0.4, 0, 0.3), 0.34)
	_pedra(Vector3(-0.35, 0, 0.1), 0.26)


func _fogueira(_v: int) -> void:
	for i in 9:
		var a := TAU * i / 9.0
		_pedra(Vector3(cos(a) * 0.85, 0, sin(a) * 0.85), 0.24)
	for i in 5:
		var a := TAU * i / 5.0
		_box(dt, Vector3(cos(a) * 0.25, 0.24, sin(a) * 0.25), Vector3(0.95, 0.13, 0.13), Color(0.16, 0.12, 0.11, 0.8), -a, 0.55)
	fires.append(Vector3(0, -0.15, 0))
	for i in 3:
		var a := TAU * i / 3.0 + 0.6
		var p := Vector3(cos(a) * 2.5, 0.28, sin(a) * 2.5)
		var t := Vector3(-sin(a), 0, cos(a)) * 0.9
		_tora(p - t, p + t, 0.26, wood)
		boxes.append([p, Vector3(1.8, 0.5, 0.5), -a + PI * 0.5])
	for s in [-1.0, 1.0]:
		_box(dt, Vector3(s * 0.95, 0.75, 0), Vector3(0.07, 1.5, 0.07), wood, 0.0, -0.06 * s)
	_box(dt, Vector3(0, 1.45, 0), Vector3(2.2, 0.06, 0.06), wood)
	_ball(Vector3(0.1, 1.28, 0), Vector3(0.30, 0.13, 0.07), Color(0.62, 0.66, 0.72), 8, 4, dt)


func _mirante(_v: int) -> void:
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_box(st, Vector3(sx * 1.35, 4.1, sz * 1.35), Vector3(0.26, 8.4, 0.26), wood)
			_box(st, Vector3(sx * 1.2, 9.6, sz * 1.2), Vector3(0.16, 2.6, 0.16), wood)
	for i in 4:
		var yaw := i * PI * 0.5
		var b := Basis(Vector3.UP, yaw)
		for y in [2.2, 5.2]:
			_box(dt, b * Vector3(0, y, 1.35), Vector3(3.6, 0.13, 0.12), wood.lightened(0.1), yaw, 0.75 if y < 3.0 else -0.75)
		_box(st, b * Vector3(0, 8.95, 1.62), Vector3(3.4, 0.12, 0.10), wood.lightened(0.15), yaw)
		_box(dt, b * Vector3(0, 8.65, 1.62), Vector3(3.4, 0.08, 0.08), wood.lightened(0.15), yaw)
	_box(st, Vector3(0, 8.2, 0), Vector3(3.6, 0.2, 3.6), wood.lightened(0.1))
	_tube(Vector3.ZERO, 10.8, 12.5, 2.7, 0.1, roofs[1], 4)
	_tube(Vector3.ZERO, 12.4, 14.8, 0.05, 0.04, wood, 5)
	_box(st, Vector3(0.75, 14.3, 0), Vector3(1.4, 0.8, 0.04), Color(0.86, 0.26, 0.22))
	for q in 13:
		_box(dt, Vector3(0, 0.5 + q * 0.6, 1.62), Vector3(0.7, 0.08, 0.08), wood.lightened(0.2))
	for s in [-0.36, 0.36]:
		_box(dt, Vector3(s, 4.1, 1.62), Vector3(0.08, 8.2, 0.08), wood.lightened(0.1))
	boxes.append([Vector3(0, 8.2, 0), Vector3(3.6, 0.2, 3.6), 0.0])
	boxes.append([Vector3(0, 11.5, 0), Vector3(3.0, 1.2, 3.0), 0.0])


func _lenha(_v: int) -> void:
	for y in 4:
		for i in 7 - y:
			var x := -1.5 + i * 0.44 + y * 0.22
			_tube(Vector3(x, 0, 0), 0.0, 0.0, 0.0, 0.0, wood, 3, dt) if false else null
			_tora(Vector3(x, 0.22 + y * 0.38, -0.8), Vector3(x, 0.22 + y * 0.38, 0.8), 0.20, wood.lightened(0.05 * (i % 3)))
	boxes.append([Vector3(-0.2, 0.7, 0), Vector3(3.2, 1.4, 1.7), 0.0])
	_tube(Vector3(2.6, 0, 0.6), 0.0, 0.62, 0.50, 0.44, wood, 9, dt)
	_tube(Vector3(2.6, 0, 0.6), 0.62, 0.621, 0.44, 0.0, wood.lightened(0.35), 9, dt)
	_box(dt, Vector3(2.75, 1.05, 0.6), Vector3(0.9, 0.06, 0.07), wood.lightened(0.25), 0.3, 0.9)
	_box(dt, Vector3(2.52, 0.72, 0.6), Vector3(0.28, 0.24, 0.07), Color(0.62, 0.64, 0.70), 0.3, 0.2)


func _sucata(v: int) -> void:
	var fe := [Color(0.55, 0.34, 0.24), Color(0.42, 0.44, 0.48), Color(0.66, 0.50, 0.28), Color(0.34, 0.46, 0.52)]
	for i in 26:
		var a := rng.randf() * TAU
		var r := rng.randf() * 2.9
		var h := maxf(0.0, 1.7 - r * 0.6)
		_box(dt if i > 7 else st, Vector3(cos(a) * r, h * rng.randf() + 0.2, sin(a) * r), Vector3(rng.randf_range(0.3, 1.5), rng.randf_range(0.1, 0.7), rng.randf_range(0.3, 1.1)), fe[(i + v) % 4].darkened(rng.randf() * 0.25), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))
	for i in 3:
		var at := Vector3(2.4 - i * 2.2, 0.55, 2.0 + 0.4 * i)
		for q in 10:
			var a := TAU * q / 10.0
			_box(dt, at + Vector3(cos(a) * 0.48, sin(a) * 0.48, 0), Vector3(0.34, 0.14, 0.30), Color(0.14, 0.13, 0.15), 0.0, a + PI * 0.5)
	_tube(Vector3(-1.0, 1.0, 0.2), 0.0, 3.6, 0.05, 0.03, fe[1], 5)
	for i in 4:
		_box(dt, Vector3(-1.0, 3.0 + i * 0.42, 0.2), Vector3(1.4 - i * 0.28, 0.04, 0.04), fe[1])
	boxes.append([Vector3(0, 0.7, 0), Vector3(3.6, 1.4, 3.6), 0.4])


func _ossos(_v: int) -> void:
	var m := Color(0.88, 0.83, 0.70, 0.4)
	for i in 6:
		var z := -3.4 + i * 1.25
		var r := 1.9 - absf(i - 2.2) * 0.26
		_ball(Vector3(0, r + 0.25, z), Vector3(0.22, 0.20, 0.42), m, 6, 4)
		for s in [-1.0, 1.0]:
			for k in 6:
				var a := PI * 0.5 * (1.0 - k / 6.0)
				_box(st, Vector3(s * cos(a) * r * 0.85, sin(a) * r + 0.2, z), Vector3(0.46, 0.16, 0.18), m.darkened(0.02 * k), 0.0, -s * (PI * 0.5 - a) * 0.95)
	_ball(Vector3(0, 0.65, 5.4), Vector3(0.85, 0.70, 1.25), m, 9, 6)
	for s in [-1.0, 1.0]:
		_ball(Vector3(s * 0.52, 0.85, 5.9), Vector3(0.24, 0.24, 0.26), Color(0.12, 0.09, 0.08), 7, 5)
		_tube(Vector3(s * 0.52, 0.8, 6.05), 0.0, 0.42, 0.025, 0.02, Color(0.32, 0.55, 0.25), 4, dt)
		_ball(Vector3(s * 0.52, 1.25, 6.05), Vector3(0.14, 0.09, 0.14), Color(0.96, 0.48, 0.56), 6, 3, dt)
	boxes.append([Vector3(0, 0.6, 5.4), Vector3(1.6, 1.2, 2.4), 0.0])


func _tenda(v: int) -> void:
	var c: Color = [Color(0.72, 0.52, 0.34), Color(0.46, 0.50, 0.40), Color(0.56, 0.36, 0.34)][v % 3]
	for s in [1.0, -1.0]:
		_tri([Vector3(s * 1.7, 0, -1.9), Vector3(s * 1.7, 0, 1.9), Vector3(0, 2.2, 1.7)], c, Vector3(s, 0.6, 0))
		_tri([Vector3(s * 1.7, 0, -1.9), Vector3(0, 2.2, 1.7), Vector3(0, 2.2, -1.7)], c.darkened(0.05), Vector3(s, 0.6, 0))
		_tri([Vector3(s * 1.7, 0, -1.9), Vector3(0, 2.2, 1.7), Vector3(s * 1.7, 0, 1.9)], c.darkened(0.35), Vector3(-s, -0.6, 0))
		_tri([Vector3(s * 1.7, 0, -1.9), Vector3(0, 2.2, -1.7), Vector3(0, 2.2, 1.7)], c.darkened(0.35), Vector3(-s, -0.6, 0))
	_tri([Vector3(-1.7, 0, -1.9), Vector3(1.7, 0, -1.9), Vector3(0, 2.2, -1.7)], c.darkened(0.12), Vector3(0, 0, -1))
	_box(dt, Vector3(0, 0.16, -0.4), Vector3(1.0, 0.22, 2.1), Color(0.50, 0.42, 0.60))
	_crate(Vector3(1.0, 0, 2.7), 0.3, 0.6)
	_box(dt, Vector3(-1.5, 0.3, 2.6), Vector3(0.75, 0.5, 0.3), Color(0.44, 0.26, 0.18), 0.4)
	for i in 6:
		_pedra(Vector3(cos(i * 1.05) * 0.6 + 0.2, 0, sin(i * 1.05) * 0.6 + 4.4), 0.18)


func _estatua(v: int) -> void:
	var c := Color(rock.lightened(0.10), 0.5)
	_box(st, Vector3(0, 0.45, 0), Vector3(3.0, 0.9, 3.0), rock)
	_box(st, Vector3(0, 1.0, 0), Vector3(2.5, 0.3, 2.5), rock.lightened(0.1))
	if v % 2 == 0:
		# só as pernas ficaram de pé; o busto caiu para o lado
		for s in [-1.0, 1.0]:
			_tube(Vector3(s * 0.5, 0, 0), 1.1, 3.0 - 0.7 * maxf(s, 0.0), 0.40, 0.52, c, 9)
			_ball(Vector3(s * 0.5, 1.25, 0.28), Vector3(0.38, 0.26, 0.62), c, 8, 5)
		_ball(Vector3(3.3, 0.85, 0.8), Vector3(1.25, 1.0, 1.05), c, 9, 6)
		_ball(Vector3(4.7, 0.62, 1.3), Vector3(0.70, 0.80, 0.70), c.lightened(0.05), 9, 7)
		boxes.append([Vector3(3.7, 0.7, 1.0), Vector3(3.0, 1.4, 1.8), 0.3])
	else:
		# cabeça enorme meio enterrada, olhando o céu
		_ball(Vector3(0, 2.4, 0), Vector3(1.9, 2.5, 1.9), c, 12, 9)
		_ball(Vector3(0, 2.3, 1.75), Vector3(0.34, 0.55, 0.45), c.lightened(0.04), 7, 5)
		for s in [-1.0, 1.0]:
			_ball(Vector3(s * 0.72, 2.75, 1.52), Vector3(0.42, 0.20, 0.22), c.darkened(0.35), 8, 5)
			_box(st, Vector3(s * 0.72, 3.12, 1.62), Vector3(0.9, 0.18, 0.4), c, 0.0, -0.12 * s)
		_box(st, Vector3(0, 1.45, 1.62), Vector3(0.95, 0.16, 0.3), c.darkened(0.3))
	for i in 5:
		_pedra(Vector3(cos(i * 1.4) * 2.7, 0, sin(i * 1.4) * 2.7), rng.randf_range(0.25, 0.55))
	_ball(Vector3(-0.8, 1.2, 1.1), Vector3(0.7, 0.14, 0.5), leaves, 7, 4, dt)
	boxes.append([Vector3(0, 1.4, 0), Vector3(2.8, 2.8, 2.8), 0.0])


func _pneus(_v: int) -> void:
	for s in [-1.0, 1.0]:
		for i in 6:
			for y in 2:
				var at := Vector3(s * 4.2, y * 0.34, -4.0 + i * 1.6)
				_tube(at, 0.0, 0.32, 0.48, 0.48, Color(0.92, 0.90, 0.86) if (i + y) % 2 == 0 else Color(0.74, 0.20, 0.17), 10, dt)
				_tube(at, 0.32, 0.321, 0.48, 0.0, Color(0.12, 0.11, 0.12), 10, dt)
	for i in 8:
		for j in 2:
			_box(dt, Vector3(-3.3 + i * 0.94, 0.03, -4.4 + j * 0.5), Vector3(0.94, 0.05, 0.5), Color(0.94, 0.93, 0.90) if (i + j) % 2 == 0 else Color(0.12, 0.11, 0.13))
	for s in [-1.0, 1.0]:
		_tube(Vector3(s * 3.8, 0, -4.2), 0.0, 4.2, 0.10, 0.08, wood, 6)
	_box(st, Vector3(0, 4.0, -4.2), Vector3(7.6, 0.8, 0.10), Color(0.86, 0.70, 0.30))


func _catavento(_v: int) -> void:
	_tube(Vector3.ZERO, 0.0, 5.4, 0.12, 0.07, Color(0.42, 0.40, 0.42), 7)
	for i in 8:
		var a := TAU * i / 8.0
		_box(st, Vector3(cos(a) * 0.9, 5.4 + sin(a) * 0.9, 0.16), Vector3(1.2, 0.38, 0.05), [Color(0.80, 0.30, 0.22), Color(0.90, 0.72, 0.32), Color(0.36, 0.56, 0.62)][i % 3], 0.0, a)
	for i in 5:
		var a := TAU * i / 5.0
		var p := Vector3(cos(a) * 1.9, 0, sin(a) * 1.9)
		_box(dt, p + Vector3(0, 0.9, 0), Vector3(0.08, 1.8, 0.08), wood)
		for q in 3:
			_tube(p + Vector3(0.12 * (q - 1), 0, 0.1), 1.05 + 0.14 * q, 1.30 + 0.14 * q, 0.09, 0.09, Color(0.72, 0.72, 0.76), 7, dt)


func _sombrinha(_v: int) -> void:
	_tube(Vector3.ZERO, 0.0, 1.9, 0.03, 0.03, Color(0.30, 0.20, 0.16), 6, dt)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		_tri([Vector3(0, 2.0, 0), Vector3(cos(a) * 1.05, 1.62, sin(a) * 1.05), Vector3(cos(b) * 1.05, 1.62, sin(b) * 1.05)], Color(0.74, 0.22, 0.30) if i % 2 == 0 else Color(0.95, 0.88, 0.82), Vector3(cos(a), 2.0, sin(a)), dt)
		_tri([Vector3(0, 1.98, 0), Vector3(cos(b) * 1.05, 1.60, sin(b) * 1.05), Vector3(cos(a) * 1.05, 1.60, sin(a) * 1.05)], Color(0.40, 0.14, 0.18), Vector3(0, -1, 0), dt)
	for i in 5:
		_pedra(Vector3(cos(i * 1.3) * 0.5, 0, sin(i * 1.3) * 0.5), 0.16)
	_box(dt, Vector3(0.9, 0.05, 0.5), Vector3(0.36, 0.02, 0.18), Color(0.96, 0.90, 0.70), 0.5)


func _boneco(v: int) -> void:
	var neve := Color(0.95, 0.97, 1.0)
	for q in 1 + v % 2:
		var at := Vector3(q * 1.45, 0, 0)
		_ball(at + Vector3(0, 0.55, 0), Vector3(0.72, 0.64, 0.72), neve, 12, 8, dt)
		_ball(at + Vector3(0.03, 1.38, 0), Vector3(0.52, 0.48, 0.52), neve, 11, 8, dt)
		_ball(at + Vector3(0.05, 2.00, 0), Vector3(0.36, 0.35, 0.36), neve, 10, 8, dt)
		_tube(at + Vector3(0.05, 0, 0), 1.68, 1.80, 0.42, 0.40, Color(0.78, 0.22, 0.20) if q == 0 else Color(0.24, 0.46, 0.66), 10, dt)
		for s in [-1.0, 1.0]:
			_ball(at + Vector3(0.05 + s * 0.13, 2.08, 0.32), Vector3.ONE * 0.045, Color(0.08, 0.08, 0.10), 6, 4, dt)
			_box(dt, at + Vector3(s * 0.78, 1.5, 0), Vector3(0.75, 0.05, 0.05), wood, 0.0, 0.35 * s)
		_box(dt, at + Vector3(0.05, 1.98, 0.46), Vector3(0.07, 0.07, 0.34), Color(0.95, 0.52, 0.18))
	_tube(Vector3(0.05, 0, 0), 2.28, 2.31, 0.42, 0.42, Color(0.16, 0.14, 0.18), 10, dt)
	_tube(Vector3(0.05, 0, 0), 2.31, 2.66, 0.27, 0.27, Color(0.16, 0.14, 0.18), 10, dt)


func _iglu(_v: int) -> void:
	var neve := Color(0.93, 0.96, 1.0)
	for j in 5:
		var a0 := PI * 0.5 * j / 5.0
		var a1 := PI * 0.5 * (j + 1) / 5.0
		for i in 14:
			if j < 2 and i in [3]:
				continue
			var y := sin((a0 + a1) * 0.5) * 2.3
			var r := cos((a0 + a1) * 0.5) * 2.5
			var a := TAU * (i + 0.5 * (j % 2)) / 14.0
			_box(st, Vector3(cos(a) * r, y, sin(a) * r), Vector3(0.50, 0.62, TAU * r / 14.0 * 0.95), neve.darkened(0.04 * ((i + j) % 3)), -a, 0.24 * j)
	_ball(Vector3(0, 0.0, 0), Vector3(2.2, 2.1, 2.2), Color(0.32, 0.42, 0.58), 12, 8)
	for s in [-1.0, 1.0]:
		_box(st, Vector3(s * 0.75, 0.6, 2.9), Vector3(0.35, 1.2, 1.3), neve)
	_box(st, Vector3(0, 1.30, 2.9), Vector3(1.85, 0.32, 1.3), neve)
	_box(gl, Vector3(0, 0.55, 2.24), Vector3(1.1, 1.0, 0.08), Color(1.0, 0.68, 0.34))
	boxes.append([Vector3(0, 1.1, 0), Vector3(4.2, 2.2, 4.2), 0.0])


func _treno(_v: int) -> void:
	for s in [-1.0, 1.0]:
		_box(dt, Vector3(0, 0.12, s * 0.42), Vector3(2.6, 0.08, 0.10), Color(0.72, 0.30, 0.22, 0.8))
		_box(dt, Vector3(1.45, 0.34, s * 0.42), Vector3(0.6, 0.08, 0.10), Color(0.72, 0.30, 0.22, 0.8), 0.0, 0.9)
		for x in [-0.9, 0.0, 0.9]:
			_box(dt, Vector3(x, 0.30, s * 0.42), Vector3(0.08, 0.34, 0.08), wood)
	_box(dt, Vector3(0, 0.50, 0), Vector3(2.3, 0.07, 1.0), wood.lightened(0.2))
	_box(dt, Vector3(-0.6, 0.80, 0), Vector3(0.8, 0.5, 0.8), Color(0.50, 0.38, 0.62), 0.1)
	_crate(Vector3(0.45, 0.52, 0), 0.2, 0.55)
	trees.append(Vector3(4.4, 0, 0.6))
	boxes.append([Vector3(4.4, 1.5, 0.6), Vector3(0.7, 3.0, 0.7), 0.0])


func _nave(_v: int) -> void:
	var c := Color(0.68, 0.72, 0.78)
	_ball(Vector3(0, 1.1, 0), Vector3(3.2, 1.05, 1.5), c, 12, 7)
	_ball(Vector3(1.5, 1.75, 0), Vector3(1.0, 0.62, 0.80), Color(0.34, 0.56, 0.74), 10, 6)
	_box(st, Vector3(-0.6, 1.15, 2.0), Vector3(1.7, 0.14, 2.2), c.darkened(0.1), 0.2, 0.06)
	_box(st, Vector3(-1.4, 0.18, -3.4), Vector3(1.6, 0.14, 2.0), c.darkened(0.15), 0.9, 0.12)
	_box(st, Vector3(-2.7, 1.9, 0), Vector3(0.9, 1.5, 0.12), Color(0.80, 0.34, 0.26), 0.0, 0.3)
	for i in 3:
		_tube(Vector3(-3.0, 0.7 + i * 0.32, 0.5 - i * 0.5), 0.0, 0.3, 0.24, 0.30, c.darkened(0.45), 8, dt)
	for i in 6:
		_ball(Vector3(-2.0 + i, 0.12, -1.6 + 0.2 * i), Vector3(1.0, 0.35, 0.8), Color(0.94, 0.97, 1.0), 8, 5, dt)
	_box(gl, Vector3(2.9, 1.1, 0.4), Vector3(0.14, 0.14, 0.14), Color(1.0, 0.42, 0.30))
	boxes.append([Vector3(0, 1.0, 0), Vector3(5.6, 1.9, 2.4), 0.0])


func _pesca(_v: int) -> void:
	_tube(Vector3.ZERO, -0.3, 0.16, 2.3, 2.2, Color(0.72, 0.86, 0.96), 14, dt)
	_tube(Vector3.ZERO, 0.16, 0.161, 2.2, 0.0, Color(0.78, 0.90, 0.98), 14, dt)
	_tube(Vector3(0.3, 0, 0), 0.170, 0.171, 0.46, 0.0, Color(0.08, 0.20, 0.34), 12, dt)
	_box(dt, Vector3(-1.2, 0.42, 0.2), Vector3(0.55, 0.07, 0.5), wood.lightened(0.2))
	_box(dt, Vector3(-1.46, 0.75, 0.2), Vector3(0.06, 0.66, 0.5), wood.lightened(0.15))
	for x in [-1.42, -0.98]:
		for z in [0.0, 0.4]:
			_box(dt, Vector3(x, 0.2, z), Vector3(0.05, 0.42, 0.05), wood)
	_box(dt, Vector3(-0.35, 0.85, 0.15), Vector3(1.6, 0.04, 0.04), wood.lightened(0.3), 0.05, 0.45)
	_box(dt, Vector3(0.32, 0.62, 0.02), Vector3(0.012, 1.15, 0.012), Color(0.95, 0.95, 0.95))
	_tube(Vector3(-1.1, 0, -0.9), 0.0, 0.40, 0.20, 0.26, Color(0.40, 0.50, 0.60), 8, dt)


func _cogumelos(v: int) -> void:
	var cs := [Color(0.86, 0.36, 0.52), Color(0.42, 0.62, 0.86), Color(0.94, 0.70, 0.34)]
	for i in 5:
		var a := TAU * i / 5.0 + v
		var k: float = [2.4, 1.5, 1.1, 1.8, 0.9][i]
		var at := Vector3(cos(a) * 3.1, 0, sin(a) * 3.1) if i > 0 else Vector3.ZERO
		_tube(at, 0.0, k * 1.5, k * 0.30, k * 0.20, Color(0.95, 0.90, 0.82), 10)
		_ball(at + Vector3(0, k * 1.5, 0), Vector3(k, k * 0.55, k), cs[(i + v) % 3], 14, 8)
		for q in 7:
			var b := q * 0.9 + i
			_ball(at + Vector3(cos(b) * k * 0.66, k * 1.88, sin(b) * k * 0.66), Vector3(0.12, 0.05, 0.12) * k, Color(1.0, 0.96, 0.88), 6, 4, dt)
			_ball(at + Vector3(cos(b) * k * 0.5, k * 1.30, sin(b) * k * 0.5), Vector3.ONE * 0.05 * k, Color(0.75, 1.0, 0.85), 5, 3, gl)
		boxes.append([at + Vector3(0, k * 1.55, 0), Vector3(k * 1.3, k * 0.6, k * 1.3), 0.0])
		boxes.append([at + Vector3(0, k * 0.6, 0), Vector3(k * 0.5, k * 1.2, k * 0.5), 0.0])


func _poste(v: int) -> void:
	# lanterna de estrada: poste torto, braço e luz pendurada para o lado do caminho
	var c := wood.darkened(0.12)
	_pedra(Vector3(0.12, 0, 0.1), 0.26)
	_pedra(Vector3(-0.2, 0, 0.05), 0.2)
	_tube(Vector3.ZERO, 0.0, 2.9, 0.095, 0.07, c, 7, st)
	_box(st, Vector3(0, 2.72, -0.36), Vector3(0.09, 0.09, 0.95), c)
	_box(dt, Vector3(0, 2.50, -0.18), Vector3(0.06, 0.06, 0.5), c, 0.0)
	_tube(Vector3(0, 0, -0.72), 2.46, 2.70, 0.012, 0.012, Color(0.2, 0.18, 0.18), 4, dt)
	_tube(Vector3(0, 0, -0.72), 2.38, 2.48, 0.19, 0.05, c.darkened(0.3), 6, st)
	_box(gl, Vector3(0, 2.23, -0.72), Vector3(0.20, 0.28, 0.20), Color(0.78, 0.60, 1.0) if style == 4 else Color(1.0, 0.80, 0.46))
	_box(st, Vector3(0, 2.07, -0.72), Vector3(0.27, 0.05, 0.27), c.darkened(0.3))
	if v == 1:
		_box(dt, Vector3(0, 1.55, 0.0), Vector3(0.52, 0.66, 0.04), Color(0.88, 0.82, 0.66), PI * 0.5)
		_box(dt, Vector3(0.03, 1.62, 0.0), Vector3(0.28, 0.30, 0.03), Color(0.46, 0.34, 0.26), PI * 0.5)
	boxes.append([Vector3(0, 1.4, 0), Vector3(0.24, 2.8, 0.24), 0.0])


func _cerca(v: int) -> void:
	var c := wood.lightened(0.06)
	for i in 5:
		if v == 2 and i == 3:
			continue
		var x := -3.2 + i * 1.6
		_box(st, Vector3(x, 0.45, 0), Vector3(0.13, 1.2, 0.13), c.darkened(0.06 * (i % 3)), 0.1 * i)
	for y in [0.42, 0.82]:
		for i in 4:
			if v == 2 and i == 3 and y > 0.5:
				continue
			_box(st if y > 0.5 else dt, Vector3(-2.4 + i * 1.6, y + 0.03 * ((i + v) % 2), 0.07), Vector3(1.66, 0.12, 0.05), c.lightened(0.04 * (i % 2)))
	if v == 1:
		# alguém largou o chapéu
		_tube(Vector3(-1.6, 0, 0), 1.05, 1.08, 0.24, 0.24, Color(0.82, 0.68, 0.38), 9, dt)
		_tube(Vector3(-1.6, 0, 0), 1.08, 1.22, 0.13, 0.10, Color(0.82, 0.68, 0.38), 8, dt)
	boxes.append([Vector3(0, 0.5, 0), Vector3(6.5, 1.0, 0.2), 0.0])


func _marcok(v: int) -> void:
	# pedra de légua, com o que viajante deixa em cima
	_box(st, Vector3(0, 0.42, 0), Vector3(0.44, 0.95, 0.30), rock.lightened(0.08))
	_box(st, Vector3(0, 0.92, 0), Vector3(0.34, 0.14, 0.24), rock.lightened(0.14))
	for i in 3:
		_box(dt, Vector3(0, 0.70 - i * 0.13, -0.155), Vector3(0.05 + 0.08 * ((i + v) % 3), 0.05, 0.02), rock.darkened(0.5))
	for i in 3 + v:
		_pedra(Vector3(0.0, 0.98 + i * 0.075, 0.0), 0.10 - i * 0.012)
	_pedra(Vector3(0.42, 0, 0.1), 0.22)
	boxes.append([Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.36), 0.0])


func _banco(_v: int) -> void:
	var c := wood.lightened(0.10)
	for x in [-0.75, 0.75]:
		_box(st, Vector3(x, 0.20, 0), Vector3(0.12, 0.44, 0.40), c.darkened(0.2))
	for i in 3:
		_box(st, Vector3(0, 0.45, -0.15 + i * 0.15), Vector3(1.9, 0.06, 0.13), c.darkened(0.04 * i))
	_box(dt, Vector3(0.62, 0.56, 0.02), Vector3(0.34, 0.16, 0.26), Color(0.72, 0.24, 0.22))
	_box(dt, Vector3(0.62, 0.65, 0.02), Vector3(0.10, 0.06, 0.08), Color(0.86, 0.36, 0.30), 0.6)
	boxes.append([Vector3(0, 0.25, 0), Vector3(1.9, 0.5, 0.46), 0.0])


func _lanternas(_v: int) -> void:
	for i in 7:
		var a := -0.9 + i * 0.3
		var at := Vector3(sin(a) * 6.0, 0, cos(a) * 6.0 - 5.0)
		_box(dt, at + Vector3(0, 0.12, 0), Vector3(0.62, 0.24, 0.62), rock)
		_tube(at, 0.24, 1.05, 0.14, 0.12, rock.lightened(0.1), 7, dt)
		_box(dt, at + Vector3(0, 1.10, 0), Vector3(0.56, 0.12, 0.56), rock)
		if i != 6:
			_box(gl, at + Vector3(0, 1.34, 0), Vector3(0.32, 0.34, 0.32), Color(0.78, 0.60, 1.0) if style == 4 else Color(1.0, 0.82, 0.50))
		else:
			_box(dt, at + Vector3(0, 1.34, 0), Vector3(0.32, 0.34, 0.32), rock.darkened(0.4))
		_tube(at, 1.52, 1.86, 0.50, 0.05, rock.darkened(0.05), 4, dt)


func _mao(_v: int) -> void:
	var c := Color(rock.lightened(0.05), 0.5)
	_ball(Vector3(0, 1.4, 0), Vector3(2.4, 2.1, 1.5), c, 12, 9)
	var esc := c.darkened(0.55)
	_ball(Vector3(0, 1.45, 1.36), Vector3(0.42, 0.46, 0.16), esc, 9, 6, dt)
	for i in 5:
		var a := 2.55 - i * 0.52
		_ball(Vector3(cos(a) * 0.68, 1.55 + sin(a) * 0.72, 1.33), Vector3(0.13, 0.13, 0.10) + Vector3(absf(cos(a)), absf(sin(a)), 0) * 0.17, esc, 7, 5, dt)
	for i in 7:
		var a := i * 0.9
		_box(dt, Vector3(cos(a) * 1.1, 1.5 + sin(a) * 0.9, 1.22), Vector3(0.9, 0.05, 0.10), esc, 0.0, a)
	for i in 6:
		_pedra(Vector3(cos(i * 1.1) * 2.9, 0, sin(i * 1.1) * 2.2 + 0.6), rng.randf_range(0.22, 0.5), c)
	boxes.append([Vector3(0, 1.3, 0), Vector3(4.0, 2.8, 2.4), 0.0])


func _correntes(_v: int) -> void:
	var fe := Color(0.24, 0.22, 0.27)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var at := Vector3(cos(a) * 4.0, 0, sin(a) * 4.0)
		_tube(at, 0.0, 0.5, 0.85, 0.75, rock, 8)
		_tube(at, 0.5, 5.6 - (i % 2) * 1.8, 0.55, 0.42, Color(rock.darkened(0.15), 0.5), 8)
		boxes.append([at + Vector3(0, 2.4, 0), Vector3(1.1, 4.8, 1.1), 0.0])
		for q in 12:
			var t := (q + 0.5) / 12.0
			var p := at.lerp(Vector3(0, 0.6, 0), t) + Vector3(0, (4.4 - (i % 2) * 1.6) * (1.0 - t) * (1.0 - t), 0)
			_box(dt, p, Vector3(0.36, 0.16 if q % 2 == 0 else 0.05, 0.05 if q % 2 == 0 else 0.16), fe, -a, 0.9 * (1.0 - t))
	_box(st, Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.2), rock.darkened(0.2), 0.3)
	_box(dt, Vector3(0.1, 0.62, 0.66), Vector3(0.34, 0.40, 0.12), Color(0.72, 0.56, 0.26), 0.3)
	boxes.append([Vector3(0, 0.45, 0), Vector3(1.6, 0.9, 1.2), 0.3])


func _forja(_v: int) -> void:
	_box(st, Vector3(-1.8, 0.6, 0), Vector3(1.8, 1.2, 1.5), rock)
	_box(st, Vector3(-1.8, 2.2, -0.4), Vector3(1.3, 2.4, 0.8), rock.darkened(0.1))
	_box(gl, Vector3(-1.8, 1.22, 0.2), Vector3(1.2, 0.10, 0.8), Color(1.0, 0.46, 0.14))
	fires.append(Vector3(-1.8, 0.75, 0.2))
	_tube(Vector3(0.6, 0, 0.4), 0.0, 0.62, 0.38, 0.34, wood, 9, dt)
	_box(dt, Vector3(0.6, 0.80, 0.4), Vector3(0.44, 0.32, 0.30), Color(0.30, 0.30, 0.35))
	_box(dt, Vector3(0.6, 1.00, 0.4), Vector3(0.95, 0.16, 0.36), Color(0.36, 0.36, 0.42))
	_box(dt, Vector3(0.7, 1.12, 0.4), Vector3(0.9, 0.05, 0.12), Color(0.94, 0.62, 0.36), 0.4)
	_barrel(Vector3(1.9, 0, -0.4), 0.8)
	_tube(Vector3(1.4, 0, 1.4), 0.0, 0.34, 0.28, 0.33, Color(0.18, 0.18, 0.22), 10, dt)
	for s in [-1.0, 1.0]:
		_box(st, Vector3(s * 3.0, 1.6, -1.4), Vector3(0.2, 3.2, 0.2), wood)
		_box(st, Vector3(s * 3.0, 1.35, 1.7), Vector3(0.2, 2.7, 0.2), wood)
	_box(st, Vector3(0, 3.05, 0.15), Vector3(6.6, 0.14, 3.7), roofs[2])
	boxes.append([Vector3(-1.8, 1.4, -0.1), Vector3(1.8, 2.8, 1.6), 0.0])


func _guiche(_v: int) -> void:
	var c := Color(0.42, 0.36, 0.50, 0.8)
	_box(st, Vector3(0, 0.55, 0), Vector3(2.6, 1.1, 0.8), c)
	_box(st, Vector3(0, 1.14, 0.08), Vector3(2.9, 0.09, 1.1), c.lightened(0.2))
	for s in [-1.0, 1.0]:
		_box(dt, Vector3(s * 1.2, 1.9, 0.0), Vector3(0.10, 1.5, 0.10), c)
	_box(st, Vector3(0, 2.75, 0), Vector3(2.8, 0.45, 0.12), Color(0.16, 0.14, 0.20))
	for i in 3:
		_box(gl, Vector3(-0.4 + i * 0.4, 2.75, 0.08), Vector3(0.24, 0.28, 0.03), Color(1.0, 0.30, 0.24))
	for i in 5:
		for q in 6 + i * 2:
			_box(dt, Vector3(-0.95 + i * 0.32, 1.21 + q * 0.035, 0.0), Vector3(0.28, 0.03, 0.36), Color(0.94, 0.92, 0.86), 0.06 * sin(q * 2.0 + i))
	for i in 7:
		_box(dt, Vector3(rng.randf_range(-2.5, 2.5), 0.02, rng.randf_range(0.8, 3.4)), Vector3(0.28, 0.01, 0.36), Color(0.94, 0.92, 0.86), rng.randf() * TAU)
	for i in 5:
		for s in [-0.7, 0.7]:
			_tube(Vector3(s, 0, 1.4 + i * 0.9), 0.0, 0.95, 0.05, 0.05, Color(0.70, 0.58, 0.28), 6, dt)
		_box(dt, Vector3(0.7 if i % 2 == 0 else -0.7, 0.86, 1.85 + i * 0.9), Vector3(0.05, 0.05, 0.9), Color(0.66, 0.16, 0.22))
	boxes.append([Vector3(0, 0.6, 0), Vector3(2.7, 1.2, 0.9), 0.0])


func _caldeirao(_v: int) -> void:
	for i in 7:
		var a := TAU * i / 7.0
		_pedra(Vector3(cos(a) * 0.95, 0, sin(a) * 0.95), 0.26)
	fires.append(Vector3(0, -0.3, 0))
	_ball(Vector3(0, 1.05, 0), Vector3(0.92, 0.72, 0.92), Color(0.15, 0.15, 0.18), 13, 8)
	_tube(Vector3.ZERO, 1.48, 1.58, 0.80, 0.86, Color(0.20, 0.20, 0.24), 13)
	_tube(Vector3.ZERO, 1.50, 1.501, 0.78, 0.0, Color(0.26, 0.13, 0.10), 13)
	_box(dt, Vector3(0.35, 2.0, 0.1), Vector3(1.5, 0.07, 0.09), wood.lightened(0.2), 0.3, 1.0)
	for q in 4:
		for i in 10:
			_tube(Vector3(2.0 + 0.55 * (q % 2), 0.05 * i, -0.6 + 0.6 * (q / 2)), 0.0, 0.04, 0.16, 0.24, Color(0.93, 0.92, 0.88).darkened(0.02 * (i % 2)), 10, dt)
	for i in 3:
		var p := Vector3(-2.2, 0.28, -1.4 + i * 1.3)
		_tora(p - Vector3(0.7, 0, 0), p + Vector3(0.7, 0, 0), 0.24, wood)
	boxes.append([Vector3(0, 0.9, 0), Vector3(1.8, 1.8, 1.8), 0.0])
