extends MeshInstance3D
# Pano solto de verdade: pontos com peso, presos no corpo, que batem nas pernas e no tronco.
# A conta é feita em volta do lutador (sem depender da posição no mundo) e desenhada pelo shader.
const SHADER = preload("res://shaders/pano.gdshader")
static var grids := {}

var f                       # lutador
var bone := -1
var rest_inv := Transform3D.IDENTITY
var gw := 2
var gh := 2
var ring := false
var rest := PackedVector3Array()   # posição de descanso, no espaço do osso
var q := PackedVector3Array()
var old := PackedVector3Array()
var len_v := PackedFloat32Array()
var len_h := PackedFloat32Array()
var stiff := 0.05
var light := 1.0            # 1 = tecido leve, voa mais
var legs := true
var chest := false
var side := 0.0             # -1 fica sempre atrás do corpo, 1 sempre na frente
var wall := 0.0             # distância mínima até o meio do corpo
var roof := 9.0             # altura que nunca passa
var shrink := 0.55          # quanto pode franzir de lado
var pin: Array = []        # parte presa com os pesos da pele: [ossos, pesos, pontos] de cada ponto
var pin_x: Array = []
var fix := 1               # fileiras presas
var pad := 0.0             # folga a mais por cima da calça e da saia
var fresh := true
var mat := ShaderMaterial.new()


# rows[j][i]: grade de pontos no espaço do modelo em repouso; a linha 0 fica presa
func setup(fighter, bone_name: String, rows: Array, closed: bool, color: Color, trim: Color, slit := 0.0) -> void:
	f = fighter
	bone = f.skeleton.find_bone(bone_name)
	gh = rows.size()
	gw = rows[0].size()
	ring = closed
	var inv: Transform3D = f.skeleton.get_bone_global_rest(bone).affine_inverse()
	rest_inv = inv
	for j in gh:
		for i in gw:
			rest.append(inv * rows[j][i])
			len_v.append(rows[j][i].distance_to(rows[j - 1][i]) if j > 0 else 0.0)
			len_h.append(rows[j][i].distance_to(rows[j][(i + 1) % gw]))
	q.resize(rest.size())
	old.resize(rest.size())
	mat.shader = SHADER
	mat.set_shader_parameter("gw", gw)
	mat.set_shader_parameter("gh", gh)
	mat.set_shader_parameter("ring", ring)
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("trim", trim)
	mat.set_shader_parameter("slit", slit)
	material_override = mat
	mesh = _grid(gw * (4 if gw > 2 else 3), gh * 3)
	custom_aabb = AABB(Vector3(-2, -1.5, -2), Vector3(4, 4.5, 4))


static func _grid(nx: int, ny: int) -> ArrayMesh:
	var k := Vector2i(nx, ny)
	if grids.has(k):
		return grids[k]
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for y in ny + 1:
		for x in nx + 1:
			u.append(Vector2(float(x) / nx, float(y) / ny))
			v.append(Vector3(x, y, 0) * 0.01)
			n.append(Vector3.BACK)
			if x < nx and y < ny:
				var a := y * (nx + 1) + x
				idx.append_array([a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	A[Mesh.ARRAY_TEX_UV] = u
	A[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	grids[k] = m
	return m


# caps: cápsulas do corpo [a, b, raio] em volta do lutador
# air: ar que passa pelo lutador; push: tranco de quando ele acelera ou freia; gust: fase das ondas
# O ar só empurra a FACE do pano (força na normal), como em tecido de verdade: quando ele se
# alinha com o vento, para de subir. O peso puxa de volta e o próprio ar freia o balanço.
var dt := 0.0167
var slope := Vector3.UP     # inclinação do chão embaixo do lutador
var twin = null             # outra metade da capa, costurada até a fenda
var sewn := 0
var half := 0.0             # lado desta metade da capa: 1 esquerda, -1 direita, 0 inteira
var span := PackedFloat32Array()    # comprimento máximo até onde está preso


func step(delta: float, caps: Array, air: Vector3, push: Vector3, gust: float, floor_y: float, hang := -9.0, gn := Vector3.UP) -> void:
	slope = gn
	var basis_f: Basis = f.global_transform.basis
	var xf: Transform3D = Transform3D(basis_f, Vector3.ZERO) * f.model.transform * f.skeleton.transform * f.skeleton.get_bone_global_pose(bone)
	# com FPS baixo faz duas contas menores em vez de uma grande, para o pano não endurecer nem explodir
	var n := 2 if delta > 0.024 or fresh else 1
	var was := dt
	dt = clampf(delta / n, 0.004, 0.022)
	if absf(was - dt) > 0.0001:           # mantém a velocidade quando o tempo do quadro muda
		for k in q.size():
			old[k] = q[k] - (q[k] - old[k]) * (dt / was)
	if not pin.is_empty():      # onde cada osso leva a pele do ombro agora
		pin_x.clear()
		var base: Transform3D = Transform3D(basis_f, Vector3.ZERO) * f.model.transform * f.skeleton.transform
		for k in pin.size():
			var p := Vector3.ZERO
			for b in 4:
				var w: float = pin[k][1][b]
				if w > 0.004:
					var id: int = pin[k][0][b]
					p += (base * (f.skeleton.get_bone_global_pose(id) * (f.skeleton.get_bone_global_rest(id).affine_inverse() * pin[k][2]))) * w
			pin_x.append(p)
	for i in n:
		_solve(xf, caps, air, push, gust, floor_y, hang)
	if twin and twin.q.size() == q.size():
		for j in range(fix, sewn):
			var a := j * gw
			var b: int = j * gw + gw - 1
			var m: Vector3 = (q[a] + twin.q[b]) * 0.5
			q[a] = m
			twin.q[b] = m
		twin.send(basis_f)
	# a parte presa acompanha o corpo em todo quadro
	for k in gw * fix:
		q[k] = pin_x[k] if k < pin_x.size() else xf * rest[k]
	_separa()
	send(basis_f)


func _solve(xf: Transform3D, caps: Array, air: Vector3, push: Vector3, gust: float, floor_y: float, hang: float) -> void:
	var total := q.size()
	if span.is_empty():
		for k in total:
			span.append(0.0 if k < gw else span[k - gw] + len_v[k])
	var speed := air.length()
	# acima de um vento forte o peso perde e o pano bate como bandeira
	var bate := smoothstep(6.0, 12.0, speed)
	var weight := Vector3.DOWN * (15.0 - 3.0 * light) * (1.0 - 0.55 * bate) + push
	var catch := 1.3 + 1.0 * light         # quanto o pano pega de vento
	# caindo, o ar vem de baixo e corre rente ao pano: é o atrito que o levanta, não a face
	var sobe := bate * smoothstep(0.35, 0.85, air.y / maxf(speed, 0.01))
	var top := maxf(float(gh - fix), 1.0)
	# velocidade média de cada fileira: o pano balança inteiro, sem torcer como fita
	var mean := PackedVector3Array()
	mean.resize(gh)
	for k in total:
		mean[k / gw] += (q[k] - old[k]) / (dt * gw)
	for k in total:
		var home: Vector3 = pin_x[k] if k < pin_x.size() else xf * rest[k]
		if k < gw * fix or fresh:
			q[k] = home
			old[k] = home
			continue
		var i := k % gw
		var j := k / gw
		var low := float(j - fix + 1) / top
		var p := q[k]
		var v := ((p - old[k]) / dt).lerp(mean[j], 0.3)
		# lado para onde este pedaço do pano está virado
		var l := k - 1 if i > 0 else (k + gw - 1 if ring else k)
		var r := k + 1 if i < gw - 1 else (k - gw + 1 if ring else k)
		var d := k + gw if k + gw < total else k
		var nn := (q[r] - q[l]).cross(q[d] - q[k - gw])
		nn = nn.normalized() if nn.length_squared() > 0.0000001 else Vector3.ZERO
		var rel := air * (0.55 + 0.45 * low) - v
		var acc := weight + nn * rel.dot(nn) * catch + rel * (0.35 + 0.95 * sobe) - v * 0.9
		# ondas compridas que descem pelo pano, maiores na ponta e com mais vento
		acc += nn * sin(gust - j * 0.95 + i * 0.35) * (0.25 + speed * 0.42) * low * (0.5 + light)
		if bate > 0.0:
			# chicotada: ondas curtas correndo da gola para a barra, cada lado num tempo
			acc += nn * (sin(gust * 2.1 - j * 1.55 + i * 0.9) * 30.0 + sin(gust * 3.3 - j * 2.3 - i * 1.4) * 14.0) * bate * low
		old[k] = p
		v = (v + acc * dt).limit_length(9.0 + 5.0 * bate)
		# memória da costura: mais firme perto de onde está presa
		q[k] = (p + v * dt).lerp(home, stiff / float(j))
	fresh = false
	for it in 2:
		for k in range(gw * fix, total):
			var up := q[k - gw]
			var d := q[k] - up
			var l := d.length()
			if l > 0.0001:
				# resiste a dobrar de repente: segue um pouco a direção de cima
				if k >= gw * (fix + 1):
					var dir := (up - q[k - gw * 2]).normalized()
					d = d.lerp(dir * l, 0.022)
					l = maxf(d.length(), 0.0001)
				q[k] = up + d * (len_v[k] / l)
			var i := k % gw
			if ring or i < gw - 1:
				var b := k + 1 if i < gw - 1 else k - gw + 1
				var e := q[b] - q[k]
				var el := e.length()
				var want := clampf(el, len_h[k] * shrink, len_h[k] * 1.06)
				if el > 0.0001 and want != el:
					var c := e * ((el - want) / el * 0.5)
					q[k] += c
					q[b] -= c
	var back_xf := xf * rest_inv
	var back_inv := back_xf.affine_inverse()
	for k in range(gw * fix, total):
		var p := q[k]
		var row := k / gw
		var hit := false
		for c in caps:
			var a: Vector3 = c[0]
			var ab: Vector3 = c[1] - a
			var s := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
			var o := p - (a + ab * s)
			var ol := o.length()
			var rr: float = c[2] + pad * minf(1.0, float(row) * 0.4)
			if c.size() > 3 and half != 0.0:
				# cauda passando pela fenda: esta metade desliza para o seu lado, nunca por cima
				if row >= sewn - 1 and ol < rr + 0.07:
					var ax: Vector3 = f.global_transform.basis.x * -half
					var gone := o.dot(ax)
					if gone < rr:
						p += ax * (rr - gone)
						hit = true
			elif ol < rr and ol > 0.0001:
				p = a + ab * s + o * (rr / ol)
				hit = true
		if side != 0.0:
			# no espaço do corpo: fica do lado dele, não passa por cima de onde está preso nem dá a volta
			var lc := back_inv * p
			# perto dos ombros encosta nas costas; mais embaixo quem segura é o corpo e o peso
			lc.z = minf(lc.z, -wall if row < fix + 2 else -0.07) if side < 0.0 else maxf(lc.z, wall)
			lc.y = minf(lc.y, roof - 0.045 * row)
			var hx := (back_inv * (xf * rest[k])).x
			var solta := (0.05 + 0.035 * row) * (1.0 + 0.9 * bate)
			lc.x = clampf(lc.x, hx - solta, hx + solta)
			p = back_xf * lc
		# nunca mais longe de onde está preso do que o próprio comprimento
		var root := q[k % gw]
		var far := p - root
		if far.length() > span[k]:
			p = root + far.limit_length(span[k])
		# no chão o peso vence: nunca vira prancha
		var lid := root.y - span[k] * hang
		if p.y > lid:
			p.y = lerpf(p.y, lid, 0.4)
		var fy := floor_y - (slope.x * p.x + slope.z * p.z) / maxf(slope.y, 0.3)
		if p.y < fy:
			p.y = fy
			hit = true
		if hit:
			old[k] = old[k].lerp(p, 0.35)   # atrito no corpo
		q[k] = p


func send(basis_f: Basis) -> void:
	var inv := basis_f.inverse()
	var out := PackedVector3Array()
	out.resize(64)
	for k in q.size():
		out[k] = inv * q[k]
	mat.set_shader_parameter("pts", out)


# NADA ATRAVESSA O PANO. Cada coisa do corpo tem um lado: a perna e a espada da cintura ficam por dentro, a espada das costas
# e a lâmina na mão por fora. Para cada pedaço dela, acha a casa do pano que está na mesma direção e leva só ela para o lado certo.
const FORA_PREGA := 0.030      # as pregas do desenho entram e saem isto
func _separa() -> void:
	if chest and side < 0.0:
		_aparta(f.manto_coisas(1.0), false)


# l: [lugar, folga, lado], lado 1 fica por dentro, -1 por fora.
# roda: o pano dá a volta no corpo (manto). Sem roda, ele é uma folha atrás das costas (capa)
func _aparta(l: Array, roda: bool) -> void:
	if fresh or l.is_empty():
		return
	l.sort_custom(func(p1, p2): return p1[2] < p2[2])      # o corpo fala por último: o que vai por cima cede
	var sk: Skeleton3D = f.skeleton
	var base: Transform3D = Transform3D(f.global_transform.basis, Vector3.ZERO) * f.model.transform * sk.transform
	var xf: Transform3D = base * sk.get_bone_global_pose(bone) * rest_inv
	# o eixo do corpo: do peito para o meio das pernas
	var topo: Vector3 = xf * Vector3(0, 1.40, -0.03)
	var pe: Vector3 = (base * sk.get_bone_global_pose(sk.find_bone("calf_l"))).origin.lerp((base * sk.get_bone_global_pose(sk.find_bone("calf_r"))).origin, 0.5)
	var qd: Vector3 = (base * sk.get_bone_global_pose(sk.find_bone("pelvis"))).origin
	var ey: Vector3 = (topo - qd).lerp(qd - pe, 0.5).normalized()
	var ex := (xf.basis.x - ey * xf.basis.x.dot(ey)).normalized()
	var ez := ex.cross(ey)
	var sc := xf.basis.y.length()
	var gw1 := gw * fix
	var total := q.size()
	if roda:
		# o pano não passa pelo meio do corpo: cada ponto fica do lado em que nasceu
		for k in range(gw1, total):
			var m: Vector3 = self.call("molde", k)
			var n := (ex * m.x + ez * (m.z + 0.03)).normalized()
			var d := q[k] - topo
			var falta := 0.15 * sc - (d - ey * d.dot(ey)).dot(n)
			if falta > 0.0:
				q[k] += n * falta
				old[k] += n * falta * 0.85
	else:
		_folha(l, topo, ex, ey, ez, sc, base)
		return
	# cada coisa em volta do eixo: uma vez só, ela não muda enquanto o pano cede
	var n_c := l.size()
	var cy := PackedFloat32Array()
	var ca := PackedFloat32Array()
	var limite := PackedFloat32Array()
	var dirs := PackedVector3Array()
	var ativo := PackedByteArray()
	cy.resize(n_c)
	ca.resize(n_c)
	limite.resize(n_c)
	dirs.resize(n_c)
	ativo.resize(n_c)
	for z in n_c:
		var c: Array = l[z]
		var d: Vector3 = c[0] - topo
		var dx := d.dot(ex)
		var dz := d.dot(ez)
		cy[z] = d.dot(ey)
		var cr := sqrt(dx * dx + dz * dz)
		ativo[z] = 1 if cr >= 0.03 else 0
		ca[z] = atan2(dx, dz)
		dirs[z] = (ex * dx + ez * dz) / maxf(cr, 0.001)
		# longe do corpo o pano faz bico, e a curva dele corta caminho
		var folga: float = c[1] + (FORA_PREGA + 0.07 * smoothstep(0.28, 0.60, cr) * smoothstep(0.1, -0.1, dz)) * sc
		limite[z] = cr + folga if c[2] > 0 else cr - folga
	# com a espada por cima, o cotovelo que vai para trás não levanta o pano além dela
	for z in n_c:
		if l[z][2] > 0:
			for w in n_c:
				if l[w][2] >= 0:
					break          # os de fora vêm primeiro na lista
				if absf(cy[z] - cy[w]) < 0.20 and absf(wrapf(ca[z] - ca[w], -PI, PI)) < 0.6:
					limite[z] = minf(limite[z], limite[w])
	var a := PackedFloat32Array()
	var h := PackedFloat32Array()
	var meio := PackedVector3Array()
	a.resize(total)
	h.resize(total)
	meio.resize(total)
	var r_lo := PackedFloat32Array()
	var r_hi := PackedFloat32Array()
	r_lo.resize(gh - 1)
	r_hi.resize(gh - 1)
	for vez in 4:
		# o pano em volta do eixo: ângulo e altura de cada ponto
		for k in total:
			var d := q[k] - topo
			h[k] = d.dot(ey)
			a[k] = atan2(d.dot(ex), d.dot(ez))
			meio[k] = topo + ey * h[k]
		for j in gh - 1:
			var lo := INF
			var hi := -INF
			for k in range(j * gw, (j + 2) * gw):
				lo = minf(lo, h[k])
				hi = maxf(hi, h[k])
			r_lo[j] = lo
			r_hi[j] = hi
		var mexeu := false
		for z in n_c:
			if ativo[z] == 0:
				continue
			var y := cy[z]
			var an := ca[z]
			var lim := limite[z]
			var dir := dirs[z]
			var dentro: bool = l[z][2] > 0
			var tocou := false
			for j in gh - 1:
				if y < r_lo[j] or y > r_hi[j]:
					continue
				for i in gw - 1:
					var k := j * gw + i
					var a0 := wrapf(a[k] - an, -PI, PI)
					if absf(a0) > 1.5:
						continue
					# a casa desdobrada em volta do primeiro canto, para a emenda do círculo não cortar ninguém
					var a1 := a0 + wrapf(a[k + 1] - a[k], -PI, PI)
					var a2 := a0 + wrapf(a[k + gw] - a[k], -PI, PI)
					var a3 := a0 + wrapf(a[k + gw + 1] - a[k], -PI, PI)
					if a0 > 0.0 and a1 > 0.0 and a2 > 0.0 and a3 > 0.0 or a0 < 0.0 and a1 < 0.0 and a2 < 0.0 and a3 < 0.0:
						continue
					var h0 := h[k] - y
					var h1 := h[k + 1] - y
					var h2 := h[k + gw] - y
					var h3 := h[k + gw + 1] - y
					if h0 > 0.0 and h1 > 0.0 and h2 > 0.0 and h3 > 0.0 or h0 < 0.0 and h1 < 0.0 and h2 < 0.0 and h3 < 0.0:
						continue
					if not (_cobre(a0, h0, a1, h1, a2, h2) or _cobre(a3, h3, a2, h2, a1, h1)):
						continue
					tocou = true
					# os quatro cantos da casa vão para o lado certo do plano que encosta nela: aí o pano entre eles também vai
					for kk in [k, k + 1, k + gw, k + gw + 1]:
						if kk < gw1 or not dentro and absf(wrapf(a[kk] - an, -PI, PI)) > 0.75:
							continue
						var falta := lim - (q[kk] - meio[kk]).dot(dir)
						if falta <= 0.0 if dentro else falta >= 0.0:
							continue
						mexeu = true
						var mv := dir * clampf(falta, -0.6, 0.6)
						q[kk] += mv
						old[kk] += mv * 0.85      # empurrado, não arremessado
			if not tocou and vez > 0:
				ativo[z] = 0
		if not mexeu:
			break


# a capa: uma folha atrás das costas. Cada ponto dela olha o que tem na mesma altura e no mesmo lado.
# lado 2 é a bainha na cintura, comprida e para trás: a capa não sobe nela, cai do lado de dentro
func _folha(l: Array, topo: Vector3, ex: Vector3, ey: Vector3, ez: Vector3, sc: float, base: Transform3D) -> void:
	var it: Array = []        # [x, altura, profundidade, folga, lado]
	for c in l:
		var d: Vector3 = c[0] - topo
		if d.dot(ez) < 0.10 * sc:
			it.append([d.dot(ex), d.dot(ey), -d.dot(ez), c[1], c[2]])
	# a camisa nas costas também ocupa lugar
	var sk: Skeleton3D = f.skeleton
	for b in [["spine_03", 1.34, 0.145], ["spine_02", 1.22, 0.150], ["spine_01", 1.10, 0.150], ["pelvis", 0.98, 0.160], ["pelvis", 0.88, 0.165]]:
		var i := sk.find_bone(b[0])
		var t: Transform3D = base * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()
		for x in [-0.14, 0.0, 0.14]:
			var d: Vector3 = t * Vector3(x, b[1], -b[2] - f.thick) - topo
			it.append([d.dot(ex), d.dot(ey), -d.dot(ez), 0.0, 1])
	for k in range(gw * fix, q.size()):
		var d := q[k] - topo
		var x := d.dot(ex)
		var y := d.dot(ey)
		var p := -d.dot(ez)
		var x0 := x
		var p0 := p
		for c in it:
			var wy: float = smoothstep(0.24, 0.12, absf(y - c[1]))
			if wy <= 0.0:
				continue
			if c[4] == 2:
				var s := signf(c[0])
				var passa: float = x * s - (c[0] * s - c[3] - 0.03)
				if passa > 0.0:
					x -= s * minf(passa, 0.25) * wy
				continue
			var w: float = wy * smoothstep(0.20, 0.10, absf(x - c[0]))
			if w <= 0.0:
				continue
			if c[4] > 0:
				p += maxf(0.0, c[2] + c[3] + 0.028 * sc - p) * w
			else:
				p -= maxf(0.0, p - (c[2] - c[3] - 0.022 * sc)) * w
		if x != x0 or p != p0:
			var mv := ex * (x - x0) - ez * (p - p0)
			q[k] += mv
			old[k] += mv * 0.85


# o ponto (0, 0) cai dentro deste triângulo?
static func _cobre(ax: float, ay: float, bx: float, by: float, cx: float, cy_: float) -> bool:
	var d1 := ax * by - bx * ay
	var d2 := bx * cy_ - cx * by
	var d3 := cx * ay - ax * cy_
	return d1 >= -0.002 and d2 >= -0.002 and d3 >= -0.002 or d1 <= 0.002 and d2 <= 0.002 and d3 <= 0.002
