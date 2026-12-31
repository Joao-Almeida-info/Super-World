extends Node3D
# Onda de energia. O choque entre raios é controlado pelo main.
# Camadas, da pesquisa: miolo branco cheio, capa com fios em espiral, cabeça que rasga o ar, clarão na boca, anéis que correm pelo raio,
# faíscas na origem e no fim. Abre passando do ponto, pulsa, e no fim afina até virar um fio.
const L = preload("res://scripts/luz_ki.gd")
var from_player := true
var damage := 40.0
var color := Color(1.0, 0.55, 0.12)
var dir := Vector3.FORWARD
var origin := Vector3.ZERO
var length := 0.5
var life := 1.2
var hit_done := false
var clashing := false
var t := 0.0
var enfeite := false         # onda do amigo: só desenho
var core: MeshInstance3D
var outer: MeshInstance3D
var head: MeshInstance3D
var base_ball: MeshInstance3D
var brilhos: Array = []
var aneis: Array = []
var fa: MultiMeshInstance3D
var po := 0.0
var gordo := 1.0
static var tubo_m: CylinderMesh


func _ready() -> void:
	gordo = 1.0
	if from_player and get_parent().player.form > 0:
		gordo = 1.25 + 0.3 * get_parent().player.form
	core = _part(_tubo(), 0.0, 9.0)
	outer = _part(_tubo(), 1.0, 9.0)
	head = _part(_ball(), 0.0, 2.0)
	base_ball = _part(_ball(), 0.0, 2.0)
	for i in 2:
		var b := L.clarao(color, 1.0, 1.0, 0.8, false)
		b.top_level = true
		add_child(b)
		brilhos.append(b)
	for i in 4:
		var m := L.tinta("anel", {"cor": color, "semente": randf(), "some": 0.0})
		var a := L.no(L.anel(), m)
		a.top_level = true
		add_child(a)
		aneis.append([a, m])
	var li := []
	for i in 26:
		var v := (dir * randf_range(-0.2, 1.0) + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 0.75).normalized()
		li.append([v * randf_range(5.0, 15.0), randf_range(0.014, 0.034)])
	fa = L.faiscas(li, color, 0.6)
	fa.top_level = true
	add_child(fa)
	fa.global_position = origin


func _part(mesh: Mesh, soft: float, bands: float) -> MeshInstance3D:
	var mi := L.no(mesh, L.tinta("onda", {"tint": color, "soft": soft, "bands": bands}), 2.0)
	mi.top_level = true
	add_child(mi)
	return mi


static func _tubo() -> CylinderMesh:
	if tubo_m == null:
		tubo_m = CylinderMesh.new()
		tubo_m.top_radius = 1.0
		tubo_m.bottom_radius = 1.0
		tubo_m.height = 1.0
		tubo_m.radial_segments = 24
		tubo_m.rings = 28
		tubo_m.cap_top = false
		tubo_m.cap_bottom = false
	return tubo_m


func _ball() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 20
	s.rings = 10
	return s


func _enter_tree() -> void:
	add_to_group("anda")


func _passo(delta: float) -> void:
	var main = get_parent()
	var target = null if enfeite else (main.enemy if from_player else main.player)
	t += delta
	if not clashing:
		life -= delta
		length = minf(45.0, length + 34.0 * delta)
		if not hit_done and is_instance_valid(target) and not target.dead:
			var to: Vector3 = target.global_position + Vector3(0, 1.0, 0) - origin
			var along := to.dot(dir)
			if along > 0.0 and along <= length and (to - dir * along).length() < 1.1:
				hit_done = true
				length = along
				life = minf(life, 0.55)
				main.beam_hit(self, target)
		if hit_done and is_instance_valid(target):
			length = minf(length, maxf(0.5, (target.global_position + Vector3(0, 1.0, 0) - origin).dot(dir)))
		if life <= 0.0:
			queue_free()
			return
	# abre num tranco, passa do ponto, assenta; no fim afina
	var abre := 1.0 - exp(-t * 26.0) + 0.45 * exp(-t * 9.0) * sin(minf(t * 14.0, PI))
	var fecha := smoothstep(0.0, 0.20, life) if not clashing else 1.0
	var pulso := (1.0 + 0.07 * sin(t * 47.0) + 0.04 * sin(t * 83.0)) * abre * fecha * gordo
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
	var x := dir.cross(up).normalized()
	var b := Basis(x, dir, x.cross(dir).normalized())
	var mid := origin + dir * length * 0.5
	var fim := origin + dir * length
	core.global_transform = Transform3D(b * Basis.from_scale(Vector3(0.46 * pulso, length, 0.46 * pulso)), mid)
	outer.global_transform = Transform3D(b * Basis.from_scale(Vector3(0.88 * pulso, length, 0.88 * pulso)), mid)
	for q in [core, outer]:
		q.material_override.set_shader_parameter("bands", maxf(length * 0.85, 1.0))      # o desenho anda em metros: raio comprido não estica
	head.global_transform = Transform3D(b * Basis.from_scale(Vector3(0.80, 1.05, 0.80) * pulso), fim)
	base_ball.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * 0.62 * pulso), origin)
	brilhos[0].global_position = origin
	brilhos[0].scale = Vector3.ONE * 2.3 * pulso
	brilhos[1].global_position = fim
	brilhos[1].scale = Vector3.ONE * 3.2 * pulso
	for i in aneis.size():
		var k := fposmod(t * 1.9 + i / float(aneis.size()), 1.0)
		var a: MeshInstance3D = aneis[i][0]
		var d := k * minf(length, 13.0)
		a.visible = d < length
		a.global_transform = Transform3D(b * Basis.from_scale(Vector3.ONE * lerpf(0.55, 1.9, k) * maxf(pulso, 0.05)), origin + dir * d)
		aneis[i][1].set_shader_parameter("some", 0.25 + 0.75 * k)
	fa.material_override.set_shader_parameter("tempo", fposmod(t, 0.72))
	# o chão embaixo sente
	po -= delta
	if po <= 0.0 and main.get("fx") and main.get("masmorra") == null:
		po = 0.07
		var p: Vector3 = origin + dir * randf_range(0.0, minf(length, 16.0))
		var g: float = main.world.ground(p.x, p.z)
		if p.y - g < 2.6:
			main.fx.dust(Vector3(p.x, g + 0.1, p.z), 2, 2.0)
