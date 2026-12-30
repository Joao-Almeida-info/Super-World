extends RefCounted
# A RAIVA. Não tem botão nem barra: ela vem. Vem quando a vida fica por um fio, quando ele só apanha sem conseguir devolver,
# ou quando uma pancada grande demais passa pela guarda. Dura pouco, e gasta tudo numa sequência só.
const Poses = preload("res://scripts/poses.gd")
const COR := Color(0.42, 0.015, 0.03)
const DURA := 11.0
const SOCO := 0.083            # doze socos por segundo
const SOCOS := 28
var p
var resta := 0.0              # quanto da raiva ainda tem
var espera := 0.0             # não vem duas vezes seguidas
var apanhou := 0              # pancadas sem devolver nenhuma
var fundo := false            # a vida já ficou por um fio nesta luta
var com = null                # em quem foi
var nasce := 9.0              # relógio do estouro
var fase := 0
var t := 0.0
var n := 0
var foi := false
var cam: Camera3D
var cam_t := 0.0
var tela: ColorRect
var tela_l: CanvasLayer
var tela_t := 0.0
var cor_era := Color.WHITE


func _init(quem) -> void:
	p = quem


func on() -> bool:
	return resta > 0.0


# cada pancada levada passa por aqui
func leva(tirou: float) -> void:
	var main = p.get_parent()
	var foe = main.enemy
	if main.dentro != null or on() or espera > 0.0 or p.dead or not is_instance_valid(foe) or foe.dead or main.clash:
		return
	if com != foe:
		com = foe
		apanhou = 0
		fundo = false
	apanhou += 1
	var vem := false
	if not fundo and p.hp > 0.0 and p.hp < p.max_hp * 0.33:
		fundo = true
		vem = true
	elif apanhou >= 6:
		vem = randf() < 0.55
	elif tirou >= p.max_hp * 0.20:
		vem = randf() < 0.30
	if vem and p.hp > 0.0:
		estoura()


func acertou() -> void:
	apanhou = 0


func estoura() -> void:
	var main = p.get_parent()
	resta = DURA
	espera = 75.0
	apanhou = 0
	nasce = 0.0
	foi = false
	cor_era = p.aura_color
	p.action = ""
	p.show_body(true)
	p.start_action("ferve", 0.62)
	p.play("p/charge_out", 1.0, true, 0.05)
	p.invul = 1.2
	_olho(true)
	pb(0.10)
	main.fx.slowmo(0.22, 0.30)
	main.fx.sound("coracao", 0.8, 3.0)
	main.fx.sound("an_pavor", 0.8, -4.0)
	main.ajustes.buzz(90)


# pupila de ponta de agulha, olho sem brilho
func _olho(sim: bool) -> void:
	p.agulha = 0.42 if sim else 1.0


func pb(quanto: float, vermelho := false) -> void:
	if tela == null:
		tela_l = CanvasLayer.new()
		tela_l.layer = -1
		p.get_parent().add_child(tela_l)
		tela = ColorRect.new()
		tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tela.material = ShaderMaterial.new()
		tela.material.shader = load("res://shaders/pretobranco.gdshader")
		tela_l.add_child(tela)
	tela.material.set_shader_parameter("tinta", Color(0.35, 0.0, 0.0) if vermelho else Color.BLACK)
	tela.material.set_shader_parameter("troca", 0.0)
	tela_l.visible = true
	tela_t = quanto


# corte seco de câmera, só nas pancadas grandes
func corta(de: Vector3, para: Vector3, lente: float, tempo: float) -> void:
	var main = p.get_parent()
	if cam == null:
		cam = Camera3D.new()
		cam.near = 0.08
		main.add_child(cam)
	var chao: float = main.world.ground(de.x, de.z) + 0.35
	de.y = maxf(de.y, chao)
	# parede no caminho: sem corte
	var q := PhysicsRayQueryParameters3D.create(para, de, 1)
	if not p.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		return
	cam.far = main.camera.far
	cam.fov = lente
	cam.global_position = de
	cam.look_at(para)
	cam.make_current()
	cam_t = tempo


func passo(delta: float) -> void:
	var main = p.get_parent()
	espera -= delta
	if tela_t > 0.0:
		var real := delta / maxf(Engine.time_scale, 0.05)
		tela_t -= real
		tela.material.set_shader_parameter("troca", 1.0 if tela_t < 0.045 else 0.0)
		if tela_t <= 0.0:
			tela_l.visible = false
	if cam_t > 0.0:
		cam_t -= delta / maxf(Engine.time_scale, 0.05)
		if cam_t <= 0.0:
			main.camera.make_current()
	if not on():
		return
	nasce += delta
	if nasce > 0.16 and not foi:
		foi = true
		main.fx.voice("voz_impeto", p.tone * 0.86, 4.0)
		main.fx.sound("boom", 0.75, 2.0)
		main.fx.shake(0.9)
		if p.grounded:
			main.fx.smash_ground(p.global_position, 2.0)
			main.fx.debris(p.global_position, 8, 6.0, 1.6)
		main.fx.ring(p.global_position + Vector3(0, 0.3, 0), Color(0.8, 0.08, 0.08, 0.9), 9.0, 0.5)
		if is_instance_valid(com) and com.global_position.distance_to(p.global_position) < 6.0:
			var fora: Vector3 = com.global_position - p.global_position
			fora.y = 0.0
			com.slide = fora.normalized() * 7.0
	if p.action != "furia":
		resta -= delta
	if resta <= 0.0 or p.dead or not is_instance_valid(main.enemy) or main.enemy.dead and p.action != "furia":
		acaba()


func acaba() -> void:
	resta = 0.0
	_olho(false)


# atacou com raiva e tem alguém ao alcance: não é um golpe, é tudo
func tenta() -> bool:
	if not on() or nasce < 0.5 or p.busy() and p.action != "ferve":
		return false
	var e = p._target(9.0)
	if e == null or e.dead:
		return false
	com = e
	fase = 0
	t = 0.0
	n = 0
	p.start_action("furia", 9.0)
	p.play("p/flurry", 2.7, true, 0.05)
	p.get_parent().fx.voice("voz_golpe3", p.tone * 0.9, 2.0)
	return true


func _punho(sd := "r") -> Vector3:
	return p.skeleton.global_transform * p.skeleton.get_bone_global_pose(p.skeleton.find_bone("hand_" + sd)).origin


func acao(delta: float) -> void:
	var main = p.get_parent()
	var e = com
	p.invul = maxf(p.invul, 0.3)
	if not is_instance_valid(e) or e.dead and fase < 3:
		_fim()
		return
	t += delta
	var fr: Vector3 = -p.global_transform.basis.z
	var chefe: bool = not e.boss.is_empty()
	if fase < 3:
		p.face(e.global_position - p.global_position)
	match fase:
		0:      # a chuva de socos
			var gap: float = p.global_position.distance_to(e.global_position)
			p.velocity = fr * clampf((gap - 0.95) * 12.0, -2.0, 22.0)
			if p.flying:
				p.velocity.y = (e.global_position.y - p.global_position.y) * 6.0
			p.anim.speed_scale = 2.7
			if gap > 2.6:
				t = minf(t, 0.05)
				if n == 0 and p.t > 1.6:
					_fim()
				return
			_prende(e)
			if n < int(t / SOCO) and n < SOCOS:
				n += 1
				var sd := 1.0 if n % 2 == 0 else -1.0
				for i in 2:      # cada soco deixa outros braços no ar
					main.fx.braco(p.global_transform * Vector3(randf_range(0.05, 0.34) * (sd if i == 0 else -sd), 1.25 + randf_range(-0.34, 0.34), -0.30), (fr + p.global_transform.basis.x * randf_range(-0.22, 0.22) + Vector3(0, randf_range(-0.2, 0.2), 0)).normalized(), p.an.pele_r.get_shader_parameter("skin") if p.an and p.an.pele_r else Color(0.9, 0.7, 0.55))
				var b: Dictionary = p.blow_on(e, "jab" if sd > 0.0 else "cross", 0.5)
				e.freeze(0.11, 0.045, b["dir"])      # ele treme o tempo todo
				main.fx.sound("hit" if n % 2 == 0 else "hit2", 0.9 + 0.016 * n, -3.0)
				if n % 3 == 0:
					main.golpe_conta(false, false)
					_fere(e, p.dmg * 1.15 * p.power(), b)
					main.fx.shake(0.12)
				else:
					main.golpe_conta(false, false)
			if n >= SOCOS:
				_muda(1)
				p.play("p/body", 0.75, true, 0.06)
		1:      # o soco no estômago
			p.velocity = Vector3.ZERO
			_prende(e)
			if t >= Poses.times["body"][1] / 0.75 and not p.did_hit:
				p.did_hit = true
				var b: Dictionary = p.blow_on(e, "body", 1.8)
				pb(0.09)
				_fere(e, p.dmg * 2.6 * p.power(), b)
				if e.dead:
					_muda(3)
					return
				e.play("p/dobrado", 1.0, true, 0.03)
				e.freeze(0.10, 0.07, b["dir"])
				p.anim.speed_scale = 0.0
				main.fx.sound("heavy", 0.7, 4.0)
				main.fx.sound("an_impacto", 0.8, 0.0)
				main.fx.ring_facing(b["at"], fr, Color(1, 1, 1, 0.9), 3.2)
				main.fx.shake(0.7)
				main.ajustes.buzz(80)
				main.fx.slowmo(0.16, 0.42)
				var la: Vector3 = p.global_transform.basis.x
				corta(p.global_position + fr * 0.5 + la * 2.1 + Vector3(0, 0.95, 0), p.global_position + fr * 0.55 + Vector3(0, 1.10, 0), 42.0, 0.62)
			if p.did_hit and t > Poses.times["body"][1] / 0.75 + 0.16:
				if chefe:
					_muda(3)
				else:
					_muda(2)
					p.play("p/suspende", 1.0, true, 0.10)
					if p.grounded:
						main.fx.smash_ground(p.global_position, 1.5)
		2:      # levanta no punho
			p.velocity = Vector3.ZERO
			e.velocity = Vector3.ZERO
			e._set_state("stagger")
			e.grounded = false
			if e.anim.assigned_animation != "p/dobrado":
				e.play("p/dobrado", 1.0, true, 0.05)
			var alvo: Vector3 = _punho() - Vector3(0, 0.98 * e.model.scale.y, 0) + fr * 0.10
			e.global_position = e.global_position.lerp(alvo, 1.0 - exp(-30.0 * delta))
			e.freeze(0.05, 0.02, Vector3.UP)
			if t > 0.95:
				_muda(3)
		3:      # e joga fora
			p.velocity = Vector3.ZERO
			if not p.did_hit and p.anim.assigned_animation != "p/palm":
				p.play("p/palm", 1.3, true, 0.08)
			if not p.did_hit and t >= Poses.times["palm"][1] / 1.3:
				p.did_hit = true
				pb(0.08, true)
				var b: Dictionary = p.blow_on(e, "palm", 1.8)
				main.golpe_conta(true, true)
				if p.grounded:
					main.fx.smash_ground(p.global_position, 2.6)
					main.fx.debris(p.global_position, 10, 7.0, 2.0)
				main.fx.explosion(b["at"], Color(0.9, 0.12, 0.08), 1.3)
				main.fx.shake(1.0)
				main.ajustes.buzz(120)
				e.launch(fr * 27.0 + Vector3(0, 7.0, 0), p.dmg * 4.6 * p.power(), b)
				main.fx.slowmo(0.25, 0.30)
				corta(p.global_position - fr * 2.4 + p.global_transform.basis.x * 1.1 + Vector3(0, 0.55, 0), p.global_position + fr * 3.0 + Vector3(0, 1.5, 0), 62.0, 0.75)
			if p.did_hit and t > Poses.times["palm"][1] / 1.3 + 0.55:
				_fim()


# ninguém cai no meio da sequência: quem derruba é o último golpe
func _fere(e, quanto: float, b: Dictionary) -> void:
	if e.boss.is_empty():
		e.poise = 0.0
	e.take_damage(clampf(quanto, 0.0, maxf(e.hp - 1.0, 0.0)), false, "", b)


func _prende(e) -> void:
	e.velocity = Vector3.ZERO
	e.slide = Vector3.ZERO
	if e.boss.is_empty():
		if e.state != "stagger":
			e._set_state("stagger")
		e.t = 0.0
	e.global_position = e.global_position.lerp(p.global_position - p.global_transform.basis.z * 0.98, 0.25)
	if not p.flying:
		e.global_position.y = maxf(e.global_position.y, p.get_parent().world.ground(e.global_position.x, e.global_position.z))


func _muda(f: int) -> void:
	fase = f
	t = 0.0
	p.did_hit = false


func _fim() -> void:
	p.action = ""
	p.did_hit = false
	acaba()
