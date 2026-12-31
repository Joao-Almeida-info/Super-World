extends Node3D
# A COSTURA. O corte já passou e o mundo ainda não percebeu: um fio de ponta a ponta. Ele treme, abre, dá para ver o que tem do outro lado,
# e o que mora lá põe a mão para fora. Aí a lâmina encosta na bainha (`CLIQUE`) e tudo fecha de uma vez em cima de quem estava na linha.
const Rasgo = preload("res://scripts/rasgo.gd")
const TREME := 0.34
const ABRE := 0.56
const SAI := 0.74
static var garra: ArrayMesh
var main
var clique := 1.79
var t := 0.0
var cor := Color(1.0, 0.2, 0.15)
var cor2 := Color(0.32, 0.10, 0.75)
var faixa
var mg := ShaderMaterial.new()
var bate := Callable()
var alto := 1.0
var meio := 24.0
var eixo := Vector3.RIGHT
var cima := Vector3.UP
var olha := Vector3.BACK
var solo := false
var abre := 0.0
var fez := {}
var veu: ColorRect
var fumo_t := 0.0


static func par(c: Color) -> Color:
	# a segunda cor puxa para o roxo, a sombra de qualquer luz forte
	var h := c.h
	var d := fposmod(0.76 - h + 0.5, 1.0) - 0.5
	return Color.from_hsv(fposmod(h + clampf(d, -0.19, 0.19), 1.0), 0.86, 0.80)


static func _garra() -> ArrayMesh:
	if garra:
		return garra
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 14
	var S := 8
	var raio := func(y: float) -> float:
		# nós de dedo: engrossa em dois lugares antes da ponta
		return 0.125 * (1.0 - y) * (1.0 + 0.55 * (1.0 - y)) * (1.0 + 0.42 * exp(-pow((y - 0.34) / 0.06, 2.0)) + 0.34 * exp(-pow((y - 0.60) / 0.05, 2.0)))
	for i in N:
		for j in S:
			var q := []
			for p in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var y: float = p[0] / float(N)
				var a: float = TAU * p[1] / S
				q.append(Vector3(cos(a) * raio.call(y), y, sin(a) * raio.call(y)))
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])
	st.index()
	st.generate_normals()
	garra = st.commit()
	return garra


# centro: por onde a linha passa. forca: 1 a pesada, menos as leves. `golpe` é chamado no clique
func comeca(centro: Vector3, ao_longo: Vector3, c: Color, forca: float, no_chao: bool, quando: float, golpe: Callable) -> void:
	cor = c
	cor2 = par(c)
	bate = golpe
	solo = no_chao
	clique = quando
	alto = 1.35 * forca
	meio = 26.0 * lerpf(0.55, 1.0, forca)
	eixo = ao_longo.normalized()
	var cam: Camera3D = main.camera
	olha = (cam.global_position - centro).normalized()
	olha = (olha - eixo * olha.dot(eixo)).normalized()
	cima = olha.cross(eixo).normalized()
	global_position = centro - olha * 0.55
	faixa = Rasgo.nova(main, global_position, eixo, olha, meio, alto, cor, cor2, 99.0, 99.0)
	faixa.mao = true
	faixa.m.set_shader_parameter("ponta", 16.0)
	faixa.m.set_shader_parameter("fundo", 2.1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _garra()
	var grandes := int(lerpf(4, 9, forca))
	var miudas := int(lerpf(14, 26, forca))
	if main.get("gfx") == 0:
		miudas /= 2
	mm.instance_count = grandes + miudas
	for i in mm.instance_count:
		var g := i < grandes
		var lado := 1.0 if i % 2 == 0 else -1.0
		var x := randfn(0.0, 1.0) * (2.6 if g else 2.0) * lerpf(0.7, 1.0, forca)
		if g:
			x = lerpf(-4.6, 4.6, (i + 0.5) / grandes) * lerpf(0.7, 1.0, forca) + randf_range(-0.5, 0.5)
		var dir := (cima * lado + olha * (randf_range(0.35, 0.9) if g else randf_range(-0.1, 0.5)) + eixo * randf_range(-0.45, 0.45)).normalized()
		var gx := (cima * -lado * 0.4 + olha * 0.6 + eixo * signf(-x) * 0.3)
		gx = (gx - dir * gx.dot(dir)).normalized()
		var l := (randf_range(2.1, 3.3) if g else randf_range(0.7, 1.5)) * lerpf(0.65, 1.0, forca)
		var gr := l * (0.92 if g else 0.80)
		mm.set_instance_transform(i, Transform3D(Basis(gx * gr, dir * l, gx.cross(dir) * gr), eixo * x + cima * lado * alto * 0.72 + olha * 0.04))
		mm.set_instance_custom_data(i, Color((0.02 + 0.05 * randf() if g else 0.10 + absf(x) * 0.045 + randf() * 0.10), 0.0 if g else 1.0, randf(), 1.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mg.shader = preload("res://shaders/garra_tinta.gdshader")
	mg.set_shader_parameter("cor", cor)
	mg.set_shader_parameter("cor2", cor2)
	mi.material_override = mg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -14.0, Vector3.ONE * 28.0)
	add_child(mi)
	var cl := CanvasLayer.new()
	cl.layer = -1
	add_child(cl)
	veu = ColorRect.new()
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := cor2.darkened(0.86)
	veu.color = Color(s.r, s.g, s.b, 0.0)
	cl.add_child(veu)
	_som("gr_risco", 1.0, 2.0)
	_treme(0.18, 25)


func _som(n: String, p: float, v: float) -> void:
	if main.get("fx"):
		main.fx.sound(n, p, v)


func _treme(k: float, b: int) -> void:
	if main.get("fx"):
		main.fx.shake(k)
		main.ajustes.buzz(b)


func _vez(n: String, quando: float) -> bool:
	if t >= quando and not fez.has(n):
		fez[n] = true
		return true
	return false


func _process(delta: float) -> void:
	t += delta
	var m: ShaderMaterial = faixa.m if is_instance_valid(faixa) else null
	if t < clique:
		if t < TREME:
			abre = 0.0
		elif t < TREME + 0.07:
			abre = 0.10       # tenta abrir e não consegue
		elif t < ABRE:
			abre = move_toward(abre, 0.012, delta * 2.0)
		else:
			# abre num tranco e depois continua forçando
			var k := t - ABRE
			abre = 0.55 * (1.0 - exp(-k * 13.0)) + 0.45 * smoothstep(0.10, clique - ABRE, k) + 0.015 * sin(t * 31.0)
		veu.color.a = 0.32 * smoothstep(0.05, ABRE + 0.35, t)
		mg.set_shader_parameter("idade", t - SAI)
		if _vez("a", TREME):
			_som("lam_toque", 0.6, -4.0)
			_treme(0.10, 10)
		if _vez("b", ABRE):
			_som("gr_abre", 0.72, 0.0)
			_treme(0.45, 40)
		if _vez("c", SAI):
			_som("pedrao", 0.8, -3.0)
		if t > SAI and main.get("fx"):
			fumo_t -= delta
			if fumo_t <= 0.0 and main.gfx > 0:
				fumo_t = 0.055
				var x := randfn(0.0, 1.0) * 2.8
				var lado := 1.0 if randf() < 0.5 else -1.0
				main.fx._card(main.fx.S_DUST, global_position + eixo * x + cima * lado * alto * abre + olha * 0.25, randf_range(0.45, 0.95), 1.9, 1.0, Color(cor2.r * 0.13, cor2.g * 0.10, cor2.b * 0.16, 0.95))
			main.fx.shake(0.05 + 0.10 * (t - SAI) / maxf(clique - SAI, 0.1))
		if _vez("d", clique - 0.10):
			_som("gr_abre", 1.0, 3.0)       # o estalo cai 0,1 s depois
		if _vez("e", clique - 0.05):
			_som("lam_toque", 1.35, 0.0)
	else:
		var k := t - clique
		abre = maxf(0.0, abre - delta * 14.0)
		veu.color.a = 0.32 * (1.0 - smoothstep(0.0, 0.12, k))
		mg.set_shader_parameter("fim", k)
		if m:
			m.set_shader_parameter("some", smoothstep(0.16, 0.42, k))
			if k > 0.44:
				faixa.queue_free()
		if _vez("f", clique):
			if main.get("fx"):
				_treme(0.95, 90)
				main.soco_fov(9.0)
				main.fx.lascas(global_position, 14, cor)
				main.fx.fio(global_position + olha * 0.6, eixo, cor, 6.0)
				if solo:
					main.fx.smash_ground(Vector3(global_position.x, main.world.ground(global_position.x, global_position.z), global_position.z), 1.6)
			if bate.is_valid():
				bate.call()
		if k > 1.0:
			queue_free()
	if m:
		m.set_shader_parameter("abre", abre)
		m.set_shader_parameter("idade", t)
		m.set_shader_parameter("corre", clampf(t / 0.10, 0.0, 1.0))
		var est := exp(-t * 9.0) * 1.4 + (exp(-(t - ABRE) * 10.0) * 1.8 if t > ABRE else 0.0) + (2.2 if t > clique else 0.0) + (1.0 if t > TREME and t < TREME + 0.07 else 0.0)
		m.set_shader_parameter("forca", 1.35 + est)


func _exit_tree() -> void:
	if is_instance_valid(faixa):
		faixa.queue_free()
