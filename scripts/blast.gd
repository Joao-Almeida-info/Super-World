extends MeshInstance3D

var dir := Vector3.FORWARD
var damage := 10.0
var from_player := true
var life := 3.2
var speed := 24.0
var age := 0.0


var grande := 1.0
var vermelha := false
var reta := false            # pingo da Chuva: cai onde mirou, sem perseguir
var enfeite := false         # tiro do amigo: só desenho, quem conta o acerto é o celular dele
static var bola: ArrayMesh
static var tintas := {}


# a malha e a tinta são as mesmas para todas: doze por segundo não podem nascer do zero
static func _tinta(c: Color) -> ShaderMaterial:
	if not tintas.has(c):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ki_gota.gdshader")
		m.set_shader_parameter("cor", c)
		tintas[c] = m
	return tintas[c]


# gota: frente redonda em -Z, cauda comprida em +Z
static func _gota() -> ArrayMesh:
	if bola == null:
		var c := []
		var r := []
		for i in 7:
			var a := PI * 0.5 * i / 6.0
			c.append(Vector3(0, 0, -cos(a)))
			r.append(maxf(sin(a), 0.02))
		for i in range(1, 11):
			var u := i / 10.0
			c.append(Vector3(0, 0, 2.6 * u))
			r.append(pow(1.0 - u, 0.75) * (1.0 - 0.25 * u) + 0.01)
		bola = preload("res://scripts/forja.gd").cano(c, r, 12)
	return bola


func cor() -> Color:
	if vermelha:
		return Color(1.0, 0.10, 0.08)
	if from_player and not enfeite:
		return get_parent().player.aura_color      # o ki que sai da mão é o mesmo que está em volta do corpo
	return Color(1.0, 0.6, 0.15) if enfeite else Color(1.0, 0.3, 0.9)


func _ready() -> void:
	add_to_group("blast")
	var lamina := is_equal_approx(grande, 2.1)      # corte de ki que saiu de uma espada
	mesh = _gota()
	material_override = _tinta(cor())
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	if not is_equal_approx(grande, 2.1):
		add_child(preload("res://scripts/luz_ki.gd").clarao(cor(), 3.0, 0.85))
	_vira()
	if vermelha:
		speed = 32.0
	if lamina:
		speed = 36.0
		mesh = _meia_lua()
		scale = Vector3.ONE
		var m := ShaderMaterial.new()
		var letra: String = get_parent().player.lam_letra() if from_player else "v"
		if letra in ["n", "b"]:
			scale = Vector3.ONE * 1.45
		m.shader = load("res://shaders/rastro_tinta.gdshader")
		m.set_shader_parameter("tipo", preload("res://scripts/rastro_lamina.gd").TIPOS.get(letra, 0))
		m.set_shader_parameter("cor", get_parent().player._cor_lam() if from_player else cor())
		material_override = m
		var z := dir.normalized()
		var tomba := Vector3.UP.rotated(z, randf_range(0.5, 0.9))
		basis = Basis.looking_at(z, tomba).scaled(scale)


# meia-lua de tinta: grossa no meio, fina nas pontas
static var lua: ArrayMesh
static func _meia_lua() -> ArrayMesh:
	if lua:
		return lua
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 25:
		var u := i / 24.0
		var a := (u - 0.5) * 2.5
		for v in 2:
			st.set_uv(Vector2(absf(u - 0.5) * 1.5, v))
			var r := lerpf(0.55, 1.55, float(v))
			st.add_vertex(Vector3(0, sin(a) * r, -cos(a) * r + 0.6))
	lua = st.commit()
	return lua


func _vira() -> void:
	if mesh != bola:
		return
	var z := dir.normalized()
	basis = Basis.looking_at(z, Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT) * (0.27 * grande * (1.0 + 0.05 * sin(age * 40.0)))


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	if is_queued_for_deletion():
		return
	var main = get_parent()
	age += delta
	if reta:
		speed = 30.0
	elif from_player:
		# teleguiada: procura o peito do inimigo, prevendo para onde ele vai; solta a curva depois de sair da mão
		var foe = main.enemy
		if is_instance_valid(foe) and not foe.dead:
			var to: Vector3 = foe.global_position + Vector3(0, 1.1, 0) - global_position
			var lead: float = minf(to.length() / speed, 0.6)
			to = (to + foe.velocity * lead).normalized()
			var ang := dir.angle_to(to)
			if ang > 0.001:
				var ax := dir.cross(to)
				if ax.length() < 0.001:
					ax = Vector3.UP
				dir = dir.rotated(ax.normalized(), minf(ang, (2.5 + 9.0 * minf(age / 0.35, 1.0)) * delta)).normalized()
			speed = move_toward(speed, 34.0 if not vermelha else 46.0, 22.0 * delta)
	global_position += dir * (speed if from_player else 22.0) * delta
	_vira()
	life -= delta
	# choque entre esferas de ki
	for other in get_tree().get_nodes_in_group("blast"):
		if other != self and not enfeite and not other.enfeite and not other.is_queued_for_deletion() and other.from_player != from_player and global_position.distance_to(other.global_position) < 0.9:
			main.fx.explosion((global_position + other.global_position) * 0.5, Color(0.8, 0.6, 1.0), 0.7)
			other.queue_free()
			queue_free()
			return
	var target = main.enemy if from_player else (null if enfeite else main.player)
	if is_instance_valid(target) and not target.dead:
		if global_position.distance_to(target.global_position + Vector3(0, 1.0, 0)) < (1.0 if from_player else 0.8) * lerpf(1.0, grande, 0.4):
			if from_player:
				target.take_damage(damage, grande > 1.5)
			else:
				target.take_hit(damage, global_position - dir * 2.0, false)
			main.fx.explosion(global_position, cor(), 0.4 * grande)
			if from_player:
				# a fumaça de uma emenda na da outra e esconde o alvo; a última abre um buraco nela
				main.fx.dust(global_position + Vector3(0, -0.4, 0), 2 if grande < 1.5 else 9, 1.3 * grande, Color(0.62, 0.58, 0.56, 0.5))
				if grande > 1.5:
					main.fx.shake(0.7)
					main.fx.sound("boom", 0.9, 1.0)
			queue_free()
			return
	if life <= 0.0 or global_position.y < main.world.ground(global_position.x, global_position.z):
		if life > 0.0 and reta:
			preload("res://scripts/luz_ki.gd").pisca(main, global_position + Vector3(0, 0.4, 0), cor(), 1.5)
			main.fx.ring(global_position + Vector3(0, 0.15, 0), cor(), 2.2, 0.35)
			main.fx.debris(global_position, 2, 4.0, 0.2)
			main.fx.dust(global_position, 2, 0.8)
		elif life > 0.0:
			main.fx.smash_ground(global_position, 0.8)
		queue_free()
