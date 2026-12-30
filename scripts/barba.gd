extends RefCounted
# Pelo tem volume: cada mecha sai de um ponto da pele, cai com o próprio peso e termina em ponta.
# Tipos iguais aos da criação: 2 cavanhaque, 3 cheia, 4 bigode. ("Por fazer" é rente, continua pintada.)
static var prontas := {}
static var do_zero := false      # só para gravar de novo (tools/pelos.gd)


# os fios já vêm prontos em arquivo: criar na hora parava o jogo quando alguém barbudo chegava perto
static func _gravado(ch: String) -> bool:
	var c := "res://models/anime/pelo_%s.res" % ch
	if not do_zero and ResourceLoader.exists(c):
		prontas[ch] = load(c)
	return prontas.has(ch)


# quanto de barba existe neste ponto (0 a 1), e que pedaço é: 0 rosto, 1 queixo, 2 bigode
static func _zona(tipo: int, p: Vector3) -> Vector2:
	var ax := absf(p.x)
	var by := 1.5975 - 0.10 * maxf(ax - 0.010, 0.0)
	var big := 1.0 if ax > 0.0015 and ax < 0.026 and absf(p.y - by) < 0.0042 and p.z > 0.03 else 0.0
	if tipo == 4:
		return Vector2(big, 2)
	if big > 0.0 and tipo == 3:
		return Vector2(1, 2)
	# a boca fica livre, e uma nesga de pele embaixo do lábio
	if ax < 0.024 and p.y > 1.5795 and p.z > 0.02:
		return Vector2.ZERO
	var queixo := ax < 0.026 and p.y < 1.579 and p.z > 0.018
	if tipo == 2:
		return Vector2(1.0 if ax < 0.021 and queixo else 0.0, 1)
	if queixo:
		return Vector2(1, 1)
	# maxilar e costeleta: a linha de cima desce da frente da orelha até o canto da boca
	var topo := lerpf(1.594, 1.654, smoothstep(0.044, 0.012, p.z))
	if ax > 0.022 and p.y < topo and p.z > -0.034 and not (ax > 0.0805 and p.y > 1.598):
		return Vector2(1.0 if p.y > 1.5455 else 0.0, 0)
	return Vector2.ZERO


static func malha(rosto: ArrayMesh, tipo: int, nome: String) -> ArrayMesh:
	var ch := "%s%d" % [nome, tipo]
	if prontas.has(ch) or _gravado(ch):
		return prontas[ch]
	var a: Array = rosto.surface_get_arrays(0)
	var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + tipo
	# espalha raízes pela pele, sem duas no mesmo lugar
	var raizes: Array = []
	var casas := {}
	for t in range(0, I.size(), 3):
		var A := V[I[t]]
		var B := V[I[t + 1]]
		var C := V[I[t + 2]]
		if minf(A.y, minf(B.y, C.y)) > 1.66 or maxf(A.z, maxf(B.z, C.z)) < -0.04:
			continue
		var area := (B - A).cross(C - A).length() * 0.5
		for k in int(ceil(area * 700000.0)):
			var r1 := sqrt(rng.randf())
			var r2 := rng.randf()
			var w := Vector3(1.0 - r1, r1 * (1.0 - r2), r1 * r2)
			var p := A * w.x + B * w.y + C * w.z
			var z := _zona(tipo, p)
			if z.x <= 0.0:
				continue
			var gap: float = 0.0029 if z.y == 2.0 else 0.0044
			var c := Vector3i((p / 0.005).floor())
			var perto := false
			for x in range(-1, 2):
				for y in range(-1, 2):
					for q in range(-1, 2):
						for o in casas.get(c + Vector3i(x, y, q), []):
							if o.distance_to(p) < gap:
								perto = true
			if perto:
				continue
			if not casas.has(c):
				casas[c] = []
			casas[c].append(p)
			var id: int = I[t] if w.x >= w.y and w.x >= w.z else (I[t + 1] if w.y >= w.z else I[t + 2])
			raizes.append([p, (N[I[t]] * w.x + N[I[t + 1]] * w.y + N[I[t + 2]] * w.z).normalized(), id, int(z.y)])
	var T := []
	T.resize(Mesh.ARRAY_MAX)
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	var o2 := PackedVector2Array()
	var oc := PackedFloat32Array()
	var oi := PackedInt32Array()
	for R in raizes:
		var p: Vector3 = R[0]
		var n: Vector3 = R[1]
		var sg := signf(p.x)
		var ax := absf(p.x)
		var comp := 0.0
		var larg := 0.0
		var cai := Vector3.DOWN
		var solta := 0.42           # quanto a mecha descola da pele
		match R[3]:
			2:
				# nasce embaixo do nariz e vai para o canto da boca
				cai = Vector3(sg * (0.55 + ax * 34.0), -0.55 - ax * 14.0, 0.05)
				comp = lerpf(0.0062, 0.0105, smoothstep(0.004, 0.022, ax))
				larg = 0.0021
				solta = 0.34
			1:
				cai = Vector3(-p.x * 9.0, -1.0, 0.22)
				comp = lerpf(0.0105, 0.0195, smoothstep(1.578, 1.556, p.y)) * lerpf(1.0, 0.72, smoothstep(0.008, 0.026, ax))
				larg = 0.0036
			_:
				cai = Vector3(-sg * 0.10, -1.0, 0.05 + lerpf(0.42, 0.12, smoothstep(0.03, 0.07, ax)))
				comp = lerpf(0.0085, 0.0165, smoothstep(1.640, 1.565, p.y))
				larg = lerpf(0.0024, 0.0032, smoothstep(1.640, 1.575, p.y))
				solta = 0.24
		comp *= rng.randf_range(0.70, 1.35)
		larg *= rng.randf_range(0.85, 1.2)
		cai = cai.normalized()
		var tg := cai - n * cai.dot(n)
		tg = (tg if tg.length() > 0.25 else tg + Vector3(0, 0, 0.5)).normalized()
		tg = (tg + n.cross(tg) * rng.randf_range(-0.34, 0.34)).normalized()
		var d0 := (tg + n * solta).normalized()
		var lado := d0.cross(n).normalized()
		var b0 := ov.size()
		var sorte := rng.randf()
		# quatro lados, três anéis e a ponta
		for an in [[0.0, 0.80, -0.0012], [0.36, 1.0, 0.0], [0.70, 0.66, 0.0], [1.0, 0.0, 0.0]]:
			var s: float = an[0]
			var meio: Vector3 = p + n * float(an[2]) + d0 * comp * s + (cai * 0.42 - n * solta * 0.55) * comp * s * s
			var eixo := (d0 + (cai * 0.84 - n * solta * 1.1) * s).normalized()
			var cima := lado.cross(eixo).normalized()
			if cima.dot(n) < 0.0:
				cima = -cima
			var g: float = larg * float(an[1])
			for q in ([[1, 0], [0, 1], [-1, 0], [0, -1]] if g > 0.0 else [[0, 0]]):
				ov.append(meio + lado * g * 0.5 * float(q[0]) + cima * g * 0.30 * float(q[1]))
				on.append((lado * float(q[0]) * 0.7 + cima * float(q[1]) + n * 0.45).normalized() if g > 0.0 else (eixo + n * 0.5).normalized())
				ou.append(Vector2(sorte, s))
				o2.append(Vector2(R[2], 0))
				oc.append_array([p.x, p.y, p.z])
		for k in 2:
			for q in 4:
				var i0 := b0 + k * 4 + q
				var i1 := b0 + k * 4 + (q + 1) % 4
				oi.append_array([i0, i1, i0 + 4, i1, i1 + 4, i0 + 4])
		for q in 4:
			oi.append_array([b0 + 8 + q, b0 + 8 + (q + 1) % 4, b0 + 12])
	if ov.is_empty():
		return null
	# as quatro faces têm que olhar para fora: confere uma e vira tudo se preciso
	for t in range(0, oi.size(), 3):
		var fc := (ov[oi[t + 1]] - ov[oi[t]]).cross(ov[oi[t + 2]] - ov[oi[t]])
		var base: int = (oi[t] / 13) * 13
		var eixo_m := (ov[base] + ov[base + 1] + ov[base + 2] + ov[base + 3]) * 0.25
		eixo_m = eixo_m.lerp(ov[base + 12], clampf(ou[oi[t]].y + 0.12, 0.0, 1.0))
		if fc.dot((ov[oi[t]] + ov[oi[t + 1]] + ov[oi[t + 2]]) / 3.0 - eixo_m) > 0.0:       # no Godot a frente é a do relógio
			var tr := oi[t + 1]
			oi[t + 1] = oi[t + 2]
			oi[t + 2] = tr
	T[Mesh.ARRAY_VERTEX] = ov
	T[Mesh.ARRAY_NORMAL] = on
	T[Mesh.ARRAY_TEX_UV] = ou
	T[Mesh.ARRAY_TEX_UV2] = o2
	T[Mesh.ARRAY_CUSTOM0] = oc
	T[Mesh.ARRAY_INDEX] = oi
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, T, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	prontas[ch] = m
	return m


# cabelo raspado: fios curtos deitados no couro, do redemoinho para fora. Vai do rosto até a nuca, por isso junta duas malhas
static func raspado(rosto: ArrayMesh, corpo: ArrayMesh, nome: String) -> ArrayMesh:
	var ch := nome + "raspa"
	if prontas.has(ch) or _gravado(ch):
		return prontas[ch]
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	var casas := {}
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	var o2 := PackedVector2Array()
	var oc := PackedFloat32Array()
	var oi := PackedInt32Array()
	var redemoinho := Vector3(0.012, 1.80, -0.060)
	for fonte in 2:
		var M: ArrayMesh = [rosto, corpo][fonte]
		for sf in M.get_surface_count():
			if M.surface_get_name(sf) != ["pele", "colo"][fonte]:
				continue
			var a: Array = M.surface_get_arrays(sf)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, I.size(), 3):
				var A := V[I[t]]
				var B := V[I[t + 1]]
				var C := V[I[t + 2]]
				if maxf(A.y, maxf(B.y, C.y)) < 1.59:
					continue
				for k in int(ceil((B - A).cross(C - A).length() * 0.5 * 420000.0)):
					var r1 := sqrt(rng.randf())
					var r2 := rng.randf()
					var w := Vector3(1.0 - r1, r1 * (1.0 - r2), r1 * r2)
					var p := A * w.x + B * w.y + C * w.z
					var ax := absf(p.x)
					var hl := lerpf(1.705, 1.748, smoothstep(0.0, 0.055, p.z)) + 0.10 * maxf(ax - 0.045, 0.0) if p.z > 0.0 else lerpf(1.592, 1.705, smoothstep(-0.050, 0.0, p.z))
					if p.y < hl + 0.002 or (ax > 0.079 and p.y < 1.695 and p.z > -0.078) or (p.y < 1.650 and p.z > -0.062):
						continue
					var c := Vector3i((p / 0.008).floor())
					var perto := false
					for x in range(-1, 2):
						for y in range(-1, 2):
							for q in range(-1, 2):
								for o in casas.get(c + Vector3i(x, y, q), []):
									perto = perto or o.distance_to(p) < 0.0051
					if perto:
						continue
					if not casas.has(c):
						casas[c] = []
					casas[c].append(p)
					var n := (N[I[t]] * w.x + N[I[t + 1]] * w.y + N[I[t + 2]] * w.z).normalized()
					var fora := p - redemoinho
					var tg := (fora - n * fora.dot(n)).normalized()
					tg = (tg + n.cross(tg) * rng.randf_range(-0.35, 0.35)).normalized()
					var d0 := (tg + n * 0.20).normalized()
					var lado := d0.cross(n).normalized()
					var L := rng.randf_range(0.0095, 0.0150)
					var g := rng.randf_range(0.0015, 0.0021)
					var b0 := ov.size()
					var sorte := rng.randf()
					var id := float(I[t]) if fonte == 0 else -1.0
					for an in [[0.0, 0.7, -0.0014], [0.45, 1.0, 0.0010], [1.0, 0.0, 0.0002]]:
						var meio: Vector3 = p + n * float(an[2]) + d0 * L * float(an[0]) - n * 0.24 * L * float(an[0]) * float(an[0])
						for q in ([-1.0, 0.0, 1.0] if float(an[1]) > 0.0 else [0.0]):
							ov.append(meio + lado * g * float(an[1]) * q + n * (0.0013 if q == 0.0 and float(an[1]) > 0.0 else 0.0))
							on.append((n + lado * q * 0.35 + tg * 0.10).normalized())
							ou.append(Vector2(sorte, an[0]))
							o2.append(Vector2(id, 0))
							oc.append_array([p.x, p.y, p.z])
					for f3 in [[0, 1, 3], [1, 4, 3], [1, 2, 4], [2, 5, 4], [3, 4, 6], [4, 5, 6]]:
						var q0: int = b0 + f3[0]
						var q1: int = b0 + f3[1]
						var q2: int = b0 + f3[2]
						if (ov[q1] - ov[q0]).cross(ov[q2] - ov[q0]).dot(n) > 0.0:
							var tr := q1
							q1 = q2
							q2 = tr
						oi.append_array([q0, q1, q2])
	var T := []
	T.resize(Mesh.ARRAY_MAX)
	T[Mesh.ARRAY_VERTEX] = ov
	T[Mesh.ARRAY_NORMAL] = on
	T[Mesh.ARRAY_TEX_UV] = ou
	T[Mesh.ARRAY_TEX_UV2] = o2
	T[Mesh.ARRAY_CUSTOM0] = oc
	T[Mesh.ARRAY_INDEX] = oi
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, T, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	prontas[ch] = m
	return m
