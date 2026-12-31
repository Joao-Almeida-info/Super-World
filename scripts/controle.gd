extends CanvasLayer
# Controle (Bluetooth ou cabo). No jogo cada botão é um golpe; nos menus vira um cursor que pula de botão em botão.
const KEYS := {JOY_BUTTON_A: "pulo", JOY_BUTTON_B: "dodge", JOY_BUTTON_X: "atk", JOY_BUTTON_Y: "blast", JOY_BUTTON_LEFT_SHOULDER: "fly", JOY_BUTTON_RIGHT_SHOULDER: "beam", JOY_BUTTON_LEFT_STICK: "tp", JOY_BUTTON_RIGHT_STICK: "lock", JOY_BUTTON_DPAD_UP: "use", JOY_BUTTON_DPAD_DOWN: "heal", JOY_BUTTON_DPAD_LEFT: "gesto", JOY_BUTTON_DPAD_RIGHT: "ficha", JOY_BUTTON_START: "menu", JOY_BUTTON_BACK: "mapa"}
const TRIG := {JOY_AXIS_TRIGGER_LEFT: "blk", JOY_AXIS_TRIGGER_RIGHT: "ki"}
var main
var on := false          # o último comando veio do controle
var dev := 0
var down := {}           # tecla -> apertada
var stick := Vector2.ZERO
var dot: Panel
var at := Vector2(640, 360)
var moved := false
var was_menu := false
var told := false
var drove := false


func _ready() -> void:
	layer = 120
	dot = Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1.0, 0.82, 0.25, 0.35)
	s.border_color = Color(1, 1, 1, 0.95)
	s.set_border_width_all(4)
	s.set_corner_radius_all(22)
	dot.add_theme_stylebox_override("panel", s)
	dot.size = Vector2(44, 44)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	add_child(dot)


func curve(v: Vector2) -> Vector2:
	var l := v.length()
	if l < 0.14:
		return Vector2.ZERO
	return v / l * clampf((l - 0.14) / 0.82, 0.0, 1.0)


func in_menu() -> bool:
	if not main.started or main.talking or main.map_open or main.corte.kind != "" or main.epilogo.kind != "" or main.player_dead:
		return true
	for p in [main.ficha, main.livro, main.gestos, main.painel]:
		if p != null and p.get("visible") == true:
			return true
	return false


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed and e.device != -7:
		if on:
			_let_go()
			on = false
		return
	if e is InputEventJoypadButton:
		dev = e.device
		on = true
		_key(KEYS.get(e.button_index, ""), e.pressed)
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.35:
			dev = e.device
			on = true
		if TRIG.has(e.axis):
			var k: String = TRIG[e.axis]
			if e.axis_value > 0.45 and not down.get(k, false):
				_key(k, true)
			elif e.axis_value < 0.25 and down.get(k, false):
				_key(k, false)


func _key(k: String, press: bool) -> void:
	if k == "":
		return
	if main.foto and main.foto.on:
		if press:
			main.foto.tecla(k)
		return
	if not press:
		if down.get(k, false) and main.buttons.has(k):
			main.key_up(k)
		down.erase(k)
		return
	if in_menu():
		match k:
			"pulo":
				_click()
			"use":
				_jump(Vector2.UP)
			"heal":
				_jump(Vector2.DOWN)
			"gesto":
				_jump(Vector2.LEFT)
			"ficha":
				_jump(Vector2.RIGHT)
			"mapa", "dodge":
				if main.map_open:
					main._open_map(false)
		return
	if k == "mapa":
		main._open_map(true)
		return
	if main.testing or k == "use" and main.use_now.is_empty():
		return
	down[k] = true
	main.key_down(k)


func _let_go() -> void:
	for k in down.keys():
		if main.buttons.has(k):
			main.key_up(k)
	down.clear()
	if drove:
		main.joy_vec = Vector2.ZERO
		drove = false


func _click() -> void:
	for p in [true, false]:
		var e := InputEventMouseButton.new()
		e.device = -7
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if p else 0
		var g: Vector2 = get_viewport().get_screen_transform() * at
		e.position = g
		e.global_position = g
		Input.parse_input_event(e)


func _buttons(n: Node, out: Array) -> void:
	if n is Control and not n.is_visible_in_tree() or n is CanvasLayer and not n.visible:
		return
	if n is BaseButton and not n.disabled or n is Slider:
		var r: Rect2 = n.get_global_rect()
		if Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(r.get_center()):
			out.append(r.get_center())
	for c in n.get_children():
		_buttons(c, out)


# pula para o botão mais perto naquele lado
func _jump(d: Vector2) -> void:
	var l: Array = []
	_buttons(main, l)
	var best := INF
	var to := at
	for c in l:
		var v: Vector2 = c - at
		var f := v.dot(d)
		if f < 6.0:
			continue
		var cost := f + absf(v.dot(d.orthogonal())) * 2.2
		if cost < best:
			best = cost
			to = c
	at = to
	moved = true


var on_era := false
func tick(delta: float) -> void:
	var menu := in_menu()
	if menu != was_menu:
		was_menu = menu
		moved = false
		at = get_viewport().get_visible_rect().size * Vector2(0.5, 0.5)
		if menu:
			_let_go()
	if on != on_era:
		on_era = on
		for k in main.buttons:
			var b: Control = main.buttons[k]
			b.modulate.a = 0.0 if on and k != "use" else 1.0
		main.joy_base.visible = not on
		main.joy_knob.visible = not on
	if on and main.buttons["use"].visible and not str(main.buttons["use"].caption).begins_with("Cima"):
		main.buttons["use"].set_caption("Cima: " + str(main.buttons["use"].caption))
	dot.visible = on and menu and moved
	if not on:
		return
	var l := curve(Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)))
	var r := curve(Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)))
	if menu:
		var m := l + r
		if m.length() > 0.05:
			moved = true
			at = (at + m * 900.0 * delta).clamp(Vector2.ZERO, get_viewport().get_visible_rect().size)
		dot.position = at - dot.size * 0.5
		return
	if main.testing:
		return
	if not told:
		told = true
		main._msg("Controle ligado!\nRT acelera, LB voa, A sobe, LT desce", 5.0)
	drove = true
	main.joy_vec = l
	var k: float = main.ajustes.v["camera"] * delta
	if main.player.jet:
		main.jet_drag += r * r.length() * Vector2(2.0, 1.9) * k
	else:
		main.cam_yaw -= r.x * r.length() * 3.2 * k
		main.cam_pitch = clampf(main.cam_pitch + r.y * r.length() * 2.2 * k, -1.25 if main.player.flying else -0.3, 1.3)
