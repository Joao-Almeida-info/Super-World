extends Control
const Tema = preload("res://scripts/tema.gd")
# Botão de jogo: disco escuro, aro colorido, ícone, custo e recarga.
var key := ""
var color := Color.WHITE
var icon: Texture2D
var caption := ""
var down := false
var ready_k := 1.0     # 0 a 1: recarga ou recurso disponível
var press_k := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(d: float) -> void:
	var goal := 1.0 if down else 0.0
	if absf(press_k - goal) > 0.01:
		press_k = lerpf(press_k, goal, 1.0 - exp(-22.0 * d))
		queue_redraw()


func set_down(v: bool) -> void:
	down = v
	queue_redraw()


func set_ready(k: float) -> void:
	if absf(k - ready_k) > 0.02 or (k >= 1.0) != (ready_k >= 1.0):
		ready_k = k
		queue_redraw()


func set_caption(t: String) -> void:
	if t != caption:
		caption = t
		if legendas:
			legendas.queue_redraw()


# disco, aro e ícones moram numa folha só: a placa de vídeo desenha todos os botões de uma vez
const CEL := 160
static var folha: ImageTexture
static var casa := {}          # ícone -> lugar na folha
static func _monta(icones: Array) -> void:
	var im := Image.create(CEL * 6, CEL * 5, false, Image.FORMAT_RGBA8)
	for k in 2:
		for y in CEL:
			for x in CEL:
				var d := Vector2(x - CEL * 0.5 + 0.5, y - CEL * 0.5 + 0.5).length()
				var a := clampf(CEL * 0.5 - 1.5 - d, 0.0, 1.0)
				if k == 1:
					a *= clampf(d - CEL * 0.5 + 9.5, 0.0, 1.0)
				im.set_pixel(k * CEL + x, y, Color(1, 1, 1, a))
	# o aro é uma pincelada só, dada em volta
	var pin: Image = (load("res://texturas/ui/aro.png") as Texture2D).get_image()
	if pin.is_compressed():
		pin.decompress()
	pin.convert(Image.FORMAT_RGBA8)
	pin.resize(CEL, CEL, Image.INTERPOLATE_LANCZOS)
	im.blit_rect(pin, Rect2i(0, 0, CEL, CEL), Vector2i(CEL, 0))
	var n := 2
	for t in icones:
		var q: Image = (t as Texture2D).get_image()
		if q.is_compressed():
			q.decompress()
		q.convert(Image.FORMAT_RGBA8)
		q.resize(CEL - 8, CEL - 8, Image.INTERPOLATE_LANCZOS)
		var o := Vector2i(n % 6, n / 6) * CEL
		im.blit_rect(q, Rect2i(0, 0, CEL - 8, CEL - 8), o + Vector2i(4, 4))
		casa[t] = Rect2(o + Vector2i(4, 4), Vector2(CEL - 8, CEL - 8))
		n += 1
	im.generate_mipmaps()
	folha = ImageTexture.create_from_image(im)


# as legendas de todos, num desenho só
class Legendas extends Control:
	var lista: Array = []
	func _init(b: Array) -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		lista = b
		for x in lista:
			x.legendas = self
			x.item_rect_changed.connect(queue_redraw)
			x.visibility_changed.connect(queue_redraw)
	func _draw() -> void:
		var f: Font = Tema.texto
		for b in lista:
			# o botão de agir diz em letra grande o que vai acontecer
			if b.key == "use" and b.visible and b.caption != "":
				var w := Tema.titulo.get_string_size(b.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
				var p := Vector2(b.position.x + b.size.x * 0.5, b.position.y + b.size.y + 18)
				draw_style_box(Tema.pincel(Tema.VERM), Rect2(p.x - w * 0.5 - 34, p.y - 22, w + 78, 44))
				draw_string(Tema.titulo, p + Vector2(-w * 0.5, 9), b.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Tema.PAPEL)
		for passo in 2:
			for b in lista:
				if b.caption == "" or not b.visible or b.key == "use":
					continue
				var w := f.get_string_size(b.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
				var p: Vector2 = b.position + Vector2(b.size.x * 0.5 - w * 0.5, b.size.y + 14)
				if passo == 0:
					draw_string_outline(f, p, b.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 7, Tema.TINTA)
				else:
					draw_string(f, p, b.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Tema.PAPEL)
var legendas: Control


func _draw() -> void:
	var r := size.x * 0.5 * (1.0 - 0.09 * press_k)
	var c := size * 0.5
	var on := ready_k >= 1.0
	var q := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var disco := Rect2(0, 0, CEL, CEL)
	var aro := Rect2(CEL, 0, CEL, CEL)
	draw_texture_rect_region(folha, Rect2(q.position + Vector2(0, 3), q.size), disco, Color(0, 0, 0, 0.25))
	draw_texture_rect_region(folha, q, disco, Color(Tema.TINTA, 0.66).lerp(Color(color, 0.8), press_k))
	draw_texture_rect_region(folha, q, aro, color if on else Color(color, 0.35))
	if icon and casa.has(icon):
		var s := r * 1.16
		draw_texture_rect_region(folha, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), casa[icon], Color(1, 1, 1, 0.96 if on else 0.38))
	if not on and ready_k > 0.02:
		draw_arc(c, r - 3.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(ready_k, 0.0, 1.0), 40, color.darkened(0.35), 4.0, true)
