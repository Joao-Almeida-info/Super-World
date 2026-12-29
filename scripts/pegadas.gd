extends MultiMeshInstance3D
# PEGADA NA NEVE: cada pé que pisa deixa a marca da sola, virada para onde ele andava. A neve que cai e o vento apagam devagar.
const N := 260
const DURA := 46.0
var main
var m := ShaderMaterial.new()
var prox := 0
var idade := PackedFloat32Array()
var dado: Array = []
var vez := 0
var vivos := 0


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var q := PlaneMesh.new()
	q.size = Vector2(0.30, 0.46)
	multimesh.mesh = q
	multimesh.instance_count = N
	idade.resize(N)
	idade.fill(INF)
	for i in N:
		dado.append([1.0, 1.0])
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -900, 0)))
	m.shader = load("res://shaders/pegada.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-4000, -900, -4000), Vector3(8000, 2400, 8000))
	visible = false


func pisa(quem: Node3D, lado: String, em: Vector3, fundo := 1.0) -> void:
	var w = main.world
	if main.masmorra != null or main.in_room or w.frio_em(em) < 0.45 or w.is_water(em.x, em.z):
		return
	var y: float = w.ground(em.x, em.z)
	if absf(em.y - y) > 0.45 * quem.model.scale.y or w.no_gelo(em):
		return           # está em cima de tábua, pedra ou gelo
	var up: Vector3 = w.normal(em.x, em.z)
	var v: Vector3 = quem.velocity
	var fr: Vector3 = Vector3(v.x, 0, v.z) if Vector2(v.x, v.z).length() > 0.8 else -quem.global_transform.basis.z
	fr = (fr - up * fr.dot(up)).normalized()
	fr = fr.rotated(up, (-0.14 if lado == "l" else 0.14) * -1.0)
	var lat := up.cross(fr).normalized()
	var k: float = quem.model.scale.y
	var b := Basis(lat * k, up, fr * k)
	var i := prox
	prox = (prox + 1) % N
	idade[i] = 0.0
	dado[i] = [1.0 if lado == "l" else -1.0, fundo]
	multimesh.set_instance_transform(i, Transform3D(b, Vector3(em.x, y, em.z) + up * 0.012 - global_position))
	multimesh.set_instance_custom_data(i, Color(0.0, dado[i][0], fundo, 0.0))
	visible = true
	vivos = N


func _process(delta: float) -> void:
	if not visible:
		return
	var w = main.world
	# nevando forte apaga mais depressa
	var passa := delta * (1.0 + 1.6 * float(main.vida.weather))
	for i in N:
		idade[i] += passa
	# seis por quadro bastam para o olho não ver degrau
	for q in 6:
		vez = (vez + 1) % N
		if idade[vez] < DURA + 6.0:
			multimesh.set_instance_custom_data(vez, Color(minf(idade[vez] / DURA, 1.0), dado[vez][0], dado[vez][1], 0.0))
		if vez == 0:
			vivos = 0
			for i in N:
				if idade[i] < DURA:
					vivos += 1
			if vivos == 0:
				visible = false
			m.set_shader_parameter("sol_dir", w.sun_dir)
			m.set_shader_parameter("luz", lerpf(1.0, 0.34, w.night) * (1.0 - 0.15 * w.gray))
