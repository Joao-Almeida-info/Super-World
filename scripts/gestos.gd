extends Control
# Gestos: o herói senta, dança, medita... e quem está por perto responde.
const C = preload("res://scripts/creator.gd")
const LIST := [["Acenar", "p/wave"], ["Dançar", "Dance_Loop"], ["Sentar", "p/senta"], ["Deitar", "p/deita"], ["Meditar", "p/medita"], ["Reverência", "p/reverencia"], ["Provocar", "p/provoca"], ["Vitória", "p/vitoria"], ["Cruzar os braços", "p/fold"], ["Rir", "p/ri"], ["Aquecer", "p/show"], ["Flexão", "p/flexao"]]
var main
var grid: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			visible = false)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for g in LIST:
		grid.add_child(C.btn(g[0], Vector2(188, 62), pick.bind(g[1])))
	grid.anchor_left = 0.5
	grid.anchor_right = 0.5
	grid.anchor_top = 0.5
	grid.anchor_bottom = 0.5
	grid.grow_horizontal = GROW_DIRECTION_BOTH
	grid.grow_vertical = GROW_DIRECTION_BOTH


func open_it() -> void:
	var p = main.player
	# no ar o mesmo botão vira queda livre; de novo, troca o jeito de cair
	if not is_instance_valid(main.enemy) and not main.espaco.on and (p.falling or p.flying and p.altitude() > 18.0):
		p.queda_livre()
		return
	if not p.grounded or p.flying or p.busy() or is_instance_valid(main.enemy) or p.gym != "":
		main._msg("Só com os pés no chão e sem briga", 1.5)
		return
	main._free_touch()
	visible = true


func pick(a: String) -> void:
	visible = false
	main.player.gesture(a)
	if a == "Dance_Loop":
		var v: Dictionary = main.places.inside(main.player.global_position, 34.0)
		if v.get("kind", "") == "vila":
			var k: String = "d" + str(v["id"])
			if not main.progress.n.has(k):
				main.progress.n[k] = 1
				main.aventura.add("danca")
	for pl in main.places.live.values():
		for u in pl.get_meta("use"):
			if u.has("npc") and u["npc"].global_position.distance_to(main.player.global_position) < 13.0:
				u["npc"].answer(a)
