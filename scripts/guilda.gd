extends Node3D
# A guilda por dentro: anda, encosta no balcão, senta gente que fala. O mundo lá fora some enquanto se está aqui.
const Ator = preload("res://scripts/ator.gd")
const Look = preload("res://scripts/look.gd")
const Cap = preload("res://scripts/capitulo1.gd")
const ALTO := 300.0
const X := 5.75
const PISO := "passo_madeira"
const Z0 := -2.85
const Z1 := 4.75
# quem está sentado: roupa, lugar, para onde olha, o que diz antes e depois do serviço do Beto
const GENTE := [
	["Bruto", 0, Vector3(-5.10, 0, -0.9), -PI * 0.5, ["O menino está ali desde cedo. Contou o dinheiro nove vezes.", "Contrato bom é o que paga antes."], ["Você pegou o do menino? Por três moedas?", "Eu dormi mal por causa dele. Não vou mentir."]],
	["Rosca", 1, Vector3(-3.10, 0, -0.9), PI * 0.5, ["Antes a gente era dezoito nessa mesa.", "Desce um, desce o amigo para buscar, desce o amigo do amigo."], ["Se achar um elmo azul lá embaixo, é do meu irmão."]],
	["Doze", 2, Vector3(-4.65, 0, 2.6), -PI * 0.5, ["Está vendo esse mural? Vinte e cinco caras.", "Eu conheço três. Um me deve um cavalo."], ["O pessoal da estrada anda sem dois dedos.", "Ninguém fala quem foi. Ninguém nem fecha a mão."]]]
var main
var on := false
var volta := Vector3.ZERO          # relativo à origem do planeta
var volta_y := 0.0
var fregues: Array = []
var atend
var beto
var bom := Vector3(0, 0, 1.7)
var escondido: Array = []
var longe0 := 4000.0
var em_cena := false
var falou := {}


func _ready() -> void:
	process_priority = 901
	load("res://scripts/palcos.gd").new()._faz("guilda", self)
	load("res://scripts/palcos.gd").new()._faz("guilda_frente", self)
	# atrás das tábuas é escuro: sem isto o céu aparece nas frestas
	var casca := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(13.4, 6.0, 9.6)
	casca.mesh = cb
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.cull_mode = BaseMaterial3D.CULL_FRONT
	cm.albedo_color = Color(0.06, 0.04, 0.03)
	casca.material_override = cm
	casca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casca.position = Vector3(0, 1.9, 0.9)
	add_child(casca)
	var c := StaticBody3D.new()
	c.collision_layer = 1
	c.collision_mask = 0
	add_child(c)
	for q in [[Vector3(0, 1.9, -3.4), Vector3(12.6, 4.4, 0.6)], [Vector3(0, 1.9, 5.35), Vector3(12.6, 4.4, 0.6)], [Vector3(-6.3, 1.9, 0.9), Vector3(0.6, 4.4, 9.0)], [Vector3(6.3, 1.9, 0.9), Vector3(0.6, 4.4, 9.0)], [Vector3(0, 4.4, 0.9), Vector3(12.6, 0.6, 9.0)],
		[Vector3(2.72, 0.55, -1.5), Vector3(0.75, 1.1, 3.4)], [Vector3(-4.1, 0.4, -0.9), Vector3(2.6, 0.8, 0.95)], [Vector3(-3.6, 0.4, 2.6), Vector3(2.6, 0.8, 0.95)], [Vector3(4.4, 0.4, 1.9), Vector3(2.6, 0.8, 0.95)]]:
		var b := BoxShape3D.new()
		b.size = q[1]
		var s := CollisionShape3D.new()
		s.shape = b
		s.position = q[0]
		c.add_child(s)


func _gente(d: Dictionary, nome: String, at: Vector3, yaw: float, pose: String) -> Node3D:
	var a = Ator.new()
	add_child(a)
	a.build_body()
	a.apply_look(main.saga._look({"look": d, "ch": 0}))
	a.grounded = true
	a.who = nome
	a.position = at
	a.rotation.y = yaw
	a.play(pose, 0.85, true, 0.0)
	a.anim.seek(randf() * 3.0, true)
	return a


func _tem_beto() -> bool:
	return main.progress.chapter == 0 and main.progress.step == 0 and not main.espera_cap()


func entra(main_, _abs: Vector2) -> void:
	main = main_
	on = true
	var w = main.world
	var p: Vector3 = main.player.global_position
	volta = Vector3(p.x + w.ox, 0, p.z + w.oz)
	volta_y = main.cam_yaw
	global_position = Vector3(p.x, w.ground(p.x, p.z) + ALTO, p.z)
	w.chao_fixo = global_position.y
	longe0 = main.camera.far
	main.camera.far = 45.0
	for c in w.get_children():
		if (c is GeometryInstance3D or c is Node3D and not c is Light3D) and c.visible and c.find_children("*", "Light3D", true, false).is_empty():
			escondido.append(c)
			c.visible = false
	for q in GENTE:
		fregues.append(_gente(Cap.FREGUES[q[1]], q[0], q[2], q[3], "Sitting_Idle_Loop"))
		await get_tree().process_frame
	atend = _gente(Cap.ATENDENTE, "Atendente", Vector3(3.45, 0, -1.65), PI * 0.5, "g/calm")
	await get_tree().process_frame
	if _tem_beto():
		beto = _gente(Cap.BETO, "Beto", Vector3(1.75, 0, -1.35), -PI * 0.5, "g/calm")
		beto.give(main.Objetos.make("moedas3"))
	_poe(Vector3(0, 0, 1.7))
	main.fx.lugar({"taverna": -12.0, "fire": -28.0})


func _poe(p: Vector3) -> void:
	var pl = main.player
	pl.global_position = to_global(p)
	pl.velocity = Vector3.ZERO
	pl.flying = false
	pl.falling = false
	pl.action = ""
	pl.face(Vector3(0, 0, -1))
	bom = p
	main.cam_yaw = 0.0
	main.cam_pitch = 0.16
	main.cam_focus = pl.global_position + Vector3(0, 1.4, 0)


func sai() -> void:
	on = false
	var w = main.world
	w.chao_fixo = -INF
	main.camera.far = longe0
	for c in escondido:
		if is_instance_valid(c):
			c.visible = true
	main.fx.lugar({})
	main.masmorra = null
	main.in_room = false
	var x: float = volta.x - w.ox
	var z: float = volta.z - w.oz
	main.player.global_position = Vector3(x, w.ground(x, z), z)
	main.player.velocity = Vector3.ZERO
	main.cam_yaw = volta_y
	main.cam_focus = main.player.global_position + Vector3(0, 1.4, 0)
	queue_free()


func recomeca() -> void:
	_poe(Vector3(0, 0, 1.7))


func objetivo() -> String:
	return "Fale com quem está no balcão" if _tem_beto() else "A guilda"


func _process(_delta: float) -> void:
	if not on or em_cena or main == null or main.player == null:
		return
	var w = main.world
	w.sun.global_transform.basis = Basis.looking_at(Vector3(-0.25, -0.8, -0.55).normalized(), Vector3.UP)
	w.sun.light_color = Color(1.0, 0.86, 0.70)
	w.sun.light_energy = 0.46
	var p: Vector3 = to_local(main.player.global_position)
	if absf(p.x) < X and p.z > Z0 and p.z < Z1:
		bom = Vector3(p.x, 0, p.z)
	elif absf(p.x) > X + 0.35 or p.z < Z0 - 0.35 or p.z > Z1 + 0.35:
		main.player.global_position = to_global(bom)
	if p.y > 1.9:
		main.player.global_position.y = global_position.y + 1.9
		main.player.velocity.y = minf(main.player.velocity.y, 0.0)
	# quem está perto recebe um olhar
	for a in fregues + [atend, beto]:
		if a != null and is_instance_valid(a):
			a.gaze = main.player.global_position + Vector3(0, 1.45, 0) if a.global_position.distance_to(main.player.global_position) < 3.2 else Vector3.INF
	if beto != null and is_instance_valid(beto) and beto.gaze == Vector3.INF:
		beto.gaze = atend.global_position + Vector3(0, 1.5, 0)


func tick(_delta: float) -> void:
	var pl = main.player
	if pl.flying:
		pl.flying = false
		main._msg("Aqui dentro, não.", 1.2)
	main.use_now = _uso(to_local(pl.global_position))
	main.buttons["use"].visible = not main.use_now.is_empty()
	if not main.use_now.is_empty():
		main.buttons["use"].set_caption(str(main.use_now["label"]))


func _uso(p: Vector3) -> Dictionary:
	if p.z > 4.0 and absf(p.x) < 1.6:
		return {"kind": "masmorra", "o": "sai", "label": "Sair"}
	if p.distance_to(Vector3(1.75, 0, -1.5)) < 1.7:
		return {"kind": "masmorra", "o": "balcao", "npc": beto if _tem_beto() else atend, "label": "Ouvir" if _tem_beto() else "Falar"}
	if p.z < -1.4 and p.x > -3.4 and p.x < 0.2:
		return {"kind": "masmorra", "o": "mural", "label": "Procurados"}
	for i in GENTE.size():
		if (GENTE[i][2] as Vector3).distance_to(p) < 2.0:
			return {"kind": "masmorra", "o": "fala", "i": i, "npc": fregues[i], "label": "Falar"}
	return {}


func usa(u: Dictionary) -> void:
	match u["o"]:
		"sai":
			main.talking = true
			main.fx.sound("porta_abre", 1.0, -2.0)
			await main.veil(Color.BLACK, 0.35)
			main.talking = false
			sai()
			main.fx.sound("porta_fecha", 1.0, -4.0)
			main.lift(0.5)
		"mural":
			main.livro.open_it(0)
		"fala":
			var q: Array = GENTE[u["i"]]
			main.player.face(fregues[u["i"]].global_position - main.player.global_position)
			await main._say(q[0], q[4] if _tem_beto() else q[5])
		"balcao":
			if _tem_beto():
				em_cena = true
				main.fx.lugar({})
				await main.cenas(["contrato"])
				em_cena = false
				main._next_step()
				main.fx.lugar({"taverna": -12.0, "fire": -28.0})
				if is_instance_valid(beto):
					beto.queue_free()
				beto = null
				_poe(Vector3(-0.6, 0, 1.8))
				main.player.face(Vector3(0, 0, 1))
				main.cam_yaw = PI
			else:
				await main._say("Atendente", [["Serviço novo, não tem.", "Do menino, eu não anotei seu nome. É melhor para você."], ["O mural é de graça. Olhar não paga."]][int(falou.get("a", 0)) % 2])
				falou["a"] = int(falou.get("a", 0)) + 1
