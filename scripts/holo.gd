extends Node3D
# O CORPO DO MENU: uma folha curva de luz na frente do herói, que anda com ele. A tela de verdade (botões, listas) mora em `sv`;
# aqui ela vira malha curva, e o toque da pessoa vira ponto na folha, que é também onde o dedo dele encosta.
const TAM := Vector2(930, 640)       # tamanho lógico da tela
const NIT := 1.6
const LARGO := 1.34                  # ao longo da curva
const ALTO := 0.923
const RAIO := 1.02
var main
var sv: SubViewport
var raiz: Control
var folha: MeshInstance3D
var mat := ShaderMaterial.new()
var luz: OmniLight3D
var fio: MeshInstance3D
var espelho: SubViewport             # o rosto dele, visto de frente, para se arrumar
var esp_cam: Camera3D
var tempo := 0.0
var toque_t := 9.0
var ligado := false


func _ready() -> void:
	sv = SubViewport.new()
	sv.size = Vector2i(TAM * NIT)
	sv.transparent_bg = true
	sv.disable_3d = true
	sv.gui_embed_subwindows = true
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sv)
	raiz = Control.new()
	raiz.size = TAM
	raiz.scale = Vector2.ONE * NIT
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_child(raiz)
	folha = MeshInstance3D.new()
	folha.mesh = _malha()
	mat.shader = load("res://shaders/holo.gdshader")
	mat.render_priority = 40
	mat.set_shader_parameter("tela", sv.get_texture())
	mat.set_shader_parameter("asp", LARGO / ALTO)
	folha.material_override = mat
	folha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	folha.layers = 1 << 11
	add_child(folha)
	luz = OmniLight3D.new()
	luz.add_to_group("lampada")
	luz.omni_range = 2.6
	luz.light_energy = 0.0
	luz.shadow_enabled = false
	luz.position = Vector3(0, 0, 0.18)
	add_child(luz)
	fio = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.004, 0.004, 1.0)
	fio.mesh = b
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fio.material_override = fm
	fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fio.layers = 1 << 11
	fio.top_level = true
	fio.visible = false
	add_child(fio)
	visible = false


static func _malha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 41:
		var u := i / 40.0
		for v in 2:
			st.set_uv(Vector2(u, v))
			st.add_vertex(ponto(Vector2(u, v)))
	return st.commit()


# lugar da folha, no espaço dela. A curva abraça quem olha
static func ponto(uv: Vector2) -> Vector3:
	var a := (uv.x - 0.5) * LARGO / RAIO
	return Vector3(RAIO * sin(a), (0.5 - uv.y) * ALTO, RAIO * (1.0 - cos(a)))


func no_mundo(uv: Vector2) -> Vector3:
	return global_transform * ponto(uv)


# o raio do dedo da pessoa contra a folha curva. x < 0: errou
func acerta(de: Vector3, dir: Vector3) -> Vector2:
	var inv := global_transform.affine_inverse()
	var o := inv * de
	var d := (inv.basis * dir).normalized()
	var oz := o.z - RAIO
	var a := d.x * d.x + d.z * d.z
	var b := 2.0 * (o.x * d.x + oz * d.z)
	var c := o.x * o.x + oz * oz - RAIO * RAIO
	var q := b * b - 4.0 * a * c
	if q < 0.0 or a < 0.00001:
		return Vector2(-1, -1)
	for s in [1.0, -1.0]:
		var t: float = (-b + s * sqrt(q)) / (2.0 * a)
		if t < 0.0:
			continue
		var p := o + d * t
		if p.z > RAIO * 0.8:
			continue
		var uv := Vector2(atan2(p.x, RAIO - p.z) * RAIO / LARGO + 0.5, 0.5 - p.y / ALTO)
		if uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0:
			return uv
	return Vector2(-1, -1)


func acende(sim: bool) -> void:
	ligado = sim
	visible = sim
	tempo = 0.0
	toque_t = 9.0
	fio.visible = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sim else SubViewport.UPDATE_DISABLED
	if not sim and espelho:
		espelho.render_target_update_mode = SubViewport.UPDATE_DISABLED


func toca(uv: Vector2) -> void:
	mat.set_shader_parameter("toque", uv)
	toque_t = 0.0


# leva o que a pessoa fez para dentro da tela
func manda(uv: Vector2, tipo: String, rel := Vector2.ZERO) -> void:
	var p := uv * TAM * NIT
	if tipo == "move":
		var m := InputEventMouseMotion.new()
		m.position = p
		m.global_position = p
		m.relative = rel * TAM * NIT
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		sv.push_input(m, true)
		return
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.position = p
	b.global_position = p
	b.pressed = tipo == "desce"
	b.button_mask = MOUSE_BUTTON_MASK_LEFT if b.pressed else 0
	sv.push_input(b, true)


func passo(delta: float, abre: float, cor: Color, aperta: float) -> void:
	tempo += delta
	toque_t += delta
	mat.set_shader_parameter("abre", abre)
	mat.set_shader_parameter("tempo", fmod(tempo, 200.0))
	mat.set_shader_parameter("toque_t", toque_t)
	mat.set_shader_parameter("aperta", aperta)
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("brilho", lerpf(1.0, 0.74, main.world.night))
	luz.light_color = cor
	luz.light_energy = 0.55 * smoothstep(0.3, 1.0, abre) + 0.25 * aperta
	(fio.material_override as StandardMaterial3D).albedo_color = cor * 0.9


# o braço não chegou: um fio de luz sai da ponta do dedo e completa o caminho
func liga(ponta: Vector3, alvo: Vector3, forca: float) -> void:
	var d := alvo - ponta
	fio.visible = forca > 0.05 and d.length() > 0.045
	if fio.visible:
		fio.global_position = (ponta + alvo) * 0.5
		fio.look_at(alvo, Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
		fio.scale = Vector3(1, 1, d.length())


# ------------------------------------------------------------------ espelho
func espelha(sim: bool) -> void:
	if sim and espelho == null:
		espelho = SubViewport.new()
		espelho.size = Vector2i(300, 690)
		espelho.transparent_bg = true
		espelho.msaa_3d = Viewport.MSAA_2X
		add_child(espelho)
		esp_cam = Camera3D.new()
		esp_cam.near = 0.1
		esp_cam.far = 3.6
		esp_cam.cull_mask = 0xFFFFF & ~(1 << 11) & ~(1 << 12)
		var e := Environment.new()
		e.background_mode = Environment.BG_CLEAR_COLOR
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.75, 0.75, 0.8)
		esp_cam.environment = e
		espelho.add_child(esp_cam)
		# céu, nuvem e serra são pinturas que cobrem a tela inteira: no espelho só entra gente
		for x in main.find_children("*", "GeometryInstance3D", true, false):
			if x.extra_cull_margin >= 1000.0 and x.layers == 1:
				x.layers = 1 << 12
		esp_cam.current = true
	if espelho:
		espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sim and ligado else SubViewport.UPDATE_DISABLED
