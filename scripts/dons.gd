extends Node3D
# TRANSFORMAÇÕES E PODERES: o que o herói tira dos chefes. Chefe caiu, a luz dele fica no lugar; quem chega perto recolhe; escolhe-se no menu.
# grau de 1 a 5: diz a cor no inventário e o TAMANHO DA CENA de quem se transforma. Nada aqui vem de graça.
const L = preload("res://scripts/luz_ki.gd")
# forca multiplica o golpe, veloz a perna e o voo, casca o que ele apanha (menor é melhor). dura: segundos com o ki cheio
const FORMAS := {
	"quente": {"nome": "Sangue Quente", "diz": "O corpo ferve e o golpe pesa. Passa rápido.", "grau": 1, "forca": 1.35, "veloz": 1.05, "casca": 1.0, "dura": 28.0, "cor": Color(1.0, 0.34, 0.20)},
	"primeira": {"nome": "Primeira Forma", "diz": "O cabelo levanta e o ki para de caber dentro dele.", "grau": 2, "forca": 1.6, "veloz": 1.10, "casca": 0.92, "dura": 42.0, "cor": Color(0, 0, 0, 0)},
	"trovoada": {"nome": "Trovoada", "diz": "Anda com a tempestade em volta. É a mais rápida.", "grau": 3, "forca": 1.6, "veloz": 1.40, "casca": 0.95, "dura": 40.0, "cor": Color(0.36, 0.66, 1.0)},
	"segunda": {"nome": "Segunda Forma", "diz": "O cabelo embranquece. O chão não aguenta ele parado.", "grau": 4, "forca": 2.0, "veloz": 1.18, "casca": 0.80, "dura": 50.0, "cor": Color(0, 0, 0, 0)},
	"presenca": {"nome": "Presença", "diz": "Ele não corre. Os outros é que recuam.", "grau": 5, "forca": 2.4, "veloz": 1.0, "casca": 0.65, "dura": 50.0, "cor": Color(1.0, 0.16, 0.24)},
}
const PODERES := {
	"onda": {"nome": "Onda", "diz": "Junta nas duas mãos e solta reto.", "grau": 1, "ki": 35.0, "forca": 3, "area": 1, "pressa": 2},
	"pulso": {"nome": "Pulso", "diz": "Estoura em volta do corpo e joga longe quem encostou.", "grau": 2, "ki": 25.0, "forca": 2, "area": 4, "pressa": 5},
	"lanca": {"nome": "Lança", "diz": "Um fio de ki que atravessa a guarda.", "grau": 2, "ki": 22.0, "forca": 2, "area": 1, "pressa": 4},
	"chuva": {"nome": "Chuva", "diz": "Uma luz sobe, abre lá no alto e cai em cima dele.", "grau": 3, "ki": 45.0, "forca": 4, "area": 4, "pressa": 2},
	"nascente": {"nome": "Nascente", "diz": "A mão no chão. O ki corre por baixo e sobe onde ele pisa.", "grau": 4, "ki": 50.0, "forca": 5, "area": 3, "pressa": 1},
}
const ORDEM_F := ["quente", "primeira", "trovoada", "segunda", "presenca"]
const ORDEM_P := ["onda", "pulso", "lanca", "chuva", "nascente"]
# a fila do que os chefes soltam
const FILA := ["quente", "pulso", "primeira", "lanca", "trovoada", "chuva", "segunda", "nascente", "presenca"]
const GRAU := [Color.WHITE, Color(0.52, 0.60, 0.68), Color(0.24, 0.66, 0.40), Color(0.20, 0.50, 0.92), Color(0.62, 0.30, 0.86), Color(0.94, 0.46, 0.06)]
const GRAU_N := ["", "Comum", "Raro", "Muito raro", "Lendário", "Único"]
var main
var no: Node3D
var qual := ""
var t := 0.0


static func de(id: String) -> Dictionary:
	return FORMAS.get(id, PODERES.get(id, {}))


static func e_forma(id: String) -> bool:
	return FORMAS.has(id)


func tem(id: String) -> bool:
	return id == "onda" or main.progress.dons.has(id)


func cor(id: String) -> Color:
	var c: Color = de(id).get("cor", Color(0, 0, 0, 0))
	return c if c.a > 0.0 else main.player.aura_color


# quem já tinha despertado na história, ou já tinha passado do Brann, não perde nada na troca do Ímpeto
static func herda(pg, formas: int) -> void:
	var l: Array = []
	if pg.chapter >= 1 or pg.ended != "":
		l.append("quente")
	if formas > 0:
		l.append("primeira")
	if pg.ended != "":
		l.append("segunda")
	if pg.solto != "":
		l.append(pg.solto)       # fechou o jogo com a luz ainda no chão
		pg.solto = ""
	for x in l:
		if not pg.dons.has(x):
			pg.dons.append(x)
			if e_forma(x):
				pg.forma = x


# um chefe caiu
func caiu(nome: String, hp: float, onde: Vector3) -> void:
	var pg = main.progress
	var falta: Array = FILA.filter(func(x): return not pg.dons.has(x) and x != pg.solto and (x != "presenca" or hp >= 3.0))
	if falta.is_empty():
		return
	var ch := "caiu_" + nome
	var ja: bool = pg.n.has(ch)
	pg.n[ch] = int(pg.n.get(ch, 0)) + 1
	# na primeira vez cada chefe sempre solta; repetindo, uma em cinco
	if ja and randf() > 0.2:
		return
	if qual != "":
		_recolhe()
	_solta(falta[0], onde)


func _solta(id: String, onde: Vector3) -> void:
	qual = id
	t = 0.0
	main.progress.solto = id
	main.progress.save()
	var c := cor(id)
	no = Node3D.new()
	add_child(no)
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 18
	s.rings = 9
	var m := L.no(s, L.tinta("onda", {"tint": c, "bands": 2.0, "speed": 0.8}))
	m.scale = Vector3.ONE * 0.15
	no.add_child(m)
	no.add_child(L.clarao(c, 1.1, 1.0, 0.8, false))
	# o fio de luz para cima: dá para achar de longe
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.0
	tubo.bottom_radius = 0.05
	tubo.height = 5.0
	tubo.radial_segments = 8
	var f := L.no(tubo, L.tinta("onda", {"tint": c, "soft": 1.0, "bands": 3.0, "speed": 0.5}))
	f.position.y = 2.5
	no.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 0.7
	l.omni_range = 5.0
	l.shadow_enabled = false
	l.add_to_group("lampada")
	no.add_child(l)
	no.global_position = onde + Vector3(0, 1.0, 0)


func _process(delta: float) -> void:
	if qual == "" or no == null:
		return
	t += delta
	var pl = main.player
	var w = main.world
	var p: Vector3 = no.global_position
	var chao: float = w.ground(p.x, p.z) + 1.0
	if t < 0.9:
		p.y = maxf(p.y + delta * (1.6 - 3.0 * t), chao)      # sobe do corpo e assenta
	else:
		p.y = lerpf(p.y, chao + 0.08 * sin(t * 2.2), 1.0 - exp(-4.0 * delta))
	var d: float = p.distance_to(pl.global_position + Vector3(0, 1.0, 0))
	var livre: bool = not main.talking and not pl.dead and not is_instance_valid(main.enemy) and t > 1.4
	# sente quem ganhou: de perto ela vem sozinha. Viajou e deixou para trás? Ela acha o caminho
	if livre and (d < 4.5 or t > 40.0 or d > 60.0):
		if d > 60.0:
			p = pl.global_position + Vector3(0, 8.0, 0)
		p = p.move_toward(pl.global_position + Vector3(0, 1.15, 0), delta * (3.0 + 9.0 / maxf(d, 0.6)))
		if d < 0.5:
			_recolhe()
			return
	no.global_position = p


func _recolhe() -> void:
	var id := qual
	qual = ""
	if no:
		no.queue_free()
		no = null
	var pl = main.player
	var c := cor(id)
	main.progress.solto = ""
	ganha(id)
	main.fx.sound("an_brilho", 0.8, 2.0)
	main.fx.sound("kistart", 1.0, 0.0)
	L.pisca(main, pl.global_position + Vector3(0, 1.2, 0), c, 3.2, 0.5)
	main.fx.ring(pl.global_position + Vector3(0, 0.2, 0), c, 5.0, 0.7)
	main.ajustes.buzz(70)
	cartao(id)


func ganha(id: String) -> void:
	var pg = main.progress
	if not pg.dons.has(id):
		pg.dons.append(id)
	# o primeiro já entra em uso; depois quem escolhe é a pessoa, mas forma mais rara toma o lugar da mais simples
	if e_forma(id):
		if pg.forma == "" or int(FORMAS[id]["grau"]) > int(FORMAS[pg.forma]["grau"]):
			usa(id)
	elif pg.poder == "onda":
		usa(id)
	pg.save()


func usa(id: String) -> void:
	if not tem(id):
		return
	if e_forma(id):
		if main.player.formas.on():
			main.player.formas.volta(false)
		main.progress.forma = id
	else:
		main.progress.poder = id
	main.progress.save()
	main.poder_botao()


# atalho de teste do João: sete toques na versão
func tudo() -> void:
	for x in FILA:
		if not main.progress.dons.has(x):
			main.progress.dons.append(x)
	usa("presenca")


# ---------- o cartão de quem ganhou: foto, nome, o que faz e qual botão aperta
var carta: Control
func cartao(id: String) -> void:
	if carta and is_instance_valid(carta):
		carta.queue_free()
	var e := de(id)
	var c: Color = GRAU[int(e["grau"])]
	carta = PanelContainer.new()
	carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.965, 0.975, 0.99, 0.94)
	sb.set_corner_radius_all(8)
	sb.border_color = c
	sb.border_width_left = 10
	sb.set_content_margin_all(12)
	sb.content_margin_left = 22
	sb.content_margin_right = 26
	carta.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	carta.add_child(h)
	var f := TextureRect.new()
	f.texture = foto(id)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	f.custom_minimum_size = Vector2(170, 118)
	h.add_child(f)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	const T = preload("res://scripts/tema.gd")
	var esc := Color(0.17, 0.19, 0.24)
	v.add_child(T.rotulo("Transformação nova" if e_forma(id) else "Poder novo", 18, c.darkened(0.15)))
	v.add_child(T.rotulo(e["nome"], 36, esc, "titulo"))
	v.add_child(T.rotulo(e["diz"], 19, esc))
	var uso: bool = id in [main.progress.forma, main.progress.poder]
	v.add_child(T.rotulo(("Já está em uso: botão %s." % ("Transformar" if e_forma(id) else String(e["nome"]))) if uso else "Troque no menu, em Arsenal.", 18, Color(esc, 0.7)))
	main.hud.add_child(carta)
	carta.reset_size()
	var tela: Vector2 = main.get_viewport().get_visible_rect().size
	carta.position = Vector2((tela.x - carta.size.x) * 0.5, 96.0)
	carta.modulate.a = 0.0
	var y: float = carta.position.y
	carta.position.y = y - 30.0
	var tw := carta.create_tween()
	tw.tween_property(carta, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(carta, "position:y", y, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(5.0)
	tw.tween_property(carta, "modulate:a", 0.0, 0.4)
	tw.tween_callback(carta.queue_free)


static func foto(id: String) -> Texture2D:
	var a := "res://texturas/arsenal/%s.webp" % id
	return load(a) if ResourceLoader.exists(a) else null
