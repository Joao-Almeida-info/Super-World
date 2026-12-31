extends "res://scripts/enemy.gd"
# O amigo no meu mundo (ou o inimigo com quem ele está brigando). Quem manda neste corpo é o outro celular; aqui ele só acompanha.
var on                       # online.gd
var dono := ""
var visual := {}
var nome := ""
var cor_nome := Color.WHITE
var bicho := false           # é o inimigo do amigo, não o amigo
var remoto := true
var visto := 0.0
var fila: Array = []         # [hora em que chegou, lugar no planeta, altura, giro, corpo]
var atraso := 0.14           # olha um pouco para trás: entre dois avisos ele anda liso
var gesto_n := -1
var voando := false
var no_mapa := true
var placa: Label3D
var era := Vector3.INF
var chao := true
var preso_anim := ""
var aura_color := Color(1.0, 0.8, 0.12)


func _ready() -> void:
	reserva = true
	super()
	max_hp = 100.0
	hp = 100.0
	apply_look(visual)
	aura_color = Look.AURAS[int(visual.get("aura", 0)) % Look.AURAS.size()]
	collision_layer = 0
	collision_mask = 0
	placa = Label3D.new()
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placa.no_depth_test = true
	placa.fixed_size = true
	placa.pixel_size = 0.00115
	placa.font_size = 30
	placa.outline_size = 10
	placa.modulate = cor_nome
	placa.text = nome
	placa.render_priority = 5
	add_child(placa)
	visible = false
	add_to_group("remoto")


func troca(v: Dictionary, n: String) -> void:
	nome = n
	if v != visual:
		visual = v
		apply_look(visual)


func anim_set() -> Array:
	return []      # o amigo pode fazer qualquer movimento do jogo


func in_air() -> bool:
	return voando


func chega(e: Array, pos_anim: float, fl: int) -> void:
	var agora := Time.get_ticks_msec() * 0.001
	var q := Quaternion(on.num(e[5][0], -1, 1), on.num(e[5][1], -1, 1), on.num(e[5][2], -1, 1), on.num(e[5][3], -1, 1))
	q = q.normalized() if q.length() > 0.1 else Quaternion(Vector3.UP, PI)
	var at := Vector2(on.num(e[1], -1e6, 1e6), on.num(e[3], -1e6, 1e6))
	var alto: float = on.num(e[2], -500, 20000)
	if not fila.is_empty() and (at.distance_to(fila[-1][1]) > 60.0 or absf(alto - float(fila[-1][2])) > 60.0):
		fila.clear()      # sumiu daqui e apareceu lá: não atravessa o mapa andando
		era = Vector3.INF
	# parado muito tempo sem aviso: começa a andar de agora, não de quando parou
	elif not fila.is_empty() and agora - float(fila[-1][0]) > 0.4:
		var u: Array = fila[-1].duplicate()
		u[0] = agora - 0.12
		fila = [u]
	fila.append([agora, at, alto, on.num(e[4], -100, 100), q])
	if fila.size() > 12:
		fila.pop_front()
	voando = (fl & 1) != 0
	chao = (fl & 2) != 0
	no_mapa = int(on.num(e[0], 0, 99)) == main_().world.planet and (fl & 16) == 0 and ((fl & 32) != 0) == (main_().masmorra != null or main_().in_room)
	var fim: bool = (fl & 8) != 0
	if fim != dead and not (on.duelo == dono and not bicho):
		dead = fim
	set_aura((fl & 4) != 0, aura_color)
	var f := int(on.num(e[11], 0, 3))
	if f != form and not bicho:
		set_form(f, aura_color)
	# a animação dele, do ponto em que está
	var an := str(e[6]).left(40)
	if not anim.has_animation(an):
		an = "p/calm"
	var n := int(on.num(e[7], 0, 1000))
	var vel: float = on.num(e[8], 0.0, 6.0, 1.0)
	# a espada dele: quem conta é a primeira letra do golpe (ver estilos.gd)
	if an.begins_with("p/lam_") and an.substr(7) in ["i", "saca", "guarda", "1", "2", "3", "4", "c", "x", "idle", "carga", "segura", "solta"]:
		_ganha_espada()
		if prancha and prancha.letra != an.substr(6, 1):
			for id in Prancha.Estilos.LETRA:
				if Prancha.Estilos.LETRA[id] == an.substr(6, 1):
					prancha.veste(id)
	if n != gesto_n or anim.assigned_animation != an:
		var mesmo: bool = anim.assigned_animation == an
		gesto_n = n
		preso_anim = an
		var laco: bool = anim.get_animation(an).loop_mode != Animation.LOOP_NONE
		play(an, 1.0, mesmo and not laco, 0.10 if an.begins_with("p/") and not laco else 0.22)
		if not laco and pos_anim > 0.03:
			anim.seek(minf(pos_anim, anim.get_animation(an).length), true)
	anim.speed_scale = vel
	if not bicho:
		hp = on.num(e[10], 0, 1, 1) * max_hp
	visto = agora


func main_():
	return get_parent()


func _passo(delta: float) -> void:
	var main = get_parent()
	var ver: bool = no_mapa and not fila.is_empty() and not on.escondido()
	if visible != ver:
		visible = ver
		era = Vector3.INF
	if not ver:
		if on.duelo == dono and not bicho:
			on.larga()
		return
	if frozen(delta):
		update_aura(delta)
		return
	var h := Time.get_ticks_msec() * 0.001 - atraso
	while fila.size() > 2 and float(fila[1][0]) <= h:
		fila.pop_front()
	var a: Array = fila[0]
	var b: Array = fila[1] if fila.size() > 1 else a
	var k := 1.0
	if b != a:
		# passou do último aviso: segue um tiquinho no mesmo rumo em vez de travar
		k = clampf((h - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.01), 0.0, 1.0 + 0.12 / maxf(float(b[0]) - float(a[0]), 0.05))
	var at: Vector2 = (a[1] as Vector2).lerp(b[1], k)
	var p := Vector3(at.x - main.world.ox, lerpf(a[2], b[2], k), at.y - main.world.oz)
	if chao and main.masmorra == null and not main.in_room:
		# no chão, o pé dele pisa no meu chão
		var g: float = main.world.ground(p.x, p.z)
		if absf(g - p.y) < 1.2:
			p.y = lerpf(p.y, g, 0.8) if g > p.y - 0.4 else p.y
	if era == Vector3.INF:
		era = p
		global_position = p
	velocity = velocity.lerp(((p - era) / maxf(delta, 0.005)).limit_length(250.0), 0.5)
	era = p
	global_position = p
	rotation.y = lerp_angle(float(a[3]), float(b[3]), minf(k, 1.0))
	grounded = chao and not voando
	var s := model.scale
	model.basis = Basis((a[4] as Quaternion).slerp(b[4], clampf(k, 0.0, 1.0))) * Basis.from_scale(s)
	var d: float = main.camera.global_position.distance_to(p)
	placa.position = Vector3(0, 2.25 * s.y, 0)
	placa.visible = d > 3.0 and not main.talking
	placa.text = nome if d < 25.0 else "%s  %s" % [nome, on.hud.longe(d)]
	update_aura(delta)


# ---------- luta
func luta(sim: bool) -> void:
	dead = false
	boss = {"name": nome, "look": visual, "fraco": true} if sim else {}
	state = "chase"
	move = ""


func take_damage(amount: float, smash: bool, kind := "", blow := {}) -> void:
	var main = get_parent()
	if dead or not bicho and on.duelo != dono:
		return
	if blow.is_empty():
		blow = plain_blow(main.player.global_position, 1.3 if smash else 0.8)
	main.fx.impact(blow["at"], smash, blow["dir"])
	main.fx.sound("heavy" if smash else ("hit" if randf() < 0.5 else "hit2"), 1.0 if smash else 1.0 + 0.028 * minf(main.golpes_n, 12.0))
	knock(blow)
	main.fx.shake(0.3 if smash else 0.08)
	var stop := 0.14 if smash else 0.06
	freeze(stop, 0.05 if smash else 0.03, blow["dir"])
	if blow["n"] != "":
		main.player.freeze(stop)
	main.ajustes.buzz(42 if smash else 16)
	main.soco_fov(5.0 if smash else 1.4)
	if bicho:
		on.ajudei(dono, amount, smash, blow)
	else:
		on.acertei(dono, amount / maxf(main.player.dmg * main.player.power(), 0.1), smash, blow)


# o inimigo de quem recebe ajuda bateu neste amigo: quem sente é o celular dele
var pursuits := 0
func altitude() -> float:
	return maxf(0.0, global_position.y - get_parent().world.ground(global_position.x, global_position.z)) if get_parent().get("world") else 0.0


func take_hit(amount: float, from: Vector3, forte: bool, blow := {}) -> void:
	if bicho or on == null:
		return
	on.bateu_no_amigo(dono, amount, forte, blow)
	var m = main_()
	if m:
		m.fx.impact(blow.get("at", global_position + Vector3(0, 1.2, 0)), forte, from.direction_to(global_position))
		m.fx.sound("hit", 0.95, -5.0)


func launch(_v: Vector3, amount: float, blow := {}) -> void:
	take_damage(amount, true, "", blow)


func on_player_beam() -> void:
	pass


func read_strike(_when: float, _last: bool) -> void:
	pass


func responde_sumico(_n: int) -> void:
	pass


func tech(_n: int) -> bool:
	return false


func open_up() -> void:
	pass


func partido() -> bool:
	return false


func segura_partido() -> void:
	pass
