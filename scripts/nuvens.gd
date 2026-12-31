extends Node3D
const Tinta = preload("res://scripts/tinta.gd")
# Nuvens de vapor: um volume calculado a cada quadro, em resolução baixa, e posto na cena com profundidade.
# Dá para voar no meio. Quem passa abre um buraco, que o vento vai fechando.
# Tipos, cada um na sua altura (metros acima da vila; o céu do jogo é comprimido: o espaço começa perto de 1200):
#  300 cúmulo | 300 a 860 cúmulo-nimbo com bigorna | 475 lençol em gomos | 650 carneirinhos | 960 fiapo de gelo e cirro-cúmulo
var main
const S_CHAO = preload("res://shaders/nuvem_chao.gdshader")
const S_VISTA = preload("res://shaders/nuvem.gdshader")
const BASE := 300.0
const SPAN := 5200.0
const VENTO := 13.0             # metros por segundo: parado olhando para cima, dá para ver o céu andar
# por planeta: quanto soma ao cúmulo, à tempestade, ao lençol e aos carneirinhos; e a força do fiapo de gelo
const CLIMA := [[Vector4(0.0, 0.0, -0.06, 0.0), 1.0], [Vector4(-0.10, -0.6, -0.6, -0.12), 1.4], [Vector4(-0.06, -0.10, 0.16, -0.1), 0.8], [Vector4(0.03, -0.25, -0.12, 0.10), 1.2], [Vector4(0.0, 0.14, -0.24, -1.0), 0.45]]
static var ruido: ImageTexture3D
static var ruido_i: Image
static var tempo_i: Image
var vista: SubViewport          # a que está sendo calculada, uma faixa por quadro
var pronta: SubViewport         # a que aparece
var faixa_r: Array = []
var faixas := 3                 # em quantos quadros o céu se refaz: a conta fica igual em todos, sem quadro pesado no meio
var faixa := 0
var cam_n := [Basis.IDENTITY, Vector2.ONE, Vector3.ZERO]
var olho_era := Vector3.ZERO     # de onde foi vista a imagem que está na tela, andando com o vento
var olhar := Vector3.ZERO
var cup: SubViewport             # a cúpula: o céu inteiro em volta, borrado, refeito uma fatia por quadro
var cup_p: SubViewport           # a cúpula pronta, que aparece enquanto a outra é refeita
var cup_r: Array = []
var cup_n := Vector3.ZERO        # de onde a que está sendo feita foi vista
var cup_era := Vector3.ZERO
var conta_c := ShaderMaterial.new()
var fatia := -1
var cup_v := 0
const CUP := 110
const FATIAS := 5
# O CÉU DO CHÃO: as nuvens numa imagem presa ao mundo, refeita aos poucos, sempre a mesma conta por quadro. Girar a câmera só escolhe
# outro pedaço dela: não refaz nada e não atrasa. Perto da altura das nuvens entra o volume da vista, que tem profundidade
var ceu: SubViewport
var ceu_p: SubViewport
var ceu_v: SubViewport           # o de antes, que vai sumindo enquanto o novo chega
var ceu_ant := Vector3.ZERO
var ceu_r: Array = []
var ceu_c := ShaderMaterial.new()
var ceu_y := 0
var ceu_de := Vector3.ZERO
var ceu_era := Vector3.ZERO
var ceu_ok := 0                 # quantas vezes ficou pronto desde que entrou
var vista_ok := 0
var chao := true                # qual dos dois aparece
var volta_c := 0
var ceu_tem := false
var volta := 0                   # quantas vezes o céu já foi refeito: cada vez olha um tiquinho ao lado
var tem_antes := 0.0
var giro := 0.0
var conta := ShaderMaterial.new()      # quem anda dentro do volume
var mat := ShaderMaterial.new()        # quem põe na tela
var tela: MeshInstance3D
var inside := 0.0
var wind := 0.0
var idade := randf() * 300.0
var gfx := -1
var on := false


func setup(m) -> void:
	main = m
	if ruido == null:
		var at: Image = (load("res://sky/ruido3d.png") as Texture2D).get_image()
		if at.is_compressed():
			at.decompress()
		at.convert(Image.FORMAT_RG8)
		ruido_i = at
		var l: Array[Image] = []
		for z in 64:
			l.append(at.get_region(Rect2i((z % 8) * 64, z / 8 * 64, 64, 64)))
		# versões menores do mesmo ruído: de longe, o detalhe que não cabe num ponto da tela virava pixel piscando
		var mi: Image = (load("res://sky/ruido3d_mini.png") as Texture2D).get_image()
		if mi.is_compressed():
			mi.decompress()
		mi.convert(Image.FORMAT_RG8)
		var lado := 32
		var alto := 0
		while lado >= 1:
			for z in lado:
				l.append(mi.get_region(Rect2i(z * lado, alto, lado, lado)))
			alto += lado
			lado /= 2
		ruido = ImageTexture3D.new()
		ruido.create(Image.FORMAT_RG8, 64, 64, 64, true, l)
		tempo_i = (load("res://sky/tempo.png") as Texture2D).get_image()
		if tempo_i.is_compressed():
			tempo_i.decompress()
	conta.shader = load("res://shaders/volume.gdshader")
	conta.set_shader_parameter("ruido", ruido)
	conta.set_shader_parameter("tempo", load("res://sky/tempo.png"))
	conta.set_shader_parameter("trail", hole())
	for i in 2:
		var sv := SubViewport.new()
		sv.disable_3d = true
		sv.transparent_bg = true
		sv.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
		sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(sv)
		var r := ColorRect.new()
		r.material = conta
		sv.add_child(r)
		faixa_r.append(r)
		if i == 0:
			vista = sv
		else:
			pronta = sv
	conta_c.shader = conta.shader
	for k in ["ruido", "tempo", "trail"]:
		conta_c.set_shader_parameter(k, conta.get_shader_parameter(k))
	conta_c.set_shader_parameter("redonda", true)
	conta_c.set_shader_parameter("ponto", Vector2.ONE / CUP)
	conta_c.set_shader_parameter("passo", 30.0)
	conta_c.set_shader_parameter("voltas", 28)
	for i in 2:
		var cv := SubViewport.new()
		cv.disable_3d = true
		cv.transparent_bg = true
		cv.size = Vector2i(CUP, CUP)
		cv.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		cv.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(cv)
		var cr := ColorRect.new()
		cr.material = conta_c
		cv.add_child(cr)
		cup_r.append(cr)
		if i == 0:
			cup = cv
		else:
			cup_p = cv
	ceu_c.shader = conta.shader
	for k in ["ruido", "tempo", "trail"]:
		ceu_c.set_shader_parameter(k, conta.get_shader_parameter(k))
	ceu_c.set_shader_parameter("redonda", true)
	ceu_c.set_shader_parameter("metade", true)
	for i in 3:
		var ev := SubViewport.new()
		ev.disable_3d = true
		ev.transparent_bg = true
		ev.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		ev.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(ev)
		var er := ColorRect.new()
		er.material = ceu_c
		ev.add_child(er)
		ceu_r.append(er)
		if i == 0:
			ceu = ev
		elif i == 1:
			ceu_p = ev
		else:
			ceu_v = ev
	mat.shader = S_VISTA
	mat.set_shader_parameter("volume", pronta.get_texture())
	mat.render_priority = -15       # depois do mar e do sol, antes de aura, rastro e poeira
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	tela = MeshInstance3D.new()
	tela.mesh = q
	tela.material_override = mat
	tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tela.extra_cull_margin = 16000.0
	tela.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	add_child(tela)
	size(main.nivel("g_nuv"))
	_rest()


# resolução e passos por qualidade: no Baixo o volume é refeito um quadro sim, dois não
var tam_v := Vector2i(320, 144)
var tam_c := 512
func size(g: int) -> void:
	gfx = g
	faixas = [5, 4, 4, 4][g]
	var t: Vector2i = [Vector2i(224, 100), Vector2i(320, 144), Vector2i(368, 166), Vector2i(384, 172)][g]
	# o céu que está na tela NUNCA é apagado: a qualidade nova entra no próximo a ser pintado (apagar fazia as nuvens sumirem por uns quadros)
	tam_v = t
	for sv in ([vista] if ceu_tem or vista_ok > 0 else [vista, pronta]):
		sv.size = t
		sv.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	faixa = 0
	var lc: int = [384, 512, 576, 640][g]
	tam_c = lc
	for sv in ([ceu] if ceu_tem else [ceu, ceu_p, ceu_v]):
		sv.size = Vector2i(lc, lc)
		sv.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	ceu_y = 0
	ceu_c.set_shader_parameter("ponto", Vector2.ONE / lc)
	ceu_c.set_shader_parameter("passo", [26.0, 22.0, 20.0, 18.0][g])
	ceu_c.set_shader_parameter("voltas", [27, 36, 40, 44][g])
	conta.set_shader_parameter("ponto", Vector2.ONE / Vector2(t))
	conta.set_shader_parameter("passo", [24.0, 20.0, 18.0, 16.0][g])
	conta.set_shader_parameter("voltas", [29, 38, 42, 46][g])
	mat.set_shader_parameter("pixel", Vector2.ONE / Vector2(pronta.size))


# as mesmas nuvens fazem sombra no mundo: chão, mata, capim e pedra perguntam pelo mesmo céu
var sombra_t := 0
func _sombra(off: Vector2, base: float) -> void:
	sombra_t += 1
	var w = main.world
	var l: Array = [w.ground_mat, w.mid_mat, w.far_mat, w.tree_mat, w.mata_mat, w.liso_mat, w.foto_mat, w.pino_mat, w.bosque_mat, w.tuft_mat, main.serra.mat]
	var sd: Vector3 = Vector3(w.sun_dir.x, maxf(w.sun_dir.y, 0.22), w.sun_dir.z).normalized()
	for i in l.size():
		var m: ShaderMaterial = l[i]
		# a sombra da nuvem anda devagar: duas pinturas por quadro, em roda, em vez de todas juntas de tempo em tempo
		if i % 5 != sombra_t % 5 and m.has_meta("nublado"):
			continue
		if not m.has_meta("nublado"):
			m.set_meta("nublado", true)
			m.set_shader_parameter("n_tempo", conta.get_shader_parameter("tempo"))
			m.set_shader_parameter("n_ruido", ruido)
		m.set_shader_parameter("n_off", off)
		m.set_shader_parameter("n_sol", sd)
		m.set_shader_parameter("n_clima", CLIMA[w.planet][0])
		m.set_shader_parameter("n_base", base)
		m.set_shader_parameter("n_idade", idade)
		m.set_shader_parameter("n_liga", (1.0 - 0.75 * w.night) * smoothstep(0.02, 0.16, w.sun_dir.y))


var cor_t := 0.0
func tick(delta: float) -> void:
	var w = main.world
	on = main.started and not main.espaco.on and not main.in_room and main.corte.kind == "" and main.epilogo.kind == "" and not main.lab.fora.has("nuvem")
	visible = on
	if not on:
		inside = 0.0
		return
	if para:
		return
	if gfx != main.nivel("g_nuv"):
		size(main.nivel("g_nuv"))
	wind += delta * VENTO
	idade = fposmod(idade + delta, 44062.5)      # volta ao zero onde as duas contas emendam
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	visible = c.global_position.y > -0.3      # de dentro da água quem manda é a água
	var base: float = maxf(w.spawn_h, 0.0) + BASE
	var off := Vector2(fposmod(w.ox - wind, SPAN * 47.0), fposmod(w.oz, SPAN * 47.0))
	var hor: Color = w.sky_mat.sky_horizon_color
	var day: Color = w.sun.light_color
	var dark: float = w.night
	# do chão até perto da base das nuvens, o céu preso ao mundo; lá em cima, o volume da vista. Só troca quando o outro está pronto
	var alto_c: float = c.global_position.y - base
	var quer_chao: bool = alto_c < (-190.0 if chao else -215.0) and trail_vazio()
	if quer_chao:
		vista_ok = 0
		_ceu(c, base, off)
		if not chao and ceu_ok >= 2:
			chao = true
	else:
		if ceu_ok > 0 or ceu_y > 0:          # a vista estava parada: recomeça limpa
			faixa = 0
			tem_antes = 0.0
		ceu_ok = 0
		ceu_y = 0
		if chao and vista_ok >= 3:
			chao = false
	if not quer_chao or not chao:
		_vista(delta, c, base, off)
	var qual: Shader = S_CHAO if chao else S_VISTA
	if mat.shader != qual:
		mat.shader = qual
	var cs: Vector3 = c.global_position + Vector3(w.ox - wind, 0, w.oz) - ceu_era
	Tinta.poe(mat, "ceu_s", cs if cs.length() < 400.0 else Vector3.ZERO)
	visible = visible and (not chao or ceu_tem)
	if chao:
		# chega até quatro quintos da volta e descansa: quando a próxima troca vem, só o novo está na tela
		var c2: Vector3 = c.global_position + Vector3(w.ox - wind, 0, w.oz) - ceu_ant
		mat.set_shader_parameter("ceu_s2", c2)
		mat.set_shader_parameter("ceu_f", 1.0 if ceu_ok < 2 or c2.length() > 400.0 else clampf(float(ceu_y) / ceu.size.x * 1.25, 0.0, 1.0))
	_sombra(off, base)
	cor_t -= delta
	if cor_t <= 0.0 or delta == 0.0:
		cor_t = 0.15
		Tinta.poe(mat, "sun_dir", w.sun_dir)
		Tinta.poe(mat, "lit", Color(1.0, 1.0, 1.0).lerp(day, 0.50).lerp(Color(0.34, 0.38, 0.58), dark * 0.9))
		Tinta.poe(mat, "shade", hor.lerp(Color(0.95, 0.97, 1.0), 0.72).lerp(Color(0.12, 0.14, 0.27), dark * 0.9))
		Tinta.poe(mat, "back", hor)
		Tinta.poe(mat, "power", 1.0 if w.planet != 4 else 0.85)
	inside = lerpf(inside, _inside(c.global_position), 1.0 - exp(-5.0 * delta))
	_tear(delta, base, off)
	# dentro da nuvem o chão some no branco e volta
	if inside > 0.01:
		w.env.fog_density = maxf(w.env.fog_density, lerpf(0.0003, 0.022, inside * inside))
		w.env.fog_light_color = w.env.fog_light_color.lerp(Color(1, 1, 1).lerp(day, 0.35).lerp(Color(0.2, 0.22, 0.36), dark), inside * 0.85)


func trail_vazio() -> bool:
	return path.is_empty() and inside < 0.01


# um tanto certo de linhas por quadro, girando ou parado. Lugar novo: sai em oito quadros
func _ceu(c: Camera3D, base: float, off: Vector2) -> void:
	var w = main.world
	if ceu_y == 0 and ceu.size.x != tam_c:
		ceu.size = Vector2i(tam_c, tam_c)
		ceu.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	var lado: int = ceu.size.x
	var aqui: Vector3 = c.global_position + Vector3(w.ox - wind, 0, w.oz)
	if ceu_y >= lado:
		ceu_y = 0
		ceu_ok += 1
		# roda de três: o que ficou pronto aparece, o que aparecia vira o de antes, e o mais velho vai ser refeito
		var x := ceu
		ceu = ceu_v
		ceu_v = ceu_p
		ceu_p = x
		ceu_r = [ceu_r[2], ceu_r[0], ceu_r[1]]
		ceu_ant = ceu_era
		ceu_era = ceu_de
		mat.set_shader_parameter("ceu_t2", ceu_v.get_texture())
		if ceu.size.x != tam_c:
			ceu.size = Vector2i(tam_c, tam_c)
			ceu.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
			lado = tam_c
		ceu_tem = true
		mat.set_shader_parameter("ceu_t", ceu_p.get_texture())
		ceu_c.set_shader_parameter("antes", ceu_p.get_texture())
	if ceu_y == 0:
		var pulo := aqui - ceu_era
		if pulo.length() > 400.0:
			ceu_ok = 0
		ceu_de = aqui
		volta_c = (volta_c + 1) % 64
		ceu_c.set_shader_parameter("anda", pulo)
		ceu_c.set_shader_parameter("memoria", 1.0 if ceu_ok > 0 else 0.0)
		ceu_c.set_shader_parameter("vez", float(volta_c))
		ceu_c.set_shader_parameter("eye", c.global_position - Vector3(0, base, 0))
		ceu_c.set_shader_parameter("off", off)
		var sd: Vector3 = w.sun_dir
		ceu_c.set_shader_parameter("sun", Vector3(sd.x, maxf(sd.y, 0.12), sd.z).normalized())
		ceu_c.set_shader_parameter("clima", CLIMA[w.planet][0])
		ceu_c.set_shader_parameter("idade", idade)
		ceu_c.set_shader_parameter("cirro", CLIMA[w.planet][1])
	var n: int = lado / 8 if ceu_ok == 0 else [10, 14, 16, 18][gfx]
	n = mini(n, lado - ceu_y)
	ceu_r[0].position = Vector2(0, ceu_y)
	ceu_r[0].size = Vector2(lado, n)
	ceu_c.set_shader_parameter("banda", Vector2(float(ceu_y) / lado, float(n) / lado))
	ceu.render_target_update_mode = SubViewport.UPDATE_ONCE
	ceu_y += n


# perto e dentro das nuvens: o volume do que a câmera vê
func _vista(delta: float, c: Camera3D, base: float, off: Vector2) -> void:
	var w = main.world
	# virada rápida pede mais folga na beira, para a borda não aparecer
	var fw := -c.global_transform.basis.z
	giro = lerpf(giro, fw.angle_to(olhar) / maxf(delta, 0.004), 0.3) if olhar != Vector3.ZERO else 0.0
	olhar = fw
	if faixa >= faixas:
		# ficou pronta inteira: troca de lugar com a que aparecia
		faixa = 0
		var x := vista
		vista = pronta
		pronta = x
		faixa_r.reverse()
		if vista.size != tam_v:
			vista.size = tam_v
			vista.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		mat.set_shader_parameter("pixel", Vector2.ONE / Vector2(pronta.size))
		mat.set_shader_parameter("volume", pronta.get_texture())
		mat.set_shader_parameter("cam", cam_n[0])
		mat.set_shader_parameter("lens", cam_n[1])
		olho_era = cam_n[2]
		# o próximo céu continua este em vez de começar do zero
		conta.set_shader_parameter("antes", pronta.get_texture())
		conta.set_shader_parameter("cam_a", cam_n[0])
		conta.set_shader_parameter("lens_a", cam_n[1])
		tem_antes = 1.0
		vista_ok += 1
	if faixa == 0:
		var cb := c.global_transform.basis.orthonormalized()
		var vs := get_viewport().get_visible_rect().size
		var th := tan(deg_to_rad(c.fov) * 0.5) * (1.10 + clampf(giro * delta * faixas * 1.5, 0.0, 0.30))
		var l := Vector2(th * vs.x / maxf(vs.y, 1.0), th)
		cam_n = [cb, l, c.global_position + Vector3(w.ox - wind, 0, w.oz)]
		var pulo: Vector3 = cam_n[2] - olho_era
		volta = (volta + 1) % 64
		conta.set_shader_parameter("anda", pulo)
		conta.set_shader_parameter("memoria", tem_antes if pulo.length() < 400.0 else 0.0)
		conta.set_shader_parameter("vez", float(volta))
		conta.set_shader_parameter("eye", c.global_position - Vector3(0, base, 0))
		conta.set_shader_parameter("off", off)
		conta.set_shader_parameter("cam", cb)
		conta.set_shader_parameter("lens", l)
		var sd: Vector3 = w.sun_dir
		conta.set_shader_parameter("sun", Vector3(sd.x, maxf(sd.y, 0.12), sd.z).normalized())
		conta.set_shader_parameter("clima", CLIMA[w.planet][0])
		conta.set_shader_parameter("idade", idade)
		conta.set_shader_parameter("cirro", CLIMA[w.planet][1])
	var alt: int = vista.size.y
	var y0: int = (alt * faixa / faixas) / 2 * 2
	var y1: int = alt if faixa == faixas - 1 else (alt * (faixa + 1) / faixas) / 2 * 2
	faixa_r[0].position = Vector2(0, y0)
	faixa_r[0].size = Vector2(vista.size.x, y1 - y0)
	conta.set_shader_parameter("banda", Vector2(float(y0) / alt, float(y1 - y0) / alt))
	vista.render_target_update_mode = SubViewport.UPDATE_ONCE
	# a cúpula inteira é vista de um lugar só, e só aparece pronta: sem emenda entre uma fatia e outra
	var aqui: Vector3 = c.global_position + Vector3(w.ox - wind, 0, w.oz)
	if fatia < 0 or fatia >= FATIAS:
		if fatia >= FATIAS:
			var y2 := cup
			cup = cup_p
			cup_p = y2
			cup_r.reverse()
			cup_era = cup_n
			conta.set_shader_parameter("cupula", cup_p.get_texture())
			mat.set_shader_parameter("cupula", cup_p.get_texture())
		fatia = 0
		cup_n = aqui
		for k in ["sun", "clima", "idade", "cirro"]:
			conta_c.set_shader_parameter(k, conta.get_shader_parameter(k))
		conta_c.set_shader_parameter("eye", c.global_position - Vector3(0, base, 0))
		conta_c.set_shader_parameter("off", off)
	# chegando num lugar novo ela sai inteira de uma vez
	# parado e sem girar ninguém vê a cúpula: uma fatia a cada três quadros basta
	cup_v = (cup_v + 1) % 3
	var parada: bool = main.player.velocity.length() < 25.0 and cup_v != 0       # girar não pode custar mais do que ficar parado
	var toda: bool = aqui.distance_to(cup_era) > 500.0 and fatia == 0
	var h: int = CUP if toda else CUP / FATIAS
	var y: int = 0 if toda else fatia * h
	cup_r[0].position = Vector2(0, y)
	cup_r[0].size = Vector2(CUP, h)
	conta_c.set_shader_parameter("banda", Vector2(float(y) / CUP, float(h) / CUP))
	if toda or not parada:
		cup.render_target_update_mode = SubViewport.UPDATE_ONCE
		fatia = FATIAS if toda else fatia + 1
	var sc: Vector3 = aqui - cup_era
	mat.set_shader_parameter("salto_c", sc if sc.length() < 400.0 else Vector3.ZERO)
	faixa += 1
	var salto: Vector3 = c.global_position + Vector3(w.ox - wind, 0, w.oz) - olho_era
	mat.set_shader_parameter("salto", salto if salto.length() < 400.0 else Vector3.ZERO)


# ---------------------------------------------------------------- abrir caminho, molhar e deixar rastro
var path: Array = []        # [posição no mapa, idade, abertura]
var step := 0.0
var wet := 0.0               # umidade: enche dentro da nuvem, seca do lado de fora
var garoa := 0.0              # gotas na lente por causa da nuvem
var lens: ColorRect
var lens_m := ShaderMaterial.new()
var ribbons: Array = []
var vez := 0
var rib_m := ShaderMaterial.new()
var was_in := false
const FURO := 8              # quantas bolas de ar formam o buraco
const FICA := 3.5            # segundos com o buraco inteiro
const FECHA := 9.0           # quando o vento terminou de fechar


func hole() -> PackedVector4Array:
	var a := PackedVector4Array()
	a.resize(FURO)
	return a


func _rest() -> void:
	rib_m.shader = load("res://shaders/vapor.gdshader")
	rib_m.set_shader_parameter("grain", main.world.ground_mat.get_shader_parameter("grain"))
	rib_m.render_priority = 3
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = ImmediateMesh.new()
		m.material_override = rib_m
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 2000.0
		m.top_level = true
		add_child(m)
		ribbons.append([m, []])
	lens = ColorRect.new()
	lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens_m.shader = load("res://shaders/gotas.gdshader")
	lens.material = lens_m
	lens.visible = false


var trilha_n := -1
var para := false              # o Raio-X mede sem as contas daqui
func _tear(delta: float, base: float, _off: Vector2) -> void:
	if lens.get_parent() == null:
		main.hud.get_parent().add_child(lens)
		main.hud.get_parent().move_child(lens, 0)
	var w = main.world
	var p = main.player
	var off := Vector3(w.ox, 0, w.oz)
	var at: Vector3 = p.global_position + Vector3(0, 0.9, 0)
	var sp: float = p.velocity.length()
	var body := _inside(at)
	# buraco por onde ele passou: anda com o vento, fica uns segundos e fecha das beiradas para o meio
	for q in path:
		q[1] += delta
		q[0].x += delta * VENTO
	while not path.is_empty() and path[path.size() - 1][1] > FECHA:
		path.pop_back()
	if body > 0.02:
		step += sp * delta
		var r := clampf(15.0 + sp * 0.14, 15.0, 42.0)
		if path.is_empty() or step > r * 0.95:
			step = 0.0
			path.push_front([at + off, 0.0, r])
			if path.size() > FURO:
				path.pop_back()
	var h := hole()
	var mid := Vector3.ZERO
	for i in path.size():
		var q: Array = path[i]
		var v: Vector3 = q[0] - off - Vector3(0, base, 0)
		mid += v / path.size()
		# abre num sopro, segura, e o vento fecha
		h[i] = Vector4(v.x, v.y, v.z, q[2] * smoothstep(-0.15, 0.35, q[1]) * (1.0 - smoothstep(FICA, FECHA, q[1])) + 0.01)
	var raio := 0.0
	for i in path.size():
		raio = maxf(raio, Vector3(h[i].x, h[i].y, h[i].z).distance_to(mid) + h[i].w * 1.6)
	if not path.is_empty() or trilha_n != 0:
		trilha_n = path.size()
		conta.set_shader_parameter("trail", h)
		conta.set_shader_parameter("trail_n", path.size())
		conta.set_shader_parameter("trail_c", Vector4(mid.x, mid.y, mid.z, raio))
	# umidade
	if body > 0.05:
		wet = minf(1.0, wet + delta * (0.5 + 1.2 * body))
		if not was_in and sp > 20.0:
			was_in = true
			main.fx.sound("whoosh", 0.55, -4.0)
			main.fx.sound("vapor", 0.8, -12.0)
			main.ajustes.buzz(25)
	else:
		wet = maxf(0.0, wet - delta * 0.16)
		if was_in and body <= 0.0:
			was_in = false
	Tinta.poe(rib_m, "tint", Color(1, 1, 1).lerp(w.sun.light_color, 0.45).lerp(Color(0.40, 0.45, 0.66), w.night * 0.85))
	# gotas na lente
	# nuvem é vapor, não balde: umas poucas gotinhas, e o vento da velocidade leva embora na saída
	if body > 0.05:
		garoa = move_toward(garoa, 0.24 * body, delta * 0.25)
	else:
		garoa = maxf(0.0, garoa - delta * (0.30 + sp * 0.012))
	var lw := maxf(garoa, main.agua.lens)
	lens.visible = lw > 0.03
	if lens.visible:
		lens_m.set_shader_parameter("wet", lw)
		lens_m.set_shader_parameter("rush", clampf(sp / 90.0, 0.0, 1.0))
		lens_m.set_shader_parameter("aspect", lens.size.x / maxf(lens.size.y, 1.0))
	# rastro: sai das mãos e dos pés enquanto ele está molhado, ou quando corta o ar muito rápido
	var fast := clampf((sp - 150.0) / 140.0, 0.0, 0.30) if p.flying else 0.0
	var want := maxf(fast, clampf(wet * 1.3, 0.0, 1.0) * 0.45 * (1.0 - 0.7 * body) if p.flying and sp > 14.0 else 0.0)
	var from := [p.bone_at("hand_l"), p.bone_at("hand_r"), p.bone_at("foot_l").lerp(p.bone_at("foot_r"), 0.5)]
	# uma fita por quadro: elas mudam devagar, e refazer as três sempre era o que mais pesava no voo
	vez = (vez + 1) % 3
	for i in 3:
		ribbons[i][0].position = (ribbons[i][2] if ribbons[i].size() > 2 else off) - off
		if i != vez:
			continue
		while ribbons[i].size() < 3:
			ribbons[i].append(off)
		ribbons[i][2] = off
		ribbons[i][0].position = Vector3.ZERO
		_ribbon(ribbons[i], from[i] + off, off, want * (1.0 if i < 2 else 0.75), delta * 3.0, 0.10 if i < 2 else 0.22)


# a mesma conta do shader, num ponto só: quanto vapor tem aqui (0 a 1)
func _tempo(x: float, z: float) -> Vector4:
	var u := fposmod(x / SPAN, 1.0) * 256.0 - 0.5
	var v := fposmod(z / SPAN, 1.0) * 256.0 - 0.5
	var i := int(floor(u))
	var j := int(floor(v))
	var a := tempo_i.get_pixel(posmod(i, 256), posmod(j, 256)).lerp(tempo_i.get_pixel(posmod(i + 1, 256), posmod(j, 256)), u - i)
	var b := tempo_i.get_pixel(posmod(i, 256), posmod(j + 1, 256)).lerp(tempo_i.get_pixel(posmod(i + 1, 256), posmod(j + 1, 256)), u - i)
	var c := a.lerp(b, v - j)
	return Vector4(c.r, c.g, c.b, c.a)


# quanto sol chega num ponto do chão: a conta da sombra dos shaders, uma vez só
func sol_em(at: Vector3) -> float:
	var w = main.world
	var liga: float = (1.0 - 0.75 * w.night) * smoothstep(0.02, 0.16, w.sun_dir.y)
	if liga < 0.01 or not on:
		return 1.0
	var sd: Vector3 = Vector3(w.sun_dir.x, maxf(w.sun_dir.y, 0.22), w.sun_dir.z).normalized()
	var sobe: float = maxf(maxf(w.spawn_h, 0.0) + BASE + 40.0 - at.y, 0.0)
	var x: float = at.x + sd.x / sd.y * sobe + w.ox - wind
	var z: float = at.z + sd.z / sd.y * sobe + w.oz
	var t: Vector4 = _tempo(x, z) + CLIMA[w.planet][0]
	var qx := posmod(int(floor(x / SPAN * 64.0)), 64)
	var qz := posmod(int(floor(z / SPAN * 64.0)), 64)
	var vida := fposmod(idade / 300.0 + ruido_i.get_pixel((qz % 8) * 64 + qx, qz / 8 * 64 + 23).r * 1.6, 1.0)
	var q := Vector3i(posmod(int(floor(x / 235.0 * 64.0)), 64), posmod(int(floor((40.0 - idade * 1.6) / 235.0 * 64.0)), 64), posmod(int(floor(z / 235.0 * 64.0)), 64))
	var lump: float = ruido_i.get_pixel((q.z % 8) * 64 + q.x, q.z / 8 * 64 + q.y).r - 0.5
	var r := t.x * 1.62 * smoothstep(0.0, 0.30, vida) * (1.0 - 0.70 * smoothstep(0.70, 1.0, vida)) - 0.16
	var e := maxf(r - 0.17 + lump * 0.62, (t.z - 0.46) * 1.7 + lump * 0.95)
	return 1.0 - liga * maxf(0.48 * smoothstep(0.0, 0.30, e), 0.68 * smoothstep(0.0, 0.35, (t.y - 0.36) * 2.2 + lump * 0.75))


func _inside(at: Vector3) -> float:
	var w = main.world
	var h: float = at.y - maxf(w.spawn_h, 0.0) - BASE
	if h < -165.0 or h > 585.0:
		return 0.0
	var x: float = at.x + w.ox - wind
	var z: float = at.z + w.oz
	var t: Vector4 = _tempo(x, z) + CLIMA[w.planet][0]
	var q := Vector3i(posmod(int(floor(x / 235.0 * 64.0)), 64), posmod(int(floor((h - idade * 1.6) / 235.0 * 64.0)), 64), posmod(int(floor(z / 235.0 * 64.0)), 64))
	var lump: float = ruido_i.get_pixel((q.z % 8) * 64 + q.x, q.z / 8 * 64 + q.y).r - 0.5
	var chao := (h + 5.0 + lump * 16.0) / 26.0
	# a idade desta nuvem: nova embaixo, adulta no alto, velha se desfazendo
	var qx := posmod(int(floor(x / SPAN * 64.0)), 64)
	var qz := posmod(int(floor(z / SPAN * 64.0)), 64)
	var vida := fposmod(idade / 300.0 + ruido_i.get_pixel((qz % 8) * 64 + qx, qz / 8 * 64 + 23).r * 1.6, 1.0)
	var novo := 1.0 - smoothstep(0.02, 0.42, vida)
	var velho := smoothstep(0.70, 1.0, vida)
	var hc := h + 45.0 * novo
	var r := t.x * 1.62 * smoothstep(0.0, 0.30, vida) * (1.0 - 0.70 * velho) - 0.16
	var e := minf(r - maxf(hc, 0.0) / 270.0 + lump * 0.62 * smoothstep(0.02, 0.25, r) - velho * 0.18, (hc + 5.0 + lump * lerpf(16.0, 60.0, maxf(novo, velho))) / 26.0)
	var k := h / 560.0
	var need := lerpf(lerpf(0.34, 0.60, smoothstep(0.0, 0.62, k)), 0.10, smoothstep(0.70, 0.86, k))
	e = maxf(e, minf(minf((t.y - need) * 2.2 + lump * 0.75, (1.0 - k) * 7.0 + lump), chao))
	e = maxf(e, (t.z - 0.46) * 1.7 + lump * 0.95 - absf(h - 176.0) / 58.0)
	return smoothstep(0.05, 0.50, e)


func _ribbon(rb: Array, at: Vector3, off: Vector3, want: float, delta: float, thin: float) -> void:
	var l: Array = rb[1]
	for q in l:
		q[1] += delta
	while not l.is_empty() and l[l.size() - 1][1] > 4.2:
		l.pop_back()
	if l.is_empty() or at.distance_to(l[0][0]) > 2.0 + main.player.velocity.length() * 0.055:
		var run: float = (l[0][3] + at.distance_to(l[0][0])) if not l.is_empty() else 0.0
		if want > 0.02 or not l.is_empty() and l[0][2] > 0.0:
			l.push_front([at, 0.0, want, run])
			if l.size() > 26:
				l.pop_back()
	var im: ImmediateMesh = rb[0].mesh
	im.clear_surfaces()
	if l.size() < 3:
		return
	var cam: Vector3 = main.camera.global_position
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in l.size():
		var q: Array = l[i]
		var p: Vector3 = q[0] - off
		if i == 0:
			p = at - off
		var a: Vector3 = l[maxi(i - 1, 0)][0] - l[mini(i + 1, l.size() - 1)][0]
		var side := a.cross(p - cam).normalized()
		var age: float = clampf(q[1] / 4.2, 0.0, 1.0)
		var wide: float = thin + 1.9 * sqrt(age) * (0.5 + 0.5 * float(q[2]))
		var al: float = float(q[2]) * (1.0 - age) * (0.0 if i == 0 else 1.0)
		for s in [-1.0, 1.0]:
			im.surface_set_color(Color(1, age, 0, al))
			im.surface_set_uv(Vector2(0.5 + 0.5 * s, float(q[3])))
			im.surface_add_vertex(p + side * wide * s)
	im.surface_end()
