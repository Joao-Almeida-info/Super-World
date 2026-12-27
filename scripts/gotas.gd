extends MeshInstance3D
# Punhado de gotas (ou fumaça) numa malha só. O movimento é conta do shader; daqui sai de onde elas nasceram há pouco.
# Fica no lugar do CPUParticles3D com cartão: em alguns celulares a cor de cada cópia chegava estragada.
const N := 16
var amount := 20
var lifetime := 1.0
var parada := false            # não sai do lugar: dispensa a memória
var one_shot := false
var emitting := false
var global := true
var m := ShaderMaterial.new()
var forca := 1.0
var direction := Vector3.UP
var velocidade := 1.0          # multiplica vel
var ps: Array = []             # [lugar no mapa, força, rumo, velocidade]
var acc := 0.0
var t := 0.0
var seca := 0.0                # tempo sem soltar nada
var mundo                      # para acompanhar quando o mapa anda
var po := PackedVector4Array()
var pr := PackedVector4Array()


func _init(n: int, vida: float, tam: float, folha: Texture2D) -> void:
	amount = n
	lifetime = vida
	mesh = _malha(n)
	m.shader = preload("res://shaders/pingos.gdshader")
	m.set_shader_parameter("pinta", folha)
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("tam", tam)
	m.set_shader_parameter("passo", vida / (N - 2.0))
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80))
	po.resize(N)
	pr.resize(N)
	visible = false


static var malhas := {}
static func _malha(n: int) -> ArrayMesh:
	if malhas.has(n):
		return malhas[n]
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + n
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in n:
		var s := Vector3(rng.randf(), rng.randf(), rng.randf())
		var k := Vector2((i + rng.randf() * 0.8) / n, rng.randf())
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(s)
			uv.append(c)
			u2.append(k)
		ix.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = u2
	a[Mesh.ARRAY_INDEX] = ix
	var r := ArrayMesh.new()
	# sem compactar: o "lugar" do vértice aqui é sorteio, e os quatro cantos nascem no mesmo ponto
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	malhas[n] = r
	return r


func jeito(d: Dictionary) -> void:
	for k in d:
		m.set_shader_parameter(k, d[k])


func _process(delta: float) -> void:
	if parada:
		# sempre no mesmo lugar: basta aparecer e sumir, sem corte seco
		forca = move_toward(forca, 1.0 if emitting else 0.0, delta * 1.5)
		visible = forca > 0.01
		if not visible:
			return
		t += delta
		po.fill(Vector4(0, 0, 0, forca))
		pr.fill(Vector4(direction.x, direction.y, direction.z, velocidade))
		_manda()
		return
	seca = 0.0 if emitting else seca + delta
	if seca > lifetime + 0.1:
		visible = false
		ps.clear()
		return
	var off := Vector3(mundo.ox, 0, mundo.oz) if mundo else Vector3.ZERO
	var eu := global_position
	t += delta
	var ja := [eu + off, forca if emitting or one_shot else 0.0, direction, velocidade]
	if ps.is_empty():
		visible = true
		acc = 0.0
		for i in N:
			ps.append([ja[0], 0.0, direction, velocidade])
		if one_shot:
			t = 0.0
	if one_shot:
		emitting = false
		ps[0] = ja
	else:
		var passo := lifetime / (N - 2.0)
		acc += delta
		var andou: int = mini(int(acc / passo), N - 1)
		acc = fmod(acc, passo)
		for i in andou:
			ps.pop_back()
			ps.insert(1, ja)
		ps[0] = ja
	for i in N:
		var q: Array = ps[i]
		var p: Vector3 = q[0] - off - eu
		po[i] = Vector4(p.x, p.y, p.z, q[1])
		pr[i] = Vector4(q[2].x, q[2].y, q[2].z, q[3])
	_manda()


func _manda() -> void:
	# o relógio dá a volta num número inteiro de vidas, para não perder precisão
	if not one_shot and t > lifetime * 64.0:
		t -= lifetime * 64.0
	m.set_shader_parameter("agora", t)
	m.set_shader_parameter("resto", acc)
	m.set_shader_parameter("onde", po)
	m.set_shader_parameter("rumo", pr)
