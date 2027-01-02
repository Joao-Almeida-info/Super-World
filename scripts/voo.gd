extends Node
# O vento: mergulhar ganha velocidade, passar rente às coisas junta pontos, e só vale quando você sai inteiro.
var main
var rush := 0.0          # 0..1: quanto o vento empurra além do turbo
var pts := 0.0
var mult := 1
var near_t := 0.0        # tempo seguido raspando
var away_t := 0.0
var close := 0.0         # 0..1 agora
var last_sp := 0.0
var label: Label
var tick_t := 0.0
var ray_i := 0
var ray_d := [99.0, 99.0, 99.0, 99.0, 99.0]
var ringed := {}
var show_t := 0.0


func _ready() -> void:
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.16))
	label.anchor_left = 0.5
	label.anchor_right = 0.5
	label.offset_left = -240
	label.offset_right = 240
	label.offset_top = 232      # abaixo dos avisos do jogo: os dois se escreviam um em cima do outro
	label.pivot_offset = Vector2(240, 40)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false


func reset() -> void:
	pts = 0.0
	mult = 1
	near_t = 0.0
	away_t = 0.0
	close = 0.0
	label.visible = false


# voo sossegado: solta os botões e a tela some, a música baixa e fica só o vento
var still := 0.0
var fade := 0.0
var gust := 0.0

func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and e.position.x > get_viewport().get_visible_rect().size.x * 0.42:
		still = 0.0


func _feel(delta: float) -> void:
	var p = main.player
	var sp: float = p.velocity.length()
	var out: bool = main.started and not main.espaco.on and not main.in_room and main.mode == "jogo" and main.corte.kind == "" and main.epilogo.kind == ""
	# vento pela velocidade; no chão, só uma brisa
	var want := 0.0
	if out:
		want = clampf(sp / 150.0, 0.0, 1.0) if p.flying or p.falling else 0.0
		want = maxf(want, 0.10 + 0.10 * clampf(p.altitude() / 60.0, 0.0, 1.0))
	gust = lerpf(gust, want, 1.0 - exp(-2.2 * delta))
	var a: AudioStreamPlayer = main.fx.loops["vento"]
	main.fx.loop_sound("vento", gust > 0.02)
	a.volume_db = lerpf(-34.0, -7.0, sqrt(gust))
	a.pitch_scale = lerpf(0.70, 1.55, gust)
	# folha e capim, perto do chão
	var leaf: bool = out and main.world.planet in [0, 3] and p.altitude() < 22.0 and not main.talking
	main.fx.loop_sound("folhas", leaf)
	main.fx.loops["folhas"].volume_db = lerpf(-20.0, -34.0, clampf(p.altitude() / 22.0, 0.0, 1.0)) + 5.0 * clampf(sp / 60.0, 0.0, 1.0)
	var calm: bool = out and p.flying and sp > 12.0 and pts < 12.0 and not main.talking and not is_instance_valid(main.enemy) and main.msg_timer <= 0.0
	still = still + delta if calm else 0.0
	fade = move_toward(fade, 1.0 if still > 6.0 else 0.0, delta * (0.5 if still > 6.0 else 4.0))
	main.hud.modulate.a = (1.0 - fade) * (0.0 if main.player.formas.plano >= 0 else 1.0)
	for m in main.ajustes.players:
		if is_instance_valid(m) and fade > 0.0:
			m.volume_db = lerpf(-5.0, -19.0, fade)


# riscos de pincel correndo da borda para dentro, e as copas deitando quando ele passa rente
var tela: ColorRect
var risco := 0.0
var varre := 0.0
func _vento_tela(delta: float) -> void:
	var p = main.player
	var sp: float = p.velocity.length()
	var livre: bool = main.started and p.flying and not main.talking and not main.espaco.on and main.corte.kind == "" and main.epilogo.kind == "" and main.dentro == null and not main.foto.on
	var want := (smoothstep(52.0, 170.0, sp) * 0.75 + 0.35 * rush + 0.30 * close) if livre and sp > 45.0 else 0.0
	risco = lerpf(risco, minf(want, 1.0), 1.0 - exp(-3.5 * delta))
	if tela == null:
		if risco < 0.03:
			return
		tela = ColorRect.new()
		tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tela.material = ShaderMaterial.new()
		tela.material.shader = load("res://shaders/vento_tela.gdshader")
		main.lens.get_parent().add_child(tela)
		tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.visible = risco > 0.03
	if tela.visible:
		var c: Camera3D = main.camera
		var alvo: Vector3 = c.global_position + p.velocity.normalized() * 100.0
		var f := Vector2(0.5, 0.5)
		if not c.is_position_behind(alvo):
			f = (c.unproject_position(alvo) / tela.size).clamp(Vector2(0.15, 0.15), Vector2(0.85, 0.85))
		var m: ShaderMaterial = tela.material
		m.set_shader_parameter("foco", f)
		m.set_shader_parameter("k", risco)
		m.set_shader_parameter("tempo", fmod(Time.get_ticks_msec() * 0.001, 600.0))
		m.set_shader_parameter("aspect", tela.size.x / maxf(tela.size.y, 1.0))
		m.set_shader_parameter("noite", main.world.night)
	varre -= delta
	if livre and sp > 55.0 and p.altitude() < 26.0 and varre <= 0.0:
		varre = 0.45
		main.world.tranco(p.global_position + p.velocity * 0.12 - Vector3(0, minf(p.altitude(), 6.0), 0), 0.22 + 0.5 * clampf(sp / 160.0, 0.0, 1.0), 13.0)


func tick(delta: float) -> void:
	_feel(delta)
	_vento_tela(delta)
	if label.get_parent() == null:
		main.hud.add_child(label)
	var p = main.player
	var sp: float = p.velocity.length()
	var on: bool = p.flying and main.started and not main.talking and not main.espaco.on and not is_instance_valid(main.enemy) and not main.in_room and main.corte.kind == ""
	if not on:
		if pts > 0.0 and main.started and not main.talking:
			_bank()
		rush = maxf(0.0, rush - delta)
		last_sp = 0.0
		show_t = maxf(0.0, show_t - delta)
		label.visible = show_t > 0.0
		return
	# mergulho acelera, subida cobra
	var fall: float = -p.velocity.y / maxf(sp, 1.0)
	if sp > 30.0 and fall > 0.25:
		rush = minf(1.0, rush + delta * (fall - 0.15) * 0.85)
	else:
		rush = maxf(0.0, rush - delta * (0.10 + maxf(0.0, -fall) * 0.55 + (0.5 if p.turbo < 0.4 else 0.0)))
	# bateu de verdade: perde o que não guardou
	if last_sp > 55.0 and sp < last_sp * 0.45 and pts > 0.0 and main.joy_vec.length() > 0.3:
		_lose()
	last_sp = sp
	_probe(p, sp)
	var d: float = minf(p.altitude(), ray_d.min())
	close = clampf(1.0 - (d - 2.0) / 9.0, 0.0, 1.0) if sp > 38.0 else 0.0
	if close > 0.0:
		away_t = 0.0
		near_t += delta
		pts += close * sp * delta * 0.55 * mult
		rush = minf(1.0, rush + delta * close * 0.16)
		var m := clampi(1 + int(near_t / 1.6), 1, 12)
		if m > mult:
			mult = m
			_pop()
			main.fx.sound("dodge", 0.9 + 0.09 * mult, -9.0)
			main.ajustes.buzz(18)
			if mult in [4, 8, 12]:
				main.fx.ring_facing(p.global_position + Vector3(0, 1, 0), p.velocity.normalized(), Color(0.6, 0.95, 1.0, 0.8), 4.0 + mult * 0.4)
		if mult > 3 and Engine.get_process_frames() % 3 == 0:
			main.fx.streak(p.global_position, p.velocity)
	elif pts > 0.0:
		away_t += delta
		if away_t > 2.4:
			_bank()
	_rings(p)
	if pts >= 12.0:
		show_t = 0.0
		label.visible = true
		label.text = "%d\n%s" % [int(pts), "x%d" % mult if away_t < 0.4 else "x%d  solta..." % mult]
		label.modulate = Color(1, 1, 1, 1).lerp(Color(1.0, 0.85, 0.30), clampf(mult / 8.0, 0.0, 1.0)).lerp(Color(1.0, 0.45, 0.25), clampf((mult - 8) / 4.0, 0.0, 1.0))
		label.scale = label.scale.lerp(Vector2.ONE, 1.0 - exp(-9.0 * delta))
	elif show_t > 0.0:
		show_t -= delta
		label.visible = show_t > 0.0
	else:
		label.visible = false


# sente o que passa dos lados, em cima e na frente: um raio por quadro
func _probe(p, _sp: float) -> void:
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var f: Vector3 = p.velocity.normalized()
	var r := f.cross(Vector3.UP).normalized() if absf(f.y) < 0.98 else Vector3.RIGHT
	var u := r.cross(f)
	var dir: Vector3 = [r, -r, u, (r + f).normalized(), (f - r).normalized()][ray_i]
	var from: Vector3 = p.global_position + Vector3(0, 1, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 11.0)
	q.exclude = [p.get_rid()]
	var hit := space.intersect_ray(q)
	ray_d[ray_i] = from.distance_to(hit["position"]) if not hit.is_empty() else 99.0
	ray_i = (ray_i + 1) % 5


# passar por dentro das Argolas do Gigante
func _rings(p) -> void:
	for n in main.places.live.values():
		if not n.has_meta("arcos"):
			continue
		var a: Array = n.get_meta("arcos")
		var q: Vector3 = Basis(Vector3.UP, -float(a[0])) * (p.global_position + Vector3(0, 1, 0) - n.global_position)
		for i in 4:
			var key := "%s:%d" % [n.get_meta("data")["id"], i]
			var z: float = q.z - (i - 1.5) * float(a[1])
			var inside: bool = absf(z) < 5.0 and Vector2(q.x, q.y - 16.0).length() < 20.0 - i * 2.2
			if inside and not ringed.has(key):
				ringed[key] = true
				rush = 1.0
				pts += 60.0 * (mult + 1)
				near_t += 1.6
				away_t = 0.0
				_pop()
				main.fx.sound("sonic", 1.1 + 0.12 * i, -4.0)
				main.fx.ring_facing(p.global_position + Vector3(0, 1, 0), p.velocity.normalized(), Color(0.5, 1.0, 1.0, 0.9), 8.0)
				main.ajustes.buzz(45)
			elif absf(z) > 30.0:
				ringed.erase(key)


func _pop() -> void:
	label.scale = Vector2.ONE * 1.45


func _bank() -> void:
	var v := int(pts)
	reset()
	if v < 40:
		return
	var rec: bool = main.aventura.best("vento", v)
	main.aventura.add("vento_dia", v)
	main._gain(clampi(v / 22, 2, 160 + 40 * main.world.planet))
	main.player.stamina = main.player.max_stamina
	label.text = ("RECORDE DE RASANTE!\n%d" if rec and v > 150 else "Rasante guardado\n%d") % v
	label.modulate = Color(0.55, 1.0, 0.75) if not rec else Color(1.0, 0.88, 0.35)
	label.scale = Vector2.ONE * 1.25
	label.visible = true
	show_t = 1.8
	main.fx.sound("quest" if rec and v > 150 else "moeda", 1.1, -6.0)


func _lose() -> void:
	var v := int(pts)
	reset()
	rush = 0.0
	main.fx.shake(0.6)
	main.fx.sound("heavy", 0.8, -4.0)
	if v < 60:
		return
	label.text = "PERDEU %d\n%s" % [v, ["Aquilo era uma parede.", "Tava indo tão bem.", "O chão ganhou.", "Ninguém viu. Eu acho."][randi() % 4]]
	label.modulate = Color(1.0, 0.5, 0.45)
	label.visible = true
	show_t = 2.2
