extends RefCounted
# ÁGUA PARADA QUE SENTE: quem anda no lago ou no arrozal abre onda, quem cai espirra, energia rasante faz anel, e chuva pinga.
const MAX := 8
var main
var toques: Array = []       # [posição, idade, força]
var laminas: Array = []
var passo_t := 0.0
var dentro := false
var cata := 0.0
var estava := false


func _init(m) -> void:
	main = m


func toca(p: Vector3, forca: float) -> void:
	toques.push_front([p, 0.0, forca])
	if toques.size() > MAX:
		toques.pop_back()


# a água que está debaixo deste ponto, ou null
func _em(p: Vector3) -> float:
	for l in laminas:
		if not is_instance_valid(l) or not l.is_visible_in_tree():
			continue
		var q: Vector3 = l.to_local(p)
		var b: AABB = l.mesh.get_aabb()
		if absf(q.x - b.get_center().x) < b.size.x * 0.5 and absf(q.z - b.get_center().z) < b.size.z * 0.5:
			var y: float = l.global_position.y + b.get_center().y
			if main.world.ground(p.x, p.z) < y - 0.02:
				return y
	return NAN


func tick(delta: float) -> void:
	cata -= delta
	if cata <= 0.0:
		cata = 0.8
		laminas = main.get_tree().get_nodes_in_group("lamina").filter(func(l): return l.is_visible_in_tree() and l.global_position.distance_to(main.player.global_position) < 90.0 + l.mesh.get_aabb().size.length() * 0.5)
	for t in toques:
		t[1] += delta
	while not toques.is_empty() and toques[-1][1] > 3.6:
		toques.pop_back()
	if laminas.is_empty():
		if estava:
			estava = false
			toques.clear()
		return
	estava = true
	for quem in [main.player, main.enemy]:
		if quem == null or not is_instance_valid(quem):
			continue
		var p: Vector3 = quem.global_position
		var y := _em(p)
		var toca_agua: bool = not is_nan(y) and p.y < y + 0.06 and p.y > y - 2.2
		if quem == main.player:
			var v := Vector3(quem.velocity.x, 0, quem.velocity.z).length()
			if toca_agua and not dentro:
				var queda := clampf(-quem.velocity.y / 9.0, 0.0, 2.2)
				toca(Vector3(p.x, y, p.z), 0.7 + queda)
				if queda > 0.25 or v > 8.0:
					main.fx.dust(Vector3(p.x, y + 0.1, p.z), int(4 + queda * 5), 0.9 + queda * 0.6, Color(0.92, 0.97, 1.0, 0.75))
					main.fx.sound("agua", 1.1, -7.0 + queda * 4.0)
			dentro = toca_agua
			if not is_nan(y) and not toca_agua and quem.flying and p.y - y < 2.2 and v > 12.0:
				toca_agua = true      # voo raso: o vento risca a água
			passo_t -= delta * (0.35 + minf(v, 14.0) * 0.32)
			if toca_agua and passo_t <= 0.0:
				passo_t = 1.0
				toca(Vector3(p.x, y, p.z), 0.28 + minf(v * 0.07, 0.8))
		elif toca_agua and Engine.get_process_frames() % 26 == 0:
			toca(Vector3(p.x, y, p.z), 0.55)
	for b in main.get_tree().get_nodes_in_group("blast"):
		if not b.has_meta("anel"):
			var yb := _em(b.global_position)
			if not is_nan(yb) and b.global_position.y - yb < 1.1:
				b.set_meta("anel", true)
				toca(Vector3(b.global_position.x, yb, b.global_position.z), 1.5)
	var a: Array = []
	for i in MAX:
		a.append(Vector4(toques[i][0].x, toques[i][0].z, toques[i][1], toques[i][2]) if i < toques.size() else Vector4.ZERO)
	for l in laminas:
		if is_instance_valid(l):
			main.espelha(l.material_override)
			l.material_override.set_shader_parameter("toques", a)
			l.material_override.set_shader_parameter("toques_n", toques.size())
			l.material_override.set_shader_parameter("chuva", chuva)


var chuva := 0.0
# fundo o bastante para boiar?
func nada(p: Vector3) -> bool:
	var y: float = main.world.lago_y(p.x, p.z)
	return not is_nan(y) and main.world._terrain(p.x, p.z) < y - 1.5 and p.y < y - 0.75
