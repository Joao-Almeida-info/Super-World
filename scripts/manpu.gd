extends Node3D
# Sinais de anime presos na cabeça de alguém. Tudo opaco, para a lente da cena enxergar.
var live: Array = []      # [nó, material, tipo, idade, dura, origem, dados]
static var quad: QuadMesh


func _card(tipo: int, at: Vector3, size: float, dura: float, data := {}) -> Node3D:
	if quad == null:
		quad = QuadMesh.new()
		quad.size = Vector2(1, 1)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/manpu.gdshader")
	m.set_shader_parameter("tipo", tipo)
	var n := MeshInstance3D.new()
	n.mesh = quad
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = at
	n.scale = Vector3.ONE * 0.001
	add_child(n)
	data["size"] = size
	live.append([n, m, tipo, 0.0, dura, at, data])
	return n


func faz(nome: String, lado := 1.0) -> void:
	match nome:
		"gota":
			_card(0, Vector3(0.098 * lado, 1.775, 0.062), 0.052, 1.7, {"cai": 0.075})
		"gotona":
			_card(0, Vector3(0.115 * lado, 1.86, 0.03), 0.105, 2.2, {"cai": 0.05})
		"veia":
			_card(1, Vector3(0.082 * lado, 1.835, 0.085), 0.072, 1.9, {"pulsa": true})
		"brilho":
			for i in 7:
				var a := TAU * i / 7.0 + 0.4
				_card(2, Vector3(cos(a) * 0.23, 1.72 + sin(a) * 0.19, 0.02), 0.075 + 0.030 * (i % 3), 1.6, {"espera": 0.07 * i})
		"flores":
			for i in 8:
				var a := TAU * i / 8.0
				_card(4, Vector3(cos(a) * 0.27, 1.72 + sin(a) * 0.23, -0.04), 0.062 + 0.02 * (i % 2), 2.6, {"espera": 0.05 * i, "gira": 0.8})
		"suspiro":
			_card(3, Vector3(0.0, 1.605, 0.155), 0.085, 1.5, {"sopra": Vector3(0.02, -0.05, 0.22)})
		"contas":
			var tx := ["2.314", "+ 1 porta", "112", "x 365", "÷ 2", "= ?", "%", "π"]
			for i in tx.size():
				var l := Label3D.new()
				l.text = tx[i]
				l.font_size = 60
				l.outline_size = 16
				l.pixel_size = 0.00072
				l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
				l.modulate = Color(1.0, 0.95, 0.72)
				l.outline_modulate = Color(0.10, 0.07, 0.16)
				add_child(l)
				live.append([l, null, 9, 0.0, 1.55, Vector3(0, 1.74, 0), {"size": 1.0, "roda": TAU * i / tx.size(), "espera": 0.05 * i}])


func _process(delta: float) -> void:
	for i in range(live.size() - 1, -1, -1):
		var q: Array = live[i]
		var x: Dictionary = q[6]
		q[3] += delta
		var t: float = q[3] - float(x.get("espera", 0.0))
		if t > q[4]:
			q[0].queue_free()
			live.remove_at(i)
			continue
		if t < 0.0:
			continue
		var u: float = t / q[4]
		# entra com estalo: passa do tamanho e volta
		var pop: float = 1.0 + 0.45 * exp(-t * 9.0) * cos(t * 30.0) - exp(-t * 26.0) * 1.45
		var out: float = 1.0 - smoothstep(0.86, 1.0, u)
		var s: float = maxf(0.001, float(x["size"]) * pop * out)
		var at: Vector3 = q[5]
		if x.has("cai"):
			at.y -= float(x["cai"]) * u * u
		if x.has("sopra"):
			at += (x["sopra"] as Vector3) * (1.0 - pow(1.0 - u, 2.0))
			s *= 0.6 + 0.9 * u
		if x.has("pulsa"):
			s *= 1.0 + 0.14 * maxf(0.0, sin(t * 16.0))
		if q[2] == 2:
			s *= 0.75 + 0.35 * sin(t * 9.0 + i)
		if x.has("roda"):
			var a: float = float(x["roda"]) + t * 1.9
			at += Vector3(cos(a) * 0.25, 0.10 + 0.03 * sin(a * 2.0 + t * 3.0), sin(a) * 0.20)
		q[0].position = at
		q[0].scale = Vector3.ONE * s
		if q[1]:
			q[1].set_shader_parameter("k", u)
			if x.has("gira"):
				q[1].set_shader_parameter("gira", t * float(x["gira"]))
