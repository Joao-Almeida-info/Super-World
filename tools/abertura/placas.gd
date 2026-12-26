extends SceneTree
# chapas da abertura: cor, ceu, distancia com e sem planta, agua. SO=lista
var main; var f := 0; var i := 0; var cam: Camera3D; var de := Vector3.ZERO; var alvo := Vector3.ZERO
var L: Array = Array(OS.get_environment("SO").split(",")) ; var s := {}; var foi := 0
func P(x: float, z: float, h: float) -> Vector3:     # x lado, z na direção da vila, a partir do centro
	var u: Vector2 = s["casa"]; var q: Vector2 = s["pos"] + u * z + Vector2(u.y, -u.x) * x
	var w = main.world; return Vector3(q.x - w.ox, w.height(q.x, q.y) + h, q.y - w.oz)
func C(h: float) -> Vector3: return Vector3(s["pos"].x - main.world.ox, s["h"] + h, s["pos"].y - main.world.oz)
func _process(_d):
	f += 1
	if f == 1: main = load("res://scenes/jogo.tscn").instantiate(); root.add_child(main); return false
	if f == 20:
		main.intro.stop(); main._begin(false); main.set_gfx(int(OS.get_environment("GFX")) if OS.get_environment("GFX") else 2); main.fight_wait = 9999.0; main.ajustes.v["adapta"] = 0.0
		cam = Camera3D.new(); root.add_child(cam); cam.fov = 62; cam.far = main.camera.far
		for q in main.world.sitios: print("# sitio ", q["tipo"], " a ", int(q["pos"].distance_to(main.world.spawn)), " h ", int(q["h"]))
	if f < 30: return false
	var N := 90; var q := (f - 30) % N; main.world.clock = float(OS.get_environment("HORA")) if OS.get_environment("HORA") else 0.40; main.ui.visible = false; main.fight_wait = 9999.0
	if OS.get_environment("CHEIA"): root.scaling_3d_scale = 1.0; root.msaa_3d = Viewport.MSAA_4X
	var nome: String = L[i]; var tipo: String = {"lagoa": "lago", "temploa": "templo", "nuvens": "nuvens"}.get(nome, nome.rstrip("0123456789"))
	if q == 0:
		for z in main.world.sitios: if z["tipo"] == (tipo if tipo != "bordos" else "encosta"): s = z
		if tipo != "susuki": main.travel(s["pos"])
		if not s.is_empty(): main.player.global_position = C(60.0)
		main.player.flying = true; main.player.visible = false
	if q == 40:
		match nome:
			"lagoa": de = P(-17, 6, 0); de.y = s["h"] + 1.5; alvo = P(-3, 0, 0); alvo.y = s["h"] + 1.7
			"temploa": de = P(9, 9, 1.7); alvo = P(-3.5, -18, 5.2)
			"lago": de = P(16, 47, 3.2); alvo = C(3.0)
			"lago1": de = P(-21, 3, 0); de.y = s["h"] + 1.3; alvo = P(-9, 0, 0); alvo.y = s["h"] - 0.2
			"lago2": de = C(38) + (P(0, 60, 0) - C(0)); alvo = C(0)
			"alagado": de = P(20, 66, 9); alvo = P(-4, 0, 0)
			"alagado1": de = P(3, 24, 1.8); alvo = P(-6, -20, 0.5)
			"encosta": var c: Vector2 = s["cima"]; de = C(18) - Vector3(c.x, 0, c.y).rotated(Vector3.UP, 0.45) * 78.0; alvo = C(2)
			"encosta1": var c: Vector2 = s["cima"]; de = C(-3.0 + 2.0) - Vector3(c.x, 0, c.y).rotated(Vector3.UP, 0.9) * 22.0; de.y = s["h"] - 1.0; alvo = C(5)
			"templo": de = P(8, 58, 7); alvo = P(-2, -6, 5)
			"templo1": de = P(2.5, 4, 2.2); alvo = P(-0.5, -18, 3.2)
			"templo2": de = P(-6, 20, 2.0); alvo = P(22, 24, 2.5)
			"templo3": de = P(28, 34, 16); alvo = P(-10, -8, 5)
			"bambuzal", "bambuzal1":
				var e: Array = main.world.Jardins.trilha(s); var a: float = 34.0 if nome == "bambuzal" else 98.0; var p0: Vector2 = main.world.trilha_em(e, a)[0]; var p1: Vector2 = main.world.trilha_em(e, a + 14.0)[0]; var w = main.world
				de = Vector3(p0.x - w.ox, w.height(p0.x, p0.y) + 1.8, p0.y - w.oz); alvo = Vector3(p1.x - w.ox, w.height(p1.x, p1.y) + 2.6, p1.y - w.oz)
			"bordos":
				var w = main.world; var m := {}
				for z in w.sitios: if z["tipo"] == "encosta": m = z
				var c: Vector2 = m["cima"]; de = C(26) - Vector3(c.x, 0, c.y).rotated(Vector3.UP, -0.5) * 40.0; alvo = de + Vector3(c.x, -0.22, c.y).rotated(Vector3.UP, 1.25) * 30.0
			"susuki":
				var w = main.world; var b := 0.0; var bp := Vector2.ZERO
				for k in 4000:
					var p: Vector2 = w.spawn + Vector2.from_angle(k * 2.4) * (300.0 + k * 0.5); var v: float = w.n_hill.get_noise_2d(p.x * 0.35 - 2100.0, p.y * 0.35 + 700.0)
					if v > b and w._mata(p.x, p.y) < 0.02 and w.height(p.x, p.y) > 12.0 and w.height(p.x, p.y) < 90.0: b = v; bp = p
				print("# susuki ", b, " a ", bp.distance_to(w.spawn)); s = {"pos": bp, "h": w.height(bp.x, bp.y), "casa": Vector2(0, 1), "tipo": "susuki"}; de = P(-9, -6, 1.5); alvo = P(-24, -26, 0.9); foi = f
			"bambuzal2": de = P(20, 150, 16); alvo = C(3)
		if nome == "susuki": main.travel(s["pos"]); de = P(-9, -6, 1.5); alvo = P(-24, -26, 0.9)
		main.player.global_position = de + (alvo - de).normalized() * 3.0 + Vector3(0, 1, 0)
	if main.corrida is Node3D: main.corrida.visible = false
	if q >= 40: cam.make_current(); cam.global_position = de; cam.look_at(alvo); main.player.velocity = Vector3.ZERO; main.player.global_position = de + (alvo - de).normalized() * 3.0 + Vector3(0, 1, 0)
	if nome == "nuvens":
		if q >= 40:
			var p = main.player; if q < N - 12: p.visible = true
			p.flying = true; p.set_meta("x", 0); p.flying = true; p.global_position = Vector3(0, main.world.spawn_h + 300.0 + 400.0, 0); p.velocity = Vector3.ZERO
			if q == 40:
				var L = load("res://scripts/look.gd"); var d: Dictionary = L.preset("Humano"); d["hair"] = L.HAIRS.find("Rabo alto solto"); d["cut"] = 6; d["c1"] = 1; d["c2"] = 0; d["hairc"] = 0; d["build"] = 1; d["base"] = 1
				for kv in (OS.get_environment("LOOK").split(",") if OS.get_environment("LOOK") else []): d[kv.get_slice(":", 0)] = int(kv.get_slice(":", 1))
				p.apply_look(d)
			main.nuvens.idade = 150.0; main.ceu.next_t = 99.0
			p.rotation = Vector3(0, float(OS.get_environment("GIRO")) if OS.get_environment("GIRO") else 0.0, 0)
			var a := float(OS.get_environment("AZ")) if OS.get_environment("AZ") else 0.0
			de = p.global_position + Vector3(sin(a), 0, cos(a)) * 3.4 + Vector3(cos(a), 0, -sin(a)) * 0.9 + Vector3(0, 0.9, 0); alvo = p.global_position + Vector3(cos(a), 0, -sin(a)) * 0.9 + Vector3(0, 0.62, 0)
			cam.global_position = de; cam.look_at(alvo)
	if s.is_empty(): s = {"casa": Vector2(0, 1), "pos": main.world.spawn, "h": main.world.spawn_h}
	if q == N - 12: Engine.time_scale = 0.0; main.process_mode = Node.PROCESS_MODE_DISABLED; _some_petala()
	if q == N - 9:
		_foto(nome, "cor"); print("# ", nome, " cam ", cam.global_position, " base ", cam.global_basis.get_euler(), " h ", s.get("h", 0.0))
		olho = MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); olho.mesh = qm; olho.extra_cull_margin = 16384.0
		var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = """shader_type spatial; render_mode unshaded, depth_test_disabled, shadows_disabled, fog_disabled, cull_disabled;
uniform sampler2D dt : hint_depth_texture, filter_nearest;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() { float d = texture(dt, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0); float z = -v.z / v.w; float k = clamp(log2(max(z, 0.25) * 4.0) / 16.0, 0.0, 1.0); float a = floor(k * 255.0) / 255.0; ALBEDO = vec3(a, fract(k * 255.0), 0.0); if (SCREEN_UV.y > 0.985) ALBEDO = vec3(SCREEN_UV.x); ALPHA = 1.0; }"""
		sm.render_priority = 127; olho.material_override = sm; root.msaa_3d = Viewport.MSAA_DISABLED; cam.add_child(olho); olho.position = Vector3(0, 0, -1)
	if q == N - 7: _foto(nome, "dist"); _folha(false)
	if q == N - 6: _foto(nome, "dist2"); olho.queue_free(); root.msaa_3d = Viewport.MSAA_4X
	if q == N - 5: _foto(nome, "cor2"); _folha(true); _so_ceu(true)
	if q == N - 3: _foto(nome, "ceu"); _so_ceu(false)
	if q == N - 1:
		Engine.time_scale = 1.0; main.process_mode = Node.PROCESS_MODE_INHERIT; i += 1; root.msaa_3d = Viewport.MSAA_4X
		return i >= L.size()
	return false
var olho: MeshInstance3D; var sumidos := []; var apag := []
func _foto(n: String, c: String): root.get_texture().get_image().save_png("/home/claude/placas/%s_%s.png" % [n, c])
func _cam(m) -> String:
	if m is ShaderMaterial and m.shader: return m.shader.resource_path.get_file()
	return ""
func _de(g) -> String:
	if g.material_override: return _cam(g.material_override)
	var me = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
	return _cam(me.surface_get_material(0)) if me and me.get_surface_count() > 0 else ""
func _some_petala():
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		if _de(g) == "petala.gdshader": g.visible = false
		if _de(g) == "lago.gdshader" and g.material_override: g.material_override.set_shader_parameter("petalas", 0.0)
func _folha(on: bool):
	if on:
		for g in sumidos: if is_instance_valid(g): g.visible = true
		sumidos.clear(); return
	var nomes := {}
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var c := _de(g); nomes[c] = nomes.get(c, 0) + 1
		if g.visible and c in ["arvore.gdshader", "arvore_foto.gdshader", "planta.gdshader", "fio.gdshader", "fio_solto.gdshader", "grama.gdshader"]: g.visible = false; sumidos.append(g)
	if main.player.visible: main.player.visible = false; sumidos.append(main.player)
	print("# ", nomes)
func _so_ceu(on: bool):
	if on:
		for g in root.find_children("*", "GeometryInstance3D", true, false):
			if g.visible and not _de(g) in ["sol.gdshader", "nuvem.gdshader", "ceu.gdshader", "cupula.gdshader", "volume.gdshader"]: g.visible = false; apag.append(g)
	else:
		for g in apag: if is_instance_valid(g): g.visible = true
		apag.clear()
