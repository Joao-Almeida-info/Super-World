extends Node3D
# O GOLPE CARREGADO DA NANQUIM. O corte já aconteceu quando ele para; quem apanhou é que ainda não sabe.
# risco -> silêncio -> a lâmina encosta no quadril -> o mundo se abre
const ABRE := 1.02
const MEIO := 26.0          # metade do comprimento do risco
const N := 84
static var fita: ArrayMesh
static var cone: ArrayMesh
var main
var t := 0.0
var cor := Color(1.0, 0.2, 0.15)
var m := ShaderMaterial.new()
var me := ShaderMaterial.new()
var eixo := Vector3.RIGHT
var alvo = null
var feito := false
var aviso := false
var rufo := false
var bate := Callable()
var veu: ColorRect
var solo := false


static func _fita() -> ArrayMesh:
	if fita:
		return fita
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 81:
		for v in 2:
			st.set_uv(Vector2(i / 80.0, v))
			st.add_vertex(Vector3(i / 40.0 - 1.0, v * 2.0 - 1.0, 0))
	fita = st.commit()
	return fita


# espinho torto de seis lados: raiz larga em y 0, ponta em y 1
static func _cone() -> ArrayMesh:
	if cone:
		return cone
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var an := [[0.0, 0.17, 0.0], [0.35, 0.13, 0.03], [0.70, 0.06, 0.02], [1.0, 0.0, -0.05]]
	for i in 3:
		for j in 6:
			var q := []
			for par in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var a: float = TAU * par[1] / 6.0
				q.append(Vector3(cos(a) * an[par[0]][1] + an[par[0]][2], an[par[0]][0], sin(a) * an[par[0]][1]))
			for k in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[k])
	st.generate_normals()
	cone = st.commit()
	return cone


func comeca(centro: Vector3, ao_longo: Vector3, c: Color, foe, no_chao: bool, golpe: Callable) -> void:
	eixo = ao_longo.normalized()
	cor = c
	alvo = foe
	bate = golpe
	solo = no_chao
	global_position = centro
	var f := MeshInstance3D.new()
	f.mesh = _fita()
	m.shader = load("res://shaders/risco.gdshader")
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("abre", ABRE)
	f.material_override = m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.extra_cull_margin = 60.0
	add_child(f)
	var y := Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT
	f.global_transform = Transform3D(Basis(eixo * MEIO, y, eixo.cross(y).normalized()), centro)
	# os espinhos nascem ao longo do risco, mais juntos perto de quem apanha
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _cone()
	mm.instance_count = N
	var b1 := eixo.cross(y).normalized()
	var b2 := eixo.cross(b1).normalized()
	for i in N:
		var x := randfn(0.0, 0.30)
		var a := randf() * TAU
		var fora := (b1 * cos(a) + b2 * sin(a)).normalized()
		var em := eixo * clampf(x, -0.9, 0.9) * MEIO * 0.42
		var esp := i < 44
		if esp:
			var dir := (fora + eixo * randf_range(-0.7, 0.7)).normalized()
			var tam := randf_range(0.9, 2.6) * (1.2 - absf(x))
			var gx := dir.cross(eixo).normalized()
			mm.set_instance_transform(i, Transform3D(Basis(gx * tam * 0.9, dir * tam, gx.cross(dir) * tam * 0.9), em + fora * 0.35))
		else:
			mm.set_instance_transform(i, Transform3D(Basis(b1, (fora + eixo * randf_range(-0.8, 0.8)) * randf_range(4.0, 13.0) + Vector3.UP * 2.0, b2), em))
		mm.set_instance_custom_data(i, Color(absf(x) * 0.10 + randf() * 0.05, 0.0 if esp else 1.0, randf(), 1.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	me.shader = load("res://shaders/espinho.gdshader")
	me.set_shader_parameter("cor", cor)
	mi.material_override = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
	add_child(mi)
	# o ar pesa enquanto nada acontece
	var cl := CanvasLayer.new()
	cl.layer = -1
	add_child(cl)
	veu = ColorRect.new()
	veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veu.color = Color(0.02, 0.01, 0.04, 0.0)
	cl.add_child(veu)
	main.fx.sound("gr_risco", 1.0, 2.0)
	main.fx.shake(0.18)
	main.ajustes.buzz(25)


func _process(delta: float) -> void:
	t += delta
	m.set_shader_parameter("idade", t)
	me.set_shader_parameter("idade", t - ABRE)
	veu.color.a = 0.34 * smoothstep(0.05, 0.45, t) if t < ABRE else 0.34 * (1.0 - smoothstep(0.0, 0.10, t - ABRE))
	if not rufo and t > ABRE - 0.10:
		rufo = true
		main.fx.sound("gr_abre", 1.0, 3.0)      # tools/camadas.py: o estalo cai 0,1 s depois do começo
	if not aviso and t > ABRE - 0.06:
		aviso = true
		main.fx.sound("lam_toque", 1.35, -1.0)      # a lâmina encosta em casa
	if not feito and t >= ABRE:
		feito = true
		main.fx.shake(0.95)
		main.fx.flash(global_position, cor, 3.4)
		main.ajustes.buzz(90)
		main.soco_fov(9.0)
		if solo:
			main.fx.smash_ground(Vector3(global_position.x, main.world.ground(global_position.x, global_position.z), global_position.z), 1.6)
		if bate.is_valid():
			bate.call()
	if t > ABRE + 1.3:
		queue_free()
