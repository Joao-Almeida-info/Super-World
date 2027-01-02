extends Node3D
const Tinta = preload("res://scripts/tinta.gd")
# Mundo gigante gerado por fórmula. Só existe na memória o que está perto do jogador.
# Coordenadas "abs" são do planeta; a cena é reposicionada para não perder precisão longe do centro.

const Planets = preload("res://scripts/planets.gd")
const Recantos = preload("res://scripts/recantos.gd")
const Jardins = preload("res://scripts/jardins.gd")
var sitios: Array = []       # os lugares bonitos perto da vila; só muda ao trocar de planeta
const CELL := 8.0
const N := 16
const CHUNK := 128.0
const HALF := 2000000.0  # 4.000 km de lado
const FAR_CELL := 160.0
const FAR_N := 56
const MID_CELL := 32.0    # camada do meio: mantém a forma dos morros até o detalhe chegar
const MID_N := 64

var planet := 0
var data: Dictionary = Planets.LIST[0]
var ox := 0.0
var oz := 0.0
var spawn := Vector2.ZERO
var spawn_h := 0.0
var radius := 3
var grass := true

var n_cont := FastNoiseLite.new()
var n_reg := FastNoiseLite.new()
var n_ridge := FastNoiseLite.new()
var n_hill := FastNoiseLite.new()
var n_biome := FastNoiseLite.new()
var n_clim := FastNoiseLite.new()
var n_ero := FastNoiseLite.new()      # crista e ravina: o que a chuva cavou na montanha

var chunks := {}     # Vector2i -> Node3D
var pending := {}    # Vector2i -> id da tarefa
var ready_list: Array = []
var lock := Mutex.new()
var epoch := 0
var far_mesh := MeshInstance3D.new()
var far_mat := ShaderMaterial.new()
var mid_mat := ShaderMaterial.new()
var mid_mesh := MeshInstance3D.new()
var mid_center := Vector2(INF, INF)
var mid_task := -1
var mid_result: Dictionary = {}
var far_center := Vector2(INF, INF)
var far_task := -1
var far_result: Dictionary = {}
var sea := MeshInstance3D.new()
var sea_mat := ShaderMaterial.new()
var ground_mat := ShaderMaterial.new()
var liso_mat := ShaderMaterial.new()    # o mesmo chão, nos triângulos de campo comum
var sky_mat := ProceduralSkyMaterial.new()
var sky_sh := ShaderMaterial.new()      # quem pinta o céu; sky_mat só guarda as cores do momento
var env := Environment.new()
var sun := DirectionalLight3D.new()
var prop_mesh: Array = []
var prop_mat := ShaderMaterial.new()
var tree_mat := ShaderMaterial.new()   # copas, com vento
var mata_mat := ShaderMaterial.new()   # a mesma pintura, nas árvores soltas do mapa: cada uma troca de malha conforme a distância
var tuft_mat := ShaderMaterial.new()
var tex := {}
var mata = preload("res://scripts/mata.gd").new()
var foto_mat := ShaderMaterial.new()   # o retrato das árvores muito longe
var bosque_mat := ShaderMaterial.new() # e nos bosques do horizonte
var bosque := Node3D.new()
var pino_mat := ShaderMaterial.new()   # o mesmo retrato, nos pinheiros do alto dos pilares
var trees: Array = []      # por espécie: [de perto, de longe]
var campo = preload("res://scripts/campo.gd").new()
var quality := 1
var arv_q := 1
var som_q := 2
var sky_t := 0.0
var cache := {}
var clock := 0.32      # hora do dia, de 0 a 1
var night := 0.0
const POI := 900.0     # um lugar a cada quadrado de 900 m
var tipos: Array = KINDS.duplicate()      # a constante não pode ser lida por duas linhas ao mesmo tempo
const KINDS := ["vila", "acampamento", "acampamento", "santuario", "ruina", "arena"]


func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(_luz_chao)      # por último: sol, nuvem e água já mexeram na luz deste quadro
	var gn := FastNoiseLite.new()
	gn.frequency = 0.035
	var gimg := gn.get_seamless_image(128, 128)
	gimg.generate_mipmaps()
	var grain := ImageTexture.create_from_image(gimg)
	ground_mat.shader = load("res://shaders/terra.gdshader")
	for q in ["chao", "obra"]:
		var ti: Image = (load("res://texturas/%s.png" % q) as Texture2D).get_image()
		ti.generate_mipmaps()
		tex[q] = ImageTexture.create_from_image(ti)
	liso_mat.shader = ground_mat.shader
	for m in [ground_mat, liso_mat]:
		m.set_shader_parameter("chao", tex["chao"])
		m.set_shader_parameter("chao_l", tex["chao"])
		m.set_shader_parameter("grain", grain)
	sea_mat.shader = load("res://shaders/sea.gdshader")
	sea_mat.set_shader_parameter("grain", grain)
	sea_mat.render_priority = -20     # o mar primeiro: respingo, fumaça e nuvem vêm por cima dele
	sea_mat.set_shader_parameter("clouds", load("res://sky/nuvens.png"))
	prop_mat.shader = load("res://shaders/obra.gdshader")
	prop_mat.set_shader_parameter("chao", tex["chao"])
	prop_mat.set_shader_parameter("obra", tex["obra"])
	prop_mat.set_shader_parameter("grain", grain)
	tree_mat.shader = load("res://shaders/arvore.gdshader")
	var cs: Array[Image] = []
	var ci: Image = (load("res://texturas/cascas.png") as Texture2D).get_image()
	if ci.is_compressed():
		ci.decompress()
	for i in 3:
		var um := ci.get_region(Rect2i(i * 512, 0, 512, 512))
		um.generate_mipmaps()
		cs.append(um)
	tex["cascas"] = Texture2DArray.new()
	tex["cascas"].create_from_images(cs)
	tree_mat.set_shader_parameter("casca", tex["cascas"])
	tuft_mat.shader = load("res://shaders/fio_solto.gdshader")
	tuft_mat.set_shader_parameter("grain", grain)
	tuft_mat.set_shader_parameter("raio", Vector3(-1.0, 0.0, 150.0))
	tree_mat.set_shader_parameter("grain", grain)
	tree_mat.set_shader_parameter("sway", 1.0)
	var vi: Image = (load("res://texturas/vultos.png") as Texture2D).get_image()
	vi.generate_mipmaps()
	tex["vultos"] = ImageTexture.create_from_image(vi)
	mata_mat.shader = tree_mat.shader
	for q in ["casca", "grain", "sway"]:
		mata_mat.set_shader_parameter(q, tree_mat.get_shader_parameter(q))
	for m in [foto_mat, pino_mat, bosque_mat]:
		m.shader = load("res://shaders/arvore_foto%s.gdshader" % ("" if luz_velha else "_u"))
		if not luz_velha:
			luz_propria.append(m)
		m.set_shader_parameter("vultos", tex["vultos"])
	campo.setup(self, grain)
	add_child(campo)

	for q in ["ondas", "espuma"]:
		var tx: Texture2D = load("res://sky/%s.png" % q)
		var ti := tx.get_image()
		ti.generate_mipmaps()
		sea_mat.set_shader_parameter(q, ImageTexture.create_from_image(ti))
	sea.mesh = _sea_mesh()
	sea.custom_aabb = AABB(Vector3(-14000, -4, -14000), Vector3(28000, 8, 28000))
	sea.material_override = sea_mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	for m in [far_mat, mid_mat]:
		m.shader = load("res://shaders/terra_longe.gdshader")
		m.set_shader_parameter("chao", tex["chao"])
		m.set_shader_parameter("chao_l", tex["chao"])
		m.set_shader_parameter("grain", grain)
	mid_mesh.material_override = mid_mat
	mid_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mid_mesh)
	far_mesh.material_override = far_mat
	far_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far_mesh)
	add_child(bosque)

	# ordem de pintura: primeiro o que está perto. O mar e os anéis de longe ficam embaixo de tudo, e antes
	# eram pintados inteiros para depois o chão cobrir
	mid_mat.render_priority = 1
	far_mat.render_priority = 2
	var sky := Sky.new()
	sky_sh.shader = load("res://shaders/ceu.gdshader")
	sky_sh.set_shader_parameter("clouds", load("res://sky/nuvens.png"))
	sky.sky_material = sky_sh
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky_mat.sky_curve = 0.1
	sky_mat.sun_angle_max = 6.0
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.7)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_density = 0.00026
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0 if som_q != 1 else 14.0
	add_child(sun)


# placa simples: o chão era o que mais pesava (6 dos 23 ms do quadro). A mesma cara, com metade da conta
var chao_u := false          # o chão resolve a própria luz: precisa receber sol, névoa e lâmpadas daqui
func pinta_chao(leve: bool, luz := true) -> void:
	chao_u = leve and luz
	var u := "_u" if luz else ""
	ground_mat.shader = load("res://shaders/terra_leve%s.gdshader" % u if leve else "res://shaders/terra.gdshader")
	liso_mat.shader = load("res://shaders/terra_campo%s.gdshader" % u if leve else "res://shaders/terra.gdshader")


# sol, névoa e até duas lâmpadas (aura, lanterna) para o chão que faz a própria luz
static var luz_velha := OS.get_environment("SW_LUZ") == "0"      # só para comparar
var luz_propria: Array = []      # quem está longe demais para ter sombra ou lâmpada e faz a própria conta do sol
const SOL_K := PI            # o motor multiplica toda luz por isto
func _luz_chao() -> void:
	if not is_inside_tree() or empty:
		return
	var sc0: Color = sun.light_color.srgb_to_linear() * (sun.light_energy if sun.visible else 0.0)
	for m in luz_propria:
		Tinta.poe(m, "sol_dir", sun.global_transform.basis.z.normalized().snapped(Vector3.ONE * 0.002))
		Tinta.poe(m, "sol_cor", (Vector3(sc0.r, sc0.g, sc0.b) * SOL_K).snapped(Vector3.ONE * 0.004))
	var nc: Color = env.fog_light_color.srgb_to_linear() * env.fog_light_energy
	for m in luz_propria:
		Tinta.poe(m, "nev_cor", Vector3(nc.r, nc.g, nc.b).snapped(Vector3.ONE * 0.004))
		Tinta.poe(m, "nev", Vector4(snappedf(env.fog_density, 0.000004) if env.fog_enabled else 0.0, snappedf(env.fog_height, 0.05), snappedf(env.fog_height_density, 0.00005) if env.fog_enabled else 0.0, 0.0))
		Tinta.poe(m, "nev_sol", (Vector3(sc0.r, sc0.g, sc0.b) * SOL_K * env.fog_sun_scatter).snapped(Vector3.ONE * 0.004))
	if not chao_u:
		return
	var sc: Color = sun.light_color.srgb_to_linear() * (sun.light_energy if sun.visible else 0.0)
	var sv := Vector3(sc.r, sc.g, sc.b)
	var ps: Array = []
	var cs: Array = []
	var cam := get_viewport().get_camera_3d()
	if cam:
		var l: Array = []
		for x in get_tree().get_nodes_in_group("lampada"):
			if x.light_energy > 0.01 and x.is_visible_in_tree():
				var d: float = x.global_position.distance_to(cam.global_position)
				if d < 60.0:
					l.append([d, x])
		l.sort_custom(func(a, b): return a[0] < b[0])
		for q in l.slice(0, 2):
			var x: OmniLight3D = q[1]
			var c: Color = x.light_color.srgb_to_linear() * x.light_energy * SOL_K * 0.92
			ps.append(Vector4(x.global_position.x, x.global_position.y, x.global_position.z, x.omni_range))
			cs.append(Vector4(c.r, c.g, c.b, x.omni_attenuation))
	for m in [ground_mat, liso_mat]:
		Tinta.poe(m, "sol_dir", sun.global_transform.basis.z.normalized().snapped(Vector3.ONE * 0.002))
		Tinta.poe(m, "sol_cor", (sv * SOL_K * 0.92).snapped(Vector3.ONE * 0.004))
		Tinta.poe(m, "nev_cor", Vector3(nc.r, nc.g, nc.b).snapped(Vector3.ONE * 0.004))
		Tinta.poe(m, "nev", Vector4(snappedf(env.fog_density, 0.000004) if env.fog_enabled else 0.0, snappedf(env.fog_height, 0.05), snappedf(env.fog_height_density, 0.00005) if env.fog_enabled else 0.0, 0.0))
		Tinta.poe(m, "nev_sol", (sv * SOL_K * env.fog_sun_scatter).snapped(Vector3.ONE * 0.004))
		if not ps.is_empty():
			m.set_shader_parameter("luz_p", ps)
			m.set_shader_parameter("luz_c", cs)
		Tinta.poe(m, "luz_n", ps.size())


func set_quality(q: int) -> void:
	quality = q
	var m = get_parent()
	radius = [2, 3, 3, 3][m.nivel("g_hor")]
	grass = m.nivel("g_cap") > 1
	arv_q = m.nivel("g_arv")
	som_q = m.nivel("g_som")
	sun.shadow_enabled = som_q > 0
	var cq: int = m.nivel("g_cap")
	campo.size([0, 22, 34, 44, 60][cq], maxi(cq - 1, 0))
	for x in [mata_mat, foto_mat]:
		x.set_shader_parameter("lod", Vector2(PERTO[arv_q], MEIO[arv_q]))
	for a in get_tree().get_nodes_in_group("arvore_solta"):
		_solta_lod(a)
	var det := 1.0 if m.nivel("g_det") > 0 else 0.0
	pinta_chao(det < 0.5)
	for x in [ground_mat, liso_mat, prop_mat, tree_mat, mata_mat, foto_mat, pino_mat, bosque_mat, tuft_mat, far_mat, mid_mat]:
		x.set_shader_parameter("fancy", det)
	sea_mat.set_shader_parameter("fancy", 1.0 if m.nivel("g_mar") > 0 else 0.0)
	# brilho estourado só no modo Anime
	env.glow_enabled = false   # pesava demais no celular; a lente faz o papel
	env.glow_intensity = 0.38
	env.glow_strength = 0.9
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.92
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	sun.directional_shadow_max_distance = 30.0


func load_planet(i: int) -> void:
	_drain()
	epoch += 1
	deep_at = Vector2(INF, INF)
	planet = i
	off_era = Vector2(INF, INF)
	# cópia solta: lista constante guarda a última leitura num lugar só, e duas linhas lendo juntas estragam a memória
	data = Planets.LIST[i].duplicate(true)
	cache.clear()
	for k in chunks:
		chunks[k].queue_free()
	chunks.clear()
	var s: int = data["seed"]
	_noise(n_cont, s, 1.3e-6, 6, FastNoiseLite.FRACTAL_FBM)
	_noise(n_reg, s + 1, 1.6e-5, 3, FastNoiseLite.FRACTAL_FBM)
	_noise(n_ridge, s + 2, 1.0 / 2600.0, 4, FastNoiseLite.FRACTAL_RIDGED)
	_noise(n_hill, s + 3, 1.0 / 420.0, 3, FastNoiseLite.FRACTAL_FBM)
	_noise(n_biome, s + 4, 1.0 / 5200.0, 3, FastNoiseLite.FRACTAL_FBM)
	_noise(n_clim, s + 5, 3.2e-6, 4, FastNoiseLite.FRACTAL_FBM)
	_noise(n_ero, s + 6, 1.0 / 560.0, 4, FastNoiseLite.FRACTAL_RIDGED)
	n_ero.fractal_weighted_strength = 0.6
	env.fog_light_color = data["hor"]
	sky_mat.sky_top_color = data["top"]
	sky_mat.sky_horizon_color = data["hor"]
	sky_mat.ground_horizon_color = data["hor"]
	sky_mat.ground_bottom_color = data["hor"].darkened(0.3)
	sea_mat.set_shader_parameter("color", data["sea"])
	for m in [ground_mat, liso_mat, far_mat, mid_mat, tuft_mat, campo.mat, campo.perto_mat]:
		m.set_shader_parameter("snow_p", 1.0 if planet == 2 else 0.0)
		m.set_shader_parameter("snow", 1.0 if planet == 2 else 0.0)
		m.set_shader_parameter("green", [1.0, 0.0, 0.0, 0.75, 0.0][planet])
		m.set_shader_parameter("green_p", [1.0, 0.0, 0.0, 0.75, 0.0][planet])
		m.set_shader_parameter("rocha", data["rock"])
		m.set_shader_parameter("pico", data["peak"])
		m.set_shader_parameter("copa", (data["leaf"] as Color).lerp(data["low"], 0.25))
		m.set_shader_parameter("soil_p", [Color(0.47, 0.39, 0.29), Color(0.66, 0.36, 0.22), Color(0.70, 0.78, 0.88), Color(0.40, 0.33, 0.30), Color(0.26, 0.20, 0.24)][planet])
	_make_props()
	# procura um lugar plano em terra firme para começar
	sitios = []
	spawn = Vector2(INF, INF)
	gelo0 = Vector2(INF, INF)
	fuji0 = Vector2(INF, INF)
	for k in 9000:
		var a := k * 2.4
		var r := 2400.0 * sqrt(float(k))
		var p := Vector2(snappedf(cos(a) * r, CHUNK), snappedf(sin(a) * r, CHUNK))
		var h := height(p.x, p.y)
		var near_mountains := n_reg.get_noise_2d(p.x, p.y)
		if h > 9.0 and h < 70.0 and near_mountains > 0.05 and near_mountains < 0.2 and absf(height(p.x + 400.0, p.y) - h) < 30.0 and absf(height(p.x, p.y - 400.0) - h) < 30.0:
			spawn = p
			spawn_h = h
			break
	if spawn.x == INF:
		spawn = Vector2.ZERO
		spawn_h = maxf(height(0, 0), 8.0)
	# a montanha que se vê da vila, um pouco ao lado de onde o sol se põe
	fuji0 = spawn + Vector2(sin(FUJI_YAW + planet * 0.5), cos(FUJI_YAW + planet * 0.5)) * 3000.0
	_acha_neve()
	sitios = Jardins.escolhe(self)
	cache.clear()
	go_to(spawn)


func _noise(n: FastNoiseLite, s: int, f: float, o: int, type: int) -> void:
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH if type == FastNoiseLite.FRACTAL_FBM else FastNoiseLite.TYPE_PERLIN
	n.seed = s
	n.frequency = f
	n.fractal_octaves = o
	n.fractal_type = type


# centraliza a cena num ponto do planeta
func go_to(p: Vector2) -> void:
	ox = snappedf(clampf(p.x, -HALF, HALF), CHUNK)
	g_q = -1
	oz = snappedf(clampf(p.y, -HALF, HALF), CHUNK)
	_place_all()
	far_center = Vector2(INF, INF)
	mid_center = Vector2(INF, INF)
	mid_mesh.mesh = null


func shift(dx: float, dz: float) -> void:
	ox += dx
	g_q = -1
	oz += dz
	_place_all()


func _place_all() -> void:
	for k in chunks:
		chunks[k].position = Vector3(k.x * CHUNK - ox, 0, k.y * CHUNK - oz)
	if mid_center.x != INF:
		mid_mesh.position = Vector3(mid_center.x - ox, 0, mid_center.y - oz)
	if far_center.x != INF:
		far_mesh.position = Vector3(far_center.x - ox, 0, far_center.y - oz)
		bosque.position = far_mesh.position


func to_abs(p: Vector3) -> Vector2:
	return Vector2(p.x + ox, p.z + oz)


# altura do relevo (x e z do planeta, em metros)
func height(x: float, z: float) -> float:
	var h := _raw(x, z)
	# aplaina o terreno em volta dos lugares
	var c := Vector2i(int(floor(x / POI)), int(floor(z / POI)))
	var p := _poi_pos(c)
	var d := Vector2(x - p.x, z - p.y).length()
	if d < 130.0 and _poi_free(c):
		var base := _raw(p.x, p.y)
		if base > 5.0 and base < 170.0:
			h = lerpf(base, h, smoothstep(48.0, 130.0, d))
	return h if sitios.is_empty() else Jardins.molda(self, h, x, z)


func _poi_pos(c: Vector2i) -> Vector2:
	var r := hash(Vector3i(c.x, c.y, planet * 7 + 3))
	return Vector2((c.x + 0.5) * POI + float(r % 401) - 200.0, (c.y + 0.5) * POI + float((r / 401) % 401) - 200.0)


func _poi_free(c: Vector2i) -> bool:
	return spawn.x == INF or Vector2((c.x + 0.5) * POI - spawn.x, (c.y + 0.5) * POI - spawn.y).length() > 950.0


# estradas de terra: ligam a vila aos lugares e um lugar ao outro, com as curvas de quem desvia de pedra
func trilhas(a: Vector2, raio: float) -> Array:
	var out: Array = []
	var c := Vector2i(int(floor(a.x / POI)), int(floor(a.y / POI)))
	var perto: Array = []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var k := c + Vector2i(dx, dz)
			var pl := place(k)
			if pl.is_empty():
				continue
			perto.append(pl["pos"])
			for v in [Vector2i(1, 0), Vector2i(0, 1)]:
				var q := place(k + v)
				if not q.is_empty() and (hash(Vector3i(k.x, k.y, v.x)) % 100) < 78:
					out.append([pl["pos"], q["pos"]])
	if spawn.x != INF and a.distance_to(spawn) < 2600.0:
		for v in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var s0 := Vector2i(int(floor(spawn.x / POI)), int(floor(spawn.y / POI)))
			for n in [1, 2]:
				var q := place(s0 + v * n)
				if not q.is_empty():
					out.append([spawn + Vector2(v) * 44.0, q["pos"]])
					break
	for s in ([] if sitios.is_empty() else Jardins.perto(self, a, raio + 130.0)):
		if s["tipo"] == "bambuzal":
			out.append(Jardins.trilha(s))
	# sem função anônima aqui: esta conta roda também em outras linhas, e o motor corrompe a memória quando
	# uma função anônima nasce numa linha e morre em outra (era o que fechava o jogo nas viagens)
	var fica: Array = []
	for e in out:
		if Geometry2D.get_closest_point_to_segment(a, e[0], e[1]).distance_to(a) < raio:
			fica.append(e)
	return fica


static func _ocupa(livres: Array, x: float, z: float, r: float) -> bool:
	for q in livres:
		if absf(q.x - x) < r and absf(q.y - z) < r:
			return true
	return false


static func _na_estrada(estr: Array, p: Vector2, r: float) -> bool:
	for e in estr:
		if na_trilha(p, e) < r:
			return true
	return false


# distância até o meio da estrada; a mesma conta está no shader do chão
static func na_trilha(p: Vector2, e: Array) -> float:
	var ab: Vector2 = e[1] - e[0]
	var l := ab.length()
	var u := ab / l
	var s := (p - (e[0] as Vector2)).dot(u)
	if s < 0.0 or s > l:
		return 99.0
	var fim := smoothstep(0.0, 60.0, s) * smoothstep(0.0, 60.0, l - s)
	var w := (sin(s * 0.021 + l * 0.37) * 7.0 + sin(s * 0.057 + l) * 3.0) * fim
	return absf((p - (e[0] as Vector2)).dot(Vector2(-u.y, u.x)) - w)


# ponto da estrada a s metros do começo, com passo para o lado; [posição, direção]
static func trilha_em(e: Array, s: float, lado := 0.0) -> Array:
	var ab: Vector2 = e[1] - e[0]
	var l := ab.length()
	var u := ab / l
	var at := func(q: float) -> Vector2:
		var fim := smoothstep(0.0, 60.0, q) * smoothstep(0.0, 60.0, l - q)
		return e[0] + u * q + Vector2(-u.y, u.x) * (sin(q * 0.021 + l * 0.37) * 7.0 + sin(q * 0.057 + l) * 3.0) * fim
	var p: Vector2 = at.call(s)
	var d: Vector2 = (at.call(s + 1.0) - p).normalized()
	return [p + Vector2(-d.y, d.x) * lado, d]


var trilha_t := 0
func _pinta_trilhas(a: Vector2) -> void:
	trilha_t -= 1
	if trilha_t > 0:
		return
	trilha_t = 20
	var l := trilhas(a, 420.0)
	l.sort_custom(func(x, y): return Geometry2D.get_closest_point_to_segment(a, x[0], x[1]).distance_to(a) < Geometry2D.get_closest_point_to_segment(a, y[0], y[1]).distance_to(a))
	var v := PackedVector4Array()
	for i in 6:
		if i < l.size():
			v.append(Vector4(l[i][0].x - ox, l[i][0].y - oz, l[i][1].x - ox, l[i][1].y - oz))
		else:
			v.append(Vector4(0, 0, 0, 0))
	for m in [ground_mat, liso_mat]:
		m.set_shader_parameter("trilha", v)
		m.set_shader_parameter("trilhas", mini(l.size(), 6))
	for m in [campo.mat, campo.perto_mat]:
		m.set_shader_parameter("trilha", v.slice(0, 2))
		m.set_shader_parameter("trilhas", mini(l.size(), 2))


# o que existe num quadrado do mapa ({} se for mar, pico ou perto do início)
func place(c: Vector2i) -> Dictionary:
	if not _poi_free(c):
		return {}
	var p := _poi_pos(c)
	var base := _raw(p.x, p.y)
	if base <= 5.0 or base >= 170.0:
		return {}
	var r := hash(Vector3i(c.y, planet * 5 + 1, c.x))
	return {"kind": tipos[r % tipos.size()], "pos": p, "h": base, "id": "%d:%d:%d" % [planet, c.x, c.y], "seed": r}


# procura em anéis o lugar mais próximo de um tipo
func nearest(kind: String, from: Vector2, skip := {}) -> Dictionary:
	var c := Vector2i(int(floor(from.x / POI)), int(floor(from.y / POI)))
	var best := {}
	var bd := INF
	for ring in 40:
		for dz in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var pl := place(c + Vector2i(dx, dz))
				if pl.is_empty() or pl["kind"] != kind or skip.has(pl["id"]):
					continue
				var d: float = from.distance_to(pl["pos"])
				if d < bd:
					bd = d
					best = pl
		if not best.is_empty() and bd < ring * POI:
			break
	return best


func _raw(x: float, z: float) -> float:
	var c: float = n_cont.get_noise_2d(x, z) + float(data["land"])
	var land := smoothstep(-0.015, 0.03, c)
	if land <= 0.0:
		return -40.0 if spawn.x == INF else _fuji(-40.0, x, z)
	var reg := smoothstep(-0.02, 0.38, n_reg.get_noise_2d(x, z))
	var hill := n_hill.get_noise_2d(x, z) * 0.5 + 0.5
	var h := lerpf(-40.0, 5.0, land) + land * hill * hill * 34.0 * (0.5 + reg)
	if reg > 0.0:
		var r := n_ridge.get_noise_2d(x, z) * 0.5 + 0.5
		h += land * reg * r * r * r * 520.0 * float(data["mount"])
	if spawn.x != INF:
		# terraços: a encosta vira degraus, como plantação de arroz
		var tk := terrace(x, z)
		if tk > 0.0 and h > 7.0 and h < 150.0:
			var s := h / 7.0
			var f := s - floorf(s)
			h = lerpf(h, (floorf(s) + smoothstep(0.62, 1.0, f)) * 7.0, tk * (1.0 - smoothstep(120.0, 150.0, h)))
		var hf := _fuji(h, x, z)
		h = hf
		# montanha não é colina grande: da meia encosta para cima a chuva abriu ravina e deixou crista
		if h > 62.0:
			var e := smoothstep(62.0, 210.0, h) * (0.5 if hf > 250.0 and hf < 700.0 and Vector2(x - fuji0.x, z - fuji0.y).length() < 1700.0 else 1.0)
			var to := n_hill.get_noise_2d(x * 0.9 + 400.0, z * 0.9 - 900.0) * 70.0
			h += (n_ero.get_noise_2d(x + to, z - to) + 0.10) * 118.0 * e
		var d := Vector2(x - spawn.x, z - spawn.y).length()
		if d < 320.0:
			h = lerpf(spawn_h, h, smoothstep(110.0, 320.0, d))
		if gelo0.x != INF:
			# o lago congelado: fundo raso de gelo, beira que sobe em barranco macio
			var dl := Vector2(x - gelo0.x, z - gelo0.y).length()
			if dl < LAGO_R + 190.0:
				h = lerpf(gelo_h + 0.9 * smoothstep(LAGO_R - 6.0, LAGO_R + 12.0, dl), h, smoothstep(LAGO_R + 14.0, LAGO_R + 190.0, dl))
	return h


# ---- a Serra Branca: uma região inteira de neve dentro de Terranova
const FRIO_R := 3400.0
var gelo0 := Vector2(INF, INF)      # o meio dela: o lago congelado
var gelo_h := 0.0
const LAGO_R := 95.0
func _acha_neve() -> void:
	if planet != 0:
		return
	# longe o bastante para ser viagem, perto o bastante para ir andando. Precisa de chão largo no meio e serra em volta
	var melhor := -INF
	var achou := gelo0
	for k in 220:
		var a := k * 2.39996
		var p := (spawn + Vector2(cos(a), sin(a)) * (5200.0 + float(k % 11) * 160.0)).snapped(Vector2(CHUNK, CHUNK))
		if p.distance_to(fuji0) < 4600.0:
			continue
		var h := _raw(p.x, p.y)
		if h < 14.0 or h > 90.0:
			continue
		var plano := 0.0
		var serra := 0.0
		var mar := 0.0
		for i in 12:
			var d := Vector2.from_angle(i * TAU / 12.0)
			plano = maxf(plano, absf(_raw(p.x + d.x * 150.0, p.y + d.y * 150.0) - h))
			var l := _raw(p.x + d.x * 1500.0, p.y + d.y * 1500.0)
			serra += clampf(l, 0.0, 260.0)
			mar += 1.0 if l < 2.0 or _raw(p.x + d.x * 2700.0, p.y + d.y * 2700.0) < 2.0 else 0.0
		var nota := serra * 0.10 - plano * 2.0 - mar * 22.0
		if nota > melhor:
			melhor = nota
			achou = p
			gelo_h = h
	gelo0 = achou


# 0 fora, 1 dentro da neve
func neve(x: float, z: float) -> float:
	if planet == 2:
		return 1.0
	if gelo0.x == INF:
		return 0.0
	var d := Vector2(x - gelo0.x, z - gelo0.y)
	var l := d.length()
	if l > FRIO_R + 700.0:
		return 0.0
	var a := atan2(d.y, d.x)
	return 1.0 - smoothstep(FRIO_R - 260.0, FRIO_R + 160.0, l + 260.0 * sin(a * 3.0 + 1.0) + 140.0 * sin(a * 7.0))


var frio := 0.0            # onde está quem joga
func no_gelo(p: Vector3) -> bool:
	return gelo0.x != INF and planet == 0 and chao_fixo == -INF and Vector2(p.x + ox - gelo0.x, p.z + oz - gelo0.y).length_squared() < LAGO_R * LAGO_R and p.y < gelo_h + 1.2


func frio_em(p: Vector3) -> float:
	return neve(p.x + ox, p.z + oz)


const FUJI := 9000.0
const FUJI_YAW := 1.9
var fuji0 := Vector2(INF, INF)

# grandes montanhas solitárias, de cume branco, uma a cada tantos quilômetros
func _cone_h(x: float, z: float, p: Vector2, r: float, top: float) -> float:
	var d := Vector2(x - p.x, z - p.y).length()
	if d >= r:
		return -1000.0
	var k := 1.0 - d / r
	# cratera na ponta e sulcos descendo pela encosta
	var a := atan2(x - p.x, z - p.y)
	var h := top * (0.22 * k + 0.78 * pow(k, 2.3))
	h -= (sin(a * 9.0 + k * 3.0) + sin(a * 17.0 - k * 5.0) * 0.5) * 16.0 * k * (1.0 - k) * 2.0
	return h - 60.0 * (1.0 - smoothstep(30.0, 110.0, d)) - 34.0


func fuji_at(c: Vector2i) -> Array:
	var r := absi(hash(Vector3i(c.x * 5 + 2, planet * 17 + 9, c.y * 3 + 7)))
	return [Vector2((c.x + 0.5) * FUJI + float(r % 3001) - 1500.0, (c.y + 0.5) * FUJI + float((r / 3001) % 3001) - 1500.0), 1500.0 + float(r % 7) * 110.0, 520.0 + float(r % 9) * 32.0]


func _fuji(h: float, x: float, z: float) -> float:
	var best := _cone_h(x, z, fuji0, 1700.0, 660.0)
	var f := fuji_at(Vector2i(int(floor(x / FUJI)), int(floor(z / FUJI))))
	if (f[0] as Vector2).distance_to(spawn) > 5200.0:
		best = maxf(best, _cone_h(x, z, f[0], f[1], f[2]))
	if best <= h - 40.0:
		return h
	# junta macio com o morro que já estava ali
	var t := clampf(0.5 + 0.5 * (best - h) / 40.0, 0.0, 1.0)
	return lerpf(h, best, t) + 40.0 * 0.5 * t * (1.0 - t)


func terrace(x: float, z: float) -> float:
	return smoothstep(0.02, 0.10, n_biome.get_noise_2d(x * 4.0 + 7000.0, z * 4.0 - 3000.0))


# clima da região: seco de um lado, gelado perto dos polos
func _climate(c: Color, x: float, z: float) -> Color:
	var k := n_clim.get_noise_2d(x, z)
	c = c.lerp(data["beach"].lerp(data["alt"], 0.35), smoothstep(0.1, 0.2, k) * 0.85)
	c = c.lerp(data["low"].darkened(0.3), smoothstep(0.1, 0.22, -k))
	var nv := neve(x, z)
	if nv > 0.0 and planet != 2:
		c = c.lerp(Color(0.9, 0.95, 1.0).lerp(Color(0.75, 0.87, 0.97), smoothstep(-0.12, 0.12, n_biome.get_noise_2d(x, z))), nv)
	return c.lerp(data["peak"], smoothstep(0.8, 0.86, absf(z) / HALF + k * 0.25))


# a cor do lugar muda em quilômetros: uma conta serve para doze metros
var cor_c := {}
var cor_p := -1
func _cor_base(x: float, z: float) -> Color:
	if cor_p != planet or cor_c.size() > 800:
		cor_c.clear()
		cor_p = planet
	var k := Vector2i(floori(x / 12.0), floori(z / 12.0))
	if not cor_c.has(k):
		var gx := (k.x + 0.5) * 12.0
		var gz := (k.y + 0.5) * 12.0
		cor_c[k] = _climate(data["low"].lerp(data["alt"], smoothstep(-0.12, 0.12, n_biome.get_noise_2d(gx, gz))), gx, gz)
		if not sitios.is_empty():
			cor_c[k] = Jardins.tinge(self, cor_c[k], gx, gz)
	return cor_c[k]


func color_at(x: float, z: float, h: float, flat: float, rapido := false) -> Color:
	var c := _cor_base(x, z) if rapido else _climate(data["low"].lerp(data["alt"], smoothstep(-0.12, 0.12, n_biome.get_noise_2d(x, z))), x, z)
	if not rapido and not sitios.is_empty():
		c = Jardins.tinge(self, c, x, z)
	if rapido and h > 5.0 and h < 7.0:
		return c
	if h > 7.0 and h < 120.0 and flat > 0.93:
		# espelho d'água dos terraços
		var tk := terrace(x, z)
		var f := fposmod(h / 7.0, 1.0)
		if tk > 0.3 and f < 0.12:
			c = c.lerp(data["sea"].lerp(data["hor"], 0.55), 0.46 * smoothstep(0.3, 0.8, tk) * (1.0 - smoothstep(0.04, 0.12, f)))
	c = c.lerp(data["beach"], 1.0 - smoothstep(1.5, 5.0, h))
	c = c.lerp(data["rock"], maxf(smoothstep(110.0, 190.0, h), 1.0 - smoothstep(0.72, 0.86, flat)))
	c = c.lerp(data["peak"], smoothstep(250.0, 310.0, h) * smoothstep(0.5, 0.7, flat))
	return c


# cor para o mapa
func map_color(x: float, z: float, coarse := false) -> Color:
	if absf(x) > HALF or absf(z) > HALF:
		return Color(0.03, 0.03, 0.07)
	if coarse:
		# de muito longe só importam continentes, climas e cordilheiras
		var c: float = n_cont.get_noise_2d(x, z) + float(data["land"])
		if c < 0.0:
			return data["sea"].darkened(clampf(-c * 3.0, 0.0, 0.4))
		var reg := smoothstep(0.0, 0.36, n_reg.get_noise_2d(x, z))
		var col := _climate(data["low"], x, z)
		col = col.lerp(data["rock"], reg * 0.85)
		col = col.lerp(data["peak"], smoothstep(0.75, 1.0, reg) * 0.8)
		return col if c > 0.006 else data["beach"]
	var h := height(x, z)
	if h < 0.0:
		return data["sea"].darkened(clampf(-h / 40.0, 0.0, 1.0) * 0.35)
	return color_at(x, z, h, 1.0).darkened(0.12 * float(int(h / 40.0) % 2))


func _corner(ix: int, iz: int) -> float:
	var k := Vector2i(ix, iz)
	if cache.has(k):
		return cache[k]
	if cache.size() > 6000:
		cache.clear()
	var h := height(ix * CELL, iz * CELL)
	cache[k] = h
	return h


# chão exatamente igual aos triângulos desenhados (posição da cena)
var empty := false       # no espaço não existe chão
var dive := false        # mergulhando: o chão é o fundo do mar

# no mesmo quadro, meia dúzia de gente pergunta pelo mesmo ponto: a última resposta fica guardada
var g_x := INF
var g_z := INF
var g_y := 0.0
var g_q := -1
var chao_fixo := -INF          # dentro da masmorra o chão é a laje, não o morro lá embaixo
func ground(x: float, z: float) -> float:
	if chao_fixo != -INF:
		return chao_fixo
	if x == g_x and z == g_z and g_q == Engine.get_process_frames():
		return g_y
	var y := _ground(x, z)
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		g_x = x
		g_z = z
		g_y = y
		g_q = Engine.get_process_frames()
	return y


func _ground(x: float, z: float) -> float:
	if empty:
		return -100000.0
	var t := _terrain(x, z)
	if not sitios.is_empty():
		# lago fundo: ele boia, não anda no fundo
		var ly := lago_y(x, z)
		if not is_nan(ly) and t < ly - 0.7:
			return maxf(t, lerpf(ly - 0.7, ly - 1.22, smoothstep(ly - 0.9, ly - 2.2, t)))
	return t if dive else maxf(t, lerpf(-0.7, -1.22, smoothstep(-0.9, -3.0, t)))


# posição absoluta -> altura e quanto sobe por metro para cada lado
func chao_e_ladeira(x: float, z: float) -> Vector3:
	if empty:
		return Vector3(-100000.0, 0, 0)
	var ax := x / CELL
	var az := z / CELL
	var ix := floori(ax)
	var iz := floori(az)
	var fx := ax - ix
	var fz := az - iz
	var h10 := _corner(ix + 1, iz)
	var h01 := _corner(ix, iz + 1)
	if fx + fz <= 1.0:
		var h00 := _corner(ix, iz)
		return Vector3(h00 + (h10 - h00) * fx + (h01 - h00) * fz, (h10 - h00) / CELL, (h01 - h00) / CELL)
	var h11 := _corner(ix + 1, iz + 1)
	return Vector3(h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz), (h11 - h01) / CELL, (h11 - h10) / CELL)


func _terrain(x: float, z: float) -> float:
	var ax := (x + ox) / CELL
	var az := (z + oz) / CELL
	var ix := int(floor(ax))
	var iz := int(floor(az))
	var fx := ax - ix
	var fz := az - iz
	var h10 := _corner(ix + 1, iz)
	var h01 := _corner(ix, iz + 1)
	if fx + fz <= 1.0:
		var h00 := _corner(ix, iz)
		return h00 + (h10 - h00) * fx + (h01 - h00) * fz
	var h11 := _corner(ix + 1, iz + 1)
	return h11 + (h01 - h11) * (1.0 - fx) + (h10 - h11) * (1.0 - fz)


# longe de casas e da sala de treino
func open_field(x: float, z: float) -> bool:
	# praça e ruas da vila são de pedra
	var tx := x - spawn.x
	var tz := z - spawn.y
	if absf(tx) < 50.0 and absf(tz) < 50.0:
		if tx * tx + tz * tz < 150.0 or minf(absf(tx), absf(tz)) < 2.2:
			return false
	if absf(x - spawn.x - 62.0) < 7.0 and absf(z - spawn.y + 20.0) < 7.0:
		return false
	var p := _poi_pos(Vector2i(int(floor(x / POI)), int(floor(z / POI))))
	return absf(x - p.x) > 34.0 or absf(z - p.y) > 34.0


# altura da água do lago neste ponto, ou NAN
func lago_y(x: float, z: float) -> float:
	for s in sitios:
		if s["tipo"] == "lago":
			var q: Vector2 = s["pos"]
			var dx: float = x + ox - q.x
			var dz: float = z + oz - q.y
			if dx * dx + dz * dz < 1764.0:
				return float(s["h"]) - 0.62
	return NAN


func is_water(x: float, z: float) -> bool:
	if empty:
		return false
	return _terrain(x, z) < -0.1


func deep_water(x: float, z: float) -> bool:
	return not empty and _terrain(x, z) < -2.2


func normal(x: float, z: float) -> Vector3:
	var e := 2.0
	return Vector3(ground(x - e, z) - ground(x + e, z), e * 2.0, ground(x, z - e) - ground(x, z + e)).normalized()


# ---------- blocos ----------
func _build_chunk(k: Vector2i, ep: int) -> void:
	var x0 := k.x * CHUNK
	var z0 := k.y * CHUNK
	var w := N + 3
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	for j in w:
		for i in w:
			hs[j * w + i] = height(x0 + (i - 1) * CELL, z0 + (j - 1) * CELL)
	var r := _grid(N, CELL, hs, x0, z0, 0.0, UVS_NEAR)
	_skirt(r["arr"], N, 26.0)
	# vegetação e pedras
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(k.x, k.y, planet))
	var props: Array = [[], [], [], [], [], []]
	var grove := smoothstep(0.02, 0.30, n_hill.get_noise_2d(x0 * 0.55 + 900.0, z0 * 0.55))
	# recantos deste pedaço: nada nasce em cima deles
	var livres: Array = []
	for cz in range(int(floor((z0 - 14.0) / Recantos.CELA)), int(floor((z0 + CHUNK + 14.0) / Recantos.CELA)) + 1):
		for cx in range(int(floor((x0 - 14.0) / Recantos.CELA)), int(floor((x0 + CHUNK + 14.0) / Recantos.CELA)) + 1):
			var rc: Dictionary = Recantos.na_cela(self, Vector2i(cx, cz))
			if not rc.is_empty():
				livres.append(rc["pos"] - Vector2(x0, z0))
	var estr := trilhas(Vector2(x0 + CHUNK * 0.5, z0 + CHUNK * 0.5), CHUNK)
	_separa(r, estr, x0, z0)
	var density := int(8.0 + 10.0 * clampf(n_biome.get_noise_2d(x0, z0) * 2.0 + 0.4, 0.0, 1.0))
	var esparsas := density
	if planet != 4:
		density += 74
	var especie := species(k)
	var sit: Dictionary = {} if sitios.is_empty() else Jardins.em(self, x0 + CHUNK * 0.5, z0 + CHUNK * 0.5, 96.0)
	if especie == 7:
		# bambuzal: fechado, com a trilha aberta no meio e a beira irregular
		density = 0
		var passo := 3.7
		var minha: Array = Jardins.trilha(sit)
		for gx in int(CHUNK / passo):
			for gz in int(CHUNK / passo):
				var px := (gx + 0.12 + rng.randf() * 0.76) * passo
				var pz := (gz + 0.12 + rng.randf() * 0.76) * passo
				var at := Vector2(x0 + px, z0 + pz)
				var d: float = at.distance_to(sit["pos"])
				if d > 104.0 + 16.0 * n_hill.get_noise_2d(at.x * 9.0, at.y * 9.0) or na_trilha(at, minha) < 2.5 + rng.randf() * 0.5 or d < 10.5 or _ocupa(livres, px, pz, 5.0) or _na_estrada(estr, at, 3.0):
					continue
				var o := (int(pz / CELL) + 1) * w + int(px / CELL) + 1
				var y := minf(minf(hs[o], hs[o + 1]), minf(hs[o + w], hs[o + w + 1]))
				var s := rng.randf_range(0.82, 1.12)
				props[0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.88, 1.1), s)), Vector3(px, y, pz)))
	for q in density:
		var px := rng.randf() * CHUNK
		var pz := rng.randf() * CHUNK
		var i := int(px / CELL) + 1
		var j := int(pz / CELL) + 1
		var h := minf(minf(hs[j * w + i], hs[j * w + i + 1]), minf(hs[(j + 1) * w + i], hs[(j + 1) * w + i + 1]))
		var big := maxf(maxf(hs[j * w + i], hs[j * w + i + 1]), maxf(hs[(j + 1) * w + i], hs[(j + 1) * w + i + 1]))
		var kind := 1 if rng.randf() < lerpf(0.26, 0.07, grove) or big - h > 5.0 else 0
		# o bosque tem miolo e tem beira: a árvore só vinga onde a mata alcança
		if q >= esparsas and (kind == 1 or rng.randf() > _mata(x0 + px, z0 + pz)):
			continue
		if h < 3.0 or (kind == 0 and h > 170.0):
			continue
		if Vector2(x0 + px - spawn.x, z0 + pz - spawn.y).length() < 62.0:
			continue
		if not sit.is_empty() and Jardins.limpo(sit, x0 + px, z0 + pz, 5.0):
			continue
		var pc := Vector2i(int(floor((x0 + px) / POI)), int(floor((z0 + pz) / POI)))
		if _poi_pos(pc).distance_to(Vector2(x0 + px, z0 + pz)) < 44.0:
			continue
		if gelo0.x != INF and Vector2(x0 + px, z0 + pz).distance_to(gelo0) < LAGO_R + 10.0:
			continue
		if _ocupa(livres, px, pz, 8.5) or _na_estrada(estr, Vector2(x0 + px, z0 + pz), 3.6):
			continue
		var s := lerpf(0.8, 2.1, pow(rng.randf(), 1.5)) if kind == 0 else lerpf(0.5, 2.6, pow(rng.randf(), 2.2))
		# altura exata do chão naquele ponto, enterrando um pouco mais na ladeira
		var fx := px / CELL - (i - 1)
		var fz := pz / CELL - (j - 1)
		var o := j * w + i
		var y := hs[o] + (hs[o + 1] - hs[o]) * fx + (hs[o + w] - hs[o]) * fz if fx + fz <= 1.0 else hs[o + w + 1] + (hs[o + w] - hs[o + w + 1]) * (1.0 - fx) + (hs[o + 1] - hs[o + w + 1]) * (1.0 - fz)
		props[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.25), s)), Vector3(px, y - 0.08 - minf((big - h) * (0.05 if kind == 0 else 0.09), 0.5), pz)))
	# moitas: a mesma copa, pequena e enterrada até a folha encostar no chão. Bosque sem nada embaixo parece parque
	if int(data["prop"]) < 2 and especie != 7:
		for q in 40:
			var px := rng.randf() * CHUNK
			var pz := rng.randf() * CHUNK
			var at := Vector2(x0 + px, z0 + pz)
			var kk := rng.randf()
			if not sit.is_empty() and Jardins.limpo(sit, at.x, at.y, 3.0) or kk > _mata(at.x, at.y) + 0.10 or gelo0.x != INF and at.distance_to(gelo0) < LAGO_R + 10.0 or at.distance_to(spawn) < 62.0 or _ocupa(livres, px, pz, 5.0) or _na_estrada(estr, at, 3.2) or _poi_pos(Vector2i(int(floor(at.x / POI)), int(floor(at.y / POI)))).distance_to(at) < 44.0:
				continue
			var i := int(px / CELL)
			var j := int(pz / CELL)
			var fx := px / CELL - i
			var fz := pz / CELL - j
			var o := (j + 1) * w + i + 1
			var h := hs[o] + (hs[o + 1] - hs[o]) * fx + (hs[o + w] - hs[o]) * fz if fx + fz <= 1.0 else hs[o + w + 1] + (hs[o + w] - hs[o + w + 1]) * (1.0 - fx) + (hs[o + 1] - hs[o + w + 1]) * (1.0 - fz)
			if h < 5.0 or h > 165.0:
				continue
			var s := rng.randf_range(0.26, 0.56)
			props[0].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.15, s, s * 1.15)), Vector3(px, h - 3.1 * s, pz)))
	var tint: Array = []
	r["tint"] = tint
	if grass:
		for q in 150:
			var px := rng.randf() * CHUNK
			var pz := rng.randf() * CHUNK
			var i := int(px / CELL)
			var j := int(pz / CELL)
			var fx := px / CELL - i
			var fz := pz / CELL - j
			var o := (j + 1) * w + i + 1
			var h := hs[o] + (hs[o + 1] - hs[o]) * fx + (hs[o + w] - hs[o]) * fz if fx + fz <= 1.0 else hs[o + w + 1] + (hs[o + w] - hs[o + w + 1]) * (1.0 - fx) + (hs[o + 1] - hs[o + w + 1]) * (1.0 - fz)
			if h > 4.0 and h < 150.0 and especie != 7 and (planet != 0 or rng.randf() > neve(x0 + px, z0 + pz) * 0.92 and Vector2(x0 + px, z0 + pz).distance_to(gelo0) > LAGO_R + 6.0) and (sit.is_empty() or not Jardins.limpo(sit, x0 + px, z0 + pz, 1.0)) and not _ocupa(livres, px, pz, 3.4) and not _na_estrada(estr, Vector2(x0 + px, z0 + pz), 2.0):
				var s := rng.randf_range(0.7, 1.5)
				tint.append(Color(color_at(x0 + px, z0 + pz, h, 1.0), 0.0))
				props[2].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(px, h - 0.03, pz)))
	# marcos soltos: ossada, círculo de pedras ou torre caída
	if rng.randf() < 0.1 and sit.is_empty():
		var i := rng.randi_range(4, N - 3)
		var j := rng.randi_range(4, N - 3)
		var h := hs[(j + 1) * w + i + 1]
		var at := Vector2(x0 + i * CELL, z0 + j * CELL)
		if h > 5.0 and h < 160.0 and at.distance_to(spawn) > 200.0 and (gelo0.x == INF or at.distance_to(gelo0) > LAGO_R + 40.0) and at.distance_to(_poi_pos(Vector2i(int(floor(at.x / POI)), int(floor(at.y / POI))))) > 110.0:
			props[3 + rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(i * CELL, h - 0.3, j * CELL)))
	# SUSUKI: nas colinas abertas, longe da mata. Quatro montes por bloco, para a placa esquecer o que ficou longe
	var susu: Array = [[], [], [], []]
	var branco := neve(x0 + CHUNK * 0.5, z0 + CHUNK * 0.5)
	if planet in [0, 3] and branco < 0.3 and especie != 7 and n_hill.get_noise_2d(x0 * 0.35 - 2100.0, z0 * 0.35 + 700.0) > 0.02:
		for q in 900:
			var px := rng.randf() * CHUNK
			var pz := rng.randf() * CHUNK
			var at := Vector2(x0 + px, z0 + pz)
			var m := smoothstep(0.06, 0.24, n_hill.get_noise_2d(at.x * 0.35 - 2100.0, at.y * 0.35 + 700.0)) * smoothstep(0.38, 0.62, n_hill.get_noise_2d(at.x * 6.0, at.y * 6.0) * 0.5 + 0.62)
			if rng.randf() > m or _mata(at.x, at.y) > 0.25 or at.distance_to(spawn) < 190.0 or _ocupa(livres, px, pz, 5.0) or _na_estrada(estr, at, 3.0) or not sit.is_empty() and Jardins.limpo(sit, at.x, at.y, 3.0):
				continue
			if _poi_pos(Vector2i(int(floor(at.x / POI)), int(floor(at.y / POI)))).distance_to(at) < 46.0:
				continue
			var i := int(px / CELL)
			var j := int(pz / CELL)
			var fx := px / CELL - i
			var fz := pz / CELL - j
			var o := (j + 1) * w + i + 1
			var h := hs[o] + (hs[o + 1] - hs[o]) * fx + (hs[o + w] - hs[o]) * fz if fx + fz <= 1.0 else hs[o + w + 1] + (hs[o + w] - hs[o + w + 1]) * (1.0 - fx) + (hs[o + 1] - hs[o + w + 1]) * (1.0 - fz)
			if h < 6.0 or h > 150.0:
				continue
			var s := rng.randf_range(0.75, 1.25)
			var qd := (0 if px < 64.0 else 1) + (0 if pz < 64.0 else 2)
			susu[qd].append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)).scaled(Vector3(s, s, s)), Vector3(px - 32.0 - 64.0 * (qd & 1), h - 0.04, pz - 32.0 - 64.0 * (qd >> 1))))
	r["susu"] = []
	for q in 4:
		r["susu"].append(_empacota(susu[q], []))
	r["props"] = props
	# a lista de árvores e pedras já sai pronta para a placa de vídeo: na linha principal é uma entrega só
	var bufs: Array = []
	for t in 6:
		bufs.append(_empacota(props[t], tint if t == 2 else []))
	r["bufs"] = bufs
	# quem está em cada quadrado de 16 m: achar as árvores de perto não pode custar uma volta na lista inteira
	var cel := {}
	for i in props[0].size():
		var o: Vector3 = props[0][i].origin
		var kc := Vector2i(int(o.x / 16.0), int(o.z / 16.0))
		if not cel.has(kc):
			cel[kc] = []
		cel[kc].append(i)
	r["cel"] = cel
	r["k"] = k
	r["ep"] = ep
	lock.lock()
	ready_list.append(r)
	lock.unlock()


const UVS_NEAR := 0.07

func _grid(n: int, cell: float, hs: PackedFloat32Array, x0: float, z0: float, drop: float, uvs: float) -> Dictionary:
	var w := n + 3
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var c := (n + 1) * (n + 1)
	verts.resize(c)
	norms.resize(c)
	cols.resize(c)
	uv.resize(c)
	var q := 0
	for j in n + 1:
		for i in n + 1:
			var o := (j + 1) * w + i + 1
			var h := hs[o]
			var nn := Vector3(hs[o - 1] - hs[o + 1], 2.0 * cell, hs[o - w] - hs[o + w]).normalized()
			# o anel fica um pouco abaixo do perto, mas terra é terra: rebaixada sem conta, a baixada sumia debaixo do mar
			verts[q] = Vector3(i * cell, maxf(h - drop, minf(h * 1.5, 4.0 if drop > 5.0 else 0.8)) if h > 0.0 else h - drop, j * cell)
			norms[q] = nn
			var cq := color_at(x0 + i * cell, z0 + j * cell, h, nn.y)
			cq.a = _mata(x0 + i * cell, z0 + j * cell) if h > 3.0 and h < 170.0 else 0.0
			cols[q] = cq
			uv[q] = Vector2(fposmod(x0, 12800.0) + i * cell, fposmod(z0, 12800.0) + j * cell) * uvs
			q += 1
	idx.resize(n * n * 6)
	q = 0
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for v in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				idx[q] = v
				q += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	return {"arr": arr}


# campo comum de um lado, trecho raro (barranco, praia, serra, estrada, saia do bloco) do outro: cada um com a sua pintura
func _separa(r: Dictionary, estr: Array, x0: float, z0: float) -> void:
	var arr: Array = r["arr"]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var chao := (N + 1) * (N + 1)
	var bom := PackedByteArray()
	bom.resize(v.size())
	for i in chao:
		# no alto a pedra aparece antes: quanto mais alto, mais deitado o chão tem de ser para ainda ser campo
		var y := v[i].y
		var alta := smoothstep(105.0, 185.0, y + 12.0) * (1.0 - smoothstep(0.90, 1.02, n[i].y))
		if n[i].y > 0.915 and y > 7.6 and y < 129.0 and alta < 0.22 and not _na_estrada(estr, Vector2(x0 + v[i].x, z0 + v[i].z), 20.0):
			bom[i] = 1
	var comum := PackedInt32Array()
	var raro := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if bom[ix[t]] == 1 and bom[ix[t + 1]] == 1 and bom[ix[t + 2]] == 1:
			comum.append_array([ix[t], ix[t + 1], ix[t + 2]])
		else:
			raro.append_array([ix[t], ix[t + 1], ix[t + 2]])
	# quase tudo raro (ou quase nada comum): não vale um desenho a mais
	if comum.size() < 90:
		comum.clear()
		raro = ix
	r["comum"] = comum
	r["raro"] = raro


# quanto de bosque há neste ponto (0 campo aberto, 1 mata fechada); some em volta da vila
func _mata(x: float, z: float) -> float:
	var g := smoothstep(0.02, 0.24, n_hill.get_noise_2d(x * 0.55 + 900.0, z * 0.55))
	return g * smoothstep(120.0, 260.0, Vector2(x - spawn.x, z - spawn.y).length())


# saia: paredinha para baixo na borda, para não aparecer fresta entre uma malha e outra
func _skirt(arr: Array, n: int, depth: float) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var no: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var co: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var w := n + 1
	var rim: Array = []
	for i in n:
		rim.append(i)
	for j in n:
		rim.append(j * w + n)
	for i in n:
		rim.append(n * w + n - i)
	for j in n:
		rim.append((n - j) * w)
	var first := v.size()
	for k in rim:
		v.append(v[k] - Vector3(0, depth, 0))
		no.append(no[k])
		co.append(co[k])
		uv.append(uv[k])
	for q in rim.size():
		var p := (q + 1) % rim.size()
		idx.append_array([rim[q], first + q, rim[p], rim[p], first + q, first + p])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = no
	arr[Mesh.ARRAY_COLOR] = co
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx


# malha de longe (horizonte de 9 km) ou do meio (2 km); quem esconde a sobreposição é o shader
func _build_ring(cx: float, cz: float, ep: int, cell: float, n: int, drop: float, uvs: float, mid: bool) -> void:
	var x0 := cx - cell * n * 0.5
	var z0 := cz - cell * n * 0.5
	var w := n + 3
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	for j in w:
		for i in w:
			hs[j * w + i] = height(x0 + (i - 1) * cell, z0 + (j - 1) * cell)
	var r := _grid(n, cell, hs, x0, z0, drop, uvs)
	if mid:
		_skirt(r["arr"], n, 90.0)
	else:
		r["bosque"] = _bosque(cx, cz, x0, z0)
	r["c"] = Vector2(x0, z0)
	r["ep"] = ep
	lock.lock()
	if mid:
		mid_result = r
	else:
		far_result = r
	lock.unlock()


# As árvores de perto acabam a poucas centenas de metros; dali em diante a planície ficava pelada e lisa feito mar.
# Aqui nascem os bosques do horizonte: uma folha de papel por árvore, agrupadas por região (a espécie se decide depois)
const BOSQUE := 1900.0
func _bosque(cx: float, cz: float, x0: float, z0: float) -> Dictionary:
	var por := {}
	var c := 160.0
	var n := int(BOSQUE / c)
	var bx := floori(cx / c)
	var bz := floori(cz / c)
	var rng := RandomNumberGenerator.new()
	for j in range(bz - n, bz + n + 1):
		for i in range(bx - n, bx + n + 1):
			if Vector2(i - bx, j - bz).length() > n:
				continue
			rng.seed = hash(Vector3i(i, j, planet + 77))
			var m := _mata((i + 0.5) * c, (j + 0.5) * c)
			for q in 2 + int(9.0 * m) + rng.randi() % 3:
				var x := (i + rng.randf()) * c
				var z := (j + rng.randf()) * c
				var s := lerpf(1.1, 2.3, pow(rng.randf(), 1.5))
				var giro := rng.randf() * TAU
				var alto := rng.randf_range(0.85, 1.2)
				if Vector2(x - spawn.x, z - spawn.y).length() < 190.0:
					continue
				var h := height(x, z)
				if gelo0.x != INF and Vector2(x, z).distance_to(gelo0) < LAGO_R + 10.0:
					continue
				if h < 4.0 or h > 165.0:
					continue
				var k := Vector2i(floori(x / CHUNK / 4.0), floori(z / CHUNK / 4.0))
				if not por.has(k):
					por[k] = []
				por[k].append(Transform3D(Basis(Vector3.UP, giro).scaled(Vector3(s, s * alto, s)), Vector3(x - x0, h - 0.5, z - z0)))
	for k in por:
		por[k] = _empacota(por[k], [])
	return por


func _planta_bosque(por: Dictionary) -> void:
	for x in bosque.get_children():
		x.queue_free()
	var tipo := {}
	for k in por:
		var e := species(k * 4)
		if e < 0 or e == 7:
			continue
		if not tipo.has(e):
			tipo[e] = PackedFloat32Array()
		tipo[e].append_array(por[k])
	for e in tipo:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = trees[e][3]
		mm.instance_count = tipo[e].size() / 12
		mm.buffer = tipo[e]
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = bosque_mat
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bosque.add_child(x)
	bosque.position = far_mesh.position


func _drain() -> void:
	for k in pending:
		WorkerThreadPool.wait_for_task_completion(pending[k])
	pending.clear()
	if far_task >= 0:
		WorkerThreadPool.wait_for_task_completion(far_task)
		far_task = -1
	if mid_task >= 0:
		WorkerThreadPool.wait_for_task_completion(mid_task)
		mid_task = -1
	if deep_task >= 0:
		WorkerThreadPool.wait_for_task_completion(deep_task)
		deep_task = -1
	mid_result = {}
	ready_list.clear()
	far_result = {}


func _exit_tree() -> void:
	_drain()


# chamado a cada quadro com a posição do jogador
const Lab = preload("res://scripts/lab.gd")
var parado := false           # o Raio-X mede o jogo sem as contas do mapa
func update(pos: Vector3) -> void:
	if empty or parado:
		return
	if Lab.medindo == null:
		_atualiza(pos)
		return
	var t0 := Time.get_ticks_usec()
	_atualiza(pos)
	Lab.medindo["mundo"] = Lab.medindo.get("mundo", 0) + Time.get_ticks_usec() - t0


func _mede(n: String, f: Callable) -> void:
	if Lab.medindo == null:
		f.call()
		return
	var t0 := Time.get_ticks_usec()
	f.call()
	Lab.medindo[n] = Lab.medindo.get(n, 0) + Time.get_ticks_usec() - t0


var vistas = null             # a abertura: vários lugares prontos de uma vez (vistas.gd)
var quem_era := Vector3.INF
var olho_era := Vector3.INF
var olho_l := Vector3.INF
var off_era := Vector2(INF, INF)
func _atualiza(pos: Vector3) -> void:
	var a := to_abs(pos)
	var c := Vector2i(int(floor(a.x / CHUNK)), int(floor(a.y / CHUNK)))
	var eye := get_viewport().get_camera_3d()
	sea.position = Vector3(eye.global_position.x, 0, eye.global_position.z) if eye else Vector3(pos.x, 0, pos.z)
	_mede("m_fundo", _deep.bind(a))
	Tinta.poe(sea_mat, "offset", Vector2(fposmod(ox, 100000.0), fposmod(oz, 100000.0)))
	if off_era != Vector2(ox, oz):
		off_era = Vector2(ox, oz)
		var fz := Vector4(gelo0.x - ox, gelo0.y - oz, FRIO_R, 0.0) if gelo0.x != INF else Vector4(0, 0, -1, 0)
		for m in [ground_mat, liso_mat, prop_mat, tree_mat, mata_mat, foto_mat, pino_mat, bosque_mat, tuft_mat, far_mat, mid_mat] + luz_propria:
			m.set_shader_parameter("frio", fz)
			m.set_shader_parameter("offset", Vector2(fposmod(ox, 12800.0), fposmod(oz, 12800.0)))
	if pos.distance_squared_to(quem_era) > 0.0009:
		quem_era = pos
		tuft_mat.set_shader_parameter("who", pos)
		mata_mat.set_shader_parameter("quem", pos)
		if Jardins.mat_planta:
			Jardins.mat_planta.set_shader_parameter("quem", pos)
	_sacode_tudo(get_process_delta_time())
	var ol: Vector3 = eye.global_position if eye else pos
	# o retrato da árvore longe vira para a câmera: um palmo de câmera não muda o ângulo dele
	if ol.distance_squared_to(olho_era) > 0.0025:
		olho_era = ol
		tree_mat.set_shader_parameter("olho", ol)
		mata_mat.set_shader_parameter("olho", ol)
	if ol.distance_squared_to(olho_l) > 0.09:
		olho_l = ol
		for m in [foto_mat, pino_mat, bosque_mat]:
			m.set_shader_parameter("olho", ol)
	_arvores_perto(ol, get_process_delta_time())
	_mede("m_trilha", _pinta_trilhas.bind(a))
	_mede("m_capim", campo.update.bind(pos))
	if vistas != null:
		vistas.passo()
		return
	# recebe o que ficou pronto (no máximo 2 por quadro, para não engasgar)
	for q in 2 if chunks.size() < 9 else 1:
		lock.lock()
		var r: Dictionary = ready_list.pop_front() if not ready_list.is_empty() else {}
		lock.unlock()
		if r.is_empty():
			break
		var k: Vector2i = r["k"]
		if pending.has(k):
			WorkerThreadPool.wait_for_task_completion(pending[k])
			pending.erase(k)
		if r["ep"] == epoch and not chunks.has(k) and maxi(absi(k.x - c.x), absi(k.y - c.y)) <= radius + 1:
			_mede("m_bloco", _commit.bind(r))
	if c != quadra:
		quadra = c
		mudou = true
	if not mudou and pending.is_empty() and far_task < 0 and mid_task < 0 and maxf(absf(mid_center.x + MID_CELL * MID_N * 0.5 - a.x), absf(mid_center.y + MID_CELL * MID_N * 0.5 - a.y)) <= 150.0:
		_mede("m_solido", _solids.bind(c))
		_furo(c)
		return
	mudou = false
	# descarta blocos distantes
	for k in chunks.keys():
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > radius + 1:
			chunks[k].queue_free()
			chunks.erase(k)
	_solids(c)
	# pede os que faltam, do mais perto para o mais longe
	if pending.size() < 4:
		for ring in radius + 1:
			for dz in range(-ring, ring + 1):
				for dx in range(-ring, ring + 1):
					if maxi(absi(dx), absi(dz)) != ring or pending.size() >= 4:
						continue
					var k := c + Vector2i(dx, dz)
					if not chunks.has(k) and not pending.has(k):
						pending[k] = WorkerThreadPool.add_task(_build_chunk.bind(k, epoch))
	# anéis de longe
	lock.lock()
	var fr := far_result
	var mr := mid_result
	far_result = {}
	mid_result = {}
	lock.unlock()
	if not fr.is_empty():
		if far_task >= 0:
			WorkerThreadPool.wait_for_task_completion(far_task)
			far_task = -1
		if fr["ep"] == epoch:
			far_center = fr["c"]
			far_mesh.mesh = _to_mesh(fr["arr"])
			far_mesh.position = Vector3(far_center.x - ox, 0, far_center.y - oz)
			_planta_bosque(fr["bosque"])
	if not mr.is_empty():
		if mid_task >= 0:
			WorkerThreadPool.wait_for_task_completion(mid_task)
			mid_task = -1
		if mr["ep"] == epoch:
			mid_center = mr["c"]
			get_parent().lab.nota("anel do meio")
			mid_mesh.mesh = _to_mesh(mr["arr"])
			mid_mesh.position = Vector3(mid_center.x - ox, 0, mid_center.y - oz)
	var fm := far_center + Vector2.ONE * FAR_CELL * FAR_N * 0.5
	if far_task < 0 and (far_center.x == INF or maxf(absf(fm.x - a.x), absf(fm.y - a.y)) > FAR_CELL * 2.0):
		far_task = WorkerThreadPool.add_task(_build_ring.bind(snappedf(a.x, FAR_CELL), snappedf(a.y, FAR_CELL), epoch, FAR_CELL, FAR_N, 14.0, 0.02, false))
	var half := MID_CELL * MID_N * 0.5
	var mm := mid_center + Vector2.ONE * half
	if mid_task < 0 and (mid_center.x == INF or maxf(absf(mm.x - a.x), absf(mm.y - a.y)) > 150.0):
		mid_task = WorkerThreadPool.add_task(_build_ring.bind(snappedf(a.x, MID_CELL), snappedf(a.y, MID_CELL), epoch, MID_CELL, MID_N, 1.6, 0.05, true))
	# onde o detalhe está completo, a malha de trás abre um buraco: nada de morro oco
	full = -1
	while full < radius:
		var ok := true
		for dz in range(-full - 1, full + 2):
			for dx in range(-full - 1, full + 2):
				if maxi(absi(dx), absi(dz)) == full + 1 and not chunks.has(c + Vector2i(dx, dz)):
					ok = false
		if not ok:
			break
		full += 1
	_furo(c)


var full := -1
var mudou := true              # só refaz a conta dos blocos quando algo mudou
var quadra := Vector2i(1 << 30, 0)
func _furo(c: Vector2i) -> void:
	var mm := mid_center + Vector2.ONE * MID_CELL * MID_N * 0.5
	var half := MID_CELL * MID_N * 0.5
	Tinta.poe(mid_mat, "hole", Vector3((c.x + 0.5) * CHUNK - ox, (c.y + 0.5) * CHUNK - oz, (full + 0.5) * CHUNK - 3.0 if full >= 0 else -1.0))
	Tinta.poe(bosque_mat, "vazio", Vector3((c.x + 0.5) * CHUNK - ox, (c.y + 0.5) * CHUNK - oz, (full + 0.5) * CHUNK if full >= 0 else 60.0))
	Tinta.poe(far_mat, "hole", Vector3(mm.x - ox, mm.y - oz, half - 20.0) if mid_mesh.mesh else Vector3(0, 0, -1))


func _to_mesh(arr: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func missing() -> int:
	return pending.size()


static func _empacota(l: Array, cores: Array) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	var passo := 16 if not cores.is_empty() else 12
	b.resize(l.size() * passo)
	for i in l.size():
		var t: Transform3D = l[i]
		var o := i * passo
		b[o] = t.basis.x.x
		b[o + 1] = t.basis.y.x
		b[o + 2] = t.basis.z.x
		b[o + 3] = t.origin.x
		b[o + 4] = t.basis.x.y
		b[o + 5] = t.basis.y.y
		b[o + 6] = t.basis.z.y
		b[o + 7] = t.origin.y
		b[o + 8] = t.basis.x.z
		b[o + 9] = t.basis.y.z
		b[o + 10] = t.basis.z.z
		b[o + 11] = t.origin.z
		if passo == 16:
			var c: Color = cores[i]
			b[o + 12] = c.r
			b[o + 13] = c.g
			b[o + 14] = c.b
			b[o + 15] = c.a
	return b


# em metros: a árvore inteira, a simplificada, e daí em diante a foto
const PERTO := [6.0, 7.5, 13.0, 24.0]
const MEIO := [22.0, 26.0, 40.0, 75.0]
const SOMBRA := 30.0
# as árvores inteiras são poucas e mudam de lugar com o jogador: uma lista por espécie e distância, em vez do bloco todo de 128 m.
# 0-7 de perto, 8-15 do meio, 16-23 só a sombra. O que está atrás da câmera não entra
var perto_mm: Array = []
var perto_t := 0.0
var perto_c := Vector3.ZERO
var perto_d := Vector3.ZERO
func _arvores_perto(pos: Vector3, delta: float) -> void:
	perto_t -= delta
	var dobra: bool = not get_parent().player.lua.verga.is_empty() if get_parent().player != null and get_parent().player.lua != null else false
	var eye := get_viewport().get_camera_3d()
	var dir := -eye.global_transform.basis.z if eye else Vector3.FORWARD
	var h := Vector3(dir.x, 0, dir.z)
	var tudo := h.length() < 0.5          # olhando muito para baixo ou para cima: em volta inteiro
	h = h.normalized()
	if not dobra and pos.distance_squared_to(perto_c) < (4.0 if perto_t > 0.0 else 0.04) and h.dot(perto_d) > (0.97 if perto_t > 0.0 else 0.999):
		return
	perto_t = 0.4
	perto_c = pos
	perto_d = h
	if perto_mm.is_empty():
		for i in 24:
			var x := MultiMeshInstance3D.new()
			x.multimesh = MultiMesh.new()
			x.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			x.material_override = mata_mat
			x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if i < 16 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			x.custom_aabb = AABB(Vector3(-110, -60, -110), Vector3(220, 160, 220))
			add_child(x)
			perto_mm.append(x)
	var R0: float = PERTO[arv_q]
	var R1: float = MEIO[arv_q]
	var l: Array = []
	for i in 24:
		l.append([])
	for k in chunks:
		var no: Node3D = chunks[k]
		var kind: int = no.get_meta("kind", -1)
		if kind < 0:
			continue
		var q := Vector2(pos.x - no.position.x, pos.z - no.position.z)
		if q.distance_to(q.clamp(Vector2.ZERO, Vector2(CHUNK, CHUNK))) > R1:
			continue
		var mms: Array = no.get_meta("mms")[0]
		if mms.is_empty():
			continue
		var lista: Array = no.get_meta("props")[0]
		var c := pos - no.position
		var cel: Dictionary = no.get_meta("cel")
		var perto_i: Array = []
		for cz in range(maxi(floori((c.z - R1) / 16.0), 0), mini(floori((c.z + R1) / 16.0), 7) + 1):
			for cx in range(maxi(floori((c.x - R1) / 16.0), 0), mini(floori((c.x + R1) / 16.0), 7) + 1):
				perto_i.append_array(cel.get(Vector2i(cx, cz), []))
		for i in perto_i:
			var o: Vector3 = (lista[i] as Transform3D).origin
			var d2 := o.distance_squared_to(c)
			if d2 >= R1 * R1 or kind == 7 and d2 > 484.0:
				continue
			var t: Transform3D = mms[0].get_instance_transform(i)
			t.origin += no.position - pos
			if som_q > 1 and d2 < SOMBRA * SOMBRA:
				l[16 + kind].append(t)
			var v := o - c
			if tudo or d2 < 100.0 or v.x * h.x + v.z * h.z > sqrt(v.x * v.x + v.z * v.z) * 0.10:
				# árvore grande tem folha grande: ela vira a de perto um pouco antes
				var e := R0 * clampf(t.basis.y.length() * 0.8, 0.8, 1.4) if kind != 7 else 7.0
				l[kind if d2 < e * e else 8 + kind].append(t)
	for i in 24:
		var x: MultiMeshInstance3D = perto_mm[i]
		x.visible = not l[i].is_empty()
		x.position = pos
		if x.visible:
			var m: Mesh = trees[i % 8][i / 8]
			if x.multimesh.mesh != m:
				x.multimesh.instance_count = 0
				x.multimesh.mesh = m
			x.multimesh.instance_count = l[i].size()
			x.multimesh.buffer = _empacota(l[i], [])
	for m in [mata_mat, foto_mat]:
		m.set_shader_parameter("centro", pos)


# árvore solta (praça, quintal): as mesmas três distâncias
# no Baixo, com a tela menor, a de perto e a do meio dão o mesmo desenho já a 6,5 m, com um terço dos triângulos
const SOLTA := [6.5, 11.0, 11.0, 11.0]


func _solta_lod(n: Node3D) -> void:
	var a: float = SOLTA[arv_q] * float(n.get_meta("k"))
	(n.get_child(0) as MeshInstance3D).visibility_range_end = a
	(n.get_child(1) as MeshInstance3D).visibility_range_begin = a


func arvore(kind: int, k := 1.0) -> Node3D:
	var n := Node3D.new()
	n.set_meta("k", k)
	n.add_to_group("arvore_solta")
	for i in 4:
		var x := MeshInstance3D.new()
		x.mesh = trees[kind][mini(i, 2)]
		x.material_override = tree_mat
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if i < 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		x.visibility_range_begin = [0.0, 11.0 * k, 48.0 * k, 0.0][i]
		x.visibility_range_end = [11.0 * k, 48.0 * k, 0.0, 48.0 * k][i]
		n.add_child(x)
	_solta_lod(n)
	return n


func _commit(r: Dictionary) -> void:
	get_parent().lab.nota("bloco de mapa")
	mudou = true
	var k: Vector2i = r["k"]
	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	var m := ArrayMesh.new()
	if not r["comum"].is_empty():
		r["arr"][Mesh.ARRAY_INDEX] = r["comum"]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r["arr"])
	mi.mesh = m
	mi.set_surface_override_material(0, ground_mat if r["comum"].is_empty() else liso_mat)
	if not r["comum"].is_empty() and not r["raro"].is_empty():
		var ar: Array = r["arr"].duplicate()
		ar[Mesh.ARRAY_INDEX] = r["raro"]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		mi.set_surface_override_material(1, ground_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	var mms: Array = [[], [], [], [], [], []]
	node.set_meta("props", r["props"])
	node.set_meta("mms", mms)
	var kind := species(k)
	node.set_meta("kind", kind)
	node.set_meta("cel", r["cel"])
	for t in 6:
		var list: Array = r["props"][t]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var wood: bool = t == 0 and kind >= 0
		mm.use_colors = t == 2
		mm.mesh = trees[kind][3] if wood else prop_mesh[t]      # o bloco inteiro é retrato; quem está perto sai da lista de cima
		mm.instance_count = list.size()
		mm.buffer = r["bufs"][t]
		mms[t].append(mm)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = foto_mat if wood else (tuft_mat if t == 2 else prop_mat)
		if wood:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if t == 2:
			# moita: de perto fio a fio; passando de uma centena de metros, meia dúzia de fios dá o mesmo desenho
			mmi.visibility_range_end = 96.0
			var lm := MultiMesh.new()
			lm.transform_format = MultiMesh.TRANSFORM_3D
			lm.use_colors = true
			lm.mesh = moita_longe
			lm.instance_count = list.size()
			lm.buffer = r["bufs"][t]
			mms[t].append(lm)
			var lmi := MultiMeshInstance3D.new()
			lmi.multimesh = lm
			lmi.material_override = tuft_mat
			lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lmi.visibility_range_begin = 96.0
			lmi.visibility_range_end = 150.0
			node.add_child(lmi)
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mmi)
	for q in 4:
		var bu: PackedFloat32Array = r["susu"][q]
		if bu.is_empty():
			continue
		var sm := MultiMesh.new()
		sm.transform_format = MultiMesh.TRANSFORM_3D
		sm.mesh = Jardins._malha("susuki")
		sm.instance_count = bu.size() / 12
		sm.buffer = bu
		var si := MultiMeshInstance3D.new()
		si.multimesh = sm
		si.material_override = Jardins.planta(self)
		si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		si.position = Vector3(32.0 + 64.0 * (q & 1), 0, 32.0 + 64.0 * (q >> 1))
		si.visibility_range_end = 125.0
		node.add_child(si)
	node.position = Vector3(k.x * CHUNK - ox, 0, k.y * CHUNK - oz)
	add_child(node)
	chunks[k] = node


# ---------- árvores, pinheiros, pedras e cristais ----------
func _blob(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, sides: int, rows: int) -> void:
	if rec != null and minf(r.x, r.z) > 0.3:
		rec.append([c, r])
	for j in rows:
		for i in sides:
			var q: Array = []
			for e in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * e[0] / sides + (e[1] % 2) * 0.4
				var b: float = PI * e[1] / rows
				q.append(Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a)))
			for t in [0, 2, 1, 0, 3, 2]:   # sentido certo: antes a pedra saía do avesso e parecia oca
				var d: Vector3 = q[t]
				st.set_color(col)
				st.set_normal(d)
				st.set_uv(Vector2(d.x, d.y))
				st.add_vertex(c + d * r)


var rec = null              # quando é lista, anota os blocos arredondados para virarem colisão


# pedra de verdade: bola facetada e amassada, fechada por todos os lados. Devolve os pontos para a colisão
func _boulder(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, seed_: int) -> PackedVector3Array:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var v: Array = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var fc := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var at := func(d: Vector3) -> Vector3:
		d = d.normalized()
		var h := hash(Vector3i((d * 997.0).round()) + Vector3i(seed_, 0, 0))
		var k := 0.86 + 0.2 * float(h % 1000) / 1000.0
		var p := d * k
		p.y = minf(p.y, 0.72)      # topo achatado, dá para pisar em cima
		return c + p * r
	var pts := PackedVector3Array()
	for i in range(0, fc.size(), 3):
		var a: Vector3 = v[fc[i]].normalized()
		var b: Vector3 = v[fc[i + 1]].normalized()
		var d: Vector3 = v[fc[i + 2]].normalized()
		var ab := (a + b).normalized()
		var bd := (b + d).normalized()
		var da := (d + a).normalized()
		for tri in [[a, ab, da], [ab, b, bd], [da, bd, d], [ab, bd, da]]:
			var p := [at.call(tri[0]), at.call(tri[1]), at.call(tri[2])]
			var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
			if n.dot((p[0] + p[1] + p[2]) / 3.0 - c) < 0.0:
				n = -n
				p = [p[0], p[2], p[1]]
			for q in [0, 2, 1]:
				# quina arredondada: metade da face, metade do volume
				var rn: Vector3 = ((p[q] - c) / (r * r)).normalized()
				st.set_color(col)
				st.set_normal((n * 0.55 + rn * 0.45).normalized())
				st.set_uv(Vector2(p[q].x + p[q].y * 0.6, p[q].z + p[q].y * 0.4) * 0.3)
				st.add_vertex(p[q])
				pts.append(p[q])
	return pts


# ---------- colisão do que nasce solto no mapa ----------
const NEAR := 1            # só os blocos em volta do jogador têm corpo sólido
var solid_pts: Array = []  # por tipo: lista de cascas de pontos, no tamanho original
var solid_tri: Array = []  # marcos grandes: a própria malha


var moita_longe: ArrayMesh
func _solids(c: Vector2i) -> void:
	for k in chunks:
		if maxi(absi(k.x - c.x), absi(k.y - c.y)) > NEAR + 1 and chunks[k].has_meta("solid"):
			for b in chunks[k].get_meta("solid"):
				b.queue_free()
			chunks[k].remove_meta("solid")
	for dz in range(-NEAR, NEAR + 1):
		for dx in range(-NEAR, NEAR + 1):
			var k := c + Vector2i(dx, dz)
			if chunks.has(k) and not chunks[k].has_meta("solid"):
				_solidify(chunks[k])
				return    # um bloco por quadro, para não engasgar


func _solidify(node: Node3D) -> void:
	var bodies: Array = []
	var props: Array = node.get_meta("props")
	for t in [0, 1, 3, 4, 5]:
		if props[t].is_empty():
			continue
		var body := StaticBody3D.new()
		body.collision_layer = 2 if t == 0 else 4      # 2 árvores, 4 pedras e marcos
		body.collision_mask = 0
		var mms: Array = node.get_meta("mms")[t]
		if t == 0 and int(node.get_meta("kind", -1)) == 7:
			continue      # o bambu cede para ele passar
		for i in props[t].size():
			var tr: Transform3D = props[t][i]
			if mms[0].get_instance_transform(i).basis.x.length() < 0.01:
				continue   # já foi quebrado
			var parts: Array = []
			if t == 0 and tr.basis.y.length() < 0.7:
				continue   # moita: passa por dentro
			if t >= 3:
				if solid_tri[t] == null:
					solid_tri[t] = prop_mesh[t].create_trimesh_shape()
				parts.append([solid_tri[t], tr])
			elif t == 0 and int(node.get_meta("kind", -1)) >= 0:
				var cy2 := CylinderShape3D.new()
				var s2 := tr.basis.get_scale()
				cy2.radius = 0.34 * s2.x
				cy2.height = 4.6 * s2.y
				parts.append([cy2, Transform3D(Basis.IDENTITY, tr.origin + Vector3(0, cy2.height * 0.5, 0))])
			elif t == 0 and solid_pts[0] is Vector2:
				var cy := CylinderShape3D.new()
				var s := tr.basis.get_scale()
				cy.radius = solid_pts[0].x * s.x
				cy.height = solid_pts[0].y * s.y
				parts.append([cy, Transform3D(Basis.IDENTITY, tr.origin + Vector3(0, cy.height * 0.5, 0))])
			else:
				for hull in solid_pts[t]:
					var cx := ConvexPolygonShape3D.new()
					var pp := PackedVector3Array()
					for p in hull:
						pp.append(tr.basis * p)
					cx.points = pp
					parts.append([cx, Transform3D(Basis.IDENTITY, tr.origin)])
			for q in parts:
				var cs := CollisionShape3D.new()
				cs.shape = q[0]
				cs.transform = q[1]
				if t < 2:
					cs.set_meta("prop", [mms, i, t])
				body.add_child(cs)
		node.add_child(body)
		bodies.append(body)
	node.set_meta("solid", bodies)


# em alta velocidade a pedra ou a árvore não segura ninguém: estoura
# pancada perto: árvore, planta e capim em volta sentem
var trancos := [[Vector3.ZERO, 0.0, 1.0, 9.0], [Vector3.ZERO, 0.0, 1.0, 9.0]]      # lugar, força, alcance, há quanto tempo
var tranco_on := false
func tranco(p: Vector3, forca: float, raio: float) -> void:
	var i := 0 if trancos[0][3] > trancos[1][3] else 1
	trancos[i] = [p, minf(forca, 3.0), raio, 0.0]
	tranco_on = true


func _sacode_tudo(delta: float) -> void:
	if not tranco_on:
		return
	var a: Array = []
	var b: Array = []
	tranco_on = false
	for t in trancos:
		t[3] += delta
		if t[3] > 2.6:
			t[1] = 0.0
		else:
			tranco_on = true
		a.append(Vector4(t[0].x, t[0].y, t[0].z, t[2]))
		b.append(Vector2(t[1], t[3]))
	for m in [tree_mat, mata_mat, pino_mat, bosque_mat, Jardins.mat_planta]:
		if m:
			m.set_shader_parameter("tranco", a)
			m.set_shader_parameter("tranco_f", b)


func smash(cs: Node, fx, vel: Vector3) -> bool:
	if cs == null or not cs.has_meta("prop"):
		return false
	var m: Array = cs.get_meta("prop")
	var body := cs.get_parent()
	for mm in m[0]:
		mm.set_instance_transform(m[1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -500, 0)))
	var at: Vector3 = (cs as Node3D).global_position + Vector3(0, 0.6 if m[2] == 1 else 0.0, 0)
	for o in body.get_children():
		if o.has_meta("prop") and o.get_meta("prop")[1] == m[1]:
			o.set_deferred("disabled", true)
			o.remove_meta("prop")
	fx.debris(at, 9 if m[2] == 1 else 5, 6.0 + minf(vel.length() * 0.15, 8.0), 0.8)
	fx.dust(at, 7, 2.6)
	fx.sound("crack", 0.9 + randf() * 0.3, -4.0)
	fx.shake(0.12)
	return true


# altura do que dá para pisar: relevo, pedra, telhado ou muro
func stand(space: PhysicsDirectSpaceState3D, p: Vector3, up := 0.6, down := 0.6) -> float:
	var g := ground(p.x, p.z)
	var ray := PhysicsRayQueryParameters3D.create(p + Vector3(0, up, 0), p - Vector3(0, down, 0), 7)
	var hit := space.intersect_ray(ray)
	if not hit.is_empty() and hit["normal"].y > 0.55:
		return maxf(g, hit["position"].y)
	return g


func _cone(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, col: Color, sides: int) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := [Vector3(cos(a) * r0, y0, sin(a) * r0), Vector3(cos(a) * r1, y1, sin(a) * r1), Vector3(cos(b) * r1, y1, sin(b) * r1), Vector3(cos(b) * r0, y0, sin(b) * r0)]
		for t in [0, 2, 1, 0, 3, 2]:   # estava do avesso: dava para ver o lado de dentro
			st.set_color(col)
			st.set_normal(Vector3(p[t].x, (r0 - r1) * 0.5, p[t].z).normalized() if r0 + r1 > 0.0 else Vector3.UP)
			st.set_uv(Vector2(i, y0))
			st.add_vertex(p[t])


func _make_props() -> void:
	var leaf: Color = data["leaf"]
	var trunk := Color(0.42, 0.28, 0.2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match int(data["prop"]):
		0:  # árvore de copa redonda
			_cone(st, 0.0, 3.4, 0.3, 0.2, trunk, 6)
		1:  # pinheiro com neve
			_cone(st, 0.0, 1.4, 0.28, 0.24, trunk, 6)
			_cone(st, 1.1, 3.4, 1.9, 0.5, leaf, 8)
			_cone(st, 2.6, 4.9, 1.45, 0.35, leaf.lightened(0.1), 8)
			_cone(st, 4.1, 6.4, 1.0, 0.0, Color(0.95, 0.98, 1.0), 8)
		2:  # torre de pedra
			var rk := Color(data["rock"], 0.5)
			_cone(st, -0.6, 3.0, 2.3, 1.8, rk, 11)
			_cone(st, 3.0, 6.5, 1.75, 1.5, Color(data["alt"], 0.5), 11)
			_cone(st, 6.5, 9.0, 1.9, 1.3, rk.lightened(0.1), 11)
			_cone(st, 9.0, 9.1, 1.3, 0.0, Color(data["low"], 0.5), 11)
		_:  # cristais
			_cone(st, 0.0, 4.6, 0.8, 0.0, leaf, 5)
			_blob(st, Vector3(1.0, 1.0, 0.3), Vector3(0.5, 1.7, 0.5), leaf.lightened(0.25), 5, 3)
			_blob(st, Vector3(-0.8, 0.8, -0.5), Vector3(0.45, 1.3, 0.45), leaf.darkened(0.15), 5, 3)
	var rock := SurfaceTool.new()
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r1 := _boulder(rock, Vector3(0, 0.42, 0), Vector3(1.55, 1.25, 1.25), Color(data["rock"].lightened(0.08), 0.5), 3)
	var r2 := _boulder(rock, Vector3(1.35, 0.2, 0.75), Vector3(0.75, 0.75, 0.7), Color(data["rock"].darkened(0.05), 0.5), 8)
	solid_tri = [null, null, null, null, null, null]
	solid_pts = [[Vector2(0.32, 4.2), Vector2(0.55, 5.2), Vector2(2.0, 9.0), Vector2(0.75, 3.6)][clampi(int(data["prop"]), 0, 3)], [r1, r2]]
	var tuft := SurfaceTool.new()
	tuft.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gc: Color = data["low"].darkened(0.12)
	for i in 6:
		var a := TAU * i / 6.0
		var o := Vector3(cos(a), 0, sin(a)) * 0.22
		var side := Vector3(-sin(a), 0, cos(a)) * 0.05
		for v in [[o - side, 0.0], [o * 1.9 + Vector3(0, 0.5 + 0.16 * (i % 3), 0), 0.25], [o + side, 0.0]]:
			tuft.set_color(gc.lightened(v[1]))
			tuft.set_normal(Vector3.UP)
			tuft.set_uv(Vector2.ZERO)
			tuft.add_vertex(v[0])
	var bone := SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ivory := Color(0.86, 0.81, 0.68, 0.4)
	for i in 7:
		var r := 4.2 - absf(i - 2.5) * 0.55
		for sgn in [-1.0, 1.0]:
			for k in 5:
				var a0 := PI * 0.5 * k / 5.0
				_blob(bone, Vector3(sgn * cos(a0) * r * 0.72, sin(a0) * r + 0.2, i * 1.9 - 6.0), Vector3(0.34, 0.55, 0.24), ivory.darkened(0.03 * i), 5, 3)
		_blob(bone, Vector3(0, r + 0.2, i * 1.9 - 6.0), Vector3(0.45, 0.4, 1.0), ivory, 5, 3)
	_blob(bone, Vector3(0, 1.2, 9.5), Vector3(1.6, 1.3, 2.4), ivory, 7, 4)
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := TAU * i / 9.0
		_blob(ring, Vector3(cos(a) * 7.0, 1.4 + (i % 3) * 0.5, sin(a) * 7.0), Vector3(0.75, 2.4 + (i % 3) * 0.6, 0.5), Color(data["rock"].lightened(0.1 * (i % 2)), 0.5), 9, 6)
	var tower := SurfaceTool.new()
	tower.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cone(tower, 0.0, 7.0, 2.6, 2.2, Color(data["rock"].lightened(0.18), 0.6), 14)
	_cone(tower, 7.0, 9.6, 2.3, 1.5, Color(data["rock"].lightened(0.1), 0.6), 12)
	_blob(tower, Vector3(5.5, 1.0, 1.5), Vector3(3.2, 1.3, 1.7), Color(data["rock"].lightened(0.14), 0.6), 10, 6)
	_blob(tower, Vector3(9.4, 0.6, 2.8), Vector3(1.4, 0.9, 1.2), Color(data["rock"], 0.5), 9, 5)
	trees = []
	for i in mata.N:
		if i in mata.WHERE[planet] or planet in [0, 3]:
			trees.append([mata.malha(i, 0), mata.malha(i, 1), mata.malha(i, 2), mata.vulto(i)])
		else:
			trees.append([null, null, null, null])
	for m in [tree_mat, mata_mat, foto_mat, pino_mat, bosque_mat]:
		m.set_shader_parameter("cores", mata.cores(leaf))
	var tm: ArrayMesh = campo.moita(18, 2, 0.42, 5, 0.72, 18)
	moita_longe = campo.moita(6, 1, 0.42, 5, 0.72, 6)
	# vértice repetido vira um só: a mesma imagem com bem menos conta na placa de vídeo
	for q in [st, rock, bone, ring, tower]:
		q.index()
	prop_mesh = [st.commit(), rock.commit(), tm, bone.commit(), ring.commit(), tower.commit()]


var escuro := 0.0      # formas.gd: o céu pesa durante a transformação
var raio := 0.0        # clarão de relâmpago
var gray := 0.0        # céu fechado: 0 limpo, 1 tempestade

# dia e noite: um dia dura 16 minutos
func advance(delta: float) -> void:
	# o nascer e o pôr do sol passam devagar: é para dar tempo de olhar
	var gold: bool = (clock > 0.695 and clock < 0.775) or (clock > 0.225 and clock < 0.285)
	clock = fposmod(clock + delta / (3000.0 if gold else 900.0), 1.0)
	var up := sin((clock - 0.25) * TAU)
	night = 1.0 - smoothstep(-0.12, 0.25, up)
	var dusk := smoothstep(0.0, 0.75, clampf(1.0 - absf(up - 0.12) * 3.2, 0.0, 1.0))
	var a := (clock - 0.25) * 180.0 / 0.5
	# o sol que se vê desce até o horizonte; a luz que pinta o chão nunca fica rasa demais, senão tudo vira sombra
	var high := 66.0 * pow(absf(up), 0.85)
	sun.rotation_degrees = Vector3(-clampf(high, 3.0, 66.0), 35.0 + a * 0.35, 0)
	sun_dir = sun.global_transform.basis.z
	sun.rotation_degrees.x = -clampf(high, 21.0, 66.0)
	sun.light_color = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.66, 0.30), dusk).lerp(Color(0.62, 0.72, 1.0), night)
	sun.light_energy = lerpf(0.96, 0.80, night) + 0.34 * dusk
	if planet == 2:
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.90, 0.84), dusk * 0.75)
	var top: Color = data["top"]
	var hor: Color = data["hor"]
	top = top.lerp(Color(0.02, 0.03, 0.1), night * 0.92)
	top = top.lerp(Color(0.34, 0.36, 0.60), dusk * 0.55)
	hor = hor.lerp(Color(1.0, 0.60, 0.26), dusk * 0.92).lerp(Color(0.09, 0.12, 0.26), night * 0.9)
	var gray := clampf(maxf(self.gray, escuro), 0.0, 1.0)
	if gray > 0.0:
		var g := hor.lerp(top, 0.5).get_luminance()
		var dull := Color(g, g, g * 1.06).lerp(hor, 0.25)
		top = top.lerp(dull * 0.62, gray)
		hor = hor.lerp(dull * 0.88, gray)
		sun.light_energy *= 1.0 - 0.38 * gray
		sun.light_color = sun.light_color.lerp(Color(0.86, 0.90, 1.0), gray * 0.7)
	# quem se transforma puxa a noite para perto (formas.gd); o raio devolve o dia por um instante
	if escuro > 0.0:
		top = top.lerp(Color(0.03, 0.03, 0.06), escuro * 0.72)
		hor = hor.lerp(Color(0.10, 0.09, 0.12), escuro * 0.62)
		sun.light_energy *= 1.0 - 0.45 * escuro
	if raio > 0.0:
		top = top.lerp(Color(0.80, 0.86, 1.0), raio * 0.7)
		hor = hor.lerp(Color(0.92, 0.95, 1.0), raio * 0.8)
		sun.light_energy += raio * 0.9
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	env.fog_light_color = hor
	sky_t += delta
	env.sky_rotation.y = sky_t * 0.0016   # as nuvens andam
	sky_mat.sky_cover_modulate = Color(1.0, 1.0, 1.0, 0.96 if planet != 4 else 0.25).lerp(Color(1.0, 0.74, 0.50, 0.95), dusk).lerp(Color(0.16, 0.19, 0.32, 0.5), night)
	_big_sun(dusk * (1.0 - gray))
	if not _pinta_agora(delta):
		return
	Tinta.poe(sea_mat, "dusk", dusk * (1.0 - gray))
	Tinta.poe(sea_mat, "sky", hor)
	Tinta.poe(sea_mat, "night", night)
	Tinta.poe(sea_mat, "swell", 1.0 + 0.7 * gray)
	Tinta.poe(sea_mat, "zenith", top)
	Tinta.poe(sea_mat, "cover", sky_mat.sky_cover_modulate)
	Tinta.poe(sea_mat, "turn", -env.sky_rotation.y / TAU)
	Tinta.poe(sea_mat, "sun_dir", sun_dir)
	Tinta.poe(sea_mat, "sun_color", sun.light_color)
	Tinta.poe(sea_mat, "color", data["sea"].darkened(night * 0.6) if planet != 4 else data["sea"])


# disco grande do sol, longe, atrás das montanhas; só aparece quando o dia vira
# malha do mar em anéis: fina embaixo de você, larga no horizonte
func _sea_mesh() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 84
	var rings: Array = [0.0]
	var r := 1.6
	while r < 13500.0:
		rings.append(r)
		r += clampf(r * 0.105, 1.6, 3000.0)
	for i in rings.size():
		for k in seg:
			var a := TAU * (k + 0.5 * (i % 2)) / seg
			s.set_normal(Vector3.UP)
			s.add_vertex(Vector3(cos(a) * rings[i], 0, sin(a) * rings[i]))
	for i in rings.size() - 1:
		for k in seg:
			var a := i * seg + k
			var b := i * seg + (k + 1) % seg
			var c := a + seg
			var d := b + seg
			for v in ([a, c, b, b, c, d] if i % 2 == 0 else [a, d, b, a, c, d]):
				s.add_index(v)
	s.index()
	return s.commit()


# mapa da fundura em volta: é ele que faz o raso ficar turquesa e a espuma quebrar na praia
const DEEP_N := 112
const DEEP_SIZE := 2240.0
var deep_task := -1
var deep_at := Vector2(INF, INF)
var deep_new := Vector2.ZERO
var deep_img: Image
var deep_tex: ImageTexture

func _deep_job(c: Vector2) -> void:
	var d := PackedByteArray()
	d.resize(DEEP_N * DEEP_N)
	var st := DEEP_SIZE / DEEP_N
	for j in DEEP_N:
		for i in DEEP_N:
			var h := _raw(c.x + (i + 0.5) * st, c.y + (j + 0.5) * st)
			d[j * DEEP_N + i] = int(clampf((h + 15.0) / 20.0, 0.0, 1.0) * 255.0)
	deep_img = Image.create_from_data(DEEP_N, DEEP_N, false, Image.FORMAT_L8, d)


func _deep(a: Vector2) -> void:
	if deep_task >= 0:
		if not WorkerThreadPool.is_task_completed(deep_task):
			return
		WorkerThreadPool.wait_for_task_completion(deep_task)
		deep_task = -1
		deep_at = deep_new
		if deep_tex == null:
			deep_tex = ImageTexture.create_from_image(deep_img)
			sea_mat.set_shader_parameter("fundo", deep_tex)
		else:
			deep_tex.update(deep_img)
	elif deep_at.x == INF or maxf(absf(a.x - deep_at.x - DEEP_SIZE * 0.5), absf(a.y - deep_at.y - DEEP_SIZE * 0.5)) > 420.0:
		deep_new = Vector2(snappedf(a.x - DEEP_SIZE * 0.5, 20.0), snappedf(a.y - DEEP_SIZE * 0.5, 20.0))
		deep_task = WorkerThreadPool.add_task(_deep_job.bind(deep_new))
	if deep_at.x != INF:
		Tinta.poe(sea_mat, "fundo_at", Vector3(deep_at.x - ox, deep_at.y - oz, DEEP_SIZE))


# altura da onda num ponto: o corpo que boia sobe e desce com ela
# o céu e o mar mudam devagar: repintar cinco vezes por segundo basta. Mexer no céu em todo quadro fazia o aparelho refazer o reflexo dele inteiro
var pinta_t := 0.0
var pinta_k := Vector4.ZERO
var pinta_n := 0
func _pinta_agora(delta: float) -> bool:
	pinta_t -= delta
	var k := Vector4(clock, gray, float(planet), night)
	if pinta_t <= 0.0 or absf(k.x - pinta_k.x) > 0.0008 or absf(k.y - pinta_k.y) > 0.02 or k.z != pinta_k.z:
		pinta_t = 0.2
		pinta_k = k
		pinta_n = 2
		return true
	return false


var tampa := -1.0
func paint_sky() -> void:
	var tp: float = 0.0 if get_parent().nuvens != null and get_parent().nuvens.on else 1.0
	if pinta_n <= 0 and tp == tampa:
		return
	pinta_n -= 1
	tampa = tp
	paint_mats()
	sky_sh.set_shader_parameter("top", sky_mat.sky_top_color)
	sky_sh.set_shader_parameter("hor", sky_mat.sky_horizon_color)
	sky_sh.set_shader_parameter("low", sky_mat.ground_bottom_color.lerp(sky_mat.sky_horizon_color, 0.5))
	# com a nuvem de vapor ligada, a pintada do fundo sai
	var cv: Color = sky_mat.sky_cover_modulate
	cv.a *= tp
	sky_sh.set_shader_parameter("cover", cv)
	sky_sh.set_shader_parameter("sun_dir", sun_dir)
	sky_sh.set_shader_parameter("sun_color", sun.light_color)
	sky_sh.set_shader_parameter("disc", clampf(sky_mat.sun_angle_max / 6.0, 0.0, 1.0) * (1.0 - night))
	sky_sh.set_shader_parameter("glow", (1.0 - night) * (1.0 - gray * 0.8) * smoothstep(-0.05, 0.05, sun_dir.y))
	sky_sh.set_shader_parameter("stars", night * (1.0 - gray))


# de que espécie é o bosque deste pedaço (-1: pedra ou cristal)
func species(k: Vector2i) -> int:
	if not sitios.is_empty():
		var s := Jardins.em(self, (k.x + 0.5) * CHUNK, (k.y + 0.5) * CHUNK)
		if not s.is_empty() and s["tipo"] == "bambuzal":
			return 7
	if planet == 0 and neve((k.x + 0.5) * CHUNK, (k.y + 0.5) * CHUNK) > 0.4:
		return 3 if absi(hash(Vector3i(floori(k.x / 4.0), floori(k.y / 4.0), 5))) % 4 != 0 else 6      # pinheiro e cedro: o que aguenta neve
	var h := absi(hash(Vector3i(floori(k.x / 4.0), floori(k.y / 4.0), planet * 3 + 1)))
	if int(data["prop"]) >= 2 and h % 10 < (5 if planet == 1 else 7):
		return -1
	var l: Array = mata.WHERE[planet]
	return l[(h / 10) % l.size()]


func paint_mats() -> void:
	var sl: Color = sky_mat.sky_horizon_color.lerp(sky_mat.sky_top_color, 0.42)
	sl = sl.lerp(Color(0.38, 0.46, 0.74), night * 0.8)
	if planet == 4:
		sl = sl.lerp(Color(0.78, 0.60, 0.86), 0.75)
	var fl: Color = (data["low"] as Color).darkened(0.55).lerp(sun.light_color * 0.3, 0.3) * lerpf(1.0, 0.45, night)
	for m in [ground_mat, liso_mat, prop_mat, tree_mat, mata_mat, foto_mat, pino_mat, bosque_mat, tuft_mat, far_mat, mid_mat, campo.mat, campo.perto_mat]:
		Tinta.poe(m, "sky_light", sl)
		Tinta.poe(m, "floor_light", fl)


func wave_at(x: float, z: float, shore := -1.0) -> float:
	var t := Time.get_ticks_msec() * 0.001
	var p := Vector2(x + fposmod(ox, 100000.0), z + fposmod(oz, 100000.0))
	var y := 0.0
	for w in [[0.87, 0.49, 63.0, 0.44], [0.42, 0.91, 38.0, 0.27], [0.99, -0.12, 22.0, 0.16]]:
		var k: float = TAU / w[2]
		y += w[3] * sin(k * (w[0] * p.x + w[1] * p.y) - sqrt(9.8 * k) * t)
	return y * (shore if shore >= 0.0 else smoothstep(0.0, -7.0, _terrain(x, z)))


var disc: MeshInstance3D
var sun_dir := Vector3(0.3, 0.6, 0.4)

func _big_sun(k: float) -> void:
	# névoa: fina de dia, dourada no fim da tarde, grossa e baixa de manhã cedo
	var early := smoothstep(0.215, 0.25, clock) * (1.0 - smoothstep(0.29, 0.36, clock))
	env.fog_density = lerpf(lerpf(0.00026, 0.00060, k), 0.0013, early * 0.75)
	# a névoa baixa fica no fundo do vale onde a câmera está: medida de longe, ela cobria tudo de laranja
	var olho := get_viewport().get_camera_3d()
	var vale := spawn_h
	if olho != null:
		vale = minf(spawn_h, ground(olho.global_position.x, olho.global_position.z))
	env.fog_height = vale - 14.0
	env.fog_height_density = 0.0045 * early + 0.004 * k
	if disc == null:
		disc = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(24000, 24000)
		disc.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/sol.gdshader")
		m.set_shader_parameter("grain", ground_mat.get_shader_parameter("grain"))
		m.render_priority = -100
		disc.material_override = m
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.extra_cull_margin = 16000.0
		add_child(disc)
	var cam := get_viewport().get_camera_3d()
	disc.visible = k > 0.02 and cam != null
	if not disc.visible:
		env.fog_sun_scatter = 0.0
		sky_mat.sun_angle_max = 6.0
		return
	var d := sun_dir
	env.fog_sun_scatter = 0.55 * k
	sky_mat.sun_angle_max = lerpf(6.0, 0.0, minf(1.0, k * 4.0))
	disc.global_position = cam.global_position + d * 6200.0
	disc.look_at(cam.global_position, Vector3.UP)
	disc.rotate_object_local(Vector3.UP, PI)
	var m: ShaderMaterial = disc.material_override
	m.set_shader_parameter("power", k * 0.58)
	m.set_shader_parameter("ground_y", -tan(asin(clampf(d.y, 0.0, 0.9))) * 6200.0 / 12000.0)
	m.set_shader_parameter("gold", [Color(1.0, 0.62, 0.20), Color(1.0, 0.52, 0.14), Color(1.0, 0.70, 0.36), Color(1.0, 0.58, 0.34), Color(1.0, 0.34, 0.16)][planet])
	m.set_shader_parameter("halo", [Color(1.0, 0.34, 0.10), Color(1.0, 0.24, 0.06), Color(1.0, 0.42, 0.24), Color(1.0, 0.30, 0.34), Color(0.80, 0.08, 0.14)][planet])
