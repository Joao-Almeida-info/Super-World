extends MeshInstance3D

var dir := Vector3.FORWARD
var damage := 10.0
var from_player := true
var life := 3.2
var speed := 24.0
var age := 0.0


var grande := 1.0
var vermelha := false
var enfeite := false         # tiro do amigo: só desenho, quem conta o acerto é o celular dele
static var bola: SphereMesh
static var aro: SphereMesh
static var tintas := {}


# as malhas e as tintas são as mesmas para todas: doze por segundo não podem nascer do zero
static func _tinta(c: Color, halo: bool) -> StandardMaterial3D:
	var k := [c, halo]
	if not tintas.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c.lightened(0.6) if not halo else Color(c.r, c.g, c.b, 0.45)
		if halo:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tintas[k] = m
	return tintas[k]


func cor() -> Color:
	return (Color(1.0, 0.10, 0.08) if vermelha else Color(1.0, 0.6, 0.15)) if from_player or enfeite else Color(1.0, 0.3, 0.9)


func _ready() -> void:
	add_to_group("blast")
	if bola == null:
		bola = SphereMesh.new()
		bola.radius = 0.25
		bola.height = 0.5
		bola.radial_segments = 10
		bola.rings = 5
		aro = SphereMesh.new()
		aro.radius = 0.45
		aro.height = 0.9
		aro.radial_segments = 10
		aro.rings = 5
	var lamina := is_equal_approx(grande, 2.1)      # corte de ki que saiu de uma espada
	mesh = bola
	material_override = _tinta(cor(), false)
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var halo := MeshInstance3D.new()
	halo.mesh = aro
	halo.material_override = _tinta(cor(), true)
	halo.cast_shadow = SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	scale = Vector3.ONE * grande
	if vermelha:
		speed = 32.0
	if lamina:
		speed = 36.0
		halo.queue_free()
		mesh = _meia_lua()
		scale = Vector3.ONE
		var m := ShaderMaterial.new()
		var pes: bool = from_player and get_parent().player.pesada()
		if pes:
			scale = Vector3.ONE * 1.45
		m.shader = load("res://shaders/rastro_tinta.gdshader" if pes else "res://shaders/rastro.gdshader")
		m.set_shader_parameter("cor", preload("res://scripts/prancha.gd").tinta(get_parent().player.aura_color if from_player else cor()))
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


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	if is_queued_for_deletion():
		return
	var main = get_parent()
	age += delta
	if from_player:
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
			main.fx.explosion(global_position, cor().lightened(0.25), 0.4 * grande)
			if from_player:
				# a fumaça de uma emenda na da outra e esconde o alvo; a última abre um buraco nela
				main.fx.dust(global_position + Vector3(0, -0.4, 0), 2 if grande < 1.5 else 9, 1.3 * grande, Color(0.62, 0.58, 0.56, 0.5))
				if grande > 1.5:
					main.fx.shake(0.7)
					main.fx.sound("boom", 0.9, 1.0)
			queue_free()
			return
	if life <= 0.0 or global_position.y < main.world.ground(global_position.x, global_position.z):
		if life > 0.0:
			main.fx.smash_ground(global_position, 0.8)
		queue_free()
