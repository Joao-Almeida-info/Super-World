extends MultiMeshInstance3D
# Camada de nuvens de verdade, para voar no meio. Os novelos ficam presos ao mapa e dão a volta em torno do jogador.
var main
var pts: Array = []       # [posição no mapa, altura, tamanho, semente]
var mat := ShaderMaterial.new()
const SPAN := 2600.0
var inside := 0.0
var wind := 0.0


func setup(m) -> void:
	main = m
	mat.shader = load("res://shaders/nuvem.gdshader")
	mat.set_shader_parameter("grain", main.world.ground_mat.get_shader_parameter("grain"))
	mat.set_shader_parameter("reach", SPAN * 0.5)
	mat.render_priority = 2
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = q
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0
	custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 2000, 4000))
	size(1)


# grupos de novelos: base chata, topo empilhado
func size(gfx: int) -> void:
	pts.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for g in [12, 22, 32, 26][gfx]:
		var c := Vector2(rng.randf(), rng.randf()) * SPAN
		var h: float = [210.0, 300.0, 420.0][g % 3] + rng.randf_range(-30, 40)
		var big := rng.randf_range(0.7, 1.35)
		for i in rng.randi_range(4, 7):
			var a := rng.randf() * TAU
			var r := rng.randf() * 95.0 * big
			var up := rng.randf() * (1.0 - r / (120.0 * big))
			pts.append([c + Vector2(cos(a) * r * 1.5, sin(a) * r), h + up * 60.0 * big, rng.randf_range(42.0, 78.0) * big * (1.0 - 0.35 * up), rng.randf()])
	multimesh.instance_count = pts.size()
	for i in pts.size():
		multimesh.set_instance_custom_data(i, Color(pts[i][3], 0, 0, 0))


func tick(delta: float) -> void:
	var w = main.world
	var on: bool = main.started and not main.espaco.on and not main.in_room and main.corte.kind == "" and main.epilogo.kind == ""
	visible = on
	if not on:
		inside = 0.0
		return
	wind += delta * 3.0
	var cam: Vector3 = main.camera.global_position
	var a := Vector2(cam.x + w.ox, cam.z + w.oz)
	var base: float = maxf(w.spawn_h, 0.0)
	var deep := 0.0
	global_position = Vector3.ZERO
	for i in pts.size():
		var p: Array = pts[i]
		var x: float = fposmod(p[0].x + wind - a.x + SPAN * 0.5, SPAN) - SPAN * 0.5 + cam.x
		var z: float = fposmod(p[0].y - a.y + SPAN * 0.5, SPAN) - SPAN * 0.5 + cam.z
		var pos := Vector3(x, base + float(p[1]), z)
		multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(p[2])), pos))
		var d := cam.distance_to(pos) / float(p[2])
		if d < 0.95:
			deep = maxf(deep, 1.0 - d / 0.95)
	inside = lerpf(inside, clampf(deep * 1.6, 0.0, 1.0), 1.0 - exp(-5.0 * delta))
	var hor: Color = w.sky_mat.sky_horizon_color
	var day: Color = w.sun.light_color
	var dark: float = w.night
	mat.set_shader_parameter("sun_dir", w.sun_dir)
	mat.set_shader_parameter("lit", Color(1.0, 1.0, 1.0).lerp(day, 0.62).lerp(Color(0.34, 0.38, 0.58), dark * 0.9))
	mat.set_shader_parameter("shade", hor.lerp(Color(0.60, 0.66, 0.86), 0.55).lerp(Color(0.10, 0.12, 0.24), dark * 0.9))
	mat.set_shader_parameter("back", hor)
	mat.set_shader_parameter("power", 1.0 if w.planet != 4 else 0.7)
	# dentro da nuvem a vista some e volta
	if inside > 0.01:
		w.env.fog_density = maxf(w.env.fog_density, lerpf(0.0003, 0.016, inside * inside))
		w.env.fog_light_color = w.env.fog_light_color.lerp(Color(1, 1, 1).lerp(day, 0.5).lerp(Color(0.2, 0.22, 0.36), dark), inside * 0.8)
