extends RefCounted
# Monta uma cena filmada a partir das falas: escolhe os planos, marca o tempo de leitura e quem olha para quem.
# passos:
#   ["f", quem, fala, {opções}]     ["p", pensamento, {opções}]     ["w", segundos, {opções}]
#   ["x", quem, o quê, ...]         acontece já, junto com o próximo passo
#   ["x+", espera, quem, o quê, ...]
# opções: plano ("rosto", "perto", "olho", "ombro", "dois", ou um plano pronto), cara, corpo, olha, dura, fov
var R := {}
var lado := {}           # quem -> [lugar, para onde olha]
var tam := {}
var t := 0.0
var fala_n := 0
var ultimo := ""
var par := {}            # quem -> com quem está falando


static func faz(d: Dictionary) -> Dictionary:
	return load("res://scripts/cena.gd").new()._faz(d)


func _faz(d: Dictionary) -> Dictionary:
	R = d.duplicate()
	R["boca"] = ""
	R["legenda"] = true
	R["texto"] = {}
	R["tempo"] = {}
	R["fatos"] = []
	R["planos"] = []
	R["marcos"] = []
	for k in d["gente"]:
		var g: Array = d["gente"][k]
		lado[k] = [g[1], g[2]]
		tam[k] = d.get("tam", {}).get(k, 1.0)
	for e in d["passos"]:
		match e[0]:
			"x":
				_x(t, e.slice(1))
			"x+":
				_x(t + e[1], e.slice(2))
			"w":
				var o: Dictionary = e[2] if e.size() > 2 else {}
				_ops(o)
				if o.has("plano"):
					_plano(o["plano"], o.get("quem", ultimo), o)
				t += e[1]
			"f":
				_fala(e[1], e[2], e[3] if e.size() > 3 else {})
			"b":
				# espera o toque da pessoa ("para": espera ela parar de tocar)
				if not R.has("botoes"):
					R["botoes"] = []
				# "segura": segurar o botão por tantos segundos
				R["botoes"].append([t, e[1] if e.size() > 1 else "bate", e[2] if e.size() > 2 else 0.0])
				t += 0.02
			"p":
				_pensa(e[1], e[2] if e.size() > 2 else {})
	R["dura"] = t + 1.0
	return R


func _x(at: float, e: Array) -> void:
	var v: Array = [at]
	v.append_array(e)
	R["fatos"].append(v)
	# a câmera acompanha quem mudou de lugar
	if e[1] == "poe":
		lado[e[0]] = [e[2], e[3]]
	elif e[1] == "vai":
		lado[e[0]][0] = e[2]
	elif e[1] == "vira":
		lado[e[0]][1] = e[2]


func _ops(o: Dictionary, k := "") -> void:
	if k != "" and o.has("cara"):
		_x(t, [k, "cara", o["cara"], o.get("vel", 7.0)])
	if k != "" and o.has("olha"):
		_x(t, [k, "olha", o["olha"]])
	if k != "" and o.has("cabeca"):
		_x(t, [k, "cabeca", o["cabeca"]])


func _le(s: String) -> float:
	return 0.95 + s.length() / 15.5


func _fala(k: String, s: String, o: Dictionary) -> void:
	fala_n += 1
	var id := "f%d" % fala_n
	R["texto"][id] = s
	_ops(o, k)
	if o.has("corpo"):
		_x(t, [k, "corpo", o["corpo"], o.get("ritmo", 0.9), 0.35])
	_plano(o.get("plano", _escolhe(k)), k, o)
	R["marcos"].append(t)
	var dura: float = o.get("dura", _le(s))
	R["tempo"][id] = dura + 0.2
	_x(t + 0.22, [k, "fala", id])
	t += dura + 0.38
	if o.has("corpo") and o.get("volta", true):
		_x(t, [k, "corpo", o.get("base", "g/calm"), 1.0, 0.6])
	ultimo = k


func _pensa(s: String, o: Dictionary) -> void:
	fala_n += 1
	var id := "f%d" % fala_n
	R["texto"][id] = s
	_ops(o, "j")
	_plano(o.get("plano", "olho"), "j", o)
	R["marcos"].append(t)
	var dura: float = o.get("dura", _le(s))
	R["tempo"][id] = dura + 0.2
	_x(t + 0.15, ["j", "pensa", id])
	t += dura + 0.35
	ultimo = "j"


# campo e contracampo: abre com os dois, depois rosto de quem fala, e de vez em quando por cima do ombro
func _escolhe(k: String) -> String:
	if fala_n == 1:
		return "dois"
	if k == ultimo:
		return "perto"
	return ["rosto", "ombro", "rosto", "rosto", "ombro"][fala_n % 5]


func _outro(k: String) -> String:
	var best := ""
	var far := 99.0
	for q in lado:
		if q == k:
			continue
		var d: float = (lado[q][0] as Vector3).distance_to(lado[k][0])
		if q == ultimo:
			d *= 0.3
		if d < far:
			far = d
			best = q
	return best


func _plano(p, k: String, o: Dictionary) -> void:
	var v: Dictionary
	if p is Dictionary:
		v = p.duplicate()
	else:
		if k == "" or not lado.has(k):
			k = lado.keys()[0]
		var y: float = lado[k][1]
		var f := Vector3(-sin(y), 0, -cos(y))
		var s: float = tam[k]
		# a câmera nunca cruza a linha: fica sempre do lado de cá
		var dir := (f * 0.80 + Vector3(0, 0, 0.68)).normalized() if f.z > -0.75 else Vector3(0.62, 0, 0.78)
		match p:
			"dois":
				var q := _outro(k)
				# medido a partir da cabeça de quem fala: serve para herói baixo e para gigante
				var a: Vector3 = lado[k][0]
				var b: Vector3 = lado[q][0] if q != "" else a
				var m := (b - a) * 0.5
				var w: float = maxf(1.0, a.distance_to(b))
				var dy: float = -0.20 - 0.75 * maxf(0.0, tam[k] - tam.get(q, 1.0))
				v = {"de": k, "cam": m + Vector3(-0.25, dy + 0.14, 1.75 + w * 1.30), "cam2": m + Vector3(0.05, dy + 0.12, 1.62 + w * 1.22), "alvo": k, "fora": m + Vector3(0, dy, 0), "fov": 34.0, "foco": k, "abre": 0.7}
			"ombro":
				var q := _outro(k)
				var g: Vector3 = (lado[k][0] - lado[q][0]) * Vector3(1, 0, 1)
				g = g.normalized() if g.length() > 0.1 else -f
				v = {"de": q, "cam": -g * 0.55 * tam[q] + Vector3(0, 0.16, 0.52), "alvo": k, "fora": Vector3(0, -0.04, 0), "fov": 27.0, "abre": 1.1}
			"olho":
				v = {"de": k, "cam": dir * 0.68 * s + Vector3(0, -0.10 * s, 0), "cam2": dir * 0.60 * s + Vector3(0, -0.09 * s, 0), "alvo": k, "fora": Vector3(0, -0.015 * s, 0), "fov": 21.0, "abre": 1.5, "mao": 0.0005}
			"perto":
				v = {"de": k, "cam": dir * 1.02 * s + Vector3(0, -0.02, 0), "cam2": dir * 0.94 * s + Vector3(0, -0.02, 0), "alvo": k, "fora": Vector3(0, -0.02, 0), "fov": 23.0, "abre": 1.4}
			"corpo":
				var c: Vector3 = lado[k][0]
				v = {"de": "", "cam": c + dir * 3.4 * s + Vector3(0, 1.2 * s, 0), "cam2": c + dir * 3.1 * s + Vector3(0, 1.2 * s, 0), "alvo": "", "fora": c + Vector3(0, 0.95 * s, 0), "fov": 34.0, "foco": k, "abre": 0.7}
			_:
				v = {"de": k, "cam": dir * 1.38 * s + Vector3(0, 0.03, 0), "cam2": dir * 1.28 * s + Vector3(0, 0.02, 0), "alvo": k, "fora": Vector3(0, -0.06 * s, 0), "fov": 26.0, "abre": 1.2}
	if o.has("fov"):
		v["fov"] = o["fov"]
	v["t"] = t
	if not R["planos"].is_empty() and R["planos"][-1]["t"] == t:
		R["planos"].pop_back()
	R["planos"].append(v)
