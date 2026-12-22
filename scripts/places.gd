extends Node
# Monta os lugares perto do jogador e desmonta os distantes.
const Npc = preload("res://scripts/npc.gd")
const Story = preload("res://scripts/story.gd")
var main
var live := {}
var tick := 0.0
var meshes := {}
var glow_mat := StandardMaterial3D.new()
var fire_mat := ShaderMaterial.new()


func _ready() -> void:
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.vertex_color_use_as_albedo = true
	fire_mat.shader = load("res://shaders/fire.gdshader")


func clear() -> void:
	for k in live:
		live[k].queue_free()
	live.clear()
	meshes.clear()


func update(delta: float) -> void:
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.4
	var w = main.world
	var a: Vector2 = w.to_abs(main.player.global_position)
	var c := Vector2i(int(floor(a.x / w.POI)), int(floor(a.y / w.POI)))
	var want := {}
	if a.distance_to(w.spawn) < 700.0:
		want["inicio"] = {"kind": "vila", "pos": w.spawn, "h": w.spawn_h, "id": "inicio", "seed": 77 + w.planet, "home": true}
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var pl: Dictionary = w.place(c + Vector2i(dx, dz))
			if not pl.is_empty() and a.distance_to(pl["pos"]) < 620.0:
				want[pl["id"]] = pl
	for k in live.keys():
		if not want.has(k) and live[k].get_meta("pos").distance_to(a) > 760.0:
			live[k].queue_free()
			live.erase(k)
	for k in want:
		if not live.has(k):
			live[k] = _build(want[k])
			return  # um por vez, para não engasgar


# coisa com que dá para interagir mais perto do jogador
func near(p: Vector3) -> Dictionary:
	var best := {}
	var bd := 3.4
	for k in live:
		for it in live[k].get_meta("use"):
			var at: Vector3 = it["node"].global_position
			var d := at.distance_to(p)
			if d < bd + float(it.get("r", 0.0)):
				bd = d
				best = it
	return best


# lugar onde o jogador está (até um raio)
func inside(p: Vector3, r: float) -> Dictionary:
	for k in live:
		if live[k].global_position.distance_to(p) < r:
			return live[k].get_meta("data")
	return {}


func _build(pl: Dictionary) -> Node3D:
	var w = main.world
	var n := Node3D.new()
	n.position = Vector3(pl["pos"].x - w.ox, pl["h"], pl["pos"].y - w.oz)
	n.set_meta("pos", pl["pos"])
	n.set_meta("data", pl)
	n.set_meta("use", [])
	main.add_child(n)
	var variant: int = pl["seed"] % 3
	var key: String = pl["kind"] + str(variant)
	if not meshes.has(key):
		meshes[key] = _make(pl["kind"], variant)
	var m: Dictionary = meshes[key]
	var mi := MeshInstance3D.new()
	mi.mesh = m["mesh"]
	mi.material_override = w.prop_mat
	n.add_child(mi)
	if m["glow"]:
		var g := MeshInstance3D.new()
		g.mesh = m["glow"]
		g.material_override = glow_mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(g)
	for f in m["fires"]:
		_fire(n, f)
	var body := StaticBody3D.new()
	n.add_child(body)
	for b in m["boxes"]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b[1]
		cs.shape = sh
		cs.position = b[0]
		cs.rotation.y = b[2]
		body.add_child(cs)
	match pl["kind"]:
		"vila":
			_people(n, pl)
			_use(n, Vector3(0, 0, 21), {"kind": "santuario", "label": "Santuário"})
		"santuario":
			_use(n, Vector3(0, 0, 2.4), {"kind": "santuario", "label": "Santuário"})
		"ruina":
			_use(n, Vector3(0, 0, -6), {"kind": "bau", "label": "Abrir baú", "id": pl["id"]})
	return n


func _use(n: Node3D, at: Vector3, d: Dictionary) -> Node3D:
	var m := Node3D.new()
	m.position = at
	n.add_child(m)
	d["node"] = m
	n.get_meta("use").append(d)
	return m


func _fire(n: Node3D, at: Vector3) -> void:
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 2.3)
	f.mesh = q
	f.material_override = fire_mat
	f.position = at + Vector3(0, 1.0, 0)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(f)


func _people(n: Node3D, pl: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = pl["seed"]
	var home: bool = pl.get("home", false)
	var spots := [Vector2(3.5, -4), Vector2(-9, 7), Vector2(11, 9), Vector2(-6, -12)]
	for i in (4 if main.gfx > 0 else 3):
		var p = Npc.new()
		p.sd = pl["seed"] + i * 31
		p.home = pl["pos"] + spots[i]
		p.position = Vector3(spots[i].x, 0, spots[i].y)
		p.who = Story.NAMES[rng.randi() % Story.NAMES.size()]
		var d := {"kind": "morador", "label": "Falar com " + p.who, "npc": p, "id": pl["id"]}
		if i == 0:
			p.roam = 0.0
			if home:
				var ch: Dictionary = Story.CH[main.world.planet]
				p.fixed = ch["mlook"]
				p.who = ch["mentor"]
				d = {"kind": "mentor", "label": "Falar com " + p.who, "npc": p, "id": pl["id"]}
			else:
				d = {"kind": "pedido", "label": "Pedido de " + p.who, "npc": p, "id": pl["id"], "pos": pl["pos"], "seed": pl["seed"]}
		n.add_child(p)
		d["node"] = p
		n.get_meta("use").append(d)


# ---------- construções ----------
var st: SurfaceTool
var gl: SurfaceTool
var gl_used := false
var boxes: Array = []


func _box(tool: SurfaceTool, c: Vector3, s: Vector3, col: Color, yaw := 0.0, tilt := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt)
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.LEFT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var q: Array = []
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			q.append(c + b * ((f[0] + f[1] * k[1] + f[2] * k[0]) * s * 0.5))
		for i in [0, 1, 2, 0, 2, 3]:
			tool.set_color(col)
			tool.set_normal(b * f[0])
			tool.set_uv(Vector2(q[i].x + q[i].z, q[i].y) * 0.12)
			tool.add_vertex(q[i])


func _roof(c: Vector3, s: Vector3, col: Color, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var x := s.x * 0.5
	var z := s.z * 0.5
	var p := [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z), Vector3(0, s.y, -z), Vector3(0, s.y, z)]
	for t in [[0, 3, 5], [0, 5, 4], [2, 1, 4], [2, 4, 5], [1, 0, 4], [3, 2, 5]]:
		var n: Vector3 = (p[t[2]] - p[t[0]]).cross(p[t[1]] - p[t[0]]).normalized()
		for i in t:
			st.set_color(col)
			st.set_normal(b * n)
			st.set_uv(Vector2(p[i].x, p[i].z) * 0.2)
			st.add_vertex(c + b * p[i])


func _house(at: Vector3, yaw: float, k: int, wall: Color, roof: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var w := 5.0 + (k % 3) * 1.2
	var d := 6.0 + (k % 2) * 1.6
	var h := 3.1 + (k % 2) * 1.5
	_box(st, at + Vector3(0, h * 0.5, 0), Vector3(w, h, d), wall, yaw)
	_box(st, at + Vector3(0, 0.25, 0), Vector3(w + 0.5, 0.5, d + 0.5), wall.darkened(0.45), yaw)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_box(st, at + b * Vector3(sx * w * 0.5, h * 0.5, sz * d * 0.5), Vector3(0.3, h, 0.3), Color(0.36, 0.23, 0.16), yaw)
	_roof(at + Vector3(0, h, 0), Vector3(w + 1.5, 2.3, d + 1.4), roof, yaw)
	_box(st, at + b * Vector3(w * 0.25, h + 1.8, -d * 0.2), Vector3(0.7, 2.0, 0.7), wall.darkened(0.3), yaw)
	_box(st, at + b * Vector3(0, 1.1, d * 0.5 + 0.03), Vector3(1.2, 2.2, 0.12), Color(0.3, 0.18, 0.12), yaw)
	for sx in [-1, 1]:
		_box(gl, at + b * Vector3(sx * w * 0.3, h * 0.58, d * 0.5 + 0.03), Vector3(0.8, 0.8, 0.08), Color(1.0, 0.84, 0.45), yaw)
	gl_used = true
	boxes.append([at + Vector3(0, h * 0.5, 0), Vector3(w, h, d), yaw])


func _make(kind: String, v: int) -> Dictionary:
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl = SurfaceTool.new()
	gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	gl_used = false
	boxes = []
	var fires: Array = []
	var w = main.world
	var rock: Color = w.data["rock"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 500 + v
	match kind:
		"vila":
			var walls := [Color(0.9, 0.83, 0.7), Color(0.8, 0.68, 0.55), Color(0.72, 0.76, 0.78)]
			var roofs := [Color(0.72, 0.27, 0.2), Color(0.22, 0.42, 0.6), Color(0.3, 0.5, 0.32), Color(0.62, 0.42, 0.2)]
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0 + rng.randf_range(-0.1, 0.1)
				var r := 20.0 + (i % 3) * 5.0
				var at := Vector3(sin(a) * r, 0, cos(a) * r)
				_house(at, a + PI, i + v, walls[(i + v) % 3], roofs[(i * 2 + v) % 4])
			# poço, bancas, postes e hortas
			w._cone(st, 0.0, 1.0, 1.5, 1.5, rock.lightened(0.2), 10)
			_box(st, Vector3(0, 1.8, 0), Vector3(0.2, 1.8, 2.8), Color(0.4, 0.26, 0.18))
			_roof(Vector3(0, 2.6, 0), Vector3(2.4, 1.0, 3.2), roofs[v], 0.0)
			boxes.append([Vector3(0, 0.6, 0), Vector3(2.4, 1.2, 2.4), 0.0])
			for i in 3:
				var at := Vector3(-8 + i * 7.5, 0, -8)
				_box(st, at + Vector3(0, 0.55, 0), Vector3(2.6, 1.1, 1.3), Color(0.5, 0.34, 0.22))
				_roof(at + Vector3(0, 2.3, 0), Vector3(3.2, 0.7, 2.2), roofs[(i + 1) % 4].lightened(0.15), 0.0)
				for sx in [-1.3, 1.3]:
					_box(st, at + Vector3(sx, 1.2, 0.7), Vector3(0.12, 2.4, 0.12), Color(0.36, 0.23, 0.16))
				for q in 5:
					w._blob(st, at + Vector3(-1.0 + q * 0.5, 1.22, 0), Vector3(0.2, 0.2, 0.2), [Color(0.9, 0.3, 0.2), Color(0.95, 0.75, 0.2), Color(0.4, 0.7, 0.3)][q % 3], 5, 3)
			for i in 6:
				var a := TAU * i / 6.0
				var at := Vector3(sin(a) * 13.0, 0, cos(a) * 13.0)
				_box(st, at + Vector3(0, 1.5, 0), Vector3(0.18, 3.0, 0.18), Color(0.3, 0.2, 0.15))
				_box(gl, at + Vector3(0, 3.1, 0), Vector3(0.45, 0.55, 0.45), Color(1.0, 0.78, 0.35))
			_shrine(Vector3(0, 0, 23.5), 0.55)
		"acampamento":
			for i in 5:
				var a := TAU * i / 5.0 + 0.3
				var at := Vector3(sin(a) * 9.5, 0, cos(a) * 9.5)
				w_cone_at(at, 0.0, 3.3, 2.5, 0.0, [Color(0.35, 0.2, 0.38), Color(0.45, 0.22, 0.2), Color(0.25, 0.25, 0.32)][(i + v) % 3], 6)
				_box(gl, at - Vector3(sin(a), 0, cos(a)) * 1.9 + Vector3(0, 0.75, 0), Vector3(0.5, 0.9, 0.5), Color(0.55, 0.15, 0.8))
			gl_used = true
			for i in 22:
				var a := TAU * i / 22.0
				if i % 11 in [0, 1]:
					continue
				w_cone_at(Vector3(sin(a) * 17.0, 0, cos(a) * 17.0), 0.0, 2.6 + (i % 3) * 0.4, 0.32, 0.03, Color(0.4, 0.28, 0.2), 5)
			for s in [-1, 1]:
				_box(st, Vector3(s * 12.0, 3.0, -10), Vector3(2.4, 0.3, 2.4), Color(0.42, 0.28, 0.2))
				for q in 4:
					_box(st, Vector3(s * 12.0 + [-1, 1, 1, -1][q], 1.5, -10 + [-1, -1, 1, 1][q]), Vector3(0.22, 3.0, 0.22), Color(0.35, 0.23, 0.17))
				_box(st, Vector3(s * 12.0, 4.6, -10), Vector3(0.12, 3.0, 0.12), Color(0.3, 0.2, 0.15))
				_box(st, Vector3(s * 12.0 + 0.8, 5.4, -10), Vector3(1.5, 1.0, 0.06), Color(0.5, 0.1, 0.6))
			fires.append(Vector3.ZERO)
			for i in 6:
				w._blob(st, Vector3(sin(i * TAU / 6.0), 0.15, cos(i * TAU / 6.0)), Vector3(0.35, 0.3, 0.35), rock, 5, 3)
		"santuario":
			_shrine(Vector3.ZERO, 1.0)
			for i in 8:
				var a := TAU * i / 8.0
				w._blob(st, Vector3(sin(a) * 8.5, 0.6, cos(a) * 8.5), Vector3(0.5, 1.2 + (i % 2) * 0.8, 0.4), rock.lightened(0.12), 5, 3)
		"ruina":
			var c := rock.lightened(0.24)
			for i in 9:
				var x := -10.0 + i * 2.5
				var h := rng.randf_range(0.8, 5.0)
				_box(st, Vector3(x, h * 0.5, -11), Vector3(2.4, h, 1.0), c.darkened(rng.randf() * 0.12))
				boxes.append([Vector3(x, h * 0.5, -11), Vector3(2.4, h, 1.0), 0.0])
			for i in 5:
				for s in [-1, 1]:
					var h := rng.randf_range(1.2, 6.0)
					w_cone_at(Vector3(s * 7.0, 0, -8 + i * 4.5), 0.0, h, 0.75, 0.65, c, 8)
					boxes.append([Vector3(s * 7.0, h * 0.5, -8 + i * 4.5), Vector3(1.2, h, 1.2), 0.0])
			_box(st, Vector3(2.0, 0.6, 5), Vector3(6.5, 1.1, 1.1), c, 0.5, 0.06)
			_box(st, Vector3(0, 0.12, -1), Vector3(12, 0.24, 18), c.darkened(0.25))
			_box(st, Vector3(0, 0.6, -6.6), Vector3(1.4, 0.8, 0.9), Color(0.5, 0.3, 0.16))
			_box(gl, Vector3(0, 0.75, -6.12), Vector3(0.3, 0.3, 0.1), Color(1.0, 0.8, 0.25))
			gl_used = true
		"arena":
			var c := rock.lightened(0.16)
			for i in 14:
				var a := TAU * i / 14.0
				var h := 7.0 if i % 2 == 0 else 3.4
				var at := Vector3(sin(a) * 25.0, 0, cos(a) * 25.0)
				w_cone_at(at, 0.0, h, 1.4, 1.1, c.darkened(0.1 * (i % 2)), 7)
				_box(st, at + Vector3(0, h + 0.3, 0), Vector3(3.0, 0.7, 3.0), c.lightened(0.1), a)
				boxes.append([at + Vector3(0, h * 0.5, 0), Vector3(2.2, h, 2.2), a])
				if i % 2 == 0:
					_box(gl, at + Vector3(0, h + 1.2, 0), Vector3(0.7, 1.1, 0.7), Color(1.0, 0.45, 0.12), a + 0.7)
			gl_used = true
			for i in 24:
				var a := TAU * i / 24.0
				_box(st, Vector3(sin(a) * 19.0, 0.07, cos(a) * 19.0), Vector3(4.4, 0.16, 1.0), c.darkened(0.22), a)
	st.generate_tangents() if false else null
	return {"mesh": st.commit(), "glow": gl.commit() if gl_used else null, "boxes": boxes, "fires": fires}


func w_cone_at(at: Vector3, y0: float, y1: float, r0: float, r1: float, col: Color, sides: int) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := [Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(a) * r1, y1, sin(a) * r1), Vector3(cos(b) * r1, y1, sin(b) * r1), Vector3(cos(b) * r0, y0, sin(b) * r0)]
		var m := (a + b) * 0.5
		for t in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.set_normal(Vector3(cos(m), 0.25, sin(m)).normalized())
			st.set_uv(Vector2(i, p[t].y) * 0.2)
			st.add_vertex(at + p[t])


func _shrine(at: Vector3, k: float) -> void:
	var c: Color = main.world.data["rock"].lightened(0.3)
	w_cone_at(at, 0.0, 0.35, 4.2 * k, 3.9 * k, c.darkened(0.2), 10)
	w_cone_at(at, 0.35, 0.36, 3.9 * k, 0.0, c, 10)
	w_cone_at(at, 0.35, 5.2 * k, 0.95 * k, 0.35 * k, c.lightened(0.1), 4)
	w_cone_at(at, 5.6 * k, 6.5 * k, 0.0, 0.55 * k, c, 4)
	w_cone_at(at, 6.5 * k, 7.9 * k, 0.55 * k, 0.0, c, 4)
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		_box(gl, at + Vector3(sin(a) * 2.9 * k, 0.75, cos(a) * 2.9 * k), Vector3(0.35, 0.8, 0.35) * maxf(k, 0.7), Color(0.45, 0.95, 1.0), a)
	_box(gl, at + Vector3(0, 2.6 * k, 0), Vector3(0.95 * k, 1.5 * k, 0.95 * k), Color(0.4, 0.92, 1.0), PI * 0.25)
	gl_used = true
	boxes.append([at + Vector3(0, 2.0 * k, 0), Vector3(1.4 * k, 4.0 * k, 1.4 * k), 0.0])
