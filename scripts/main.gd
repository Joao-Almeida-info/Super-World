extends Node3D
const Tema = preload("res://scripts/tema.gd")

const Blast = preload("res://scripts/blast.gd")
const Beam = preload("res://scripts/beam.gd")
const Fx = preload("res://scripts/fx.gd")
const World = preload("res://scripts/world.gd")
const MapView = preload("res://scripts/map_view.gd")
const Creator = preload("res://scripts/creator.gd")
const Perf = preload("res://scripts/perf.gd")
const Look = preload("res://scripts/look.gd")
const Progress = preload("res://scripts/progress.gd")
const Places = preload("res://scripts/places.gd")
const Story = preload("res://scripts/story.gd")
const Talk = preload("res://scripts/talk.gd")
const Ajustes = preload("res://scripts/ajustes.gd")
const Menu = preload("res://scripts/menu.gd")
const Intro = preload("res://scripts/abertura.gd")
const HudButton = preload("res://scripts/hud_button.gd")
const TURBO_SPEED := 170.0

var player
var enemy
var online = null          # jogar junto
var camera: Camera3D
var started := false
var joy_vec := Vector2.ZERO
var joy_touch := -1
var joy_origin := Vector2.ZERO
var joy2_vec := Vector2.ZERO     # segundo analógico, só no voo caça: aponta o nariz
var joy2_touch := -1
var joy2_base: Panel
var joy2_knob: Panel
var look_touch := -1
var cam_yaw := 0.0
var cam_pitch := 0.3
var jet_drag := Vector2.ZERO     # quanto o nariz virou neste quadro
var cam_up := Vector3.UP
var btn := {"atk": false, "blk": false, "pulo": false, "ki": false, "blast": false, "pes": false, "est": false}
var buttons := {}
var held := {}
var treino
var espaco
var epilogo
var ficha
var painel
var livro
var gestos
var pegadas
var molhado                  # poça, respingo e chão encharcado
var casos
var irmaos
var vigias
var espadas
const Dons = preload("res://scripts/dons.gd")
var dons
var icone_poder := {}
var gelo
var foto
var aventura
var vida
var saga
var voo
var dia
var nuvens
var controle
var serra
var ceu
var agua
var corrida
var rider: Node3D = null      # morador de carona nas costas
var ko_t := 0.0
var ko_e: Node3D = null
var level_t := 0.0
var in_room := false
var rastro = null              # a trilha até o acampamento, no passo 1
var sulco = null               # o pé que arrasta (sulco.gd)
var tromba = null              # alguém na estrada esbarra em você (tromba.gd)
var rumo = preload("res://scripts/rumo.gd").new(self)     # o que fazer quando não há missão
var dentro = null              # o mundo de dentro (dentro.gd), do gesto até o ki voltar
var masmorra = null            # a masmorra do Brann, quando se está dentro dela
var wins := 0
var msg_timer := 0.0
var bark_l
var corte
var pounce := false      # a luta começa com o herói voando em cima do chefe
var comic := ""         # "graca" toca a música boba, "silencio" corta tudo
var barks: Array = []        # falas na fila
var bark_t := 0.0
var bark_len := 0.0
var bark_at := 0             # próxima conversa marcada desta luta
var bark_rest := 0.0
var bark_who = null
var player_dead := false
var fx
var world
var gfx := 1
var lens: ColorRect
var lens_k := 0.0
var slow_t := 0.0
var minimap
var bigmap
var map_panel: Control
var map_info: Label
var map_open := false
var creator
var perf
var testing := false
var room: MeshInstance3D
var calm := 0.0
var ui: CanvasLayer
var hud: Control
var locked := true
var marker: MeshInstance3D
var cam_focus := Vector3.ZERO
var cam_dist := 5.0
var cam_vel := Vector3.ZERO
var cam_ac := Vector3.ZERO
var cam_mola := Vector3.ZERO
var cam_passo := 0.0         # o tranquinho de cada pisada
var cam_passo_v := 0.0
var corre_v := 0.0
var calmo_k := 0.0
var risco_t := 0.0      # quanto falta para o risco do menu deixar de valer
var risco_x := 0.0
var risco_y := 0.0
var risco_p := 0.0
var cam_lua := 0.0
var cam_mola_v := Vector3.ZERO
var melee := 0.0       # 0 atrás do ombro, 1 de lado na troca de golpes
var melee_t := 0.0
# choque de ondas
var clash := false
var clash_k := 0.5
var clash_t := 0.0
var beam_p: Node3D
var beam_e: Node3D
var clash_bar: ProgressBar
# história e mundo
var progress = Progress.new()
var places
var talk
var talking := false
var use_now := {}
var goal := {}            # lugar da missão atual
var goal_key := ""
var fight := {}           # luta de lugar em andamento: id, tipo, restantes
var fight_wait := 0.0
var emb_lim := 75.0            # quanto tempo andando até a próxima emboscada; cresce a cada uma no mesmo lugar
var emb_em := Vector2(INF, INF)
var goal_label: Label
var boss_label: Label
var save_t := 0.0
var ajustes
var diario = preload("res://scripts/diario.gd").new()
var menu
var intro
var seen_intro := false
var new_game := false
var mode := "menu"    # menu, criar, abertura, jogo

var hp_bar: ProgressBar
var ki_bar: ProgressBar
var sta_bar: ProgressBar
var enemy_bar: ProgressBar
var status_label: Label
var placa: Control
var msg_label: Label
var joy_base: Panel
var joy_knob: Panel


func _ready() -> void:
	Tema.bota()
	Engine.max_fps = 60          # a tela de 90 Hz pedia quadro à toa e esquentava o aparelho
	# quem anda, anda no quadro (passo.gd); a física de fundo só guarda as paredes, e não precisa de pressa
	Engine.physics_ticks_per_second = 30
	# com 1 aqui, todo quadro mais lento que 33 ms perdia o tempo que sobrava: a 24 quadros o jogo andava em câmera lenta (79%)
	Engine.max_physics_steps_per_frame = 6
	var passo = load("res://scripts/passo.gd").new()
	passo.main = self
	add_child(passo)
	ajustes = Ajustes.new()
	add_child(ajustes)
	if FileAccess.file_exists("user://graficos.txt"):
		gfx = clampi(FileAccess.get_file_as_string("user://graficos.txt").to_int(), 0, 3)
	escolhido = gfx
	_reinicia_degrau()
	# o ajuste automático volta de onde parou: descobrir tudo de novo dava três trancos no começo de cada vez que se abria o jogo
	var volta_d: bool = ajustes.v["adapta"] > 0.5 and not pessoal() and int(ajustes.v["degrau"]) >= 0 and int(ajustes.v["degrau_de"]) == escolhido and int(ajustes.v["degrau_b"]) == _qual_build()
	if volta_d:
		degrau = clampi(int(ajustes.v["degrau"]), _chao(), ESCADA.size() - 1)
		gfx = ESCADA[degrau][0]
	progress.load_file()
	Dons.herda(progress, forms())
	world = World.new()
	add_child(world)
	world.set_quality(gfx)
	if devagar: await _folego()
	if volta_d:
		_modo(gfx, ESCADA[degrau][1] / NITIDEZ[gfx], ESCADA[degrau][2])
	else:
		_modo(gfx, 1.0, nivel("g_bor") > 0)
	_trava()
	world.load_planet(clampi(int(progress.rest.get("planeta", progress.chapter)), 0, 4))
	if devagar: await _folego()
	fx = Fx.new()
	fx.world = world
	add_child(fx)
	_build_world()
	if devagar: await _folego()
	player = CharacterBody3D.new()
	player.set_script(load("res://scripts/player.gd"))
	add_child(player)
	if devagar: await _folego()
	places = Places.new()
	places.main = self
	add_child(places)
	if devagar: await _folego()
	corte = load("res://scripts/corte.gd").new()
	corte.main = self
	add_child(corte)
	if devagar: await _folego()
	epilogo = load("res://scripts/epilogo.gd").new()
	epilogo.main = self
	add_child(epilogo)
	espaco = load("res://scripts/espaco.gd").new()
	espaco.main = self
	add_child(espaco)
	if devagar: await _folego()
	await _build_ui()
	_to_spawn()
	if devagar: await _folego()
	if ajustes.v["legenda_cena"] < 0.0:
		ajustes.v["legenda_cena"] = 1.0      # a história nova é só legenda: não há o que perguntar
	if false:
		var e = load("res://scripts/escolha.gd").new()
		e.main = self
		hud.visible = false
		hud.get_parent().add_child(e)
		e.pronto.connect(_first)
	else:
		_first()
	montado = true
	pronto.emit()


# na tela de carregar, a montagem para um instante entre uma peça e outra: é o que deixa a paisagem se mexer
signal pronto
var montado := false
var devagar := false
var feito := 0.0            # de 0 a 1, para a barra
func _folego() -> void:
	feito = minf(feito + 0.045, 0.97)
	await get_tree().process_frame
	await get_tree().process_frame


# quem já criou o herói tem esta marca (o nome do arquivo vem da abertura, que o João cancelou em 01/01/2027)
func _tem_heroi() -> bool:
	return FileAccess.file_exists("user://viu_abertura_4.txt") or FileAccess.file_exists("user://viu_abertura_6.txt")


func _marca_heroi() -> void:
	var a := FileAccess.open("user://viu_abertura_4.txt", FileAccess.WRITE)
	if a:
		a.store_string("1")


func _first() -> void:
	if _tem_heroi() or FileAccess.file_exists("user://personagem.json"):
		_marca_heroi()
		_show_menu()
	else:
		ajustes.music("estrada")
		hud.visible = false
		show_creator()


# a máquina do Tavo: piso de sucata, colunas tortas, anel e o painel remendado
func _build_chamber() -> void:
	var put := func(m: Mesh, at: Vector3, c: Color, turn := Vector3.ZERO, glow := false) -> MeshInstance3D:
		var mt := StandardMaterial3D.new()
		mt.albedo_color = c
		mt.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if glow:
			mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var n := MeshInstance3D.new()
		n.mesh = m
		n.material_override = mt
		n.position = at
		n.rotation = turn
		n.visibility_range_end = 260.0
		if at.y > 1.0 and not m is TorusMesh:
			n.visibility_range_begin = 2.6   # coluna na frente da câmera some
		room.add_child(n)
		return n
	var box := func(s: Vector3) -> BoxMesh:
		var b := BoxMesh.new()
		b.size = s
		return b
	var disc := CylinderMesh.new()
	disc.top_radius = 4.9
	disc.bottom_radius = 5.2
	disc.height = 0.24
	disc.radial_segments = 24
	disc.rings = 1
	put.call(disc, Vector3(0, -0.10, 0), Color(0.30, 0.29, 0.34))
	var mark := TorusMesh.new()
	mark.inner_radius = 3.55
	mark.outer_radius = 3.75
	mark.rings = 28
	mark.ring_segments = 4
	put.call(mark, Vector3(0, 0.02, 0), Color(1.0, 0.62, 0.2), Vector3.ZERO, true)
	var top := TorusMesh.new()
	top.inner_radius = 3.9
	top.outer_radius = 4.3
	top.rings = 24
	top.ring_segments = 6
	put.call(top, Vector3(0, 3.0, 0), Color(0.55, 0.30, 0.18))
	for i in 7:
		var a := i * TAU / 8.0 + 0.2
		put.call(box.call(Vector3(0.34, 3.2, 0.34)), Vector3(cos(a) * 4.35, 1.5, sin(a) * 4.35), [Color(0.60, 0.42, 0.28), Color(0.44, 0.43, 0.48), Color(0.66, 0.36, 0.22)][i % 3], Vector3(0, -a, 0.03 * (i % 3 - 1)))
		put.call(box.call(Vector3(0.16, 0.5, 0.16)), Vector3(cos(a) * 4.12, 2.1, sin(a) * 4.12), Color(1.0, 0.45, 0.25), Vector3(0, -a, 0), true)
	var a2 := 7 * TAU / 8.0 + 0.2
	put.call(box.call(Vector3(0.3, 1.2, 1.0)), Vector3(cos(a2) * 4.6, 0.7, sin(a2) * 4.6), Color(0.16, 0.17, 0.23), Vector3(0, -a2, 0))
	var l := Label3D.new()
	l.text = "GRAVIDADE\nNÃO SENTAR"
	l.font_size = 64
	l.pixel_size = 0.003
	l.modulate = Color(1.0, 0.72, 0.3)
	l.visibility_range_end = 60.0
	l.position = Vector3(cos(a2) * 4.42, 0.95, sin(a2) * 4.42)
	l.rotation.y = -a2 - PI * 0.5
	room.add_child(l)


func _build_world() -> void:
	room = MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 5.0
	dome.height = 7.0
	room.mesh = dome
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1, 0.55, 0.15, 0.13)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	room.material_override = rmat
	add_child(room)
	_build_chamber()

	marker = MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.14
	dm.height = 0.36
	dm.radial_segments = 4
	dm.rings = 1
	marker.mesh = dm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color(1.0, 0.25, 0.15)
	mm.no_depth_test = true
	marker.material_override = mm
	marker.visible = false
	add_child(marker)

	camera = Camera3D.new()
	camera.fov = 65.0
	camera.near = 0.1
	camera.far = 15000.0
	add_child(camera)
	camera.current = true
	_warm()


# sala de gravidade: 40 m ao lado do ponto inicial de cada planeta
func room_abs() -> Vector2:
	return world.spawn + Vector2(62, -20)


func _exit_tree() -> void:
	preload("res://scripts/hair.gd").finish()


# desenha uma vez, bem pequeno, tudo que costuma aparecer de repente: evita travar na hora da luta
func _warm() -> void:
	const F = preload("res://scripts/fighter.gd")
	F.Hair.warm(F.Look.HAIRS.slice(0, 23) + F.Hair.FORMS)      # os penteados novos já vêm prontos
	var x = F.new()
	add_child(x)
	x.build_body()
	var d: Dictionary = F.Look.preset("Astral")
	d["cut"] = 1
	x.apply_look(d)
	x.set_aura(true, Color(0.7, 0.2, 1.0))
	while get_viewport().disable_3d:          # na abertura o mundo ainda não é desenhado: espera a vez
		await get_tree().process_frame
		if not is_instance_valid(x):
			return
	for i in 6:
		await get_tree().process_frame
		if not is_instance_valid(x):
			return
		x.scale = Vector3.ONE * 0.01
		x.global_position = camera.global_position - camera.global_transform.basis.z * 1.5
		x.aura_size = 1.0
		x.update_aura(0.016)
	# efeitos que só apareciam na luta
	var at := camera.global_position - camera.global_transform.basis.z * 90.0
	fx.ghost(x, Color(0.5, 0.8, 1.0), 0.1)
	fx.impact(at)
	fx.ring(at, Color(1, 1, 1, 0.02), 1.0, 0.1)
	fx.fist(at, Vector3.UP, Color.WHITE)
	fx.slash(Transform3D(Basis.IDENTITY, at), Color.WHITE, 0.5, 0.0)
	fx.ink(at, Color.WHITE)
	await get_tree().process_frame
	if is_instance_valid(x):
		x.queue_free()


# a pessoa escolhe o gráfico; com o adaptável ligado, é daqui que ele parte
var escolhido := 1
func set_gfx(q: int) -> void:
	escolhido = q
	if pessoal():
		ajustes.v["pessoal"] = 0.0
		ajustes.save()
	pronto_gfx = false
	var f := FileAccess.open("user://graficos.txt", FileAccess.WRITE)
	if f:
		f.store_string(str(q))
	_reinicia_degrau()
	_modo(q, 1.0, nivel("g_bor") > 0)


# PERSONALIZADO: cada parte do gráfico com o seu nível. Sem ele, o modo escolhido (Baixo, Médio, Alto, Anime) manda em todas
const RES := [0.50, 0.62, 0.75, 0.88, 1.0]
const PRONTOS := {      # o que cada modo quer dizer, parte por parte: é daqui que o Personalizado começa
	"g_res": [1, 1, 2, 3], "g_hor": [0, 1, 2, 3], "g_som": [0, 2, 2, 2], "g_arv": [0, 1, 2, 3], "g_cap": [1, 2, 3, 4], "g_nuv": [0, 1, 2, 3], "g_bor": [0, 0, 0, 1], "g_det": [0, 1, 1, 1], "g_mar": [0, 1, 1, 1]}


func pessoal() -> bool:
	return ajustes.v["pessoal"] > 0.5


func nivel(k: String) -> int:
	if pessoal():
		return int(ajustes.v[k])
	return PRONTOS[k][gfx]


# quem mexe numa opção vê na hora: refaz só o que depende dela
func aplica_pessoal() -> void:
	pronto_gfx = false
	_reinicia_degrau()
	_modo(gfx, 1.0, nivel("g_bor") > 0)
	_trava()


# quantos quadros o jogo persegue. O gráfico adaptável mede por aqui
var meta := 60.0
func quadros() -> int:
	return (2 if forte() else 1) if ajustes.v["fps_auto"] > 0.5 else int(ajustes.v["g_fps"])


func poe_quadros(i: int) -> void:
	ajustes.v["g_fps"] = float(i)
	ajustes.v["fps_auto"] = 0.0
	ajustes.save()
	_trava()
	_reinicia_degrau()


func forte() -> bool:
	if DisplayServer.screen_get_refresh_rate() < 85.0:
		return false
	var g := RenderingServer.get_video_adapter_name()
	for x in ["Adreno (TM) 73", "Adreno (TM) 74", "Adreno (TM) 75", "Adreno (TM) 8", "Immortalis", "Mali-G715", "Mali-G720", "Mali-G925", "Xclipse 9"]:
		if g.contains(x):
			return true
	return false


func _trava() -> void:
	var q := int(ajustes.v["g_fps"])
	if ajustes.v["fps_auto"] > 0.5:
		q = 2 if forte() else 1      # quem nunca mexeu: aparelho forte com tela rápida já abre solto
	var teto: int = [30, 60, 0][q]
	var hz0 := DisplayServer.screen_get_refresh_rate()
	meta = 60.0 if q < 2 else clampf(hz0 if hz0 > 50.0 else 60.0, 60.0, 120.0)
	if q == 2 and hz0 > 125.0:
		teto = 120
	# em tela de 60 Hz a própria tela já segura em 60. Os dois freios juntos se atrapalhavam: quadro pronto na hora perdia a vez
	if teto == 60:
		var hz := DisplayServer.screen_get_refresh_rate()
		if hz > 50.0 and hz < 62.0:
			teto = 0
	Engine.max_fps = teto


func _modo(q: int, fina: float, serrilha: bool) -> void:
	nitidez = fina
	if gfx != q or not pronto_gfx:
		gfx = q
		world.set_quality(q)
	pronto_gfx = true
	get_viewport().msaa_3d = Viewport.MSAA_2X if serrilha else Viewport.MSAA_DISABLED
	_aplica_nitidez()


# GRÁFICO ADAPTÁVEL: uma escada. O jogo mede a si mesmo; engasgou, desce um degrau; sobrou força, sobe.
# Se descer não ajudou, o peso não é do desenho: volta e espera. Se subir engasgou, volta e demora mais a tentar de novo.
# [modo, nitidez da cena, contorno sem serrilha]
const NITIDEZ := [0.62, 0.68, 0.72, 0.82]
const ESCADA := [[0, 0.50, false], [0, 0.62, false], [1, 0.60, false], [1, 0.68, false], [2, 0.66, false], [2, 0.74, false], [3, 0.72, false], [3, 0.80, false], [3, 0.90, true], [3, 1.0, true]]
const PARTIDA := [1, 3, 5, 7]
var pronto_gfx := false
var ritmo_t := 0.0
var ritmo_n := 0
var ritmo_ms := 0
var lab
var elenco
var nitidez := 1.0            # fração da nitidez do modo escolhido
var degrau := -1
var veio := -1                # degrau de onde acabou de sair
var antes_fps := 0.0
var folga := 0.0              # segundos seguidos com o jogo liso
var aperto := 0               # medidas seguidas abaixo da meta
var cansou := 0.0
var leve: Array = []          # o degrau leve que foi abandonado, e a quantos quadros ele estava
var teima := 40.0
var espera := {}              # degrau -> segundos até poder tentar de novo
var castigo := {}
func _qual_build() -> int:
	return int(Engine.get_meta("sw_build", ProjectSettings.get_setting("application/config/build", 0)))


func _guarda_degrau() -> void:
	if degrau < 0 or pessoal() or testing or lab.rodando or veio >= 0:
		return
	ajustes.v["degrau"] = float(degrau)
	ajustes.v["degrau_de"] = float(escolhido)
	ajustes.v["degrau_b"] = float(_qual_build())      # versão nova: mede de novo, que o peso pode ter mudado
	ajustes.save()


func _reinicia_degrau() -> void:
	degrau = PARTIDA[escolhido]
	veio = -1
	folga = 0.0
	aperto = 0
	cansou = 0.0
	leve = []
	teima = 40.0
	espera.clear()
	castigo.clear()


func _pisa(d: int, fps: float) -> void:
	veio = degrau
	antes_fps = fps
	degrau = d
	folga = 0.0
	aperto = 0
	var e: Array = ESCADA[d]
	assenta = 1 if e[0] == gfx else 3
	_modo(e[0], e[1] / NITIDEZ[e[0]], e[2])


var ritmo_l := PackedFloat32Array()
var ritmo_us := 0
var assenta := 0
func _ritmo(_delta: float) -> void:
	ritmo_n += 1
	var now := Time.get_ticks_msec()
	var us := Time.get_ticks_usec()
	ritmo_l.append(us - ritmo_us)
	ritmo_us = us
	if ritmo_ms == 0 or now - ritmo_ms > 4000:
		ritmo_ms = now
		ritmo_n = 0
		ritmo_l.clear()
		return
	var s := (now - ritmo_ms) / 1000.0
	if s < 1.2:
		return
	# vale o quadro do meio, não a média: uma travada solta não diz que o gráfico está pesado
	ritmo_l.sort()
	var fps := 1000000.0 / maxf(ritmo_l[ritmo_l.size() / 2], 1.0)
	ritmo_l.clear()
	ritmo_ms = now
	ritmo_n = 0
	# trocar de modo refaz o mapa em volta. Medir no meio disso dava "não adiantou", e ele voltava para o modo pesado
	if assenta > 0:
		assenta -= 1
		return
	_escada(fps, s)


func _chao() -> int:
	# no máximo um modo abaixo do que ele escolheu, e nunca no borrão: descer até o fim do poço deixava tudo feio
	# no Baixo quem manda é a fluidez: ali pode ir até o último degrau
	return 0 if escolhido == 0 else maxi(1, PARTIDA[escolhido] - 2)


func _calmo() -> bool:
	return not is_instance_valid(enemy) and not talking and corte.kind == ""


func _escada(fps: float, s: float) -> void:
	fps *= 60.0 / meta      # as contas abaixo são para 60; em 120 a régua estica junto
	if ajustes.v["adapta"] < 0.5 or degrau < 0 or pessoal():
		return
	# trocar a nitidez refaz a tela inteira e dá um tranco: nunca no meio da corrida ou do voo rápido
	if Vector2(player.velocity.x, player.velocity.z).length() > 7.0:
		return
	cansou -= s
	for k in espera:
		espera[k] -= s
	if veio >= 0:
		# acabou de mudar: valeu a pena?
		var de := veio
		veio = -1
		if degrau < de and fps < antes_fps * (1.04 if de - degrau < 2 else 1.10) and antes_fps < 53.0:
			# degraus vizinhos às vezes custam igual: antes de desistir, desce mais, comparando com o começo
			if degrau > _chao() and de - degrau < 4 and (_calmo() or ESCADA[degrau - 1][0] == gfx):
				var era := antes_fps
				_pisa(maxi(_chao(), degrau - 2) if _calmo() else degrau - 1, fps)
				veio = de
				antes_fps = era
				return
			leve = [degrau, fps]
			cansou = teima              # cada tentativa em vão espaça a próxima: trocar de modo também custa
			teima = minf(teima * 3.0, 900.0)
			_pisa(de, fps)
			veio = -1
			return
		if degrau > de and fps < 55.0:
			castigo[degrau] = minf(castigo.get(degrau, 20.0) * 2.0, 600.0)
			espera[degrau] = castigo[degrau]
			_pisa(de, fps)
			veio = -1
			return
	folga = folga + s if fps > 57.5 else 0.0
	aperto = aperto + 1 if fps < 53.5 else 0
	# trocar de modo refaz o mapa em volta: no meio da luta ou da cena, só a nitidez mexe
	var calmo := _calmo()
	# voltou para o pesado achando que o leve não adiantava, e agora está pior do que estava lá: a medida tinha caído num momento ruim.
	# Sem isto ele ficava quarenta segundos preso no degrau pesado
	if cansou > 0.0 and aperto >= 2 and not leve.is_empty() and leve[0] < degrau and fps < leve[1] * 0.88 and (calmo or ESCADA[leve[0]][0] == gfx):
		cansou = 0.0
		teima = 40.0
		var d: int = leve[0]
		leve = []
		for k in range(d + 1, ESCADA.size()):
			espera[k] = 60.0
		_pisa(d, fps)
		veio = -1
		return
	if aperto >= 2 and degrau > _chao() and cansou <= 0.0 and (calmo or ESCADA[degrau - 1][0] == gfx):
		# muito longe da meta: desce de uma vez, em vez de arrastar o jogo a 23 quadros testando de um em um
		var salto := 1 if fps > 44.0 or not calmo else (2 if fps > 32.0 else 3)
		_pisa(maxi(_chao(), degrau - salto), fps)
	elif folga > 6.0 and degrau < ESCADA.size() - 1 and espera.get(degrau + 1, 0.0) <= 0.0 and (calmo or ESCADA[degrau + 1][0] == gfx):
		_pisa(degrau + 1, fps)


func _aplica_nitidez() -> void:
	get_viewport().scaling_3d_scale = escala()


# O custo da placa é ponto pintado. O mesmo gráfico numa tela de 1080 linhas pintava 2,3 vezes mais que numa de 720:
# em placa simples a conta é a mesma em qualquer tela. Placa forte continua com a tela inteira
var linhas_k := -1.0
func escala() -> float:
	if linhas_k < 0.0:
		var g := RenderingServer.get_video_adapter_name()
		var fraca := false
		for x in ["Mali-T", "Mali-G3", "Mali-G5", "PowerVR", "Adreno (TM) 5", "Adreno (TM) 60", "Adreno (TM) 61"]:
			fraca = fraca or g.contains(x)
		var alt: float = minf(get_viewport().size.x, get_viewport().size.y)
		linhas_k = clampf(720.0 / maxf(alt, 1.0), 0.5, 1.0) if fraca and alt > 100.0 else 1.0
	return (RES[nivel("g_res")] if pessoal() else NITIDEZ[gfx] * nitidez) * linhas_k


# sol na lente (some atrás de morro) e proteção: se o modo Anime pesar, volta para o Médio
func _cinema(delta: float) -> void:
	lens.visible = gfx >= 2 and lens_k > 0.015
	if not testing and not lab.rodando:
		_ritmo(delta)
	if gfx < 2:
		return
	var d: Vector3 = world.sun_dir
	var o := camera.global_position
	var want := 0.0
	var fwd := -camera.global_transform.basis.z
	if fwd.dot(d) > 0.05 and world.env.background_mode == Environment.BG_SKY:
		want = smoothstep(0.05, 0.6, fwd.dot(d)) * (1.0 - world.night * 0.85)
		for k in [6.0, 20.0, 60.0, 160.0, 400.0]:
			var q: Vector3 = o + d * k
			if world.ground(q.x, q.z) > q.y:
				want *= 0.12
				break
		lens.material.set_shader_parameter("sun", camera.unproject_position(o + d * 100.0) / lens.size)
	lens_k = lerpf(lens_k, want, 1.0 - exp(-6.0 * delta))
	lens.material.set_shader_parameter("power", lens_k * 0.8)
	lens.material.set_shader_parameter("aspect", lens.size.x / maxf(lens.size.y, 1.0))
	lens.material.set_shader_parameter("tone", world.sun.light_color)


func change_planet(i: int) -> void:
	for m in [minimap, bigmap]:
		m.finish()
	places.clear()
	goal_key = ""
	world.load_planet(i)
	_reinicia_degrau()
	bigmap.target = Vector2(INF, INF)
	_to_spawn()


func _to_spawn() -> void:
	travel(world.spawn)


# leva o jogador a qualquer ponto do planeta
func travel(p: Vector2) -> void:
	_remove_enemy()
	fight = {}
	places.clear()
	for b in get_tree().get_nodes_in_group("blast"):
		b.queue_free()
	fx.clear_ground()
	world.go_to(p)
	var x: float = p.x - world.ox
	var z: float = p.y - world.oz
	if p == world.spawn:
		z += 6.0
	player.global_position = Vector3(x, world.ground(x, z), z)
	player.velocity = Vector3.ZERO
	player.flying = world.is_water(x, z)
	if player.flying:
		player.global_position.y = 6.0
	player.action = ""
	cam_focus = player.global_position + Vector3(0, 1.4, 0)
	calm = 0.0


# quem está por perto aparece deitado na água e no gelo
func espelha(m: ShaderMaterial) -> void:
	var g: Array = []
	var c := PackedVector3Array()
	for q in [player, enemy]:
		if q != null and is_instance_valid(q) and q.is_inside_tree() and q.model.visible and g.size() < 3:
			g.append(Vector4(q.global_position.x, q.global_position.y, q.global_position.z, 1.78 * q.model.scale.y))
			var k: Array = q.cores_espelho()
			for x in k:
				c.append(Vector3(x.r, x.g, x.b))
	var n := g.size()
	while g.size() < 3:
		g.append(Vector4.ZERO)
	while c.size() < 9:
		c.append(Vector3.ZERO)
	m.set_shader_parameter("gente", g)
	m.set_shader_parameter("gente_c", c)
	m.set_shader_parameter("gente_n", n)


# mantém a cena perto da origem: números pequenos = sem tremedeira
func _recenter() -> void:
	if espaco.on:
		return
	var p: Vector3 = player.global_position
	if maxf(absf(p.x), absf(p.z)) < 1500.0:
		return
	var d := Vector3(snappedf(p.x, 128.0), 0, snappedf(p.z, 128.0))
	world.shift(d.x, d.z)
	vida.shift(-d)
	molhado.shift(-d)
	cam_focus -= d
	for c in get_children():
		if c is Node3D and c != world and c != fx:
			c.global_position -= d
			if c == beam_p or c == beam_e:
				c.origin -= d
	for c in fx.get_children():
		if c is Node3D:
			c.global_position -= d


# direção do direcional no chão, girada pela câmera
func move_dir() -> Vector3:
	return Basis(Vector3.UP, cam_yaw) * Vector3(joy_vec.x, 0, joy_vec.y)


func _build_ui() -> void:
	# lente: sol, raios e borda, por baixo dos botões
	var under := CanvasLayer.new()
	under.layer = 0
	add_child(under)
	lens = ColorRect.new()
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens.material = ShaderMaterial.new()
	lens.material.shader = load("res://shaders/lente.gdshader")
	under.add_child(lens)
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	ui.add_child(hud)
	minimap = MapView.new()
	minimap.world = world
	minimap.main = self
	minimap.position = Vector2(16, 14)
	minimap.size = Vector2(170, 170)
	hud.add_child(minimap)
	goal_label = _text(20)
	goal_label.position = Vector2(12, 194)
	goal_label.add_theme_stylebox_override("normal", Tema.fio(Color(Tema.TINTA, 0.80), 42.0))
	goal_label.draw.connect(func():
		# losango de ouro: é para lá que se vai
		var y := goal_label.size.y * 0.5
		if goal_label.text != "":
			goal_label.draw_colored_polygon(PackedVector2Array([Vector2(25, y - 10), Vector2(34, y), Vector2(25, y + 10), Vector2(16, y)]), Tema.OURO))
	hud.add_child(goal_label)
	boss_label = _text(27)
	boss_label.add_theme_font_override("font", Tema.titulo)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(boss_label)

	status_label = Tema.rotulo("", 18, Tema.PAPEL, "texto", 8)
	status_label.position = Vector2(290, 100)
	hud.add_child(status_label)
	hp_bar = _make_bar(Tema.VIDA)
	ki_bar = _make_bar(Tema.KI, false)
	sta_bar = _make_bar(Tema.FOLEGO, false)
	for q in [[hp_bar, Vector2(286, 46), Vector2(330, 24)], [ki_bar, Vector2(281, 73), Vector2(250, 11)], [sta_bar, Vector2(275, 87), Vector2(250, 11)]]:
		q[0].custom_minimum_size = q[2]
		q[0].position = q[1]
		q[0].size = q[2]
		hud.add_child(q[0])
	placa = load("res://scripts/placa.gd").new()
	placa.main = self
	hud.add_child(placa)
	var nv = placa.Numero.new()
	nv.main = self
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nv.size = Vector2(330, 24)
	hp_bar.add_child(nv)

	enemy_bar = _make_bar(Color(0.7, 0.3, 0.9))
	enemy_bar.custom_minimum_size = Vector2(400, 18)
	hud.add_child(enemy_bar)
	postura_b = _make_bar(Color(1.0, 0.80, 0.30))
	postura_b.custom_minimum_size = Vector2(400, 8)
	hud.add_child(postura_b)
	golpes_l = Label.new()
	golpes_l.add_theme_font_override("font", Tema.numero)
	golpes_l.add_theme_font_size_override("font_size", 46)
	golpes_l.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02))
	golpes_l.add_theme_constant_override("outline_size", 12)
	golpes_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(golpes_l)
	clash_bar = _make_bar(Color(1.0, 0.55, 0.12))
	clash_bar.custom_minimum_size = Vector2(560, 30)
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(0.6, 0.15, 0.9)
	cb.set_corner_radius_all(6)
	clash_bar.add_theme_stylebox_override("background", cb)
	clash_bar.max_value = 1.0
	clash_bar.step = 0.001
	clash_bar.visible = false
	hud.add_child(clash_bar)

	msg_label = Tema.rotulo("", 29, Tema.PAPEL, "titulo", 0)
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fundo_msg := Tema.pincel(Color(Tema.TINTA, 0.86), 54.0)
	fundo_msg.content_margin_top = 14.0      # a pincelada tem beirada rasgada: a letra não pode chegar nela
	fundo_msg.content_margin_bottom = 14.0
	msg_label.add_theme_stylebox_override("normal", fundo_msg)
	msg_label.visible = false
	hud.add_child(msg_label)

	# conversa durante a luta: legenda no pé da tela, sem parar nada
	bark_l = load("res://scripts/fala.gd").new()
	bark_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bark_l.add_theme_font_size_override("font_size", 25)
	bark_l.add_theme_constant_override("outline_size", 10)
	bark_l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.08))
	bark_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bark_l.anchor_left = 0.24
	bark_l.anchor_right = 0.72
	bark_l.anchor_top = 1.0
	bark_l.anchor_bottom = 1.0
	bark_l.offset_top = -64
	bark_l.offset_bottom = -20
	bark_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bark_l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bark_l.bleep.connect(func(): fx.sound("bipe", 1.0, -9.0))
	hud.add_child(bark_l)

	if devagar: await _folego()
	joy_base = Panel.new()
	joy_base.custom_minimum_size = Vector2(180, 180)
	joy_base.size = Vector2(180, 180)
	joy_base.add_theme_stylebox_override("panel", _circle(Color(1, 1, 1, 0.15), 90))
	hud.add_child(joy_base)
	joy_knob = Panel.new()
	joy_knob.custom_minimum_size = Vector2(70, 70)
	joy_knob.size = Vector2(70, 70)
	joy_knob.add_theme_stylebox_override("panel", _circle(Color(1, 1, 1, 0.5), 35))
	hud.add_child(joy_knob)
	joy2_base = Panel.new()
	joy2_base.custom_minimum_size = Vector2(200, 200)
	joy2_base.size = Vector2(200, 200)
	joy2_base.add_theme_stylebox_override("panel", _circle(Color(1.0, 0.62, 0.42, 0.20), 100))
	joy2_base.visible = false
	hud.add_child(joy2_base)
	joy2_knob = Panel.new()
	joy2_knob.custom_minimum_size = Vector2(78, 78)
	joy2_knob.size = Vector2(78, 78)
	joy2_knob.add_theme_stylebox_override("panel", _circle(Color(1.0, 0.80, 0.66, 0.60), 39))
	joy2_knob.visible = false
	hud.add_child(joy2_knob)

	for b in [["atk", Color(1.0, 0.42, 0.15)], ["dodge", Color(0.25, 0.9, 0.7)], ["blk", Color(0.35, 0.65, 1.0)], ["pulo", Color(0.5, 0.95, 0.5)], ["ki", Color(1.0, 0.85, 0.2)], ["tp", Color(0.3, 0.85, 0.95)], ["blast", Color(1.0, 0.6, 0.25)], ["beam", Color(1.0, 0.5, 0.5)], ["fly", Color(0.75, 0.6, 1.0)], ["caca", Color(1.0, 0.45, 0.25)], ["lock", Color(1.0, 0.35, 0.35)], ["ficha", Color(0.45, 0.95, 1.0)], ["espada", Color(0.62, 0.88, 1.0)], ["gesto", Color(1.0, 0.65, 0.95)], ["foto", Color(0.75, 0.95, 0.65)], ["heal", Color(1.0, 0.45, 0.65)], ["use", Tema.OURO], ["menu", Color(0.8, 0.85, 1.0)], ["andar", Color(0.85, 0.95, 0.8)], ["mundo", Color(0.95, 0.93, 0.86)], ["pes", Color(1.0, 0.32, 0.30)], ["est", Color(0.62, 0.88, 1.0)], ["forma", Color(1.0, 0.55, 0.30)]]:
		var h = HudButton.new()
		h.key = b[0]
		h.color = b[1]
		h.icon = load("res://icons/%s.svg" % b[0])
		buttons[b[0]] = h
	for x in Dons.ORDEM_P:
		icone_poder[x] = load("res://icons/pod_%s.svg" % x) if x != "onda" else buttons["beam"].icon
	buttons["beam"].icon = icone_poder[progress.poder]
	HudButton._monta(buttons.keys().filter(func(k): return k != "beam").map(func(k): return buttons[k].icon) + icone_poder.values())
	for b in buttons.values():
		hud.add_child(b)
	hud.add_child(HudButton.Legendas.new(buttons.values()))
	buttons["use"].visible = false
	buttons["caca"].visible = false
	buttons["mundo"].visible = false
	icone_soco = buttons["atk"].icon
	buttons["pes"].visible = false
	buttons["est"].visible = false
	buttons["forma"].visible = false

	if devagar: await _folego()
	_build_map()
	if devagar: await _folego()
	elenco = load("res://scripts/elenco.gd").new()
	elenco.main = self
	add_child(elenco)
	if devagar: await _folego()
	online = load("res://scripts/online.gd").new()
	online.main = self
	add_child(online)
	lab = load("res://scripts/lab.gd").new()
	lab.main = self
	add_child(lab)
	if devagar: await _folego()
	perf = Perf.new()
	perf.main = self
	creator = Creator.new()
	creator.main = self
	if devagar: await _folego()
	ui.add_child(creator)
	while not creator.montada:
		await get_tree().process_frame
	if devagar: await _folego()
	ui.add_child(perf)
	if devagar: await _folego()
	treino = load("res://scripts/treino.gd").new()
	treino.main = self
	hud.add_child(treino)
	if devagar: await _folego()
	aventura = load("res://scripts/aventura.gd").new()
	aventura.main = self
	add_child(aventura)
	saga = load("res://scripts/saga.gd").new()
	saga.main = self
	add_child(saga)
	casos = load("res://scripts/casos.gd").new()
	casos.main = self
	add_child(casos)
	vigias = load("res://scripts/vigias.gd").new()
	vigias.main = self
	add_child(vigias)
	irmaos = load("res://scripts/irmaos.gd").new()
	irmaos.main = self
	add_child(irmaos)
	if devagar: await _folego()
	voo = load("res://scripts/voo.gd").new()
	voo.main = self
	add_child(voo)
	agua = load("res://scripts/agua.gd").new()
	agua.main = self
	add_child(agua)
	molhado = load("res://scripts/molhado.gd").new()
	molhado.main = self
	add_child(molhado)
	pegadas = load("res://scripts/pegadas.gd").new()
	pegadas.main = self
	add_child(pegadas)
	tromba = load("res://scripts/tromba.gd").new()
	tromba.main = self
	add_child(tromba)
	sulco = load("res://scripts/sulco.gd").new()
	sulco.main = self
	add_child(sulco)
	dons = Dons.new()
	dons.main = self
	add_child(dons)
	espadas = load("res://scripts/espadas.gd").new()
	espadas.main = self
	add_child(espadas)
	gelo = load("res://scripts/gelo.gd").new()
	gelo.main = self
	add_child(gelo)
	if devagar: await _folego()
	nuvens = load("res://scripts/nuvens.gd").new()
	add_child(nuvens)
	nuvens.setup(self)
	if devagar: await _folego()
	controle = load("res://scripts/controle.gd").new()
	controle.main = self
	add_child(controle)
	serra = load("res://scripts/serra.gd").new()
	add_child(serra)
	serra.setup(self)
	if devagar: await _folego()
	places.marcos._castelo()      # pesado: melhor aqui, na tela de carregar, do que no meio do voo
	if devagar: await _folego()
	ceu = load("res://scripts/ceu.gd").new()
	ceu.main = self
	add_child(ceu)
	if devagar: await _folego()
	dia = load("res://scripts/dia.gd").new()
	dia.main = self
	vida = load("res://scripts/vida.gd").new()
	vida.main = self
	add_child(vida)
	if devagar: await _folego()
	corrida = load("res://scripts/corrida.gd").new()
	corrida.main = self
	add_child(corrida)
	livro = load("res://scripts/livro.gd").new()
	livro.main = self
	if devagar: await _folego()
	gestos = load("res://scripts/gestos.gd").new()
	gestos.main = self
	hud.add_child(gestos)
	foto = load("res://scripts/foto.gd").new()
	foto.main = self
	ui.add_child(foto)
	ficha = load("res://scripts/ficha.gd").new()
	ficha.main = self
	ui.add_child(ficha)
	painel = load("res://scripts/painel.gd").new()
	painel.main = self
	ui.add_child(painel)
	ui.add_child(livro)
	if devagar: await _folego()
	talk = Talk.new()
	talk.main = self
	ui.add_child(talk)
	creator.visible = false
	creator.done.connect(func():
		creator.Look.save(creator.d)
		creator.palco(false)      # o céu do ateliê não pode ir junto
		if _tem_heroi():
			_show_menu()
		else:
			_marca_heroi()
			creator.visible = false
			_begin(false))
	menu = Menu.new()
	menu.main = self
	menu.visible = false
	ui.add_child(menu)
	if devagar: await _folego()
	ui.move_child(perf, -1)
	intro = Intro.new()
	intro.main = self
	ui.add_child(intro)
	if devagar: await _folego()
	intro.ended.connect(func():
		seen_intro = true
		_marca_heroi()
		if new_game:
			new_game = false
			_begin(false)
		else:
			_show_menu())

	_layout()
	get_viewport().size_changed.connect(_layout)


func _text(px: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_constant_override("outline_size", 9)
	l.add_theme_color_override("font_outline_color", Tema.TINTA)
	return l


var icone_soco: Texture2D
var esp_on := false          # os botões da espada estão na tela
func _layout() -> void:
	var s := get_viewport().get_visible_rect().size
	_msg_lugar()
	var meio := maxf(s.x * 0.5 - 200, minf(632.0, s.x - 822.0))      # nunca por cima das barras do herói
	enemy_bar.position = Vector2(meio, 16)
	postura_b.position = Vector2(meio, 38)
	postura_b.size = Vector2(400, 8)
	golpes_l.position = Vector2(s.x * 0.62, s.y * 0.20)
	golpes_l.size = Vector2(320, 56)
	boss_label.position = Vector2(meio - 100, 50)
	boss_label.size = Vector2(600, 30)
	buttons["heal"].position = Vector2(s.x - 470, s.y - 215)
	buttons["use"].position = Vector2(s.x * 0.5 - 64, s.y - 170)
	joy_base.position = Vector2(40, s.y - 220)
	joy2_base.position = Vector2(s.x - 150.0 * ajustes.v["botoes"], s.y - 146.0 * ajustes.v["botoes"]) - Vector2(100, 100)
	# arcos em volta do polegar: golpe no centro, defesa no primeiro arco, energia no segundo
	var k: float = ajustes.v["botoes"]
	var hub := Vector2(s.x - 108.0 * k, s.y - 104.0 * k)
	var put := func(key: String, center: Vector2, px: float):
		buttons[key].size = Vector2(px, px) * k
		buttons[key].position = center - buttons[key].size * 0.5
		buttons[key].queue_redraw()
	put.call("atk", hub, 140)
	var ring1 := [["pulo", 84.0], ["blk", 134.0], ["dodge", 182.0]]
	for e in ring1:
		put.call(e[0], hub + Vector2(cos(deg_to_rad(e[1])), -sin(deg_to_rad(e[1]))) * 138.0 * k, 94)
	for e in [["fly", 87.0], ["ki", 111.0], ["blast", 135.0], ["beam", 159.0], ["tp", 181.0]]:
		# com a espada na mão, o pesado e a estocada ficam perto do dedo; onda e teleporte vão um arco para fora
		var arco := 344.0 if esp_on and e[0] in ["beam", "tp"] else 247.0
		put.call(e[0], hub + Vector2(cos(deg_to_rad(e[1])), -sin(deg_to_rad(e[1]))) * arco * k, 84)
	put.call("pes", hub + Vector2(cos(deg_to_rad(159.0)), -sin(deg_to_rad(159.0))) * 247.0 * k, 92)
	put.call("est", hub + Vector2(cos(deg_to_rad(182.0)), -sin(deg_to_rad(182.0))) * 247.0 * k, 92)
	put.call("forma", hub + Vector2(cos(deg_to_rad(135.0)), -sin(deg_to_rad(135.0))) * 354.0 * k, 88)
	put.call("caca", hub + Vector2(-24.0, -346.0) * k, 84)
	put.call("mundo", hub + Vector2(-24.0, -346.0) * k, 96)      # no lugar da Caça: um só aparece voando livre, o outro só na luta
	put.call("lock", Vector2(s.x - 138, 48), 66)
	put.call("menu", Vector2(s.x - 54, 48), 62)
	put.call("ficha", Vector2(s.x - 222, 48), 62)
	put.call("gesto", Vector2(s.x - 300, 48), 62)
	put.call("foto", Vector2(s.x - 378, 48), 62)
	put.call("espada", hub + Vector2(-104.0, -326.0) * k, 74)
	put.call("heal", Vector2(272 * k, s.y - 74 * k), 78)
	put.call("andar", Vector2(302 * k, s.y - 166 * k), 74)
	put.call("use", Vector2(s.x * 0.5, s.y - 112), 116)
	var names := {"pes": "Pesado", "est": "Estocada", "atk": "Cortar" if esp_on else "Atacar", "dodge": "Esquiva", "blk": "Defesa", "pulo": "Pular", "ki": "Ki", "tp": "Teleporte", "blast": "Corte de ki" if esp_on else "Rajada", "beam": Dons.PODERES[progress.poder]["nome"], "forma": "Transformar", "fly": "Voar", "caca": "Caça", "andar": "Andar", "lock": "Mira", "mundo": "Terreiro"}
	for n in names:
		buttons[n].set_caption(names[n] if ajustes.v["legendas"] > 0.5 else "")
	perf.label.visible = ajustes.v["fps"] > 0.5 or testing
	clash_bar.position = Vector2(s.x * 0.5 - 280, 170)


# o botão do poder mostra o poder que está em uso
func poder_botao() -> void:
	if buttons.has("beam"):
		buttons["beam"].icon = icone_poder[progress.poder]
		_layout()


func _circle(color: Color, radius: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius))
	return sb


func _make_bar(color: Color, alto := true) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(300, 20)
	b.show_percentage = false
	# barra inclinada, com brilho em cima e moldura de tinta
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.skew = Vector2(0.45, 0.0)
	fill.border_color = color.lightened(0.38)
	fill.border_width_top = 3 if alto else 0
	for q in 4:
		fill.set_expand_margin(q, -3.0 if alto else -2.0)
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(Tema.TINTA, 0.86)
	bg.skew = Vector2(0.45, 0.0)
	b.add_theme_stylebox_override("background", bg)
	return b


func _build_map() -> void:
	map_panel = Control.new()
	map_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.visible = false
	ui.add_child(map_panel)
	bigmap = MapView.new()
	bigmap.mini = false
	bigmap.world = world
	bigmap.main = self
	bigmap.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_panel.add_child(bigmap)
	map_info = Label.new()
	map_info.position = Vector2(20, 14)
	map_info.add_theme_font_size_override("font_size", 22)
	map_info.add_theme_constant_override("outline_size", 9)
	map_info.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	map_panel.add_child(map_info)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.offset_right = -16
	col.add_theme_constant_override("separation", 7)
	map_panel.add_child(col)
	for b in [["Fechar", func(): _open_map(false)], ["Aproximar", func(): bigmap.zoom(0.35)], ["Afastar", func(): bigmap.zoom(2.86)], ["Planeta todo", _map_all], ["Onde estou", _map_here], ["IR ATÉ O DESTINO", _map_go]]:
		col.add_child(creator_button(b[0], b[1]))
	for i in 5:
		col.add_child(creator_button("Planeta " + World.Planets.LIST[i]["name"], func():
			change_planet(i)
			_map_all()))


func creator_button(t: String, f: Callable) -> Button:
	var ir: bool = t == "IR ATÉ O DESTINO"
	var b := Creator.btn(t, Vector2(215, 54), f)
	b.add_theme_font_size_override("font_size", 19)
	if ir:
		for q in ["normal", "hover"]:
			b.add_theme_stylebox_override(q, Tema.lamina(Tema.VERM, 0.12, Tema.OURO))
	return b


func _open_map(on: bool) -> void:
	if clash or testing or espaco.on:
		return
	if on:
		painel._fecha()          # o mapa é um só: se está na folha de luz, volta para casa
	map_open = on
	map_panel.visible = on
	hud.visible = not on
	for index in held.keys():
		_release(index)
	_release(joy_touch)
	_release(look_touch)
	fx.loop_sound("charge", false)
	fx.loop_sound("wind", false)
	if on:
		_map_here()


func _map_all() -> void:
	bigmap.center = Vector2.ZERO
	bigmap.span = world.HALF * 2.0 * get_viewport().get_visible_rect().size.aspect()


func _map_here() -> void:
	bigmap.center = world.to_abs(player.global_position)
	bigmap.span = 24000.0


func _map_go() -> void:
	if bigmap.target.x == INF:
		return
	travel(bigmap.target)
	bigmap.target = Vector2(INF, INF)
	_open_map(false)
	fx.sound("teleport")
	fx.flash(player.global_position + Vector3(0, 1, 0), player.aura_color, 3.0)


func _show_menu() -> void:
	mode = "menu"
	started = false
	creator.visible = false
	creator.palco(false)
	menu.visible = true
	menu.refresh()
	hud.visible = false
	# quem acabou de ver a abertura não ouve a mesma música de novo no menu
	ajustes.music("voo")
	seen_intro = false


func show_creator() -> void:
	mode = "criar"
	menu.visible = false
	creator.visible = true
	creator.spin = 0.0
	creator.palco(true)
	if not creator.d.has("nasceu"):
		if FileAccess.file_exists("user://viu_abertura_4.txt") or progress.level > 1 or progress.chapter > 0:
			creator.d["nasceu"] = creator.d["race"]      # já tinha vida antes disto: fica como está
		else:
			creator.nasce(true)


func play_intro() -> void:
	mode = "abertura"
	menu.visible = false
	creator.visible = false
	hud.visible = false
	world.go_to(world.spawn + Vector2(-90, 60))
	_place_at(world.spawn + Vector2(-90, 60))
	intro.start()


func _place_at(p: Vector2) -> void:
	var x: float = p.x - world.ox
	var z: float = p.y - world.oz
	player.global_position = Vector3(x, world.ground(x, z), z)
	player.velocity = Vector3.ZERO


# TREINO LIVRE: entra pelo menu ou pela câmara
var livre = preload("res://scripts/livre.gd").new(self)
func treina_livre() -> void:
	if not started:
		_begin(false)
		await get_tree().create_timer(0.6).timeout
	if started and not livre.on:
		livre.comeca()


func _begin(test: bool) -> void:
	started = true
	mode = "jogo"
	player.rests = ["p/stretch", "p/scout", "p/fold", "p/hip", "p/palmfist"]
	player.rest_wait = 14.0
	player.ki_show = 0.0
	player.feel = ""
	menu.visible = false
	ajustes.music("estrada")
	testing = test
	# o menu mora no pôr do sol; o jogo volta na hora em que a pessoa parou (e a primeira vez é de manhã)
	world.clock = fposmod(float(progress.n.get("hora", 0.33)), 1.0)
	creator.palco(false)
	creator.visible = false
	hud.visible = not test
	cam_yaw = 0.0
	calm = 0.0
	if test:
		_to_spawn()
	else:
		_volta_lugar()
	player.set_look(player.look)
	elenco.termina()
	places.termina()
	if test:
		locked = false
		player.flying = true
		player.global_position.y += 90.0
		perf.label.visible = true
		perf.start()
	else:
		if not watching and progress.chapter == 0 and progress.step == 0 and progress.ended == "" and world.planet == 0 and not progress.n.has("infancia"):
			_infancia.call_deferred()
			return
		_msg(Story.CH[progress.chapter]["title"] if progress.ended == "" else "O mundo inteiro é seu.", 4.0)


# o jogo abre com ele criança
func _infancia() -> void:
	progress.n["infancia"] = 1
	hud.visible = false
	await memoria("mundo")
	await memoria("quintal")
	await cenas(["infancia", "jantar"])
	hud.visible = true
	progress.save()
	_msg(Story.CH[0]["title"], 4.0)


# o filme do mundo em desenho, e a tarde no terreiro que ensina a jogar
func memoria(nome: String) -> void:
	_curtain()
	curtain.color = Color.BLACK
	curtain.visible = true
	curtain.modulate.a = 1.0
	talking = true
	_free_touch()
	if nome == "mundo":
		var m = load("res://scripts/mundo.gd").new()
		add_child(m)
		m.roda(self, player.look)
		curtain.visible = false
		await m.acabou
	else:
		var q = load("res://scripts/quintal.gd").new()
		add_child(q)
		q.entra(self)
		await q.acabou
	curtain.color = Color.BLACK
	curtain.visible = true
	curtain.modulate.a = 1.0
	talking = true


# CENAS, no menu: leva ao planeta e ao lugar da cena, com quem participa dela; o progresso não muda
var curtain: ColorRect
var watching := false

func watch(k: int, part: String) -> void:
	if watching:
		return
	watching = true
	_curtain()
	curtain.color = Color.BLACK
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	curtain.visible = true
	curtain.modulate.a = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	var planet0: int = world.planet
	if part.begins_with("f:"):
		_begin(false)
		msg_timer = 0.05
		if world.planet != k:
			change_planet(k)
		else:
			_to_spawn()
		for i in 25:
			await get_tree().process_frame
		if part.substr(2) in ["mundo", "quintal"]:
			await memoria(part.substr(2))
			talking = false
		else:
			await cenas([part.substr(2)], k)
		if world.planet != planet0:
			change_planet(planet0)
		_to_menu()
		lift(1.0)
		watching = false
		menu.scene_done()
		return
	var sx: Dictionary = saga.find(part.substr(2)) if part.begins_with("x:") else {}
	if not sx.is_empty():
		k = saga.planet_of(sx)
	var ch: Dictionary = Story.CH[k]
	_begin(false)
	talking = true
	msg_timer = 0.05
	if world.planet != k:
		change_planet(k)
	else:
		_to_spawn()
	var who: String = ch["mentor"]
	var lines: Array
	if not sx.is_empty():
		who = sx["who"]
		lines = sx["lines"] + sx.get("depois", [])
	elif part == "depois":
		who = ch["depois_by"]
		lines = ch["depois"]
	else: match part:
		"GRAV":
			lines = Story.GRAV
		"ODIO":
			who = ch["boss"]
			lines = Story.ODIO
		"EPILOGO":
			await epilogo.run()
			if world.planet != planet0:
				change_planet(planet0)
			_to_menu()
			lift(1.0)
			watching = false
			menu.scene_done()
			return
		"camp":
			who = ch.get("camp_by", "")
			lines = ch[part]
		_:
			lines = ch[part]
	if part in ["pre", "ODIO"]:
		who = ch["boss"]
		var ar: Dictionary = world.nearest("arena", world.spawn, {})
		if not ar.is_empty():
			travel(ar["pos"])
		fight = {"id": "", "kind": "arena", "left": 0, "at": world.to_abs(player.global_position + Vector3(0, 0, -5)), "story": false}
		fight_wait = 99.0
	# espera o chão e a vila aparecerem
	for i in 25:
		await get_tree().process_frame
	player.flying = false
	player.global_position.y = world.ground(player.global_position.x, player.global_position.z)
	var guest: Node3D = null
	if part in ["pre", "ODIO"]:
		_spawn_enemy({"name": who, "look": ch["look"], "hp": 4.0})
		var p: Vector3 = player.global_position + Vector3(0, 0, -3.4)
		p.y = world.ground(p.x, p.z)
		enemy.global_position = p
		enemy.face(player.global_position - p)
		player.face(p - player.global_position)
	elif part != "camp":
		# o mentor de verdade mora ali perto; se ainda não apareceu, entra um igual
		for i in 100:
			for c in places.get_children():
				if c.get("who") == who:
					guest = c
			if guest != null:
				break
			await get_tree().process_frame
		if guest == null:
			guest = CharacterBody3D.new()
			guest.set_script(load("res://scripts/npc.gd"))
			guest.who = who
			guest.fixed = saga._look(sx) if not sx.is_empty() else (ch["mlook"] if part != "depois" else (corte._nox_look() if who == "???" else ch["look"]))
			guest.roam = 0.0
			guest.sd = 7
			var g: Vector3 = player.global_position + Vector3(0, 0, -2.3)
			guest.home = world.to_abs(g)
			places.add_child(guest)
			guest.global_position = Vector3(g.x, world.ground(g.x, g.z), g.z)
			guest.set_meta("cena", true)
		guest.greeted = true
		var f: Vector3 = guest.global_position + Vector3(0, 0, 2.3)
		player.global_position = Vector3(f.x, world.ground(f.x, f.z), f.z)
		player.face(guest.global_position - player.global_position)
		use_now = {"kind": "npc", "id": "", "npc": guest, "label": ""}
		if who == "???":
			guest.give(Objetos.make("visor"))
	for i in 6:
		await get_tree().process_frame
	create_tween().tween_property(curtain, "modulate:a", 0.0, 0.5)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	await _say(who, lines)
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	curtain.visible = true
	curtain.modulate.a = 1.0
	pounce = false
	use_now = {}
	for c in places.get_children():
		if c.get("who") == who and who != "":
			c.visible = true
	if is_instance_valid(guest) and guest.has_meta("cena"):
		guest.queue_free()
	if is_instance_valid(baby):
		baby.queue_free()
		baby = null
	_remove_enemy()
	if world.planet != planet0:
		change_planet(planet0)
	_to_menu()
	curtain.visible = false
	watching = false
	menu.scene_done()


# véu de cor para trocar de lugar sem tela preta
func veil(c: Color, time: float) -> void:
	_curtain()
	curtain.color = c
	curtain.modulate.a = 0.0
	curtain.visible = true
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(curtain, "modulate:a", 1.0, time)
	await tw.finished


func lift(time := 0.7) -> void:
	var tw := create_tween()
	tw.tween_property(curtain, "modulate:a", 0.0, time)
	tw.tween_callback(func():
		curtain.visible = false
		curtain.color = Color.BLACK)


# põe a câmera atrás do jogador, olhando para esse lado
func look_along(d: Vector3) -> void:
	cam_yaw = atan2(-d.x, -d.z)
	cam_pitch = clampf(asin(clampf(-d.y, -1.0, 1.0)), -1.2, 1.2)
	cam_focus = player.global_position + Vector3(0, 1.35, 0)


func _curtain() -> void:
	if curtain != null:
		return
	var cl := CanvasLayer.new()
	cl.layer = 50
	add_child(cl)
	curtain = ColorRect.new()
	curtain.color = Color.BLACK
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(curtain)


func test_done() -> void:
	testing = false
	joy_vec = Vector2.ZERO
	_layout()
	_to_menu()


# não tem ponto de volta: a pessoa volta exatamente onde estava, na mesma hora do dia e olhando para o mesmo lado
func _guarda_lugar() -> void:
	if not started or mode != "jogo" or testing or talking or masmorra != null or espaco.on:
		return
	progress.n["hora"] = snappedf(world.clock, 0.001)
	var a: Vector2 = world.to_abs(player.global_position)
	progress.rest = {"planeta": world.planet, "x": a.x, "z": a.y, "y": player.global_position.y, "voa": player.flying, "olha": cam_yaw}


func _volta_lugar(no_ar := true) -> void:
	var q: Dictionary = progress.rest
	if int(q.get("planeta", -1)) != world.planet:
		_to_spawn()
		return
	travel(Vector2(q["x"], q["z"]))
	cam_yaw = float(q.get("olha", 0.0))
	var alto := float(q.get("y", -INF))
	if no_ar and alto > player.global_position.y + 0.05:
		player.global_position.y = alto + 0.05
		player.flying = player.flying or bool(q.get("voa", false))
		cam_focus = player.global_position + Vector3(0, 1.4, 0)


func _to_menu() -> void:
	if livre.on:
		livre.para()
	if dentro != null:
		dentro.sai()
	if masmorra != null:
		masmorra.sai()
	_guarda_lugar()
	_guarda_degrau()
	espaco.leave()
	progress.save()
	fight = {}
	started = false
	locked = true
	joy_vec = Vector2.ZERO
	player.revive()
	player_dead = false
	clash = false
	clash_bar.visible = false
	for b in [beam_p, beam_e]:
		if is_instance_valid(b):
			b.queue_free()
	for n in ["charge", "wind", "beam"]:
		fx.loop_sound(n, false)
	player.set_aura(false)
	hud.visible = false
	_to_spawn()
	_show_menu()


func _on_fly_pressed() -> void:
	if espaco.on:
		_msg("Aqui em cima não tem chão para pousar", 1.5)
		return
	if started and not player_dead and not clash:
		player.toggle_fly()


func _toggle_lock() -> void:
	locked = not locked
	_msg("Mira travada" if locked else "Câmera livre", 1.2)


func _input(event: InputEvent) -> void:
	if map_open or talking or foto and foto.on or painel.visible:
		return
	if event is InputEventScreenTouch:
		_release(event.index)
		if event.pressed and started and not map_open and not testing:
			_press(event.index, event.position)
	elif event is InputEventScreenDrag:
		if event.index == joy_touch:
			joy_vec = ((event.position - joy_origin) / 80.0).limit_length(1.0)
		elif event.index == joy2_touch:
			joy2_vec = ((event.position - joy2_base.position - Vector2(100, 100)) / 86.0).limit_length(1.0)
		elif event.index == look_touch:
			# puxar o menu: risco rápido para baixo começando no alto da tela
			if risco_t > 0.0 and event.position.y - risco_y > 170.0 and absf(event.position.x - risco_x) < 90.0:
				risco_t = 0.0
				cam_pitch = risco_p
				painel.open_it()
				return
			if player.jet:
				jet_drag += Vector2(event.relative.x * 0.0065, event.relative.y * 0.0065) * ajustes.v["camera"]
				return
			cam_yaw -= event.relative.x * 0.008 * ajustes.v["camera"]
			cam_pitch = clampf(cam_pitch + event.relative.y * 0.005 * ajustes.v["camera"], -1.25 if player.flying else -0.3, 1.3)


func _press(index: int, pos: Vector2) -> void:
	if minimap.visible and Rect2(minimap.position, minimap.size).has_point(pos):
		_open_map(true)
		return
	for key in buttons:
		var b: Control = buttons[key]
		if not b.visible:
			continue
		if pos.distance_to(b.position + b.size * 0.5) <= b.size.x * 0.56:
			held[index] = key
			if key in ["menu", "ficha", "gesto", "foto", "use", "espada", "andar"]:
				_release(index)
			key_down(key)
			return
	if joy2_base.visible and joy2_touch == -1 and pos.distance_to(joy2_base.position + Vector2(100, 100)) < 148.0:
		joy2_touch = index
		joy2_vec = ((pos - joy2_base.position - Vector2(100, 100)) / 86.0).limit_length(1.0)
		return
	if pos.x < get_viewport().get_visible_rect().size.x * 0.45:
		if joy_touch == -1:
			joy_touch = index
			joy_origin = pos
	elif look_touch == -1:
		look_touch = index
		risco_t = 0.40 if pos.y < get_viewport().get_visible_rect().size.y * 0.30 and not player.flying else 0.0
		risco_x = pos.x
		risco_y = pos.y
		risco_p = cam_pitch


func _release(index: int) -> void:
	if index == joy_touch:
		joy_touch = -1
		joy_vec = Vector2.ZERO
	if index == look_touch:
		look_touch = -1
	if index == joy2_touch:
		joy2_touch = -1
		joy2_vec = Vector2.ZERO
	if held.has(index):
		var key: String = held[index]
		held.erase(index)
		key_up(key)


# no voo caça o canto direito vira o segundo analógico; travou a mira ou pousou, os golpes voltam
func _caca_tela() -> void:
	player.caca = ajustes.v["caca"] > 0.5
	var ca: bool = player.jet and player.caca
	buttons["caca"].visible = player.jet
	if buttons["caca"].down != player.caca:
		buttons["caca"].set_down(player.caca)      # fica aceso enquanto o modo está ligado
	for k in ["atk", "pulo", "blk", "dodge"]:
		buttons[k].visible = not ca
	joy2_base.visible = ca and joy_base.visible
	joy2_knob.visible = joy2_base.visible
	if not joy2_base.visible:
		joy2_touch = -1
		joy2_vec = Vector2.ZERO
	joy2_knob.position = joy2_base.position + Vector2(61, 61) + joy2_vec * 66.0


# o mesmo comando, venha do dedo ou do controle
func key_down(key: String) -> void:
	if not key in ["menu", "ficha", "gesto", "foto", "use", "espada", "andar"]:
		buttons[key].set_down(true)
	if clash:
		if key in ["atk", "beam"]:
			clash_k += 0.05
			fx.shake(0.12)
		return
	match key:
		"fly":
			_on_fly_pressed()
		"caca":
			ajustes.v["caca"] = 0.0 if player.caca else 1.0
			ajustes.save()
			player.caca = not player.caca
			_msg("Esquerdo acelera e gira. Direito aponta" if player.caca else "Voo normal", 1.4)
			fx.sound("kistart" if player.caca else "dodge", 1.3, -5.0)
		"menu":
			painel.open_it()
		"ficha":
			ficha.open_it()
		"gesto":
			gestos.open_it()
		"espada":
			player.alterna_espada()
		"andar":
			var vai: bool = progress.n.get("andar", 0) != 1
			progress.n["andar"] = 1 if vai else 0
			progress.save()
			buttons["andar"].set_ready(1.0 if vai else 0.0)
			_msg("Andando" if vai else "Correndo", 1.0)
			fx.sound("bipe", 1.2 if vai else 1.6, -12.0)
		"mundo":
			_abre_dentro()
		"foto":
			foto.abre()
		"lock":
			_toggle_lock()
		"heal":
			_heal()
		"use":
			_use()
		_:
			if btn.has(key):
				btn[key] = true
			player.on_button(key)


func key_up(key: String) -> void:
	buttons[key].set_down(false)
	if btn.has(key):
		btn[key] = false


func _notification(what: int) -> void:
	# saída normal: não é travamento
	if player and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_EXIT_TREE]:
		diario.note(self, false)
		if what != NOTIFICATION_EXIT_TREE and started and not testing:
			_guarda_lugar()
			_guarda_degrau()
			progress.save()
	# Ao sair do jogo, solta tudo para não ficar toque preso
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		for index in held.keys():
			_release(index)
		_release(joy_touch)
		_release(look_touch)


# a câmera olha sem nunca se perder. O look_at do motor zera quando o alvo fica em cima da linha do "para cima", e no celular
# ele não avisa: o tamanho da câmera vira zero, cada quadro herda o anterior, e a tela fica lisa para sempre
func olha(alvo: Vector3, cima: Vector3) -> void:
	var z := camera.global_position - alvo
	if not z.is_finite() or z.length_squared() < 0.0001:
		return
	z = z.normalized()
	if not cima.is_finite() or cima.length_squared() < 0.01:
		cima = Vector3.UP
	var x := cima.cross(z)
	if x.length_squared() < 0.003:
		x = Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
		x -= z * x.dot(z)
	x = x.normalized()
	camera.global_transform = Transform3D(Basis(x, z.cross(x), z), camera.global_position)


# e se mesmo assim alguma coisa a quebrar (numa cena, num corte), ela volta no quadro seguinte
var cam_salva := 0
func _guarda_camera() -> void:
	var b := camera.global_transform
	var ruim := not b.is_finite() or b.basis.determinant() < 0.5 or not is_finite(camera.fov) or camera.fov < 2.0
	if not (cam_focus.is_finite() and cam_mola.is_finite() and cam_mola_v.is_finite() and cam_ac.is_finite() and cam_vel.is_finite() and cam_up.is_finite()) or not is_finite(cam_dist + cam_yaw + cam_pitch + cam_passo + cam_passo_v + cam_lua + corre_v):
		ruim = true
		cam_mola = Vector3.ZERO
		cam_mola_v = Vector3.ZERO
		cam_ac = Vector3.ZERO
		cam_vel = Vector3.ZERO
		cam_passo = 0.0
		cam_passo_v = 0.0
		cam_lua = 0.0
		corre_v = 0.0
		cam_dist = 4.7
		cam_yaw = cam_yaw if is_finite(cam_yaw) else 0.0
		cam_pitch = cam_pitch if is_finite(cam_pitch) else 0.15
	if ruim:
		cam_salva += 1
		cam_up = Vector3.UP
		cam_focus = player.global_position + Vector3(0, 1.35, 0)
		camera.fov = 65.0
		camera.global_transform = Transform3D(Basis.IDENTITY, cam_focus + Vector3(0, 0.6, 4.7))


# o que muda devagar não precisa de conta a cada quadro: junta o tempo e faz de vez em quando
var logica_d := 0.0
var sol_d := 0.0
var agua_d := 0.0
var sol_n := 0
var saga_d := 0.0
func _passo(delta: float) -> void:
	if lab.prof != null:
		lab.marca("")
	_update_clash(delta)
	if camera == null or player == null:
		return
	_guarda_camera()
	_recenter()
	var rp: Vector2 = room_abs() - Vector2(world.ox, world.oz)
	room.visible = rp.length() < 4000.0 and not espaco.on
	room.global_position = Vector3(rp.x, world.spawn_h, rp.y)
	if not started:
		if mode == "abertura":
			return
		# menu: herói à direita, câmera viva; criação: de frente
		var asp := get_viewport().get_visible_rect().size.aspect()
		var tt := Time.get_ticks_msec() * 0.001
		# de perto só o rosto se mexe; de corpo inteiro ele faz gestos
		var close: bool = mode == "criar" and creator.focus[1] < 1.6
		player.rests = ["p/fold", "p/hip", "p/scout", "p/stretch"]
		player.rest_wait = 11.0
		# no menu também tem chão: sem isto os pés não se ajustavam ao terreno
		player.velocity = Vector3.ZERO
		player.pitch_extra = 0.0
		player.global_position.y = world.ground(player.global_position.x, player.global_position.z)
		player.grounded = true
		if player.ki_show > 0.0:
			var before: float = player.ki_show
			player.ki_show -= delta
			if player.ki_show > 1.3:
				player.play("p/charge", 1.0, false, 0.2)
				player.feel = "rage"
			elif before > 1.3:
				player.play("p/charge_out", 1.0, true, 0.1)
				player.feel = "yell"
				fx.voice("voz_ki", player.tone, -4.0)
			player.set_aura(player.ki_show > 0.35, player.aura_color, 0.95)
			if player.ki_show <= 0.35:
				player.feel = ""
		elif close:
			player.idle_t = 0.0
			player.rest_pick = ""
			player.play("p/calm", 1.0, false, 0.6)
		else:
			player.play_rest(delta)
		player.update_aura(delta)
		player.gaze = camera.global_position if (mode == "menu" and fmod(tt, 14.0) > 9.0) or (close and fmod(tt, 7.0) < 4.5) else Vector3.INF
		camera.fov = lerpf(camera.fov, 45.0 if mode == "criar" else 40.0, 0.2)
		if mode == "criar":
			player.rotation.y = lerp_angle(player.rotation.y, PI + creator.spin, 0.3)
			# aproxima da parte que está sendo escolhida
			var fc: Array = creator.focus
			var near: float = fc[1]
			var side := asp * 0.150 * near
			camera.global_position = camera.global_position.lerp(player.global_position + Vector3(side, fc[0] + near * 0.02, near) * (1.10 if near > 3.0 else player.model.scale.y), 0.14)
			camera.look_at(camera.global_position + Vector3(0, -0.055 if near > 3.0 else -0.02, -1))
		else:
			player.rotation.y = lerp_angle(player.rotation.y, PI - 0.35, 0.1)
			var side := -asp * 0.36
			camera.global_position = camera.global_position.lerp(player.global_position + Vector3(side + sin(tt * 0.25) * 0.12, 0.9 + sin(tt * 0.4) * 0.05, 3.3) * Vector3(1.0, 1.0, 1.0) * player.model.scale.y, 0.12)
			camera.look_at(camera.global_position + Vector3(0.0, 0.045, -1))
		if camera.global_position.distance_to(player.global_position) > 30.0:
			camera.global_position = player.global_position + Vector3(0, 1, 3.4)
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		world.clock = 0.36 if mode == "criar" else 0.705
		world.advance(0.0)
		marker.visible = false
		world.update(player.global_position)
		places.adianta(delta, mode == "menu")
		return
	if testing:
		# voo automático em curva por cima do relevo
		joy_vec = Vector2(0, -1)
		cam_yaw += delta * 0.05
		cam_pitch = clampf((player.altitude() - 90.0) * 0.006, -0.5, 0.5)
	var pf: bool = lab.prof != null
	if pf:
		lab.marca("f_inicio")
	if not testing and not espaco.on:
		places.update(delta)
		places.adianta(delta, talking)      # parado no ar olhando o céu, cada peça montada aqui era um tranco
		if pf:
			lab.marca("f_lugares")
		logica_d += delta
		if logica_d >= 0.045 or is_instance_valid(enemy) or not fight.is_empty():
			_world_logic(logica_d)
			logica_d = 0.0
		if pf:
			lab.marca("f_logica")
	sol_d += delta
	sol_n += 1
	if sol_n % 3 == 0 or nuvens.inside > 0.005 or agua.under > 0.0 or espaco.on or player.altitude() > 500.0:
		world.advance(sol_d)
		sol_d = 0.0
	if pf:
		lab.marca("f_avanca")
	if espaco.on:
		use_now = {}
		buttons["use"].visible = false
	elif not testing and not talking:
		espaco.air(delta)
	var head: Vector3 = player.global_position + Vector3(0, 1.35, 0)
	var focus := head
	if player.falling:
		focus += player.velocity * delta      # a câmera é posta antes de ele andar: caindo a 100 m/s com o celular lento, ele escapava por baixo da tela
	# quanto mais rápido, mais a câmera fica para trás e mais a lente abre: a velocidade se lê sem número
	var veloz: float = 1.0 - exp(-player.velocity.length() / 60.0) if player.flying or player.falling else 0.0
	# correndo no chão também: a câmera abre um pouco, fica para trás na arrancada e balança com a pisada
	var chao_v: float = smoothstep(5.0, 11.5, player.velocity.length()) if player.grounded and not player.flying else 0.0
	corre_v = lerpf(corre_v, chao_v, 1.0 - exp(-3.0 * delta))
	veloz = maxf(veloz, 0.20 * corre_v + 0.40 * corre_v * smoothstep(14.0, 30.0, player.velocity.length()))
	# andando devagar a câmera chega mais perto: dá para ver a roupa mexer
	calmo_k = lerpf(calmo_k, 1.0 if player.calmo and player.grounded and not player.flying and chao_v < 0.3 and player.velocity.length() > 0.6 else 0.0, 1.0 - exp(-1.2 * delta))
	var want_dist: float = 4.7 + 0.9 * veloz + 0.6 * player.kick + 0.35 * corre_v - 0.75 * calmo_k
	var on: bool = locked and started and is_instance_valid(enemy) and not enemy.dead
	if on:
		# por cima do ombro, com o inimigo sempre no quadro
		var away: Vector3 = player.global_position - enemy.global_position
		var gap := Vector2(away.x, away.z).length()
		# troca de golpes: a câmera abre de lado para mostrar o punho chegando; andou ou parou, ela volta
		if (player.action in ["atk", "flurry", "pursue"] or enemy.state in ["stagger", "launched", "caido"] or player.action == "hurt") and gap < 5.0:
			melee_t = 1.1
		elif joy_vec.length() > 0.4:
			melee_t = minf(melee_t, 0.25)
		melee_t = maxf(0.0, melee_t - delta)
		melee = move_toward(melee, 1.0 if melee_t > 0.0 else 0.0, delta * (4.5 if melee_t > 0.0 else 1.6))
		var mk := melee * melee * (3.0 - 2.0 * melee)
		if gap > 0.6:
			var base := atan2(away.x, away.z)
			# abre para o lado em que a câmera já está, para nunca cruzar a linha da luta
			var turn_to := lerpf(0.32, 1.12, mk)
			if melee > 0.3 and wrapf(cam_yaw - base, -PI, PI) < 0.0:
				turn_to = -turn_to
			if player.action != "iai":      # no saque ele passa para o outro lado: a câmera fica e vê os três na mesma linha
				cam_yaw = lerp_angle(cam_yaw, base + turn_to, 1.0 - exp(-lerpf(6.0, 5.0, mk) * delta))
		cam_pitch = lerpf(cam_pitch, clampf((lerpf(0.2, 0.1, mk) if dentro == null or not dentro.on else -0.02) + away.y / maxf(gap, 3.0) * 0.6, -0.6, 1.0), 1.0 - exp(-4.0 * delta))
		focus = head.lerp(enemy.global_position + Vector3(0, 1.2, 0), lerpf(0.35 if gap < 12.0 else 0.15, 0.5, mk))
		want_dist = lerpf(clampf(4.4 + gap * 0.25, 4.6, 7.5), clampf(3.3 + gap * 0.45, 3.6, 7.5), mk) + (1.3 if not enemy.boss.is_empty() else 0.0)
	else:
		melee = 0.0
		melee_t = 0.0
	if ceu.ride:
		want_dist = 12.5
		focus = head + Vector3(0, 1.0, 0)
	if clash:
		want_dist = 11.0
		cam_yaw += 0.9 * (1.0 - exp(-6.0 * delta))
	cam_dist = lerpf(cam_dist, want_dist, 1.0 - exp(-5.0 * delta))
	cam_focus = cam_focus.lerp(focus, 1.0 - exp(-(14.0 + player.velocity.length() * 0.6) * delta))
	if cam_focus.distance_to(focus) > 9.0:
		cam_focus = focus
	# na mola da árvore a câmera chega perto e abre de lado, sem mexer no comando; depois devolve
	cam_lua = lerpf(cam_lua, 1.0 if player.lua.fase >= 2 else 0.0, 1.0 - exp(-(6.0 if player.lua.fase >= 2 else 2.2) * delta))
	var gira: float = cam_yaw + 0.75 * cam_lua
	var offset := Vector3(sin(gira) * cos(cam_pitch), sin(cam_pitch), cos(gira) * cos(cam_pitch)) * cam_dist * (1.0 - 0.26 * cam_lua)
	if player.jet:
		offset = player.fly_b.z * cam_dist + player.fly_b.y * 0.95
	# mola: arrancou, ela fica; freou, ela passa do ponto; curvou, ele sai do meio da tela e volta
	if (player.jet and not player.caca or corre_v > 0.05 and player.grounded) and not on:
		var ac: Vector3 = (player.velocity - cam_vel) / maxf(delta, 0.001)
		cam_ac = cam_ac.lerp(ac.limit_length(90.0), 1.0 - exp(-7.0 * delta))
		cam_mola_v += ((-cam_ac * 0.022).limit_length(1.15) - cam_mola) * 38.0 * delta - cam_mola_v * 9.5 * delta
		cam_mola += cam_mola_v * delta
	else:
		cam_ac = cam_ac.lerp(Vector3.ZERO, 1.0 - exp(-6.0 * delta))
		cam_mola = cam_mola.lerp(Vector3.ZERO, 1.0 - exp(-5.0 * delta))
		cam_mola_v = Vector3.ZERO
	cam_vel = player.velocity
	cam_passo_v += (-cam_passo * 210.0 - cam_passo_v * 20.0) * minf(delta, 0.033)
	cam_passo += cam_passo_v * minf(delta, 0.033)
	var pos := cam_focus + offset + cam_mola - Vector3(0, cam_passo * 0.5, 0)
	pos.y = maxf(pos.y, world.ground(pos.x, pos.z) + 0.35)
	# não entra em casas nem muros
	var ray := PhysicsRayQueryParameters3D.create(head, pos)
	ray.collision_mask = 1 | 4   # tronco de árvore não atrapalha a câmera
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit["collider"] is StaticBody3D:
		var back := (pos - head).normalized()
		var room_left: float = head.distance_to(hit["position"]) - 0.35
		pos = head + back * maxf(room_left, 0.0)
		if room_left < 1.7:
			# parede colada nas costas: sobe por cima do ombro
			pos = head + back * 1.2 + Vector3(0, 1.5 - maxf(room_left, 0.0) * 0.6, 0)
	if foto.on:
		world.update(player.global_position)
		return
	if corte.frame() or epilogo.frame() or ficha.frame(delta) or painel.frame(delta) or livro.visible or _ko_camera(delta) or _talk_camera(delta):
		world.update(player.global_position)
		return
	camera.global_position = pos
	var up_to: Vector3 = player.fly_b.y.rotated(player.fly_b.z, -player.roll_k * 0.10 + player.banco * 0.16) if player.jet else Vector3.UP
	if cam_up.dot(up_to) < -0.9:
		cam_up += camera.global_transform.basis.x * 0.3
	cam_up = cam_up.lerp(up_to, 1.0 - exp(-((16.0 if player.caca else 9.0) if player.jet else 7.0) * delta)).normalized()
	olha(cam_focus + cam_mola * 0.35, cam_up)
	if pf:
		lab.marca("f_camera")
	camera.fov = lerpf(camera.fov, (74.0 if espaco.on else 65.0) + 9.0 * voo.rush + 11.0 * player.boost_k * player.turbo + 14.0 * veloz + 5.0 * player.kick, 1.0 - exp(-4.5 * delta))
	world.update(player.global_position)
	var sh: float = fx.shake_amount + 0.022 * voo.risco * voo.risco      # a pressa treme um pouco
	camera.fov -= fov_soco * 0.35
	camera.h_offset = randf_range(-sh, sh) * 0.5
	camera.v_offset = randf_range(-sh, sh) * 0.5
	marker.visible = on
	if on:
		marker.global_position = enemy.global_position + Vector3(0, (2.35 if enemy.boss.is_empty() else 3.2) + sin(Time.get_ticks_msec() * 0.006) * 0.06, 0)


func spawn_beam(from: Node3D, from_player: bool, damage: float) -> Node3D:
	var b := Node3D.new()
	b.set_script(Beam)
	b.from_player = from_player
	b.damage = damage
	b.color = player.aura_color if from_player else Color(0.65, 0.15, 1.0)
	b.origin = from.global_position + Vector3(0, 1.3, 0) - from.global_transform.basis.z * 0.9
	var target = enemy if from_player else player
	b.dir = -from.global_transform.basis.z
	if is_instance_valid(target) and not target.dead:
		b.dir = (target.global_position + Vector3(0, 1.1, 0) - b.origin).normalized()
	add_child(b)
	if from_player:
		if online != null:
			online.onda(b.origin, b.dir)
		beam_p = b
		# o inimigo já estava carregando a dele: solta na hora e as duas se chocam
		if is_instance_valid(enemy) and enemy.move == "onda" and enemy.state == "windup":
			enemy.t = enemy.windup
	else:
		beam_e = b
	fx.sound("blast", 0.6)
	fx.shake(0.25)
	for q in 3:
		fx.ring_facing(b.origin + b.dir * 0.7 * q, b.dir, b.color, 2.3 - 0.5 * q)      # a boca do raio empurra o ar para os lados
	return b


func onda_de_fora(o: Vector3, dir: Vector3, c: Color) -> void:
	var b := Node3D.new()
	b.set_script(Beam)
	b.from_player = false
	b.enfeite = true
	b.damage = 0.0
	b.color = c
	b.origin = o
	b.dir = dir
	add_child(b)
	fx.sound("blast", 0.6, -4.0)


func beam_hit(b: Node3D, target) -> void:
	fx.explosion(target.global_position + Vector3(0, 1.0, 0), b.color, 1.3)
	if b.from_player:
		target.take_damage(b.damage, true)
	else:
		target.take_hit(b.damage, b.origin, true)


func _update_clash(delta: float) -> void:
	var p_on: bool = is_instance_valid(beam_p) and not beam_p.is_queued_for_deletion()
	var e_on: bool = is_instance_valid(beam_e) and not beam_e.is_queued_for_deletion()
	fx.loop_sound("beam", p_on or e_on)
	if not (p_on and e_on):
		if clash:
			_end_clash()
		return
	var gap: Vector3 = beam_e.origin - beam_p.origin
	if not clash:
		if beam_p.hit_done or beam_e.hit_done or beam_p.length + beam_e.length < gap.length():
			return
		clash = true
		clash_k = 0.5
		clash_t = 0.0
		beam_p.clashing = true
		beam_e.clashing = true
		clash_bar.visible = true
		_msg("CHOQUE! Toque Atacar sem parar!", 9.0)
		fx.sound("boom")
		fx.shake(0.5)
	clash_t += delta
	clash_k -= (0.15 + 0.03 * world.planet + 0.02 * clash_t) * delta
	beam_p.dir = gap.normalized()
	beam_e.dir = -gap.normalized()
	beam_p.length = gap.length() * clampf(clash_k, 0.03, 0.97)
	beam_e.length = gap.length() * (1.0 - clampf(clash_k, 0.03, 0.97))
	clash_bar.value = clash_k
	fx.shake(0.1)
	if randf() < delta * 14.0:
		fx.impact(beam_p.origin + beam_p.dir * beam_p.length, true)
	if clash_k >= 1.0 or clash_k <= 0.0:
		var won := clash_k >= 1.0
		var strong: Node3D = beam_p if won else beam_e
		var weak: Node3D = beam_e if won else beam_p
		if won:
			aventura.add("choques")
		weak.queue_free()
		_end_clash()
		strong.damage *= 1.4
		strong.hit_done = true
		strong.life = 0.4
		if not won:
			player.invul = 0.0
		_msg("Você venceu o choque!" if won else "Você perdeu o choque!", 2.0)
		beam_hit(strong, enemy if won else player)


func _end_clash() -> void:
	clash = false
	clash_bar.visible = false
	msg_timer = minf(msg_timer, 0.1)
	for b in [beam_p, beam_e]:
		if is_instance_valid(b):
			b.clashing = false


func _process(delta: float) -> void:
	var pf: bool = lab.prof != null
	if pf:
		lab.prof["_quadros"] = lab.prof.get("_quadros", 0) + 1
		lab.marca("")
	elenco.tick(delta)
	if pf:
		lab.marca("elenco")
	_cinema(delta)
	_mouths()
	_barks(delta)
	if pf:
		lab.marca("bocas")
	diario.tick(self, delta)
	if pf:
		lab.marca("diario")
	aventura.tick(delta)
	casos.tick(delta)
	irmaos.tick(delta)
	vigias.tick(delta)
	risco_t = maxf(0.0, risco_t - delta)
	vida.tick(delta)
	molhado.tick(delta)
	if pf:
		lab.marca("vida")
	saga_d += delta
	if saga_d >= 0.12:
		saga.tick(saga_d)
		saga_d = 0.0
	if pf:
		lab.marca("saga")
	voo.tick(delta)
	if pf:
		lab.marca("voo")
	dia.tick()
	nuvens.tick(delta)
	if pf:
		lab.marca("nuvens")
	world.paint_sky()
	if pf:
		lab.marca("ceu")
	serra.tick(delta)
	if pf:
		lab.marca("serra")
	# longe da água não há o que respingar: as contas dela vão uma vez a cada três quadros
	agua_d += delta
	if agua_d >= 0.06 or sol_n % 3 == 1 or agua.power > 0.01 or agua.lens > 0.0 or agua.swim or agua.under > 0.0:
		agua.tick(agua_d)
		agua_d = 0.0
	if pf:
		lab.marca("agua")
	corrida.tick(delta)
	controle.tick(delta)
	_ride()
	_caca_tela()
	if pf:
		lab.marca("resto")
	joy_knob.position = joy_base.position + Vector2(55, 55) + joy_vec * 60.0

	if started and not testing and player and not player_dead:
		in_room = masmorra != null or player.global_position.distance_to(room.global_position) < 4.8
		if in_room and not talking and progress.ended == "" and progress.chapter == 1 and world.planet == 1 and progress.step == 2:
			_grav_scene()
		if not talking:
			treino.tick(delta)

	if msg_timer > 0.0:
		msg_timer -= delta
		if msg_timer <= 0.0:
			msg_label.text = ""
			msg_label.visible = false

	if started and player:
		hp_bar.max_value = player.max_hp
		hp_bar.value = max(0.0, player.hp)
		ki_bar.max_value = player.max_ki
		ki_bar.value = player.ki
		sta_bar.max_value = player.max_stamina
		sta_bar.value = player.stamina
		letra_t -= delta
	if started and player and letra_t <= 0.0:
		# velocidade e distância mudam a cada quadro, e redesenhar letra é caro: cinco vezes por segundo dá para ler igual
		letra_t = 0.2
		status_label.text = ""
		if player.formas.on() and not player.flying:
			status_label.text += player.formas.de()["nome"]
		if espaco.on:
			status_label.text += espaco.status()
		elif player.flying:
			status_label.text += "%d km/h   %d m de altura" % [int(player.velocity.length() * 3.6), int(player.altitude())]
			status_label.text += corrida.status()
	if map_open:
		var side: float = world.HALF * 2.0 / 1000.0
		map_info.text = "%s  -  %d x %d km\nToque para marcar o destino. Arraste para mover." % [world.data["name"], int(side), int(side)]
		if bigmap.target.x != INF:
			map_info.text += "\nDestino a %d km" % int(bigmap.target.distance_to(world.to_abs(player.global_position)) / 1000.0)

	boss_label.text = enemy.boss["name"] if is_instance_valid(enemy) and not enemy.boss.is_empty() else ""
	_hud_goal()
	goal_label.visible = goal_label.text != ""
	hud.visible = started and not testing and not talking and not map_open and not foto.on
	if started and player:
		_hud_state()
	_golpes(delta)
	if pf:
		lab.marca("tela")
	enemy_bar.visible = is_instance_valid(enemy)
	if is_instance_valid(enemy):
		enemy_bar.max_value = enemy.max_hp
		enemy_bar.value = max(0.0, enemy.hp)


func _msg_lugar() -> void:
	msg_label.custom_minimum_size.y = 58
	msg_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# aviso comprido ou de duas linhas: letra menor, e quebra em vez de atravessar a tela
	var longa: bool = msg_label.text.length() > 38 or msg_label.text.contains("\n")
	msg_label.add_theme_font_size_override("font_size", 23 if longa else 29)
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if msg_label.text.length() > 64 else TextServer.AUTOWRAP_OFF
	msg_label.custom_minimum_size.x = 960.0 if msg_label.text.length() > 64 else 0.0
	msg_label.reset_size()
	msg_label.position = Vector2((get_viewport().get_visible_rect().size.x - msg_label.size.x) * 0.5, 118)


func _msg(text: String, seconds: float) -> void:
	msg_label.text = text
	msg_label.visible = text != ""
	_msg_lugar()
	msg_timer = seconds


func _remove_enemy() -> void:
	if is_instance_valid(enemy) and enemy.get("remoto") == true:
		enemy = null      # o corpo é do amigo: só larga
		online.larga()
		return
	if is_instance_valid(enemy):
		enemy.queue_free()
	enemy = null


# cada momento tem a sua música; a troca espera um pouco para não ficar pulando
var safe_now := {}
var song := "estrada"
var song_t := 0.0

func _song() -> String:
	if espaco.on:
		return "voo"
	var n := "estrada"
	if is_instance_valid(enemy) and not enemy.dead:
		n = "chefe" if not enemy.boss.is_empty() else "combate"
	elif player.flying and player.turbo > 0.4:
		n = "voo"
	elif not safe_now.is_empty() and safe_now["kind"] == "vila" and not player.flying:
		n = "vila"
	if n == song:
		song_t = 0.0
	else:
		song_t += get_process_delta_time()
		if song_t > (0.0 if n in ["combate", "chefe"] else 5.0):
			song = n
	return song


# quem fala mexe a boca; a câmera mostra o rosto de quem está com a palavra
var speaker = null
var face_t := 0.0

func _speaker():
	if not talk.visible:
		return null
	if talk.who_now == "@":
		return player
	if is_instance_valid(enemy) and not enemy.boss.is_empty() and str(enemy.boss["name"]) == talk.who_now:
		return enemy
	if talk.who_now != "" and use_now.has("npc") and is_instance_valid(use_now["npc"]) and use_now["npc"].who == talk.who_now:
		return use_now["npc"]
	return null


func _ko_camera(delta: float) -> bool:
	if ko_t <= 0.0 or not is_instance_valid(ko_e) or talking:
		ko_t = 0.0
		return false
	ko_t -= delta / maxf(Engine.time_scale, 0.05)
	var a: Vector3 = player.global_position + Vector3(0, 1.15, 0)
	var b: Vector3 = ko_e.global_position + Vector3(0, 1.0, 0)
	var line := b - a
	line.y = 0.0
	line = line.normalized() if line.length() > 0.1 else -player.global_transform.basis.z
	var side := line.cross(Vector3.UP)
	var k := 1.0 - ko_t / 1.5
	var span: float = clampf(a.distance_to(b), 2.5, 9.0)
	var at: Vector3 = a.lerp(b, 0.35 + 0.3 * k) + side * (span * 0.55 + 2.0) - line * 0.6 + Vector3(0, -0.55 + 0.4 * k, 0)
	at.y = maxf(at.y, world.ground(at.x, at.z) + 0.3)
	camera.global_position = at
	camera.look_at(a.lerp(b, 0.5), Vector3.UP)
	camera.rotate_object_local(Vector3.BACK, 0.09)
	camera.fov = 50.0
	camera.h_offset = randf_range(-1, 1) * fx.shake_amount * 0.3
	camera.v_offset = 0.0
	return true


func _mouths() -> void:
	var s = _speaker()
	if s != speaker:
		if speaker != null and is_instance_valid(speaker):
			speaker.lip = Vector2(-1, 0)
			if speaker == player and player.feel == "talk":
				player.feel = ""
		speaker = s
	if s != null:
		s.lip = talk.lip()
		if s == player:
			player.feel = "talk" if s.lip.x >= 0.0 else ""


# plano de rosto durante a conversa: por cima do ombro de quem escuta
# ---------- objetos da conversa ----------
# "%eu:panela" põe na mão do herói, "%ele:panela" na de quem fala, "%eu:" tira;
# "%eu:etiqueta:le" segura virado para si; "%cena:pedra:1.5:-1" põe no chão; "%foco" dá close na próxima fala
const Objetos = preload("res://scripts/objetos.gd")
var focus: Node3D = null
var last_prop: Node3D = null
var props: Array = []

func _partner(who: String):
	if is_instance_valid(enemy) and not enemy.boss.is_empty() and str(enemy.boss["name"]) == who:
		return enemy
	if use_now.has("npc") and is_instance_valid(use_now["npc"]) and use_now["npc"].who == who:
		return use_now["npc"]
	return null


func prop(cmd: String, who: String) -> void:
	var c := cmd.split(":")
	if c[0] == "foco":
		focus = last_prop
		if c.size() > 1:
			for q in props:
				if is_instance_valid(q) and q.has_meta("id") and q.get_meta("id") == c[1]:
					focus = q
		return
	var one = player if c[0] == "eu" else _partner(who)
	if one == null:
		return
	if c[0] == "cena":
		var n: Node3D = Objetos.make(c[1])
		add_child(n)
		var fw: Vector3 = player.global_position - one.global_position
		fw.y = 0.0
		fw = fw.normalized() if fw.length() > 0.2 else Vector3(0, 0, 1)
		var p: Vector3 = one.global_position + fw.cross(Vector3.UP) * float(c[2]) + fw * float(c[3])
		p.y = world.ground(p.x, p.z)
		n.global_position = p
		var to: Vector3 = player.global_position - p
		n.rotation.y = atan2(to.x, to.z)
		props.append(n)
		last_prop = n
		return
	if c[1] == "":
		one.let_go()
		return
	var o: Node3D = Objetos.make(c[1])
	one.give(o, c.size() > 2 and c[2] == "le")
	props.append(one)
	last_prop = o


# quem fala atua, quem ouve reage; sem marcação, o gesto sai da própria frase
var act_i := 0

func _shouted(t: String) -> bool:
	return t.length() > 4 and t == t.to_upper() and t != t.to_lower() and t.contains("!")


func _loops(a) -> bool:
	return a.acting != "" and a.anim.has_animation(a.acting) and a.anim.get_animation(a.acting).loop_mode != Animation.LOOP_NONE


func perform(who: String, l: String, tag: String) -> void:
	if watching:
		# a mesma pessoa não aparece duas vezes na cena
		var me = _partner(who)
		for c in places.get_children():
			if c != me and c.get("who") == who and who != "":
				c.visible = false
	if corte.kind != "":
		return
	var hero := l.begins_with("@")
	var other = _partner(who)
	if other == null:
		return
	var a = player if hero else other
	var b = other if hero else player
	for x in [player, other]:
		if not props.has(x):
			props.append(x)
		x.talking_now = true
	var mine := tag.get_slice("|", 0) if tag != "" else ""
	var his := tag.get_slice("|", 1) if tag.contains("|") else ""
	act_i += 1
	var t := l.trim_prefix("@")
	if mine == "" and not _loops(a):
		if _shouted(t):
			mine = "grita"
		elif t.contains("?!") or t.contains("!?"):
			mine = "susto"
		elif t.begins_with("..."):
			mine = "" if t.length() < 5 else ["pensa", "coca"][act_i % 2]
		elif t.ends_with("?"):
			mine = ["ombros", "inclina", "explica"][act_i % 3] if t.length() > 14 else ""
		elif t.ends_with("!"):
			mine = ["abre", "aponta"][act_i % 2]
		elif t.length() > 24:
			mine = ["explica", "", "aponta"][act_i % 3]
	for m in mine.split("+", false):
		a.act(m)
	if his == "":
		his = "recua" if _shouted(t) else ("sim" if act_i % 3 == 0 and not t.ends_with("?") else "")
		if his == "" and b.acting == "" and not is_instance_valid(b.carry) and act_i % 4 == 1:
			his = ["cintura", "braços", "olha"][(act_i / 4) % 3]
	if his == "" or his in ["recua", "sim"] and not tag.contains("|") and _loops(b):
		return
	# reação de gente tem atraso
	await get_tree().create_timer(0.3 if his in ["susto", "recua"] else randf_range(0.5, 0.9)).timeout
	if is_instance_valid(b) and talking and b.talking_now:
		for m in his.split("+", false):
			b.act(m)


func clear_props() -> void:
	focus = null
	last_prop = null
	for p in props:
		if not is_instance_valid(p):
			continue
		if p.has_method("end_act"):
			p.end_act()
			p.talking_now = false
		else:
			p.queue_free()
	props.clear()


func _talk_camera(delta: float) -> bool:
	if talking and is_instance_valid(focus) and talk.visible and corte.kind == "":
		# close no objeto: enche a parte de cima da tela, acima da caixa de texto
		var c: Vector3 = focus.global_transform * (focus.get_meta("ver", Vector3.ZERO) as Vector3)
		var nd: Vector3 = (focus.global_transform.basis.orthonormalized() * (focus.get_meta("dir", Vector3(0, 0.12, 1)) as Vector3)).normalized()
		var zd: float = focus.get_meta("zoom")
		face_t += delta
		zd *= 1.0 - minf(face_t, 4.0) * 0.02
		var wide := 44.0
		for q in props:
			if is_instance_valid(q) and q.has_method("let_go") and q.carry == focus and q.carry_read:
				# lendo: a câmera entra entre o rosto e o papel
				zd *= 0.62
				wide = 66.0
		camera.global_position = c + nd * zd
		camera.look_at(c - Vector3(0, zd * 0.13, 0), Vector3.UP if absf(nd.y) < 0.9 else -focus.global_transform.basis.z)
		camera.fov = wide
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return true
	var s = speaker if speaker != null and is_instance_valid(speaker) else null
	if not talking or s == null:
		face_t = 0.0
		return false
	var other = player
	if s == player:
		if is_instance_valid(enemy):
			other = enemy
		elif use_now.has("npc") and is_instance_valid(use_now["npc"]):
			other = use_now["npc"]
	if s == player and player.acting == "p/deita":
		# de cima, como quem derrubou vê
		face_t += delta
		var hd: Vector3 = player.bone_at("Head") + Vector3(0, 0.06, 0)
		var bd: Vector3 = player.bone_at("pelvis") - hd
		bd.y = 0.0
		bd = bd.normalized()
		camera.global_position = hd + bd * 1.05 + Vector3(0, 1.35 - minf(face_t, 3.0) * 0.05, 0) + bd.cross(Vector3.UP) * 0.35
		camera.look_at(hd + bd * 0.22, Vector3.UP)
		camera.fov = 48.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return true
	var h: float = 1.6 * s.model.scale.y
	var head_p: Vector3 = s.global_position + Vector3(0, h, 0)
	var dir: Vector3 = other.global_position - s.global_position
	dir.y = 0.0
	dir = dir.normalized() if other != s and dir.length() > 0.3 else -s.global_transform.basis.z
	var side := dir.cross(Vector3.UP) * (1.0 if s == player else -1.0)
	face_t += delta
	if is_instance_valid(baby):
		var b: Vector3 = baby.global_transform * Vector3(0, 0.17, 0)
		var fw: Vector3 = -enemy.global_transform.basis.z
		if s == player and talk.full.contains("bebê"):
			# a cara do bebê ocupa a tela
			camera.global_position = b + fw * (0.95 - minf(face_t, 3.0) * 0.06) + Vector3(0, 0.12, 0)
			camera.look_at(b - Vector3(0, 0.13, 0), Vector3.UP)
			camera.fov = 38.0
			return true
		if s == enemy:
			camera.global_position = enemy.global_position + fw * 2.35 + enemy.global_transform.basis.x * 0.35 + Vector3(0, 1.45 * enemy.model.scale.y, 0)
			camera.look_at(enemy.global_position + Vector3(0, 1.22 * enemy.model.scale.y, 0), Vector3.UP)
			camera.fov = 44.0
			return true
	# com alguma coisa na mão, abre o quadro para ela aparecer
	var has: bool = is_instance_valid(s.carry)
	var at: Vector3 = head_p + dir * ((1.85 if has else 1.3) - minf(face_t, 9.0) * 0.015) + side * (0.95 if has else 0.5) + Vector3(0, 0.03, 0)
	at.y = maxf(at.y, world.ground(at.x, at.z) + 0.3)
	camera.global_position = at
	# o rosto fica acima da caixa de texto
	camera.look_at(head_p + Vector3(0, -0.30 if has else -0.16, 0), Vector3.UP)
	camera.fov = 42.0
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	return true


# ---------- mundo vivo ----------
func _world_logic(delta: float) -> void:
	livre.passo(delta)
	rumo.tick(delta)
	if player_dead or map_open or talking:
		return
	save_t += delta
	if save_t > 30.0:
		save_t = 0.0
		progress.save()
	if masmorra != null:
		if masmorra.on:
			masmorra.tick(delta)
		return
	use_now = places.near(player.global_position) if player.altitude() < 4.0 and not is_instance_valid(enemy) else {}
	if in_room and not treino.on and not is_instance_valid(enemy):
		use_now = {"kind": "camara", "id": "", "label": "Treinar"}
	elif treino.on:
		use_now = {"kind": "parar", "id": "", "label": "Parar"}
	if use_now.get("kind", "") == "bau" and progress.cleared.has(use_now["id"]):
		use_now = {}
	elif use_now.get("kind", "") == "arena" and (not progress.cleared.has(use_now["id"]) or not fight.is_empty()):
		use_now = {}
	if use_now.get("kind", "") == "mentor" and not use_now["npc"].visible:
		use_now = {}
	var sg: Dictionary = saga.use() if not is_instance_valid(enemy) else {}
	if not sg.is_empty():
		use_now = sg
	if not is_instance_valid(enemy) and player.grounded:
		var cz: Dictionary = casos.usa()
		if cz.is_empty():
			cz = irmaos.usa()
		if not cz.is_empty():
			use_now = cz
	if not is_instance_valid(enemy) and player.grounded and not espadas.usa().is_empty():
		use_now = espadas.usa()
	if use_now.is_empty() and ceu.near() and not is_instance_valid(enemy):
		use_now = {"kind": "dragao", "id": "", "label": "Subir"}
	if online.pedido != "" and not is_instance_valid(enemy):
		use_now = {"kind": "duelo", "id": "", "label": "Aceitar X1"}
	if livre.on:
		use_now = {"kind": "livre", "id": "", "label": "Treino"}
	_segue_rastro()
	if campainha_no_bolso() and not is_instance_valid(enemy) and fight.is_empty():
		if not progress.n.has("bolso"):
			progress.n["bolso"] = 1
			_msg("A campainha vai no bolso. A cada passo, ela toca um pouco.", 4.5)
		# o menino está na cerca da entrada: a cena é lá, sem precisar procurar ninguém
		if player.grounded and not player.flying and world.to_abs(player.global_position).distance_to(world.spawn) < 54.0:
			_chegada()
			return
	buttons["use"].visible = not use_now.is_empty()
	if not use_now.is_empty():
		buttons["use"].set_caption(str(use_now["label"]))
	buttons["heal"].set_caption("x%d" % progress.flasks)
	buttons["heal"].set_ready(1.0 if progress.flasks > 0 else 0.0)
	if tromba.fase == "ronda":
		return
	if is_instance_valid(enemy):
		if not enemy.dead and enemy.global_position.distance_to(player.global_position) > 130.0:
			_remove_enemy()
			fight = {}
			calm = 0.0
		return
	if tromba.on():
		return
	if not fight.is_empty():
		fight_wait -= delta
		if fight_wait <= 0.0:
			if fight["kind"] == "torre":
				aventura.next_round()
			elif fight["left"] > 0:
				fight["left"] -= 1
				_spawn_enemy()
			else:
				_fight_won()
		return
	if aventura.meet():
		return
	var pl: Dictionary = places.inside(player.global_position, 34.0)
	if not pl.is_empty() and not progress.cleared.has(pl["id"]):
		if pl["kind"] == "acampamento":
			fight = {"id": pl["id"], "kind": "acampamento", "left": 3 + mini(world.planet, 2), "at": pl["pos"]}
			fight_wait = 0.6
			_msg("COBRADORES!", 2.0)
			return
		if pl["kind"] == "arena" and player.altitude() < 12.0 and places.inside(player.global_position, 21.0) == pl:
			if _boca(pl):
				return
			_start_arena(pl)
			return
	# emboscadas são raras e nunca perto de vilas ou santuários
	var safe: Dictionary = places.inside(player.global_position, 90.0)
	safe_now = safe
	var quiet: bool = safe.is_empty() or not safe["kind"] in ["vila", "santuario"]
	# quem parou para olhar, sentar ou resolver um caso não é interrompido; e no mesmo lugar eles vão desistindo
	var aqui: Vector2 = world.to_abs(player.global_position)
	var ocupado: bool = painel.visible or player.gesto != "" or player.velocity.length() < 1.0 or goal_abs().x != INF and goal_abs().distance_to(aqui) < 60.0 or not places.inside(player.global_position, 60.0).is_empty()
	calm = 0.0 if not quiet or player.velocity.length() >= 16.0 or player.altitude() >= 25.0 or in_room else calm if ocupado else calm + delta
	if emb_em.x == INF or emb_em.distance_to(aqui) > 900.0:
		emb_lim = 75.0
	if calm > emb_lim:
		# nem todo lugar serve (água, barranco, vila): se não deu, tenta de novo daqui a pouco
		if not tromba.chama():
			calm = emb_lim - 6.0
			return
		calm = 0.0
		emb_lim = minf(emb_lim * 1.7, 420.0)
		emb_em = aqui


func _spawn_enemy(boss := {}, calado := false) -> void:
	enemy = elenco.pega_cobrador() if boss.is_empty() else null
	var pronto_e: bool = enemy != null
	lab.nota("inimigo pronto" if pronto_e else "inimigo criado na hora")
	if enemy == null:
		enemy = CharacterBody3D.new()
		enemy.set_script(load("res://scripts/enemy.gd"))
	var lvl: float = world.planet
	enemy.boss = boss
	enemy.max_hp = 165.0 * (1.0 + 0.38 * lvl)
	enemy.dmg = 8.0 * (1.0 + 0.24 * lvl)
	enemy.max_hp *= 1.0 + 0.045 * (progress.level - 1)
	enemy.dmg *= 1.0 + 0.022 * (progress.level - 1)
	if boss.is_empty():
		enemy.max_hp *= 1.62       # capanga cai rápido, mas tem que dar tempo de ele mostrar o golpe dele
	else:
		enemy.max_hp *= float(boss.get("hp", 3.4)) * 0.74
		enemy.dmg *= 1.25
	if pronto_e:
		enemy.max_hp *= float(enemy.sty.get("vida", 1.0))
		enemy.hp = enemy.max_hp
	else:
		enemy.hp = enemy.max_hp
		add_child(enemy)
		elenco.segura(enemy)
	var a := randf() * TAU
	if not boss.is_empty():
		a = atan2(-player.global_position.z + float(fight["at"].y - world.oz), -player.global_position.x + float(fight["at"].x - world.ox))
	var x: float = player.global_position.x + cos(a) * 12.0
	var z: float = player.global_position.z + sin(a) * 12.0
	enemy.global_position = Vector3(x, maxf(world.ground(x, z), player.global_position.y if player.flying else -9.0), z)
	enemy.face(player.global_position - enemy.global_position)
	if calado:
		return            # este chega andando (tromba.gd)
	fx.ink(enemy.global_position, Color(0.7, 0.3, 1.0))
	fx.sound("teleport", 0.7)
	bark_at = 0
	if boss.is_empty() and not testing and randf() < 0.4 and fight.get("kind", "") != "torre":
		bark([Story.MOB_HELLO[randi() % Story.MOB_HELLO.size()]])


func campainha_no_bolso() -> bool:
	return progress.chapter == 0 and progress.step == 4 and world.planet == 0 and progress.ended == "" and masmorra == null and not talking and not espera_cap()


func _chegada() -> void:
	talking = true
	_free_touch()
	await cenas(["volta", "mesa"])
	_next_step()


# passo 1: os sulcos da carroça, da vila até o acampamento
func _segue_rastro() -> void:
	var quer: bool = progress.chapter == 0 and progress.step == 1 and world.planet == 0 and progress.ended == "" and not espera_cap()
	if not quer:
		if rastro != null:
			rastro.queue_free()
			rastro = null
		return
	if rastro == null:
		var ac: Dictionary = world.nearest("acampamento", world.spawn, progress.cleared)
		if ac.is_empty():
			return
		rastro = load("res://scripts/rastro.gd").new()
		add_child(rastro)
		rastro.comeca(self, world.spawn + Vector2(8, -6), ac["pos"])
		goal_key = ""
	rastro.tick()
	var u: Dictionary = rastro.uso()
	if not u.is_empty() and not is_instance_valid(enemy):
		use_now = u


# a entrada da masmorra: um buraco de pedra no chão da arena velha, com a escada descendo
var boca: Node3D = null
func _boca(pl: Dictionary) -> bool:
	if espera_cap() or progress.chapter != 0 or world.planet != 0 or progress.step != 3 or goal.get("id", "") != pl["id"]:
		return false
	var at := Vector3(pl["pos"].x - world.ox, 0, pl["pos"].y - world.oz)
	at.y = world.ground(at.x, at.z)
	if not is_instance_valid(boca):
		boca = Node3D.new()
		add_child(boca)
		load("res://scripts/palcos.gd").new()._faz("boca", boca)
	boca.global_position = at
	if player.global_position.distance_to(at) < 5.5:
		use_now = {"kind": "descer", "id": "", "label": "Descer"}
		buttons["use"].visible = true
		buttons["use"].set_caption("Descer")
	return true


func _desce() -> void:
	talking = true
	_free_touch()
	var at: Vector2 = world.to_abs(player.global_position)
	if is_instance_valid(boca):
		at = world.to_abs(boca.global_position)
	await veil(Color.BLACK, 0.5)
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	# os passos na escada só param quando o chão de baixo está pronto
	var desce := [true]
	var degrau := func() -> void:
		var i := 0
		while desce[0]:
			fx.sound("passo_chao", maxf(0.70, 0.94 - 0.03 * i), maxf(-6.0, 2.0 - i))
			i += 1
			await get_tree().create_timer(0.44).timeout
	degrau.call()
	if is_instance_valid(boca):
		boca.queue_free()
		boca = null
	player.flying = false
	masmorra = load("res://scripts/masmorra.gd").new()
	add_child(masmorra)
	await masmorra.entra(self, at)
	await get_tree().create_timer(0.9).timeout
	desce[0] = false
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	talking = false
	lift(0.9)
	_msg("Faz frio aqui embaixo.", 2.5)


# um piscar de tela preta: alguém sai sem que se veja sumir
func _curtain_corta() -> void:
	_curtain()
	curtain.color = Color.BLACK
	curtain.visible = true
	curtain.modulate.a = 1.0
	lift(0.7)


func _start_arena(pl: Dictionary) -> void:
	var ch: Dictionary = Story.CH[world.planet]
	var main_boss: bool = not espera_cap() and progress.chapter == world.planet and progress.step == 3 and goal.get("id", "") == pl["id"]
	fight = {"id": pl["id"], "kind": "arena", "left": 0, "at": pl["pos"], "story": main_boss}
	fight_wait = 99.0
	hatred = false
	player.flying = false
	if main_boss:
		var power: float = 3.6 + 0.5 * world.planet
		if world.planet == 4:
			# quem foi poupado chega antes e enfraquece Vorath
			power *= 1.0 - 0.09 * progress.spared.size()
		_spawn_enemy({"name": ch["boss"], "look": ch["look"], "hp": power, "style": ["muralha", "trovao", "piao", "fera", "mestre"][world.planet]})
		await cenas(["masmorra"])
		if pounce and is_instance_valid(enemy):
			pounce = false
			locked = true
			player.face(enemy.global_position - player.global_position)
			player.on_button("atk")
		fx.voice("voz_impeto", 0.72)
		fx.shake(0.7)
	else:
		var names := ["Campeão de Pedra", "Zé Relâmpago", "Tio Marreta", "Dona Ventania", "Punho de Fubá"]
		var d: Dictionary = Look.random()
		d["build"] = 3
		d["eyes"] = 2
		_spawn_enemy({"name": names[pl["seed"] % names.size()], "look": d, "hp": 2.4, "beat": 25.0, "style": ["muralha", "trovao", "muralha", "atirador", "fera"][pl["seed"] % names.size()]})
		_msg("DESAFIO DA ARENA", 2.0)


# a Sahra não para quieta: some no meio da frase, levanta poeira e volta (uma vez, com um bebê)
var baby: Node3D = null

func dash_gag(k: String) -> void:
	if not is_instance_valid(enemy):
		return
	var p: Vector3 = enemy.global_position
	fx.dust(p, 12, 2.2)
	fx.sound("sonic", 1.5, -8.0)
	if is_instance_valid(baby):
		enemy.let_go()
		baby = null
	if k == "#some":
		var away: Vector3 = -enemy.global_transform.basis.x
		for i in 5:
			fx.dust(p + away * (1.5 + i * 2.2), 3, 0.8)
		enemy.show_body(false)
		return
	enemy.show_body(true)
	enemy.play("p/calm", 1.0, true, 0.0)
	if k == "#bebe":
		# no colo, com os dois braços por baixo
		var o := Node3D.new()
		baby = _baby()
		o.add_child(baby)
		baby.position = Vector3(-0.05, 0.0, 0.0)
		baby.rotation = Vector3(0.12, PI, 1.05)
		o.set_meta("id", "bebe")
		o.set_meta("at", Vector3(0.0, 1.20, 0.25))
		o.set_meta("grip", "colo")
		o.set_meta("r", Vector3(-0.10, -0.10, 0.03))
		o.set_meta("l", Vector3(0.13, -0.06, 0.05))
		enemy.give(o)


# bebê enrolado na manta, de olhão aberto
func _baby() -> Node3D:
	var n := Node3D.new()
	var put := func(r: Vector3, at: Vector3, c: Color) -> void:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 18
		s.rings = 9
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = m
		mi.scale = r
		mi.position = at
		n.add_child(mi)
	put.call(Vector3(0.115, 0.20, 0.105), Vector3.ZERO, Color(0.98, 0.86, 0.45))
	put.call(Vector3(0.108, 0.108, 0.10), Vector3(0, 0.20, 0.0), Color(0.98, 0.86, 0.45))
	put.call(Vector3(0.086, 0.088, 0.086), Vector3(0, 0.198, -0.030), Color(0.96, 0.74, 0.58))
	for x in [-1.0, 1.0]:
		put.call(Vector3(0.017, 0.023, 0.010), Vector3(0.032 * x, 0.205, -0.108), Color(0.06, 0.05, 0.08))
		put.call(Vector3(0.006, 0.007, 0.004), Vector3(0.032 * x - 0.005, 0.214, -0.118), Color(1, 1, 1))
		put.call(Vector3(0.016, 0.010, 0.006), Vector3(0.050 * x, 0.176, -0.098), Color(0.95, 0.50, 0.46))
	put.call(Vector3(0.013, 0.013, 0.012), Vector3(0, 0.168, -0.112), Color(0.45, 0.75, 1.0))
	put.call(Vector3(0.012, 0.030, 0.012), Vector3(0.01, 0.295, -0.05), Color(0.35, 0.20, 0.12))
	return n


# conversa no meio da luta. Ninguém para de brigar para falar
func bark(lines: Array) -> void:
	if barks.is_empty() and bark_t <= 0.0:
		barks = lines.duplicate()


func _barks(delta: float) -> void:
	bark_rest = maxf(0.0, bark_rest - delta)
	var foe = enemy if is_instance_valid(enemy) and not enemy.dead else null
	if talking or not started or player.dead:
		barks.clear()
		bark_t = 0.0
	elif foe != null and not foe.boss.is_empty() and fight.get("story", false):
		var list: Array = Story.FIGHT[world.planet]
		if bark_at < list.size() and foe.song_t >= float(list[bark_at][0]) and barks.is_empty() and bark_t <= 0.0 and not clash:
			barks = (list[bark_at][1] as Array).duplicate()
			bark_at += 1
			bark_rest = 5.0
	if bark_t > 0.0:
		bark_t -= delta
		bark_l.visible_ratio = clampf((bark_len - bark_t) * 34.0 / maxf(bark_l.text.length(), 1.0), 0.0, 1.0)
		# a boca acompanha as letras
		if bark_who != null and is_instance_valid(bark_who):
			var c: String = bark_l.text[clampi(int((bark_len - bark_t) * 14.0), 0, maxi(bark_l.text.length() - 1, 0))].to_lower() if bark_l.text != "" else " "
			bark_who.lip = Vector2(0.85, 0.5) if c in "aáàãâ" else (Vector2(0.55, 0.05) if c in "oóôõuú" else (Vector2(0.4, 0.95) if c in "eéêií" else Vector2(0.05, 0.5)))
		if bark_t > 0.0:
			return
		if bark_who != null and is_instance_valid(bark_who):
			bark_who.lip = Vector2(-1, 0)
		bark_who = null
	if barks.is_empty():
		bark_l.text = ""
		bark_l.visible = false
		return
	var l: String = barks.pop_front()
	var hero := l.begins_with("@")
	bark_who = player if hero else foe
	l = l.trim_prefix("@")
	if l.begins_with("["):
		l = l.substr(l.find("]") + 1)
		bark_who = rider if is_instance_valid(rider) else null
	bark_l.set_line(l)
	bark_l.visible_ratio = 0.0
	bark_l.visible = true
	bark_l.add_theme_color_override("font_color", Color(0.65, 0.92, 1.0) if hero else Color(1.0, 0.86, 0.45))
	bark_len = 0.75 + l.length() / 19.0
	bark_t = bark_len


# o chefe acertou em cheio: às vezes ele comenta
func boss_landed() -> void:
	if fight.get("story", false) and bark_rest <= 0.0 and barks.is_empty() and randf() < 0.55:
		var l: Array = Story.FIGHT_HIT[world.planet]
		bark_rest = 9.0
		bark([l[randi() % l.size()]])


# formas despertadas: a primeira no fim do capítulo 4, a segunda no meio da luta com o Vorath
var hatred := false
var hatred_seen := false     # se perder e voltar, a cena não repete

func forms() -> int:
	if progress.ended != "" or hatred:
		return 2
	return 1 if progress.chapter >= 4 else 0


# a Nox cai. Ele não diz nada
func _odio(e) -> void:
	hatred = true
	barks.clear()
	var at: float = e.song_t
	if not hatred_seen:
		hatred_seen = true
		await _say(e.boss["name"], Story.ODIO)
	if not is_instance_valid(e) or e.dead:
		return
	e.song_t = at
	player.hp = maxf(player.hp, player.max_hp * 0.7)
	player.ki = player.max_ki
	player.transform_to(self, 2, true)
	var d: Vector3 = e.global_position - player.global_position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	player.global_position = e.global_position - d * 1.6
	player.face(d)
	locked = true
	fx.smash_ground(player.global_position, 3.4)
	fx.explosion(e.global_position + Vector3(0, 1.1, 0), player.aura_color, 1.0)
	e.open_up()


func boss_phase(e) -> void:
	if e.boss.has("fraco"):
		return
	if e.phase == 2 and world.planet == 4 and fight.get("story", false):
		_odio.call_deferred(e)
		return
	_msg(("%s ficou sério!" if e.phase == 2 else "%s dá tudo no refrão final!") % str(e.boss["name"]).get_slice(",", 0), 2.0)
	fx.voice("voz_impeto", 0.7, 2.0)
	fx.explosion(e.global_position + Vector3(0, 1.2, 0), Color(0.75, 0.25, 1.0), 1.6)


func _fight_won() -> void:
	hatred = false
	var f := fight
	fight = {}
	if f["id"] != "":
		progress.cleared[f["id"]] = true
	match f["kind"]:
		"acampamento":
			_gain(70 + 30 * world.planet)
			_msg("Acampamento livre!", 2.5)
			fx.sound("quest")
			if progress.job.get("tipo", "") == "bando" and progress.job.get("id", "") == f["id"]:
				_job_done()
			if progress.step == 1 and progress.chapter == world.planet and (goal.get("id", "") == f["id"] or progress.chapter == 0):
				await cenas(["reencontro"])
				_next_step()
		"arena":
			_gain(160 + 60 * world.planet)
			if f.get("story", false):
				await _boss_choice()
			else:
				_msg("Arena vencida!", 2.5)
				fx.sound("quest")
		"saga":
			await saga.won()
		"caso":
			casos.venceu()
		"irmao":
			await irmaos.venceu()
		"procurado":
			await aventura.caught(f["who"])
	progress.save()
	if f["kind"] in ["arena", "procurado", "acampamento"] and not talking and is_instance_valid(player) and not is_instance_valid(enemy):
		player.cheer()


func _grav_scene() -> void:
	await _say("Tavo", Story.GRAV)
	_next_step()


func _boss_choice() -> void:
	await cenas(["lista"])
	_next_step()


# depois da luta, ainda na arena: quem perdeu, ou outra pessoa, tem algo a dizer
func _after(ch: Dictionary) -> void:
	var who: String = ch["depois_by"]
	var look: Dictionary = corte._nox_look() if who == "???" else ch["look"]
	var f: Vector3 = player.global_position - player.global_transform.basis.z * 2.6
	var g: Node3D = saga.make({"who": who, "look": look, "ch": world.planet}, world.to_abs(f))
	if who == "???":
		g.give(Objetos.make("visor"))
	use_now = {"kind": "saga", "id": "", "npc": g, "label": ""}
	talking = true
	for i in 12:
		await get_tree().process_frame
	await talk.say(who, ch["depois"])
	use_now = {}
	if is_instance_valid(g):
		fx.dust(g.global_position, 8, 1.4)
		g.queue_free()


# um soco que ninguém vê chegar
func punch_gag() -> void:
	fx.sound("whoosh", 1.4, 0.0)
	fx.sound("heavy", 0.7, 2.0)
	fx.shake(0.8)
	ajustes.buzz(90)
	veil(Color.WHITE, 0.06)
	player.act("caido")
	await get_tree().create_timer(0.35).timeout
	lift(0.7)


# ---------- A NOVA HISTÓRIA ----------
# capítulos já prontos no jogo; daí para a frente a história espera a próxima atualização
const PRONTO := 1
const CAPS := ["res://scripts/capitulo1.gd"]


func espera_cap() -> bool:
	return progress.ended == "" and progress.chapter >= PRONTO


# passa as cenas filmadas do capítulo, uma atrás da outra
func cenas(nomes: Array, cap := -1) -> void:
	talking = true
	var C = load(CAPS[progress.chapter if cap < 0 else cap])
	for i in nomes.size():
		var r: Dictionary = C.call(nomes[i], self, player.look)
		var at: Vector3 = player.global_position
		if r.get("pisa", false):
			if r.has("afasta"):
				# longe das barracas: a cena precisa de campo aberto
				var melhor := 1e9
				var ido := at
				for k in 12:
					var q := at + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * float(r["afasta"])
					q = _plano(q)
					var ruim := 0.0
					for x in [-3.0, 1.0, 3.0, 5.0, 7.0]:
						for z in [-3.0, 0.0, 3.0]:
							ruim = maxf(ruim, absf(world.ground(q.x + x, q.z + z) - q.y))
					if q.y < 1.5:
						ruim += 50.0
					if ruim < melhor:
						melhor = ruim
						ido = q
				at = ido
			else:
				at = _plano(at)
		await filme(r, at, 0.0, "", i + 1 < nomes.size())
		talking = true
	talking = false


# o pedaço mais plano aqui por perto, para a cena não ficar torta no morro
func _plano(at: Vector3) -> Vector3:
	var best := at
	var menor := 1e9
	for i in 45:
		var a := i * 2.4
		var p := at + Vector3(cos(a), 0, sin(a)) * (1.3 * sqrt(float(i)) * 2.2)
		var h: float = world.ground(p.x, p.z)
		var pior := absf(h - at.y) * 0.05 + i * 0.012
		for q in [Vector3(-3, 0, 0), Vector3(3, 0, 0), Vector3(-1.5, 0, 0), Vector3(1.5, 0, 0), Vector3(0, 0, 2.5), Vector3(0, 0, -2.5), Vector3(-6, 0, 0)]:
			pior = maxf(pior, absf(world.ground(p.x + q.x, p.z + q.z) - h))
		if h < 1.5:
			pior += 50.0
		if pior < menor:
			menor = pior
			best = p
	best.y = world.ground(best.x, best.z)
	return best


const PORTA_EM := Vector3(150, 0, -75)      # longe da vila, em campo aberto


# roda uma cena filmada: escurece, some com quem está em volta, volta ao jogo no fim
func filme(roteiro: Dictionary, at: Vector3, yaw: float, who := "", preto := false) -> void:
	talking = true
	_free_touch()
	_curtain()
	curtain.color = Color.BLACK
	curtain.visible = true
	curtain.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(curtain, "modulate:a", 1.0, 0.5)
	await tw.finished
	var F = load("res://scripts/filme.gd").new()
	F.main = self
	add_child(F)
	F.add_to_group("filme_on")
	at.y = world.ground(at.x, at.z)
	F.limpa = roteiro.get("limpa", 4.0)
	F.quem = who
	F.esvazia(at)
	F.roda(roteiro, at, yaw)
	await get_tree().process_frame
	await get_tree().process_frame
	F.t = 0.0
	curtain.visible = false
	await F.fim
	curtain.visible = true
	curtain.modulate.a = 1.0
	F.volta_gente()
	F.queue_free()
	talking = false
	if not preto:
		lift(0.8)


func _say(who: String, lines: Array) -> void:
	talking = true
	_free_touch()
	await talk.say(who, lines)
	talking = false


func _free_touch() -> void:
	for index in held.keys():
		_release(index)
	_release(joy_touch)
	_release(look_touch)
	joy_vec = Vector2.ZERO


func _next_step() -> void:
	progress.step += 1
	if progress.step > 4:
		if progress.chapter < 4:
			progress.chapter += 1
			progress.step = 0
			progress.flasks = progress.max_flasks()
			_msg("FIM DO CAPÍTULO %d\n%s: em breve" % [progress.chapter, Story.CH[progress.chapter]["title"]] if espera_cap() else "%s\nPróximo planeta: %s" % [Story.CH[progress.chapter]["title"], World.Planets.LIST[progress.chapter]["name"]], 7.0)
		else:
			progress.step = 4
	goal_key = ""
	fx.sound("quest")
	progress.save()


# lugar da missão: o mais próximo do início do planeta que ainda não foi feito
func _goal_update() -> void:
	var key := "%d:%d:%d" % [world.planet, progress.chapter, progress.step]
	if key == goal_key:
		return
	goal_key = key
	goal = saga.goal()
	if not goal.is_empty() or not saga.pending().is_empty():
		return
	if progress.ended != "" or progress.chapter != world.planet or espera_cap():
		return
	match progress.step:
		0:
			goal = {"pos": places.porta_guilda if places.porta_guilda != Vector2.INF else world.spawn + Vector2(-4.5, 4.9), "id": "guilda"}
		2, 4:
			goal = {"pos": world.spawn + Vector2(3.5, -4), "id": "inicio"}
		1:
			goal = world.nearest("acampamento", world.spawn, progress.cleared)
			if rastro != null and rastro.alvo() != Vector2.INF:
				goal = {"pos": rastro.alvo(), "id": "rastro"}
		3:
			goal = world.nearest("arena", world.spawn, progress.cleared)


func goal_abs() -> Vector2:
	if goal.is_empty() and world.planet == 0 and casos != null and progress.hunt == "":
		var ca: Vector2 = casos.alvo()
		if ca.x != INF:
			return ca
	if goal.is_empty() and rumo.alvo().x != INF:
		return rumo.alvo()
	return goal.get("pos", Vector2(INF, INF))


var letra_t := 0.0
func _hud_goal() -> void:
	if letra_t < 0.2 and started and not testing:
		return
	if not started or testing:
		goal_label.text = ""
		return
	_goal_update()
	var t := ""
	var ch: Dictionary = Story.CH[progress.chapter]
	if progress.ended != "":
		t = "Exploração livre"
	elif saga.goal_text() != "":
		t = saga.goal_text()
	elif espera_cap():
		t = "%s: em breve" % ch["title"]
	elif progress.chapter != world.planet:
		t = "Viaje para %s: suba voando até o espaço, ou abra o mapa" % World.Planets.LIST[progress.chapter]["name"]
	else:
		t = Story.STEPS[progress.step]
		if goal.get("id", "") == "rastro":
			t = "Siga os sulcos da carroça"
	if masmorra != null:
		goal_label.text = masmorra.objetivo()
		return
	if not goal.is_empty():
		var d: float = goal["pos"].distance_to(world.to_abs(player.global_position))
		t += "  -  " + ("%d m" % int(d) if d < 1000.0 else "%.1f km" % (d / 1000.0))
	if casos.texto() != "" and (goal.is_empty() or casos.aberto()):
		t += ("\n" if t != "" else "") + casos.texto()
		var dc: float = casos.alvo().distance_to(world.to_abs(player.global_position))
		t += "  -  " + ("%d m" % int(dc) if dc < 1000.0 else "%.1f km" % (dc / 1000.0))
	if rumo.texto() != "":
		var dr: float = rumo.alvo().distance_to(world.to_abs(player.global_position))
		t += ("\n" if t != "" else "") + rumo.texto() + "  -  " + ("%d m" % int(dr) if dr < 1000.0 else "%.1f km" % (dr / 1000.0))
	if not progress.job.is_empty():
		t += "\nPedido: %s" % progress.job["texto"]
	var hu: String = aventura.hunt_text()
	if hu != "":
		t += "\n" + hu
	if not fight.is_empty() and fight.get("kind", "") == "acampamento":
		t += "\nInimigos restantes: %d" % (fight["left"] + (1 if is_instance_valid(enemy) else 0))
	goal_label.text = t


func _gain(n: int) -> void:
	fx.flash(player.global_position + Vector3(0, 1.2, 0), Color(0.5, 0.95, 1.0), 1.4)
	var up: int = progress.add_xp(n)
	if up <= 0 or player.dead:
		return
	# subiu de nível: cura, estouro de ki e os pontos esperando
	player.stats()
	player.hp = player.max_hp
	player.ki = player.max_ki
	player.stamina = player.max_stamina
	fx.sound("vira", 1.25, -2.0)
	fx.ring(player.global_position + Vector3(0, 0.2, 0), player.aura_color, 9.0, 0.8)
	fx.ring(player.global_position + Vector3(0, 1.0, 0), Color.WHITE, 5.0, 0.6)
	player.yell_t = 1.2 if player.grounded and not player.busy() else 0.0
	if player.yell_t > 0.0:
		player.play("p/charge_out", 1.0, true, 0.1)
	ajustes.buzz(120)
	_msg("NÍVEL %d!   +%d pontos (botão da ficha, no alto)" % [progress.level, up * progress.PER_LEVEL], 4.0)
	progress.save()


func _heal() -> void:
	if progress.flasks <= 0 or player.dead or player.hp >= player.max_hp or player.action in ["hurt", "beam"]:
		return
	progress.flasks -= 1
	player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.45)
	_come()


# a vida volta na hora, mas quem olha vê o motivo: tira da bolsa, morde, mastiga, e aí o corpo acende
var bolinho: MeshInstance3D
func _come() -> void:
	player.faz("come")
	if not is_instance_valid(bolinho):
		bolinho = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.036
		sm.height = 0.066
		sm.radial_segments = 12
		sm.rings = 6
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Color(0.97, 0.86, 0.66)
		bolinho.mesh = sm
		bolinho.material_override = mt
		var pr := BoneAttachment3D.new()
		player.skeleton.add_child(pr)
		pr.bone_name = "hand_r"
		pr.set_meta("fixed", true)
		pr.add_child(bolinho)
		bolinho.position = Vector3(0, 0.105, 0.035)
	bolinho.visible = false
	bolinho.scale = Vector3.ONE
	await get_tree().create_timer(0.30, false).timeout
	if player.extra != "come":
		_sentiu()
		return
	bolinho.visible = true
	fx.sound("folhas", 1.6, -12.0)
	await get_tree().create_timer(0.45, false).timeout
	bolinho.scale = Vector3.ONE * 0.6          # metade foi na primeira mordida
	fx.sound("splat", 1.7, -12.0)
	await get_tree().create_timer(0.35, false).timeout
	bolinho.visible = false
	_sentiu()


func _sentiu() -> void:
	if is_instance_valid(bolinho):
		bolinho.visible = false
	fx.sound("rest", 1.3, -4.0)
	fx.ring(player.global_position + Vector3(0, 0.3, 0), Color(0.5, 1.0, 0.6, 0.9), 2.4)
	fx.flash(player.global_position + Vector3(0, 1.1, 0), Color(0.5, 1.0, 0.6), 1.6)
	ajustes.buzz(30)


# o corpo faz a ação e só no contato a coisa responde
var agindo := false
func _agir(u: Dictionary, a: String, contato: float) -> void:
	if not player.grounded or player.flying or player.busy():
		return
	if u.has("node") and is_instance_valid(u["node"]):
		var d: Vector3 = u["node"].global_position - player.global_position
		d.y = 0.0
		if d.length() > 0.25:
			player.face(d)
	player.gesture(a)
	agindo = true
	await get_tree().create_timer(contato, false).timeout
	agindo = false


const RECANTO := {"poco": ["p/bebe", 0.9], "sucata": ["p/espia", 1.0], "moinho": ["p/espia", 1.0], "horta": ["p/pega", 0.8], "catavento": ["p/toca", 0.7], "nave": ["p/toca", 0.7], "pesca": ["p/espia", 0.9], "correntes": ["p/toca", 0.7], "forja": ["p/aquece", 0.6], "fogueira": ["p/aquece", 0.6], "caldeirao": ["p/bebe", 0.9]}


func _use() -> void:
	var u := use_now
	if u.is_empty() or talking or agindo:
		return
	buttons["use"].visible = false
	match u["kind"]:
		"duelo":
			online.aceita()
		"espada":
			await espadas.pega(u)
		"caso":
			await casos.conversa()
		"caso_noite":
			await casos.espera_noite()
		"fogueira":
			await irmaos.senta()
		"roda":
			await irmaos.entra_na_roda()
		"masmorra":
			if masmorra != null:
				await masmorra.usa(u)
		"guilda":
			talking = true
			_free_touch()
			fx.sound("porta_abre", 1.0, -2.0)
			await veil(Color.BLACK, 0.4)
			curtain.mouse_filter = Control.MOUSE_FILTER_STOP
			masmorra = load("res://scripts/guilda.gd").new()
			add_child(masmorra)
			await masmorra.entra(self, Vector2.ZERO)
			fx.sound("porta_fecha", 1.0, -6.0)
			curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
			talking = false
			lift(0.6)
		"rastro":
			await rastro.usa(u)
		"descer":
			await _desce()
		"livre":
			await livre.painel()
		"camara":
			await treino.offer()
		"parar":
			treino.stop(false)
		"saga":
			await saga.talk()
		"dia":
			await dia.use()
		"mentor":
			await _mentor(u["npc"].who)
		"morador":
			var list: Array = Story.TALK_MID
			if progress.honor >= 12 and randf() < 0.6:
				list = Story.TALK_GOOD
			elif progress.honor <= -12 and randf() < 0.7:
				list = Story.TALK_BAD
			await _say(u["npc"].who, [list[randi() % list.size()]])
			if progress.job.get("tipo", "") == "entrega" and progress.job.get("id", "") == u["id"]:
				_job_done()
		"pedido":
			await _job_offer(u)
		"santuario":
			await _shrine()
		"dragao":
			ceu.mount()
		"mural":
			await _agir(u, "p/le", 1.2)
			if progress.chapter == 0 and progress.step == 0 and not espera_cap():
				_msg("Aqui é só a cara dos procurados. Serviço se pega na guilda.", 3.0)
			livro.open_it(0)
		"recanto":
			var ac: Array = RECANTO.get(u["tipo"], ["p/espia", 0.9])
			await _agir(u, ac[0], ac[1])
			_msg(u["txt"], 1.6 + String(u["txt"]).length() * 0.052)
			fx.sound({"poco": "agua", "sucata": "bipe", "moinho": "vento", "horta": "splat", "catavento": "moeda", "nave": "bipe", "pesca": "agua", "correntes": "crack", "forja": "block"}.get(u["tipo"], "folhas"), 1.0, -6.0)
			if not progress.n.has("rc_" + str(u["id"])):
				progress.n["rc_" + str(u["id"])] = 1
				progress.n["recantos"] = int(progress.n.get("recantos", 0)) + 1
				_gain(8 + 3 * world.planet)
			if u["tipo"] in ["fogueira", "horta", "caldeirao"]:
				player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.25)
		"lugar":
			await _agir(u, "p/espia" if u["tipo"] == "contemplar" else "p/calm", 1.4)
			var ch := "lg_" + str(u["id"])
			if u["tipo"] == "rezar":
				fx.sound("sino", 1.7, -12.0)
				player.hp = player.max_hp
				player.ki = player.max_ki
			if not progress.n.has(ch):
				progress.n[ch] = 1
				_gain(50 + 20 * world.planet)
			_msg({"lago": "Cai uma pétala. O anel se abre, encosta em outro, e some.", "alagado": "Tem uma rã em algum lugar. Parou de cantar quando você chegou.", "encosta": "Dá para ouvir a água descendo de um degrau para o outro.", "templo": "Você junta as mãos. O corpo descansa um pouco.", "bambuzal": "Você junta as mãos. Lá em cima, um colmo bate no outro."}.get(u["sitio"], ""), 5.0)
		"arena":
			await aventura.arena(places.inside(player.global_position, 60.0))
		"sino":
			var nd: Node3D = u["node"]
			await _agir(u, "p/sino", 0.5)
			if not is_instance_valid(nd):
				return
			fx.sound("sino", 1.0, 4.0)
			fx.shake(0.7)
			ajustes.buzz(140)
			fx.dust(nd.global_position, 16, 6.0)
			if not progress.n.has("t_" + str(u["id"])):
				progress.n["t_" + str(u["id"])] = 1
				_gain(80 + 30 * world.planet)
			_msg(["Lá longe, alguém gritou: 'JÁ SÃO SEIS?!'", "Um passarinho caiu do galho. Levantou. Fingiu que foi de propósito.", "Dá para sentir no dente."][randi() % 3], 4.0)
		"bau":
			progress.cleared[u["id"]] = true
			await _agir(u, "p/abre", 1.08)
			aventura.add("baus")
			if u.has("node") and is_instance_valid(u["node"]):
				fx.flash(u["node"].global_position + Vector3(0, 0.7, 0), Color(1.0, 0.86, 0.45), 2.6)
				fx.ring(u["node"].global_position + Vector3(0, 0.3, 0), Color(1.0, 0.86, 0.45, 0.9), 3.0)
			_gain(90 + 40 * world.planet)
			_msg("Baú: +%d de experiência" % (90 + 40 * world.planet), 2.5)
			fx.sound("quest")
			if progress.job.get("tipo", "") == "reliquia" and progress.job.get("id", "") == u["id"]:
				_job_done()
			fight = {"id": "", "kind": "emboscada", "left": 1}
			fight_wait = 1.6
			progress.save()


func _mentor(who: String) -> void:
	if await saga.mentor(who):
		return
	if progress.chapter != world.planet or progress.ended != "" or espera_cap():
		await _say(who, [Story.MENTOR[0 if world.planet == 0 else 1]])
		return
	match progress.step:
		0:
			await _say(who, [Story.MENTOR[2]])
		2:
			await cenas(["faixa"])
			_next_step()
		4:
			await cenas(["volta", "mesa"])
			_next_step()
		_:
			await _say(who, [Story.MENTOR[3]])


func _ending(who: String) -> void:
	talking = true
	progress.ended = "porta"
	progress.honor += 25
	fx.sound("sonic", 0.6)
	progress.save()
	await epilogo.run()
	talking = false
	goal_key = ""
	progress.save()
	_to_menu()
	lift(1.5)


func _shrine() -> void:
	_free_touch()
	await _agir(use_now, "p/bebe", 1.9)
	if player.dead or is_instance_valid(enemy):
		return
	talking = true
	player.depois = "p/fonte"
	# fonte de ki: cura, enche os bolinhos, enche tudo
	player.hp = player.max_hp
	player.ki = player.max_ki
	progress.flasks = progress.max_flasks()
	goal_key = ""
	fx.sound("rest")
	fx.ring(player.global_position + Vector3(0, 0.3, 0), Color(0.4, 0.95, 1.0, 0.9), 6.0, 0.9)
	progress.save()
	if false:
		await talk.say("", Story.CH[world.planet]["shrine"])
		_next_step()
	var opt := ["Abrir a ficha (%d ponto%s)" % [progress.points, "" if progress.points == 1 else "s"], "Levantar"] if progress.points > 0 else ["Levantar"]
	var r: int = await talk.ask("Fonte de ki", "Você está novinho em folha. Nível %d, faltam %d de experiência para o próximo." % [progress.level, progress.need() - progress.xp], opt)
	if opt.size() == 2 and r == 0:
		talking = false
		ficha.open_it()
		return
	progress.save()
	talking = false


func _job_offer(u: Dictionary) -> void:
	var who: String = u["npc"].who
	if not progress.job.is_empty():
		if progress.job.get("tipo", "") == "entrega" and progress.job["id"] == u["id"]:
			await _say(who, [Story.JOB_TALK[0]])
			_job_done()
			return
		await _say(who, [Story.JOB_TALK[1]])
		return
	var kinds := ["bando", "reliquia", "entrega", "carona"]
	var k: String = kinds[(int(u["seed"]) + aventura.count("pedidos")) % 4]
	var skip: Dictionary = progress.cleared.duplicate()
	skip[u["id"]] = true
	var pl: Dictionary = world.nearest({"bando": "acampamento", "reliquia": "ruina", "entrega": "vila", "carona": "vila"}[k], u["pos"], skip)
	if pl.is_empty():
		await _say(who, [Story.JOB_TALK[2]])
		return
	var talk_line: String = Story.JOB[k]
	talking = true
	var thing: String = {"bando": "recibo", "reliquia": "", "entrega": "carta", "carona": ""}[k]
	if thing != "":
		prop("ele:" + thing, who)
	perform(who, talk_line, {"bando": "triste", "reliquia": "abre", "entrega": "oferece", "carona": "inclina"}[k])
	var c: int = await talk.ask(who, talk_line, ["Aceitar", "Agora não"])
	clear_props()
	talking = false
	if c == 0:
		var km: float = u["pos"].distance_to(pl["pos"]) / 1000.0
		progress.job = {"tipo": k, "id": pl["id"], "x": pl["pos"].x, "z": pl["pos"].y, "texto": {"bando": "acabar com um bando", "reliquia": "abrir o baú da ruína", "entrega": "levar a carta à outra vila", "carona": "levar %s até a outra vila" % who}[k] + " (%.1f km)" % km}
		progress.job["quem"] = who
		progress.job["sd"] = u["npc"].sd
		bigmap.target = pl["pos"]
		_msg("Destino marcado no mapa", 2.5)
		progress.save()


# carona: sobe nas suas costas e reclama o caminho inteiro
func _ride() -> void:
	var on: bool = started and progress.job.get("tipo", "") == "carona"
	if not on or player_dead or in_room:
		if is_instance_valid(rider) and not rider.done:
			rider.queue_free()
			rider = null
		return
	if not is_instance_valid(rider) or rider.done:
		var r := RandomNumberGenerator.new()
		r.seed = int(progress.job.get("sd", 1))
		rider = load("res://scripts/carona.gd").new()
		add_child(rider)
		rider.setup(self, str(progress.job.get("quem", "Aro")), load("res://scripts/npc.gd").face_of(r, str(progress.job.get("quem", "Aro"))))
	for pl in places.live.values():
		for u in pl.get_meta("use"):
			if u.has("npc") and u["npc"].sd == int(progress.job.get("sd", -1)):
				u["npc"].visible = false
	if player.grounded and not player.flying and not talking and fight.is_empty() and places.inside(player.global_position, 32.0).get("id", "") == progress.job["id"]:
		rider.arrive()
		_job_done()


func _job_done() -> void:
	progress.job = {}
	aventura.add("pedidos")
	progress.honor += 5
	_gain(130 + 50 * world.planet)
	bigmap.target = Vector2(INF, INF)
	_msg("Pedido cumprido: +%d de experiência" % (130 + 50 * world.planet), 3.0)
	fx.sound("quest")
	progress.save()


func spawn_blast(origin: Vector3, dir: Vector3, damage: float, from_player: bool, grande := 1.0, vermelha := false, de_fora := false) -> void:
	if from_player and online != null:
		online.atirei(origin, dir, grande, vermelha)
	var b := MeshInstance3D.new()
	b.set_script(Blast)
	b.enfeite = de_fora
	b.dir = dir
	b.damage = damage
	b.from_player = from_player
	b.grande = grande
	b.vermelha = vermelha
	add_child(b)
	b.global_position = origin


# ---- sensação da pancada: contador, tranco da lente e fim de luta
var golpes_n := 0
var golpes_t := 0.0
var golpes_l: Label
var postura_b: ProgressBar
var fov_soco := 0.0


func soco_fov(k: float) -> void:
	fov_soco = maxf(fov_soco, k)


func golpes_zera() -> void:
	golpes_n = 0
	golpes_t = 0.0


func golpe_conta(pesado: bool, fim: bool) -> void:
	golpes_n += 1
	golpes_t = 1.9
	golpes_l.text = "%d" % golpes_n + ("  golpes" if golpes_n > 1 else "  golpe") + ("!" if golpes_n >= 10 else "")
	golpes_l.pivot_offset = golpes_l.size * 0.5
	golpes_l.scale = Vector2.ONE * (1.55 if fim else 1.35 if pesado else 1.18)
	golpes_l.modulate = Color(1, 1, 1).lerp(Color(1.0, 0.62, 0.15), minf(golpes_n / 14.0, 1.0))


func _golpes(delta: float) -> void:
	golpes_t -= delta
	if golpes_t <= 0.0:
		golpes_n = 0
	golpes_l.visible = golpes_n >= 2 and not talking
	golpes_l.scale = golpes_l.scale.lerp(Vector2.ONE, 1.0 - exp(-14.0 * delta))
	fov_soco = lerpf(fov_soco, 0.0, 1.0 - exp(-11.0 * delta))
	var on: bool = is_instance_valid(enemy) and not enemy.dead
	postura_b.visible = on
	if on:
		postura_b.max_value = enemy.postura_max()
		postura_b.value = postura_b.max_value if enemy.partido() else enemy.poise


func on_enemy_defeated(dead_enemy: Node3D) -> void:
	wins += 1
	if (dead_enemy.boss.is_empty() or dead_enemy.boss.has("fraco")) and not testing:
		# capanga também merece um fim: meio segundo mais lento e o corpo voa
		fx.slowmo(0.32, 0.34)
		fx.shake(0.4)
		soco_fov(7.0)
		ajustes.buzz(90)
	if not dead_enemy.boss.is_empty() and not dead_enemy.boss.has("fraco") and not testing:
		# último golpe: o tempo para e a câmera desce
		ko_t = 1.5
		ko_e = dead_enemy
		fx.slowmo(0.22, 1.1)
		fx.explosion(dead_enemy.global_position + Vector3(0, 1.2, 0), player.aura_color, 1.2)
		fx.sound("sonic", 0.6)
		if not livre.on and dead_enemy.get("remoto") != true:
			dons.caiu(str(dead_enemy.boss["name"]), float(dead_enemy.boss.get("hp", 2.0)), dead_enemy.global_position)
	enemy = null
	if dead_enemy.boss.is_empty() and randf() < 0.35:
		bark([Story.MOB_BYE[randi() % Story.MOB_BYE.size()]])
	_gain(18 + 8 * world.planet)
	aventura.add("vitorias")
	fight_wait = 1.8
	if fight.is_empty() or fight["kind"] == "emboscada":
		if fight.get("left", 0) <= 0:
			fight = {}
	get_tree().create_timer(3.0).timeout.connect(func():
		if is_instance_valid(dead_enemy):
			dead_enemy.queue_free())


func on_player_defeated() -> void:
	if player_dead:
		return
	if dentro != null and dentro.on:
		dentro.sai()
	if online != null and online.perdi():
		return
	_guarda_lugar()
	player_dead = true
	aventura.add("nocautes")
	fight = {}
	progress.flasks = progress.max_flasks()
	progress.save()
	_msg("NOCAUTE!\nLevanta, que ainda não acabou", 3.5)
	get_tree().create_timer(3.5).timeout.connect(_respawn_player)


func _respawn_player() -> void:
	if not started:
		return
	if masmorra != null:
		masmorra.recomeca()
		player.revive()
		player_dead = false
		return
	_volta_lugar(false)      # levanta onde caiu
	player.revive()
	player_dead = false


# aros dos botões mostram recurso e recarga; música acompanha a luta
func _abre_dentro() -> void:
	if dentro_cd > 0.0 or Dentro.motivo(self) != "":
		return
	dentro_cd = 90.0 if not livre.on else 12.0
	_free_touch()
	dentro = Dentro.new()
	add_child(dentro)
	dentro.abre(self)


const Dentro = preload("res://scripts/dentro.gd")
var dentro_cd := 0.0
var dentro_ok := false
func _hud_state() -> void:
	dentro_cd = maxf(0.0, dentro_cd - get_process_delta_time())
	var pode: bool = dentro_cd <= 0.0 and Dentro.motivo(self) == ""
	if pode != dentro_ok:
		dentro_ok = pode
		buttons["mundo"].visible = pode
		buttons["mundo"].set_ready(1.0)
		if pode and not livre.on:
			fx.sound("an_gota", 0.7, -2.0)
			if progress.n.get("mundo_vez", 0) == 0:
				_msg("Ele fecha os olhos e vê o terreiro.\nToque no círculo de tinta", 4.0)
	var eq: bool = player.quer_espada() and not (player.jet and player.caca)
	if eq != esp_on:
		esp_on = eq
		if eq:
			player.aquece_lamina()
		buttons["pes"].visible = eq
		buttons["est"].visible = eq
		buttons["atk"].icon = buttons["espada"].icon if eq else icone_soco
		_layout()
	buttons["pes"].set_ready(player.stamina / 16.0)
	buttons["est"].set_ready(player.stamina / 14.0)
	buttons["blast"].set_ready(player.ki / 12.0)
	buttons["beam"].set_ready(player.ki / player.poderes.custo())
	buttons["forma"].visible = progress.forma != "" and (not in_room or masmorra != null)
	buttons["forma"].set_ready(player.formas.pronto())
	buttons["tp"].set_ready(minf(player.ki / 15.0, 1.0 - player.tp_cd))
	buttons["dodge"].set_ready(player.stamina / player.dodge_cost)
	buttons["ki"].set_ready(player.ki / player.max_ki)
	buttons["lock"].set_ready(1.0 if locked else 0.0)
	buttons["andar"].visible = not player.flying and not agua.swim
	buttons["andar"].set_ready(1.0 if progress.n.get("andar", 0) == 1 else 0.0)
	buttons["espada"].visible = player.tem_espada() and (not in_room or dentro != null)
	buttons["espada"].set_ready(1.0 if progress.n.get("lamina", 0) == 1 else 0.0)
	# no alto, o botão de gestos vira queda livre
	# voando, o botão de voar solta o corpo; caindo, segura no ar de novo
	if ajustes.v["legendas"] > 0.5:
		buttons["fly"].set_caption("Queda" if player.flying and player.altitude() > 3.0 else ("Voar" if not player.flying or player.falling else "Pousar"))
	buttons["gesto"].set_caption("Queda" if player.falling or player.flying and player.altitude() > 18.0 and not is_instance_valid(enemy) and not espaco.on else "")
	if not testing:
		ajustes.music("" if comic == "silencio" else "triste" if comic == "ninar" else "abertura" if comic == "abertura" else ("graca" if (comic == "graca" or corte.kind != "") and ResourceLoader.exists("res://music/graca.ogg") else _song()), 2.0 if comic == "ninar" else 0.35 if corte.kind == "nox" else 0.08 if comic != "" or corte.kind != "" else 1.2, -13.0 if comic == "ninar" else -5.0)
