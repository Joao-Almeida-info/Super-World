extends RefCounted
# A CARA DO JOGO: tinta, papel, vermelho de carimbo e ouro. Toda tela puxa daqui.
# O que está escolhido leva pincelada vermelha. O que se pode tocar tem ouro. O resto é tinta escura.
const TINTA := Color(0.075, 0.062, 0.070)
const FUNDO := Color(0.17, 0.145, 0.155)
const PAPEL := Color(0.97, 0.93, 0.84)
const APAGA := Color(0.74, 0.69, 0.62)
const VERM := Color(0.86, 0.20, 0.13)
const OURO := Color(1.0, 0.78, 0.30)
const VIDA := Color(0.93, 0.24, 0.20)
const KI := Color(1.0, 0.80, 0.25)
const FOLEGO := Color(0.42, 0.86, 0.46)
static var titulo: Font = load("res://fontes/titulo.ttf")
static var texto: Font = load("res://fontes/texto.ttf")
static var numero: Font = load("res://fontes/numero.ttf")


static func _tex(arq: String, c: Color, m: Array, conteudo: Array) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://texturas/ui/%s.png" % arq)
	s.modulate_color = c
	s.texture_margin_left = m[0]
	s.texture_margin_top = m[1]
	s.texture_margin_right = m[2]
	s.texture_margin_bottom = m[3]
	s.content_margin_left = conteudo[0]
	s.content_margin_top = conteudo[1]
	s.content_margin_right = conteudo[2]
	s.content_margin_bottom = conteudo[3]
	return s


# pincelada: escolhido, título, aviso
static func pincel(c := VERM, lado := 26.0) -> StyleBoxTexture:
	return _tex("pincel", c, [40, 0, 190, 0], [lado, 6, lado + 14.0, 6])


# para palavra curta: a mesma tinta, com o rabo da pincelada menor
static func toque(c := VERM, lado := 18.0) -> StyleBoxTexture:
	return _tex("pincel", c, [14, 0, 60, 0], [lado, 4, lado + 22.0, 4])


static func fio(c := Color(TINTA, 0.78), lado := 22.0) -> StyleBoxTexture:
	return _tex("fio", c, [30, 0, 150, 0], [lado, 5, lado + 26.0, 5])


static func painel(c := Color(TINTA, 0.93), margem := 26.0) -> StyleBoxTexture:
	return _tex("painel", c, [34, 34, 34, 34], [margem, margem, margem, margem])


# chapa inclinada, como lâmina: botões e barras
static func lamina(c := FUNDO, torto := 0.16, fio_c := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.skew = Vector2(torto, 0.0)
	s.set_corner_radius_all(2)
	s.set_content_margin_all(7)
	s.content_margin_left = 14
	s.content_margin_right = 14
	if fio_c.a > 0.0:
		s.border_color = fio_c
		s.border_width_bottom = 3
	return s


static func letra(l: Control, px: int, c := PAPEL, qual := "texto", borda := 0) -> void:
	l.add_theme_font_override("font", {"titulo": titulo, "texto": texto, "numero": numero}[qual])
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	if borda > 0:
		l.add_theme_constant_override("outline_size", borda)
		l.add_theme_color_override("font_outline_color", TINTA)


static func rotulo(t: String, px: int, c := PAPEL, qual := "texto", borda := 0) -> Label:
	var l := Label.new()
	l.text = t
	letra(l, px, c, qual, borda)
	return l


# o tema de tudo que não foi vestido à mão
static func bota() -> void:
	# quem atualiza sem reinstalar não recebe as opções do projeto: por isso é o tema de fábrica que se veste aqui
	var t := ThemeDB.get_default_theme()
	ThemeDB.fallback_font = texto
	t.default_font = texto
	t.default_font_size = 20
	t.set_color("font_color", "Label", PAPEL)
	for q in [["normal", lamina(FUNDO, 0.12, Color(OURO, 0.55))], ["hover", lamina(FUNDO, 0.12, Color(OURO, 0.55))], ["pressed", lamina(VERM, 0.12, OURO)], ["disabled", lamina(Color(FUNDO, 0.45), 0.12)], ["focus", StyleBoxEmpty.new()]]:
		t.set_stylebox(q[0], "Button", q[1])
	for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(q, "Button", PAPEL)
	t.set_color("font_disabled_color", "Button", Color(APAGA, 0.5))
	var campo := lamina(Color(0.03, 0.025, 0.03, 0.9), 0.0, OURO)
	t.set_stylebox("normal", "LineEdit", campo)
	t.set_stylebox("focus", "LineEdit", campo)
	t.set_color("font_color", "LineEdit", PAPEL)
	t.set_color("caret_color", "LineEdit", OURO)
	t.set_color("font_placeholder_color", "LineEdit", Color(APAGA, 0.7))
	var trilho := lamina(Color(0.30, 0.26, 0.26), 0.0)
	trilho.set_content_margin_all(4)
	var cheio := lamina(VERM, 0.0)
	cheio.set_content_margin_all(4)
	t.set_stylebox("slider", "HSlider", trilho)
	t.set_stylebox("grabber_area", "HSlider", cheio)
	t.set_stylebox("grabber_area_highlight", "HSlider", cheio)
	var pe := bola(38, OURO)
	for q in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(q, "HSlider", pe)
	var rolo := StyleBoxFlat.new()
	rolo.bg_color = Color(OURO, 0.75)
	rolo.set_corner_radius_all(3)
	rolo.set_content_margin_all(3)
	var vao := StyleBoxFlat.new()
	vao.bg_color = Color(1, 1, 1, 0.07)
	vao.set_content_margin_all(3)
	for q in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(q, "VScrollBar", rolo)
	t.set_stylebox("scroll", "VScrollBar", vao)
	t.set_stylebox("panel", "PanelContainer", painel())


static func bola(px: int, c: Color) -> ImageTexture:
	var im := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var r := px * 0.5
	for y in px:
		for x in px:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var q := c if d < r - 5.0 else TINTA
			im.set_pixel(x, y, Color(q, clampf(r - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)
