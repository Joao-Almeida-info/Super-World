extends SceneTree
# AS FOTOS DO ARSENAL: cada espada, poder e transformação. PASTA=onde. Depois: python3 tools/fotos_arsenal.py PASTA
var main
var f := 0
var cam: Camera3D
var fila: Array = []
var i := -1
var c := 0
var casa := Vector3.ZERO
var sv: SubViewport
var suporte: Node3D
func foto(im: Image, nome: String) -> void:
	im.save_png(OS.get_environment("PASTA") + "/" + nome + ".png")
func _process(_d: float) -> bool:
	f += 1
	if f == 1:
		var fl := FileAccess.open("user://progresso.json", FileAccess.WRITE)
		fl.store_string(JSON.stringify({"level": 40, "chapter": 0, "step": 3, "cleared": {}, "n": {"hist2": 1, "hist3": 1, "infancia": 1}, "dons": load("res://scripts/dons.gd").FILA, "forma": "quente"}))
		fl.close()
		main = load("res://scenes/jogo.tscn").instantiate()
		root.add_child(main)
		return false
	if f == 20:
		main.intro.stop()
		main._begin(false)
		main.testing = false
		main.world.clock = 0.40
		cam = Camera3D.new()
		cam.near = 0.05
		root.add_child(cam)
	if f == 60:
		main.travel(main.world.spawn + Vector2(-90, -60))
	if f == 110: _espadas()
	if f < 130: return false
	var P = main.player
	main.fight_wait = 99.0
	main.hud.get_parent().visible = false
	for m in [main.marker] + main.marker.find_children("*", "VisualInstance3D", true, false):
		if m is VisualInstance3D: m.layers = 0
	if P.ki_fx: P.ki_fx.flames.layers = 0
	if i < 0:
		if f < 150 + main.espadas.ORDEM.size() * 6:
			_bate_espada((f - 130) / 6, (f - 130) % 6)
			return false
		for x in main.Dons.ORDEM_F: fila.append(x)
		for x in main.Dons.ORDEM_P: fila.append(x)
		if OS.get_environment("SO") != "": fila = [OS.get_environment("SO")]
		i = 0
		c = 0
	if i >= fila.size(): return true
	var id: String = fila[i]
	var r: Basis = P.global_transform.basis.orthonormalized()
	var o: Vector3 = P.global_position
	if main.Dons.e_forma(id):
		if c == 0:
			P.formas.volta(false)
			P.action = ""
			P.formas.fraco = 0.0
			P.ki = P.max_ki
			P.play("p/forma_calmo" if id == "presenca" else "p/charge", 1.0, true, 0.0)
			P.formas.vem = id
			P.formas.cor = main.Dons.FORMAS[id]["cor"] if main.Dons.FORMAS[id]["cor"].a > 0.0 else P.aura_color
			P.formas._liga()
			P.formas.vem = ""
		P.action = "posa"
		P.ki = P.max_ki
		P.play("p/forma_calmo" if id == "presenca" else "p/charge", 1.0, false, 0.0)
		P.feel = "focus" if id == "presenca" else "rage"
		cam.global_position = o - r.z * 1.75 + r.x * 0.55 + Vector3(0, 1.10, 0)
		cam.look_at(o + Vector3(0, 1.38, 0))
		cam.fov = 40.0
		cam.make_current()
		if c == 50:
			foto(root.get_texture().get_image(), id)
			P.formas.volta(false)
			i += 1
			c = -1
	else:
		var marca: int = {"onda": 27, "pulso": 11, "lanca": 14, "chuva": 52, "nascente": 36}[id]
		if c == 0:
			P.action = ""
			P.ki = P.max_ki
			main._remove_enemy()
			main._spawn_enemy()
			main.enemy.global_position = o - r.z * (2.4 if id == "pulso" else 5.5)
			main.locked = true
			casa = main.enemy.global_position
		P.raiva.espera = 99.0
		P.invul = 1.0
		if is_instance_valid(main.enemy) and c < 12 + marca - 3:
			main.enemy.state = "recover"
			main.enemy.t = 0.0
			main.enemy.velocity = Vector3.ZERO
			main.enemy.global_position = Vector3(casa.x, main.enemy.global_position.y, casa.z)
		if c == 12:
			main.progress.poder = id
			P.on_button("beam")
		var meio: Vector3 = o - r.z * (1.0 if id == "pulso" else 2.8)
		cam.global_position = meio + r.x * (5.4 if id != "chuva" else 7.0) + Vector3(0, 1.5, 0) + r.z * 0.8
		cam.look_at(meio + Vector3(0, 2.6 if id == "chuva" else 1.5 if id == "nascente" else 1.1, 0))
		cam.fov = 48.0
		cam.make_current()
		if c >= 12 + marca - 4 and c <= 12 + marca + 12:
			foto(root.get_texture().get_image(), "%s_%02d" % [id, c - 12 - marca + 4])
		if c == 80:
			i += 1
			c = -1
	c += 1
	return false
func _espadas() -> void:
	sv = SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.size = Vector2i(480, 1100)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 40, 0)
	sv.add_child(l)
	var k := Camera3D.new()
	k.name = "k"
	k.projection = Camera3D.PROJECTION_ORTHOGONAL
	k.position = Vector3(0, 0, 4)
	sv.add_child(k)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.85)
	k.environment = e
	suporte = Node3D.new()
	sv.add_child(suporte)
func _caixa(n: Node3D) -> AABB:
	var b := AABB()
	var p := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var q: AABB = suporte.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		b = q if p else b.merge(q)
		p = false
	return b
func _bate_espada(j: int, q: int) -> void:
	if j >= main.espadas.ORDEM.size(): return
	var id: String = main.espadas.ORDEM[j]
	if q == 0:
		for x in suporte.get_children(): x.free()
		suporte.transform = Transform3D.IDENTITY
		var e: Node3D = load("res://scripts/prancha.gd").modelo(id, main.player)
		suporte.add_child(e)
		var b := _caixa(suporte)
		print("# ", id, " ", b)
		# o comprimento da lâmina fica em pé, com o lado chato para a câmera
		var ex: int = b.size.max_axis_index()
		var fino: int = b.size.min_axis_index()
		var up := Vector3.ZERO
		up[ex] = 1.0
		var fr := Vector3.ZERO
		fr[fino] = 1.0
		var B := Basis(up.cross(fr), up, fr).inverse()
		e.transform = Transform3D(B, -(B * b.get_center())) * e.transform
		suporte.rotation = Vector3(0, 0.35, 0.10)
		sv.get_node("k").size = b.size[ex] * 1.10
	if q == 5:
		foto(sv.get_texture().get_image(), "esp_" + (id if id != "" else "vento"))
