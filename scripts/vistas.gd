extends RefCounted
# VÁRIOS LUGARES PRONTOS AO MESMO TEMPO, para a câmera pular de um para o outro sem esperar (a abertura usa).
# O jogo comum só guarda o chão em volta de quem joga. Aqui cada vista guarda os blocos que a câmera dela enxerga,
# tudo na mesma origem: nada é mudado de lugar na hora do corte, só se mostra um e se esconde o outro.
# `world.vistas = este` liga; com isso ligado o mundo não joga fora nem pede mais nada sozinho.
var w
var l: Array = []           # {"a": lugar no mapa, "olha": para onde a câmera olha, "r": raio em blocos, "anel": quem tem os morros de longe}
var aneis: Array = []       # {"a", "mid", "mid_c", "far", "far_c", "bosque"}
var pedido := {}            # bloco -> número da vista
var i := -1
var indo := []              # [anel, "mid" ou "far"] sendo feito agora


func _init(world) -> void:
	w = world


func anel(a: Vector2) -> int:
	aneis.append({"a": a, "mid": null, "far": null})
	return aneis.size() - 1


func poe(a: Vector2, olha: Vector2, r: int, qual: int) -> int:
	var c := Vector2i(int(floor(a.x / w.CHUNK)), int(floor(a.y / w.CHUNK)))
	var q := []
	var u := olha.normalized()
	for n in r + 1:
		for dz in range(-n, n + 1):
			for dx in range(-n, n + 1):
				if maxi(absi(dx), absi(dz)) != n:
					continue
				var k := c + Vector2i(dx, dz)
				var d: Vector2 = (Vector2(k) + Vector2(0.5, 0.5)) * w.CHUNK - a
				if n == 0 or d.dot(u) > -40.0 - 0.15 * d.length() and absf(d.dot(u.orthogonal())) < 130.0 + 0.62 * maxf(d.dot(u), 0.0):
					q.append(k)
					if not pedido.has(k):
						pedido[k] = l.size()
	l.append({"a": a, "c": c, "r": r, "k": q, "anel": qual})
	return l.size() - 1


func pronta(n: int) -> bool:
	var v: Dictionary = l[n]
	if aneis[v["anel"]]["mid"] == null:
		return false
	for k in v["k"]:
		if not w.chunks.has(k):
			return false
	return true


func falta() -> int:
	var n := 0
	for k in pedido:
		if not w.chunks.has(k):
			n += 1
	return n


func vai(n: int) -> void:
	i = n
	var v: Dictionary = l[n]
	var dela := {}
	for k in v["k"]:
		dela[k] = true
	for k in w.chunks:
		w.chunks[k].visible = dela.has(k)
	_poe_anel(aneis[v["anel"]])
	w.full = v["r"]
	w._solids(v["c"])
	w._furo(v["c"])
	w.perto_t = 0.0
	w.perto_c = Vector3(INF, INF, INF)


func _poe_anel(a: Dictionary) -> void:
	if a["mid"] != null and w.mid_mesh.mesh != a["mid"]:
		w.mid_center = a["mid_c"]
		w.mid_mesh.mesh = a["mid"]
		w.mid_mesh.position = Vector3(w.mid_center.x - w.ox, 0, w.mid_center.y - w.oz)
	if a["far"] != null and w.far_mesh.mesh != a["far"]:
		w.far_center = a["far_c"]
		w.far_mesh.mesh = a["far"]
		w.far_mesh.position = Vector3(w.far_center.x - w.ox, 0, w.far_center.y - w.oz)
		w._planta_bosque(a["bosque"])


# um pouco por quadro
func passo() -> void:
	w.lock.lock()
	var r: Dictionary = w.ready_list.pop_front() if not w.ready_list.is_empty() else {}
	var fr: Dictionary = w.far_result
	var mr: Dictionary = w.mid_result
	w.far_result = {}
	w.mid_result = {}
	w.lock.unlock()
	if not r.is_empty():
		var k: Vector2i = r["k"]
		if w.pending.has(k):
			WorkerThreadPool.wait_for_task_completion(w.pending[k])
			w.pending.erase(k)
		if r["ep"] == w.epoch and not w.chunks.has(k) and pedido.has(k):
			w._commit(r)
			w.chunks[k].visible = i >= 0 and l[i]["k"].has(k)
	for q in [[mr, "mid"], [fr, "far"]]:
		if (q[0] as Dictionary).is_empty():
			continue
		var t: String = q[1] + "_task"
		if w.get(t) >= 0:
			WorkerThreadPool.wait_for_task_completion(w.get(t))
			w.set(t, -1)
		if q[0]["ep"] == w.epoch and not indo.is_empty() and indo[1] == q[1]:
			var a: Dictionary = aneis[indo[0]]
			a[q[1]] = w._to_mesh(q[0]["arr"])
			a[q[1] + "_c"] = q[0]["c"]
			if q[1] == "far":
				a["bosque"] = q[0]["bosque"]
			if i >= 0 and l[i]["anel"] == indo[0]:
				_poe_anel(a)
		indo = []
	# um anel por vez; os blocos vão junto, nos outros fios
	if indo.is_empty() and w.mid_task < 0 and w.far_task < 0:
		for n in aneis.size():
			for q in ["mid", "far"]:
				if aneis[n][q] == null and indo.is_empty():
					indo = [n, q]
					var a: Vector2 = aneis[n]["a"]
					if q == "mid":
						w.mid_task = WorkerThreadPool.add_task(w._build_ring.bind(snappedf(a.x, w.MID_CELL), snappedf(a.y, w.MID_CELL), w.epoch, w.MID_CELL, w.MID_N, 1.6, 0.05, true))
					else:
						w.far_task = WorkerThreadPool.add_task(w._build_ring.bind(snappedf(a.x, w.FAR_CELL), snappedf(a.y, w.FAR_CELL), w.epoch, w.FAR_CELL, w.FAR_N, 14.0, 0.02, false))
	if w.pending.size() < 3:
		for k in pedido:
			if not w.chunks.has(k) and not w.pending.has(k):
				w.pending[k] = WorkerThreadPool.add_task(w._build_chunk.bind(k, w.epoch))
				if w.pending.size() >= 3:
					break
