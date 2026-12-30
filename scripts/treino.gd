extends Control
const Tema = preload("res://scripts/tema.gd")
# Câmara de gravidade: três tarefas seguidas, com o corpo pesando mais.
# Cada capítulo libera um peso maior; o primeiro treino em cada peso vale muito mais.
const G := [10, 20, 50, 100, 300]
const TASKS := {
	"socos": ["Dê %d golpes", 18, 28.0], "pulos": ["Pule %d vezes", 8, 26.0], "esquivas": ["Esquive %d vezes", 7, 26.0],
	"ki": ["Segure o Ki por %d segundos", 6, 20.0], "rajadas": ["Solte %d rajadas", 8, 24.0],
	"flexao": ["Flexões: toque em ATACAR quando o anel fechar (%d)", 10, 40.0], "agacha": ["Agachamentos: toque em ATACAR quando o anel fechar (%d)", 10, 40.0],
}
const PLAN := [["flexao", "socos", "pulos"], ["flexao", "agacha", "socos"], ["agacha", "esquivas", "ki"], ["flexao", "rajadas", "pulos"], ["agacha", "ki", "flexao"]]
var main
var on := false
var tier := 0
var list: Array = []
var i := 0
var n := 0
var left := 0.0
var held := 0.0
var beat := 0.0        # 0 a 1: volta do anel
var hit_beat := false
var good := 0
var note := ""
var note_t := 0.0
var rep := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func rhythm() -> bool:
	return on and i < list.size() and list[i] in ["flexao", "agacha"]


func offer() -> void:
	var opt: Array = []
	var top := clampi(main.progress.chapter, 0, 4)
	if main.progress.ended != "":
		top = 4
	for k in top + 1:
		opt.append("%dx   +%d de experiência%s" % [G[k], reward(k), "" if main.progress.gym.has(str(k)) else "  (primeira vez!)"])
	opt.append("Treino livre, lá fora")
	opt.append("Hoje não")
	main.talking = true
	main._free_touch()
	var r: int = await main.talk.ask("Câmara de gravidade", "Quanto peso hoje? São três tarefas. Dá para parar no meio.", opt)
	main.talking = false
	if r <= top:
		start(r)
	elif r == top + 1:
		var c: Vector3 = main.room.global_position
		var sai: Vector3 = c + Vector3(0, 0, 11)
		main.player.global_position = Vector3(sai.x, main.world.ground(sai.x, sai.z), sai.z)
		main.livre.comeca()


func reward(k: int) -> int:
	return int((160 + 190 * k) * (1.0 if main.progress.gym.has(str(k)) else 3.0))


func start(k: int) -> void:
	tier = k
	list = PLAN[k]
	i = 0
	good = 0
	on = true
	main.player.gravity_mult = 1.25 + 0.28 * k
	main.fx.sound("desliga", 0.6, 2.0)
	main.fx.sound("boom", 0.6, 0.0)
	main.fx.shake(0.6)
	_task()


func _task() -> void:
	n = 0
	held = 0.0
	beat = 0.0
	hit_beat = false
	left = TASKS[list[i]][2]
	main.fx.sound("quest", 1.2, -6.0)
	main.player.gym = list[i] if rhythm() else ""


func stop(done: bool) -> void:
	on = false
	main.player.gym = ""
	main.player.gravity_mult = 1.0
	if done:
		var xp := reward(tier)
		main.progress.gym[str(tier)] = int(main.progress.gym.get(str(tier), 0)) + 1
		main._msg("TREINO COMPLETO   +%d de experiência" % xp, 3.0)
		main._gain(xp)
		main.fx.sound("rest")
	else:
		main._msg("Treino cancelado", 1.6)
	queue_redraw()


# o jogador fez alguma coisa
func did(what: String) -> void:
	if not on:
		return
	if rhythm():
		if what == "atk" and not hit_beat:
			var off := absf(beat - 0.78)
			hit_beat = true
			if off < 0.13:
				n += 1
				good += 1
				_say("PERFEITO" if off < 0.055 else "BOM")
				main.fx.sound("hit", 0.7, -4.0)
				main.ajustes.buzz(25)
			else:
				_say("CEDO" if beat < 0.78 else "TARDE")
				main.fx.sound("dodge", 0.7, -8.0)
	elif {"socos": "hit", "pulos": "jump", "esquivas": "dodge", "rajadas": "blast"}.get(list[i], "") == what:
		n += 1
	_check()


func _say(t: String) -> void:
	note = t
	note_t = 0.5


func _check() -> void:
	if n < int(TASKS[list[i]][1]):
		return
	i += 1
	main.fx.ring(main.player.global_position + Vector3(0, 0.3, 0), Color(0.6, 1.0, 0.7), 5.0, 0.5)
	if i >= list.size():
		stop(true)
	else:
		_task()


func tick(delta: float) -> void:
	note_t = maxf(0.0, note_t - delta)
	if not on:
		return
	# o peso não deixa sair do lugar: o corpo fica dentro da câmara
	var c: Vector3 = main.room.global_position
	var off: Vector3 = main.player.global_position - c
	off.y = 0.0
	if off.length() > 3.7:
		var q: Vector3 = c + off.normalized() * 3.7
		main.player.global_position.x = q.x
		main.player.global_position.z = q.z
	left -= delta
	if rhythm():
		beat += delta / (1.35 - 0.07 * tier)
		if beat >= 1.0:
			beat -= 1.0
			hit_beat = false
	elif list[i] == "ki":
		if main.btn["ki"]:
			held += delta
			n = int(held)
			main.player.ki = maxf(main.player.ki, 20.0)
		_check()
	if on and left <= 0.0:
		main._msg("O tempo acabou. De novo!", 1.6)
		_task()
	queue_redraw()


func _draw() -> void:
	if not on or i >= list.size():
		return
	var f := get_theme_default_font()
	var t: Array = TASKS[list[i]]
	var c := Vector2(size.x * 0.5, 118)
	var s: String = t[0] % t[1]
	var w := maxf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, 430.0)
	var w0 := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_rect(Rect2(c.x - w * 0.5 - 22, c.y - 36, w + 44, 92), Color(0.05, 0.07, 0.14, 0.82))
	draw_rect(Rect2(c.x - w * 0.5 - 22, c.y - 36, w + 44, 4), Color(1.0, 0.6, 0.2))
	draw_string(f, Vector2(c.x - w0 * 0.5, c.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
	var s2 := "%dx    tarefa %d de 3    %d / %d    %d s" % [G[tier], i + 1, n, t[1], ceili(left)]
	var w2 := f.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(f, Vector2(c.x - w2 * 0.5, c.y + 32), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.0, 0.86, 0.45))
	draw_rect(Rect2(c.x - w * 0.5 - 22, c.y + 50, (w + 44) * clampf(float(n) / t[1], 0.0, 1.0), 6), Color(0.45, 0.95, 0.6))
	if rhythm():
		# o anel fecha em cima do círculo do botão de atacar
		var b: Control = main.buttons["atk"]
		var p: Vector2 = b.position + b.size * 0.5
		var r0: float = b.size.x * 0.5
		var k := beat / 0.78
		var r: float = r0 * maxf(0.3, lerpf(2.5, 1.0, k))
		draw_arc(p, r0 + 3, 0, TAU, 48, Color(1, 1, 1, 0.5), 5.0, true)
		draw_arc(p, r, 0, TAU, 48, Color(0.5, 1.0, 0.65) if absf(beat - 0.78) < 0.13 else Tema.OURO, 8.0, true)
	if note_t > 0.0:
		var w3 := f.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var q := Vector2(size.x * 0.5 - w3 * 0.5, size.y * 0.42 - (0.5 - note_t) * 40.0)
		draw_string_outline(f, q, note, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 10, Color(0.03, 0.04, 0.1))
		draw_string(f, q, note, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.55, 1.0, 0.65) if note in ["PERFEITO", "BOM"] else Color(1.0, 0.6, 0.4))
