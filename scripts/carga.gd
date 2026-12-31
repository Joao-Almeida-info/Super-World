extends Node3D
# A ESFERA QUE CARREGA A ONDA, entre as duas mãos. Cresce, puxa a energia do ar para dentro, treme; no fim aperta (é o aviso) e a onda sai dela.
const L = preload("res://scripts/luz_ki.gd")
var de                      # quem carrega
var cor := Color.WHITE
var dura := 0.55
var t := 0.0
var miolo: MeshInstance3D
var cl: MeshInstance3D
var fa: MultiMeshInstance3D


static func nova(dono: Node3D, c: Color, tempo: float) -> Node3D:
	var o = new()
	o.de = dono
	o.cor = c
	o.dura = tempo
	dono.get_parent().add_child(o)
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 20
	s.rings = 10
	o.miolo = L.no(s, L.tinta("onda", {"tint": c, "bands": 2.0, "speed": 1.6}))
	o.cl = L.clarao(c, 1.0, 1.0, 0.7, false)
	var li := []
	for i in 34:
		li.append([Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * randf_range(0.9, 2.0), randf_range(0.012, 0.026)])
	o.fa = L.faiscas(li, c, 0.42, true)
	for x in [o.miolo, o.cl, o.fa]:
		o.add_child(x)
	o._process(0.0)
	return o


func _process(delta: float) -> void:
	t += delta
	if not is_instance_valid(de) or de.dead or t > dura or de.get("action") != "beam" and (de.get("move") != "onda" or de.get("state") != "windup"):
		queue_free()
		return
	global_position = (de.bone_at("hand_l") + de.bone_at("hand_r")) * 0.5
	var k := clampf(t / dura, 0.0, 1.0)
	# cresce com pressa no começo, passa do ponto, e nos últimos 60 ms aperta
	var tam := 0.30 * (1.0 - pow(1.0 - k, 2.4)) * (1.0 + 0.07 * sin(t * 61.0)) * (1.0 - 0.72 * smoothstep(0.90, 1.0, k)) + 0.02
	miolo.scale = Vector3.ONE * tam
	miolo.rotation += Vector3(3.1, 5.3, 0.7) * delta
	cl.scale = Vector3.ONE * (0.55 + 1.35 * k)
	fa.material_override.set_shader_parameter("tempo", t)
	fa.scale = Vector3.ONE * (1.0 - 0.35 * k)
